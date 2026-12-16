-- Rollback E22 – Paket P3: Kader, Sperren, Vormerkungen, Ereignisse (DEV)
-- Prepared: 2026-12-16
-- Target: Supabase DEV only (pzazqvvoruqnqhcorbwx)
-- STATUS: ENTWURF – NICHT AUSGEFÜHRT. Nur nach ausdrücklicher Freigabe.
-- Entfernt nur die Trigger und Funktionen aus P3. Bereits erzeugte Benachrichtigungen bleiben erhalten.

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
