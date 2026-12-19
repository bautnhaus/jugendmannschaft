-- PROD-Fassung des Rückwegs zu 20261219235500_e21_l1_retention_timestamps_prod.sql
-- E21 / D07 – Paket L1: Rückweg (ENTWURF)
-- Entfernt Trigger, Funktionen und das Schema e21_private.
-- App-Daten (Spieler, Konten, Rollen) bleiben unverändert.
-- Verloren gehen nur die seit L1 gesammelten Fristdaten (inaktiv seit,
-- Notiz geändert, ohne Berechtigung seit). Ein erneutes L1 setzt wieder das
-- Einführungsdatum.

begin;

do $pre$
begin
  if to_regnamespace('e21_private') is null then
    raise exception 'E21 L1 Rückweg: Schema e21_private fehlt (L1 nicht ausgeführt?)';
  end if;
end
$pre$;

drop trigger if exists e21_players_track_retention        on public.players;
drop trigger if exists e21_club_members_track_access      on public.club_members;
drop trigger if exists e21_club_member_roles_track_access on public.club_member_roles;
drop trigger if exists e21_team_members_track_access      on public.team_members;
drop trigger if exists e21_team_member_roles_track_access on public.team_member_roles;
drop trigger if exists e21_global_user_roles_track_access on public.global_user_roles;

drop schema e21_private cascade;

commit;
