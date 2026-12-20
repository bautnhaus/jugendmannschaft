\set ON_ERROR_STOP on
-- E04 Paket 1a: Prüfungen nach der Migration (Konzept Abschnitt 12)
create or replace function pg_temp.check(cond boolean, msg text) returns void language plpgsql as $$
begin if cond is not true then raise exception 'FEHLER: %', msg; end if; raise notice 'OK: %', msg; end $$;
-- Erwartet, dass p_sql mit SQLSTATE p_state scheitert.
-- Optional p_like: der Fehlertext muss dieses Muster enthalten (verhindert „richtiger Code, falscher Grund“).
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
grant execute on function pg_temp.check(boolean,text), pg_temp.expect_error(text,text,text,text) to authenticated, anon;

-- Feste Kennungen
\set A   '''c0000000-0000-0000-0000-00000000000a'''
\set B   '''c0000000-0000-0000-0000-00000000000b'''

-- A. Zustand direkt nach der Migration ----------------------------------------------
select pg_temp.check((select count(*) from public.club_seasons)=0, 'nach Migration: keine Vereinssaison');
select pg_temp.check(not exists(select 1 from public.seasons where club_season_id is not null), 'nach Migration: kein Verweis gesetzt');
select pg_temp.check(not exists(
  select 1 from public.test_seasons_before b full join public.seasons s on s.id=b.id
  where s.id is null or b.id is null
     or (s.team_id,s.name,s.start_date,s.end_date,s.is_active,s.created_at,s.updated_at)
        is distinct from (b.team_id,b.name,b.start_date,b.end_date,b.is_active,b.created_at,b.updated_at)),
  'nach Migration: alle bestehenden Saisons unverändert');

-- B. Regeln der Vereinssaison (als Systemkonto, Schreibwege kommen in Paket 3) -----------
insert into public.club_seasons(id,club_id,name,start_date,end_date) values
  ('60000000-0000-0000-0000-0000000000a1',:A,'2026/2027','2026-07-01','2027-06-30'),
  ('60000000-0000-0000-0000-0000000000a2',:A,'2027/2028','2027-07-01','2028-06-30'),
  ('60000000-0000-0000-0000-0000000000a3',:A,'2028/2029','2028-08-01','2029-06-30'),
  ('60000000-0000-0000-0000-0000000000b1',:B,'2026/2027','2026-08-01','2027-07-31');
select pg_temp.check((select count(*) from public.club_seasons)=4, 'angrenzende Saisons, Lücke und gleicher Name/Zeitraum in anderem Verein erlaubt');
select pg_temp.expect_error($$insert into public.club_seasons(club_id,name,start_date,end_date) values ('c0000000-0000-0000-0000-00000000000a','X','2031-07-01','2031-06-30')$$,
  '23514', 'Start nach Ende abgelehnt');
select pg_temp.expect_error($$insert into public.club_seasons(club_id,name,start_date,end_date) values ('c0000000-0000-0000-0000-00000000000a','','2031-07-01','2032-06-30')$$,
  '23514', 'leerer Name abgelehnt');
select pg_temp.expect_error($$insert into public.club_seasons(club_id,name,start_date,end_date) values ('c0000000-0000-0000-0000-00000000000a',' 2031','2031-07-01','2032-06-30')$$,
  '23514', 'Name mit Leerzeichen am Rand abgelehnt');
select pg_temp.expect_error($$insert into public.club_seasons(club_id,name,start_date,end_date) values ('c0000000-0000-0000-0000-00000000000a','2026/2027','2031-07-01','2032-06-30')$$,
  '23505', 'doppelter Name im Verein abgelehnt');
select pg_temp.expect_error($$insert into public.club_seasons(club_id,name,start_date,end_date) values ('c0000000-0000-0000-0000-00000000000a','2028/2029 b','2028-06-30','2028-07-15')$$,
  '23P01', 'Überschneidung am letzten Tag (Ende = Start) abgelehnt');
select pg_temp.expect_error($$insert into public.club_seasons(club_id,name,start_date,end_date) values ('c0000000-0000-0000-0000-00000000000a','Teil','2027-01-01','2027-03-31')$$,
  '23P01', 'Saison innerhalb einer anderen abgelehnt');
select pg_temp.expect_error($$insert into public.club_seasons(club_id,name,start_date,end_date) values ('c0000000-0000-0000-0000-00000000000a','Groß','2020-01-01','2035-12-31')$$,
  '23P01', 'Saison um andere herum abgelehnt');
select pg_temp.expect_error($$update public.club_seasons set end_date='2027-07-01' where id='60000000-0000-0000-0000-0000000000a1'$$,
  '23P01', 'Änderung, die eine Überschneidung erzeugt, abgelehnt');
select pg_temp.expect_error($$update public.club_seasons set club_id='c0000000-0000-0000-0000-00000000000b' where id='60000000-0000-0000-0000-0000000000a3'$$,
  '23514', 'Verein einer Saison unveränderlich', 'Verein einer Saison');
insert into public.club_seasons(club_id,name,start_date,end_date) values (:A,'Sommer 2028','2028-07-01','2028-07-31');
delete from public.club_seasons where name='Sommer 2028';
select pg_temp.check(true, 'Lücke kann gefüllt und unverknüpfte Saison gelöscht werden');

-- C. Verknüpfen von Mannschaftssaisons ------------------------------------------------
select pg_temp.expect_error($$update public.seasons set club_season_id='60000000-0000-0000-0000-0000000000a1' where id='50000000-0000-0000-0000-0000000000a1'$$,
  '42501', 'Verknüpfen ohne Systemweg abgelehnt (auch als Systemkonto)', 'Zuordnung zur Vereinssaison');
begin;
insert into public.e04_season_tx(txid) values (txid_current());
update public.seasons set club_season_id='60000000-0000-0000-0000-0000000000a1'
  where id in ('50000000-0000-0000-0000-0000000000a1','50000000-0000-0000-0000-0000000000a2');
delete from public.e04_season_tx where txid = txid_current();
commit;
select pg_temp.check((select count(*) from public.seasons where club_season_id='60000000-0000-0000-0000-0000000000a1'
  and start_date='2026-07-01' and end_date='2027-06-30')=2, 'Verknüpfen im Systemweg; Saison ohne Daten übernimmt Start und Ende');
select pg_temp.check((select name from public.seasons where id='50000000-0000-0000-0000-0000000000a2')='Saison 26/27'
  and (select is_active from public.seasons where id='50000000-0000-0000-0000-0000000000a2'), 'Name und Aktivstatus bleiben beim Verknüpfen');
begin;
insert into public.e04_season_tx(txid) values (txid_current());
select pg_temp.expect_error($$update public.seasons set club_season_id='60000000-0000-0000-0000-0000000000a1' where id='50000000-0000-0000-0000-0000000000b1'$$,
  '23514', 'Mannschaftssaison eines anderen Vereins nicht verknüpfbar', 'selben Verein');
select pg_temp.expect_error($$update public.seasons set club_season_id='60000000-0000-0000-0000-0000000000a1' where id='50000000-0000-0000-0000-0000000000f0'$$,
  '23514', 'Mannschaft ohne Verein nicht verknüpfbar', 'selben Verein');
select pg_temp.expect_error($$update public.seasons set club_season_id='60000000-0000-0000-0000-0000000000a1' where id='50000000-0000-0000-0000-0000000000a0'$$,
  '23505', 'zweite Mannschaftssaison derselben Mannschaft zur selben Vereinssaison abgelehnt');
rollback;

-- D. Mitführung -----------------------------------------------------------------------
update public.club_seasons set start_date='2026-06-15' where id='60000000-0000-0000-0000-0000000000a1';
select pg_temp.check((select count(*) from public.seasons where club_season_id='60000000-0000-0000-0000-0000000000a1' and start_date='2026-06-15')=2,
  'geänderter Start der Vereinssaison wird an alle zugeordneten Mannschaftssaisons weitergegeben');
select pg_temp.expect_error($$update public.seasons set end_date='2027-05-31' where id='50000000-0000-0000-0000-0000000000a2'$$,
  '23514', 'abweichende direkte Datumsänderung einer zugeordneten Saison abgelehnt', 'Vereinssaison geändert');
update public.seasons set name='2026/27 A2', is_active=false where id='50000000-0000-0000-0000-0000000000a2';
update public.seasons set is_active=true where id='50000000-0000-0000-0000-0000000000a2';
select pg_temp.check(true, 'Name und Aktivstatus einer zugeordneten Saison bleiben änderbar (Mannschaftsformular, E05-Abschluss)');
update public.seasons set start_date='2025-08-01' where id='50000000-0000-0000-0000-0000000000a0';
select pg_temp.check((select start_date from public.seasons where id='50000000-0000-0000-0000-0000000000a0')='2025-08-01',
  'nicht zugeordnete Saison: Daten wie heute änderbar');

-- E. Löschen ---------------------------------------------------------------------------
select pg_temp.expect_error($$delete from public.club_seasons where id='60000000-0000-0000-0000-0000000000a1'$$,
  '23503', 'Vereinssaison mit zugeordneten Mannschaftssaisons nicht löschbar');

-- F. Lesen der Vereinssaisons je Rolle ---------------------------------------------------
create or replace function pg_temp.as_user(p uuid) returns void language plpgsql as $$
begin perform set_config('request.jwt.claim.sub', p::text, false); end $$;
grant execute on function pg_temp.as_user(uuid) to authenticated, anon;
set role authenticated;
select pg_temp.as_user('00000000-0000-0000-0000-0000000000a1');
select pg_temp.check((select count(*) from public.club_seasons)=3 and not exists(select 1 from public.club_seasons where club_id<>'c0000000-0000-0000-0000-00000000000a'),
  'Trainer A1 sieht nur die Saisons von Verein A');
select pg_temp.as_user('00000000-0000-0000-0000-0000000000a7');
select pg_temp.check((select count(*) from public.club_seasons)=3, 'Vereinsmitglied A ohne Rolle sieht Verein A');
select pg_temp.as_user('00000000-0000-0000-0000-0000000000a3');
select pg_temp.check((select count(*) from public.club_seasons where club_id='c0000000-0000-0000-0000-00000000000a')=3
  and not exists(select 1 from public.club_seasons where club_id='c0000000-0000-0000-0000-00000000000b'), 'Vereinsadmin A sieht nur Verein A');
select pg_temp.as_user('00000000-0000-0000-0000-0000000000a4');
select pg_temp.check((select count(*) from public.club_seasons)=3, 'Superadmin mit Vereinskontext A sieht Verein A');
select pg_temp.as_user('00000000-0000-0000-0000-0000000000a5');
select pg_temp.check((select count(*) from public.club_seasons)=3, 'Superadmin mit Mannschaftskontext A2 sieht Verein A');
select pg_temp.as_user('00000000-0000-0000-0000-0000000000a6');
select pg_temp.check((select count(*) from public.club_seasons)=0, 'Superadmin ohne Kontext sieht nichts');
select pg_temp.as_user('00000000-0000-0000-0000-0000000000b1');
select pg_temp.check((select count(*) from public.club_seasons)=1 and exists(select 1 from public.club_seasons where club_id='c0000000-0000-0000-0000-00000000000b'),
  'Trainer B1 sieht nur Verein B');

-- G. Schreibschutz für Nutzer ------------------------------------------------------------
select pg_temp.as_user('00000000-0000-0000-0000-0000000000a3');
select pg_temp.expect_error($$insert into public.club_seasons(club_id,name,start_date,end_date) values ('c0000000-0000-0000-0000-00000000000a','2040','2040-07-01','2041-06-30')$$,
  '42501', 'Vereinsadmin kann in Paket 1 keine Vereinssaison anlegen', 'permission denied for table club_seasons');
select pg_temp.expect_error($$update public.club_seasons set name='x'$$, '42501', 'Vereinsadmin kann keine Vereinssaison ändern', 'permission denied for table club_seasons');
select pg_temp.expect_error($$delete from public.club_seasons$$, '42501', 'Vereinsadmin kann keine Vereinssaison löschen', 'permission denied for table club_seasons');
select pg_temp.as_user('00000000-0000-0000-0000-0000000000a2');
select pg_temp.expect_error($$update public.seasons set club_season_id=null where id='50000000-0000-0000-0000-0000000000a1'$$,
  '42501', 'Mannschaftsadmin kann die Zuordnung nicht lösen', 'Zuordnung zur Vereinssaison');
select pg_temp.expect_error($$update public.seasons set club_season_id='60000000-0000-0000-0000-0000000000a2' where id='50000000-0000-0000-0000-0000000000a0'$$,
  '42501', 'Mannschaftsadmin kann nicht selbst zuordnen', 'Zuordnung zur Vereinssaison');
select pg_temp.expect_error($$insert into public.seasons(team_id,name,club_season_id) values ('10000000-0000-0000-0000-0000000000a1','neu','60000000-0000-0000-0000-0000000000a2')$$,
  '42501', 'Mannschaftsadmin kann keine zugeordnete Saison anlegen', 'Zuordnung zur Vereinssaison');
select pg_temp.expect_error($$update public.seasons set end_date='2027-12-31' where id='50000000-0000-0000-0000-0000000000a1'$$,
  '23514', 'Mannschaftsadmin kann Daten einer zugeordneten Saison nicht abweichend ändern', 'Vereinssaison geändert');
select pg_temp.expect_error($$insert into public.e04_season_tx(txid) values (txid_current())$$,
  '42501', 'Nutzer können den Systemweg nicht selbst einschalten', 'permission denied for table e04_season_tx');
select pg_temp.check(public.e04_internal_in_progress() = false, 'Systemweg für Nutzer nicht aktiv');
-- Unverändert: heutige Wege des Mannschaftsadmins
insert into public.seasons(team_id,name) values ('10000000-0000-0000-0000-0000000000a1','Altweg 2030');
update public.seasons set name='Altweg 2030 b', start_date='2030-01-01' where team_id='10000000-0000-0000-0000-0000000000a1' and name='Altweg 2030';
select pg_temp.as_user('00000000-0000-0000-0000-0000000000a1');
insert into public.trainings(team_id,season_id,training_date) values ('10000000-0000-0000-0000-0000000000a1','50000000-0000-0000-0000-0000000000a1','2026-10-01');
insert into public.trainings(team_id,season_id,training_date) values ('10000000-0000-0000-0000-0000000000a1',null,'2026-10-02');
insert into public.matchdays(team_id,season_id,match_date) values ('10000000-0000-0000-0000-0000000000a1','50000000-0000-0000-0000-0000000000a1','2026-10-03');
select pg_temp.check(true, 'Unverändert: Mannschaftsadmin legt Saison wie heute an; Trainer legt Termine mit und ohne Saison an');

-- H. Saison zu Datum --------------------------------------------------------------------
select pg_temp.as_user('00000000-0000-0000-0000-0000000000a1');
select pg_temp.check((select count(*) from public.e04_season_for_date('10000000-0000-0000-0000-0000000000a1','2026-09-01')
  where club_season_id='60000000-0000-0000-0000-0000000000a1' and team_season_id='50000000-0000-0000-0000-0000000000a1' and not is_closed)=1,
  'Datum in Saison: Vereins- und Mannschaftssaison geliefert');
select pg_temp.check((select count(*) from public.e04_season_for_date('10000000-0000-0000-0000-0000000000a1','2026-06-15'))=1
  and (select count(*) from public.e04_season_for_date('10000000-0000-0000-0000-0000000000a1','2027-06-30'))=1
  and (select club_season_id from public.e04_season_for_date('10000000-0000-0000-0000-0000000000a1','2027-07-01'))='60000000-0000-0000-0000-0000000000a2',
  'erster und letzter Tag zählen zur Saison; Folgetag zur nächsten');
select pg_temp.check((select count(*) from public.e04_season_for_date('10000000-0000-0000-0000-0000000000a1','2027-09-01') where team_season_id is null)=1,
  'Vereinssaison ohne Mannschaftssaison: Mannschaftssaison leer');
select pg_temp.check((select count(*) from public.e04_season_for_date('10000000-0000-0000-0000-0000000000a1','2028-07-15'))=0, 'Datum in einer Lücke: keine Saison');
select pg_temp.check((select count(*) from public.e04_season_for_date('10000000-0000-0000-0000-0000000000a1','2020-01-01'))=0, 'Datum vor der ersten Saison: keine Saison');
select pg_temp.check((select count(*) from public.e04_season_for_date('10000000-0000-0000-0000-0000000000a1',null))=0, 'ohne Datum: keine Saison');
select pg_temp.check((select count(*) from public.e04_season_for_date('10000000-0000-0000-0000-0000000000a2','2026-09-01'))=0, 'Trainer A1 erhält für fremde Mannschaft A2 nichts');
select pg_temp.as_user('00000000-0000-0000-0000-0000000000a3');
select pg_temp.check((select count(*) from public.e04_season_for_date('10000000-0000-0000-0000-0000000000a2','2026-09-01'))=1, 'Vereinsadmin A erhält Saison für A2');
select pg_temp.check((select count(*) from public.e04_season_for_date('10000000-0000-0000-0000-0000000000b1','2026-09-01'))=0, 'Vereinsadmin A erhält nichts für Verein B');
select pg_temp.as_user('00000000-0000-0000-0000-0000000000a4');
select pg_temp.check((select count(*) from public.e04_season_for_date('10000000-0000-0000-0000-0000000000a1','2026-09-01'))=1, 'Superadmin mit Vereinskontext erhält Saison');
select pg_temp.as_user('00000000-0000-0000-0000-0000000000a5');
select pg_temp.check((select count(*) from public.e04_season_for_date('10000000-0000-0000-0000-0000000000a2','2026-09-01'))=1
  and (select count(*) from public.e04_season_for_date('10000000-0000-0000-0000-0000000000a1','2026-09-01'))=0,
  'Superadmin mit Mannschaftskontext A2: nur A2');
select pg_temp.as_user('00000000-0000-0000-0000-0000000000a6');
select pg_temp.check((select count(*) from public.e04_season_for_date('10000000-0000-0000-0000-0000000000a1','2026-09-01'))=0, 'Superadmin ohne Kontext erhält nichts');
select pg_temp.as_user('00000000-0000-0000-0000-0000000000b1');
select pg_temp.check((select count(*) from public.e04_season_for_date('10000000-0000-0000-0000-0000000000a1','2026-09-01'))=0, 'Trainer B1 erhält für Verein A nichts');
select pg_temp.check((select count(*) from public.e04_current_season('10000000-0000-0000-0000-0000000000b1'))
  = (select count(*) from public.e04_season_for_date('10000000-0000-0000-0000-0000000000b1',(now() at time zone 'Europe/Berlin')::date)),
  'laufende Saison = Saison zum heutigen Datum (Berliner Zeit)');
reset role;
insert into public.team_member_roles values ('10000000-0000-0000-0000-0000000000f0','00000000-0000-0000-0000-0000000000a1','trainer');
set role authenticated;
select pg_temp.as_user('00000000-0000-0000-0000-0000000000a1');
select pg_temp.check((select count(*) from public.e04_season_for_date('10000000-0000-0000-0000-0000000000f0','2026-09-01'))=0, 'Mannschaft ohne Verein: keine Vereinssaison');
reset role;
select set_config('request.jwt.claim.sub','',false);

set role anon;
select pg_temp.expect_error($$select * from public.club_seasons$$, '42501', 'nicht angemeldet: kein Lesen der Vereinssaisons', 'permission denied for table club_seasons');
select pg_temp.expect_error($$select * from public.e04_season_for_date('10000000-0000-0000-0000-0000000000a1','2026-09-01')$$, '42501', 'nicht angemeldet: keine Lesefunktion', 'permission denied for function e04_season_for_date');
reset role;

-- I. Unverändert: Löschen einer nicht zugeordneten Saison wie heute -------------------------
delete from public.seasons where name='Altweg 2030 b';
select pg_temp.check(not exists(select 1 from public.seasons where name like 'Altweg%'), 'nicht zugeordnete Saison wie heute löschbar');

-- J. Rechte der Hilfsfunktionen ---------------------------------------------------------------
select pg_temp.check(not has_function_privilege('authenticated','public.e04_seasons_guard()','execute')
  and not has_function_privilege('authenticated','public.e04_club_seasons_guard()','execute')
  and not has_function_privilege('authenticated','public.e04_club_seasons_propagate_dates()','execute')
  and not has_function_privilege('anon','public.e04_season_for_date(uuid,date)','execute')
  and not has_function_privilege('anon','public.e04_current_season(uuid)','execute')
  and not has_table_privilege('authenticated','public.e04_season_tx','select')
  and not has_table_privilege('authenticated','public.club_seasons','insert')
  and not has_table_privilege('authenticated','public.club_seasons','update')
  and not has_table_privilege('authenticated','public.club_seasons','delete'),
  'Rechte: Hilfsfunktionen und Schreibrechte nicht für Nutzer');
select pg_temp.check((select count(*) from pg_proc p join pg_namespace n on n.oid=p.pronamespace
  where n.nspname='public' and p.proname like 'e04\_%' and p.prosecdef
    and not exists(select 1 from unnest(p.proconfig) c where c like 'search_path=%'))=0,
  'alle SECURITY-DEFINER-Funktionen mit festem search_path');
