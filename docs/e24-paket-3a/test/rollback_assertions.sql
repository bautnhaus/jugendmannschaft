\set ON_ERROR_STOP on
-- E24 Paket 3a: Prüfungen nach dem Rückweg
create or replace function pg_temp.check(cond boolean, msg text) returns void language plpgsql as $$
begin if cond is not true then raise exception 'FEHLER: %', msg; end if; raise notice 'OK: %', msg; end $$;
select pg_temp.check(md5(pg_get_functiondef('public.get_club_players(uuid)'::regprocedure))='ab1052095f5e26d4b9e43d85693b25e0', 'get_club_players wortgleich zum DEV-Stand');
select pg_temp.check(has_function_privilege('authenticated','public.get_club_players(uuid)','execute'), 'authenticated darf weiter ausführen');
