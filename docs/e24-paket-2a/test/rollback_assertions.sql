\set ON_ERROR_STOP on
-- E24 Paket 2a: Prüfungen nach dem Rückweg (Stand nach Paket 1a)
create or replace function pg_temp.check(cond boolean, msg text) returns void language plpgsql as $$
begin if cond is not true then raise exception 'FEHLER: %', msg; end if; raise notice 'OK: %', msg; end $$;

select pg_temp.check(to_regclass('public.player_team_transfers') is null and to_regclass('public.e24_transfer_tx') is null,
  'Rückweg: Protokoll und Kennzeichen entfernt');
select pg_temp.check(not exists(select 1 from pg_proc where proname in ('e24_transfer_players','e24_preview_transfer','e24_transfer_plan',
  'e24_previous_team_open_suspension','e24_guard_write_after_transfer','e24_after_player_activation','e24_transfer_in_progress',
  'e24_person_player_ids','e24_event_at','e24_transfers_reject_mutation')),
  'Rückweg: alle Funktionen aus 2a entfernt');
select pg_temp.check(exists(select 1 from pg_proc where proname='e24_create_initial_membership') and exists(select 1 from pg_proc where proname='e24_sync_initial_membership_start'),
  'Rückweg: Automatik aus Paket 1a bleibt');
select pg_temp.check(not exists(select 1 from pg_trigger where tgname like 'e24_%' and tgname not in ('e24_players_create_initial_membership','e24_players_sync_initial_membership_start')),
  'Rückweg: Schutzregeln aus 2a entfernt, Trigger aus 1a bleiben');
select pg_temp.check(exists(select 1 from pg_constraint where conname='ptm_paket1_initial_open')
  and not exists(select 1 from pg_constraint where conname in ('ptm_start_reason_check','ptm_end_reason_check')),
  'Rückweg: Paket-1-Regel wiederhergestellt');
select pg_temp.check(md5(pg_get_functiondef('public.protect_player_active_status()'::regprocedure))='3b060256789f531df83310e5afc7c360'
  and md5(pg_get_functiondef('public.e05_assign_player_suspensions(uuid,uuid,uuid)'::regprocedure))='33a6bf56b47a10858b9bae7e0cc1d08a',
  'Rückweg: beide angepassten Funktionen wortgleich wiederhergestellt');
select pg_temp.check((select count(*) from public.player_team_memberships)=(select count(*) from public.players)
  and not exists(select 1 from public.player_team_memberships where start_reason<>'initial' or valid_to is not null),
  'Rückweg: Zeiträume unverändert (Stand Paket 1)');
