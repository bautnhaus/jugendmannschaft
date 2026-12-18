-- Rollback: Verein anlegen wieder nur mit Vereinsadmin (PROD)
-- PROD-Fassung von supabase/rollback/20261218120000_club_create_without_admin_dev_rollback.sql. Rumpf unverändert (md5 Rumpf e5f29dfe75322884c1707ffe2fbf58d6, gleich DEV).
-- Target: Supabase PROD only (qdugtpzgefpswnnqbusd).
-- STATUS: ENTWURF – NICHT AUSGEFÜHRT. Nur nach ausdrücklicher Freigabe (E22-Release-Plan, Schritt R3 (nach P5), Rückweg nur im Fehlerfall).
-- Inhalt, Anlass und DEV-Nachweis: siehe DEV-Datei und DB_MIGRATION_LOG.md.

begin;

create or replace function public.admin_create_club(p_name text, p_short_name text DEFAULT NULL::text, p_home_venue_name text DEFAULT NULL::text, p_home_venue_street text DEFAULT NULL::text, p_home_venue_postal_code text DEFAULT NULL::text, p_home_venue_city text DEFAULT NULL::text, p_home_venue_country text DEFAULT NULL::text, p_training_location_differs boolean DEFAULT false, p_training_venue_name text DEFAULT NULL::text, p_training_venue_street text DEFAULT NULL::text, p_training_venue_postal_code text DEFAULT NULL::text, p_training_venue_city text DEFAULT NULL::text, p_training_venue_country text DEFAULT NULL::text, p_club_admin_user_id uuid DEFAULT NULL::uuid)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public', 'auth'
AS $function$
declare
  v_club_id uuid;
  v_training_differs boolean := coalesce(p_training_location_differs, false);
begin
  if auth.uid() is null or not public.is_super_admin() then
    raise exception 'Nur Super Admins dürfen neue Vereine anlegen' using errcode = '42501';
  end if;
  if nullif(btrim(p_name), '') is null then
    raise exception 'Vereinsname darf nicht leer sein' using errcode = '22023';
  end if;
  if p_club_admin_user_id is null then
    raise exception 'Bitte einen Vereinsadmin auswählen' using errcode = '22023';
  end if;
  if not exists (
    select 1 from auth.users u
    where u.id = p_club_admin_user_id and nullif(btrim(u.email), '') is not null
  ) then
    raise exception 'Der ausgewählte Benutzer ist nicht verfügbar' using errcode = '22023';
  end if;
  if exists (
    select 1 from public.global_user_roles gur
    where gur.user_id = p_club_admin_user_id and gur.role = 'super_admin'
  ) then
    raise exception 'Ein Super Admin bleibt neutral und kann nicht als Vereinsadmin zugewiesen werden' using errcode = '23514';
  end if;
  if exists (
    select 1 from public.club_members cm where cm.user_id = p_club_admin_user_id
  ) then
    raise exception 'Der ausgewählte Benutzer ist bereits einem Verein zugeordnet' using errcode = '23514';
  end if;
  if v_training_differs and (
    nullif(btrim(p_training_venue_name), '') is null
    or nullif(btrim(p_training_venue_street), '') is null
    or nullif(btrim(p_training_venue_postal_code), '') is null
    or nullif(btrim(p_training_venue_city), '') is null
    or nullif(btrim(p_training_venue_country), '') is null
  ) then
    raise exception 'Bitte Name und vollständige Adresse des abweichenden Trainingsorts angeben' using errcode = '22023';
  end if;

  insert into public.clubs (
    name, short_name, home_venue_name, home_venue_street,
    home_venue_postal_code, home_venue_city, home_venue_country,
    training_location_differs, training_venue_name, training_venue_street,
    training_venue_postal_code, training_venue_city, training_venue_country
  ) values (
    btrim(p_name), nullif(btrim(p_short_name), ''),
    nullif(btrim(p_home_venue_name), ''), nullif(btrim(p_home_venue_street), ''),
    nullif(btrim(p_home_venue_postal_code), ''), nullif(btrim(p_home_venue_city), ''),
    nullif(btrim(p_home_venue_country), ''),
    v_training_differs,
    case when v_training_differs then nullif(btrim(p_training_venue_name), '') else null end,
    case when v_training_differs then nullif(btrim(p_training_venue_street), '') else null end,
    case when v_training_differs then nullif(btrim(p_training_venue_postal_code), '') else null end,
    case when v_training_differs then nullif(btrim(p_training_venue_city), '') else null end,
    case when v_training_differs then nullif(btrim(p_training_venue_country), '') else null end
  ) returning id into v_club_id;

  insert into public.club_members(user_id, club_id)
  values (p_club_admin_user_id, v_club_id);
  insert into public.club_member_roles(user_id, role)
  values (p_club_admin_user_id, 'club_admin');

  insert into public.user_club_context(user_id, club_id, selected_at)
  values (auth.uid(), v_club_id, now())
  on conflict (user_id) do update
    set club_id = excluded.club_id, selected_at = excluded.selected_at;

  return v_club_id;
end;
$function$;

commit;
