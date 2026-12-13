\set ON_ERROR_STOP on
-- E24 Paket 1a: Prüfungen nach der Migration
create or replace function pg_temp.check(cond boolean, msg text) returns void language plpgsql as $$
begin if cond is not true then raise exception 'FEHLER: %', msg; end if; raise notice 'OK: %', msg; end $$;

-- A. Befüllung
select pg_temp.check((select count(*) from public.player_team_memberships)=3, 'Befüllung: 3 Spieler -> 3 Zeiträume');
select pg_temp.check(not exists(select 1 from public.players p left join public.player_team_memberships m on m.player_id=p.id
  where m.id is null or m.team_id<>p.team_id or m.valid_from<>p.created_at or m.valid_to is not null or m.start_reason<>'initial'),
  'Befüllung: Mannschaft und Beginn entsprechen players, alle offen/initial');
select pg_temp.check(exists(select 1 from public.player_team_memberships m join public.players p on p.id=m.player_id where not p.active),
  'T-01: inaktiver Spieler hat offenen Zeitraum');

-- B. Automatik bei neuen Spielern
insert into public.players(id,team_id,name) values ('20000000-0000-0000-0000-000000000004','10000000-0000-0000-0000-00000000000a','Neu');
select pg_temp.check((select count(*) from public.player_team_memberships m join public.players p on p.id=m.player_id
  where p.id='20000000-0000-0000-0000-000000000004' and m.valid_from=p.created_at and m.team_id=p.team_id)=1,
  'Direktes Einfügen erzeugt genau einen passenden Zeitraum');
insert into public.players(id,team_id,name,created_at) values ('20000000-0000-0000-0000-000000000005','10000000-0000-0000-0000-00000000000b','Restore','2026-08-01 12:00+02');
select pg_temp.check((select valid_from from public.player_team_memberships where player_id='20000000-0000-0000-0000-000000000005')='2026-08-01 12:00+02',
  'Wiederherstellung mit Original-created_at: Zeitraum beginnt am Original-Zeitpunkt');

-- C. Mitführung von created_at (V6)
update public.players set created_at='2026-09-02 10:00+02' where id='20000000-0000-0000-0000-000000000001';
select pg_temp.check((select valid_from from public.player_team_memberships where player_id='20000000-0000-0000-0000-000000000001')='2026-09-02 10:00+02',
  'Änderung von created_at: Beginn folgt');

-- D. Unverändert: Teamwechsel bleibt gesperrt
do $$ begin
  update public.players set team_id='10000000-0000-0000-0000-00000000000b' where id='20000000-0000-0000-0000-000000000001';
  raise exception 'FEHLER: Teamwechsel wurde nicht blockiert';
exception when insufficient_privilege then raise notice 'OK: Teamwechsel weiterhin blockiert'; end $$;

-- E. Integritätsregeln
do $$ begin
  insert into public.player_team_memberships(player_id,team_id,valid_from) values ('20000000-0000-0000-0000-000000000001','10000000-0000-0000-0000-00000000000b',now());
  raise exception 'FEHLER: zweiter offener Zeitraum akzeptiert';
exception when unique_violation then raise notice 'OK: zweiter offener Zeitraum abgelehnt'; end $$;
do $$ begin
  insert into public.player_team_memberships(player_id,team_id,valid_from,valid_to,end_reason) values ('20000000-0000-0000-0000-000000000001','10000000-0000-0000-0000-00000000000a','2026-01-01','2025-01-01','transfer');
  raise exception 'FEHLER: Ende vor Beginn akzeptiert';
exception when check_violation then raise notice 'OK: Ende vor Beginn abgelehnt'; end $$;
do $$ begin
  insert into public.player_team_memberships(player_id,team_id,valid_from,valid_to,end_reason,start_reason) values ('20000000-0000-0000-0000-000000000001','10000000-0000-0000-0000-00000000000a','2025-01-01','2025-06-01','transfer','initial');
  raise exception 'FEHLER: geschlossener Zeitraum in Paket 1 akzeptiert';
exception when check_violation then raise notice 'OK: geschlossener Zeitraum in Paket 1 abgelehnt'; end $$;

-- F. Berechtigungen
set role authenticated;
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000a1';
select pg_temp.check((select count(*) from public.player_team_memberships)=3 and not exists(select 1 from public.player_team_memberships where team_id<>'10000000-0000-0000-0000-00000000000a'),
  'Trainer A sieht nur die 3 Zeiträume von A');
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000a2';
select pg_temp.check((select count(*) from public.player_team_memberships)=0, 'Nutzer ohne Mannschaft sieht nichts');
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000a3';
select pg_temp.check((select count(*) from public.player_team_memberships)=2 and not exists(select 1 from public.player_team_memberships where team_id<>'10000000-0000-0000-0000-00000000000b'),
  'Admin mit ausgewähltem Kontext B sieht nur B');
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000a1';
do $$ begin
  insert into public.player_team_memberships(player_id,team_id,valid_from) values ('20000000-0000-0000-0000-000000000003','10000000-0000-0000-0000-00000000000a',now());
  raise exception 'FEHLER: Client-INSERT erlaubt';
exception when insufficient_privilege then raise notice 'OK: Client-INSERT verweigert'; end $$;
do $$ begin
  update public.player_team_memberships set valid_from=now();
  raise exception 'FEHLER: Client-UPDATE erlaubt';
exception when insufficient_privilege then raise notice 'OK: Client-UPDATE verweigert'; end $$;
do $$ begin
  delete from public.player_team_memberships;
  raise exception 'FEHLER: Client-DELETE erlaubt';
exception when insufficient_privilege then raise notice 'OK: Client-DELETE verweigert'; end $$;
-- Anlage über App-Weg (SECURITY DEFINER) und über direktes Einfügen als Teammitglied
select public.save_player_with_positions_test('10000000-0000-0000-0000-00000000000a','App-Anlage');
insert into public.players(id,team_id,name) values ('20000000-0000-0000-0000-000000000006','10000000-0000-0000-0000-00000000000a','Direkt als Trainer');
select pg_temp.check((select count(*) from public.player_team_memberships m join public.players p on p.id=m.player_id where p.name in ('App-Anlage','Direkt als Trainer') and m.valid_from=p.created_at)=2,
  'App-Anlage und direktes Einfügen als Trainer erzeugen Zeiträume trotz fehlender Schreibrechte');
reset request.jwt.claim.sub;
reset role;

set role anon;
do $$ begin
  perform 1 from public.player_team_memberships;
  raise exception 'FEHLER: anon darf lesen';
exception when insufficient_privilege then raise notice 'OK: anon ohne Lesezugriff'; end $$;
reset role;

select pg_temp.check(not has_function_privilege('authenticated','public.e24_create_initial_membership()','EXECUTE')
  and not has_function_privilege('anon','public.e24_create_initial_membership()','EXECUTE')
  and not has_function_privilege('authenticated','public.e24_sync_initial_membership_start()','EXECUTE'),
  'Triggerfunktionen nicht für anon/authenticated ausführbar');
select pg_temp.check((select relrowsecurity from pg_class where oid='public.player_team_memberships'::regclass), 'RLS aktiv');

-- G. Löschen
delete from public.players where id='20000000-0000-0000-0000-000000000004';
select pg_temp.check(not exists(select 1 from public.player_team_memberships where player_id='20000000-0000-0000-0000-000000000004'),
  'Physisch gelöschter Spieler: Zeiträume entfallen mit');
select pg_temp.check((select count(*) from public.players)=(select count(*) from public.player_team_memberships),
  'Endstand: Anzahl Spieler = Anzahl Zeiträume');
