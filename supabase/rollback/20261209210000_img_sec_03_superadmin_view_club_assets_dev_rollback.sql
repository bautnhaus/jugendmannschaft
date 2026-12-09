-- Rollback IMG-SEC-03 Nachtrag (DEV): Superadmin-Lesezweig wieder entfernen (Stand vor 09.12.2026).
create or replace function private.can_view_club_asset(p_club_id uuid)
 returns boolean
 language sql
 stable security definer
 set search_path to 'pg_catalog', 'public'
as $function$
  select auth.uid() is not null
     and p_club_id is not null
     and (
       public.is_club_member(p_club_id)
       or public.is_club_admin(p_club_id)
     );
$function$;
