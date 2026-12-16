-- Rollback E22 – Paket P5b: täglicher Löschlauf (DEV)
-- Prepared: 2026-12-16
-- Target: Supabase DEV only (pzazqvvoruqnqhcorbwx)
-- STATUS: ENTWURF – NICHT AUSGEFÜHRT. Nur nach ausdrücklicher Freigabe.
-- Entfernt den Zeitplan. pg_cron wird nur ausgeschaltet, wenn danach kein anderer Zeitplan mehr existiert.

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
