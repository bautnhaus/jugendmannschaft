\set ON_ERROR_STOP on
-- E24 Paket 2a: isolierte Test-Fixture. Bildet die per lesender DEV-Prüfung
-- (13.12.2026, V1–V13) bestätigten Strukturen nach. Keine echten Daten.
-- protect_player_active_status und e05_assign_player_suspensions sind wortgleich DEV
-- (md5 wird von der Migration geprüft).
do $$ begin
  if not exists(select 1 from pg_roles where rolname='anon') then create role anon nologin; end if;
  if not exists(select 1 from pg_roles where rolname='authenticated') then create role authenticated nologin; end if;
  if not exists(select 1 from pg_roles where rolname='service_role') then create role service_role nologin bypassrls; end if;
end $$;

create schema if not exists auth;
grant usage on schema auth to anon, authenticated, service_role;
create table auth.users(id uuid primary key);
create or replace function auth.uid() returns uuid language sql stable as $$
  select nullif(current_setting('request.jwt.claim.sub',true),'')::uuid
$$;
grant execute on function auth.uid() to anon, authenticated, service_role;
grant usage on schema public to anon, authenticated, service_role;

-- Verein, Mannschaften, Rollen
create table public.clubs(id uuid primary key, name text not null);
create table public.teams(
  id uuid primary key, name text not null, club_id uuid references public.clubs(id) on delete restrict,
  active boolean not null default true, created_at timestamptz not null default now(), updated_at timestamptz not null default now(),
  recommended_squad_size integer not null default 14);
create table public.profiles(id uuid primary key, display_name text);
create table public.global_user_roles(user_id uuid, role text);
create table public.team_member_roles(team_id uuid, user_id uuid, role text);
create table public.user_club_context(user_id uuid, club_id uuid);
create table public.club_members(user_id uuid, club_id uuid);
create table public.club_member_roles(user_id uuid, role text);
create table public.test_selected_context(user_id uuid, team_id uuid);

create function public.is_super_admin() returns boolean language sql stable security definer set search_path to 'pg_catalog','public' as $$
  select exists(select 1 from public.global_user_roles where user_id=auth.uid() and role='super_admin') $$;
create function public.is_team_member(p_team_id uuid) returns boolean language sql stable security definer set search_path to 'pg_catalog','public' as $$
  select exists(select 1 from public.team_member_roles where user_id=auth.uid() and team_id=p_team_id) $$;
create function public.has_selected_team_context(p_team_id uuid) returns boolean language sql stable security definer set search_path to 'pg_catalog','public' as $$
  select public.is_super_admin() and exists(select 1 from public.test_selected_context where user_id=auth.uid() and team_id=p_team_id) $$;
-- wie DEV (V12)
create function public.is_team_admin(p_team_id uuid) returns boolean language sql stable security definer set search_path to 'pg_catalog','public' as $$
  SELECT auth.uid() IS NOT NULL AND CASE WHEN public.is_super_admin() THEN public.has_selected_team_context(p_team_id)
    ELSE EXISTS (SELECT 1 FROM public.team_member_roles r WHERE r.team_id = p_team_id AND r.user_id = auth.uid() AND r.role = 'admin') END; $$;
create function public.can_manage_club_context(p_club_id uuid) returns boolean language sql stable security definer set search_path to 'pg_catalog','public' as $$
  SELECT auth.uid() IS NOT NULL AND CASE
    WHEN public.is_super_admin() THEN EXISTS (SELECT 1 FROM public.user_club_context ctx WHERE ctx.user_id = auth.uid() AND ctx.club_id = p_club_id)
    ELSE EXISTS (SELECT 1 FROM public.club_members cm JOIN public.club_member_roles cmr ON cmr.user_id = cm.user_id
                 WHERE cm.user_id = auth.uid() AND cm.club_id = p_club_id AND cmr.role = 'club_admin') END; $$;

-- Spieler wie DEV (Spalten, Constraints, Trigger, RLS)
create table public.players(
  id uuid primary key default gen_random_uuid(),
  team_id uuid not null references public.teams(id) on delete cascade,
  name text not null, level text, active boolean not null default true,
  created_at timestamptz not null default now(), updated_at timestamptz not null default now(),
  photo_data text, first_name text, last_name text, notes text, birth_year integer, preferred_foot text, photo_path text,
  constraint players_level_check check (level is null or level = any (array['Einsteiger','Fortgeschritten','Stark','Profi'])),
  constraint players_preferred_foot_check check (preferred_foot is null or preferred_foot = any (array['links','rechts','beidfüßig']))
);
create function public.prevent_player_team_change() returns trigger language plpgsql set search_path to 'pg_catalog','public' as $function$
BEGIN
  IF NEW.team_id IS DISTINCT FROM OLD.team_id THEN
    RAISE EXCEPTION 'Die Mannschaftszuordnung eines Spielers kann nicht direkt geändert werden.' USING ERRCODE='42501';
  END IF;
  RETURN NEW;
END;
$function$;
create trigger prevent_player_team_change before update of team_id on public.players for each row execute function public.prevent_player_team_change();
create function public.set_updated_at() returns trigger language plpgsql as $$ begin new.updated_at=now(); return new; end $$;
create trigger players_updated_at before update on public.players for each row execute function public.set_updated_at();
CREATE OR REPLACE FUNCTION public.protect_player_active_status()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'pg_catalog', 'public'
AS $function$
begin
  if new.active is distinct from old.active
     and not public.is_team_admin(old.team_id)
     and not (public.is_super_admin() and public.has_selected_team_context(old.team_id)) then
    raise exception 'Nur ein Team-Admin oder Super Admin im ausgewählten Mannschaftskontext darf den Aktivstatus eines Spielers ändern.'
      using errcode = '42501';
  end if;
  return new;
end;
$function$;
create trigger protect_player_active_status before update on public.players for each row execute function public.protect_player_active_status();

alter table public.players enable row level security;
grant select, insert, update, delete on public.players to authenticated;
create policy players_select on public.players for select to authenticated using (public.is_team_member(team_id));
create policy players_select_context_admin on public.players for select to authenticated using (public.has_selected_team_context(team_id));
create policy "Team members can update players" on public.players for update to authenticated using (public.is_team_member(team_id)) with check (public.is_team_member(team_id));
create policy players_delete on public.players for delete to authenticated using (public.is_team_admin(team_id));

-- Positionen
create table public.positions(id uuid primary key default gen_random_uuid(), team_id uuid not null references public.teams(id) on delete cascade, name text not null, unique(team_id,name));
create table public.player_positions(player_id uuid references public.players(id) on delete cascade, position_id uuid references public.positions(id) on delete cascade, primary key(player_id,position_id));

-- Termine
create table public.trainings(id uuid primary key default gen_random_uuid(), team_id uuid not null references public.teams(id) on delete cascade, season_id uuid,
  training_date date not null, start_time time, name text, status text not null default 'planned', created_at timestamptz not null default now());
create table public.matchdays(id uuid primary key default gen_random_uuid(), team_id uuid not null references public.teams(id) on delete cascade, season_id uuid,
  match_date date not null, kickoff_time time, opponent text, status text, created_at timestamptz not null default now());
create table public.attendance(training_id uuid references public.trainings(id) on delete cascade, player_id uuid references public.players(id) on delete cascade, present boolean, primary key(training_id,player_id));
create table public.training_responses(training_id uuid references public.trainings(id) on delete cascade, player_id uuid references public.players(id) on delete cascade,
  status text not null, created_at timestamptz not null default now(), primary key(training_id,player_id),
  constraint training_responses_status_check check (status = any (array['open','yes','no'])));
create table public.training_players(training_id uuid references public.trainings(id) on delete cascade, player_id uuid references public.players(id) on delete cascade,
  team_number integer, goalkeeper boolean, primary key(training_id,player_id));
create table public.matchday_players(matchday_id uuid references public.matchdays(id) on delete cascade, player_id uuid references public.players(id) on delete cascade,
  team_number integer, goalkeeper boolean, played boolean, primary key(matchday_id,player_id));
create table public.matchday_attendance(matchday_id uuid references public.matchdays(id) on delete cascade, player_id uuid references public.players(id) on delete cascade,
  present boolean, updated_at timestamptz, primary key(matchday_id,player_id));
-- vereinfachte Leserechte/Schreibrechte über die Mannschaft des Termins
grant select on public.trainings, public.matchdays to authenticated;
grant select, insert, delete on public.training_players, public.matchday_players to authenticated;
alter table public.attendance enable row level security;
alter table public.training_responses enable row level security;
alter table public.matchday_attendance enable row level security;
grant select, insert, update, delete on public.attendance, public.training_responses, public.matchday_attendance to authenticated;
create policy att_all on public.attendance for all to authenticated
  using (exists(select 1 from public.trainings t where t.id=training_id and public.is_team_member(t.team_id)))
  with check (exists(select 1 from public.trainings t where t.id=training_id and public.is_team_member(t.team_id)));
create policy tr_all on public.training_responses for all to authenticated
  using (exists(select 1 from public.trainings t where t.id=training_id and public.is_team_member(t.team_id)))
  with check (exists(select 1 from public.trainings t where t.id=training_id and public.is_team_member(t.team_id)));
create policy ma_all on public.matchday_attendance for all to authenticated
  using (exists(select 1 from public.matchdays m where m.id=matchday_id and public.is_team_member(m.team_id)))
  with check (exists(select 1 from public.matchdays m where m.id=matchday_id and public.is_team_member(m.team_id)));

-- „nur aktive Spieler“ (wie DEV, V10)
create function public.require_active_player_for_new_assignment() returns trigger language plpgsql set search_path to 'pg_catalog','public' as $function$
DECLARE v_player_active boolean;
BEGIN
  IF TG_OP = 'INSERT' THEN SELECT p.active INTO v_player_active FROM public.players p WHERE p.id = NEW.player_id;
  ELSIF NEW.player_id IS DISTINCT FROM OLD.player_id THEN SELECT p.active INTO v_player_active FROM public.players p WHERE p.id = NEW.player_id;
  ELSE RETURN NEW; END IF;
  IF v_player_active IS DISTINCT FROM TRUE THEN RAISE EXCEPTION 'Neue Zuordnungen sind nur fuer aktive Spieler erlaubt.' USING ERRCODE = '23514'; END IF;
  RETURN NEW;
END;
$function$;
create trigger require_active_player_insert_training before insert on public.training_players for each row execute function public.require_active_player_for_new_assignment();
create trigger require_active_player_insert_matchday before insert on public.matchday_players for each row execute function public.require_active_player_for_new_assignment();

-- Karten/Sperren (Spalten wie DEV, V9)
create table public.training_behavior_events(id uuid primary key default gen_random_uuid(), team_id uuid not null, season_id uuid, training_id uuid,
  training_date_snapshot date not null, player_id uuid references public.players(id) on delete set null, player_name_snapshot text not null default 'x',
  event_type text not null default 'red_card', status text not null default 'active');
create table public.training_suspensions(
  id uuid primary key default gen_random_uuid(), team_id uuid not null, season_id uuid not null, player_id uuid references public.players(id) on delete set null,
  player_name_snapshot text not null, source_event_id uuid not null references public.training_behavior_events(id), suspension_type text not null, status text not null,
  intended_matchday_id uuid, intended_matchday_date_snapshot date, intended_matchday_opponent_snapshot text,
  served_matchday_id uuid, served_matchday_date_snapshot date, served_matchday_opponent_snapshot text,
  created_by uuid, created_at timestamptz not null default now(), served_at timestamptz, expired_at timestamptz,
  voided_by uuid, voided_at timestamptz, void_reason text, manual_target_locked boolean not null default false,
  constraint training_suspensions_status_check check (status = any (array['open','served','expired','voided'])),
  constraint training_suspensions_served_metadata_check check (((status = 'served') and served_matchday_id is not null and served_at is not null) or ((status <> 'served') and served_at is null and served_matchday_id is null)));
create table public.training_suspension_exceptions(id uuid primary key default gen_random_uuid(), suspension_id uuid, matchday_id uuid, revoked_at timestamptz);
create table public.training_suspension_audit(id uuid primary key default gen_random_uuid(), suspension_id uuid, action text, old_values jsonb, new_values jsonb,
  reason text, changed_by uuid, changed_by_snapshot text, changed_at timestamptz);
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

-- Ableistung wie DEV (V9, Logik übernommen)
create function public.serve_matchday_suspensions(p_matchday_id uuid) returns integer language plpgsql security definer set search_path to 'pg_catalog','public','auth' as $function$
declare v_actor uuid := auth.uid(); v_team_id uuid; v_match_season_id uuid; v_match_date date; v_opponent text; v_match_status text;
  v_suspension record; v_served integer := 0; v_players uuid[] := '{}'::uuid[]; v_player uuid;
begin
  if v_actor is null then raise exception using errcode='42501', message='Authentication required'; end if;
  select m.team_id,m.season_id,m.match_date,m.opponent,m.status into v_team_id,v_match_season_id,v_match_date,v_opponent,v_match_status
    from public.matchdays m where m.id=p_matchday_id for update;
  if not exists (select 1 from public.team_member_roles r where r.team_id=v_team_id and r.user_id=v_actor and r.role in ('trainer','admin'))
     and not public.has_selected_team_context(v_team_id) then raise exception using errcode='42501', message='Team permission required'; end if;
  if v_match_status is distinct from 'done' then raise exception using errcode='23514', message='Only a completed matchday can serve suspensions'; end if;
  for v_suspension in select s.* from public.training_suspensions s
    where s.team_id=v_team_id and s.season_id=v_match_season_id and s.status='open' and s.intended_matchday_id=p_matchday_id for update loop
    update public.training_suspensions set status='served', served_matchday_id=p_matchday_id, served_matchday_date_snapshot=v_match_date,
      served_matchday_opponent_snapshot=v_opponent, served_at=now() where id=v_suspension.id;
    v_served := v_served + 1;
    if v_suspension.player_id is not null and not (v_suspension.player_id = any(v_players)) then v_players := array_append(v_players,v_suspension.player_id); end if;
  end loop;
  foreach v_player in array v_players loop perform public.e05_assign_player_suspensions(v_team_id,v_player,v_actor); end loop;
  return v_served;
end;
$function$;
grant execute on function public.serve_matchday_suspensions(uuid) to authenticated;

-- Vormerkungen (E23, Spalten und Regeln wie DEV, V8)
create table public.matchday_nomination_reminders(
  id uuid primary key default gen_random_uuid(), team_id uuid not null references public.teams(id) on delete cascade, team_name_snapshot text not null,
  player_id uuid references public.players(id) on delete set null, player_name_snapshot text not null,
  source_matchday_id uuid references public.matchdays(id) on delete set null, source_matchday_date_snapshot date not null,
  source_matchday_opponent_snapshot text, source_nomination_snapshot jsonb, status text not null, reason text not null,
  created_by uuid, created_by_snapshot text, created_at timestamptz not null default now(),
  fulfilled_matchday_id uuid references public.matchdays(id) on delete set null, fulfilled_matchday_date_snapshot date, fulfilled_at timestamptz,
  cancelled_by uuid, cancelled_by_snapshot text, cancelled_at timestamptz, cancel_reason text,
  constraint matchday_nomination_reminders_status_check check (status = any (array['pending','fulfilled','cancelled'])),
  constraint matchday_nomination_reminders_state_check check ((((status = 'pending') AND (fulfilled_at IS NULL) AND (fulfilled_matchday_id IS NULL) AND (cancelled_at IS NULL) AND (cancelled_by IS NULL) AND (cancel_reason IS NULL)) OR ((status = 'fulfilled') AND (fulfilled_at IS NOT NULL) AND (fulfilled_matchday_id IS NOT NULL) AND (cancelled_at IS NULL) AND (cancelled_by IS NULL) AND (cancel_reason IS NULL)) OR ((status = 'cancelled') AND (fulfilled_at IS NULL) AND (fulfilled_matchday_id IS NULL) AND (cancelled_at IS NOT NULL) AND (NULLIF(btrim(cancel_reason), '') IS NOT NULL)))));
create table public.matchday_nomination_reminder_audit(id uuid primary key default gen_random_uuid(), reminder_id uuid not null references public.matchday_nomination_reminders(id) on delete restrict,
  action text not null, old_values jsonb, new_values jsonb, reason text not null, changed_by uuid, changed_by_snapshot text, changed_at timestamptz not null default now(),
  constraint matchday_nomination_reminder_audit_action_check check (action = any (array['created','fulfilled','cancelled','reopened'])));
create function public.epic23_reopen_nomination_reminder_on_delete() returns trigger language plpgsql security definer set search_path to 'pg_catalog','public','auth' as $function$
declare v_match_date date; v_actor uuid:=auth.uid(); v_actor_name text; v_now timestamptz:=clock_timestamp(); v_reminder record;
begin
 perform pg_advisory_xact_lock(hashtextextended(old.player_id::text,0));
 select m.match_date into v_match_date from public.matchdays m where m.id=old.matchday_id;
 if v_match_date is null then return old; end if;
 for v_reminder in
  select r.* from public.matchday_nomination_reminders r
  where r.status='fulfilled' and r.player_id=old.player_id and r.fulfilled_matchday_id=old.matchday_id
  and v_match_date > r.source_matchday_date_snapshot for update
 loop
  if not exists(select 1 from public.matchday_players mp join public.matchdays m on m.id=mp.matchday_id
    where mp.player_id=old.player_id and m.match_date > v_reminder.source_matchday_date_snapshot) then
   select display_name into v_actor_name from public.profiles where id=v_actor;
   update public.matchday_nomination_reminders set status='pending',fulfilled_matchday_id=null,
    fulfilled_matchday_date_snapshot=null,fulfilled_at=null where id=v_reminder.id;
   insert into public.matchday_nomination_reminder_audit(reminder_id,action,old_values,new_values,reason,changed_by,changed_by_snapshot,changed_at)
   values(v_reminder.id,'reopened',jsonb_build_object('status','fulfilled','fulfilled_matchday_id',old.matchday_id,'fulfilled_matchday_date',v_match_date),
    jsonb_build_object('status','pending'),'Automatisch wieder geöffnet: Die Nominierung für den erfüllenden Spieltag wurde entfernt.',v_actor,v_actor_name,v_now);
  end if;
 end loop;
 return old;
end;
$function$;
create trigger matchday_players_reopen_nomination_reminder after delete on public.matchday_players for each row execute function public.epic23_reopen_nomination_reminder_on_delete();

-- Testdaten ------------------------------------------------------------------------
-- Verein 1: A (aktiv), B (aktiv), D (inaktiv); Verein 2: X
insert into public.clubs values ('30000000-0000-0000-0000-000000000001','Verein 1'),('30000000-0000-0000-0000-000000000002','Verein 2');
insert into public.teams(id,name,club_id,active) values
  ('10000000-0000-0000-0000-00000000000a','U11 A','30000000-0000-0000-0000-000000000001',true),
  ('10000000-0000-0000-0000-00000000000b','U11 B','30000000-0000-0000-0000-000000000001',true),
  ('10000000-0000-0000-0000-00000000000d','U11 D','30000000-0000-0000-0000-000000000001',false),
  ('10000000-0000-0000-0000-00000000000e','Fremd X','30000000-0000-0000-0000-000000000002',true);
-- Benutzer: a1 Admin A, b1 Admin B, ca Vereinsadmin V1 (ohne Mannschaft), cx Vereinsadmin V2,
--           sa Superadmin mit Vereinskontext V1, s0 Superadmin ohne Kontext
insert into auth.users values ('00000000-0000-0000-0000-0000000000a1'),('00000000-0000-0000-0000-0000000000b1'),('00000000-0000-0000-0000-0000000000ca'),
  ('00000000-0000-0000-0000-0000000000cf'),('00000000-0000-0000-0000-0000000000aa'),('00000000-0000-0000-0000-0000000000a0');
insert into public.profiles values ('00000000-0000-0000-0000-0000000000ca','Vereinsadmin Test'),('00000000-0000-0000-0000-0000000000aa','Superadmin Test');
insert into public.team_member_roles values ('10000000-0000-0000-0000-00000000000a','00000000-0000-0000-0000-0000000000a1','admin'),
  ('10000000-0000-0000-0000-00000000000b','00000000-0000-0000-0000-0000000000b1','admin');
insert into public.club_members values ('00000000-0000-0000-0000-0000000000ca','30000000-0000-0000-0000-000000000001'),('00000000-0000-0000-0000-0000000000cf','30000000-0000-0000-0000-000000000002');
insert into public.club_member_roles values ('00000000-0000-0000-0000-0000000000ca','club_admin'),('00000000-0000-0000-0000-0000000000cf','club_admin');
insert into public.global_user_roles values ('00000000-0000-0000-0000-0000000000aa','super_admin'),('00000000-0000-0000-0000-0000000000a0','super_admin');
insert into public.user_club_context values ('00000000-0000-0000-0000-0000000000aa','30000000-0000-0000-0000-000000000001');

insert into public.positions(id,team_id,name) values
  ('40000000-0000-0000-0000-0000000000a1','10000000-0000-0000-0000-00000000000a','Torwart'),
  ('40000000-0000-0000-0000-0000000000a2','10000000-0000-0000-0000-00000000000a','Sturm'),
  ('40000000-0000-0000-0000-0000000000b1','10000000-0000-0000-0000-00000000000b','Torwart');

insert into public.players(id,team_id,name,first_name,last_name,level,preferred_foot,birth_year,notes,photo_data,active,created_at) values
  ('20000000-0000-0000-0000-000000000001','10000000-0000-0000-0000-00000000000a','Lena','Lena','Test','Stark','links',2015,'A-Notiz','data:image/png;base64,TEST',true, now()-interval '60 days'),
  ('20000000-0000-0000-0000-000000000002','10000000-0000-0000-0000-00000000000a','Tim','Tim','Test',null,null,2015,null,null,true, now()-interval '60 days'),
  ('20000000-0000-0000-0000-000000000003','10000000-0000-0000-0000-00000000000a','Mia','Mia','Test',null,null,2015,null,null,false,now()-interval '60 days'),
  ('20000000-0000-0000-0000-000000000004','10000000-0000-0000-0000-00000000000b','Ole','Ole','Test',null,null,2015,null,null,true, now()-interval '60 days'),
  ('20000000-0000-0000-0000-000000000005','10000000-0000-0000-0000-00000000000e','Xaver','Xaver','Test',null,null,2015,null,null,true, now()-interval '60 days'),
  ('20000000-0000-0000-0000-000000000006','10000000-0000-0000-0000-00000000000a','Paul','Paul','Test',null,null,2015,null,null,true, now()-interval '60 days');
insert into public.player_positions values ('20000000-0000-0000-0000-000000000001','40000000-0000-0000-0000-0000000000a1'),('20000000-0000-0000-0000-000000000001','40000000-0000-0000-0000-0000000000a2');

-- Termine A (vergangen/kommend) und B
insert into public.trainings(id,team_id,season_id,training_date,start_time,name) values
  ('50000000-0000-0000-0000-0000000000a1','10000000-0000-0000-0000-00000000000a','60000000-0000-0000-0000-00000000000a',current_date-7,'18:00','A vergangen'),
  ('50000000-0000-0000-0000-0000000000a2','10000000-0000-0000-0000-00000000000a','60000000-0000-0000-0000-00000000000a',current_date+7,'18:00','A kommend'),
  ('50000000-0000-0000-0000-0000000000b1','10000000-0000-0000-0000-00000000000b','60000000-0000-0000-0000-00000000000b',current_date+7,'17:00','B kommend');
insert into public.matchdays(id,team_id,season_id,match_date,kickoff_time,opponent,status) values
  ('70000000-0000-0000-0000-0000000000a1','10000000-0000-0000-0000-00000000000a','60000000-0000-0000-0000-00000000000a',current_date-3,'10:00','Gegner 1','done'),
  ('70000000-0000-0000-0000-0000000000a2','10000000-0000-0000-0000-00000000000a','60000000-0000-0000-0000-00000000000a',current_date+5,'10:00','Gegner 2','planned'),
  ('70000000-0000-0000-0000-0000000000a3','10000000-0000-0000-0000-00000000000a','60000000-0000-0000-0000-00000000000a',current_date+12,'10:00','Gegner 3','planned');

-- Lena: Zusagen, Anwesenheit, Gruppenzuordnung, Rückmeldung, Nominierungen, Vormerkung
insert into public.training_responses(training_id,player_id,status) values
  ('50000000-0000-0000-0000-0000000000a1','20000000-0000-0000-0000-000000000001','yes'),
  ('50000000-0000-0000-0000-0000000000a2','20000000-0000-0000-0000-000000000001','yes');
insert into public.attendance values ('50000000-0000-0000-0000-0000000000a1','20000000-0000-0000-0000-000000000001',true);
insert into public.training_players values ('50000000-0000-0000-0000-0000000000a2','20000000-0000-0000-0000-000000000001',1,false);
insert into public.matchday_attendance(matchday_id,player_id,present) values ('70000000-0000-0000-0000-0000000000a2','20000000-0000-0000-0000-000000000001',true);
insert into public.matchday_players(matchday_id,player_id,played) values
  ('70000000-0000-0000-0000-0000000000a1','20000000-0000-0000-0000-000000000001',true),
  ('70000000-0000-0000-0000-0000000000a2','20000000-0000-0000-0000-000000000001',null);
insert into public.matchday_nomination_reminders(id,team_id,team_name_snapshot,player_id,player_name_snapshot,source_matchday_id,source_matchday_date_snapshot,status,reason,fulfilled_matchday_id,fulfilled_matchday_date_snapshot,fulfilled_at)
values ('80000000-0000-0000-0000-000000000001','10000000-0000-0000-0000-00000000000a','U11 A','20000000-0000-0000-0000-000000000001','Lena Test',
  '70000000-0000-0000-0000-0000000000a1',current_date-3,'fulfilled','Beim nächsten Mal nominieren','70000000-0000-0000-0000-0000000000a2',current_date+5,now());

-- Tim: offene rote Sperre, dem kommenden A-Spieltag zugeordnet
insert into public.training_behavior_events(id,team_id,season_id,training_id,training_date_snapshot,player_id)
values ('90000000-0000-0000-0000-000000000001','10000000-0000-0000-0000-00000000000a','60000000-0000-0000-0000-00000000000a','50000000-0000-0000-0000-0000000000a1',current_date-10,'20000000-0000-0000-0000-000000000002');
insert into public.training_suspensions(id,team_id,season_id,player_id,player_name_snapshot,source_event_id,suspension_type,status,intended_matchday_id,intended_matchday_date_snapshot,intended_matchday_opponent_snapshot)
values ('91000000-0000-0000-0000-000000000001','10000000-0000-0000-0000-00000000000a','60000000-0000-0000-0000-00000000000a','20000000-0000-0000-0000-000000000002','Tim Test',
  '90000000-0000-0000-0000-000000000001','red','open','70000000-0000-0000-0000-0000000000a2',current_date+5,'Gegner 2');
