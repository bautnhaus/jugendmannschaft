-- E22 – Paket P5b: täglicher Löschlauf für Benachrichtigungen per pg_cron (PROD)
-- PROD-Fassung von supabase/migrations/20261216161000_e22_p5b_notifications_purge_schedule_dev.sql. Rumpf unverändert (md5 Rumpf 5eb2c4f0bd1eeb303fd1a3a3c271a5b3, gleich DEV).
-- Target: Supabase PROD only (qdugtpzgefpswnnqbusd).
-- STATUS: ENTWURF – NICHT AUSGEFÜHRT. Nur nach ausdrücklicher Freigabe (E22-Release-Plan, Schritt R4 (eigene Freigabe, pg_cron)).
-- Inhalt, Anlass und DEV-Nachweis: siehe DEV-Datei und DB_MIGRATION_LOG.md.
-- Rollback: supabase/rollback/20261218200600_e22_p5b_notifications_purge_schedule_prod_rollback.sql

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
