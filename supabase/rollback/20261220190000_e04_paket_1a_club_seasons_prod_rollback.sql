-- PROD-Fassung des Rückwegs zu 20261220190000_e04_paket_1a_club_seasons_prod.sql
-- E04 Paket 1a: geschützter Rückweg (Konzept Abschnitt 13)
-- Entfernt nur die Objekte aus 1a. Verweigert, sobald eine Vereinssaison existiert
-- oder eine Mannschaftssaison verknüpft ist (dann sind spätere Pakete im Spiel).
-- ENTWURF. Nur nach ausdrücklicher Freigabe ausführen.

begin;

do $guard$
begin
  if to_regclass('public.club_seasons') is null then
    raise exception 'E04 1a Rückweg: Paket 1a ist nicht vorhanden';
  end if;
  if exists (select 1 from public.club_seasons) then
    raise exception 'E04 1a Rückweg verweigert: Vereinssaisons vorhanden';
  end if;
  if exists (select 1 from public.seasons where club_season_id is not null) then
    raise exception 'E04 1a Rückweg verweigert: Mannschaftssaisons sind Vereinssaisons zugeordnet';
  end if;
end;
$guard$;

drop function public.e04_current_season(uuid);
drop function public.e04_season_for_date(uuid, date);
drop trigger e04_seasons_guard on public.seasons;
drop function public.e04_seasons_guard();
drop index public.seasons_club_season_idx;
drop index public.seasons_team_club_season_key;
alter table public.seasons drop column club_season_id;
drop table public.club_seasons;            -- entfernt Policy, Trigger und Indizes mit
drop function public.e04_club_seasons_propagate_dates();
drop function public.e04_club_seasons_guard();
drop function public.e04_can_read_club_seasons(uuid);
drop function public.e04_internal_in_progress();
drop table public.e04_season_tx;

commit;
