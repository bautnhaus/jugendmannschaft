-- E22 – Paket P2: Benachrichtigungen für Trainings und Spieltage (DEV)
-- Prepared: 2026-12-16
-- Target: Supabase DEV only (pzazqvvoruqnqhcorbwx), Ausführung über apply_migration.
-- Voraussetzung: E22 P1 (Ledger 20261216051105) ist ausgeführt.
-- Spezifikation: docs/E22_BENACHRICHTIGUNGEN_SPEZIFIKATION.md (Ereignisse 1–4, 12, 14; R1, R3, R4, R5)
-- Technisches Konzept: docs/E22_TECHNISCHES_KONZEPT.md (Abschnitt 4, Paket P2)
-- Rollback: supabase/rollback/20261216100000_e22_p2_training_matchday_triggers_dev_rollback.sql
--
-- Inhalt:
--   1. e22_private.notify: Sammelmeldungen (R4) – enthält params eine Liste "ids", werden die ids
--      einer noch ungelesenen Meldung derselben Gruppe zusammengeführt statt ersetzt.
--      Sonst unverändert gegenüber P1.
--   2. e22_private.event_at: Terminzeitpunkt wie in der App (Datum + Uhrzeit, Europe/Berlin).
--   3. Trigger auf trainings (1 abgesagt, 2 verschoben, 12 durchgeführt).
--   4. Trigger auf matchdays (3 angelegt, 4 abgesagt/verschoben, 14 durchgeführt).
--
-- R5: Absage oder Verschiebung eines Termins, der (nach altem Stand) schon vorbei ist, erzeugt nichts.
--     Durchgeführt (12, 14) und Anlegen (3) werden immer gemeldet.
-- R4: Trainings einer Serie teilen sich je Ereignisart eine Gruppe → eine Sammelmeldung mit Anzahl.
-- Bestehende Tabellen, Daten und Trigger bleiben unverändert; neu sind nur zwei AFTER-Trigger.

begin;

do $preflight$
begin
  if to_regprocedure('e22_private.notify(text,uuid,uuid,text,uuid,text,jsonb,uuid[],boolean)') is null
     or to_regprocedure('e22_private.team_recipients(uuid)') is null
     or to_regclass('public.user_notifications') is null then
    raise exception 'E22 P2: P1 fehlt';
  end if;
  if to_regclass('public.trainings') is null
     or to_regclass('public.matchdays') is null
     or to_regclass('public.attendance') is null
     or to_regclass('public.training_series') is null then
    raise exception 'E22 P2: required base tables missing';
  end if;
  if to_regprocedure('e22_private.event_at(date,time without time zone)') is not null
     or to_regprocedure('e22_private.on_training_change()') is not null
     or to_regprocedure('e22_private.on_matchday_change()') is not null
     or exists (select 1 from pg_trigger
                where tgname in ('e22_trainings_notify','e22_matchdays_notify')
                  and not tgisinternal) then
    raise exception 'E22 P2: one or more target objects already exist; manual reconciliation required';
  end if;
end;
$preflight$;

-- 1. notify mit Sammelmeldungen (R4) -------------------------------------------
create or replace function e22_private.notify(
  p_event_type  text,
  p_club_id     uuid,
  p_team_id     uuid,
  p_target_type text,
  p_target_id   uuid,
  p_group_key   text,
  p_params      jsonb,
  p_recipients  uuid[],
  p_force       boolean default false
)
returns integer
language plpgsql
security definer
set search_path = pg_catalog, public
as $function$
declare
  v_actor uuid := auth.uid();
  v_role text := coalesce(current_setting('request.jwt.claim.role', true), auth.jwt()->>'role', '');
  v_actor_name text;
  v_count integer;
  v_transfer boolean := false;
begin
  if v_actor is null or v_role = 'service_role' then
    return 0;
  end if;
  if not coalesce(p_force, false) then
    if coalesce(current_setting('kadassist.suppress_notifications', true), '') = 'on' then
      return 0;
    end if;
    -- E24: Folgeschritte eines Mannschaftswechsels bleiben stumm (R6). Dynamisch, damit P1 auch ohne E24 lauffähig ist.
    if to_regprocedure('public.e24_transfer_in_progress()') is not null then
      execute 'select public.e24_transfer_in_progress()' into v_transfer;
      if coalesce(v_transfer, false) then
        return 0;
      end if;
    end if;
  end if;
  if p_recipients is null or cardinality(p_recipients) = 0 then
    return 0;
  end if;

  select nullif(btrim(p.display_name), '') into v_actor_name
  from public.profiles p where p.id = v_actor;

  insert into public.user_notifications as n (
    recipient_id, club_id, team_id, event_type, target_type, target_id,
    group_key, actor_id, actor_name, params
  )
  select distinct rcp, p_club_id, p_team_id, p_event_type, p_target_type, p_target_id,
         p_group_key, v_actor, v_actor_name, coalesce(p_params, '{}'::jsonb)
  from unnest(p_recipients) as rcp
  where rcp is not null
    and rcp <> v_actor
  on conflict (recipient_id, group_key) where read_at is null
  do update set
    event_type  = excluded.event_type,
    target_type = excluded.target_type,
    target_id   = excluded.target_id,
    actor_id    = excluded.actor_id,
    actor_name  = excluded.actor_name,
    -- R4: ids der Sammelmeldung zusammenführen (ohne Doppelte); sonst wie bisher ersetzen
    params      = case
                    when jsonb_typeof(excluded.params->'ids') = 'array' then
                      excluded.params || jsonb_build_object('ids', (
                        select coalesce(jsonb_agg(distinct x), '[]'::jsonb)
                        from jsonb_array_elements(
                               case when jsonb_typeof(n.params->'ids') = 'array'
                                    then n.params->'ids' else '[]'::jsonb end
                               || (excluded.params->'ids')) as x))
                    else excluded.params
                  end,
    updated_at  = now();

  get diagnostics v_count = row_count;
  return v_count;
end;
$function$;

revoke all on function e22_private.notify(text,uuid,uuid,text,uuid,text,jsonb,uuid[],boolean) from public, anon, authenticated;

-- 2. Terminzeitpunkt -------------------------------------------------------------
create function e22_private.event_at(p_date date, p_time time)
returns timestamptz
language sql
stable
set search_path = pg_catalog
as $function$
  select ((p_date + coalesce(p_time, time '00:00')) at time zone 'Europe/Berlin');
$function$;

revoke all on function e22_private.event_at(date, time) from public, anon, authenticated;

-- 3. Trainings (Ereignisse 1, 2, 12) ---------------------------------------------
create function e22_private.on_training_change()
returns trigger
language plpgsql
security definer
set search_path = pg_catalog, public
as $function$
declare
  v_club uuid;
  v_recipients uuid[];
  v_old_past boolean;
  v_series_name text;
  v_base jsonb;
  v_present integer;
  v_total integer;
begin
  select t.club_id into v_club from public.teams t where t.id = new.team_id;
  v_recipients := e22_private.team_recipients(new.team_id);
  if cardinality(v_recipients) = 0 then
    return null;
  end if;

  v_old_past := e22_private.event_at(old.training_date, old.start_time) < now();
  if new.series_id is not null then
    select nullif(btrim(s.name), '') into v_series_name
    from public.training_series s where s.id = new.series_id;
  end if;

  v_base := jsonb_build_object(
    'date', new.training_date,
    'time', new.start_time,
    'name', nullif(btrim(new.name), ''),
    'series_id', new.series_id,
    'series_name', v_series_name);

  -- 1: abgesagt (R5: nicht für vergangene Trainings)
  if new.status = 'cancelled' and old.status is distinct from 'cancelled' and not v_old_past then
    perform e22_private.notify(
      'training_cancelled', v_club, new.team_id, 'training', new.id,
      case when new.series_id is not null
           then 'training_cancelled:series:' || new.series_id
           else 'training_cancelled:' || new.id end,
      v_base || jsonb_build_object('ids', jsonb_build_array(new.id)),
      v_recipients);
  end if;

  -- 2: verschoben (Datum oder Uhrzeit; nur geplante Trainings; R5 nach altem Termin)
  if new.status = 'planned'
     and (new.training_date is distinct from old.training_date
          or new.start_time is distinct from old.start_time)
     and not v_old_past then
    perform e22_private.notify(
      'training_rescheduled', v_club, new.team_id, 'training', new.id,
      case when new.series_id is not null
           then 'training_rescheduled:series:' || new.series_id
           else 'training_rescheduled:' || new.id end,
      v_base || jsonb_build_object(
        'old_date', old.training_date,
        'old_time', old.start_time,
        'ids', jsonb_build_array(new.id)),
      v_recipients);
  end if;

  -- 12: durchgeführt (immer, auch nachträglich)
  if new.status = 'done' and old.status is distinct from 'done' then
    select count(*) filter (where a.present), count(*)
      into v_present, v_total
    from public.attendance a where a.training_id = new.id;
    perform e22_private.notify(
      'training_done', v_club, new.team_id, 'training', new.id,
      'training_done:' || new.id,
      v_base || jsonb_build_object('present', v_present, 'total', v_total),
      v_recipients);
  end if;

  return null;
end;
$function$;

revoke all on function e22_private.on_training_change() from public, anon, authenticated;

create trigger e22_trainings_notify
after update of status, training_date, start_time on public.trainings
for each row
when (old.status is distinct from new.status
      or old.training_date is distinct from new.training_date
      or old.start_time is distinct from new.start_time)
execute function e22_private.on_training_change();

-- 4. Spieltage (Ereignisse 3, 4, 14) ---------------------------------------------
create function e22_private.on_matchday_change()
returns trigger
language plpgsql
security definer
set search_path = pg_catalog, public
as $function$
declare
  v_club uuid;
  v_recipients uuid[];
  v_old_past boolean;
  v_base jsonb;
  v_new_status text := coalesce(new.status, 'planned');
  v_old_status text;
begin
  select t.club_id into v_club from public.teams t where t.id = new.team_id;
  v_recipients := e22_private.team_recipients(new.team_id);
  if cardinality(v_recipients) = 0 then
    return null;
  end if;

  v_base := jsonb_build_object(
    'date', new.match_date,
    'time', new.kickoff_time,
    'name', nullif(btrim(new.name), ''),
    'opponent', nullif(btrim(new.opponent), ''));

  -- 3: angelegt (immer)
  if tg_op = 'INSERT' then
    perform e22_private.notify(
      'matchday_created', v_club, new.team_id, 'matchday', new.id,
      'matchday_created:' || new.id, v_base, v_recipients);
    return null;
  end if;

  v_old_status := coalesce(old.status, 'planned');
  v_old_past := e22_private.event_at(old.match_date, old.kickoff_time) < now();

  -- 4a: abgesagt (R5)
  if v_new_status = 'cancelled' and v_old_status <> 'cancelled' and not v_old_past then
    perform e22_private.notify(
      'matchday_cancelled', v_club, new.team_id, 'matchday', new.id,
      'matchday_cancelled:' || new.id, v_base, v_recipients);
  end if;

  -- 4b: verschoben (nur geplante Spieltage; R5 nach altem Termin)
  if v_new_status = 'planned'
     and (new.match_date is distinct from old.match_date
          or new.kickoff_time is distinct from old.kickoff_time)
     and not v_old_past then
    perform e22_private.notify(
      'matchday_rescheduled', v_club, new.team_id, 'matchday', new.id,
      'matchday_rescheduled:' || new.id,
      v_base || jsonb_build_object('old_date', old.match_date, 'old_time', old.kickoff_time),
      v_recipients);
  end if;

  -- 14: durchgeführt (immer, auch nachträglich)
  if v_new_status = 'done' and v_old_status <> 'done' then
    perform e22_private.notify(
      'matchday_done', v_club, new.team_id, 'matchday', new.id,
      'matchday_done:' || new.id, v_base, v_recipients);
  end if;

  return null;
end;
$function$;

revoke all on function e22_private.on_matchday_change() from public, anon, authenticated;

create trigger e22_matchdays_notify
after insert or update of status, match_date, kickoff_time on public.matchdays
for each row
execute function e22_private.on_matchday_change();

commit;
