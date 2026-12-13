-- E24 Paket 1a – guarded Rollback
-- STATUS: Rückweg zu 20261213160000 (PROD). Nicht ausgeführt; Ausführung nur nach gesonderter Freigabe.
-- Entfernt ausschließlich die Objekte aus migration_draft.sql.
-- players, prevent_player_team_change und alle übrigen Tabellen bleiben unverändert.

begin;

do $preflight$
begin
  if to_regclass('public.player_team_memberships') is null then
    raise exception 'E24 1a Rollback gestoppt: player_team_memberships fehlt';
  end if;
  -- Nur Paket-1-Stand zurücknehmen: Sobald Paket 2 (Wechsel) aktiv ist, wären
  -- Zeiträume nicht mehr ableitbar und gingen verloren.
  if not exists (select 1 from pg_constraint
                  where conrelid='public.player_team_memberships'::regclass
                    and conname='ptm_paket1_initial_open') then
    raise exception 'E24 1a Rollback gestoppt: Paket-1-Regel fehlt, Zeiträume evtl. nicht ableitbar';
  end if;
  if exists (select 1 from public.player_team_memberships where start_reason <> 'initial' or valid_to is not null) then
    raise exception 'E24 1a Rollback gestoppt: nicht ableitbare Zeiträume vorhanden';
  end if;
end;
$preflight$;

drop trigger if exists e24_players_create_initial_membership on public.players;
drop trigger if exists e24_players_sync_initial_membership_start on public.players;
drop function if exists public.e24_create_initial_membership();
drop function if exists public.e24_sync_initial_membership_start();
drop table public.player_team_memberships;

commit;
