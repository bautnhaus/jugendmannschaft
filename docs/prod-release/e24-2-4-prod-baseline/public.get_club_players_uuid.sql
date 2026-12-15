CREATE OR REPLACE FUNCTION public.get_club_players(p_club_id uuid)
 RETURNS TABLE(player_id uuid, team_id uuid, team_name text, player_name text, active boolean, level text)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public'
AS $function$
BEGIN
  IF auth.uid() IS NULL OR NOT public.is_club_admin(p_club_id) THEN
    RAISE EXCEPTION 'Nicht berechtigt' USING errcode = '42501';
  END IF;

  RETURN QUERY
  SELECT
    p.id,
    t.id,
    t.name,
    COALESCE(
      NULLIF(btrim(concat_ws(' ', p.first_name, p.last_name)), ''),
      NULLIF(btrim(p.name), ''),
      'Spieler ohne Namen'
    )::text,
    p.active,
    p.level
  FROM public.players p
  JOIN public.teams t ON t.id = p.team_id
  WHERE t.club_id = p_club_id
  ORDER BY
    lower(t.name),
    lower(coalesce(
      NULLIF(btrim(concat_ws(' ', p.first_name, p.last_name)), ''),
      p.name,
      ''
    ));
END;
$function$
