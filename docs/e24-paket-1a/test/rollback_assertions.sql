\set ON_ERROR_STOP on
create or replace function pg_temp.check(cond boolean, msg text) returns void language plpgsql as $$
begin if cond is not true then raise exception 'FEHLER: %', msg; end if; raise notice 'OK: %', msg; end $$;
select pg_temp.check(to_regclass('public.player_team_memberships') is null, 'Tabelle entfernt');
select pg_temp.check(to_regprocedure('public.e24_create_initial_membership()') is null and to_regprocedure('public.e24_sync_initial_membership_start()') is null, 'Funktionen entfernt');
select pg_temp.check(not exists(select 1 from pg_trigger where tgrelid='public.players'::regclass and tgname like 'e24_%'), 'Trigger entfernt');
select pg_temp.check(exists(select 1 from pg_trigger where tgrelid='public.players'::regclass and tgname='prevent_player_team_change'), 'Schutzregel unverändert vorhanden');
select pg_temp.check((select count(*) from public.players)=6, 'Spieler unverändert (6)');
insert into public.players(team_id,name) values ('10000000-0000-0000-0000-00000000000a','Nach Rollback');
select pg_temp.check(true, 'Spieleranlage funktioniert nach Rollback');
