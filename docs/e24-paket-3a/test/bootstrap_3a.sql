-- E24 Paket 3a: Ergänzung der isolierten Testumgebung aus Paket 2a (läuft nach docs/e24-paket-2a/test/bootstrap.sql)
-- is_club_admin: in DEV gleichwertig zu can_manage_club_context (V12, 13.12.2026); hier als Verweis nachgebildet.
create function public.is_club_admin(p_club_id uuid) returns boolean language sql stable security definer set search_path to 'pg_catalog','public' as $$
  select public.can_manage_club_context(p_club_id) $$;
-- get_club_players: wortgleich zum DEV-Stand (md5 ab1052095f5e26d4b9e43d85693b25e0, gelesen am 13.12.2026)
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
do $$ begin
  if md5(pg_get_functiondef('public.get_club_players(uuid)'::regprocedure)) <> 'ab1052095f5e26d4b9e43d85693b25e0' then
    raise exception 'Testumgebung: get_club_players nicht wortgleich zu DEV';
  end if;
end $$;
