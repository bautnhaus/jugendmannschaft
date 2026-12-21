-- E04 Paket 2a: geschützter Rückweg (Konzept Abschnitt 10)
-- Entfernt nur die Objekte aus 2a und stellt die Mannschaftsformular-Funktionen wörtlich wie vorher her
-- (Text DEV, DB-READ-2026-12-20-E04-07; die PROD-Fassung des Rückwegs nimmt den PROD-Text).
-- Verweigert, sobald ein Verein überführt ist.
-- ENTWURF. Nur nach ausdrücklicher Freigabe ausführen.

begin;

do $preflight$
begin
  if to_regclass('public.club_season_migration') is null then
    raise exception 'E04 2a Rückweg: Paket 2a ist nicht vorhanden';
  end if;
  if exists (select 1 from public.club_season_migration) then
    raise exception 'E04 2a Rückweg: Es ist bereits ein Verein überführt; Rückweg nicht möglich';
  end if;
end;
$preflight$;

drop trigger e04_trainings_season_guard on public.trainings;
drop trigger e04_matchdays_season_guard on public.matchdays;
drop trigger e04_seasons_migrated_guard on public.seasons;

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

drop function public.e04_team_season_calendar(uuid);
drop function public.e04_club_season_calendar(uuid);
drop function public.e04_club_calendar_data(uuid);
drop function public.e04_seasons_migrated_guard();
drop function public.e04_event_season_guard();
drop function public.e04_ensure_team_season(uuid, uuid);
drop function public.e04_club_is_migrated(uuid);
drop table public.club_season_migration;

do $postflight$
begin
  if md5(pg_get_functiondef('public.admin_create_team(uuid,text,integer,text,text,text,uuid)'::regprocedure)) <> '2b9f93190f78bf94008c64eabda75eb4'
     or md5(pg_get_functiondef('public.admin_update_team_details(uuid,text,integer,text,text,text)'::regprocedure)) <> '614a0afccd027824bffa9091912ac77f' then
    raise exception 'E04 2a Rückweg: Mannschaftsformular-Funktionen nicht wörtlich wiederhergestellt';
  end if;
end;
$postflight$;

commit;
