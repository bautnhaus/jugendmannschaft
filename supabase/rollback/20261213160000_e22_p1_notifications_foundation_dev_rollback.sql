-- Rollback E22 – Paket P1: Benachrichtigungen, Grundgerüst (DEV)
-- Prepared: 2026-12-13
-- Target: Supabase DEV only (pzazqvvoruqnqhcorbwx)
-- STATUS: ENTWURF – NICHT AUSGEFÜHRT. Nur nach ausdrücklicher Freigabe.
-- Entfernt ausschließlich die Objekte aus 20261213160000_e22_p1_notifications_foundation_dev.sql.
-- Achtung: löscht alle vorhandenen Benachrichtigungen (flüchtige Hinweise, nicht im Backup).
-- Bricht ab, wenn bereits Trigger aus P2–P4 auf e22_private.notify zugreifen.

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
