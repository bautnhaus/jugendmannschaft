\set ON_ERROR_STOP on
-- E21 L5c, Teil A: Prüfungen mit echten E05-Tabellen und echtem Saisonabschluss (E04 4a). Lokal.
-- Verein K: „alt“ endete vor 3 Monaten und 1 Tag (abgeschlossen), „neu“ läuft. K1: Mannschaft, K2: Mannschaft mit Sperre.
create or replace function pg_temp.check(cond boolean, msg text) returns void language plpgsql as $$
begin if cond is not true then raise exception 'FEHLER: %', msg; end if; raise notice 'OK: %', msg; end $$;
create or replace function pg_temp.expect_error(p_sql text, msg text, p_like text) returns void language plpgsql as $$
begin
  begin execute p_sql; exception when others then
    if sqlerrm like '%' || p_like || '%' then raise notice 'OK: % (%)', msg, sqlerrm; return; end if;
    raise exception 'FEHLER: % – falscher Fehler %', msg, sqlerrm;
  end;
  raise exception 'FEHLER: % – wurde nicht abgelehnt', msg;
end $$;
grant execute on function pg_temp.check(boolean,text), pg_temp.expect_error(text,text,text) to authenticated, service_role;
create table public.t_ids(k text primary key, id uuid);
create function public.t(text) returns uuid language sql security definer as $$ select id from public.t_ids where k = $1 $$;
create function public.zahlen() returns text language sql security definer as $$
  select concat_ws('/', (select count(*) from public.training_behavior_events), (select count(*) from public.training_behavior_event_audit),
    (select count(*) from public.training_suspensions), (select count(*) from public.training_suspension_audit), (select count(*) from public.training_suspension_exceptions),
    (select count(*) from public.matchday_early_suspension_resets), (select count(*) from public.matchday_early_suspension_reset_audit)) $$;

insert into public.clubs values ('c0000000-0000-0000-0000-00000000c500','Verein K');
insert into public.teams(id,name,club_id,active) values
  ('10000000-0000-0000-0000-00000000c501','K1','c0000000-0000-0000-0000-00000000c500',true),
  ('10000000-0000-0000-0000-00000000c502','K2','c0000000-0000-0000-0000-00000000c500',true);
insert into auth.users(id) values ('00000000-0000-0000-0000-00000000c501'),('00000000-0000-0000-0000-00000000c503');
insert into public.team_member_roles values
  ('10000000-0000-0000-0000-00000000c501','00000000-0000-0000-0000-00000000c501','trainer'),
  ('10000000-0000-0000-0000-00000000c502','00000000-0000-0000-0000-00000000c501','trainer');
insert into public.club_members values ('00000000-0000-0000-0000-00000000c503','c0000000-0000-0000-0000-00000000c500');
insert into public.club_member_roles values ('00000000-0000-0000-0000-00000000c503','club_admin');
insert into public.club_seasons(id,club_id,name,start_date,end_date) values
  ('70000000-0000-0000-0000-00000000c501','c0000000-0000-0000-0000-00000000c500','K alt', current_date-400, ((current_date - 1) - interval '3 months')::date),
  ('70000000-0000-0000-0000-00000000c502','c0000000-0000-0000-0000-00000000c500','K neu', ((current_date - 1) - interval '3 months')::date + 1, current_date+200);
insert into public.players(id,team_id,name) values
  ('20000000-0000-0000-0000-00000000c501','10000000-0000-0000-0000-00000000c501','A'),
  ('20000000-0000-0000-0000-00000000c502','10000000-0000-0000-0000-00000000c501','B'),
  ('20000000-0000-0000-0000-00000000c503','10000000-0000-0000-0000-00000000c501','C'),
  ('20000000-0000-0000-0000-00000000c504','10000000-0000-0000-0000-00000000c502','D');
insert into public.trainings(id,team_id,training_date,name) values
  ('a0000000-0000-0000-0000-00000000c501','10000000-0000-0000-0000-00000000c501',current_date-200,'alt'),
  ('a0000000-0000-0000-0000-00000000c502','10000000-0000-0000-0000-00000000c502',current_date-200,'alt K2'),
  ('a0000000-0000-0000-0000-00000000c503','10000000-0000-0000-0000-00000000c501',current_date-1,'neu');
insert into public.matchdays(id,team_id,match_date,opponent,status) values
  ('b0000000-0000-0000-0000-00000000c501','10000000-0000-0000-0000-00000000c501',current_date-190,'G','planned'),
  ('b0000000-0000-0000-0000-00000000c502','10000000-0000-0000-0000-00000000c501',current_date+9,'G','planned');
insert into public.attendance select t.id,p.id,true from public.trainings t join public.players p on p.team_id=t.team_id where t.id::text like 'a0000000-0000-0000-0000-00000000c5%';

select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-00000000c501',false);
set role authenticated;
select public.award_training_behavior_event('a0000000-0000-0000-0000-00000000c501','20000000-0000-0000-0000-00000000c501','red_card','r') as a \gset
select public.award_training_behavior_event('a0000000-0000-0000-0000-00000000c501','20000000-0000-0000-0000-00000000c501','positive_star',null) as astern \gset
select public.award_training_behavior_event('a0000000-0000-0000-0000-00000000c501','20000000-0000-0000-0000-00000000c502','red_card','r') as b \gset
select public.award_training_behavior_event('a0000000-0000-0000-0000-00000000c501','20000000-0000-0000-0000-00000000c503','yellow_card','r') as c \gset
select public.award_training_behavior_event('a0000000-0000-0000-0000-00000000c502','20000000-0000-0000-0000-00000000c504','red_card','r') as d \gset
select public.award_training_behavior_event('a0000000-0000-0000-0000-00000000c503','20000000-0000-0000-0000-00000000c501','red_card','r') as neu \gset
reset role;
insert into public.t_ids values ('a',:'a'),('astern',:'astern'),('b',:'b'),('c',:'c'),('d',:'d'),('neu',:'neu');
-- Ausnahme mit Protokoll und vorzeitiger Sperrausgleich mit Protokoll in der alten Saison
insert into public.training_suspension_exceptions(id,suspension_id,team_id,team_name_snapshot,player_id,player_name_snapshot,matchday_id,matchday_date_snapshot,reason)
  select 'ea000000-0000-0000-0000-00000000c501',id,team_id,'K1',player_id,'A','b0000000-0000-0000-0000-00000000c501',current_date-190,'x' from public.training_suspensions where source_event_id=:'a';
insert into public.training_suspension_audit(exception_id,action,new_values,reason) values ('ea000000-0000-0000-0000-00000000c501','exception_granted','{}','x');
insert into public.matchday_early_suspension_resets(id,team_id,team_name_snapshot,season_id,season_name_snapshot,player_id,player_name_snapshot,matchday_id,matchday_date_snapshot,reason)
  select 'ab000000-0000-0000-0000-00000000c501',team_id,'K1',season_id,'K alt','20000000-0000-0000-0000-00000000c503','C',id,match_date,'x' from public.matchdays where id='b0000000-0000-0000-0000-00000000c501';
insert into public.matchday_early_suspension_reset_audit(reset_id,action,new_values,reason) values ('ab000000-0000-0000-0000-00000000c501','created','{}','x');

-- 1. Saison noch nicht abgeschlossen: nichts fällig, aber unklar (K2)
select e21_private.retention_run_l5c() as r \gset
select pg_temp.check((:'r'::jsonb->>'karten_sterne_3m')::int=0 and (:'r'::jsonb->>'unklar_saison_nicht_abgeschlossen')::int=2,'T3 nicht abgeschlossen: nichts fällig, 2 Mannschaftssaisons unklar');
-- echter Abschluss durch den Vereinsadmin
select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-00000000c503',false);
set role authenticated;
select public.e04_close_preview('70000000-0000-0000-0000-00000000c501')->>'fingerprint' as fp \gset
select public.e04_close_club_season('70000000-0000-0000-0000-00000000c501', :'fp');
reset role;
select pg_temp.check(not exists(select 1 from public.training_suspensions where source_event_id=public.t('a') and status='open')
  and exists(select 1 from public.training_suspensions where source_event_id=public.t('neu') and status='open'),'Abschluss: alte Sperre verfallen, neue bleibt offen');

-- 2. Letzter Tag der Frist: noch nicht fällig; einen Tag später fällig
create function public.t_ende(d date) returns void language plpgsql as $$ begin
  set local session_replication_role = replica;
  update public.seasons set end_date=d where club_season_id='70000000-0000-0000-0000-00000000c501';
  set local session_replication_role = origin; end $$;
create function public.t_heute() returns date language sql as $$ select (now() at time zone 'Europe/Berlin')::date $$;
begin;
-- frühestes Ende, dessen Frist heute noch läuft
select public.t_ende((select min(d)::date from generate_series(public.t_heute()-100, public.t_heute()-80, interval '1 day') d where (d + interval '3 months')::date = public.t_heute()));
select pg_temp.check((e21_private.retention_run_l5c()->>'karten_sterne_3m')::int=0,'T1 letzter Tag der Frist: nichts fällig');
rollback;
select e21_private.retention_run_l5c() as r \gset
select pg_temp.check((:'r'::jsonb - array['karten_sterne_protokoll_3m','sperren_protokoll_3m'])='{"karten_sterne_3m":5,"sperren_3m":3,"sperrausnahmen_3m":1,"sperrausgleiche_3m":1,"sperrausgleich_protokoll_3m":2,"unklar_saison_nicht_abgeschlossen":0,"unklar_saison_ohne_ende":1,"unklar_karte_sperre":0}'::jsonb,'T2 Frist um: richtig gezählt '||:'r');
select pg_temp.check((:'r'::jsonb->>'sperren_protokoll_3m')::int=(select count(*) from public.training_suspension_audit a left join public.training_suspension_exceptions x on x.id=a.exception_id
  join public.training_suspensions s on s.id=coalesce(a.suspension_id,x.suspension_id) where s.season_id in (select id from public.seasons where club_season_id='70000000-0000-0000-0000-00000000c501')),'T2 Sperr-Protokoll samt Ausnahme vollständig');
select pg_temp.check((:'r'::jsonb->>'unklar_saison_ohne_ende')::int=1,'T3 Saison ohne Enddatum (Verein B) nur gezählt');

-- 3. Sperren (Zusatzregel 5): Spieler B und Mannschaft K2
insert into e21_private.legal_holds(scope_type,scope_id,reason) values ('player','20000000-0000-0000-0000-00000000c502','Test'),('team','10000000-0000-0000-0000-00000000c502','Test');
select e21_private.retention_run_l5c() as r \gset
select pg_temp.check((:'r'::jsonb->>'karten_sterne_3m')::int=3 and (:'r'::jsonb->>'sperren_3m')::int=1 and (:'r'::jsonb->>'unklar_karte_sperre')::int=0,'T5 Löschsperre für Spieler und Mannschaft wirkt, nicht unklar');

-- 4. Karte und Sperre gehören zusammen: weicht die Saison der Sperre ab, bleibt beides
begin;
set local session_replication_role = replica;
update public.training_suspensions set season_id=(select id from public.seasons where club_season_id='70000000-0000-0000-0000-00000000c502' and team_id='10000000-0000-0000-0000-00000000c501') where source_event_id=public.t('a');
set local session_replication_role = origin;
select e21_private.retention_run_l5c() as x \gset
select pg_temp.check((:'x'::jsonb->>'karten_sterne_3m')::int=2 and (:'x'::jsonb->>'sperren_3m')::int=0 and (:'x'::jsonb->>'unklar_karte_sperre')::int=1,'Unpassende Verknüpfung: beides bleibt und wird gemeldet');
rollback;

-- 5. Abbruch bei abweichenden Zahlen, ohne Zahlen, ohne Rechte
select public.zahlen() as vor \gset
select pg_temp.expect_error('select e21_private.retention_run_l5c(true)','T4 ohne freigegebene Zahlen','Es wurde nichts gelöscht');
select pg_temp.expect_error(format('select e21_private.retention_run_l5c(true, %L)', :'r'::jsonb||'{"karten_sterne_3m":4}'),'T4 abweichende Zahl','Es wurde nichts gelöscht');
select pg_temp.expect_error('select e21_private.retention_run_l5c(null)','p_live leer','p_live fehlt');
select pg_temp.check(public.zahlen()=:'vor' and not exists(select 1 from e21_private.deleted_records),'T4 nach Abbruch alles unverändert');
set role authenticated;
select pg_temp.expect_error('select e21_private.retention_run_l5c()','T8 angemeldete Person darf nicht aufrufen','permission denied');
reset role; set role service_role;
select pg_temp.expect_error('select e21_private.retention_run_l5c()','T8 service_role darf nicht aufrufen','permission denied');
reset role;
-- 6. Protokolle sind weiter geschützt, auch für das System
select pg_temp.expect_error('delete from public.training_behavior_event_audit','T8 Karten-Protokoll: Löschen verboten','append-only');
select pg_temp.expect_error('delete from public.training_suspension_audit','T8 Sperr-Protokoll: Löschen verboten','append-only');
select pg_temp.expect_error('delete from public.matchday_early_suspension_reset_audit','T8 Ausgleich-Protokoll: Löschen verboten','append-only');
select pg_temp.expect_error('update public.training_suspension_audit set reason=''y''','T8 Ändern verboten','append-only');
insert into e21_private.l5c_deleting select txid_current()-1,'training_behavior_event_audit',id from public.training_behavior_event_audit;
select pg_temp.expect_error('delete from public.training_behavior_event_audit','T8 Ausnahme gilt nur in derselben Transaktion','append-only');
delete from e21_private.l5c_deleting;

-- 7. Spieler inzwischen gewechselt bzw. gelöscht: Einträge der alten Saison zählen weiter
begin;
set local session_replication_role = replica;
update public.players set team_id='10000000-0000-0000-0000-00000000c502' where id='20000000-0000-0000-0000-00000000c501';
update public.training_behavior_events set player_id=null where id=public.t('c');
set local session_replication_role = origin;
select pg_temp.check((e21_private.retention_run_l5c()->>'karten_sterne_3m')::int=3,'T7 gewechselter und gelöschter Spieler werden erfasst');
rollback;

-- 8. Echter Lauf
create temp table ev as select * from public.training_behavior_events; create temp table su as select * from public.training_suspensions;
create temp table ea as select * from public.training_behavior_event_audit; create temp table sa as select * from public.training_suspension_audit;
create temp table xa as select * from public.training_suspension_exceptions; create temp table ra as select * from public.matchday_early_suspension_resets;
create temp table rz as select * from public.matchday_early_suspension_reset_audit;
select md5(string_agg(x::text,'|' order by x.id)) as sai from public.seasons x \gset
select md5(string_agg(x::text,'|' order by x.id)) as tra from public.trainings x \gset
select (select count(*) from public.team_season_closure_audit)||'/'||(select count(*) from public.e04_club_season_closure_log)||'/'||(select count(*) from public.matchdays)||'/'||(select count(*) from public.players) as rest \gset
select e21_private.retention_run_l5c(true, :'r'::jsonb) as live \gset
select pg_temp.check(:'live'::jsonb=:'r'::jsonb,'T2 echter Lauf löscht genau die freigegebenen Mengen');
select pg_temp.check(not exists(select 1 from public.training_behavior_events where id in (public.t('a'),public.t('astern'),public.t('c')))
  and not exists(select 1 from public.matchday_early_suspension_resets where id='ab000000-0000-0000-0000-00000000c501')
  and not exists(select 1 from public.training_suspension_exceptions where id='ea000000-0000-0000-0000-00000000c501'),'T2 fällige Einträge sind weg');
select pg_temp.check((select count(*) from public.training_behavior_events)=(select count(*)-3 from ev) and (select count(*) from public.training_suspensions)=(select count(*)-1 from su)
  and not exists(select id from public.training_behavior_events n except select id from ev)
  and (select bool_and(n::text=o::text) from public.training_behavior_events n join ev o using(id))
  and (select bool_and(n::text=o::text) from public.training_suspensions n join su o using(id))
  and (select count(*) from public.training_behavior_event_audit)=(select count(*)-(:'r'::jsonb->>'karten_sterne_protokoll_3m')::int from ea)
  and (select count(*) from public.training_suspension_audit)=(select count(*)-(:'r'::jsonb->>'sperren_protokoll_3m')::int from sa),'T5/T6 alles andere unverändert (laufende Saison, Löschsperren, Verein B)');
select pg_temp.check(exists(select 1 from public.training_suspensions where source_event_id=public.t('neu') and status='open' and intended_matchday_id='b0000000-0000-0000-0000-00000000c502'),'T6 offene Sperre der laufenden Saison behält ihren Spieltag');
select pg_temp.check(exists(select 1 from public.training_suspensions where source_event_id=public.t('b')) and exists(select 1 from public.training_behavior_event_audit where event_id=public.t('d')),'T5 gesperrte Einträge samt Sperre und Protokoll erhalten');
select pg_temp.check((select md5(string_agg(x::text,'|' order by x.id)) from public.seasons x)=:'sai' and (select md5(string_agg(x::text,'|' order by x.id)) from public.trainings x)=:'tra'
  and (select count(*) from public.team_season_closure_audit)||'/'||(select count(*) from public.e04_club_season_closure_log)||'/'||(select count(*) from public.matchdays)||'/'||(select count(*) from public.players)=:'rest','K3 Saisons, Trainings, Spieltage, Spieler und Abschluss-Protokolle unverändert');
select pg_temp.check((select count(*) from e21_private.deleted_records)=(select sum(value::int) from jsonb_each_text(:'r'::jsonb) where key not like 'unklar%') and not exists(select 1 from e21_private.l5c_deleting),'Kennungen gemerkt, Ausnahmeliste wieder leer');
select pg_temp.check((select counts->>'paket'='L5c' and counts::text not like '%Test%' from e21_private.retention_runs where mode='live'),'Protokollzeile „live“ nur mit Anzahlen');
-- 9. Keine Rückkehr (L3) für alle Tabellen
select pg_temp.expect_error('insert into public.training_behavior_events select * from ev where id=public.t(''a'')','T9 Karte kommt nicht zurück','E21_RECORD_DELETED');
select pg_temp.expect_error('insert into public.training_suspensions select * from su where source_event_id=public.t(''a'')','T9 Sperre kommt nicht zurück','E21_RECORD_DELETED');
select pg_temp.expect_error('insert into public.training_suspension_exceptions select * from xa where id=''ea000000-0000-0000-0000-00000000c501''','T9 Ausnahme kommt nicht zurück','E21_RECORD_DELETED');
select pg_temp.expect_error('insert into public.matchday_early_suspension_resets select * from ra where id=''ab000000-0000-0000-0000-00000000c501''','T9 Ausgleich kommt nicht zurück','E21_RECORD_DELETED');
select pg_temp.expect_error('insert into public.training_behavior_event_audit select * from ea where event_id=public.t(''a'')','T9 Karten-Protokoll kommt nicht zurück','E21_RECORD_DELETED');
select pg_temp.expect_error('insert into public.training_suspension_audit select * from sa where exception_id=''ea000000-0000-0000-0000-00000000c501''','T9 Sperr-Protokoll kommt nicht zurück','E21_RECORD_DELETED');
select pg_temp.expect_error('insert into public.matchday_early_suspension_reset_audit select * from rz where reset_id=''ab000000-0000-0000-0000-00000000c501''','T9 Ausgleich-Protokoll kommt nicht zurück','E21_RECORD_DELETED');
-- 10. Laufende Saison funktioniert weiter; zweiter Lauf findet nichts
select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-00000000c501',false);
set role authenticated;
select count(public.award_training_behavior_event('a0000000-0000-0000-0000-00000000c503','20000000-0000-0000-0000-00000000c503','yellow_card','x'));
reset role;
select pg_temp.check(not exists(select 1 from public.training_suspensions where player_id='20000000-0000-0000-0000-00000000c503'),'T6 neue Karte in der laufenden Saison funktioniert, keine Sperre');
select pg_temp.check((select sum(value::int) from jsonb_each_text(e21_private.retention_run_l5c()) where key not like 'unklar%')=0,'Zweiter Trockenlauf: nichts mehr fällig');
-- 11. Aufgehobene Löschsperre: danach fällig und löschbar
update e21_private.legal_holds set released_at=now();
select e21_private.retention_run_l5c() as r \gset
select pg_temp.check((:'r'::jsonb->>'karten_sterne_3m')::int=2 and (:'r'::jsonb->>'sperren_3m')::int=2,'Löschsperre aufgehoben: Rest ist fällig');
select e21_private.retention_run_l5c(true, :'r'::jsonb);
select pg_temp.check(not exists(select 1 from public.training_behavior_events where id in (public.t('b'),public.t('d'))),'Rest gelöscht');
