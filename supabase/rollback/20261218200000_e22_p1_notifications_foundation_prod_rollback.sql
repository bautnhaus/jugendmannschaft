-- Rollback E22 – Paket P1: Benachrichtigungen, Grundgerüst (PROD)
-- PROD-Fassung von supabase/rollback/20261213160000_e22_p1_notifications_foundation_dev_rollback.sql. Rumpf unverändert (md5 Rumpf 14241522477aa865523d964c019dc0fd, gleich DEV).
-- Target: Supabase PROD only (qdugtpzgefpswnnqbusd).
-- STATUS: ENTWURF – NICHT AUSGEFÜHRT. Nur nach ausdrücklicher Freigabe (E22-Release-Plan, Schritt R3, Rückweg nur im Fehlerfall).
-- Inhalt, Anlass und DEV-Nachweis: siehe DEV-Datei und DB_MIGRATION_LOG.md.

begin;

do $guard$
begin
  if exists (
    select 1 from pg_trigger t
    join pg_proc p on p.oid = t.tgfoid
    where p.pronamespace = to_regnamespace('e22_private')
  ) then
    raise exception 'E22 P1 Rollback: E22-Trigger aus späteren Paketen vorhanden; zuerst deren Rollback ausführen';
  end if;
end;
$guard$;

drop function if exists public.e22_mark_all_notifications_read();
drop function if exists public.e22_mark_notifications_read(uuid[]);
drop function if exists public.e22_get_unread_notification_count();
drop function if exists e22_private.notify(text,uuid,uuid,text,uuid,text,jsonb,uuid[],boolean);
drop function if exists e22_private.team_recipients(uuid);
drop table if exists public.user_notifications;
drop schema if exists e22_private;

commit;
