-- PROD-Fassung von 20261227125210_e04_paket_5a_season_plan_dev.sql (Ziel: Supabase PROD qdugtpzgefpswnnqbusd).
-- Rumpf ab Zeile 3 identisch mit der DEV-Datei (siehe docs/prod-release/E04_PAKET_5_PROD_RELEASE_PLAN_2026-12-29.md).
-- E04 Paket 5a: Saisonplanung und gesammelter Wechsel zum Saisonbeginn (Datenbankteil)
-- Grundlage: docs/E04_TECHNIKKONZEPT_PAKET_5_SAISONPLANUNG.md (Abschnitte 3.1–3.3; T-25 bis T-34)
-- ENTWURF. Nur nach ausdrücklicher Freigabe ausführen, zuerst ausschließlich in Supabase DEV.
-- Setzt E24 2a, E04 1a–4a und E21 L7 voraus. Verändert keine bestehende Zeile.
-- Vorhandene Funktionen werden nicht neu geschrieben: Abschnitte 3 und 7 ändern einzelne Textstellen
-- und brechen ab, wenn eine Stelle nicht genau einmal vorkommt.

begin;

-- 0. Preflight ------------------------------------------------------------------
do $preflight$
begin
  if to_regclass('public.e04_club_season_closure_log') is null
     or to_regprocedure('public.e04_close_preview(uuid)') is null
     or to_regprocedure('public.e04_club_season_hints(uuid)') is null
     or to_regprocedure('public.e04_delete_club_season(uuid)') is null
     or to_regprocedure('public.e04_require_club_manager(uuid)') is null
     or to_regprocedure('public.e04_club_is_migrated(uuid)') is null
     or to_regprocedure('public.e04_today()') is null then
    raise exception 'E04 5a Preflight: Paket 1a bis 4a fehlt';
  end if;
  if to_regprocedure('public.e24_transfer_players(uuid[],uuid)') is null
     or to_regprocedure('public.e24_transfer_plan(uuid[],uuid,timestamptz)') is null
     or to_regprocedure('public.e24_person_player_ids(uuid)') is null
     or to_regclass('public.player_team_transfers') is null then
    raise exception 'E04 5a Preflight: E24 Paket 2a fehlt';
  end if;
  if to_regprocedure('e21_private.l7_null_allowed(jsonb,jsonb,text[])') is null then
    raise exception 'E04 5a Preflight: E21 L7 fehlt (Kontolöschung)';
  end if;
  if to_regclass('public.e04_season_plan_entries') is not null
     or to_regclass('public.e04_season_plan_log') is not null
     or to_regprocedure('public.e24_transfer_players_in_batch(uuid[],uuid,uuid)') is not null
     or exists (select 1 from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname like 'e04\_plan\_%')
     or exists (select 1 from pg_trigger where tgname in ('e04_teams_active_guard', 'e04_club_seasons_clear_plan')) then
    raise exception 'E04 5a Preflight: Objekte existieren bereits ganz oder teilweise; manueller Abgleich erforderlich';
  end if;
end;
$preflight$;

-- 1. Planung (Konzept 3.1) ----------------------------------------------------------
-- Keine Namen, keine Folgen, kein Zustand: Beides wird immer frisch berechnet. Verein und
-- Ausgangsmannschaft stehen über Saison und Spielereintrag fest (ein Eintrag wechselt nie die Mannschaft).
create table public.e04_season_plan_entries (
  club_season_id uuid not null references public.club_seasons(id) on delete restrict,
  player_id      uuid not null references public.players(id) on delete cascade,   -- verhindert nie eine Löschung (E21)
  to_team_id     uuid not null references public.teams(id) on delete cascade,
  created_at     timestamptz not null default now(),
  created_by     uuid references auth.users(id) on delete set null,
  updated_at     timestamptz not null default now(),
  updated_by     uuid references auth.users(id) on delete set null,
  primary key (club_season_id, player_id)
);
comment on table public.e04_season_plan_entries is
  'E04 5a: geplante Mannschaftswechsel zu einer Vereinssaison. Ändert nichts, bis der Vereinsadmin sie ausführt.';
create index e04_season_plan_entries_player_idx on public.e04_season_plan_entries (player_id);
create index e04_season_plan_entries_to_team_idx on public.e04_season_plan_entries (to_team_id);
alter table public.e04_season_plan_entries enable row level security;
revoke all on table public.e04_season_plan_entries from public, anon, authenticated, service_role;

-- 2. Protokoll der Ausführungen: für Nutzer weder lesbar noch schreibbar, unveränderbar ------------
create table public.e04_season_plan_log (
  id               uuid primary key default gen_random_uuid(),
  club_id          uuid not null references public.clubs(id) on delete restrict,
  club_season_id   uuid not null references public.club_seasons(id) on delete restrict,
  club_season_name text not null,
  executed_at      timestamptz not null default now(),
  executed_by      uuid references auth.users(id) on delete set null,
  batch_id         uuid not null unique,           -- Vorgangsnummer im Wechselprotokoll (E24)
  fingerprint      text not null,
  player_count     integer not null check (player_count > 0),
  moves            jsonb not null                  -- Anzahl je „von → nach“; keine Spielerdaten
);
create index e04_season_plan_log_season_idx on public.e04_season_plan_log (club_season_id);
create index e04_season_plan_log_club_idx on public.e04_season_plan_log (club_id, executed_at);
alter table public.e04_season_plan_log enable row level security;
revoke all on table public.e04_season_plan_log from public, anon, authenticated, service_role;

create function public.e04_reject_plan_log_mutation()
returns trigger
language plpgsql
set search_path to 'pg_catalog', 'public'
as $function$
begin
  raise exception 'Das Protokoll der Saisonwechsel ist unveränderbar.' using errcode = '55000';
end;
$function$;
revoke all on function public.e04_reject_plan_log_mutation() from public, anon, authenticated, service_role;
-- Einzige Ausnahme wie beim Abschlussprotokoll (4a): Leeren von „executed_by“ bei der Kontolöschung (E21 L7).
create trigger e04_plan_log_no_delete
  before delete on public.e04_season_plan_log
  for each row execute function public.e04_reject_plan_log_mutation();
create trigger e04_plan_log_no_update
  before update on public.e04_season_plan_log
  for each row when (not e21_private.l7_null_allowed(to_jsonb(old), to_jsonb(new), array['executed_by']))
  execute function public.e04_reject_plan_log_mutation();
create trigger e04_plan_log_no_truncate
  before truncate on public.e04_season_plan_log
  for each statement execute function public.e04_reject_plan_log_mutation();

-- 3. E24-Wechsel mit gemeinsamer Vorgangsnummer (T-32) ------------------------------------
-- Der vorhandene Ablauf wird wörtlich in eine interne Funktion übernommen. Geändert sind nur Name,
-- Vorgangsnummer von außen und „Rückkehrer zuerst“. Der bisherige Aufruf bleibt für die App gleich.
do $e24$
declare
  r record;
  v_def text := pg_get_functiondef('public.e24_transfer_players(uuid[],uuid)'::regprocedure);
begin
  for r in select * from (values
    ('FUNCTION public.e24_transfer_players(p_player_ids uuid[], p_target_team_id uuid)',
     'FUNCTION public.e24_transfer_players_in_batch(p_player_ids uuid[], p_target_team_id uuid, p_batch_id uuid)'),
    ('v_batch uuid := gen_random_uuid();', 'v_batch uuid := p_batch_id;'),
    ('order by (x ->> ''player_id'') loop', 'order by (x ->> ''kind'') <> ''return'', (x ->> ''player_id'') loop')
  ) v(old_text, new_text)
  loop
    if (length(v_def) - length(replace(v_def, r.old_text, ''))) <> length(r.old_text) then
      raise exception 'E04 5a Migration: e24_transfer_players weicht vom erwarteten Stand ab (Textstelle nicht genau einmal gefunden)';
    end if;
    v_def := replace(v_def, r.old_text, r.new_text);
  end loop;
  execute v_def;
end;
$e24$;
revoke all on function public.e24_transfer_players_in_batch(uuid[], uuid, uuid) from public, anon, authenticated, service_role;

create or replace function public.e24_transfer_players(p_player_ids uuid[], p_target_team_id uuid)
returns jsonb
language plpgsql
security definer
set search_path to 'pg_catalog', 'public'
as $function$
begin
  -- E04 Paket 5a: Ablauf unverändert in e24_transfer_players_in_batch; hier ein Vorgang je Aufruf.
  return public.e24_transfer_players_in_batch(p_player_ids, p_target_team_id, gen_random_uuid());
end;
$function$;

-- 4. Hilfen (nur intern) ----------------------------------------------------------------
-- Saison mit Rechteprüfung: Vereinsadmin bzw. Superadmin im Vereinskontext, überführt, nicht abgeschlossen
create function public.e04_plan_require_season(p_club_season_id uuid)
returns public.club_seasons
language plpgsql
stable
security definer
set search_path to 'pg_catalog', 'public'
as $function$
declare
  v_cs public.club_seasons%rowtype;
begin
  select * into v_cs from public.club_seasons where id = p_club_season_id;
  if not found then
    raise exception 'Diese Saison gibt es nicht.' using errcode = '42501';
  end if;
  perform public.e04_require_club_manager(v_cs.club_id);
  if not public.e04_club_is_migrated(v_cs.club_id) then
    raise exception 'Bitte überführe zuerst die bisherigen Saisons des Vereins.' using errcode = 'EA418';
  end if;
  if v_cs.closed_at is not null then
    raise exception 'Diese Saison ist abgeschlossen und kann nicht mehr geändert werden.' using errcode = 'EA409';
  end if;
  return v_cs;
end;
$function$;
revoke all on function public.e04_plan_require_season(uuid) from public, anon, authenticated, service_role;

-- Planbar sind die laufende und die nächste Saison (T-28)
create function public.e04_plan_is_plannable(p_club_season_id uuid)
returns boolean
language sql
stable
security definer
set search_path to 'pg_catalog', 'public'
as $function$
  select coalesce((
    select cs.closed_at is null and cs.end_date >= public.e04_today()
           and not exists (select 1 from public.club_seasons o
                            where o.club_id = cs.club_id and o.start_date > public.e04_today()
                              and o.start_date < cs.start_date)
      from public.club_seasons cs where cs.id = p_club_season_id), false);
$function$;
revoke all on function public.e04_plan_is_plannable(uuid) from public, anon, authenticated, service_role;

-- Einträge einer Saison mit frisch berechnetem Zustand (Konzept 3.6, T-26). code = null: ausführbar.
create function public.e04_plan_rows(p_club_season_id uuid)
returns table (player_id uuid, player_name text, from_team_id uuid, from_team_name text,
               to_team_id uuid, to_team_name text,
               current_player_id uuid, current_team_id uuid, current_team_name text, code text)
language sql
stable
security definer
set search_path to 'pg_catalog', 'public'
as $function$
  select p.id,
         coalesce(nullif(btrim(concat_ws(' ', p.first_name, p.last_name)), ''), nullif(btrim(p.name), ''), 'Spieler ohne Namen'),
         ft.id, ft.name, tt.id, tt.name, cur.id, cur.team_id, cur.team_name,
         case
           when p.active is not true and cur.team_id = e.to_team_id then 'already_in_target'
           when p.active is not true and cur.id is not null then 'moved'
           when p.active is not true then 'player_inactive'
           when tt.active is not true or tt.club_id is distinct from cs.club_id then 'target_inactive'
           when exists (select 1 from public.training_suspensions s
                          join public.matchdays md on md.id = s.intended_matchday_id
                         where s.team_id = p.team_id and s.player_id = p.id
                           and s.status = 'open' and md.status = 'done') then 'suspension_matchday_not_processed'
         end
    from public.e04_season_plan_entries e
    join public.club_seasons cs on cs.id = e.club_season_id
    join public.players p on p.id = e.player_id
    join public.teams ft on ft.id = p.team_id
    join public.teams tt on tt.id = e.to_team_id
    -- Inzwischen normal gewechselt: der heute aktive Eintrag derselben Person
    left join lateral (
      select p2.id, p2.team_id, t2.name as team_name
        from public.players p2 join public.teams t2 on t2.id = p2.team_id
       where p.active is not true and p2.active and p2.id <> p.id
         and p2.id in (select public.e24_person_player_ids(p.id))
       order by p2.id limit 1) cur on true
   where e.club_season_id = p_club_season_id;
$function$;
revoke all on function public.e04_plan_rows(uuid) from public, anon, authenticated, service_role;

-- Frühere, beendete und noch nicht abgeschlossene Saison: Grundlage der Empfehlung „erst abschließen“ (T-25)
create function public.e04_plan_open_previous(p_club_season_id uuid)
returns jsonb
language sql
stable
security definer
set search_path to 'pg_catalog', 'public'
as $function$
  select jsonb_build_object('club_season_id', o.id, 'name', o.name, 'end_date', o.end_date)
    from public.club_seasons cs
    join public.club_seasons o on o.club_id = cs.club_id and o.end_date < cs.start_date and o.closed_at is null
   where cs.id = p_club_season_id
   order by o.end_date desc limit 1;
$function$;
revoke all on function public.e04_plan_open_previous(uuid) from public, anon, authenticated, service_role;

-- Vorschau-Inhalt: je Zielmannschaft die Folgen aus dem E24-Plan, dazu alle Hindernisse.
-- Der Prüfwert enthält nur: wer, von wo, nach wo, ob es geht. Keine Zahl der Zusagen und Nominierungen.
create function public.e04_plan_evaluate(p_club_season_id uuid, p_at timestamptz)
returns jsonb
language plpgsql
stable
security definer
set search_path to 'pg_catalog', 'public'
as $function$
declare
  v_t record;
  v_plan jsonb;
  v_ok jsonb;
  v_targets jsonb := '[]'::jsonb;
  v_blocked jsonb;
  v_check text[];
  v_count integer;
begin
  select count(*)::integer,
         coalesce(jsonb_agg(to_jsonb(r) order by r.player_name, r.player_id) filter (where r.code is not null), '[]'::jsonb),
         coalesce(array_agg(concat_ws('|', r.player_id, r.from_team_id, r.to_team_id, r.code)) filter (where r.code is not null), '{}')
    into v_count, v_blocked, v_check
    from public.e04_plan_rows(p_club_season_id) r;

  for v_t in
    select r.to_team_id, r.to_team_name, array_agg(r.player_id order by r.player_id) as ids
      from public.e04_plan_rows(p_club_season_id) r
     where r.code is null group by r.to_team_id, r.to_team_name order by r.to_team_name, r.to_team_id
  loop
    v_plan := public.e24_transfer_plan(v_t.ids, v_t.to_team_id, p_at);
    select coalesce(jsonb_agg(x order by x->>'player_name', x->>'player_id') filter (where jsonb_array_length(x->'errors') = 0), '[]'::jsonb),
           v_blocked || coalesce(jsonb_agg(jsonb_build_object(
               'player_id', x->'player_id', 'player_name', x->'player_name',
               'from_team_id', x->'from_team_id', 'from_team_name', x->'from_team_name',
               'to_team_id', v_t.to_team_id, 'to_team_name', v_t.to_team_name,
               'current_player_id', null, 'current_team_id', null, 'current_team_name', null,
               'code', x->'errors'->0) order by x->>'player_name', x->>'player_id')
             filter (where jsonb_array_length(x->'errors') > 0), '[]'::jsonb),
           v_check || array_agg(concat_ws('|', x->>'player_id', x->>'from_team_id', v_t.to_team_id, x->>'kind', x->'errors'->>0))
      into v_ok, v_blocked, v_check
      from jsonb_array_elements(v_plan->'players') x;
    if jsonb_array_length(v_ok) > 0 then
      v_targets := v_targets || jsonb_build_object('team_id', v_t.to_team_id, 'team_name', v_t.to_team_name, 'players', v_ok);
    end if;
  end loop;

  return jsonb_build_object(
    'count', v_count, 'targets', v_targets, 'blocked', v_blocked,
    'fingerprint', md5(p_club_season_id::text || (select coalesce(string_agg(c, E'\n' order by c collate "C"), '') from unnest(v_check) c)));
end;
$function$;
revoke all on function public.e04_plan_evaluate(uuid, timestamptz) from public, anon, authenticated, service_role;

-- 5. Planen (Vereinsadmin; Konzept 3.2, R-14) --------------------------------------------------
create function public.e04_plan_get(p_club_season_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path to 'pg_catalog', 'public'
as $function$
declare
  v_cs public.club_seasons%rowtype;
begin
  v_cs := public.e04_plan_require_season(p_club_season_id);
  return jsonb_build_object(
    'club_season_id', v_cs.id, 'name', v_cs.name, 'start_date', v_cs.start_date, 'end_date', v_cs.end_date,
    'can_plan', public.e04_plan_is_plannable(v_cs.id),
    'started', public.e04_today() >= v_cs.start_date,
    'entries', (select coalesce(jsonb_agg(to_jsonb(r) order by r.to_team_name, r.to_team_id, r.player_name, r.player_id), '[]'::jsonb)
                  from public.e04_plan_rows(v_cs.id) r));
end;
$function$;
revoke all on function public.e04_plan_get(uuid) from public, anon;
grant execute on function public.e04_plan_get(uuid) to authenticated;

create function public.e04_plan_set(p_club_season_id uuid, p_player_ids uuid[], p_to_team_id uuid)
returns integer
language plpgsql
security definer
set search_path to 'pg_catalog', 'public'
as $function$
declare
  v_cs public.club_seasons%rowtype;
  v_ids uuid[];
  v_n integer;
begin
  v_cs := public.e04_plan_require_season(p_club_season_id);
  perform pg_advisory_xact_lock(hashtextextended('e04_club_seasons:' || v_cs.club_id::text, 0));
  v_cs := public.e04_plan_require_season(p_club_season_id);
  if not public.e04_plan_is_plannable(v_cs.id) then
    raise exception 'Wechsel kannst Du nur für die laufende und die nächste Saison planen.' using errcode = 'EA419';
  end if;
  select coalesce(array_agg(distinct x), '{}') into v_ids from unnest(p_player_ids) x where x is not null;
  if cardinality(v_ids) = 0 then
    raise exception 'Bitte wähle mindestens einen Spieler aus.' using errcode = '22023';
  end if;
  if not exists (select 1 from public.teams t where t.id = p_to_team_id and t.club_id = v_cs.club_id and t.active) then
    raise exception 'Diese Mannschaft gibt es im Verein nicht oder sie ist nicht aktiv.' using errcode = 'EA421';
  end if;
  select count(*) into v_n
    from public.players p join public.teams t on t.id = p.team_id
   where p.id = any(v_ids) and p.active and t.club_id = v_cs.club_id and p.team_id <> p_to_team_id;
  if v_n <> cardinality(v_ids) then
    raise exception 'Mindestens ein Spieler ist nicht mehr im Kader oder schon in dieser Mannschaft. Bitte lade die Planung neu.' using errcode = 'EA420';
  end if;
  -- „Planung übernehmen“ (3.6): Je Person gibt es höchstens einen Eintrag, auch nach einem normalen Wechsel.
  delete from public.e04_season_plan_entries e
   using unnest(v_ids) x(id)
   where e.club_season_id = v_cs.id and e.player_id <> x.id
     and e.player_id in (select public.e24_person_player_ids(x.id));
  insert into public.e04_season_plan_entries as e (club_season_id, player_id, to_team_id, created_by, updated_by)
  select v_cs.id, x.id, p_to_team_id, auth.uid(), auth.uid() from unnest(v_ids) x(id)
  on conflict (club_season_id, player_id) do update
    set to_team_id = excluded.to_team_id, updated_at = now(), updated_by = excluded.updated_by
    where e.to_team_id is distinct from excluded.to_team_id;
  return cardinality(v_ids);
end;
$function$;
revoke all on function public.e04_plan_set(uuid, uuid[], uuid) from public, anon;
grant execute on function public.e04_plan_set(uuid, uuid[], uuid) to authenticated;

create function public.e04_plan_remove(p_club_season_id uuid, p_player_ids uuid[])
returns integer
language plpgsql
security definer
set search_path to 'pg_catalog', 'public'
as $function$
declare
  v_cs public.club_seasons%rowtype;
  v_n integer;
begin
  v_cs := public.e04_plan_require_season(p_club_season_id);
  perform pg_advisory_xact_lock(hashtextextended('e04_club_seasons:' || v_cs.club_id::text, 0));
  v_cs := public.e04_plan_require_season(p_club_season_id);
  delete from public.e04_season_plan_entries e where e.club_season_id = v_cs.id and e.player_id = any(p_player_ids);
  get diagnostics v_n = row_count;
  return v_n;
end;
$function$;
revoke all on function public.e04_plan_remove(uuid, uuid[]) from public, anon;
grant execute on function public.e04_plan_remove(uuid, uuid[]) to authenticated;

-- 6. Vorschau und Ausführung (Konzept 3.2, R-15, AK-12) -------------------------------------------
create function public.e04_plan_preview(p_club_season_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path to 'pg_catalog', 'public'
as $function$
declare
  v_cs public.club_seasons%rowtype;
  v_eval jsonb;
begin
  v_cs := public.e04_plan_require_season(p_club_season_id);
  v_eval := public.e04_plan_evaluate(v_cs.id, now());
  return v_eval || jsonb_build_object(
    'club_season_id', v_cs.id, 'name', v_cs.name, 'earliest_date', v_cs.start_date,
    'previous_season_open', public.e04_plan_open_previous(v_cs.id),
    'can_execute', public.e04_today() >= v_cs.start_date and (v_eval->>'count')::int > 0
                   and jsonb_array_length(v_eval->'blocked') = 0);
end;
$function$;
revoke all on function public.e04_plan_preview(uuid) from public, anon;
grant execute on function public.e04_plan_preview(uuid) to authenticated;

create function public.e04_plan_execute(p_club_season_id uuid, p_fingerprint text)
returns jsonb
language plpgsql
security definer
set search_path to 'pg_catalog', 'public'
as $function$
declare
  v_cs public.club_seasons%rowtype;
  v_eval jsonb;
  v_batch uuid := gen_random_uuid();
  v_target jsonb;
  v_ids uuid[];
  v_result jsonb;
  v_players jsonb := '[]'::jsonb;
  v_moves jsonb;
  v_n integer;
begin
  v_cs := public.e04_plan_require_season(p_club_season_id);
  -- Dieselbe Sperre wie Planung, Saisonverwaltung und Abschluss: nichts davon läuft gleichzeitig.
  perform pg_advisory_xact_lock(hashtextextended('e04_club_seasons:' || v_cs.club_id::text, 0));
  v_cs := public.e04_plan_require_season(p_club_season_id);
  if public.e04_today() < v_cs.start_date then
    raise exception 'Diese Wechsel kannst Du frühestens am % ausführen.', to_char(v_cs.start_date, 'DD.MM.YYYY') using errcode = 'EA422';
  end if;
  -- Alle Einträge der beteiligten Personen in fester Reihenfolge sperren (wie E24), dann die Zielmannschaften
  perform 1 from public.players p
    where p.id in (select public.e24_person_player_ids(e.player_id) from public.e04_season_plan_entries e where e.club_season_id = v_cs.id)
    order by p.id for update;
  perform 1 from public.teams t
    where t.id in (select e.to_team_id from public.e04_season_plan_entries e where e.club_season_id = v_cs.id)
    order by t.id for share;

  v_eval := public.e04_plan_evaluate(v_cs.id, now());
  v_n := (v_eval->>'count')::int;
  if v_n = 0 then
    raise exception 'Für diese Saison stehen keine geplanten Wechsel aus.' using errcode = 'EA424';
  end if;
  if p_fingerprint is null or v_eval->>'fingerprint' <> p_fingerprint then
    raise exception 'Seit der Vorschau hat sich etwas geändert. Bitte sieh Dir die Vorschau noch einmal an.' using errcode = 'EA412';
  end if;
  if jsonb_array_length(v_eval->'blocked') > 0 then
    raise exception 'Mindestens ein geplanter Wechsel ist nicht möglich. Es wurde kein Spieler gewechselt.' using errcode = 'EA423';
  end if;

  for v_target in select x from jsonb_array_elements(v_eval->'targets') x loop
    select array_agg((p->>'player_id')::uuid) into v_ids from jsonb_array_elements(v_target->'players') p;
    v_result := public.e24_transfer_players_in_batch(v_ids, (v_target->>'team_id')::uuid, v_batch);
    v_players := v_players || (select jsonb_agg(p || jsonb_build_object('to_team_id', v_target->'team_id'))
                                 from jsonb_array_elements(v_result->'players') p);
  end loop;
  if jsonb_array_length(v_players) <> v_n then
    raise exception 'E04 5a: Anzahl der Wechsel weicht von der Planung ab';
  end if;

  select jsonb_agg(jsonb_build_object('from_team_id', m.from_team_id, 'from_team_name', m.from_team_name,
                                      'to_team_id', m.to_team_id, 'to_team_name', m.to_team_name, 'count', m.n)
                   order by m.from_team_name, m.from_team_id, m.to_team_name, m.to_team_id)
    into v_moves
    from (select from_team_id, from_team_name, to_team_id, to_team_name, count(*) as n
            from public.player_team_transfers where batch_id = v_batch group by 1, 2, 3, 4) m;
  insert into public.e04_season_plan_log(club_id, club_season_id, club_season_name, executed_by, batch_id, fingerprint, player_count, moves)
  values (v_cs.club_id, v_cs.id, v_cs.name, auth.uid(), v_batch, p_fingerprint, v_n, v_moves);
  -- T-30: Ausgeführte Einträge verschwinden sofort. Was passiert ist, steht in den Protokollen.
  delete from public.e04_season_plan_entries where club_season_id = v_cs.id;

  return jsonb_build_object('batch_id', v_batch, 'transferred_at', now(), 'club_season_id', v_cs.id, 'name', v_cs.name,
                            'count', v_n, 'moves', v_moves, 'players', v_players);
end;
$function$;
revoke all on function public.e04_plan_execute(uuid, text) from public, anon;
grant execute on function public.e04_plan_execute(uuid, text) to authenticated;

-- Nur lesen, für Trainer und Mannschaftsadmins der Mannschaft (T-29, T-34): Name und Mannschaft der
-- geplanten Ab- und Zugänge. Keine Kennungen, keine Hindernisse, keine anderen Mannschaften.
create function public.e04_plan_team(p_team_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path to 'pg_catalog', 'public'
as $function$
begin
  if auth.uid() is null or p_team_id is null
     or not (exists (select 1 from public.team_member_roles r
                      where r.team_id = p_team_id and r.user_id = auth.uid() and r.role in ('trainer', 'admin'))
             or public.has_selected_team_context(p_team_id)) then
    raise exception 'Keine Berechtigung für diese Mannschaft.' using errcode = '42501';
  end if;
  return coalesce((
    select jsonb_agg(jsonb_build_object('club_season_id', cs.id, 'name', cs.name, 'start_date', cs.start_date,
                                        'leaving', x.leaving, 'joining', x.joining) order by cs.start_date)
      from public.teams t
      join public.club_seasons cs on cs.club_id = t.club_id and cs.closed_at is null
      cross join lateral (
        select coalesce(jsonb_agg(jsonb_build_object('player_name', r.player_name, 'team_name', r.to_team_name)
                                  order by r.player_name, r.player_id) filter (where r.from_team_id = t.id), '[]'::jsonb) as leaving,
               coalesce(jsonb_agg(jsonb_build_object('player_name', r.player_name, 'team_name', r.from_team_name)
                                  order by r.player_name, r.player_id) filter (where r.to_team_id = t.id), '[]'::jsonb) as joining,
               count(*) as n
          from public.e04_plan_rows(cs.id) r
         where r.code is null and t.id in (r.from_team_id, r.to_team_id)) x
     where t.id = p_team_id and x.n > 0), '[]'::jsonb);
end;
$function$;
revoke all on function public.e04_plan_team(uuid) from public, anon;
grant execute on function public.e04_plan_team(uuid) to authenticated;

-- 7. Bestehende E04-Funktionen: je genau eine Textstelle ändern (Technik wie 4a) --------------------
do $patch$
declare
  r record;
  v_def text;
  v_acl_before text;
  v_acl_after text;
begin
  for r in select * from (values
    -- Abschluss-Vorschau: geplante Wechsel als Hinweis, nicht im Prüfwert (R-10, AK-08)
    ('public.e04_close_preview(uuid)',
$old$    'fingerprint', md5(v_plan::text));
$old$,
$new$    'fingerprint', md5(v_plan::text),
    'planned_transfers', (select coalesce(jsonb_agg(jsonb_build_object('team_id', x.from_team_id, 'count', x.n) order by x.from_team_id), '[]'::jsonb)  -- E04 Paket 5a
       from (select r.from_team_id, count(*) as n
               from public.club_seasons c cross join lateral public.e04_plan_rows(c.id) r
              where c.club_id = v_cs.club_id and c.closed_at is null and c.start_date > v_cs.end_date
                and (r.code is null or r.code not in ('already_in_target', 'moved', 'player_inactive'))
              group by r.from_team_id) x),
    'expiring_plan_entries', (select count(*) from public.e04_season_plan_entries e where e.club_season_id = v_cs.id));
$new$),
    -- Hinweis „geplante Wechsel stehen aus“ ab dem ersten Tag der Saison (AK-12, R-21)
    ('public.e04_club_season_hints(uuid)',
$old$  return v_hints;
$old$,
$new$  v_hints := v_hints || coalesce((  -- E04 Paket 5a
    select jsonb_agg(jsonb_build_object('code', 'planned_transfers_due', 'club_season_id', c.id, 'season_name', c.name,
                                        'start_date', c.start_date, 'count', x.n, 'blocked', x.blocked) order by c.start_date)
      from public.club_seasons c
      cross join lateral (select count(*) as n, count(r.code) as blocked from public.e04_plan_rows(c.id) r) x
     where c.club_id = p_club_id and c.start_date <= v_today and c.closed_at is null and x.n > 0), '[]'::jsonb);
  return v_hints;
$new$),
    -- Saison mit Planung oder Ausführungsprotokoll nicht löschen
    ('public.e04_delete_club_season(uuid)',
$old$  delete from public.club_seasons where id = p_id;
$old$,
$new$  if exists (select 1 from public.e04_season_plan_entries e where e.club_season_id = p_id) then  -- E04 Paket 5a
    raise exception 'Für diese Saison sind Wechsel geplant. Entferne sie zuerst aus der Planung.' using errcode = 'EA426';
  end if;
  if exists (select 1 from public.e04_season_plan_log l where l.club_season_id = p_id) then
    raise exception 'Diese Saison wird schon verwendet und kann nicht gelöscht werden.' using errcode = 'EA410';
  end if;
  delete from public.club_seasons where id = p_id;
$new$)
  ) v(sig, old_text, new_text)
  loop
    select pg_get_functiondef(p.oid), p.proowner::text || coalesce(p.proacl::text, '-') into v_def, v_acl_before
      from pg_proc p where p.oid = r.sig::regprocedure;
    if (length(v_def) - length(replace(v_def, r.old_text, ''))) <> length(r.old_text) then
      raise exception 'E04 5a Migration: % weicht vom erwarteten Stand ab (Textstelle nicht genau einmal gefunden)', r.sig;
    end if;
    execute replace(v_def, r.old_text, r.new_text);
    select p.proowner::text || coalesce(p.proacl::text, '-') into v_acl_after
      from pg_proc p where p.oid = r.sig::regprocedure;
    if v_acl_after is distinct from v_acl_before then
      raise exception 'E04 5a Migration: Rechte von % verändert', r.sig;
    end if;
  end loop;
end;
$patch$;

-- 8. Nicht ausgeführte Einträge verschwinden beim Abschluss der geplanten Saison (T-30) ---------------
create function public.e04_club_seasons_clear_plan()
returns trigger
language plpgsql
security definer
set search_path to 'pg_catalog', 'public'
as $function$
begin
  delete from public.e04_season_plan_entries where club_season_id = new.id;
  return null;
end;
$function$;
revoke all on function public.e04_club_seasons_clear_plan() from public, anon, authenticated, service_role;
create trigger e04_club_seasons_clear_plan
  after update of closed_at on public.club_seasons
  for each row when (old.closed_at is null and new.closed_at is not null)
  execute function public.e04_club_seasons_clear_plan();

-- 9. Mannschaft stilllegen (R-18, AK-14, T-31) --------------------------------------------------
-- Gilt für jeden Weg, auch für direkte Änderungen an der Tabelle. „remove_team“ bleibt unverändert.
create function public.e04_teams_active_guard()
returns trigger
language plpgsql
security definer
set search_path to 'pg_catalog', 'public'
as $function$
declare
  v_n integer;
begin
  -- T-35: „aktiv“ ändert nur, wer den Verein verwaltet (wie in remove_team). Ohne Anmeldung
  -- (Systemwege) gilt nur die Prüfung auf aktive Spieler.
  if auth.uid() is not null and not public.can_manage_club_context(old.club_id) then
    raise exception 'Nur der Vereinsadmin kann eine Mannschaft stilllegen oder wieder aktivieren.' using errcode = '42501';
  end if;
  if old.active and new.active is not true then
    select count(*) into v_n from public.players p where p.team_id = old.id and p.active;
    if v_n > 0 then
      raise exception 'In dieser Mannschaft % noch % aktive% Spieler. Sie kann erst ohne aktive Spieler stillgelegt werden.',
        case when v_n = 1 then 'ist' else 'sind' end, v_n, case when v_n = 1 then 'r' else '' end using errcode = 'EA425';
    end if;
  end if;
  return new;
end;
$function$;
revoke all on function public.e04_teams_active_guard() from public, anon, authenticated, service_role;
create trigger e04_teams_active_guard
  before update of active on public.teams
  for each row when (old.active is distinct from new.active)
  execute function public.e04_teams_active_guard();

-- 10. Postflight -------------------------------------------------------------------
do $postflight$
declare
  f text;
begin
  foreach f in array array['e04_plan_get(uuid)', 'e04_plan_set(uuid,uuid[],uuid)', 'e04_plan_remove(uuid,uuid[])',
                           'e04_plan_preview(uuid)', 'e04_plan_execute(uuid,text)', 'e04_plan_team(uuid)',
                           'e24_transfer_players(uuid[],uuid)'] loop
    if not has_function_privilege('authenticated', 'public.' || f, 'execute')
       or has_function_privilege('anon', 'public.' || f, 'execute') then
      raise exception 'E04 5a Postflight: Rechte von % weichen ab', f;
    end if;
  end loop;
  foreach f in array array['e24_transfer_players_in_batch(uuid[],uuid,uuid)', 'e04_plan_rows(uuid)', 'e04_plan_evaluate(uuid,timestamptz)',
                           'e04_plan_require_season(uuid)', 'e04_plan_is_plannable(uuid)', 'e04_plan_open_previous(uuid)'] loop
    if has_function_privilege('authenticated', 'public.' || f, 'execute')
       or has_function_privilege('anon', 'public.' || f, 'execute') then
      raise exception 'E04 5a Postflight: interne Funktion % ist aufrufbar', f;
    end if;
  end loop;
  foreach f in array array['e04_season_plan_entries', 'e04_season_plan_log'] loop
    if has_table_privilege('authenticated', 'public.' || f, 'select,insert,update,delete')
       or has_table_privilege('anon', 'public.' || f, 'select,insert,update,delete')
       or has_table_privilege('service_role', 'public.' || f, 'select,insert,update,delete') then
      raise exception 'E04 5a Postflight: Tabellenrechte von % weichen ab', f;
    end if;
  end loop;
end;
$postflight$;

commit;
