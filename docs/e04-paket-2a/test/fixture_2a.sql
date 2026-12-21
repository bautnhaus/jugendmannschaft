\set ON_ERROR_STOP on
-- E04 Paket 2a: Ergänzung der Fixture aus Paket 1a (läuft nach 1a-Fixture und 1a-Migration).
-- Funktionstexte admin_create_team, admin_update_team_details, close_team_season wörtlich DEV
-- (DB-READ-2026-12-20-E04-07). Policies auf trainings/matchdays wie DEV (V8). Keine echten Daten.

alter table auth.users add column email text;
update auth.users set email = id::text || '@test.invalid';
insert into auth.users(id, email) values
  ('00000000-0000-0000-0000-0000000000a8', 'neu-a8@test.invalid'),   -- Vereinsmitglied A, noch ohne Mannschaft
  ('00000000-0000-0000-0000-0000000000b8', 'neu-b8@test.invalid');   -- Vereinsmitglied B, noch ohne Mannschaft
insert into public.club_members values
  ('00000000-0000-0000-0000-0000000000a8','c0000000-0000-0000-0000-00000000000a'),
  ('00000000-0000-0000-0000-0000000000b8','c0000000-0000-0000-0000-00000000000b');
insert into public.profiles(id, display_name) values ('00000000-0000-0000-0000-0000000000a2', 'Admin A1');

alter table public.teams alter column id set default gen_random_uuid();
alter table public.teams add column recommended_squad_size integer not null default 16,
  add column birth_cohorts text, add column abbreviation text;
alter table public.team_member_roles add constraint team_member_roles_key unique (team_id, user_id, role);
create table public.team_members(team_id uuid references public.teams(id) on delete cascade, user_id uuid, role text,
  unique (team_id, user_id));
insert into public.team_members select team_id, user_id, role from public.team_member_roles;

-- E05 (nur was close_team_season braucht)
alter table public.team_season_closure_audit add column closed_by uuid, add column expired_suspensions_count integer not null default 0;
create table public.training_suspensions(id uuid primary key default gen_random_uuid(),
  team_id uuid not null, season_id uuid references public.seasons(id), player_id uuid, player_name_snapshot text,
  suspension_type text, status text not null default 'open', intended_matchday_id uuid,
  intended_matchday_date_snapshot date, intended_matchday_opponent_snapshot text, expired_at timestamptz);
create table public.training_suspension_audit(suspension_id uuid, action text, old_values jsonb, new_values jsonb,
  reason text, changed_by uuid, changed_at timestamptz);

-- Termine: weitere Policies wie DEV (V8)
create policy trainings_delete on public.trainings for delete to authenticated using (is_team_member(team_id));
create policy matchdays_update on public.matchdays for update to authenticated using (is_team_member(team_id)) with check (is_team_member(team_id));
create policy matchdays_delete on public.matchdays for delete to authenticated using (is_team_member(team_id));
create policy trainings_select_context_admin on public.trainings for select to authenticated using (has_selected_team_context(team_id));
create policy matchdays_select_context_admin on public.matchdays for select to authenticated using (has_selected_team_context(team_id));
create policy trainings_super_admin_context_insert on public.trainings for insert to authenticated
  with check ((EXISTS (SELECT 1 FROM global_user_roles g WHERE g.user_id = auth.uid() AND g.role = 'super_admin')) AND has_selected_team_context(team_id));
create policy trainings_super_admin_context_update on public.trainings for update to authenticated
  using ((EXISTS (SELECT 1 FROM global_user_roles g WHERE g.user_id = auth.uid() AND g.role = 'super_admin')) AND has_selected_team_context(team_id))
  with check ((EXISTS (SELECT 1 FROM global_user_roles g WHERE g.user_id = auth.uid() AND g.role = 'super_admin')) AND has_selected_team_context(team_id));
create policy matchdays_super_admin_context_insert on public.matchdays for insert to authenticated
  with check ((EXISTS (SELECT 1 FROM global_user_roles g WHERE g.user_id = auth.uid() AND g.role = 'super_admin')) AND has_selected_team_context(team_id));

CREATE OR REPLACE FUNCTION public.admin_create_team(p_club_id uuid, p_name text, p_recommended_squad_size integer DEFAULT 16, p_birth_cohorts text DEFAULT NULL::text, p_abbreviation text DEFAULT NULL::text, p_season_name text DEFAULT NULL::text, p_team_admin_user_id uuid DEFAULT NULL::uuid)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public', 'auth'
AS $function$
DECLARE
    v_team_id uuid;
    v_target_email text;
    v_is_super_admin boolean := public.is_super_admin();
    v_is_club_admin boolean := false;
BEGIN
    IF auth.uid() IS NULL THEN
        RAISE EXCEPTION 'Anmeldung erforderlich'
            USING ERRCODE = '42501';
    END IF;

    IF v_is_super_admin THEN
        IF NOT EXISTS (
            SELECT 1
            FROM public.user_club_context AS ctx
            WHERE ctx.user_id = auth.uid()
              AND ctx.club_id = p_club_id
        ) THEN
            RAISE EXCEPTION
                'Bitte wählen Sie zuerst genau diesen Verein aus'
                USING ERRCODE = '42501';
        END IF;
    ELSE
        SELECT EXISTS (
            SELECT 1
            FROM public.club_members AS cm
            JOIN public.club_member_roles AS cmr
              ON cmr.user_id = cm.user_id
            WHERE cm.user_id = auth.uid()
              AND cm.club_id = p_club_id
              AND cmr.role = 'club_admin'
        )
        INTO v_is_club_admin;

        IF NOT v_is_club_admin THEN
            RAISE EXCEPTION 'Keine Berechtigung für diesen Verein'
                USING ERRCODE = '42501';
        END IF;
    END IF;

    IF nullif(btrim(p_name), '') IS NULL THEN
        RAISE EXCEPTION 'Mannschaftsname darf nicht leer sein'
            USING ERRCODE = '22023';
    END IF;

    IF p_recommended_squad_size IS NULL
       OR p_recommended_squad_size < 1
       OR p_recommended_squad_size > 100 THEN
        RAISE EXCEPTION
            'Kadergröße muss zwischen 1 und 100 liegen'
            USING ERRCODE = '22023';
    END IF;

    IF p_team_admin_user_id IS NULL THEN
        RAISE EXCEPTION 'Bitte einen Mannschaftsadmin auswählen'
            USING ERRCODE = '22023';
    END IF;

    SELECT u.email
    INTO v_target_email
    FROM auth.users AS u
    WHERE u.id = p_team_admin_user_id
    FOR UPDATE;

    IF NOT FOUND OR nullif(btrim(v_target_email), '') IS NULL THEN
        RAISE EXCEPTION
            'Der ausgewählte Mannschaftsadmin besitzt kein gültiges Benutzerkonto'
            USING ERRCODE = '22023';
    END IF;



    IF NOT EXISTS (
        SELECT 1
        FROM public.club_members AS cm
        WHERE cm.user_id = p_team_admin_user_id
          AND cm.club_id = p_club_id
    ) THEN
        RAISE EXCEPTION
            'Der ausgewählte Mannschaftsadmin ist kein Mitglied dieses Vereins'
            USING ERRCODE = '23514';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM public.team_members AS tm
        WHERE tm.user_id = p_team_admin_user_id
    )
    OR EXISTS (
        SELECT 1
        FROM public.team_member_roles AS tmr
        WHERE tmr.user_id = p_team_admin_user_id
    ) THEN
        RAISE EXCEPTION
            'Der ausgewählte Mannschaftsadmin gehört bereits einer Mannschaft an'
            USING ERRCODE = '23514';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM public.clubs AS c
        WHERE c.id = p_club_id
    ) THEN
        RAISE EXCEPTION 'Verein nicht gefunden'
            USING ERRCODE = '22023';
    END IF;

    INSERT INTO public.teams (
        name,
        club_id,
        recommended_squad_size,
        birth_cohorts,
        abbreviation
    )
    VALUES (
        btrim(p_name),
        p_club_id,
        p_recommended_squad_size,
        nullif(btrim(p_birth_cohorts), ''),
        nullif(btrim(p_abbreviation), '')
    )
    RETURNING id INTO v_team_id;

    INSERT INTO public.team_members (team_id, user_id, role)
    VALUES (v_team_id, p_team_admin_user_id, 'admin')
    ON CONFLICT (team_id, user_id)
    DO UPDATE SET role = 'admin';

    INSERT INTO public.team_member_roles (team_id, user_id, role)
    VALUES (v_team_id, p_team_admin_user_id, 'admin')
    ON CONFLICT (team_id, user_id, role) DO NOTHING;

    IF nullif(btrim(p_season_name), '') IS NOT NULL THEN
        INSERT INTO public.seasons (team_id, name, is_active)
        VALUES (v_team_id, btrim(p_season_name), true);
    END IF;

    RETURN v_team_id;
END;
$function$;

CREATE OR REPLACE FUNCTION public.admin_update_team_details(p_team_id uuid, p_name text, p_recommended_squad_size integer, p_birth_cohorts text, p_abbreviation text, p_season_name text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public'
AS $function$
declare
  v_club_id uuid;
  v_is_super boolean := public.is_super_admin();
begin
  if auth.uid() is null then raise exception 'Anmeldung erforderlich' using errcode='42501'; end if;
  select t.club_id into v_club_id from public.teams t where t.id=p_team_id;
  if not found then raise exception 'Mannschaft nicht gefunden' using errcode='22023'; end if;
  if v_club_id is null then raise exception 'Diese Mannschaft ist keinem Verein zugeordnet und kann hier nicht bearbeitet werden' using errcode='22023'; end if;
  if v_is_super then
    if not exists(select 1 from public.user_club_context ctx where ctx.user_id=auth.uid() and ctx.club_id=v_club_id) then
      raise exception 'Bitte wählen Sie zuerst genau diesen Verein aus' using errcode='42501';
    end if;
  elsif not exists(
    select 1 from public.club_members cm
    join public.club_member_roles cmr on cmr.user_id=cm.user_id
    where cm.user_id=auth.uid() and cm.club_id=v_club_id and cmr.role='club_admin'
  ) then
    raise exception 'Nur Vereinsadmins dürfen Mannschaftsstammdaten bearbeiten' using errcode='42501';
  end if;
  if nullif(btrim(p_name),'') is null then raise exception 'Mannschaftsname darf nicht leer sein' using errcode='22023'; end if;
  if p_recommended_squad_size is null or p_recommended_squad_size<1 or p_recommended_squad_size>100 then
    raise exception 'Kadergröße muss zwischen 1 und 100 liegen' using errcode='22023';
  end if;
  update public.teams set name=btrim(p_name), recommended_squad_size=p_recommended_squad_size,
    birth_cohorts=nullif(btrim(p_birth_cohorts),''), abbreviation=nullif(btrim(p_abbreviation),''),
    updated_at=now()
  where id=p_team_id;
  if nullif(btrim(p_season_name),'') is not null then
    if exists(select 1 from public.seasons s where s.team_id=p_team_id and s.is_active) then
      update public.seasons set name=btrim(p_season_name), updated_at=now()
      where team_id=p_team_id and is_active;
    else
      update public.seasons set is_active=false, updated_at=now() where team_id=p_team_id and is_active;
      insert into public.seasons(team_id,name,is_active) values(p_team_id,btrim(p_season_name),true);
    end if;
  else
    update public.seasons set is_active=false, updated_at=now() where team_id=p_team_id and is_active;
  end if;
end;
$function$;

CREATE OR REPLACE FUNCTION public.close_team_season(p_season_id uuid, p_reason text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public', 'auth'
AS $function$
declare
  v_actor uuid := auth.uid();
  v_season public.seasons%rowtype;
  v_actor_name text;
  v_now timestamptz := now();
  v_expired_count integer := 0;
  v_audit_id uuid;
begin
  if v_actor is null then
    raise exception using errcode='42501',message='Authentication required';
  end if;

  if p_season_id is null or nullif(btrim(p_reason),'') is null then
    raise exception using errcode='22023',
      message='Season ID and non-empty closure reason are required';
  end if;

  select * into v_season
  from public.seasons
  where id=p_season_id
  for update;

  if not found then
    raise exception using errcode='P0002',message='Season not found';
  end if;

  if not v_season.is_active then
    raise exception using errcode='23514',message='Season is already closed';
  end if;

  if not exists (
    select 1 from public.team_member_roles r
    where r.team_id=v_season.team_id
      and r.user_id=v_actor
      and r.role='admin'
  ) and not (
    exists (
      select 1 from public.global_user_roles gur
      where gur.user_id=v_actor and gur.role='super_admin'
    )
    and public.has_selected_team_context(v_season.team_id)
  ) then
    raise exception using errcode='42501',
      message='Team admin or selected-context super admin permission required';
  end if;

  select display_name into v_actor_name
  from public.profiles where id=v_actor;

  with expired as (
    update public.training_suspensions s
    set status='expired',
        expired_at=v_now
    where s.team_id=v_season.team_id
      and s.season_id=v_season.id
      and s.status='open'
    returning s.id,s.player_id,s.player_name_snapshot,s.suspension_type,
              s.intended_matchday_id,s.intended_matchday_date_snapshot,
              s.intended_matchday_opponent_snapshot
  ), audited as (
    insert into public.training_suspension_audit(
      suspension_id,action,old_values,new_values,reason,changed_by,changed_at
    )
    select e.id,'expired',
      jsonb_build_object(
        'status','open',
        'intended_matchday_id',e.intended_matchday_id,
        'intended_matchday_date_snapshot',e.intended_matchday_date_snapshot,
        'intended_matchday_opponent_snapshot',e.intended_matchday_opponent_snapshot
      ),
      jsonb_build_object(
        'status','expired',
        'expired_at',v_now,
        'season_id',v_season.id,
        'season_name',v_season.name,
        'player_id',e.player_id,
        'player_name',e.player_name_snapshot,
        'suspension_type',e.suspension_type,
        'closed_by',v_actor,
        'closed_by_snapshot',v_actor_name
      ),
      btrim(p_reason),v_actor,v_now
    from expired e
    returning suspension_id
  )
  select count(*) into v_expired_count from audited;

  update public.seasons
  set is_active=false,
      updated_at=v_now
  where id=v_season.id;

  insert into public.team_season_closure_audit(
    team_id,season_id,closed_by,closed_at,reason,
    expired_suspensions_count,season_name_snapshot
  ) values (
    v_season.team_id,v_season.id,v_actor,v_now,btrim(p_reason),
    v_expired_count,v_season.name
  )
  returning id into v_audit_id;

  return v_audit_id;
end;
$function$;

grant execute on function public.admin_create_team(uuid,text,integer,text,text,text,uuid),
  public.admin_update_team_details(uuid,text,integer,text,text,text),
  public.close_team_season(uuid,text) to authenticated;

-- Testdaten für Paket 2: Vereinssaisons A (eine abgeschlossen, eine laufende, eine kommende, Lücke),
-- Vereinssaison B. Datumswerte relativ zu heute, damit „laufend“ stabil bleibt.
insert into public.club_seasons(id, club_id, name, start_date, end_date, closed_at) values
  ('70000000-0000-0000-0000-0000000000a0','c0000000-0000-0000-0000-00000000000a','Alt',     current_date - 800, current_date - 400, now()),
  ('70000000-0000-0000-0000-0000000000a1','c0000000-0000-0000-0000-00000000000a','Laufend', current_date - 100, current_date + 100, null),
  ('70000000-0000-0000-0000-0000000000a2','c0000000-0000-0000-0000-00000000000a','Kommend', current_date + 101, current_date + 400, null),
  ('70000000-0000-0000-0000-0000000000b1','c0000000-0000-0000-0000-00000000000b','B laufend', current_date - 100, current_date + 100, null);
-- Lücke in Verein A: current_date - 399 bis current_date - 101
create table public.test_2a_before as
  select 'seasons' as t, md5(string_agg(x::text, '|' order by x.id)) as h, count(*) as n from public.seasons x
  union all select 'trainings', md5(string_agg(x::text, '|' order by x.id)), count(*) from public.trainings x
  union all select 'matchdays', md5(string_agg(x::text, '|' order by x.id)), count(*) from public.matchdays x;
