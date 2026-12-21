-- PROD-Fassung von 20261221100000_e21_l6a_photos_notes_dev.sql (Ziel: Supabase PROD qdugtpzgefpswnnqbusd).
-- Rumpf ab Zeile 3 identisch mit der DEV-Datei (siehe docs/prod-release/E21_L6A_PROD_RELEASE_PLAN_2026-12-21.md).
-- E21 / D07 – Paket L6a: Spielerfotos und Notizen löschen (ENTWURF)
-- Konzept und Entscheidungen L6a-F1 bis L6a-F7: docs/e21-loeschfristen/l6a/KONZEPT.md
--
--  e21_private.retention_run_l6a(p_live boolean default false, p_expected jsonb default null)
--    Notizen (players.notes) und alte eingebettete Fotos (players.photo_data). Löscht in der Datenbank.
--    p_live = false: Trockenlauf, zählt nur und protokolliert (mode 'dry_run').
--    p_live = true : leert genau die Mengen, die p_expected nennt; sonst Abbruch ohne Änderung.
--
--  public.e21_l6a_photo_plan(p_live boolean default false, p_expected jsonb default null)
--  public.e21_l6a_photo_finish(p_players jsonb, p_orphans text[], p_counts jsonb, p_failed integer)
--    Nur für die Edge Function e21-retention-photos (service_role). Bilddateien darf die Datenbank
--    nicht selbst löschen (Supabase-Schutz protect_objects_delete, DB-READ-2026-12-21-01).
--    plan(false): zählt fällige und verwaiste Fotodateien und protokolliert den Trockenlauf.
--    plan(true) : nur mit genau den freigegebenen Zahlen; liefert Spieler-Kennung + Pfad und verwaiste
--                 Pfade an die Edge Function (sonst Abbruch). Die Edge Function löscht die Dateien.
--    finish     : leert die Verweise der Spieler, deren Datei gelöscht ist (nur bei unverändertem Pfad),
--                 und protokolliert den Lauf (nur Anzahlen).
--
-- Fällig (D07, T03, L1-Fristdaten), jeweils ohne Sperre von Spieler oder Mannschaft:
--   Notiz : nicht leer und (inaktiv seit > 30 Tagen oder seit > 12 Monaten unverändert)
--   Foto  : inaktiv seit > 30 Tagen
--   verwaist: Datei in player-photos, älter als 30 Tage, ohne Verweis eines Spielers,
--             nicht im Pfad einer gesperrten Mannschaft bzw. eines gesperrten Spielers
-- Das Leeren setzt players.updated_at über den vorhandenen Trigger players_updated_at; eine ältere
-- Sicherung schlägt die Notiz deshalb nicht wieder vor (L6a-F5). Kein Zeitplan.

begin;

-- 0. Vorprüfung -------------------------------------------------------------------
do $pre$
begin
  if to_regclass('e21_private.player_retention') is null or to_regclass('e21_private.retention_runs') is null
     or to_regclass('e21_private.legal_holds') is null
     or to_regprocedure('e21_private.player_held(uuid,uuid)') is null then
    raise exception 'E21 L6a Vorprüfung: L1/L2 fehlt';
  end if;
  if to_regprocedure('e21_private.retention_run_l6a(boolean,jsonb)') is not null
     or to_regprocedure('public.e21_l6a_photo_plan(boolean,jsonb)') is not null then
    raise exception 'E21 L6a Vorprüfung: L6a schon ausgeführt';
  end if;
  if (select count(*) from information_schema.columns where table_schema = 'public' and table_name = 'players'
       and column_name in ('id', 'team_id', 'notes', 'photo_path', 'photo_data', 'updated_at')) <> 6 then
    raise exception 'E21 L6a Vorprüfung: players ohne erwartete Spalten';
  end if;
  if (select count(*) from information_schema.columns where table_schema = 'storage' and table_name = 'objects'
       and column_name in ('bucket_id', 'name', 'created_at')) <> 3 then
    raise exception 'E21 L6a Vorprüfung: storage.objects ohne erwartete Spalten';
  end if;
  if not exists (select 1 from pg_trigger where tgrelid = 'public.players'::regclass and tgname = 'players_updated_at' and not tgisinternal) then
    raise exception 'E21 L6a Vorprüfung: Trigger players_updated_at fehlt (Schutz vor Rückkehr der Notiz)';
  end if;
end
$pre$;

-- 1. Notizen und eingebettete Fotos -----------------------------------------------------
create function e21_private.retention_run_l6a(p_live boolean default false, p_expected jsonb default null)
returns jsonb
language plpgsql
security definer
set search_path to 'pg_catalog', 'public'
as $function$
declare
  v_start  timestamptz := clock_timestamp();
  v_notes  uuid[];
  v_inline uuid[];
  v_n      integer;
  c        jsonb;
begin
  if p_live is null then
    raise exception 'E21 L6a: p_live fehlt';
  end if;

  with k as (
    select p.id from public.players p join e21_private.player_retention r on r.player_id = p.id
     where coalesce(btrim(p.notes), '') <> ''
       and (r.deactivated_at < now() - interval '30 days' or r.notes_updated_at < now() - interval '12 months')
       and not e21_private.player_held(p.id, p.team_id)
       for update of p
  ) select coalesce(array_agg(id order by id), '{}') into v_notes from k;

  with k as (
    select p.id from public.players p join e21_private.player_retention r on r.player_id = p.id
     where p.photo_data is not null and r.deactivated_at < now() - interval '30 days'
       and not e21_private.player_held(p.id, p.team_id)
       for update of p
  ) select coalesce(array_agg(id order by id), '{}') into v_inline from k;

  c := jsonb_build_object('notiz_faellig', cardinality(v_notes), 'foto_altspalte_faellig', cardinality(v_inline));

  if p_live then
    if p_expected is null or p_expected <> c then
      raise exception 'E21 L6a: Anzahl weicht von der Freigabe ab (erwartet %, gezählt %). Es wurde nichts gelöscht.',
        coalesce(p_expected::text, 'nichts'), c::text;
    end if;
    update public.players set notes = null where id = any (v_notes);
    get diagnostics v_n = row_count;
    if v_n <> cardinality(v_notes) then raise exception 'E21 L6a: Notizen % statt %', v_n, cardinality(v_notes); end if;
    update public.players set photo_data = null where id = any (v_inline);
    get diagnostics v_n = row_count;
    if v_n <> cardinality(v_inline) then raise exception 'E21 L6a: eingebettete Fotos % statt %', v_n, cardinality(v_inline); end if;
  end if;

  insert into e21_private.retention_runs(mode, duration_ms, counts)
  values (case when p_live then 'live' else 'dry_run' end,
          (extract(epoch from clock_timestamp() - v_start) * 1000)::integer,
          c || jsonb_build_object('paket', 'L6a'));
  return c;
end;
$function$;

-- 2. Fotodateien: Plan für die Edge Function ------------------------------------------------
create function public.e21_l6a_photo_plan(p_live boolean default false, p_expected jsonb default null)
returns jsonb
language plpgsql
security definer
set search_path to 'pg_catalog', 'public'
as $function$
declare
  v_players jsonb;
  v_orphans text[];
  c         jsonb;
begin
  if p_live is null then
    raise exception 'E21 L6a: p_live fehlt';
  end if;

  select coalesce(jsonb_agg(jsonb_build_object('id', p.id, 'path', p.photo_path) order by p.id), '[]'::jsonb)
    into v_players
    from public.players p join e21_private.player_retention r on r.player_id = p.id
   where p.photo_path is not null and r.deactivated_at < now() - interval '30 days'
     and not e21_private.player_held(p.id, p.team_id);

  select coalesce(array_agg(o.name order by o.name), '{}') into v_orphans
    from storage.objects o
   where o.bucket_id = 'player-photos' and o.created_at < now() - interval '30 days'
     and not exists (select 1 from public.players p where p.photo_path = o.name)
     and not exists (select 1 from e21_private.legal_holds h
                      where h.released_at is null
                        and ((h.scope_type = 'team'   and split_part(o.name, '/', 1) = h.scope_id::text)
                          or (h.scope_type = 'player' and split_part(o.name, '/', 2) = h.scope_id::text)));

  c := jsonb_build_object('foto_datei_faellig', jsonb_array_length(v_players), 'foto_verwaist', cardinality(v_orphans));

  if not p_live then
    insert into e21_private.retention_runs(mode, duration_ms, counts)
    values ('dry_run', 0, c || jsonb_build_object('paket', 'L6a-Fotos'));
    return jsonb_build_object('counts', c);
  end if;

  if p_expected is null or p_expected <> c then
    raise exception 'E21 L6a: Anzahl weicht von der Freigabe ab (erwartet %, gezählt %). Es wurde nichts gelöscht.',
      coalesce(p_expected::text, 'nichts'), c::text;
  end if;
  return jsonb_build_object('counts', c, 'players', v_players, 'orphans', to_jsonb(v_orphans));
end;
$function$;

-- 3. Fotodateien: Abschluss nach dem Löschen der Dateien -----------------------------------------
create function public.e21_l6a_photo_finish(p_players jsonb, p_orphans text[], p_counts jsonb, p_failed integer default 0)
returns jsonb
language plpgsql
security definer
set search_path to 'pg_catalog', 'public'
as $function$
declare
  v_cleared integer;
  r         jsonb;
begin
  if p_players is null or jsonb_typeof(p_players) <> 'array' or p_counts is null or p_failed is null or p_failed < 0 then
    raise exception 'E21 L6a: Abschluss unvollständig';
  end if;
  -- Nur Verweise leeren, die noch genau auf die gelöschte Datei zeigen (neues Foto bleibt).
  update public.players p set photo_path = null
    from jsonb_to_recordset(p_players) x(id uuid, path text)
   where p.id = x.id and p.photo_path = x.path;
  get diagnostics v_cleared = row_count;

  r := jsonb_build_object(
    'foto_dateien_geloescht', jsonb_array_length(p_players),
    'foto_verweise_geleert', v_cleared,
    'foto_verwaist_geloescht', coalesce(cardinality(p_orphans), 0),
    'foto_fehler', p_failed);
  insert into e21_private.retention_runs(mode, duration_ms, counts, error)
  values ('live', 0, p_counts || r || jsonb_build_object('paket', 'L6a-Fotos'),
          case when p_failed > 0 then 'Dateien nicht gelöscht: ' || p_failed end);
  return r;
end;
$function$;

revoke all on function e21_private.retention_run_l6a(boolean, jsonb)              from public, anon, authenticated, service_role;
revoke all on function public.e21_l6a_photo_plan(boolean, jsonb)                  from public, anon, authenticated;
revoke all on function public.e21_l6a_photo_finish(jsonb, text[], jsonb, integer) from public, anon, authenticated;
grant execute on function public.e21_l6a_photo_plan(boolean, jsonb)                  to service_role;
grant execute on function public.e21_l6a_photo_finish(jsonb, text[], jsonb, integer) to service_role;

commit;
