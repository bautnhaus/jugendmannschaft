-- Rollback E22 – Paket P4: Spieler, Mitglieder, Rollen, Mannschaftswechsel (DEV)
-- Prepared: 2026-12-16
-- Target: Supabase DEV only (pzazqvvoruqnqhcorbwx)
-- STATUS: ENTWURF – NICHT AUSGEFÜHRT. Nur nach ausdrücklicher Freigabe.
-- Entfernt nur die Trigger und Funktionen aus P4. Bereits erzeugte Benachrichtigungen bleiben erhalten.
-- Rückbau-Reihenfolge: P4 → P3 → P2 → P1.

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
