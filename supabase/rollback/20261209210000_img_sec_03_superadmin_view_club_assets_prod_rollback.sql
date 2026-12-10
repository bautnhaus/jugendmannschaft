-- Rollback IMG-SEC-03 Nachtrag für PROD: stellt den PROD-Stand vor B4 wörtlich wieder her
-- (read-only gelesen am 10.12.2026 in B2, pg_get_functiondef). Achtung: weicht vom
-- DEV-Altstand ab (PROD schließt Superadmin-Vereinsmitglieder ausdrücklich aus).
-- Nur nach ausdrücklicher Freigabe ausführen.
CREATE OR REPLACE FUNCTION private.can_view_club_asset(p_club_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public'
AS $function$
select auth.uid() is not null and p_club_id is not null and (
  (not public.is_super_admin() and public.is_club_member(p_club_id))
  or public.is_club_admin(p_club_id)
);
$function$;
