-- E22 – Paket P3: Benachrichtigungen für Kader, Sperren, Vormerkungen und Ereignisse (PROD)
-- PROD-Fassung von supabase/migrations/20261216120000_e22_p3_squad_suspension_reminder_events_dev.sql. Rumpf unverändert (md5 Rumpf b52e49e64e699d6f5c2cb93d11ade7a1, gleich DEV).
-- Target: Supabase PROD only (qdugtpzgefpswnnqbusd).
-- STATUS: ENTWURF – NICHT AUSGEFÜHRT. Nur nach ausdrücklicher Freigabe (E22-Release-Plan, Schritt R3).
-- Inhalt, Anlass und DEV-Nachweis: siehe DEV-Datei und DB_MIGRATION_LOG.md.
-- Rollback: supabase/rollback/20261218200200_e22_p3_squad_suspension_reminder_events_prod_rollback.sql

begin;

do $preflight$
begin
  if to_regprocedure('e22_private.notify(text,uuid,uuid,text,uuid,text,jsonb,uuid[],boolean)') is null
     or to_regprocedure('e22_private.team_recipients(uuid)') is null
     or to_regprocedure('e22_private.on_training_change()') is null then
    raise exception 'E22 P3: P1/P2 fehlen';
  end if;
  if to_regclass('public.matchday_players') is null
     or to_regclass('public.training_suspensions') is null
     or to_regclass('public.matchday_nomination_reminders') is null
     or to_regclass('public.training_behavior_events') is null then
    raise exception 'E22 P3: required base tables missing';
  end if;
  if to_regprocedure('e22_private.on_squad_change()') is not null
     or to_regprocedure('e22_private.on_suspension_change()') is not null
     or to_regprocedure('e22_private.on_reminder_change()') is not null
     or to_regprocedure('e22_private.on_behavior_event()') is not null
     or exists (select 1 from pg_trigger
                where tgname in ('e22_matchday_players_insert_notify','e22_matchday_players_delete_notify',
                                 'e22_suspensions_notify','e22_reminders_notify','e22_behavior_events_notify')
                  and not tgisinternal) then
    raise exception 'E22 P3: one or more target objects already exist; manual reconciliation required';
  end if;
end;
$preflight$;

-- 1. Kader (Ereignis 5) -----------------------------------------------------------
create function e22_private.on_squad_change()
returns trigger
language plpgsql
security definer
set search_path = pg_catalog, public
as $function$
declare
  r record;
begin
  for r in
    select m.id, m.team_id, m.match_date, m.kickoff_time, m.name, m.opponent, t.club_id,
           (select count(*) from public.matchday_players p where p.matchday_id = m.id) as squad_size
    from (select distinct matchday_id from changed_rows) c
    join public.matchdays m on m.id = c.matchday_id      -- Spieltag gelöscht (Kaskade) → keine Zeile
    left join public.teams t on t.id = m.team_id
  loop
    perform e22_private.notify(
      'squad_changed', r.club_id, r.team_id, 'matchday', r.id,
      'squad_changed:' || r.id,
      jsonb_build_object(
        'date', r.match_date,
        'time', r.kickoff_time,
        'name', nullif(btrim(r.name), ''),
        'opponent', nullif(btrim(r.opponent), ''),
        'squad_size', r.squad_size),
      e22_private.team_recipients(r.team_id));
  end loop;
  return null;
end;
$function$;

revoke all on function e22_private.on_squad_change() from public, anon, authenticated;

create trigger e22_matchday_players_insert_notify
after insert on public.matchday_players
referencing new table as changed_rows
for each statement
execute function e22_private.on_squad_change();

create trigger e22_matchday_players_delete_notify
after delete on public.matchday_players
referencing old table as changed_rows
for each statement
execute function e22_private.on_squad_change();

-- 2. Sperre (Ereignis 6) ------------------------------------------------------------
create function e22_private.on_suspension_change()
returns trigger
language plpgsql
security definer
set search_path = pg_catalog, public
as $function$
declare
  s public.training_suspensions%rowtype;
  v_club uuid;
begin
  -- Verzögert ausgeführt: aktuellen Stand lesen (Ziel-Spieltag ist inzwischen zugeordnet).
  select * into s from public.training_suspensions where id = new.id;
  if not found or s.status <> 'open' then
    return null;
  end if;
  if tg_op = 'UPDATE' and not (old.status = 'voided' and new.status = 'open') then
    return null;
  end if;

  select t.club_id into v_club from public.teams t where t.id = s.team_id;
  perform e22_private.notify(
    'player_suspended', v_club, s.team_id, 'player', s.player_id,
    'player_suspended:' || s.id,
    jsonb_build_object(
      'player_name', s.player_name_snapshot,
      'suspension_type', s.suspension_type,
      'matchday_id', s.intended_matchday_id,
      'matchday_date', s.intended_matchday_date_snapshot,
      'matchday_opponent', nullif(btrim(s.intended_matchday_opponent_snapshot), '')),
    e22_private.team_recipients(s.team_id));
  return null;
end;
$function$;

revoke all on function e22_private.on_suspension_change() from public, anon, authenticated;

create constraint trigger e22_suspensions_notify
after insert or update of status on public.training_suspensions
deferrable initially deferred
for each row
execute function e22_private.on_suspension_change();

-- 3. Vormerkung (Ereignis 10) -------------------------------------------------------
create function e22_private.on_reminder_change()
returns trigger
language plpgsql
security definer
set search_path = pg_catalog, public
as $function$
declare
  v_event text;
  v_club uuid;
begin
  if tg_op = 'INSERT' and new.status = 'pending' then
    v_event := 'nomination_reminder_created';
  elsif tg_op = 'UPDATE' and old.status = 'pending' and new.status = 'cancelled' then
    v_event := 'nomination_reminder_cancelled';
  else
    return null;   -- Erfüllung / Wiedereröffnung: R6
  end if;

  select t.club_id into v_club from public.teams t where t.id = new.team_id;
  perform e22_private.notify(
    v_event, v_club, new.team_id, 'player', new.player_id,
    'nomination_reminder:' || new.id,
    jsonb_build_object(
      'player_name', new.player_name_snapshot,
      'reminder_id', new.id,
      'source_matchday_id', new.source_matchday_id,
      'source_matchday_date', new.source_matchday_date_snapshot,
      'source_matchday_opponent', nullif(btrim(new.source_matchday_opponent_snapshot), '')),
    e22_private.team_recipients(new.team_id));
  return null;
end;
$function$;

revoke all on function e22_private.on_reminder_change() from public, anon, authenticated;

create trigger e22_reminders_notify
after insert or update of status on public.matchday_nomination_reminders
for each row
execute function e22_private.on_reminder_change();

-- 4. Ereignisse (Ereignis 15) -------------------------------------------------------
create function e22_private.on_behavior_event()
returns trigger
language plpgsql
security definer
set search_path = pg_catalog, public
as $function$
declare
  v_club uuid;
begin
  if new.status <> 'active' then
    return null;
  end if;
  select t.club_id into v_club from public.teams t where t.id = new.team_id;
  perform e22_private.notify(
    'behavior_events_recorded', v_club, new.team_id, 'training', new.training_id,
    'behavior_events:' || new.training_id,
    jsonb_build_object(
      'training_date', new.training_date_snapshot,
      'training_name', nullif(btrim(new.training_name_snapshot), ''),
      -- Sammelmeldung: Einträge je Ereignis, werden bei ungelesener Meldung zusammengeführt (R3/R4)
      'ids', jsonb_build_array(jsonb_build_object(
        'id', new.id, 'type', new.event_type, 'player_name', new.player_name_snapshot))),
    e22_private.team_recipients(new.team_id));
  return null;
end;
$function$;

revoke all on function e22_private.on_behavior_event() from public, anon, authenticated;

create trigger e22_behavior_events_notify
after insert on public.training_behavior_events
for each row
execute function e22_private.on_behavior_event();

commit;
