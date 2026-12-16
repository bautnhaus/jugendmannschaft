-- E22 – Paket P5b: täglicher Löschlauf für Benachrichtigungen per pg_cron (DEV)
-- Prepared: 2026-12-16
-- Target: Supabase DEV only (pzazqvvoruqnqhcorbwx), Ausführung über apply_migration.
-- Voraussetzung: E22 P5 ist ausgeführt (e22_private.purge_notifications vorhanden).
-- Technisches Konzept: docs/E22_TECHNISCHES_KONZEPT.md §7
-- Rollback: supabase/rollback/20261216161000_e22_p5b_notifications_purge_schedule_dev_rollback.sql
--
-- Inhalt:
--   1. Supabase-Erweiterung pg_cron einschalten (in DEV verfügbar, Version 1.6.4, bisher nicht installiert).
--   2. Einen Zeitplan "e22-purge-notifications" anlegen: täglich 02:17 UTC (03:17 bzw. 04:17 Uhr deutscher Zeit),
--      ruft nur e22_private.purge_notifications() auf.
-- Keine anderen Zeitpläne, Tabellen oder Daten werden geändert.

begin;

do $preflight$
begin
  if to_regprocedure('e22_private.purge_notifications()') is null then
    raise exception 'E22 P5b: P5 fehlt';
  end if;
end;
$preflight$;

create extension if not exists pg_cron with schema pg_catalog;

do $schedule$
begin
  if exists (select 1 from cron.job where jobname = 'e22-purge-notifications') then
    raise exception 'E22 P5b: Zeitplan e22-purge-notifications existiert bereits; manual reconciliation required';
  end if;
  perform cron.schedule(
    'e22-purge-notifications',
    '17 2 * * *',
    'select e22_private.purge_notifications()');
end;
$schedule$;

commit;
