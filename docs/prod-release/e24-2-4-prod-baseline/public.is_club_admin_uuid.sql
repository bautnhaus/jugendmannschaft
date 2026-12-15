CREATE OR REPLACE FUNCTION public.is_club_admin(p_club_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public'
AS $function$
  SELECT auth.uid() IS NOT NULL
     AND CASE
       WHEN public.is_super_admin() THEN EXISTS (
         SELECT 1
         FROM public.user_club_context ctx
         WHERE ctx.user_id = auth.uid()
           AND ctx.club_id = p_club_id
       )
       ELSE EXISTS (
         SELECT 1
         FROM public.club_members m
         JOIN public.club_member_roles r
           ON r.user_id = m.user_id
         WHERE m.user_id = auth.uid()
           AND m.club_id = p_club_id
           AND r.role = 'club_admin'
       )
     END;
$function$
