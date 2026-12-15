-- E24 Paket 3a – Vereinsliste ohne doppelte Personen (PROD, Projekt qdugtpzgefpswnnqbusd). Nur nach gesonderter Freigabe.
-- PROD-Fassung der DEV-Migration 20261213200000_..._dev.sql. get_club_players ist in PROD logisch gleich DEV,
-- nur anders geschrieben (md5 ac888430d694c3d820b5209ce03f8368). Neue Fassung identisch mit DEV.
-- Grundlage: docs/E24_TECHNIKKONZEPT_PAKET_2_WECHSELVORGANG.md Abschnitt 6.3
-- Voraussetzung: E24 Paket 1a und 2a sind ausgeführt.
--
-- Inhalt: get_club_players zeigt einen Spielereintrag nicht mehr, wenn er durch einen Wechsel
-- abgelöst ist (inaktiv, und sein letzter Wechsel führt zu einem noch vorhandenen Eintrag).
-- Damit erscheint jede Person genau einmal, in ihrer aktuellen Mannschaft.
-- Sonst gleiche Logik wie der geprüfte PROD-Stand (Rückgabe, Rechteprüfung, Sortierung, Rechte unverändert).
-- Ist der neue Eintrag gelöscht (T-08), erscheint der alte Eintrag wieder wie jeder inaktive Spieler.

begin;

do $preflight$
begin
  if to_regclass('public.player_team_transfers') is null then
    raise exception 'E24 3a Preflight: Paket 2a fehlt (player_team_transfers)';
  end if;
  if to_regprocedure('public.is_club_admin(uuid)') is null then
    raise exception 'E24 3a Preflight: is_club_admin fehlt';
  end if;
  if to_regprocedure('public.get_club_players(uuid)') is null
     or md5(pg_get_functiondef('public.get_club_players(uuid)'::regprocedure)) <> 'ac888430d694c3d820b5209ce03f8368' then
    raise exception 'E24 3a Preflight: get_club_players fehlt oder weicht vom geprüften Stand ab (3a bereits ausgeführt?)';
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
    -- E24 3a: durch Wechsel abgelöste Einträge nicht doppelt zeigen
    and not (p.active is false and coalesce((
      select x.to_player_id is not null
      from public.player_team_transfers x
      where x.from_player_id = p.id
      order by x.transferred_at desc, x.id desc
      limit 1), false))
  order by lower(t.name), lower(coalesce(nullif(btrim(concat_ws(' ', p.first_name, p.last_name)), ''), p.name, ''));
end;
$function$;

do $postflight$
begin
  if md5(pg_get_functiondef('public.get_club_players(uuid)'::regprocedure)) = 'ac888430d694c3d820b5209ce03f8368' then
    raise exception 'E24 3a Postflight: get_club_players unverändert';
  end if;
  if not has_function_privilege('authenticated','public.get_club_players(uuid)','execute') then
    raise exception 'E24 3a Postflight: authenticated darf get_club_players nicht mehr ausführen';
  end if;
end
$postflight$;

commit;
