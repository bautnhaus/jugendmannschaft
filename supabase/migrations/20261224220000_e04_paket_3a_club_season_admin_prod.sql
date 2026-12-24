-- PROD-Fassung von 20261223153513_e04_paket_3a_club_season_admin_dev.sql (Ziel: Supabase PROD qdugtpzgefpswnnqbusd).
-- Rumpf ab Zeile 3 identisch mit der DEV-Datei (siehe docs/prod-release/E04_PAKET_3_PROD_RELEASE_PLAN_2026-12-24.md).
-- E04 Paket 3a: Saisonverwaltung im Verein, Hinweise und Überführung des Altbestands (Datenbankteil)
-- Grundlage: docs/E04_TECHNIKKONZEPT_PAKET_3_UEBERFUEHRUNG.md (Abschnitte 3, 5, 6; T-14 bis T-17)
-- ENTWURF. Nur nach ausdrücklicher Freigabe ausführen, zuerst ausschließlich in Supabase DEV.
-- Ohne Wirkung für Nutzer, solange niemand die neuen Funktionen aufruft (App folgt mit 3b).
-- Verändert keine bestehende Zeile.

begin;

-- 0. Preflight ------------------------------------------------------------------
do $preflight$
begin
  if to_regclass('public.club_seasons') is null or to_regclass('public.club_season_migration') is null
     or to_regprocedure('public.e04_ensure_team_season(uuid,uuid)') is null
     or to_regprocedure('public.e04_club_is_migrated(uuid)') is null
     or to_regprocedure('public.can_manage_club_context(uuid)') is null
     or not exists (select 1 from pg_trigger where tgname = 'e04_seasons_migrated_guard') then
    raise exception 'E04 3a Preflight: Paket 1a/2a fehlt';
  end if;
  if to_regclass('public.e04_club_migration_log') is not null
     or to_regprocedure('public.e04_create_club_season(uuid,text,date,date)') is not null
     or to_regprocedure('public.e04_migration_plan(uuid)') is not null
     or to_regprocedure('public.e04_active_after(uuid,uuid,uuid,uuid,jsonb)') is not null
     or exists (select 1 from pg_trigger where tgname = 'e04_seasons_linked_delete_guard') then
    raise exception 'E04 3a Preflight: Objekte existieren bereits ganz oder teilweise; manueller Abgleich erforderlich';
  end if;
  -- Spalten der E05-Tabellen, die für den Schutz nach Konzept 3.4 gelesen werden
  if (select count(*) from information_schema.columns where table_schema = 'public' and (table_name, column_name) in (
        ('training_behavior_events','season_id'), ('training_behavior_events','training_id'), ('training_behavior_events','team_id'),
        ('training_suspensions','season_id'), ('training_suspensions','intended_matchday_id'),
        ('training_suspensions','served_matchday_id'), ('training_suspensions','team_id'),
        ('matchday_early_suspension_resets','season_id'), ('matchday_early_suspension_resets','matchday_id'),
        ('matchday_early_suspension_resets','team_id'), ('team_season_closure_audit','season_id'))) <> 11 then
    raise exception 'E04 3a Preflight: E05-Spalten weichen vom erwarteten Stand ab';
  end if;
end;
$preflight$;

create temporary table e04_3a_before on commit drop as
  select 'seasons' as t, md5(string_agg(x::text, '|' order by x.id)) as h, count(*) as n from public.seasons x
  union all select 'club_seasons', md5(string_agg(x::text, '|' order by x.id)), count(*) from public.club_seasons x
  union all select 'trainings', md5(string_agg(x::text, '|' order by x.id)), count(*) from public.trainings x
  union all select 'matchdays', md5(string_agg(x::text, '|' order by x.id)), count(*) from public.matchdays x
  union all select 'club_season_migration', md5(string_agg(x::text, '|' order by x.club_id)), count(*) from public.club_season_migration x;

-- 1. Protokoll der Überführung (T-16): nur Systemweg, für Nutzer weder lesbar noch schreibbar ----
create table public.e04_club_migration_log (
  id                 uuid primary key default gen_random_uuid(),
  club_id            uuid not null references public.clubs(id) on delete restrict,
  migrated_at        timestamptz not null default now(),
  migrated_by        uuid references auth.users(id) on delete set null,
  fingerprint        text not null,
  before_state       jsonb not null,   -- Termine (Art, ID, bisherige Saison) und Mannschaftssaisons vorher
  created_seasons    uuid[] not null default '{}',
  summary            jsonb not null,
  reverted_at        timestamptz
);
create index e04_club_migration_log_club_idx on public.e04_club_migration_log (club_id, migrated_at);
alter table public.e04_club_migration_log enable row level security;
revoke all on table public.e04_club_migration_log from public, anon, authenticated, service_role;

-- 2. Hilfen -----------------------------------------------------------------------
create function public.e04_require_club_manager(p_club_id uuid)
returns void
language plpgsql
stable
security definer
set search_path to 'pg_catalog', 'public'
as $function$
begin
  if auth.uid() is null or p_club_id is null or not public.can_manage_club_context(p_club_id) then
    raise exception 'Nur der Vereinsadmin kann die Saisons des Vereins verwalten.' using errcode = '42501';
  end if;
end;
$function$;
revoke all on function public.e04_require_club_manager(uuid) from public, anon, authenticated;

create function public.e04_today()
returns date
language sql
stable
set search_path to 'pg_catalog'
as $function$
  select (now() at time zone 'Europe/Berlin')::date;
$function$;
revoke all on function public.e04_today() from public, anon, authenticated;

-- Gemeinsame Prüfung für Anlegen und Ändern (Name, Zeitraum, Überschneidung)
create function public.e04_check_club_season(p_club_id uuid, p_id uuid, p_name text, p_start date, p_end date)
returns void
language plpgsql
stable
security definer
set search_path to 'pg_catalog', 'public'
as $function$
begin
  if p_name is null or btrim(p_name) = '' or length(btrim(p_name)) > 60 then
    raise exception 'Bitte gib der Saison einen Namen (höchstens 60 Zeichen).' using errcode = '22023';
  end if;
  if p_start is null or p_end is null or p_start > p_end then
    raise exception 'Der Start der Saison muss vor ihrem Ende liegen.' using errcode = '22023';
  end if;
  if exists (select 1 from public.club_seasons cs
              where cs.club_id = p_club_id and cs.id is distinct from p_id
                and lower(cs.name) = lower(btrim(p_name))) then
    raise exception 'Eine Saison mit diesem Namen gibt es im Verein schon.' using errcode = 'EA413';
  end if;
  if exists (select 1 from public.club_seasons cs
              where cs.club_id = p_club_id and cs.id is distinct from p_id
                and cs.start_date <= p_end and cs.end_date >= p_start) then
    raise exception 'Diese Saison überschneidet sich mit einer anderen Saison des Vereins.' using errcode = 'EA407';
  end if;
end;
$function$;
revoke all on function public.e04_check_club_season(uuid, uuid, text, date, date) from public, anon, authenticated;

-- 3. Saisons verwalten (Konzept 3.1, R-01, R-06, R-07, T-17) -----------------------------
create function public.e04_create_club_season(p_club_id uuid, p_name text, p_start date, p_end date)
returns uuid
language plpgsql
security definer
set search_path to 'pg_catalog', 'public'
as $function$
declare
  v_id uuid;
begin
  perform public.e04_require_club_manager(p_club_id);
  perform pg_advisory_xact_lock(hashtextextended('e04_club_seasons:' || p_club_id::text, 0));
  perform public.e04_check_club_season(p_club_id, null, p_name, p_start, p_end);
  insert into public.club_seasons(club_id, name, start_date, end_date, created_by)
  values (p_club_id, btrim(p_name), p_start, p_end, auth.uid())
  returning id into v_id;
  return v_id;
end;
$function$;
revoke all on function public.e04_create_club_season(uuid, text, date, date) from public, anon;
grant execute on function public.e04_create_club_season(uuid, text, date, date) to authenticated;

create function public.e04_update_club_season(p_id uuid, p_name text, p_start date, p_end date)
returns void
language plpgsql
security definer
set search_path to 'pg_catalog', 'public'
as $function$
declare
  v_cs public.club_seasons%rowtype;
  v_outside integer;
  v_marker boolean;
begin
  select * into v_cs from public.club_seasons where id = p_id;
  if not found then
    raise exception 'Diese Saison gibt es nicht.' using errcode = '42501';
  end if;
  perform public.e04_require_club_manager(v_cs.club_id);
  perform pg_advisory_xact_lock(hashtextextended('e04_club_seasons:' || v_cs.club_id::text, 0));
  select * into v_cs from public.club_seasons where id = p_id for update;
  if v_cs.closed_at is not null then
    raise exception 'Diese Saison ist abgeschlossen und kann nicht mehr geändert werden.' using errcode = 'EA409';
  end if;
  perform public.e04_check_club_season(v_cs.club_id, p_id, p_name, p_start, p_end);
  -- R-07: Alle Termine der Saison bleiben darin (nur zugeordnete Termine; vor der Überführung keine).
  select count(*) into v_outside from (
    select t.training_date as d from public.trainings t join public.seasons s on s.id = t.season_id where s.club_season_id = p_id
    union all
    select m.match_date from public.matchdays m join public.seasons s on s.id = m.season_id where s.club_season_id = p_id) x
   where x.d < p_start or x.d > p_end;
  if v_outside > 0 then
    raise exception 'Ein Termin läge danach außerhalb der Saison. Passe Start oder Ende an.'
      using errcode = 'EA408';
  end if;
  -- T-17: Der Name wird an die zugeordneten Mannschaftssaisons weitergegeben.
  if btrim(p_name) is distinct from v_cs.name then
    if exists (select 1 from public.seasons s1
                 join public.seasons s2 on s2.team_id = s1.team_id and s2.id <> s1.id
                where s1.club_season_id = p_id and s2.name = btrim(p_name)) then
      raise exception 'Eine Mannschaft hat bereits eine Saison „%“, die keiner Vereinssaison zugeordnet ist. Bitte wende dich an deinen Vereinsadmin.', btrim(p_name)
        using errcode = 'EA405';
    end if;
  end if;
  update public.club_seasons set name = btrim(p_name), start_date = p_start, end_date = p_end where id = p_id;
  -- Start und Ende gibt der bestehende Trigger aus Paket 1 weiter; den Namen geben wir hier weiter.
  if exists (select 1 from public.seasons s where s.club_season_id = p_id and s.name <> btrim(p_name)) then
    v_marker := public.e04_internal_in_progress();
    if not v_marker then insert into public.e04_season_tx(txid) values (txid_current()); end if;
    update public.seasons set name = btrim(p_name) where club_season_id = p_id and name <> btrim(p_name);
    if not v_marker then delete from public.e04_season_tx where txid = txid_current(); end if;
  end if;
end;
$function$;
revoke all on function public.e04_update_club_season(uuid, text, date, date) from public, anon;
grant execute on function public.e04_update_club_season(uuid, text, date, date) to authenticated;

create function public.e04_delete_club_season(p_id uuid)
returns void
language plpgsql
security definer
set search_path to 'pg_catalog', 'public'
as $function$
declare
  v_cs public.club_seasons%rowtype;
begin
  select * into v_cs from public.club_seasons where id = p_id;
  if not found then
    raise exception 'Diese Saison gibt es nicht.' using errcode = '42501';
  end if;
  perform public.e04_require_club_manager(v_cs.club_id);
  perform pg_advisory_xact_lock(hashtextextended('e04_club_seasons:' || v_cs.club_id::text, 0));
  if v_cs.closed_at is not null then
    raise exception 'Diese Saison ist abgeschlossen und kann nicht mehr geändert werden.' using errcode = 'EA409';
  end if;
  -- T-17: nur, solange die Saison nie benutzt wurde (keine Mannschaftssaison zugeordnet)
  if exists (select 1 from public.seasons s where s.club_season_id = p_id) then
    raise exception 'Diese Saison wird schon verwendet und kann nicht gelöscht werden.' using errcode = 'EA410';
  end if;
  delete from public.club_seasons where id = p_id;
end;
$function$;
revoke all on function public.e04_delete_club_season(uuid) from public, anon;
grant execute on function public.e04_delete_club_season(uuid) to authenticated;

-- 4. Hinweise im Vereinsbereich (Konzept Abschnitt 5, R-21, E-20) -------------------------
create function public.e04_club_season_hints(p_club_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path to 'pg_catalog', 'public'
as $function$
declare
  v_today date := public.e04_today();
  v_cur public.club_seasons%rowtype;
  v_hints jsonb := '[]'::jsonb;
begin
  perform public.e04_require_club_manager(p_club_id);
  if not public.e04_club_is_migrated(p_club_id) then
    return jsonb_build_array(jsonb_build_object('code', 'not_migrated'));
  end if;
  select * into v_cur from public.club_seasons
   where club_id = p_club_id and v_today between start_date and end_date;
  if not found then
    v_hints := v_hints || jsonb_build_object('code', 'no_current_season');
  elsif v_cur.end_date - v_today <= 30
        and not exists (select 1 from public.club_seasons n
                         where n.club_id = p_club_id and n.start_date > v_cur.end_date) then
    v_hints := v_hints || jsonb_build_object('code', 'season_ending', 'club_season_id', v_cur.id,
                                             'season_name', v_cur.name, 'end_date', v_cur.end_date,
                                             'days_left', v_cur.end_date - v_today);
  end if;
  return v_hints;
end;
$function$;
revoke all on function public.e04_club_season_hints(uuid) from public, anon;
grant execute on function public.e04_club_season_hints(uuid) to authenticated;

-- 5. Plan der Überführung (Konzept 3.2–3.5), nur lesend, nur intern -------------------------
-- Zuordnung jeder Mannschaftssaison zu höchstens einer Vereinssaison, je Mannschaft und
-- Vereinssaison höchstens eine: 1. gleicher Name, 2. gleicher Name ohne Groß-/Kleinschreibung,
-- 3. die Vereinssaison mit den meisten ihrer Termine. Jeder Termin gehört danach zur Saison seines Datums.
create function public.e04_migration_plan(p_club_id uuid)
returns jsonb
language sql
stable
security definer
set search_path to 'pg_catalog', 'public'
as $function$
with
today as (select public.e04_today() as d),
cs as (
  select c.id, c.name, c.start_date as s, c.end_date as e, c.closed_at is not null as closed
    from public.club_seasons c where c.club_id = p_club_id),
tm as (select t.id, t.name from public.teams t where t.club_id = p_club_id),
ts as (
  select s.id, s.team_id, tm.name as team_name, s.name, s.start_date, s.end_date, s.is_active, s.club_season_id,
         exists (select 1 from public.team_season_closure_audit a where a.season_id = s.id) as closed
    from public.seasons s join tm on tm.id = s.team_id),
ev as (
  select 'training'::text as kind, t.id, t.team_id, t.training_date as d, t.season_id
    from public.trainings t join tm on tm.id = t.team_id
  union all
  select 'matchday', m.id, m.team_id, m.match_date, m.season_id
    from public.matchdays m join tm on tm.id = m.team_id),
evc as (
  select ev.*, (select cs.id from cs where ev.d between cs.s and cs.e order by cs.s limit 1) as cs_id from ev),
cand as (
  select ts.id as ts_id, ts.team_id, ts.club_season_id as cs_id, 0 as prio, 0::bigint as n
    from ts where ts.club_season_id is not null
  union all
  select ts.id, ts.team_id, cs.id, 1, 0 from ts join cs on cs.name = ts.name where ts.club_season_id is null
  union all
  select ts.id, ts.team_id, cs.id, 2, 0 from ts join cs on lower(cs.name) = lower(ts.name) and cs.name <> ts.name
   where ts.club_season_id is null
  union all
  select ts.id, ts.team_id, evc.cs_id, 3, count(*) from ts join evc on evc.season_id = ts.id and evc.cs_id is not null
   where ts.club_season_id is null group by ts.id, ts.team_id, evc.cs_id),
best_cs as (
  select distinct on (c.ts_id) c.* from cand c join cs on cs.id = c.cs_id
   order by c.ts_id, c.prio, c.n desc, cs.s, c.cs_id),
map as (
  select distinct on (b.team_id, b.cs_id) b.ts_id, b.team_id, b.cs_id
    from best_cs b order by b.team_id, b.cs_id, b.prio, b.n desc, b.ts_id),
evt as (
  select evc.*, m.ts_id as target_ts from evc left join map m on m.team_id = evc.team_id and m.cs_id = evc.cs_id),
e05 as (
  select 'training'::text as ek, b.training_id as eid, b.season_id from public.training_behavior_events b
   where b.team_id in (select id from tm) and b.training_id is not null
  union all
  select 'matchday', x.intended_matchday_id, x.season_id from public.training_suspensions x
   where x.team_id in (select id from tm) and x.intended_matchday_id is not null
  union all
  select 'matchday', x.served_matchday_id, x.season_id from public.training_suspensions x
   where x.team_id in (select id from tm) and x.served_matchday_id is not null
  union all
  select 'matchday', r.matchday_id, r.season_id from public.matchday_early_suspension_resets r
   where r.team_id in (select id from tm) and r.matchday_id is not null),
conflict as (
  select distinct evt.kind, evt.id, evt.d, evt.team_id, evt.season_id, evt.cs_id, 'e05_data'::text as reason
    from evt join e05 on e05.ek = evt.kind and e05.eid = evt.id
   where evt.cs_id is not null and evt.target_ts is distinct from e05.season_id
  union
  select evt.kind, evt.id, evt.d, evt.team_id, evt.season_id, evt.cs_id, 'closed_team_season'
    from evt join ts on ts.id = evt.season_id and ts.closed
   where evt.cs_id is not null and evt.target_ts is distinct from evt.season_id),
cur as (select cs.id from cs, today where today.d between cs.s and cs.e),
last_ended as (select cs.id from cs, today where cs.e < today.d order by cs.e desc limit 1),
ts_plan as (
  select ts.*, m.cs_id as target_cs,
         case when exists (select 1 from cur)
              then coalesce(m.cs_id = (select id from cur), false) and not ts.closed
              else ts.is_active and coalesce(m.cs_id = (select id from last_ended), false) and not ts.closed
         end as active_after
    from ts left join map m on m.ts_id = ts.id),
new_ts as (
  select distinct evt.team_id, evt.cs_id from evt where evt.cs_id is not null and evt.target_ts is null),
prop_src as (
  select ts.name, ts.id,
         coalesce(ts.start_date, (select min(ev.d) from ev where ev.season_id = ts.id)) as s,
         coalesce(ts.end_date,   (select max(ev.d) from ev where ev.season_id = ts.id)) as e
    from ts where not exists (select 1 from cs where lower(cs.name) = lower(ts.name))),
prop as (
  select p.name, min(p.s) as s, max(p.e) as e, count(*) as team_seasons
    from prop_src p group by p.name)
select jsonb_build_object(
  'club_id', p_club_id,
  'today', (select d from today),
  'club_seasons', coalesce((
     select jsonb_agg(jsonb_build_object(
              'id', cs.id, 'name', cs.name, 'start_date', cs.s, 'end_date', cs.e, 'is_closed', cs.closed,
              'is_current', cs.id = (select id from cur),
              'trainings', (select count(*) from evc where evc.cs_id = cs.id and evc.kind = 'training'),
              'matchdays', (select count(*) from evc where evc.cs_id = cs.id and evc.kind = 'matchday'))
            order by cs.s) from cs), '[]'::jsonb),
  'team_seasons', coalesce((
     select jsonb_agg(jsonb_build_object(
              'id', p.id, 'team_id', p.team_id, 'team_name', p.team_name, 'name', p.name,
              'start_date', p.start_date, 'end_date', p.end_date, 'is_active', p.is_active, 'is_closed', p.closed,
              'trainings', (select count(*) from ev where ev.season_id = p.id and ev.kind = 'training'),
              'matchdays', (select count(*) from ev where ev.season_id = p.id and ev.kind = 'matchday'),
              'first_event', (select min(ev.d) from ev where ev.season_id = p.id),
              'last_event', (select max(ev.d) from ev where ev.season_id = p.id),
              'target_club_season_id', p.target_cs,
              'target_name', (select cs.name from cs where cs.id = p.target_cs),
              'renamed', p.target_cs is not null and (select cs.name from cs where cs.id = p.target_cs) <> p.name,
              'active_after', p.active_after)
            order by p.team_name, p.team_id, p.start_date nulls last, p.name, p.id) from ts_plan p), '[]'::jsonb),
  'new_team_seasons', coalesce((
     select jsonb_agg(jsonb_build_object(
              'team_id', n.team_id, 'team_name', (select tm.name from tm where tm.id = n.team_id),
              'club_season_id', n.cs_id, 'club_season_name', (select cs.name from cs where cs.id = n.cs_id),
              'active_after', coalesce(n.cs_id = (select id from cur), false))
            order by (select tm.name from tm where tm.id = n.team_id), n.team_id,
                     (select cs.s from cs where cs.id = n.cs_id)) from new_ts n), '[]'::jsonb),
  'events_moving', (select count(*) from evt where evt.cs_id is not null
                      and (evt.target_ts is null or evt.target_ts is distinct from evt.season_id)),
  'events_without_season', coalesce((
     select jsonb_agg(jsonb_build_object(
              'kind', evt.kind, 'id', evt.id, 'date', evt.d, 'team_id', evt.team_id,
              'team_name', (select tm.name from tm where tm.id = evt.team_id))
            order by evt.d, evt.kind, evt.id) from evt where evt.cs_id is null), '[]'::jsonb),
  'conflicts', coalesce((
     select jsonb_agg(jsonb_build_object(
              'kind', c.kind, 'id', c.id, 'date', c.d, 'team_id', c.team_id,
              'team_name', (select tm.name from tm where tm.id = c.team_id), 'reason', c.reason,
              'current_season_name', (select ts.name from ts where ts.id = c.season_id),
              'target_club_season_name', (select cs.name from cs where cs.id = c.cs_id))
            order by c.d, c.kind, c.id, c.reason) from conflict c), '[]'::jsonb),
  'proposal', coalesce((
     select jsonb_agg(jsonb_build_object(
              'name', p.name, 'start_date', p.s, 'end_date', p.e, 'team_seasons', p.team_seasons,
              'events', (select count(*) from ev where p.s is not null and ev.d between p.s and p.e),
              'overlaps', coalesce(p.s is not null and (
                 exists (select 1 from prop o where o.name <> p.name and o.s is not null and o.s <= p.e and o.e >= p.s)
                 or exists (select 1 from cs where cs.s <= p.e and cs.e >= p.s)), false))
            order by p.s nulls last, p.name) from prop p), '[]'::jsonb),
  'can_migrate', exists (select 1 from cs)
                 and not exists (select 1 from evt where evt.cs_id is null)
                 and not exists (select 1 from conflict)
);
$function$;
revoke all on function public.e04_migration_plan(uuid) from public, anon, authenticated;

-- 6. Vorschau und Überführung (Konzept 3.2, R-20, E-18, T-14, T-15) ------------------------
create function public.e04_migration_preview(p_club_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path to 'pg_catalog', 'public'
as $function$
declare
  v_plan jsonb;
begin
  perform public.e04_require_club_manager(p_club_id);
  if public.e04_club_is_migrated(p_club_id) then
    return jsonb_build_object('club_id', p_club_id, 'migrated', true);
  end if;
  v_plan := public.e04_migration_plan(p_club_id);
  return v_plan || jsonb_build_object('migrated', false, 'fingerprint', md5(v_plan::text));
end;
$function$;
revoke all on function public.e04_migration_preview(uuid) from public, anon;
grant execute on function public.e04_migration_preview(uuid) to authenticated;

-- „aktiv“ nach der Überführung (Konzept 3.5): laufende Vereinssaison; in einer Lücke bleibt die
-- bisher aktive Saison, wenn sie zur zuletzt beendeten gehört; in E05 abgeschlossene nie.
create function public.e04_active_after(p_season_id uuid, p_club_season_id uuid, p_cur uuid, p_last uuid, p_before jsonb)
returns boolean
language sql
stable
security definer
set search_path to 'pg_catalog', 'public'
as $function$
  select case when p_cur is not null then p_club_season_id is not distinct from p_cur
              else coalesce((select (b->>'is_active')::boolean from jsonb_array_elements(p_before->'team_seasons') b
                              where (b->>'id')::uuid = p_season_id), false)
                   and p_last is not null and p_club_season_id is not distinct from p_last
         end
     and not exists (select 1 from public.team_season_closure_audit a where a.season_id = p_season_id);
$function$;
revoke all on function public.e04_active_after(uuid, uuid, uuid, uuid, jsonb) from public, anon, authenticated;

create function public.e04_migrate_club(p_club_id uuid, p_fingerprint text)
returns jsonb
language plpgsql
security definer
set search_path to 'pg_catalog', 'public'
as $function$
declare
  v_plan jsonb;
  v_before jsonb;
  v_marker boolean;
  v_ev record;
  v_cs uuid;
  v_ts uuid;
  v_cur uuid;
  v_last uuid;
  v_created uuid[];
  v_summary jsonb;
  v_today date := public.e04_today();
begin
  perform public.e04_require_club_manager(p_club_id);
  -- Sperre je Verein (wie Saisonverwaltung) und kurz gegen gleichzeitige Termin- und Saisonänderungen
  perform pg_advisory_xact_lock(hashtextextended('e04_club_seasons:' || p_club_id::text, 0));
  lock table public.trainings, public.matchdays, public.seasons in share row exclusive mode;
  if public.e04_club_is_migrated(p_club_id) then
    raise exception 'Seit der Vorschau hat sich etwas geändert. Bitte sieh Dir die Vorschau noch einmal an.' using errcode = 'EA412';
  end if;
  v_plan := public.e04_migration_plan(p_club_id);
  if p_fingerprint is null or md5(v_plan::text) <> p_fingerprint then
    raise exception 'Seit der Vorschau hat sich etwas geändert. Bitte sieh Dir die Vorschau noch einmal an.' using errcode = 'EA412';
  end if;
  if jsonb_array_length(v_plan->'club_seasons') = 0 or jsonb_array_length(v_plan->'events_without_season') > 0 then
    raise exception 'Es gibt noch Termine ohne passende Saison. Lege dafür zuerst eine Saison an.' using errcode = 'EA411';
  end if;
  if jsonb_array_length(v_plan->'conflicts') > 0 then
    raise exception 'Termine mit Karten oder Sperren würden in eine andere Saison wandern. Passe Start oder Ende der Saison an.' using errcode = 'EA414';
  end if;

  -- Stand vorher für das Protokoll (T-16)
  select jsonb_build_object(
    'events', coalesce((select jsonb_agg(jsonb_build_object('kind', x.kind, 'id', x.id, 'season_id', x.season_id) order by x.kind, x.id) from (
       select 'training' as kind, t.id, t.season_id from public.trainings t join public.teams tm on tm.id = t.team_id where tm.club_id = p_club_id
       union all
       select 'matchday', m.id, m.season_id from public.matchdays m join public.teams tm on tm.id = m.team_id where tm.club_id = p_club_id) x), '[]'::jsonb),
    'team_seasons', coalesce((select jsonb_agg(jsonb_build_object(
       'id', s.id, 'team_id', s.team_id, 'name', s.name, 'start_date', s.start_date, 'end_date', s.end_date,
       'is_active', s.is_active, 'club_season_id', s.club_season_id) order by s.id)
       from public.seasons s join public.teams tm on tm.id = s.team_id where tm.club_id = p_club_id), '[]'::jsonb))
  into v_before;

  v_marker := public.e04_internal_in_progress();
  if not v_marker then insert into public.e04_season_tx(txid) values (txid_current()); end if;

  -- 1. Mannschaftssaisons zuordnen; Name, Start und Ende folgen der Vereinssaison (Paket 1, T-17)
  update public.seasons s
     set club_season_id = (x->>'target_club_season_id')::uuid, name = x->>'target_name'
    from jsonb_array_elements(v_plan->'team_seasons') x
   where s.id = (x->>'id')::uuid and x->>'target_club_season_id' is not null
     and s.club_season_id is distinct from (x->>'target_club_season_id')::uuid;

  -- 2. Jeden Termin nach Datum zuordnen; fehlende Mannschaftssaisons entstehen wie in Paket 2 (T-08)
  for v_ev in
    select 'training' as kind, t.id, t.team_id, t.training_date as d, t.season_id
      from public.trainings t join public.teams tm on tm.id = t.team_id where tm.club_id = p_club_id
    union all
    select 'matchday', m.id, m.team_id, m.match_date, m.season_id
      from public.matchdays m join public.teams tm on tm.id = m.team_id where tm.club_id = p_club_id
    order by 1, 2
  loop
    select cs.id into v_cs from public.club_seasons cs
     where cs.club_id = p_club_id and v_ev.d between cs.start_date and cs.end_date;
    v_ts := public.e04_ensure_team_season(v_ev.team_id, v_cs);
    if v_ts is distinct from v_ev.season_id then
      if v_ev.kind = 'training' then
        update public.trainings set season_id = v_ts where id = v_ev.id;
      else
        update public.matchdays set season_id = v_ts where id = v_ev.id;
      end if;
    end if;
  end loop;

  select coalesce(array_agg(s.id order by s.id), '{}') into v_created
    from public.seasons s join public.teams tm on tm.id = s.team_id
   where tm.club_id = p_club_id
     and not exists (select 1 from jsonb_array_elements(v_before->'team_seasons') b where (b->>'id')::uuid = s.id);

  -- 3. „aktiv“ bis Paket 4 (Konzept 3.5)
  select cs.id into v_cur from public.club_seasons cs
   where cs.club_id = p_club_id and v_today between cs.start_date and cs.end_date;
  select cs.id into v_last from public.club_seasons cs
   where cs.club_id = p_club_id and cs.end_date < v_today order by cs.end_date desc limit 1;
  -- erst abwählen, dann wählen (je Mannschaft höchstens eine aktive Saison)
  update public.seasons s set is_active = false
    from public.teams tm
   where tm.id = s.team_id and tm.club_id = p_club_id and s.is_active
     and not public.e04_active_after(s.id, s.club_season_id, v_cur, v_last, v_before);
  update public.seasons s set is_active = true
    from public.teams tm
   where tm.id = s.team_id and tm.club_id = p_club_id and not s.is_active
     and public.e04_active_after(s.id, s.club_season_id, v_cur, v_last, v_before);

  -- 4. Kennzeichen „überführt“ und Protokoll
  insert into public.club_season_migration(club_id, migrated_by) values (p_club_id, auth.uid());
  v_summary := jsonb_build_object(
    'club_seasons', jsonb_array_length(v_plan->'club_seasons'),
    'team_seasons_linked', (select count(*) from jsonb_array_elements(v_plan->'team_seasons') x where x->>'target_club_season_id' is not null),
    'team_seasons_created', coalesce(array_length(v_created, 1), 0),
    'events', jsonb_array_length(v_before->'events'),
    'events_moved', (v_plan->>'events_moving')::int);
  insert into public.e04_club_migration_log(club_id, migrated_by, fingerprint, before_state, created_seasons, summary)
  values (p_club_id, auth.uid(), p_fingerprint, v_before, v_created, v_summary);

  if not v_marker then delete from public.e04_season_tx where txid = txid_current(); end if;
  return v_summary;
end;
$function$;
revoke all on function public.e04_migrate_club(uuid, text) from public, anon;
grant execute on function public.e04_migrate_club(uuid, text) to authenticated;

-- 7. Rücknahme einer Überführung (T-16): nur durch uns per freigegebenem SQL, kein Recht für Nutzer ----
create function public.e04_revert_club_migration(p_club_id uuid)
returns jsonb
language plpgsql
security definer
set search_path to 'pg_catalog', 'public'
as $function$
declare
  v_log public.e04_club_migration_log%rowtype;
  v_blockers jsonb;
  v_marker boolean;
  v_created uuid[];
begin
  perform pg_advisory_xact_lock(hashtextextended('e04_club_seasons:' || p_club_id::text, 0));
  lock table public.trainings, public.matchdays, public.seasons in share row exclusive mode;
  select * into v_log from public.e04_club_migration_log
   where club_id = p_club_id and reverted_at is null order by migrated_at desc limit 1;
  if not found or not public.e04_club_is_migrated(p_club_id) then
    raise exception 'E04 Rücknahme: keine protokollierte Überführung für diesen Verein';
  end if;
  -- Mannschaftssaisons, die es vorher nicht gab (bei der Überführung oder danach entstanden)
  select coalesce(array_agg(s.id), '{}') into v_created
    from public.seasons s join public.teams tm on tm.id = s.team_id
   where tm.club_id = p_club_id
     and not exists (select 1 from jsonb_array_elements(v_log.before_state->'team_seasons') b where (b->>'id')::uuid = s.id);
  -- Was nicht sauber zurückgeführt werden kann: neue Termine, Karten, Sperren, Abschlüsse in neuen Saisons
  select coalesce(jsonb_agg(x order by x->>'what', x->>'date', x->>'id'), '[]'::jsonb) into v_blockers from (
    select jsonb_build_object('what', 'training', 'id', t.id, 'date', t.training_date) as x
      from public.trainings t where t.season_id = any(v_created)
       and not exists (select 1 from jsonb_array_elements(v_log.before_state->'events') e
                        where e->>'kind' = 'training' and (e->>'id')::uuid = t.id)
    union all
    select jsonb_build_object('what', 'matchday', 'id', m.id, 'date', m.match_date)
      from public.matchdays m where m.season_id = any(v_created)
       and not exists (select 1 from jsonb_array_elements(v_log.before_state->'events') e
                        where e->>'kind' = 'matchday' and (e->>'id')::uuid = m.id)
    union all select jsonb_build_object('what', 'card', 'id', b.id) from public.training_behavior_events b where b.season_id = any(v_created)
    union all select jsonb_build_object('what', 'suspension', 'id', x.id) from public.training_suspensions x where x.season_id = any(v_created)
    union all select jsonb_build_object('what', 'early_reset', 'id', r.id) from public.matchday_early_suspension_resets r where r.season_id = any(v_created)
    union all select jsonb_build_object('what', 'season_closure', 'id', a.id) from public.team_season_closure_audit a where a.season_id = any(v_created)
  ) q;
  if jsonb_array_length(v_blockers) > 0 then
    raise exception 'E04 Rücknahme abgelehnt: % Einträge hängen an Saisons, die erst mit oder nach der Überführung entstanden sind: %',
      jsonb_array_length(v_blockers), v_blockers::text;
  end if;

  v_marker := public.e04_internal_in_progress();
  if not v_marker then insert into public.e04_season_tx(txid) values (txid_current()); end if;

  update public.trainings t set season_id = case when exists (select 1 from public.seasons s where s.id = (e->>'season_id')::uuid)
                                                  then (e->>'season_id')::uuid end
    from jsonb_array_elements(v_log.before_state->'events') e
   where e->>'kind' = 'training' and t.id = (e->>'id')::uuid and t.season_id is distinct from (e->>'season_id')::uuid;
  update public.matchdays m set season_id = case when exists (select 1 from public.seasons s where s.id = (e->>'season_id')::uuid)
                                                  then (e->>'season_id')::uuid end
    from jsonb_array_elements(v_log.before_state->'events') e
   where e->>'kind' = 'matchday' and m.id = (e->>'id')::uuid and m.season_id is distinct from (e->>'season_id')::uuid;
  delete from public.seasons where id = any(v_created);
  -- Namen in zwei Schritten zurück, damit sich die Mannschaftssaisons nicht gegenseitig im Weg stehen
  update public.seasons s set club_season_id = null, is_active = false, name = s.name || ' ~' || s.id::text
    from jsonb_array_elements(v_log.before_state->'team_seasons') b where s.id = (b->>'id')::uuid;
  update public.seasons s
     set name = b->>'name', start_date = (b->>'start_date')::date, end_date = (b->>'end_date')::date,
         is_active = (b->>'is_active')::boolean, club_season_id = (b->>'club_season_id')::uuid
    from jsonb_array_elements(v_log.before_state->'team_seasons') b where s.id = (b->>'id')::uuid;
  delete from public.club_season_migration where club_id = p_club_id;
  update public.e04_club_migration_log set reverted_at = now() where id = v_log.id;

  if not v_marker then delete from public.e04_season_tx where txid = txid_current(); end if;
  return jsonb_build_object('reverted_log_id', v_log.id, 'team_seasons_removed', coalesce(array_length(v_created, 1), 0));
end;
$function$;
revoke all on function public.e04_revert_club_migration(uuid) from public, anon, authenticated, service_role;

-- 8. Rechte aufräumen (Konzept 3.6): zugeordnete Mannschaftssaisons nicht direkt löschen ----------
create function public.e04_seasons_linked_delete_guard()
returns trigger
language plpgsql
security definer
set search_path to 'pg_catalog', 'public'
as $function$
begin
  -- Löschweitergabe beim Löschen der Mannschaft und Systemweg bleiben möglich.
  if old.club_season_id is not null and not public.e04_internal_in_progress()
     and exists (select 1 from public.teams t where t.id = old.team_id) then
    raise exception 'In diesem Verein werden Saisons im Vereinsbereich verwaltet.' using errcode = 'EA406';
  end if;
  return old;
end;
$function$;
revoke all on function public.e04_seasons_linked_delete_guard() from public, anon, authenticated;
create trigger e04_seasons_linked_delete_guard
  before delete on public.seasons
  for each row execute function public.e04_seasons_linked_delete_guard();

-- 9. Postflight -------------------------------------------------------------------
do $postflight$
begin
  if exists (
    select 1 from e04_3a_before b
      join (select 'seasons' as t, md5(string_agg(x::text, '|' order by x.id)) as h, count(*) as n from public.seasons x
            union all select 'club_seasons', md5(string_agg(x::text, '|' order by x.id)), count(*) from public.club_seasons x
            union all select 'trainings', md5(string_agg(x::text, '|' order by x.id)), count(*) from public.trainings x
            union all select 'matchdays', md5(string_agg(x::text, '|' order by x.id)), count(*) from public.matchdays x
            union all select 'club_season_migration', md5(string_agg(x::text, '|' order by x.club_id)), count(*) from public.club_season_migration x) a
        on a.t = b.t
     where (a.h, a.n) is distinct from (b.h, b.n)) then
    raise exception 'E04 3a Postflight: bestehende Daten verändert';
  end if;
  if (select count(*) from public.e04_club_migration_log) <> 0 then
    raise exception 'E04 3a Postflight: Protokoll nicht leer';
  end if;
  if not has_function_privilege('authenticated', 'public.e04_migrate_club(uuid,text)', 'execute')
     or has_function_privilege('anon', 'public.e04_migrate_club(uuid,text)', 'execute')
     or has_function_privilege('authenticated', 'public.e04_migration_plan(uuid)', 'execute')
     or has_function_privilege('authenticated', 'public.e04_revert_club_migration(uuid)', 'execute')
     or has_function_privilege('service_role', 'public.e04_revert_club_migration(uuid)', 'execute')
     or has_table_privilege('authenticated', 'public.e04_club_migration_log', 'select')
     or has_table_privilege('service_role', 'public.e04_club_migration_log', 'select') then
    raise exception 'E04 3a Postflight: Rechte weichen ab';
  end if;
end;
$postflight$;

commit;
