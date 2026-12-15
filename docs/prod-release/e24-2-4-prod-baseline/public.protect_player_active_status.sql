CREATE OR REPLACE FUNCTION public.protect_player_active_status()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'pg_catalog', 'public'
AS $function$
BEGIN
  IF NEW.active IS DISTINCT FROM OLD.active
     AND NOT public.is_team_admin(OLD.team_id) THEN
    RAISE EXCEPTION
      'Nur ein Team-Admin darf den Aktivstatus eines Spielers ändern.'
      USING ERRCODE = '42501';
  END IF;

  RETURN NEW;
END;
$function$
