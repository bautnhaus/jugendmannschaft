-- PROD-Fassung von 20261223153513_e04_paket_3a_club_season_admin_dev_rollback.sql (Ziel: Supabase PROD qdugtpzgefpswnnqbusd).
-- Rumpf ab Zeile 3 identisch mit der DEV-Datei (siehe docs/prod-release/E04_PAKET_3_PROD_RELEASE_PLAN_2026-12-24.md).
-- E04 Paket 3a: Rückweg der Migration (entfernt alle Objekte aus 3a). ENTWURF.
-- Nur nach ausdrücklicher Freigabe ausführen. Verweigert, sobald eine Überführung über 3a
-- protokolliert ist (dann zuerst e04_revert_club_migration je Verein, ebenfalls nur mit Freigabe).
-- Vereinssaisons, die über die neuen Funktionen angelegt wurden, bleiben erhalten (Paket 1a).

begin;

do $preflight$
begin
  if to_regclass('public.e04_club_migration_log') is null then
    raise exception 'E04 3a Rückweg: 3a ist nicht vorhanden';
  end if;
  if exists (select 1 from public.e04_club_migration_log) then
    raise exception 'E04 3a Rückweg: Überführungen sind protokolliert; Rückweg abgelehnt';
  end if;
end;
$preflight$;

drop trigger e04_seasons_linked_delete_guard on public.seasons;
drop function public.e04_seasons_linked_delete_guard();
drop function public.e04_revert_club_migration(uuid);
drop function public.e04_migrate_club(uuid, text);
drop function public.e04_active_after(uuid, uuid, uuid, uuid, jsonb);
drop function public.e04_migration_preview(uuid);
drop function public.e04_migration_plan(uuid);
drop function public.e04_club_season_hints(uuid);
drop function public.e04_delete_club_season(uuid);
drop function public.e04_update_club_season(uuid, text, date, date);
drop function public.e04_create_club_season(uuid, text, date, date);
drop function public.e04_check_club_season(uuid, uuid, text, date, date);
drop function public.e04_today();
drop function public.e04_require_club_manager(uuid);
drop table public.e04_club_migration_log;

commit;
