-- Verein anlegen ohne Vereinsadmin (Weg B: Vereinsadmin direkt im Formular einladen) (DEV)
-- Prepared: 2026-12-18
-- Target: Supabase DEV only (pzazqvvoruqnqhcorbwx), Ausführung über apply_migration.
-- Anlass: Ein neuer Verein ließ sich nur mit einem bestehenden Konto ohne Verein als Vereinsadmin
--   anlegen. Neue Konten entstehen nur über Einladungen, die immer an einen Verein gebunden sind.
-- Änderung: public.admin_create_club erlaubt p_club_admin_user_id = null. Dann wird nur der Verein
--   angelegt und für den Superadmin als Kontext gesetzt; der Vereinsadmin wird anschließend über
--   die bestehende Einladung (invite-member, Rolle club_admin) ergänzt.
-- Unverändert: Signatur, Rückgabe, Rechte (nur Superadmin), alle Prüfungen bei gewähltem Konto,
--   Pflicht- und Adressprüfungen, Kontext-Setzung. Keine Daten geändert. Grants bleiben (create or replace).
-- Grundlage: DB-READ-2026-12-18-02 (Definition aus DEV gelesen).
-- Rollback: supabase/rollback/20261218120000_club_create_without_admin_dev_rollback.sql

begin;

do $preflight$
begin
  if to_regprocedure('public.admin_create_club(text,text,text,text,text,text,text,boolean,text,text,text,text,text,uuid)') is null then
    raise exception 'admin_create_club mit erwarteter Signatur fehlt';
  end if;
end
$preflight$;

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
  -- Neu: Ohne Vereinsadmin wird nur der Verein angelegt; der Vereinsadmin wird danach
  -- über die Einladung (Edge Function invite-member, Rolle club_admin) ergänzt.
  if p_club_admin_user_id is not null then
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

  if p_club_admin_user_id is not null then
    insert into public.club_members(user_id, club_id)
    values (p_club_admin_user_id, v_club_id);
    insert into public.club_member_roles(user_id, role)
    values (p_club_admin_user_id, 'club_admin');
  end if;

  insert into public.user_club_context(user_id, club_id, selected_at)
  values (auth.uid(), v_club_id, now())
  on conflict (user_id) do update
    set club_id = excluded.club_id, selected_at = excluded.selected_at;

  return v_club_id;
end;
$function$;

do $postflight$
begin
  if position('if p_club_admin_user_id is not null then' in pg_get_functiondef('public.admin_create_club(text,text,text,text,text,text,text,boolean,text,text,text,text,text,uuid)'::regprocedure)) = 0 then
    raise exception 'admin_create_club: neue Fassung nicht aktiv';
  end if;
end
$postflight$;

commit;
