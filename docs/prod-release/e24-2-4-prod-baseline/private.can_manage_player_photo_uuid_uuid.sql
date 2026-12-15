CREATE OR REPLACE FUNCTION private.can_manage_player_photo(p_team_id uuid, p_player_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public'
AS $function$
select auth.uid() is not null and p_team_id is not null and p_player_id is not null
and exists(select 1 from public.players p where p.id=p_player_id and p.team_id=p_team_id)
and public.is_team_member(p_team_id);
$function$
