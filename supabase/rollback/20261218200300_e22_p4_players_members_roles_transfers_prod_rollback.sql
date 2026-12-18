-- Rollback E22 – Paket P4: Spieler, Mitglieder, Rollen, Mannschaftswechsel (PROD)
-- PROD-Fassung von supabase/rollback/20261216140000_e22_p4_players_members_roles_transfers_dev_rollback.sql. Rumpf unverändert (md5 Rumpf 93be22ff5ea34b8f98566017ba926bf3, gleich DEV).
-- Target: Supabase PROD only (qdugtpzgefpswnnqbusd).
-- STATUS: ENTWURF – NICHT AUSGEFÜHRT. Nur nach ausdrücklicher Freigabe (E22-Release-Plan, Schritt R3, Rückweg nur im Fehlerfall).
-- Inhalt, Anlass und DEV-Nachweis: siehe DEV-Datei und DB_MIGRATION_LOG.md.

begin;

drop trigger if exists e22_players_notify on public.players;
drop trigger if exists e22_team_members_notify on public.team_members;
drop trigger if exists e22_team_roles_notify on public.team_member_roles;
drop trigger if exists e22_club_roles_notify on public.club_member_roles;
drop trigger if exists e22_transfers_notify on public.player_team_transfers;
drop function if exists e22_private.on_player_change();
drop function if exists e22_private.on_member_joined();
drop function if exists e22_private.on_team_role_change();
drop function if exists e22_private.on_club_role_change();
drop function if exists e22_private.on_player_transfer();

commit;
