\set ON_ERROR_STOP on
-- E04 Paket 5c: Prüfungen auf dem Endstand der 5a-Prüfungen (Verein P). Keine echten Daten.
create or replace function pg_temp.check(cond boolean, msg text) returns void language plpgsql as $$
begin if cond is not true then raise exception 'FEHLER: %', msg; end if; raise notice 'OK: %', msg; end $$;
create or replace function pg_temp.expect_error(p_sql text, p_state text, msg text) returns void language plpgsql as $$
begin
  begin execute p_sql;
  exception when others then
    if sqlstate = p_state then raise notice 'OK: % (%: %)', msg, sqlstate, sqlerrm; return; end if;
    raise exception 'FEHLER: % – falscher Fehler % (%)', msg, sqlstate, sqlerrm;
  end;
  raise exception 'FEHLER: % – wurde nicht abgelehnt', msg;
end $$;
create function pg_temp.heute() returns date language sql as $$ select (now() at time zone 'Europe/Berlin')::date $$;
create function pg_temp.z() returns jsonb language sql as $$ select e21_private.retention_run_e04_plan() $$;
create function pg_temp.live(e jsonb) returns jsonb language sql as $$ select e21_private.retention_run_e04_plan(true, e) $$;
create function pg_temp.n(p int, l int) returns jsonb language sql as $$ select jsonb_build_object('geplante_wechsel_3m',p,'sammelwechsel_protokoll_12m',l) $$;

select pg_temp.check((select count(*)=0 from unnest(array['anon','authenticated','service_role']) r where has_function_privilege(r,'e21_private.retention_run_e04_plan(boolean,jsonb)','execute')
  or has_table_privilege(r,'e21_private.e04_plan_log_deleting','select,insert') or has_table_privilege(r,'e21_private.e04_executed_seasons','select,insert')),'Niemand außer dem System darf zählen, löschen oder die Hilfstabellen nutzen');
select pg_temp.check(pg_temp.z()=pg_temp.n(0,0),'Frische Planung und frisches Protokoll sind nicht fällig');

-- Eigener Verein T: Saison Z ohne Mannschaftssaison (Grenzfall fürs Löschen), Saison A mit Planung
insert into public.clubs values ('c0000000-0000-0000-0000-0000000000c5','Verein T');
insert into public.teams(id,name,club_id) values ('10000000-0000-0000-0000-000000000c51','T1','c0000000-0000-0000-0000-0000000000c5'),('10000000-0000-0000-0000-000000000c52','T2','c0000000-0000-0000-0000-0000000000c5');
insert into auth.users(id) values ('00000000-0000-0000-0000-000000000c53');
insert into public.club_members values ('00000000-0000-0000-0000-000000000c53','c0000000-0000-0000-0000-0000000000c5');
insert into public.club_member_roles values ('00000000-0000-0000-0000-000000000c53','club_admin');
insert into public.club_seasons(id,club_id,name,start_date,end_date) values
  ('70000000-0000-0000-0000-000000000c51','c0000000-0000-0000-0000-0000000000c5','A',pg_temp.heute()-400,(pg_temp.heute()-interval '3 months')::date-10),
  ('70000000-0000-0000-0000-000000000c52','c0000000-0000-0000-0000-0000000000c5','Z',pg_temp.heute()-900,pg_temp.heute()-500);
insert into public.players(id,team_id,name,created_at) values ('20000000-0000-0000-0000-000000000c51','10000000-0000-0000-0000-000000000c51','T-eins',now()-interval '500 days'),('20000000-0000-0000-0000-000000000c52','10000000-0000-0000-0000-000000000c51','T-zwei',now()-interval '500 days');
insert into public.e04_season_plan_entries(club_season_id,player_id,to_team_id) select '70000000-0000-0000-0000-000000000c51',id,'10000000-0000-0000-0000-000000000c52' from public.players where name in ('T-eins','T-zwei');
create function pg_temp.prot(p_at timestamptz) returns uuid language sql as $$
  insert into public.e04_season_plan_log(club_id,club_season_id,club_season_name,executed_at,executed_by,batch_id,fingerprint,player_count,moves)
  values ('c0000000-0000-0000-0000-0000000000c5','70000000-0000-0000-0000-000000000c52','Z',p_at,'00000000-0000-0000-0000-000000000c53',gen_random_uuid(),'x',1,
   '[{"from_team_id":"10000000-0000-0000-0000-000000000c51","from_team_name":"T1","to_team_id":"10000000-0000-0000-0000-000000000c52","to_team_name":"T2","count":1}]') returning id $$;

-- Grenzen auf den Tag genau
update public.club_seasons set end_date=pg_temp.heute() where name='A' and club_id='c0000000-0000-0000-0000-0000000000c5';
select pg_temp.check(pg_temp.z()=pg_temp.n(0,0),'Planung: am Tag des Saisonendes nicht fällig');
begin; update public.club_seasons set end_date=d from (select max(g)::date d from generate_series(pg_temp.heute()-100,pg_temp.heute(),interval '1 day') g where (g+interval '3 months')::date=pg_temp.heute()) x where name='A' and club_id='c0000000-0000-0000-0000-0000000000c5' and d is not null;
select pg_temp.check(pg_temp.z()=pg_temp.n(0,0),'Planung: genau 3 Monate nach Saisonende noch nicht fällig'); rollback;
update public.club_seasons set end_date=(select max(g)::date from generate_series(pg_temp.heute()-100,pg_temp.heute(),interval '1 day') g where (g+interval '3 months')::date<pg_temp.heute()) where name='A' and club_id='c0000000-0000-0000-0000-0000000000c5';
select pg_temp.check(pg_temp.z()=pg_temp.n(2,0),'Planung: am Tag danach fällig, obwohl die Saison nie abgeschlossen wurde');
begin; select pg_temp.prot((pg_temp.heute()-interval '12 months')::date::timestamp at time zone 'Europe/Berlin');
select pg_temp.check(pg_temp.z()=pg_temp.n(2,0),'Protokoll: genau 12 Monate nach der Ausführung noch nicht fällig'); rollback;
select pg_temp.prot(((pg_temp.heute()-interval '12 months')::date-1)::timestamp at time zone 'Europe/Berlin' + interval '22 hours') as l1 \gset
select pg_temp.check(pg_temp.z()=pg_temp.n(2,1),'Protokoll: am Tag danach fällig');

-- Löschsperren (D07 Zusatzregel 5)
begin; insert into e21_private.legal_holds(scope_type,scope_id,reason) values ('player','20000000-0000-0000-0000-000000000c51','Test');
select pg_temp.check(pg_temp.z()=pg_temp.n(1,1),'Löschsperre Spieler schützt seinen Planungseintrag'); rollback;
begin; insert into e21_private.legal_holds(scope_type,scope_id,reason) values ('team','10000000-0000-0000-0000-000000000c51','Test');
select pg_temp.check(pg_temp.z()=pg_temp.n(0,0),'Löschsperre abgebende Mannschaft schützt Planung und Protokoll'); rollback;
begin; insert into e21_private.legal_holds(scope_type,scope_id,reason) values ('team','10000000-0000-0000-0000-000000000c52','Test');
select pg_temp.check(pg_temp.z()=pg_temp.n(0,0),'Löschsperre Zielmannschaft schützt Planung und Protokoll'); rollback;
begin; insert into e21_private.legal_holds(scope_type,scope_id,reason) values ('user','00000000-0000-0000-0000-000000000c53','Test');
select pg_temp.check(pg_temp.z()=pg_temp.n(2,0),'Löschsperre Konto schützt das Protokoll'); rollback;

-- Echter Lauf nur mit den freigegebenen Zahlen
select pg_temp.prot(now()-interval '100 days') as l2 \gset
select pg_temp.expect_error('select pg_temp.live(null)','P0001','Löschen ohne freigegebene Zahlen abgelehnt');
select pg_temp.expect_error('select pg_temp.live(pg_temp.n(1,1))','P0001','Löschen mit abweichenden Zahlen abgelehnt');
select pg_temp.check((select count(*)=2 from public.e04_season_plan_entries where club_season_id='70000000-0000-0000-0000-000000000c51'),'Nach der Ablehnung ist alles noch da');
select pg_temp.expect_error(format('delete from public.e04_season_plan_log where id=%L',:'l1'),'55000','Protokoll bleibt außerhalb des Laufs unlöschbar');
select count(*) as fremd from public.e04_season_plan_log where club_id<>'c0000000-0000-0000-0000-0000000000c5' \gset
select pg_temp.check(pg_temp.live(pg_temp.n(2,1))=pg_temp.n(2,1),'Echter Lauf löscht genau die freigegebenen Mengen');
select pg_temp.check((select count(*)=0 from public.e04_season_plan_entries where club_season_id='70000000-0000-0000-0000-000000000c51') and not exists(select 1 from public.e04_season_plan_log where id=:'l1')
  and exists(select 1 from public.e04_season_plan_log where id=:'l2') and (select count(*)=:fremd from public.e04_season_plan_log where club_id<>'c0000000-0000-0000-0000-0000000000c5')
  and (select count(*)=2 from public.players where team_id='10000000-0000-0000-0000-000000000c51' and active),'Nur Fälliges ist weg; jüngeres Protokoll, andere Vereine und Kader unverändert');
select pg_temp.check((select count(*)=0 from e21_private.e04_plan_log_deleting) and pg_temp.z()=pg_temp.n(0,0),'Ausnahmeliste wieder leer, nichts mehr fällig');
select pg_temp.expect_error(format('delete from public.e04_season_plan_log where id=%L',:'l2'),'55000','Schreibschutz gilt nach dem Lauf weiter');

-- Saison Z hatte Ausführungen: bleibt auch ohne Protokoll unlöschbar
begin; insert into e21_private.e04_plan_log_deleting values (txid_current(),:'l2'); delete from public.e04_season_plan_log where id=:'l2';
select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000c53',true); set local role authenticated;
select pg_temp.expect_error($$select public.e04_delete_club_season('70000000-0000-0000-0000-000000000c52')$$,'EA410','Saison mit gelöschtem Protokoll bleibt unlöschbar');
select public.e04_delete_club_season('70000000-0000-0000-0000-000000000c51');
reset role; select pg_temp.check(not exists(select 1 from public.club_seasons where id='70000000-0000-0000-0000-000000000c51'),'Saison ohne Ausführung ist nach dem Lauf wieder löschbar'); rollback;
