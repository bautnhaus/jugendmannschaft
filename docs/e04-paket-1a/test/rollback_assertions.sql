\set ON_ERROR_STOP on
-- E04 Paket 1a: Prüfungen nach dem Rückweg
create or replace function pg_temp.check(cond boolean, msg text) returns void language plpgsql as $$
begin if cond is not true then raise exception 'FEHLER: %', msg; end if; raise notice 'OK: %', msg; end $$;

select pg_temp.check(to_regclass('public.club_seasons') is null and to_regclass('public.e04_season_tx') is null, 'Rückweg: Tabellen entfernt');
select pg_temp.check(not exists(select 1 from information_schema.columns where table_schema='public' and table_name='seasons' and column_name='club_season_id'),
  'Rückweg: Feld club_season_id entfernt');
select pg_temp.check(not exists(select 1 from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname='public' and p.proname like 'e04\_%'),
  'Rückweg: keine E04-Funktionen übrig');
select pg_temp.check(not exists(select 1 from pg_trigger where tgname like 'e04\_%'), 'Rückweg: keine E04-Trigger übrig');
select pg_temp.check(not exists(select 1 from pg_indexes where schemaname='public' and indexname like 'seasons\_%club%'), 'Rückweg: keine E04-Indizes auf seasons');
select pg_temp.check(exists(select 1 from pg_trigger where tgname='seasons_updated_at')
  and (select count(*) from pg_policies where schemaname='public' and tablename='seasons')=8,
  'Rückweg: bestehender Trigger und alle 8 Policies auf seasons erhalten');
select pg_temp.check((select count(*) from public.seasons)=(select count(*) from public.test_seasons_before),
  'Rückweg: Anzahl der Saisons wie vor 1a');
