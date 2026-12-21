\set ON_ERROR_STOP on
-- E04 Paket 2a: Prüfungen nach dem Rückweg
create or replace function pg_temp.check(cond boolean, msg text) returns void language plpgsql as $$
begin if cond is not true then raise exception 'FEHLER: %', msg; end if; raise notice 'OK: %', msg; end $$;

select pg_temp.check(to_regclass('public.club_season_migration') is null, 'Rückweg: Kennzeichen-Tabelle entfernt');
select pg_temp.check(not exists(select 1 from pg_trigger where tgname in
  ('e04_trainings_season_guard','e04_matchdays_season_guard','e04_seasons_migrated_guard')), 'Rückweg: Trigger aus 2a entfernt');
select pg_temp.check(not exists(select 1 from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname='public'
  and p.proname in ('e04_club_is_migrated','e04_ensure_team_season','e04_event_season_guard','e04_seasons_migrated_guard',
                    'e04_club_calendar_data','e04_club_season_calendar','e04_team_season_calendar')), 'Rückweg: Funktionen aus 2a entfernt');
select pg_temp.check(md5(pg_get_functiondef('public.admin_create_team(uuid,text,integer,text,text,text,uuid)'::regprocedure))='2b9f93190f78bf94008c64eabda75eb4'
  and md5(pg_get_functiondef('public.admin_update_team_details(uuid,text,integer,text,text,text)'::regprocedure))='614a0afccd027824bffa9091912ac77f',
  'Rückweg: Mannschaftsformular-Funktionen wörtlich wie vorher');
select pg_temp.check(to_regclass('public.club_seasons') is not null and exists(select 1 from pg_trigger where tgname='e04_seasons_guard'),
  'Rückweg: Paket 1a bleibt vollständig');
insert into public.seasons(team_id,name) values ('10000000-0000-0000-0000-0000000000a1','Nach Rückweg');
delete from public.seasons where name='Nach Rückweg';
select pg_temp.check(true, 'Rückweg: Mannschaftssaisons in Verein A wieder wie heute anlegbar und löschbar');
