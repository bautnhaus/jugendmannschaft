-- E24 Paket 2a – Rückweg (PROD, Projekt qdugtpzgefpswnnqbusd). Nur nach gesonderter Freigabe.
-- PROD-Fassung des DEV-Rückwegs; stellt protect_player_active_status wortgleich im PROD-Stand wieder her.
-- Stellt den Stand nach Paket 1a wieder her. Bricht ab, sobald ein echter Wechsel
-- stattgefunden hat (Protokoll nicht leer oder Zeiträume nicht mehr ableitbar).

begin;

do $guard$
begin
  if to_regclass('public.player_team_transfers') is null then
    raise exception 'E24 2a Rollback: Paket 2a ist nicht installiert';
  end if;
  if exists (select 1 from public.player_team_transfers) then
    raise exception 'E24 2a Rollback: Es gibt bereits Mannschaftswechsel. Ein automatischer Rückweg ist nicht möglich.';
  end if;
  if exists (select 1 from public.player_team_memberships where start_reason <> 'initial' or valid_to is not null or end_reason is not null) then
    raise exception 'E24 2a Rollback: Es gibt Zeiträume, die nicht aus Paket 1 stammen.';
  end if;
end;
$guard$;

drop trigger e24_attendance_guard_after_transfer on public.attendance;
drop trigger e24_training_responses_guard_after_transfer on public.training_responses;
drop trigger e24_matchday_attendance_guard_after_transfer on public.matchday_attendance;
drop trigger e24_players_after_activation on public.players;

drop function public.e24_previous_team_open_suspension(uuid);
drop function public.e24_transfer_players(uuid[],uuid);
drop function public.e24_preview_transfer(uuid[],uuid);
drop function public.e24_transfer_plan(uuid[],uuid,timestamptz);
drop function public.e24_guard_write_after_transfer();
drop function public.e24_after_player_activation();

-- Wortgleicher PROD-Stand vor Paket 2a (md5 f6ae30d5f496a1fb50b7582963d05f01, Zeilenenden wie in PROD)
-- Rumpf mit CRLF-Zeilenenden wie in PROD; wird ausdrücklich gesetzt, damit kein Übertragungsweg sie verändert.
do $restore$
begin
  execute $head$CREATE OR REPLACE FUNCTION public.protect_player_active_status()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'pg_catalog', 'public'
$head$
    || 'AS ' || quote_literal(replace($crlf$
BEGIN
  IF NEW.active IS DISTINCT FROM OLD.active
     AND NOT public.is_team_admin(OLD.team_id) THEN
    RAISE EXCEPTION
      'Nur ein Team-Admin darf den Aktivstatus eines Spielers ändern.'
      USING ERRCODE = '42501';
  END IF;

  RETURN NEW;
END;
$crlf$, E'\n', E'\r\n'));
end
$restore$;

-- Wortgleicher Stand vor Paket 2a, in DEV und PROD gleich (md5 33a6bf56b47a10858b9bae7e0cc1d08a)
CREATE OR REPLACE FUNCTION public.e05_assign_player_suspensions(p_team_id uuid, p_player_id uuid, p_actor_id uuid)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public', 'auth'
AS $function$
declare
  v_suspension record;
  v_matchday_id uuid;
  v_match_date date;
  v_opponent text;
  v_used_matchdays uuid[] := '{}'::uuid[];
  v_changed integer := 0;
  v_old_values jsonb;
  v_new_values jsonb;
  v_manual_target_valid boolean;
  v_actor_name text;
  v_trigger_date date;
begin
  select nullif(btrim(pr.display_name), '')
    into v_actor_name
  from public.profiles pr
  where pr.id = p_actor_id;

  if not exists (select 1 from public.teams t where t.id = p_team_id) then
    raise exception using errcode = 'P0002', message = 'Team not found';
  end if;

  if exists (
    select 1
    from public.training_suspensions s
    join public.matchdays m on m.id = s.intended_matchday_id
    where s.team_id = p_team_id
      and s.player_id = p_player_id
      and s.status = 'open'
      and m.status = 'done'
  ) then
    raise exception using errcode = '23514',
      message = 'A completed assigned matchday must be processed before reassignment';
  end if;

  -- Reserve all still-valid manually selected targets before allocating
  -- automatic targets, regardless of the order in which suspensions are read.
  select coalesce(array_agg(s.intended_matchday_id), '{}'::uuid[])
    into v_used_matchdays
  from public.training_suspensions s
  join public.matchdays m on m.id = s.intended_matchday_id
  where s.team_id = p_team_id
    and s.player_id = p_player_id
    and s.status = 'open'
    and s.manual_target_locked is true
    and m.team_id = p_team_id
    and m.season_id = s.season_id
    and m.status = 'planned'
    and m.match_date >= current_date
    and m.match_date > coalesce((select e.training_date_snapshot from public.training_behavior_events e where e.id=s.source_event_id), '-infinity'::date)
        and not exists (
      select 1
      from public.training_suspension_exceptions e
      where e.suspension_id = s.id
        and e.matchday_id = m.id
        and e.revoked_at is null
    );

  for v_suspension in
    select s.*
    from public.training_suspensions s
    where s.team_id = p_team_id
      and s.player_id = p_player_id
      and s.status = 'open'
    order by case s.suspension_type when 'yellow' then 0 else 1 end,
             s.created_at, s.id
    for update
  loop
    select e.training_date_snapshot into v_trigger_date
    from public.training_behavior_events e where e.id=v_suspension.source_event_id;
    if v_trigger_date is null then
      raise exception using errcode='23514', message='Suspension source event has no training date snapshot';
    end if;
    if v_suspension.manual_target_locked is true then
      select exists (
        select 1
        from public.matchdays m
        where m.id = v_suspension.intended_matchday_id
          and m.team_id = p_team_id
          and m.season_id = v_suspension.season_id
          and m.status = 'planned'
          and m.match_date >= current_date
          and m.match_date > v_trigger_date
                    and not exists (
            select 1
            from public.training_suspension_exceptions e
            where e.suspension_id = v_suspension.id
              and e.matchday_id = m.id
              and e.revoked_at is null
          )
      ) into v_manual_target_valid;

      if v_manual_target_valid then
        -- Its target was pre-reserved above; do not overwrite it.
        continue;
      end if;

      v_old_values := jsonb_build_object(
        'intended_matchday_id', v_suspension.intended_matchday_id,
        'manual_target_locked', true
      );

      update public.training_suspensions
      set manual_target_locked = false
      where id = v_suspension.id;

      v_new_values := jsonb_build_object(
        'intended_matchday_id', v_suspension.intended_matchday_id,
        'manual_target_locked', false
      );

      insert into public.training_suspension_audit(
        suspension_id, action, old_values, new_values, reason,
        changed_by, changed_by_snapshot, changed_at
      ) values (
        v_suspension.id, 'target_changed', v_old_values, v_new_values,
        'Manuelle Zuordnung ist nicht mehr gültig; automatische Neuzuordnung freigegeben.',
        p_actor_id, v_actor_name, now()
      );

      v_suspension.manual_target_locked := false;
    end if;

    v_old_values := jsonb_build_object(
      'intended_matchday_id', v_suspension.intended_matchday_id,
      'intended_matchday_date_snapshot', v_suspension.intended_matchday_date_snapshot,
      'intended_matchday_opponent_snapshot', v_suspension.intended_matchday_opponent_snapshot,
      'manual_target_locked', v_suspension.manual_target_locked
    );

    v_matchday_id := null;
    v_match_date := null;
    v_opponent := null;

    select m.id, m.match_date, m.opponent
        into v_matchday_id, v_match_date, v_opponent
      from public.matchdays m
      where m.team_id = p_team_id
        and m.season_id = v_suspension.season_id
        and m.status = 'planned'
        and m.match_date >= current_date
        and m.match_date > v_trigger_date
                and not (m.id = any(v_used_matchdays))
        and not exists (
          select 1
          from public.training_suspension_exceptions e
          where e.suspension_id = v_suspension.id
            and e.matchday_id = m.id
            and e.revoked_at is null
        )
      order by m.match_date, m.kickoff_time nulls last, m.created_at, m.id
      limit 1
      for update;

    if v_matchday_id is not null then
      v_used_matchdays := array_append(v_used_matchdays, v_matchday_id);
    end if;

    v_new_values := jsonb_build_object(
      'intended_matchday_id', v_matchday_id,
      'intended_matchday_date_snapshot', v_match_date,
      'intended_matchday_opponent_snapshot', v_opponent,
      'manual_target_locked', false
    );

    if v_old_values is distinct from v_new_values then
      update public.training_suspensions
      set intended_matchday_id = v_matchday_id,
          intended_matchday_date_snapshot = v_match_date,
          intended_matchday_opponent_snapshot = v_opponent,
          manual_target_locked = false
      where id = v_suspension.id;

      insert into public.training_suspension_audit(
        suspension_id, action, old_values, new_values, reason,
        changed_by, changed_by_snapshot, changed_at
      ) values (
        v_suspension.id, 'target_changed', v_old_values, v_new_values,
        'Automatische Zuordnung bzw. Neuzuordnung nach einer Spieltagsänderung.',
        p_actor_id, v_actor_name, now()
      );
      v_changed := v_changed + 1;
    end if;
  end loop;

  return v_changed;
end;
$function$;

drop function public.e24_transfer_in_progress();
drop table public.e24_transfer_tx;
drop table public.player_team_transfers;
drop function public.e24_transfers_reject_mutation();
drop function public.e24_person_player_ids(uuid);
drop function public.e24_event_at(date,time);

alter table public.player_team_memberships drop constraint ptm_start_reason_check;
alter table public.player_team_memberships drop constraint ptm_end_reason_check;
alter table public.player_team_memberships
  add constraint ptm_paket1_initial_open check (start_reason = 'initial' and valid_to is null and end_reason is null);
comment on table public.player_team_memberships is
  'E24: Zugehörigkeitszeiträume Spieler–Mannschaft. Paket 1: genau ein offener initial-Zeitraum je Spieler, gekoppelt an players.team_id/created_at.';

do $post$
begin
  if md5(pg_get_functiondef('public.protect_player_active_status()'::regprocedure)) <> 'f6ae30d5f496a1fb50b7582963d05f01'
     or md5(pg_get_functiondef('public.e05_assign_player_suspensions(uuid,uuid,uuid)'::regprocedure)) <> '33a6bf56b47a10858b9bae7e0cc1d08a' then
    raise exception 'E24 2a Rollback: Funktionen nicht wortgleich wiederhergestellt';
  end if;
end;
$post$;

commit;
