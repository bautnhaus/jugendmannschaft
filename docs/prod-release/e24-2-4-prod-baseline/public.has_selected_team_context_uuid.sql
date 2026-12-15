CREATE OR REPLACE FUNCTION public.has_selected_team_context(p_team_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public'
AS $function$
  SELECT EXISTS (
    SELECT 1
    FROM public.user_team_context ctx
    JOIN public.teams t ON t.id = ctx.team_id
    WHERE ctx.user_id = auth.uid()
      AND ctx.team_id = p_team_id
      AND (
        EXISTS (
          SELECT 1
          FROM public.global_user_roles gur
          WHERE gur.user_id = auth.uid()
            AND gur.role = 'super_admin'
        )
        OR EXISTS (
          SELECT 1
          FROM public.club_members cm
          JOIN public.club_member_roles cmr
            ON cmr.user_id = cm.user_id
          WHERE cm.user_id = auth.uid()
            AND cm.club_id = t.club_id
            AND cmr.role = 'club_admin'
        )
      )
  );
$function$
