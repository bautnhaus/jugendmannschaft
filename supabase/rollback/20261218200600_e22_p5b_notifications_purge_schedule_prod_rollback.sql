-- Rollback E22 – Paket P5b: täglicher Löschlauf (PROD)
-- PROD-Fassung von supabase/rollback/20261216161000_e22_p5b_notifications_purge_schedule_dev_rollback.sql. Rumpf unverändert (md5 Rumpf b5d2db63f55e9b1d6f34051d8d828d31, gleich DEV).
-- Target: Supabase PROD only (qdugtpzgefpswnnqbusd).
-- STATUS: ENTWURF – NICHT AUSGEFÜHRT. Nur nach ausdrücklicher Freigabe (E22-Release-Plan, Schritt R4 (eigene Freigabe, pg_cron), Rückweg nur im Fehlerfall).
-- Inhalt, Anlass und DEV-Nachweis: siehe DEV-Datei und DB_MIGRATION_LOG.md.

begin;

do $rollback$
begin
  if to_regclass('cron.job') is null then
    return;
  end if;
  if exists (select 1 from cron.job where jobname = 'e22-purge-notifications') then
    perform cron.unschedule('e22-purge-notifications');
  end if;
  if not exists (select 1 from cron.job) then
    execute 'drop extension if exists pg_cron';
  end if;
end;
$rollback$;

commit;
