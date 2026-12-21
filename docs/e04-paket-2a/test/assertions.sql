\set ON_ERROR_STOP on
-- E04 Paket 2a: Prüfungen nach der Migration (Konzept Abschnitt 9)
create or replace function pg_temp.check(cond boolean, msg text) returns void language plpgsql as $$
begin if cond is not true then raise exception 'FEHLER: %', msg; end if; raise notice 'OK: %', msg; end $$;
create or replace function pg_temp.expect_error(p_sql text, p_state text, msg text, p_like text default null) returns void language plpgsql as $$
begin
  begin
    execute p_sql;
  exception when others then
    if sqlstate = p_state and (p_like is null or sqlerrm like '%' || p_like || '%') then
      raise notice 'OK: % (%)', msg, sqlstate; return;
    end if;
    raise exception 'FEHLER: % – falscher Fehler % (%)', msg, sqlstate, sqlerrm;
  end;
  raise exception 'FEHLER: % – wurde nicht abgelehnt', msg;
end $$;
create or replace function pg_temp.as_user(p uuid) returns void language plpgsql as $$
begin perform set_config('request.jwt.claim.sub', coalesce(p::text, ''), false); end $$;
grant execute on function pg_temp.check(boolean,text), pg_temp.expect_error(text,text,text,text), pg_temp.as_user(uuid) to authenticated, anon;

\set A  '''c0000000-0000-0000-0000-00000000000a'''
\set B  '''c0000000-0000-0000-0000-00000000000b'''
\set A1 '''10000000-0000-0000-0000-0000000000a1'''
\set A2 '''10000000-0000-0000-0000-0000000000a2'''
\set B1 '''10000000-0000-0000-0000-0000000000b1'''

-- A. Zustand direkt nach der Migration -------------------------------------------------
select pg_temp.check(not exists(select 1 from public.club_season_migration), 'nach Migration: kein Verein überführt');
select pg_temp.check(not exists(
  select 1 from public.test_2a_before b
    join (select 'seasons' as t, md5(string_agg(x::text, '|' order by x.id)) as h, count(*) as n from public.seasons x
          union all select 'trainings', md5(string_agg(x::text, '|' order by x.id)), count(*) from public.trainings x
          union all select 'matchdays', md5(string_agg(x::text, '|' order by x.id)), count(*) from public.matchdays x) a on a.t=b.t
   where (a.h,a.n) is distinct from (b.h,b.n)), 'nach Migration: Saisons, Trainings und Spieltage unverändert');

-- B. Nicht überführter Verein: heutiges Verhalten -------------------------------------------
set role authenticated;
select pg_temp.as_user('00000000-0000-0000-0000-0000000000a1');
insert into public.trainings(team_id,season_id,training_date) values (:A1,'50000000-0000-0000-0000-0000000000a1',current_date - 200);
insert into public.trainings(team_id,season_id,training_date) values (:A1,null,current_date);
insert into public.matchdays(team_id,season_id,match_date) values (:A1,null,current_date - 200);
select pg_temp.check((select count(*) from public.trainings where team_id=:A1 and training_date=current_date - 200 and season_id='50000000-0000-0000-0000-0000000000a1')=1
  and (select count(*) from public.trainings where team_id=:A1 and training_date=current_date and season_id is null)=1,
  'nicht überführt: Termine in der Lücke und ohne Saison wie heute, mitgeschickte Saison bleibt');
update public.trainings set training_date=current_date - 199 where team_id=:A1 and training_date=current_date - 200;
select pg_temp.check(true, 'nicht überführt: Verschieben wie heute');
select pg_temp.as_user('00000000-0000-0000-0000-0000000000a2');
insert into public.seasons(team_id,name) values (:A1,'Altweg');
update public.seasons set name='Altweg b' where team_id=:A1 and name='Altweg';
delete from public.seasons where team_id=:A1 and name='Altweg b';
select pg_temp.check(true, 'nicht überführt: Mannschaftsadmin legt Saisons wie heute an, benennt um, löscht');
select pg_temp.as_user('00000000-0000-0000-0000-0000000000a3');
select public.admin_update_team_details(:A2,'A2',16,null,null,'Saison 26/27 neu');
reset role;
select pg_temp.check((select name from public.seasons where id='50000000-0000-0000-0000-0000000000a2')='Saison 26/27 neu',
  'nicht überführt: Mannschaftsformular benennt die aktive Saison wie heute um');
update public.seasons set name='Saison 26/27' where id='50000000-0000-0000-0000-0000000000a2';
delete from public.trainings where training_date in (current_date - 199, current_date) and team_id=:A1;
delete from public.matchdays where match_date=current_date - 200 and team_id=:A1;

-- C. Verein A wird überführt (in Paket 3 über den Systemweg; hier als Systemkonto) -----------
insert into public.club_season_migration(club_id) values (:A);

-- D. Termine im überführten Verein -------------------------------------------------------------
set role authenticated;
select pg_temp.as_user('00000000-0000-0000-0000-0000000000a1');
insert into public.trainings(team_id,season_id,training_date) values (:A1,'50000000-0000-0000-0000-0000000000a1',current_date);
reset role;
select pg_temp.check((select s.club_season_id from public.trainings t join public.seasons s on s.id=t.season_id
                       where t.team_id=:A1 and t.training_date=current_date)='70000000-0000-0000-0000-0000000000a1',
  'Training heute: Saison aus dem Datum, mitgeschickte Saison ignoriert');
select pg_temp.check((select count(*) from public.seasons where team_id=:A1 and club_season_id='70000000-0000-0000-0000-0000000000a1'
                       and name='Laufend' and start_date=current_date - 100 and end_date=current_date + 100 and not is_active)=1,
  'Mannschaftssaison automatisch angelegt (Name und Daten der Vereinssaison; nicht aktiv, weil schon eine aktiv ist)');
set role authenticated;
select pg_temp.as_user('00000000-0000-0000-0000-0000000000a1');
insert into public.trainings(team_id,training_date) values (:A1,current_date + 1);
insert into public.matchdays(team_id,match_date) values (:A1,current_date + 2);
insert into public.trainings(team_id,training_date) values (:A1,current_date + 150);
reset role;
select pg_temp.check((select count(*) from public.seasons where team_id=:A1 and club_season_id='70000000-0000-0000-0000-0000000000a1')=1
  and (select count(*) from public.seasons where team_id=:A1 and club_season_id='70000000-0000-0000-0000-0000000000a2' and name='Kommend')=1
  and (select s.club_season_id from public.matchdays m join public.seasons s on s.id=m.season_id where m.team_id=:A1 and m.match_date=current_date + 2)='70000000-0000-0000-0000-0000000000a1',
  'weitere Termine nutzen dieselbe Mannschaftssaison; Termin in kommender Saison legt deren Mannschaftssaison an; Spieltag ebenso');
set role authenticated;
select pg_temp.as_user('00000000-0000-0000-0000-0000000000a1');
select pg_temp.expect_error($$insert into public.trainings(team_id,training_date) values ('10000000-0000-0000-0000-0000000000a1',current_date - 200)$$,
  'EA401', 'Training in einer Lücke abgelehnt', 'Für dieses Datum gibt es keine Saison');
select pg_temp.expect_error($$insert into public.trainings(team_id,training_date) values ('10000000-0000-0000-0000-0000000000a1',current_date - 1000)$$,
  'EA401', 'Training vor der ersten Saison abgelehnt', 'keine Saison');
select pg_temp.expect_error($$insert into public.matchdays(team_id,match_date) values ('10000000-0000-0000-0000-0000000000a1',current_date + 1000)$$,
  'EA401', 'Spieltag nach der letzten Saison abgelehnt', 'keine Saison');
select pg_temp.expect_error($$insert into public.trainings(team_id,training_date) values ('10000000-0000-0000-0000-0000000000a1',current_date - 500)$$,
  'EA402', 'Training in abgeschlossener Saison abgelehnt', 'abgeschlossen');
select pg_temp.expect_error($$insert into public.matchdays(team_id,match_date) values ('10000000-0000-0000-0000-0000000000a1',current_date - 500)$$,
  'EA402', 'Spieltag in abgeschlossener Saison abgelehnt', 'abgeschlossen');
update public.trainings set training_date=current_date + 3 where team_id='10000000-0000-0000-0000-0000000000a1' and training_date=current_date + 1;
update public.matchdays set match_date=current_date + 99 where team_id='10000000-0000-0000-0000-0000000000a1' and match_date=current_date + 2;
select pg_temp.check(true, 'Verschieben innerhalb der Saison erlaubt (Training und Spieltag)');
select pg_temp.expect_error($$update public.trainings set training_date=current_date + 150 where team_id='10000000-0000-0000-0000-0000000000a1' and training_date=current_date + 3$$,
  'EA403', 'Verschieben über die Saisongrenze abgelehnt', 'nur innerhalb seiner Saison');
select pg_temp.expect_error($$update public.matchdays set match_date=current_date + 101 where team_id='10000000-0000-0000-0000-0000000000a1' and match_date=current_date + 99$$,
  'EA403', 'Spieltag über die Saisongrenze (Folgetag) abgelehnt', 'nur innerhalb seiner Saison');
select pg_temp.expect_error($$update public.trainings set training_date=current_date - 200 where team_id='10000000-0000-0000-0000-0000000000a1' and training_date=current_date + 3$$,
  'EA401', 'Verschieben in eine Lücke abgelehnt', 'keine Saison');
select pg_temp.expect_error($$update public.trainings set season_id='50000000-0000-0000-0000-0000000000a1' where team_id='10000000-0000-0000-0000-0000000000a1' and training_date=current_date + 3$$,
  'EA404', 'Saison eines Termins nicht direkt änderbar', 'ergibt sich aus seinem Datum');
update public.trainings set status='cancelled', start_time='18:00' where team_id='10000000-0000-0000-0000-0000000000a1' and training_date=current_date + 3;
update public.trainings set status='planned' where team_id='10000000-0000-0000-0000-0000000000a1' and training_date='2026-09-08';
select pg_temp.check(true, 'Status und Uhrzeit änderbar; Altbestand ohne Saison bleibt ohne Datumsänderung bearbeitbar');
delete from public.trainings where team_id='10000000-0000-0000-0000-0000000000a1' and training_date=current_date + 150;
select pg_temp.check(true, 'Löschen eines Termins unverändert möglich');
reset role;

-- E. Schutz der Mannschaftssaisons im überführten Verein -----------------------------------------
set role authenticated;
select pg_temp.as_user('00000000-0000-0000-0000-0000000000a2');
select pg_temp.expect_error($$insert into public.seasons(team_id,name) values ('10000000-0000-0000-0000-0000000000a1','Eigen')$$,
  'EA406', 'Mannschaftsadmin kann im überführten Verein keine Saison anlegen', 'im Vereinsbereich verwaltet');
select pg_temp.expect_error($$update public.seasons set name='Umbenannt' where id='50000000-0000-0000-0000-0000000000a1'$$,
  'EA406', 'Mannschaftsadmin kann im überführten Verein keine Saison umbenennen', 'im Vereinsbereich verwaltet');
select pg_temp.expect_error($$delete from public.seasons where id='50000000-0000-0000-0000-0000000000a0'$$,
  'EA406', 'Mannschaftsadmin kann im überführten Verein keine Saison löschen', 'im Vereinsbereich verwaltet');
update public.seasons set is_active=true where team_id='10000000-0000-0000-0000-0000000000a1' and name='Kommend';
update public.seasons set is_active=false where team_id='10000000-0000-0000-0000-0000000000a1' and name='Kommend';
select pg_temp.check(true, '„aktiv“ bleibt im überführten Verein änderbar');
select pg_temp.check(public.close_team_season('50000000-0000-0000-0000-0000000000a1','Test 2a') is not null,
  'E05-Saisonabschluss funktioniert im überführten Verein weiter');
reset role;
select pg_temp.check(not (select is_active from public.seasons where id='50000000-0000-0000-0000-0000000000a1'), 'E05-Abschluss hat die Saison inaktiv gesetzt');
select pg_temp.expect_error($$insert into public.seasons(team_id,name) values ('10000000-0000-0000-0000-0000000000a1','Systemkonto')$$,
  'EA406', 'auch ohne Systemweg als Datenbankkonto kein direktes Anlegen', 'im Vereinsbereich verwaltet');
update public.club_seasons set end_date=current_date + 98 where id='70000000-0000-0000-0000-0000000000a1';
select pg_temp.check((select end_date from public.seasons where team_id=:A1 and club_season_id='70000000-0000-0000-0000-0000000000a1')=current_date + 98,
  'Mitführung der Daten aus Paket 1 funktioniert im überführten Verein');
update public.matchdays set match_date=current_date + 97 where team_id=:A1 and match_date=current_date + 99;
update public.club_seasons set end_date=current_date + 100 where id='70000000-0000-0000-0000-0000000000a1';

-- F. Mannschaftsformular-Funktionen -----------------------------------------------------------------
create table public.test_seasons_a as select * from public.seasons where team_id in (select id from public.teams where club_id=:A);
set role authenticated;
select pg_temp.as_user('00000000-0000-0000-0000-0000000000a3');
select public.admin_update_team_details(:A1,'A1 neu',18,'2017',null,'Irgendwas');
select public.admin_update_team_details(:A2,'A2',16,null,null,null);
select pg_temp.check((select name from public.teams where id=:A1)='A1 neu' and (select recommended_squad_size from public.teams where id=:A1)=18,
  'überführt: Mannschaftsformular speichert die übrigen Felder');
reset role;
select pg_temp.check(not exists(
  select 1 from public.test_seasons_a b full join public.seasons s on s.id=b.id
   where (s.id is null or b.id is null or (s.name,s.is_active) is distinct from (b.name,b.is_active))
     and coalesce(s.team_id,b.team_id) in (select id from public.teams where club_id=:A)),
  'überführt: Mannschaftsformular ändert keine Saison (kein Umbenennen, kein Deaktivieren, keine neue)');
set role authenticated;
select pg_temp.as_user('00000000-0000-0000-0000-0000000000a3');
select pg_temp.check(public.admin_create_team(:A,'A3 neu',16,null,null,'Saison X','00000000-0000-0000-0000-0000000000a8') is not null,
  'überführt: Mannschaft anlegen funktioniert');
reset role;
select pg_temp.check(not exists(select 1 from public.seasons s join public.teams t on t.id=s.team_id where t.name='A3 neu'),
  'überführt: Mannschaft anlegen legt keine Saison an');
set role authenticated;
select pg_temp.as_user('00000000-0000-0000-0000-0000000000b2');
select public.admin_update_team_details(:B1,'B1',16,null,null,'2026/2027 B');
select pg_temp.check(public.admin_create_team(:B,'B2 neu',16,null,null,'Saison B2','00000000-0000-0000-0000-0000000000b8') is not null, 'nicht überführt: Mannschaft anlegen');
reset role;
select pg_temp.check((select name from public.seasons where id='50000000-0000-0000-0000-0000000000b1')='2026/2027 B'
  and exists(select 1 from public.seasons s join public.teams t on t.id=s.team_id where t.name='B2 neu' and s.name='Saison B2' and s.is_active),
  'nicht überführt: Mannschaftsformular pflegt die Saison wie heute');

-- G. Nicht überführter Verein B bleibt unverändert ---------------------------------------------
set role authenticated;
select pg_temp.as_user('00000000-0000-0000-0000-0000000000b1');
insert into public.trainings(team_id,season_id,training_date) values (:B1,null,current_date + 1000);
reset role;
select pg_temp.check(exists(select 1 from public.trainings where team_id=:B1 and training_date=current_date + 1000 and season_id is null),
  'nicht überführter Verein B: Termin außerhalb jeder Saison ohne Saison wie heute');

-- H. Gleichnamige, nicht zugeordnete Mannschaftssaison ------------------------------------------------
begin;
insert into public.e04_season_tx(txid) values (txid_current());
insert into public.seasons(team_id,name) values (:A2,'Kommend');
delete from public.e04_season_tx where txid = txid_current();
commit;
set role authenticated;
select pg_temp.as_user('00000000-0000-0000-0000-0000000000a5');
select pg_temp.expect_error($$insert into public.trainings(team_id,training_date) values ('10000000-0000-0000-0000-0000000000a2',current_date + 200)$$,
  'EA405', 'gleichnamige, nicht zugeordnete Mannschaftssaison: verständliche Ablehnung', 'keiner Vereinssaison zugeordnet');
reset role;

-- I. Lesefunktionen ------------------------------------------------------------------------------------
set role authenticated;
select pg_temp.as_user('00000000-0000-0000-0000-0000000000a1');
select pg_temp.check((public.e04_team_season_calendar(:A1)->>'migrated')::boolean
  and jsonb_array_length(public.e04_team_season_calendar(:A1)->'seasons')=3
  and public.e04_team_season_calendar(:A1)->>'current_club_season_id'='70000000-0000-0000-0000-0000000000a1'
  and (public.e04_team_season_calendar(:A1)->'seasons'->0->>'is_closed')::boolean
  and not (public.e04_team_season_calendar(:A1)->'seasons'->1->>'is_closed')::boolean,
  'Kalender Trainer A1: überführt, 3 Saisons sortiert, laufende Saison, abgeschlossen markiert');
select pg_temp.check(public.e04_team_season_calendar(:A2) is null, 'Kalender: Trainer A1 erhält für A2 nichts');
select pg_temp.check(public.e04_club_season_calendar(:A) is not null and public.e04_club_season_calendar(:B) is null,
  'Vereinskalender: Trainer A1 liest Verein A, nicht Verein B');
select pg_temp.as_user('00000000-0000-0000-0000-0000000000a3');
select pg_temp.check(public.e04_team_season_calendar(:A2) is not null and public.e04_team_season_calendar(:B1) is null
  and (public.e04_club_season_calendar(:A)->>'migrated')::boolean, 'Kalender: Vereinsadmin A liest A2 und Verein A, nicht B1');
select pg_temp.as_user('00000000-0000-0000-0000-0000000000b1');
select pg_temp.check(not (public.e04_team_season_calendar(:B1)->>'migrated')::boolean
  and jsonb_array_length(public.e04_team_season_calendar(:B1)->'seasons')=1, 'Kalender Trainer B1: nicht überführt, 1 Saison');
select pg_temp.as_user('00000000-0000-0000-0000-0000000000a6');
select pg_temp.check(public.e04_team_season_calendar(:A1) is null and public.e04_club_season_calendar(:A) is null, 'Kalender: Superadmin ohne Kontext erhält nichts');
select pg_temp.as_user('00000000-0000-0000-0000-0000000000a1');
select pg_temp.check((select count(*) from public.club_season_migration)=1, 'Kennzeichen: Trainer A1 sieht Überführung von Verein A');
select pg_temp.expect_error($$insert into public.club_season_migration(club_id) values ('c0000000-0000-0000-0000-00000000000b')$$,
  '42501', 'Kennzeichen nicht direkt setzbar', 'permission denied for table club_season_migration');
select pg_temp.as_user('00000000-0000-0000-0000-0000000000a3');
select pg_temp.expect_error($$delete from public.club_season_migration$$,
  '42501', 'Kennzeichen nicht direkt löschbar (Vereinsadmin)', 'permission denied for table club_season_migration');
select pg_temp.as_user('00000000-0000-0000-0000-0000000000b1');
select pg_temp.check((select count(*) from public.club_season_migration)=0, 'Kennzeichen: Trainer B1 sieht Verein A nicht');
reset role;
insert into public.team_member_roles values ('10000000-0000-0000-0000-0000000000f0','00000000-0000-0000-0000-0000000000a1','trainer');
set role authenticated;
select pg_temp.as_user('00000000-0000-0000-0000-0000000000a1');
select pg_temp.check(not (public.e04_team_season_calendar('10000000-0000-0000-0000-0000000000f0')->>'migrated')::boolean
  and jsonb_array_length(public.e04_team_season_calendar('10000000-0000-0000-0000-0000000000f0')->'seasons')=0, 'Kalender: Mannschaft ohne Verein');
insert into public.trainings(team_id,training_date) values ('10000000-0000-0000-0000-0000000000f0',current_date);
select pg_temp.check(true, 'Mannschaft ohne Verein: Termin wie heute');
reset role;
select pg_temp.as_user(null);
set role anon;
select pg_temp.expect_error($$select public.e04_team_season_calendar('10000000-0000-0000-0000-0000000000a1')$$, '42501',
  'nicht angemeldet: kein Kalender', 'permission denied for function e04_team_season_calendar');
reset role;

-- J. Löschen einer Mannschaft im überführten Verein (Löschweitergabe) ------------------------------
insert into public.teams(id,name,club_id) values ('10000000-0000-0000-0000-0000000000a9','A9',:A);
insert into public.trainings(team_id,training_date) values ('10000000-0000-0000-0000-0000000000a9',current_date);
select pg_temp.check(exists(select 1 from public.seasons where team_id='10000000-0000-0000-0000-0000000000a9' and club_season_id is not null),
  'neue Mannschaft im überführten Verein: Saison beim ersten Termin angelegt');
delete from public.teams where id='10000000-0000-0000-0000-0000000000a9';
select pg_temp.check(not exists(select 1 from public.seasons where team_id='10000000-0000-0000-0000-0000000000a9'),
  'Mannschaft löschen nimmt ihre Saisons mit (Schutz greift nicht bei Löschweitergabe)');

-- K. Rechte und search_path ---------------------------------------------------------------------------
select pg_temp.check(not has_function_privilege('authenticated','public.e04_club_is_migrated(uuid)','execute')
  and not has_function_privilege('authenticated','public.e04_ensure_team_season(uuid,uuid)','execute')
  and not has_function_privilege('authenticated','public.e04_event_season_guard()','execute')
  and not has_function_privilege('authenticated','public.e04_seasons_migrated_guard()','execute')
  and not has_function_privilege('authenticated','public.e04_club_calendar_data(uuid)','execute')
  and has_function_privilege('authenticated','public.e04_team_season_calendar(uuid)','execute')
  and has_function_privilege('authenticated','public.e04_club_season_calendar(uuid)','execute')
  and not has_function_privilege('anon','public.e04_club_season_calendar(uuid)','execute')
  and has_function_privilege('authenticated','public.admin_update_team_details(uuid,text,integer,text,text,text)','execute')
  and not has_table_privilege('authenticated','public.club_season_migration','insert'),
  'Rechte: interne Funktionen nicht für Nutzer; Kalender nur für Angemeldete; Formular-Rechte unverändert');
select pg_temp.check((select count(*) from pg_proc p join pg_namespace n on n.oid=p.pronamespace
  where n.nspname='public' and (p.proname like 'e04\_%' or p.proname in ('admin_create_team','admin_update_team_details')) and p.prosecdef
    and not exists(select 1 from unnest(p.proconfig) c where c like 'search_path=%'))=0,
  'alle SECURITY-DEFINER-Funktionen mit festem search_path');
