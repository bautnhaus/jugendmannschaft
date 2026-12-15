-- PROD-Fassung (Projekt qdugtpzgefpswnnqbusd): stellt get_club_players wortgleich im PROD-Stand wieder her (Zeilenenden wie in PROD).
-- E24 Paket 3a – Rückweg (SQL-ENTWURF, nicht ausgeführt)
-- Stellt get_club_players wortgleich zum geprüften DEV-Stand wieder her (md5 ab1052095f5e26d4b9e43d85693b25e0).
-- Keine Daten betroffen; der Rückweg ist auch nach echten Wechseln möglich (die Liste zeigt dann wieder beide Einträge).

begin;

do $preflight$
begin
  if md5(pg_get_functiondef('public.get_club_players(uuid)'::regprocedure)) <> 'ba3efda7966ff55a2945e14ac1ceb3e3' then
    raise exception 'E24 3a Rückweg: get_club_players entspricht nicht dem Stand nach 3a';
  end if;
end
$preflight$;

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

do $postflight$
begin
  if md5(pg_get_functiondef('public.get_club_players(uuid)'::regprocedure)) <> 'ac888430d694c3d820b5209ce03f8368' then
    raise exception 'E24 3a Rückweg: get_club_players nicht wortgleich wiederhergestellt';
  end if;
end
$postflight$;

commit;
