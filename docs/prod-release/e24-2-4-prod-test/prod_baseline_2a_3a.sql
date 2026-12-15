-- Bringt die isolierte Testdatenbank auf den PROD-Stand der betroffenen Funktionen (gelesen am 15.12.2026).
-- Nur für Tests, nie gegen Supabase ausführen.
-- Rumpf mit CRLF-Zeilenenden wie in PROD; wird ausdrücklich gesetzt, damit kein Übertragungsweg sie verändert.
do $restore$
begin
  execute $head$CREATE OR REPLACE FUNCTION public.protect_player_active_status()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'pg_catalog', 'public'
$head$
    || 'AS ' || quote_literal(replace($crlf$
BEGIN
  IF NEW.active IS DISTINCT FROM OLD.active
     AND NOT public.is_team_admin(OLD.team_id) THEN
    RAISE EXCEPTION
      'Nur ein Team-Admin darf den Aktivstatus eines Spielers ändern.'
      USING ERRCODE = '42501';
  END IF;

  RETURN NEW;
END;
$crlf$, E'\n', E'\r\n'));
end
$restore$;

-- Rumpf mit CRLF-Zeilenenden wie in PROD; wird ausdrücklich gesetzt, damit kein Übertragungsweg sie verändert.
do $restore$
begin
  execute $head$CREATE OR REPLACE FUNCTION public.get_club_players(p_club_id uuid)
 RETURNS TABLE(player_id uuid, team_id uuid, team_name text, player_name text, active boolean, level text)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public'
$head$
    || 'AS ' || quote_literal(replace($crlf$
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
$crlf$, E'\n', E'\r\n'));
end
$restore$;

do $chk$
begin
  if md5(pg_get_functiondef('public.protect_player_active_status()'::regprocedure)) <> 'f6ae30d5f496a1fb50b7582963d05f01' then raise exception 'PROD-Stand nicht erreicht: public.protect_player_active_status()'; end if;
  if md5(pg_get_functiondef('public.get_club_players(uuid)'::regprocedure)) <> 'ac888430d694c3d820b5209ce03f8368' then raise exception 'PROD-Stand nicht erreicht: public.get_club_players(uuid)'; end if;
end
$chk$;
