-- PROD-Fassung des Rückwegs zu 20261221150000_e04_paket_2a_events_by_date_prod.sql
-- E04 Paket 2a: geschützter Rückweg (Konzept Abschnitt 10)
-- Entfernt nur die Objekte aus 2a und stellt die Mannschaftsformular-Funktionen wörtlich wie vorher her
-- (Text PROD, gelesen in R1 am 21.12.2026, md5 b213fdd0… / 925cd80c…).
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

-- Mannschaftsformular-Funktionen wörtlich im PROD-Text (DB-READ-2026-12-21-E04-11, R1), über execute,
-- damit die Zeilenenden (in admin_update_team_details CR LF) exakt erhalten bleiben.
do $restore$
begin
  execute E'CREATE OR REPLACE FUNCTION public.admin_create_team(p_club_id uuid, p_name text, p_recommended_squad_size integer DEFAULT 16, p_birth_cohorts text DEFAULT NULL::text, p_abbreviation text DEFAULT NULL::text, p_season_name text DEFAULT NULL::text, p_team_admin_user_id uuid DEFAULT NULL::uuid)\n RETURNS uuid\n LANGUAGE plpgsql\n SECURITY DEFINER\n SET search_path TO ''pg_catalog'', ''public'', ''auth''\nAS $function$\nDECLARE\n    v_team_id uuid;\n    v_target_email text;\n    v_is_super_admin boolean := public.is_super_admin();\n    v_is_club_admin boolean := false;\nBEGIN\n    IF auth.uid() IS NULL THEN\n        RAISE EXCEPTION ''Anmeldung erforderlich'' USING ERRCODE = ''42501'';\n    END IF;\n\n    IF v_is_super_admin THEN\n        IF NOT EXISTS (\n            SELECT 1 FROM public.user_club_context ctx\n             WHERE ctx.user_id = auth.uid() AND ctx.club_id = p_club_id\n        ) THEN\n            RAISE EXCEPTION ''Bitte wählen Sie zuerst genau diesen Verein aus''\n                USING ERRCODE = ''42501'';\n        END IF;\n    ELSE\n        SELECT EXISTS (\n            SELECT 1\n              FROM public.club_members cm\n              JOIN public.club_member_roles cmr ON cmr.user_id = cm.user_id\n             WHERE cm.user_id = auth.uid()\n               AND cm.club_id = p_club_id\n               AND cmr.role = ''club_admin''\n        ) INTO v_is_club_admin;\n\n        IF NOT v_is_club_admin THEN\n            RAISE EXCEPTION ''Keine Berechtigung für diesen Verein''\n                USING ERRCODE = ''42501'';\n        END IF;\n    END IF;\n\n    IF nullif(btrim(p_name), '''') IS NULL THEN\n        RAISE EXCEPTION ''Mannschaftsname darf nicht leer sein'' USING ERRCODE = ''22023'';\n    END IF;\n    IF p_recommended_squad_size IS NULL\n       OR p_recommended_squad_size < 1 OR p_recommended_squad_size > 100 THEN\n        RAISE EXCEPTION ''Kadergröße muss zwischen 1 und 100 liegen''\n            USING ERRCODE = ''22023'';\n    END IF;\n    IF p_team_admin_user_id IS NULL THEN\n        RAISE EXCEPTION ''Bitte einen Mannschaftsadmin auswählen'' USING ERRCODE = ''22023'';\n    END IF;\n\n    SELECT u.email INTO v_target_email\n      FROM auth.users u\n     WHERE u.id = p_team_admin_user_id\n     FOR UPDATE;\n    IF NOT FOUND OR nullif(btrim(v_target_email), '''') IS NULL THEN\n        RAISE EXCEPTION ''Der ausgewählte Mannschaftsadmin besitzt kein gültiges Benutzerkonto''\n            USING ERRCODE = ''22023'';\n    END IF;\n\n    IF NOT EXISTS (\n        SELECT 1 FROM public.club_members cm\n         WHERE cm.user_id = p_team_admin_user_id AND cm.club_id = p_club_id\n    ) THEN\n        RAISE EXCEPTION ''Der ausgewählte Mannschaftsadmin ist kein Mitglied dieses Vereins''\n            USING ERRCODE = ''23514'';\n    END IF;\n\n    IF EXISTS (SELECT 1 FROM public.team_members tm WHERE tm.user_id = p_team_admin_user_id)\n       OR EXISTS (SELECT 1 FROM public.team_member_roles tmr WHERE tmr.user_id = p_team_admin_user_id) THEN\n        RAISE EXCEPTION ''Der ausgewählte Mannschaftsadmin gehört bereits einer Mannschaft an''\n            USING ERRCODE = ''23514'';\n    END IF;\n\n    IF NOT EXISTS (SELECT 1 FROM public.clubs c WHERE c.id = p_club_id) THEN\n        RAISE EXCEPTION ''Verein nicht gefunden'' USING ERRCODE = ''22023'';\n    END IF;\n\n    INSERT INTO public.teams(name, club_id, recommended_squad_size, birth_cohorts, abbreviation)\n    VALUES (\n        btrim(p_name), p_club_id, p_recommended_squad_size,\n        nullif(btrim(p_birth_cohorts), ''''), nullif(btrim(p_abbreviation), '''')\n    ) RETURNING id INTO v_team_id;\n\n    INSERT INTO public.team_members(team_id, user_id, role)\n    VALUES (v_team_id, p_team_admin_user_id, ''admin'')\n    ON CONFLICT (team_id, user_id) DO UPDATE SET role = ''admin'';\n\n    INSERT INTO public.team_member_roles(team_id, user_id, role)\n    VALUES (v_team_id, p_team_admin_user_id, ''admin'')\n    ON CONFLICT (team_id, user_id, role) DO NOTHING;\n\n    IF nullif(btrim(p_season_name), '''') IS NOT NULL THEN\n        INSERT INTO public.seasons(team_id, name, is_active)\n        VALUES (v_team_id, btrim(p_season_name), true);\n    END IF;\n\n    RETURN v_team_id;\nEND;\n$function$\n';
  execute E'CREATE OR REPLACE FUNCTION public.admin_update_team_details(p_team_id uuid, p_name text, p_recommended_squad_size integer, p_birth_cohorts text, p_abbreviation text, p_season_name text)\n RETURNS void\n LANGUAGE plpgsql\n SECURITY DEFINER\n SET search_path TO ''pg_catalog'', ''public''\nAS $function$\r\nDECLARE\r\n  v_club_id uuid;\r\n  v_is_super boolean := public.is_super_admin();\r\nBEGIN\r\n  IF auth.uid() IS NULL THEN\r\n    RAISE EXCEPTION ''Anmeldung erforderlich''\r\n      USING errcode = ''42501'';\r\n  END IF;\r\n\r\n  SELECT t.club_id\r\n  INTO v_club_id\r\n  FROM public.teams t\r\n  WHERE t.id = p_team_id;\r\n\r\n  IF NOT FOUND THEN\r\n    RAISE EXCEPTION ''Mannschaft nicht gefunden''\r\n      USING errcode = ''22023'';\r\n  END IF;\r\n\r\n  IF v_club_id IS NULL THEN\r\n    RAISE EXCEPTION\r\n      ''Diese Mannschaft ist keinem Verein zugeordnet und kann hier nicht bearbeitet werden''\r\n      USING errcode = ''22023'';\r\n  END IF;\r\n\r\n  IF v_is_super THEN\r\n    IF NOT EXISTS (\r\n      SELECT 1\r\n      FROM public.user_club_context ctx\r\n      WHERE ctx.user_id = auth.uid()\r\n        AND ctx.club_id = v_club_id\r\n    ) THEN\r\n      RAISE EXCEPTION\r\n        ''Bitte wählen Sie zuerst genau diesen Verein aus''\r\n        USING errcode = ''42501'';\r\n    END IF;\r\n  ELSIF NOT EXISTS (\r\n    SELECT 1\r\n    FROM public.club_members cm\r\n    JOIN public.club_member_roles cmr\r\n      ON cmr.user_id = cm.user_id\r\n    WHERE cm.user_id = auth.uid()\r\n      AND cm.club_id = v_club_id\r\n      AND cmr.role = ''club_admin''\r\n  ) THEN\r\n    RAISE EXCEPTION\r\n      ''Nur Vereinsadmins dürfen Mannschaftsstammdaten bearbeiten''\r\n      USING errcode = ''42501'';\r\n  END IF;\r\n\r\n  IF nullif(btrim(p_name), '''') IS NULL THEN\r\n    RAISE EXCEPTION ''Mannschaftsname darf nicht leer sein''\r\n      USING errcode = ''22023'';\r\n  END IF;\r\n\r\n  IF p_recommended_squad_size IS NULL\r\n     OR p_recommended_squad_size < 1\r\n     OR p_recommended_squad_size > 100 THEN\r\n    RAISE EXCEPTION ''Kadergröße muss zwischen 1 und 100 liegen''\r\n      USING errcode = ''22023'';\r\n  END IF;\r\n\r\n  UPDATE public.teams\r\n  SET\r\n    name = btrim(p_name),\r\n    recommended_squad_size = p_recommended_squad_size,\r\n    birth_cohorts = nullif(btrim(p_birth_cohorts), ''''),\r\n    abbreviation = nullif(btrim(p_abbreviation), ''''),\r\n    updated_at = now()\r\n  WHERE id = p_team_id;\r\n\r\n  IF nullif(btrim(p_season_name), '''') IS NOT NULL THEN\r\n    IF EXISTS (\r\n      SELECT 1\r\n      FROM public.seasons s\r\n      WHERE s.team_id = p_team_id\r\n        AND s.is_active\r\n    ) THEN\r\n      UPDATE public.seasons\r\n      SET name = btrim(p_season_name),\r\n          updated_at = now()\r\n      WHERE team_id = p_team_id\r\n        AND is_active;\r\n    ELSE\r\n      UPDATE public.seasons\r\n      SET is_active = false,\r\n          updated_at = now()\r\n      WHERE team_id = p_team_id\r\n        AND is_active;\r\n\r\n      INSERT INTO public.seasons(team_id, name, is_active)\r\n      VALUES (p_team_id, btrim(p_season_name), true);\r\n    END IF;\r\n  ELSE\r\n    UPDATE public.seasons\r\n    SET is_active = false,\r\n        updated_at = now()\r\n    WHERE team_id = p_team_id\r\n      AND is_active;\r\n  END IF;\r\nEND;\r\n$function$\n';
end;
$restore$;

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
  if md5(pg_get_functiondef('public.admin_create_team(uuid,text,integer,text,text,text,uuid)'::regprocedure)) <> 'b213fdd024fbc93cf7f238a6e0559c23'
     or md5(pg_get_functiondef('public.admin_update_team_details(uuid,text,integer,text,text,text)'::regprocedure)) <> '925cd80c52416d5600d8c68cfb28994c' then
    raise exception 'E04 2a Rückweg: Mannschaftsformular-Funktionen nicht wörtlich wiederhergestellt';
  end if;
end;
$postflight$;

commit;
