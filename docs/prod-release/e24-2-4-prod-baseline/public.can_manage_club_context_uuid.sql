CREATE OR REPLACE FUNCTION public.can_manage_club_context(p_club_id uuid)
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
         WHERE ctx.user_id=auth.uid()
           AND ctx.club_id=p_club_id
       )
       ELSE EXISTS (
         SELECT 1
         FROM public.club_members cm
         JOIN public.club_member_roles cmr ON cmr.user_id=cm.user_id
         WHERE cm.user_id=auth.uid()
           AND cm.club_id=p_club_id
           AND cmr.role='club_admin'
       )
     END;
$function$
