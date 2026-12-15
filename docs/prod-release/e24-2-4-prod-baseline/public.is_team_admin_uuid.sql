CREATE OR REPLACE FUNCTION public.is_team_admin(p_team_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public'
AS $function$
  SELECT auth.uid() IS NOT NULL
     AND CASE
       WHEN public.is_super_admin()
         THEN public.has_selected_team_context(p_team_id)
       ELSE EXISTS (
         SELECT 1
         FROM public.team_member_roles r
         WHERE r.team_id = p_team_id
           AND r.user_id = auth.uid()
           AND r.role = 'admin'
       )
     END;
$function$
