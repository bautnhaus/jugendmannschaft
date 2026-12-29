-- PROD-Fassung von 20261229113049_e04_paket_5c_plan_retention_dev.sql (Ziel: Supabase PROD qdugtpzgefpswnnqbusd).
-- Rumpf ab Zeile 3 identisch mit der DEV-Datei (siehe docs/prod-release/E04_PAKET_5_PROD_RELEASE_PLAN_2026-12-29.md).
-- E04 Paket 5c: Löschfristen für Saisonplanung und Protokoll der Sammelwechsel (ENTWURF)
-- Entscheidung T-39 A (29.12.2026); Fristen aus D07 (27.12.2026): docs/legal/D07_LOESCHFRISTENMATRIX_V1_0.md
-- Nur nach ausdrücklicher Freigabe ausführen, zuerst ausschließlich in Supabase DEV.
-- Voraussetzung: E04 5a, E21 L2, L7 und Wochenprüfung. Unabhängig von E21 L5c (Reihenfolge egal).
--
--  1. e21_private.retention_run_e04_plan(p_live, p_expected): zählt (Standard) oder löscht genau die
--     freigegebenen Mengen. Weicht eine Zahl ab, bricht der Lauf ab und löscht nichts.
--     Planung: ab dem Tag nach „Ende der geplanten Saison + 3 Monate“.
--     Protokoll: ab dem Tag nach „Ausführung + 12 Monate“.
--     Löschsperren für Spieler, Mannschaft oder das ausführende Konto schützen den Eintrag.
--  2. Ausnahme vom Schreibschutz des Protokolls: nur die Zeilen, die dieser Lauf in DIESER Transaktion
--     löscht. Jedes andere Löschen und Ändern bleibt verboten.
--  3. Merker je Vereinssaison ohne Personendaten: „Hier wurden Wechsel ausgeführt.“ Damit lässt sich
--     die Saison auch nach dem Löschen des Protokolls nicht entfernen (e04_delete_club_season).
--  4. Wochenprüfung: ruft den Lauf zum Zählen mit auf.
-- Kein Zeitplan. Die Migration selbst löscht nichts.

begin;

-- 0. Vorprüfung -------------------------------------------------------------------
do $pre$
declare
  v text;
begin
  if to_regclass('public.e04_season_plan_entries') is null or to_regclass('public.e04_season_plan_log') is null
     or to_regprocedure('public.e04_reject_plan_log_mutation()') is null then
    raise exception 'E04 5c Vorprüfung: E04 5a fehlt';
  end if;
  if to_regprocedure('e21_private.is_held(text,uuid)') is null or to_regclass('e21_private.legal_holds') is null
     or to_regclass('e21_private.retention_runs') is null or to_regprocedure('public.e21_weekly_check()') is null
     or to_regprocedure('e21_private.l7_null_allowed(jsonb,jsonb,text[])') is null then
    raise exception 'E04 5c Vorprüfung: E21 L2, L7 oder Wochenprüfung fehlt';
  end if;
  if to_regprocedure('e21_private.retention_run_e04_plan(boolean,jsonb)') is not null
     or to_regclass('e21_private.e04_plan_log_deleting') is not null
     or to_regclass('e21_private.e04_executed_seasons') is not null then
    raise exception 'E04 5c Vorprüfung: 5c schon ausgeführt';
  end if;
  -- Kein Verweis auf die beiden Tabellen; ein neuer Verweis muss erst geprüft werden
  select string_agg(c.conrelid::regclass::text, ', ') into v from pg_constraint c
   where c.contype = 'f' and c.confrelid in ('public.e04_season_plan_entries'::regclass, 'public.e04_season_plan_log'::regclass);
  if v is not null then
    raise exception 'E04 5c Vorprüfung: neue Verweise: %', v;
  end if;
  -- Beim Löschen einer Zeile darf nur der bekannte Schutz des Protokolls laufen
  select string_agg(t.tgrelid::regclass::text || '.' || t.tgname, ', ') into v from pg_trigger t
   where not t.tgisinternal and t.tgtype & 8 = 8
     and t.tgrelid in ('public.e04_season_plan_entries'::regclass, 'public.e04_season_plan_log'::regclass);
  if v is distinct from 'e04_season_plan_log.e04_plan_log_no_delete' then
    raise exception 'E04 5c Vorprüfung: Lösch-Trigger weichen ab: %', coalesce(v, 'keine');
  end if;
end;
$pre$;

-- 1. Ausnahmeweg und Merker ---------------------------------------------------------
create table e21_private.e04_plan_log_deleting (
  xact      bigint not null,
  record_id uuid   not null,
  primary key (xact, record_id)
);
comment on table e21_private.e04_plan_log_deleting is
  'E04 5c: Protokollzeilen, die der Löschlauf in der laufenden Transaktion löscht. Nur kurzzeitig gefüllt.';
revoke all on table e21_private.e04_plan_log_deleting from public, anon, authenticated, service_role;

create table e21_private.e04_executed_seasons (
  club_season_id uuid primary key references public.club_seasons(id) on delete restrict
);
comment on table e21_private.e04_executed_seasons is
  'E04 5c: Vereinssaisons, deren Protokoll der Sammelwechsel nach Frist gelöscht wurde. Keine Personendaten. Solche Saisons bleiben unlöschbar.';
revoke all on table e21_private.e04_executed_seasons from public, anon, authenticated, service_role;

create function e21_private.e04_plan_log_delete_allowed(p_id uuid)
returns boolean
language sql
stable
security definer
set search_path to 'pg_catalog'
as $function$
  select exists (select 1 from e21_private.e04_plan_log_deleting d where d.xact = txid_current() and d.record_id = p_id);
$function$;
revoke all on function e21_private.e04_plan_log_delete_allowed(uuid) from public, anon, authenticated, service_role;
-- Wie bei L7: Die Bedingung läuft mit den Rechten dessen, der löscht. Sie ist nur im Löschlauf wahr.
grant execute on function e21_private.e04_plan_log_delete_allowed(uuid) to public;

drop trigger e04_plan_log_no_delete on public.e04_season_plan_log;
create trigger e04_plan_log_no_delete
  before delete on public.e04_season_plan_log
  for each row when (not e21_private.e04_plan_log_delete_allowed(old.id))
  execute function public.e04_reject_plan_log_mutation();

-- 2. Lauf ------------------------------------------------------------------------------
create function e21_private.retention_run_e04_plan(p_live boolean default false, p_expected jsonb default null)
returns jsonb
language plpgsql
security definer
set search_path to 'pg_catalog', 'public'
set lock_timeout to '10s'
as $function$
declare
  v_start timestamptz := clock_timestamp();
  v_today date := (now() at time zone 'Europe/Berlin')::date;
  v_plan  bigint;
  v_log   uuid[];
  v_n     bigint;
  c       jsonb;
begin
  if p_live is null then
    raise exception 'E04 5c: p_live fehlt';
  end if;
  if p_live then
    -- Zwischen Zählen und Löschen darf nichts dazukommen, auch keine Löschsperre und kein neues Saisonende
    lock table public.club_seasons, e21_private.legal_holds, public.e04_season_plan_entries, public.e04_season_plan_log
      in share row exclusive mode;
  end if;

  select count(*) into v_plan
    from public.e04_season_plan_entries e
    join public.club_seasons cs on cs.id = e.club_season_id
    join public.players p on p.id = e.player_id
   where (cs.end_date + interval '3 months')::date < v_today
     and not e21_private.is_held('player', e.player_id)
     and not e21_private.is_held('team', p.team_id)
     and not e21_private.is_held('team', e.to_team_id);
  select coalesce(array_agg(l.id order by l.id), '{}') into v_log
    from public.e04_season_plan_log l
   where ((l.executed_at at time zone 'Europe/Berlin')::date + interval '12 months')::date < v_today
     and not (l.executed_by is not null and e21_private.is_held('user', l.executed_by))
     and not exists (select 1 from jsonb_array_elements(l.moves) m
                      where e21_private.is_held('team', (m ->> 'from_team_id')::uuid)
                         or e21_private.is_held('team', (m ->> 'to_team_id')::uuid));

  c := jsonb_build_object('geplante_wechsel_3m', v_plan, 'sammelwechsel_protokoll_12m', cardinality(v_log));

  if not p_live then
    insert into e21_private.retention_runs(mode, duration_ms, counts)
    values ('dry_run', (extract(epoch from clock_timestamp() - v_start) * 1000)::integer, c || jsonb_build_object('paket', 'E04-5c'));
    return c;
  end if;

  if p_expected is null or p_expected <> c then
    raise exception 'E04 5c: Anzahl weicht von der Freigabe ab (erwartet %, gezählt %). Es wurde nichts gelöscht.',
      coalesce(p_expected::text, 'nichts'), c::text;
  end if;

  delete from public.e04_season_plan_entries e
   using public.club_seasons cs, public.players p
   where cs.id = e.club_season_id and p.id = e.player_id
     and (cs.end_date + interval '3 months')::date < v_today
     and not e21_private.is_held('player', e.player_id)
     and not e21_private.is_held('team', p.team_id)
     and not e21_private.is_held('team', e.to_team_id);
  get diagnostics v_n = row_count;
  if v_n <> v_plan then raise exception 'E04 5c: Planung % statt %', v_n, v_plan; end if;

  insert into e21_private.e04_executed_seasons(club_season_id)
  select distinct l.club_season_id from public.e04_season_plan_log l where l.id = any (v_log)
  on conflict do nothing;
  insert into e21_private.e04_plan_log_deleting(xact, record_id) select txid_current(), unnest(v_log);
  delete from public.e04_season_plan_log where id = any (v_log);
  get diagnostics v_n = row_count;
  if v_n <> cardinality(v_log) then raise exception 'E04 5c: Protokoll % statt %', v_n, cardinality(v_log); end if;
  delete from e21_private.e04_plan_log_deleting where xact = txid_current();

  insert into e21_private.retention_runs(mode, duration_ms, counts)
  values ('live', (extract(epoch from clock_timestamp() - v_start) * 1000)::integer, c || jsonb_build_object('paket', 'E04-5c'));
  return c;
end;
$function$;
comment on function e21_private.retention_run_e04_plan(boolean, jsonb) is
  'E04 5c: Planung 3 Monate nach Saisonende, Protokoll der Sammelwechsel 12 Monate nach Ausführung. Ohne Angabe nur zählen; löschen nur mit den freigegebenen Zahlen.';
revoke all on function e21_private.retention_run_e04_plan(boolean, jsonb) from public, anon, authenticated, service_role;

-- 3. Saison löschen und Wochenprüfung: je genau eine Textstelle ändern --------------------------
do $patch$
declare
  r record;
  v_def text;
  v_acl text;
begin
  for r in select * from (values
    ('public.e04_delete_club_season(uuid)',
$old$  if exists (select 1 from public.e04_season_plan_log l where l.club_season_id = p_id) then
$old$,
$new$  if exists (select 1 from public.e04_season_plan_log l where l.club_season_id = p_id)
     or exists (select 1 from e21_private.e04_executed_seasons x where x.club_season_id = p_id) then  -- E04 Paket 5c
$new$),
    ('public.e21_weekly_check()',
$old$    public.e21_l7_plan(false, null) -> 'counts'];
$old$,
$new$    public.e21_l7_plan(false, null) -> 'counts',
    e21_private.retention_run_e04_plan(false, null)];
$new$)
  ) v(sig, old_text, new_text)
  loop
    select pg_get_functiondef(p.oid), p.proowner::text || coalesce(p.proacl::text, '-') into v_def, v_acl
      from pg_proc p where p.oid = r.sig::regprocedure;
    if length(v_def) - length(replace(v_def, r.old_text, '')) <> length(r.old_text) then
      raise exception 'E04 5c Migration: % weicht vom erwarteten Stand ab (Textstelle nicht genau einmal gefunden)', r.sig;
    end if;
    execute replace(v_def, r.old_text, r.new_text);
    if (select p.proowner::text || coalesce(p.proacl::text, '-') from pg_proc p where p.oid = r.sig::regprocedure) is distinct from v_acl then
      raise exception 'E04 5c Migration: Rechte von % verändert', r.sig;
    end if;
  end loop;
end;
$patch$;

commit;
