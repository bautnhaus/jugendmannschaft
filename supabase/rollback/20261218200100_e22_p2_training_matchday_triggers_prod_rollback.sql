-- Rollback E22 – Paket P2: Benachrichtigungen für Trainings und Spieltage (PROD)
-- PROD-Fassung von supabase/rollback/20261216100000_e22_p2_training_matchday_triggers_dev_rollback.sql. Rumpf unverändert (md5 Rumpf 4b6d2f43ae65ee4fe9e0ba5e807d9482, gleich DEV).
-- Target: Supabase PROD only (qdugtpzgefpswnnqbusd).
-- STATUS: ENTWURF – NICHT AUSGEFÜHRT. Nur nach ausdrücklicher Freigabe (E22-Release-Plan, Schritt R3, Rückweg nur im Fehlerfall).
-- Inhalt, Anlass und DEV-Nachweis: siehe DEV-Datei und DB_MIGRATION_LOG.md.

begin;

drop trigger if exists e22_trainings_notify on public.trainings;
drop trigger if exists e22_matchdays_notify on public.matchdays;
drop function if exists e22_private.on_training_change();
drop function if exists e22_private.on_matchday_change();
drop function if exists e22_private.event_at(date, time);

-- notify: Stand P1 (ohne Zusammenführen von ids)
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
    params      = excluded.params,
    updated_at  = now();

  get diagnostics v_count = row_count;
  return v_count;
end;
$function$;

revoke all on function e22_private.notify(text,uuid,uuid,text,uuid,text,jsonb,uuid[],boolean) from public, anon, authenticated;

commit;
