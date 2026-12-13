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

CREATE OR REPLACE FUNCTION public.get_club_players(p_club_id uuid)
 RETURNS TABLE(player_id uuid, team_id uuid, team_name text, player_name text, active boolean, level text)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public'
AS $function$
begin
  if auth.uid() is null or not public.is_club_admin(p_club_id) then
    raise exception 'Nicht berechtigt' using errcode = '42501';
  end if;
  return query
  select p.id, t.id, t.name,
         coalesce(nullif(btrim(concat_ws(' ', p.first_name, p.last_name)), ''), nullif(btrim(p.name), ''), 'Spieler ohne Namen')::text,
         p.active, p.level
  from public.players p
  join public.teams t on t.id=p.team_id
  where t.club_id=p_club_id
  order by lower(t.name), lower(coalesce(nullif(btrim(concat_ws(' ', p.first_name, p.last_name)), ''), p.name, ''));
end;
$function$;

do $postflight$
begin
  if md5(pg_get_functiondef('public.get_club_players(uuid)'::regprocedure)) <> 'ab1052095f5e26d4b9e43d85693b25e0' then
    raise exception 'E24 3a Rückweg: get_club_players nicht wortgleich wiederhergestellt';
  end if;
end
$postflight$;

commit;
