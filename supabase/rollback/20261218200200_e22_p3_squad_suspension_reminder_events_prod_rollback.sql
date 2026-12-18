-- Rollback E22 – Paket P3: Kader, Sperren, Vormerkungen, Ereignisse (PROD)
-- PROD-Fassung von supabase/rollback/20261216120000_e22_p3_squad_suspension_reminder_events_dev_rollback.sql. Rumpf unverändert (md5 Rumpf e8c3579abe0e5fb93925d4c42cf70df8, gleich DEV).
-- Target: Supabase PROD only (qdugtpzgefpswnnqbusd).
-- STATUS: ENTWURF – NICHT AUSGEFÜHRT. Nur nach ausdrücklicher Freigabe (E22-Release-Plan, Schritt R3, Rückweg nur im Fehlerfall).
-- Inhalt, Anlass und DEV-Nachweis: siehe DEV-Datei und DB_MIGRATION_LOG.md.

begin;

drop trigger if exists e22_matchday_players_insert_notify on public.matchday_players;
drop trigger if exists e22_matchday_players_delete_notify on public.matchday_players;
drop trigger if exists e22_suspensions_notify on public.training_suspensions;
drop trigger if exists e22_reminders_notify on public.matchday_nomination_reminders;
drop trigger if exists e22_behavior_events_notify on public.training_behavior_events;
drop function if exists e22_private.on_squad_change();
drop function if exists e22_private.on_suspension_change();
drop function if exists e22_private.on_reminder_change();
drop function if exists e22_private.on_behavior_event();

commit;
