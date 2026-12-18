-- Rollback E22 – Paket P5: Aufbewahrung und Löschen (PROD)
-- PROD-Fassung von supabase/rollback/20261216160000_e22_p5_notifications_retention_dev_rollback.sql. Rumpf unverändert (md5 Rumpf 6ffeeba0c65fd529f12f2a143e11f07b, gleich DEV).
-- Target: Supabase PROD only (qdugtpzgefpswnnqbusd).
-- STATUS: ENTWURF – NICHT AUSGEFÜHRT. Nur nach ausdrücklicher Freigabe (E22-Release-Plan, Schritt R3, Rückweg nur im Fehlerfall).
-- Inhalt, Anlass und DEV-Nachweis: siehe DEV-Datei und DB_MIGRATION_LOG.md.

begin;

do $guard$
begin
  if to_regclass('cron.job') is not null then
    if exists (select 1 from cron.job where command ilike '%e22_private.purge_notifications%') then
      raise exception 'E22 P5 Rollback: Zeitplan aus P5b vorhanden; zuerst P5b zurückbauen';
    end if;
  end if;
end;
$guard$;

drop trigger if exists e22_team_roles_purge on public.team_member_roles;
drop function if exists e22_private.on_team_role_removed();
drop function if exists e22_private.purge_notifications();
drop table if exists e22_private.purge_runs;

commit;
