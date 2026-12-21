-- PROD-Fassung von 20261221045658_e04_paket_2a_events_by_date_dev.sql (Ziel: Supabase PROD qdugtpzgefpswnnqbusd).
-- Rumpf ab Zeile 3 identisch mit der DEV-Datei (siehe docs/prod-release/E04_PAKET_2_PROD_RELEASE_PLAN_2026-12-21.md).
-- E04 Paket 2a: Termine nach Datum einer Saison zuordnen (Datenbankteil, ohne sichtbare Änderung)
-- Grundlage: docs/E04_TECHNIKKONZEPT_PAKET_2_TERMINE_NACH_DATUM.md (Abschnitte 3–6, 8.1; T-06 bis T-10)
-- ENTWURF. Nur nach ausdrücklicher Freigabe ausführen, zuerst ausschließlich in Supabase DEV.
-- Wirkt nur in überführten Vereinen (Tabelle club_season_migration). Nach dieser Migration ist
-- kein Verein überführt: Für Nutzer ändert sich nichts. Verändert keine bestehende Zeile.

begin;

-- 0. Preflight ------------------------------------------------------------------
do $preflight$
begin
  if to_regclass('public.club_seasons') is null or to_regclass('public.e04_season_tx') is null
     or to_regprocedure('public.e04_internal_in_progress()') is null
     or to_regprocedure('public.e04_can_read_club_seasons(uuid)') is null then
    raise exception 'E04 2a Preflight: Paket 1a fehlt';
  end if;
  if to_regclass('public.club_season_migration') is not null
     or to_regprocedure('public.e04_club_is_migrated(uuid)') is not null
     or exists (select 1 from pg_trigger where tgname in
                ('e04_trainings_season_guard','e04_matchdays_season_guard','e04_seasons_migrated_guard')) then
    raise exception 'E04 2a Preflight: Objekte existieren bereits ganz oder teilweise; manueller Abgleich erforderlich';
  end if;
  -- Die beiden Mannschaftsformular-Funktionen müssen dem gelesenen Stand entsprechen (DEV oder PROD,
  -- DB-READ-2026-12-20-E04-07); sonst würde eine unbekannte Änderung überschrieben.
  if md5(pg_get_functiondef('public.admin_create_team(uuid,text,integer,text,text,text,uuid)'::regprocedure))
       not in ('2b9f93190f78bf94008c64eabda75eb4', 'b213fdd024fbc93cf7f238a6e0559c23')
     or md5(pg_get_functiondef('public.admin_update_team_details(uuid,text,integer,text,text,text)'::regprocedure))
       not in ('614a0afccd027824bffa9091912ac77f', '925cd80c52416d5600d8c68cfb28994c') then
    raise exception 'E04 2a Preflight: Mannschaftsformular-Funktionen weichen vom gelesenen Stand ab';
  end if;
end;
$preflight$;

-- Momentaufnahme für den Postflight (nur innerhalb dieser Transaktion)
create temporary table e04_2a_before on commit drop as
  select 'seasons' as t, md5(string_agg(x::text, '|' order by x.id)) as h, count(*) as n from public.seasons x
  union all select 'trainings', md5(string_agg(x::text, '|' order by x.id)), count(*) from public.trainings x
  union all select 'matchdays', md5(string_agg(x::text, '|' order by x.id)), count(*) from public.matchdays x;

-- 1. Kennzeichen „Verein überführt“ (Konzept Abschnitt 3, T-06) ----------------------
create table public.club_season_migration (
  club_id     uuid primary key references public.clubs(id) on delete restrict,
  migrated_at timestamptz not null default now(),
  migrated_by uuid references auth.users(id) on delete set null
);
alter table public.club_season_migration enable row level security;
revoke all on table public.club_season_migration from public, anon, authenticated;
grant select on table public.club_season_migration to authenticated;
grant all on table public.club_season_migration to service_role;
create policy club_season_migration_select on public.club_season_migration
  for select to authenticated
  using (public.e04_can_read_club_seasons(club_id));

-- Nur intern (Regeln und Funktionen); Nutzer fragen über die Kalender-Funktionen.
create function public.e04_club_is_migrated(p_club_id uuid)
returns boolean
language sql
stable
security definer
set search_path to 'pg_catalog', 'public'
as $function$
  select p_club_id is not null
     and exists (select 1 from public.club_season_migration m where m.club_id = p_club_id);
$function$;
revoke all on function public.e04_club_is_migrated(uuid) from public, anon, authenticated;
grant execute on function public.e04_club_is_migrated(uuid) to service_role;

-- 2. Mannschaftssaison zur Vereinssaison sicherstellen (T-08) --------------------------
create function public.e04_ensure_team_season(p_team_id uuid, p_club_season_id uuid)
returns uuid
language plpgsql
security definer
set search_path to 'pg_catalog', 'public'
as $function$
declare
  v_id uuid;
  v_cs public.club_seasons%rowtype;
  v_marker boolean;
  v_today date := (now() at time zone 'Europe/Berlin')::date;
begin
  -- Sperre je Mannschaft: zwei gleichzeitige erste Termine legen die Saison nur einmal an.
  perform pg_advisory_xact_lock(hashtextextended('e04_team_season:' || p_team_id::text, 0));
  select s.id into v_id from public.seasons s
   where s.team_id = p_team_id and s.club_season_id = p_club_season_id;
  if found then
    return v_id;
  end if;
  select * into v_cs from public.club_seasons where id = p_club_season_id;
  if exists (select 1 from public.seasons s where s.team_id = p_team_id and s.name = v_cs.name) then
    raise exception 'Die Mannschaft hat bereits eine Saison „%“, die keiner Vereinssaison zugeordnet ist. Bitte wende dich an deinen Vereinsadmin.', v_cs.name
      using errcode = 'EA405';
  end if;
  v_marker := public.e04_internal_in_progress();
  if not v_marker then
    insert into public.e04_season_tx(txid) values (txid_current());
  end if;
  insert into public.seasons(team_id, name, start_date, end_date, is_active, club_season_id)
  values (p_team_id, v_cs.name, v_cs.start_date, v_cs.end_date,
          v_today between v_cs.start_date and v_cs.end_date
            and not exists (select 1 from public.seasons s where s.team_id = p_team_id and s.is_active),
          p_club_season_id)
  returning id into v_id;
  if not v_marker then
    delete from public.e04_season_tx where txid = txid_current();
  end if;
  return v_id;
end;
$function$;
revoke all on function public.e04_ensure_team_season(uuid, uuid) from public, anon, authenticated;

-- 3. Feste Regel auf Trainings und Spieltagen (Konzept Abschnitt 4, T-07) ---------------
create function public.e04_event_season_guard()
returns trigger
language plpgsql
security definer
set search_path to 'pg_catalog', 'public'
as $function$
declare
  v_date date;
  v_old_date date;
  v_club uuid;
  v_cs public.club_seasons%rowtype;
  v_old_cs uuid;
begin
  if tg_table_name = 'trainings' then
    v_date := new.training_date;
    if tg_op = 'UPDATE' then v_old_date := old.training_date; end if;
  else
    v_date := new.match_date;
    if tg_op = 'UPDATE' then v_old_date := old.match_date; end if;
  end if;
  if tg_op = 'UPDATE'
     and v_date is not distinct from v_old_date
     and new.season_id is not distinct from old.season_id
     and new.team_id is not distinct from old.team_id then
    return new;  -- weder Datum noch Saison noch Mannschaft geändert
  end if;
  select t.club_id into v_club from public.teams t where t.id = new.team_id;
  if not public.e04_club_is_migrated(v_club) or public.e04_internal_in_progress() then
    return new;  -- nicht überführter Verein: heutiges Verhalten; Systemweg (Pakete 3 und 7)
  end if;
  select * into v_cs from public.club_seasons cs
   where cs.club_id = v_club and v_date between cs.start_date and cs.end_date;
  if not found then
    raise exception 'Für dieses Datum gibt es keine Saison. Bitte wende dich an deinen Vereinsadmin.'
      using errcode = 'EA401';
  end if;
  if tg_op = 'UPDATE' and new.team_id = old.team_id and old.season_id is not null then
    if new.season_id is distinct from old.season_id then
      raise exception 'Die Saison eines Termins ergibt sich aus seinem Datum und kann nicht direkt geändert werden.'
        using errcode = 'EA404';
    end if;
    select s.club_season_id into v_old_cs from public.seasons s where s.id = old.season_id;
    if v_old_cs is distinct from v_cs.id then
      raise exception 'Ein Termin kann nur innerhalb seiner Saison verschoben werden. Sage ihn ab und lege ihn in der neuen Saison neu an.'
        using errcode = 'EA403';
    end if;
    return new;  -- Verschieben innerhalb der Saison
  end if;
  if v_cs.closed_at is not null then
    raise exception 'Diese Saison ist abgeschlossen. Hier können keine Termine mehr angelegt werden.'
      using errcode = 'EA402';
  end if;
  new.season_id := public.e04_ensure_team_season(new.team_id, v_cs.id);
  return new;
end;
$function$;
revoke all on function public.e04_event_season_guard() from public, anon, authenticated;
create trigger e04_trainings_season_guard
  before insert or update of training_date, season_id, team_id on public.trainings
  for each row execute function public.e04_event_season_guard();
create trigger e04_matchdays_season_guard
  before insert or update of match_date, season_id, team_id on public.matchdays
  for each row execute function public.e04_event_season_guard();

-- 4. Schutz der Mannschaftssaisons in überführten Vereinen (Konzept Abschnitt 4) --------
create function public.e04_seasons_migrated_guard()
returns trigger
language plpgsql
security definer
set search_path to 'pg_catalog', 'public'
as $function$
declare
  v_migrated boolean;
begin
  if public.e04_internal_in_progress() then
    if tg_op = 'DELETE' then return old; end if;
    return new;
  end if;
  -- Mannschaft bereits gelöscht (Löschweitergabe) oder ohne Verein: nichts prüfen.
  v_migrated :=
    (tg_op <> 'INSERT' and public.e04_club_is_migrated((select t.club_id from public.teams t where t.id = old.team_id)))
    or (tg_op <> 'DELETE' and public.e04_club_is_migrated((select t.club_id from public.teams t where t.id = new.team_id)));
  if not coalesce(v_migrated, false) then
    if tg_op = 'DELETE' then return old; end if;
    return new;
  end if;
  if tg_op in ('INSERT', 'DELETE')
     or new.name is distinct from old.name
     or new.team_id is distinct from old.team_id then
    raise exception 'In diesem Verein werden Saisons im Vereinsbereich verwaltet.'
      using errcode = 'EA406';
  end if;
  return new;  -- „aktiv“ (E05-Abschluss) und Mitführung der Daten (Paket 1) bleiben möglich
end;
$function$;
revoke all on function public.e04_seasons_migrated_guard() from public, anon, authenticated;
create trigger e04_seasons_migrated_guard
  before insert or update or delete on public.seasons
  for each row execute function public.e04_seasons_migrated_guard();

-- 5. Lesefunktionen für die App (Konzept Abschnitt 5) -----------------------------------
create function public.e04_club_calendar_data(p_club_id uuid)
returns jsonb
language sql
stable
security definer
set search_path to 'pg_catalog', 'public'
as $function$
  select jsonb_build_object(
    'club_id', p_club_id,
    'migrated', public.e04_club_is_migrated(p_club_id),
    'current_club_season_id', (
      select cs.id from public.club_seasons cs
       where cs.club_id = p_club_id
         and (now() at time zone 'Europe/Berlin')::date between cs.start_date and cs.end_date),
    'seasons', coalesce((
      select jsonb_agg(jsonb_build_object(
               'id', cs.id, 'name', cs.name, 'start_date', cs.start_date, 'end_date', cs.end_date,
               'is_closed', cs.closed_at is not null) order by cs.start_date)
        from public.club_seasons cs where cs.club_id = p_club_id), '[]'::jsonb));
$function$;
revoke all on function public.e04_club_calendar_data(uuid) from public, anon, authenticated;

create function public.e04_club_season_calendar(p_club_id uuid)
returns jsonb
language sql
stable
security definer
set search_path to 'pg_catalog', 'public'
as $function$
  select case when p_club_id is not null and public.e04_can_read_club_seasons(p_club_id)
              then public.e04_club_calendar_data(p_club_id) end;
$function$;
revoke all on function public.e04_club_season_calendar(uuid) from public, anon;
grant execute on function public.e04_club_season_calendar(uuid) to authenticated, service_role;

create function public.e04_team_season_calendar(p_team_id uuid)
returns jsonb
language sql
stable
security definer
set search_path to 'pg_catalog', 'public'
as $function$
  select case
           when t.club_id is null then jsonb_build_object('club_id', null, 'migrated', false,
                                                          'current_club_season_id', null, 'seasons', '[]'::jsonb)
           else public.e04_club_calendar_data(t.club_id)
         end
    from public.teams t
   where t.id = p_team_id
     and auth.uid() is not null
     and (public.is_team_member(t.id)
          or public.has_selected_team_context(t.id)
          or (t.club_id is not null and public.is_club_admin(t.club_id)));
$function$;
revoke all on function public.e04_team_season_calendar(uuid) from public, anon;
grant execute on function public.e04_team_season_calendar(uuid) to authenticated, service_role;

-- 6. Mannschaftsformular-Funktionen (Konzept Abschnitt 6, R-08, T-10) -------------------
-- Text wie DEV (DB-READ-2026-12-20-E04-07); geändert ist nur der Saisonteil (Kommentar „E04 Paket 2a“).
-- Rechte bleiben unverändert (CREATE OR REPLACE behält sie).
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

    -- E04 Paket 2a (R-08, T-10): In überführten Vereinen wird die Saison nicht über das Mannschaftsformular gepflegt.
    IF nullif(btrim(p_season_name), '') IS NOT NULL
       AND NOT public.e04_club_is_migrated(p_club_id) THEN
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
  -- E04 Paket 2a (R-08, T-10): In überführten Vereinen wird die Saison nicht über das Mannschaftsformular gepflegt.
  if public.e04_club_is_migrated(v_club_id) then
    null;
  elsif nullif(btrim(p_season_name),'') is not null then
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

-- 7. Postflight -------------------------------------------------------------------
do $postflight$
begin
  if exists (select 1 from public.club_season_migration) then
    raise exception 'E04 2a Postflight: Kennzeichen-Tabelle nicht leer';
  end if;
  if exists (
    select 1 from e04_2a_before b
      join (select 'seasons' as t, md5(string_agg(x::text, '|' order by x.id)) as h, count(*) as n from public.seasons x
            union all select 'trainings', md5(string_agg(x::text, '|' order by x.id)), count(*) from public.trainings x
            union all select 'matchdays', md5(string_agg(x::text, '|' order by x.id)), count(*) from public.matchdays x) a
        on a.t = b.t
     where (a.h, a.n) is distinct from (b.h, b.n)) then
    raise exception 'E04 2a Postflight: bestehende Saisons oder Termine verändert';
  end if;
  if (select count(*) from pg_trigger where tgname in
        ('e04_trainings_season_guard','e04_matchdays_season_guard','e04_seasons_migrated_guard')) <> 3 then
    raise exception 'E04 2a Postflight: Trigger fehlen';
  end if;
end;
$postflight$;

commit;
