\set ON_ERROR_STOP on
-- E04 Paket 5a: Prüfungen nach der Migration. Lokal, keine Verbindung zu DEV oder PROD.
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
-- Kurzschreibweisen: s(1) = Spieler S01 usw., t('F1') = Mannschaft, u('va') = Anmelden
create function public.s(variadic n int[]) returns uuid[] language sql immutable as $$ select array_agg(('20000000-0000-0000-0000-0000000005'||lpad(x::text,2,'0'))::uuid) from unnest(n) x $$;
create function public.t(n text) returns uuid language sql stable security definer as $$ select id from public.teams where name=n and club_id='c0000000-0000-0000-0000-000000000050' $$;
create function public.u(n text) returns void language sql as $$ select set_config('request.jwt.claim.sub', case n when 'tr' then '00000000-0000-0000-0000-000000000501' when 'ma' then '00000000-0000-0000-0000-000000000502'
  when 'va' then '00000000-0000-0000-0000-000000000503' when 'te' then '00000000-0000-0000-0000-000000000504' when 'sa' then '00000000-0000-0000-0000-000000000509'
  when 's0' then '00000000-0000-0000-0000-0000000000a6' when 'vq' then '00000000-0000-0000-0000-000000000603' else '' end, false) $$;
create function public.neu() returns uuid language sql immutable as $$ select '70000000-0000-0000-0000-000000000502'::uuid $$;
create function public.fern() returns uuid language sql immutable as $$ select '70000000-0000-0000-0000-000000000503'::uuid $$;
create function public.fp() returns text language sql as $$ select public.e04_plan_preview(public.neu())->>'fingerprint' $$;
create function public.codes(uuid default public.neu()) returns text language sql as $$
  select coalesce(string_agg(split_part(e->>'player_name',' ',1)||':'||coalesce(e->>'code','ok'), ',' order by e->>'player_name'),'') from jsonb_array_elements(public.e04_plan_get($1)->'entries') e $$;
-- Zustand der Kader und Protokolle (für „nichts geändert“)
create function public.test_state() returns text language sql security definer as $$
  select md5(concat((select string_agg(x::text,'|' order by x.id) from public.players x),(select string_agg(x::text,'|' order by x.id) from public.player_team_memberships x),
    (select string_agg(x::text,'|' order by x.id) from public.player_team_transfers x),(select string_agg(x::text,'|' order by training_id,player_id) from public.training_responses x),
    (select string_agg(x::text,'|' order by x.club_season_id,x.player_id) from public.e04_season_plan_entries x),(select count(*) from public.e04_season_plan_log),(select count(*) from public.test_e22_log),(select count(*) from public.e24_transfer_tx))) $$;
create function public.test_active(n text) returns int language sql security definer as $$ select count(*)::int from public.players where team_id=public.t(n) and active $$;

-- A. Rechte (AK-02) ------------------------------------------------------------------------
set role authenticated;
do $$ declare w text; f text; begin
  foreach w in array array['tr','ma','vq','s0','niemand'] loop
    perform public.u(w);
    foreach f in array array['e04_plan_get(public.neu())','e04_plan_preview(public.neu())','e04_plan_set(public.neu(),public.s(1),public.t(''E1''))',
                             'e04_plan_remove(public.neu(),public.s(1))','e04_plan_execute(public.neu(),''x'')'] loop
      begin execute 'select public.'||f; raise exception 'FEHLER: % durfte %', w, f; exception when insufficient_privilege then null; end;
    end loop;
  end loop; end $$;
select pg_temp.check(true,'AK-02: Trainer, Mannschaftsadmin, fremder Vereinsadmin, Superadmin ohne Kontext und nicht angemeldet dürfen weder planen noch ausführen');
select pg_temp.expect_error('select * from public.e04_season_plan_entries','42501','Planung nicht direkt lesbar');
select pg_temp.expect_error('select * from public.e04_season_plan_log','42501','Protokoll nicht direkt lesbar');
select pg_temp.expect_error($$select public.e24_transfer_players_in_batch(public.s(1),public.t('E1'),gen_random_uuid())$$,'42501','Interne Wechselfunktion nicht aufrufbar');
select public.u('sa');
select pg_temp.check(public.e04_plan_set(public.neu(),public.s(1),public.t('E1'))=1 and public.e04_plan_remove(public.neu(),public.s(1))=1,'Superadmin im Vereinskontext darf planen');

-- B. Planen (R-14, T-28) ---------------------------------------------------------------------
select public.u('va');
select public.test_state() as vorher \gset
select pg_temp.expect_error($$select public.e04_plan_set('70000000-0000-0000-0000-000000000501',public.s(1),public.t('E1'))$$,'EA419','T-28: beendete Saison nicht planbar');
select pg_temp.expect_error($$select public.e04_plan_set('70000000-0000-0000-0000-000000000504',public.s(1),public.t('E1'))$$,'EA419','T-28: übernächste Saison nicht planbar');
select pg_temp.expect_error($$select public.e04_plan_set(public.neu(),public.s(1),public.t('Alt'))$$,'EA421','Stillgelegte Zielmannschaft abgelehnt');
select pg_temp.expect_error($$select public.e04_plan_set(public.neu(),public.s(1),'10000000-0000-0000-0000-000000000601')$$,'EA421','Zielmannschaft eines anderen Vereins abgelehnt');
select pg_temp.expect_error($$select public.e04_plan_set(public.neu(),public.s(1,2),public.t('F1'))$$,'EA420','Eigene Mannschaft als Ziel abgelehnt');
select pg_temp.expect_error($$select public.e04_plan_set(public.neu(),array['20000000-0000-0000-0000-000000000601']::uuid[],public.t('E1'))$$,'EA420','Spieler eines anderen Vereins abgelehnt');
select pg_temp.expect_error($$select public.e04_plan_set(public.neu(),array[]::uuid[],public.t('E1'))$$,'22023','Leere Auswahl abgelehnt');
select pg_temp.expect_error($$select public.e04_plan_execute(public.neu(),'x')$$,'EA424','Nichts geplant: keine Ausführung');
select pg_temp.check(public.test_state()=:'vorher','Abgelehntes Planen ändert nichts');
select public.e04_plan_set(public.neu(),public.s(1,2,3,4),public.t('E1'));
select public.e04_plan_set(public.neu(),public.s(5),public.t('E2'));
select public.e04_plan_set(public.neu(),public.s(11,12,13),public.t('E1'));
select public.e04_plan_set(public.neu(),public.s(14),public.t('E1'));
select public.e04_plan_set(public.neu(),public.s(14),public.t('E2'));
select public.e04_plan_set(public.neu(),public.s(6),public.t('E2'));
select pg_temp.check((select count(*)=10 from jsonb_array_elements(public.e04_plan_get(public.neu())->'entries')) and (select e->>'to_team_name'='E2' from jsonb_array_elements(public.e04_plan_get(public.neu())->'entries') e where e->>'player_name'='S14 Test'),'Umplanen ersetzt den Eintrag');
select pg_temp.check(public.e04_plan_remove(public.neu(),public.s(6))=1 and public.test_active('F1')=6 and public.test_active('E1')=0,'Planen und Entfernen ändern keinen Kader');
select public.e04_plan_set(public.fern(),public.s(6),public.t('E1'));
select pg_temp.check(public.codes(public.fern())='S06:ok' and public.e04_plan_remove(public.fern(),public.s(6))=1,'T-28: nächste Saison planbar');

-- C. Sicht der Trainer und Mannschaftsadmins (T-29, T-34) ----------------------------------------------
select public.u('tr');
select pg_temp.check((select jsonb_array_length(x)=1 and jsonb_array_length(x->0->'leaving')=5 and jsonb_array_length(x->0->'joining')=0
  and x->0->'leaving'->0 = '{"player_name":"S01 Test","team_name":"E1"}'::jsonb from public.e04_plan_team(public.t('F1')) x),'T-29: Trainer F1 sieht nur Name und Ziel der eigenen Abgänge');
select pg_temp.expect_error($$select public.e04_plan_team(public.t('F2'))$$,'42501','T-29: Trainer F1 sieht F2 nicht');
select public.u('te');
select pg_temp.check((select jsonb_array_length(x->0->'joining')=7 and jsonb_array_length(x->0->'leaving')=0 from public.e04_plan_team(public.t('E1')) x),'T-29: Trainer E1 sieht die Zugänge');
select public.u('niemand');
select pg_temp.expect_error($$select public.e04_plan_team(public.t('E1'))$$,'42501','T-29: ohne Anmeldung nichts');

-- D. Hinweise und Abschluss-Vorschau (R-10, AK-08, R-21) --------------------------------------------------
select public.u('va');
select pg_temp.check((select h->>'count'='9' and h->>'blocked'='0' from jsonb_array_elements(public.e04_club_season_hints('c0000000-0000-0000-0000-000000000050')) h where h->>'code'='planned_transfers_due'),'R-21: Hinweis „9 geplante Wechsel stehen aus“');
select public.e04_close_preview('70000000-0000-0000-0000-000000000501') as cp \gset
select pg_temp.check((select x->>'count'='5' from jsonb_array_elements(:'cp'::jsonb->'planned_transfers') x where (x->>'team_id')::uuid=public.t('F1')) and :'cp'::jsonb->>'expiring_plan_entries'='0','AK-08: Abschluss-Vorschau nennt geplante Wechsel je Mannschaft');
select pg_temp.check(public.e04_plan_preview(public.neu())->'previous_season_open'->>'name'='P alt','T-25: Vorschau nennt die noch nicht abgeschlossene Saison');
select pg_temp.expect_error($$select public.e04_delete_club_season(public.neu())$$,'EA410','Benutzte Saison weiter nicht löschbar');
select public.e04_plan_set(public.fern(),public.s(6),public.t('E1'));
select pg_temp.expect_error($$select public.e04_delete_club_season(public.fern())$$,'EA426','Saison mit Planung nicht löschbar');
select public.e04_plan_remove(public.fern(),public.s(6));

-- E. Zustände der Einträge (3.6, T-26) --------------------------------------------------------------------
begin;
reset role;
select public.u('niemand');
select set_config('session_replication_role','replica',true);   -- Vorbereitung ohne Schutzregeln
update public.players set active=false where id=(public.s(3))[1];
update public.teams set active=false where id=public.t('E2');
select set_config('session_replication_role','origin',true);
delete from public.attendance where player_id=(public.s(4))[1];
delete from public.players where id=(public.s(4))[1];
set role authenticated; select public.u('va');
select public.e24_transfer_players(public.s(1),public.t('E1'));
select public.e24_transfer_players(public.s(2),public.t('F2'));
select pg_temp.check(public.codes()='S01:already_in_target,S02:moved,S03:player_inactive,S05:target_inactive,S11:ok,S12:ok,S13:ok,S14:target_inactive','3.6: Alle Fälle erkannt; gelöschter Spieler verschwindet aus der Planung');
select pg_temp.check((select e->>'current_team_name'='F2' from jsonb_array_elements(public.e04_plan_get(public.neu())->'entries') e where e->>'code'='moved'),'3.6: „inzwischen in F2“');
select pg_temp.expect_error($$select public.e04_plan_execute(public.neu(),public.fp())$$,'EA423','R-15: nicht möglicher Eintrag verhindert die Ausführung');
select public.e04_plan_set(public.neu(),array[(select (e->>'current_player_id')::uuid from jsonb_array_elements(public.e04_plan_get(public.neu())->'entries') e where e->>'code'='moved')],public.t('E1'));
select pg_temp.check((select count(*)=1 from jsonb_array_elements(public.e04_plan_get(public.neu())->'entries') e where e->>'player_name'='S02 Test' and e->>'code' is null and e->>'from_team_name'='F2'),'3.6: „Planung übernehmen“ ersetzt den alten Eintrag derselben Person');
rollback;

-- F. Vorschau, Prüfwert, Ablehnungen (R-15) --------------------------------------------------------------------
set role authenticated; select public.u('vq');
select public.e04_plan_set('70000000-0000-0000-0000-000000000601',array['20000000-0000-0000-0000-000000000601']::uuid[],'10000000-0000-0000-0000-000000000602');
select pg_temp.check((select x->>'can_execute'='false' and (x->>'earliest_date')::date=current_date+1 from public.e04_plan_preview('70000000-0000-0000-0000-000000000601') x),'Vor Saisonbeginn: Vorschau möglich, Ausführung nicht');
select pg_temp.expect_error($$select public.e04_plan_execute('70000000-0000-0000-0000-000000000601',public.e04_plan_preview('70000000-0000-0000-0000-000000000601')->>'fingerprint')$$,'EA422','Einen Tag vor Saisonbeginn abgelehnt');
select pg_temp.check(not exists(select 1 from jsonb_array_elements(public.e04_club_season_hints('c0000000-0000-0000-0000-000000000060')) h where h->>'code'='planned_transfers_due'),'Kein Hinweis vor Saisonbeginn');
select public.u('va');
select public.fp() as f \gset
select pg_temp.check((select x->>'can_execute'='true' and x->>'count'='9' and jsonb_array_length(x->'targets')=2 and jsonb_array_length(x->'blocked')=0
  and x->'targets'->0->'players'->0->>'training_responses_to_no'='1' from public.e04_plan_preview(public.neu()) x),'Vorschau: 9 Wechsel in 2 Mannschaften mit Folgen je Spieler');
reset role;
insert into public.training_responses values ('a0000000-0000-0000-0000-000000000502','20000000-0000-0000-0000-000000000502','yes');
set role authenticated;
select pg_temp.check(public.fp()=:'f','Neue Zusage nach der Vorschau ändert den Prüfwert nicht');
select pg_temp.expect_error($$select public.e04_plan_execute(public.neu(),null)$$,'EA412','Ohne Prüfwert abgelehnt');
select public.e04_plan_set(public.neu(),public.s(6),public.t('E1'));
select pg_temp.expect_error(format($$select public.e04_plan_execute(public.neu(),%L)$$,:'f'),'EA412','Geänderte Planung nach der Vorschau: abgelehnt');
select public.e04_plan_remove(public.neu(),public.s(6));
select pg_temp.check(public.fp()=:'f','Gleiche Planung ergibt denselben Prüfwert');
-- Fehler mitten im Vorgang: Beim letzten Spieler scheitert der Wechsel
reset role;
create function public.test_boom() returns trigger language plpgsql as $$ begin if new.player_name='S14 Test' then raise exception 'Testfehler' using errcode='XX999'; end if; return new; end $$;
create trigger zz_boom before insert on public.player_team_transfers for each row execute function public.test_boom();
select public.test_state() as vorher \gset
set role authenticated;
select pg_temp.expect_error(format($$select public.e04_plan_execute(public.neu(),%L)$$,:'f'),'XX999','Fehler beim letzten Spieler');
reset role;
select pg_temp.check(public.test_state()=:'vorher','Ganz oder gar nicht: kein Spieler gewechselt, Planung unverändert');
drop trigger zz_boom on public.player_team_transfers;

-- Empfohlene Reihenfolge (T-25): erst Abschluss, dann Wechsel
begin;
set role authenticated; select public.u('tr');
select public.award_training_behavior_event('a0000000-0000-0000-0000-000000000501','20000000-0000-0000-0000-000000000502','red_card','x');
select public.u('va');
select public.e04_close_club_season('70000000-0000-0000-0000-000000000501',public.e04_close_preview('70000000-0000-0000-0000-000000000501')->>'fingerprint');
select public.e04_plan_execute(public.neu(),public.fp());
reset role; select to_player_id as s2 from public.player_team_transfers where from_player_id=(public.s(2))[1] \gset
set role authenticated; select public.u('te');
select pg_temp.check(public.e24_previous_team_open_suspension(:'s2') is false,'3.5: erst Abschluss, dann Wechsel: kein Sperrhinweis in der neuen Mannschaft');
reset role;
select pg_temp.check((select status='expired' from public.training_suspensions where player_id=(public.s(2))[1]),'3.5: erst Abschluss, dann Wechsel: Sperre schon verfallen');
rollback;

-- G. Ausführung (AK-12, AK-19), Wechsel vor dem Abschluss -----------------------------------------------------------
-- Offene Sperre der alten Saison bei S01; S11 war früher schon in E1 (Rückkehrer im selben Ziel wie Neue)
set role authenticated; select public.u('tr');
select public.award_training_behavior_event('a0000000-0000-0000-0000-000000000501','20000000-0000-0000-0000-000000000501','red_card','x');
select public.u('va');
select public.e04_plan_remove(public.neu(),public.s(11));
select public.e24_transfer_players(public.s(11),public.t('E1'))->'players'->0->>'to_player_id' as e1id \gset
select pg_temp.check(true,'Bisheriger Aufruf e24_transfer_players funktioniert weiter');
select pg_sleep(0.01);
select public.e24_transfer_players(array[:'e1id']::uuid[],public.t('F2'));
select pg_sleep(0.01);
select public.e04_plan_set(public.neu(),public.s(11),public.t('E1'));
reset role; truncate public.test_e22_log; set role authenticated;
select public.e04_plan_execute(public.neu(),public.fp()) as r \gset
reset role;
select pg_temp.check(:'r'::jsonb->>'count'='9' and jsonb_array_length(:'r'::jsonb->'players')=9 and (select count(*)=9 and count(distinct batch_id)=1 and count(distinct to_team_id)=2 and count(distinct from_team_id)=2
  from public.player_team_transfers where batch_id=(:'r'::jsonb->>'batch_id')::uuid),'AK-12: 9 Spieler aus F1 und F2 nach E1 und E2 in einem Vorgang');
select pg_temp.check(public.test_active('F1')=1 and public.test_active('F2')=0 and public.test_active('E1')=7 and public.test_active('E2')=2,'Kader stimmen; Spieler ohne Eintrag bleibt');
select pg_temp.check((select id=:'e1id'::uuid and active from public.players where id=:'e1id'::uuid) and (select kind='return' from public.player_team_transfers where batch_id=(:'r'::jsonb->>'batch_id')::uuid and from_player_id=(public.s(11))[1]),'Rückkehrer bekommt seinen früheren Eintrag zurück');
select pg_temp.check((select count(distinct group_key)=4 from public.test_e22_log where event='player_transferred'),'AK-19: genau eine Sammelmeldung je Mannschaft');
select pg_temp.check((select payload->>'count'='7' and payload->>'kind'='transfer' and payload->>'direction'='in' from public.test_e22_log where group_key like '%:'||public.t('E1') order by id desc limit 1),'Gemischter Vorgang: Meldung an E1 heißt „neu“, nicht „zurück“');
select pg_temp.check((select payload->'teams'='[{"count":4,"team_name":"E1"},{"count":1,"team_name":"E2"}]'::jsonb from public.test_e22_log where group_key like '%:'||public.t('F1') order by id desc limit 1),'Meldung an F1 nennt beide Ziele');
select pg_temp.check((select count(*)=0 from public.e04_season_plan_entries where club_season_id=public.neu()),'T-30: ausgeführte Einträge sind weg');
select pg_temp.check((select player_count=9 and jsonb_array_length(moves)=4 and executed_by='00000000-0000-0000-0000-000000000503' and moves::text not like '%Test%' from public.e04_season_plan_log),'Protokoll: Anzahl je „von → nach“, keine Spielernamen');
select pg_temp.check((select count(*)=0 from public.training_responses where status='yes') and not exists(select 1 from public.e24_transfer_tx),'E24-Folgen angewendet (Zusagen beendet)');
select pg_temp.check((select status='open' and intended_matchday_id is null from public.training_suspensions where player_id=(public.s(1))[1]),'3.5: Sperre bleibt am alten Eintrag offen, ohne Spieltag');
set role authenticated;
select pg_temp.expect_error(format($$select public.e04_plan_execute(public.neu(),%L)$$,:'f'),'EA424','Zweiter Lauf wechselt niemanden doppelt');
select public.u('tr');
select pg_temp.check(public.e04_plan_team(public.t('F1'))='[]'::jsonb,'Nach der Ausführung zeigt die Trainer-Ansicht nichts mehr');

-- H. Mehrmals ausführbar, Tausch, Sperre als Hindernis (T-28, R-15) ---------------------------------------------------
select public.u('va');
reset role; select id as e2 from public.players where team_id=public.t('E2') and name='S14' \gset
set role authenticated;
select public.e04_plan_set(public.neu(),array[:'e2']::uuid[],public.t('F1'));
select public.e04_plan_set(public.neu(),public.s(6),public.t('E2'));
select public.e04_plan_execute(public.neu(),public.fp());
reset role;
select pg_temp.check((select count(*)=2 from public.e04_season_plan_log) and public.test_active('F1')=1 and public.test_active('E2')=2,'T-28: zweite Ausführung mit Tausch E2 ↔ F1');
begin;
insert into public.matchdays(id,team_id,match_date,opponent,status) values ('b0000000-0000-0000-0000-000000000509',public.t('F1'),current_date-1,'G','planned');
insert into public.training_behavior_events(id,team_id,season_id,training_id,training_date_snapshot,training_name_snapshot,player_id,player_name_snapshot,event_type,reason)
  select 'e0000000-0000-0000-0000-000000000509',t.team_id,t.season_id,t.id,t.training_date,'alt',p.id,'S14','red_card','x' from public.trainings t, public.players p where t.id='a0000000-0000-0000-0000-000000000501' and p.team_id=public.t('F1') and p.active;
insert into public.training_suspensions(team_id,season_id,player_id,player_name_snapshot,source_event_id,suspension_type,intended_matchday_id,intended_matchday_date_snapshot)
  select public.t('F1'),m.season_id,p.id,'S14','e0000000-0000-0000-0000-000000000509','red',m.id,m.match_date
    from public.matchdays m, public.players p where m.id='b0000000-0000-0000-0000-000000000509' and p.team_id=public.t('F1') and p.active;
select set_config('session_replication_role','replica',true);
update public.matchdays set status='done' where id='b0000000-0000-0000-0000-000000000509';
select set_config('session_replication_role','origin',true);
select array_agg(id) as f1 from public.players where team_id=public.t('F1') and active \gset
set role authenticated;
select public.e04_plan_set(public.neu(),:'f1'::uuid[],public.t('E1'));
select pg_temp.check(public.codes()='S14:suspension_matchday_not_processed' and jsonb_array_length(public.e04_plan_preview(public.neu())->'blocked')=1,'R-15: offene Sperre an durchgeführtem Spieltag wird mit Name genannt');
rollback;

-- I. Abschluss nach dem Wechsel; Planung verfällt mit ihrer Saison (3.5, T-30) --------------------------------------------
set role authenticated; select public.u('va');
select public.e04_close_club_season('70000000-0000-0000-0000-000000000501',public.e04_close_preview('70000000-0000-0000-0000-000000000501')->>'fingerprint');
reset role;
select pg_temp.check((select status='expired' from public.training_suspensions where player_id=(public.s(1))[1]),'3.5: Abschluss nach dem Wechsel lässt die Sperre des gewechselten Spielers verfallen');
select pg_temp.check((select x->'previous_season_open' in ('null'::jsonb) from (select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000503',false)) q, public.e04_plan_preview(public.neu()) x),'Nach dem Abschluss keine Empfehlung mehr');
begin;
select id as e1 from public.players where team_id=public.t('E1') and active order by id limit 1 \gset
set role authenticated;
select public.e04_plan_set(public.neu(),array[:'e1']::uuid[],public.t('E2'));
select pg_temp.check(public.e04_close_preview(public.neu())->>'expiring_plan_entries'='1','T-30: Abschluss-Vorschau nennt verfallende Einträge');
reset role;
update public.club_seasons set closed_at=now() where id=public.neu();
select pg_temp.check((select count(*)=0 from public.e04_season_plan_entries where club_season_id=public.neu()),'T-30: Abschluss der geplanten Saison löscht übrige Einträge');
set role authenticated;
select pg_temp.expect_error($$select public.e04_plan_get(public.neu())$$,'EA409','Abgeschlossene Saison: keine Planung mehr');
rollback;

-- J. Stilllegen (R-18, AK-14, T-31, T-35) ------------------------------------------------------------------
set role authenticated; select public.u('va');
select pg_temp.expect_error($$select public.remove_team(public.t('L'))$$,'EA425','AK-14: Stilllegen mit aktivem Spieler abgelehnt');
select public.u('ma');
select pg_temp.expect_error($$update public.teams set active=false where id=public.t('Leer')$$,'42501','T-35: Mannschaftsadmin legt auch eine leere Mannschaft nicht direkt still');
update public.teams set name='L neu' where name='L'; update public.teams set name='L' where name='L neu';
select pg_temp.check((select name='L' from public.teams where id='10000000-0000-0000-0000-0000000005c0'),'Andere Änderungen des Mannschaftsadmins bleiben möglich');
reset role; select public.u('niemand');
select pg_temp.expect_error($$update public.teams set active=false where id=public.t('L')$$,'EA425','AK-14: gilt auch für Systemwege');
set role authenticated; select public.u('va');
select public.remove_team(public.t('Leer'));
select pg_temp.check((select not active from public.teams where name='Leer'),'AK-14: Stilllegen ohne aktive Spieler möglich');

-- K. Protokoll und Kontolöschung (E21 L7) ---------------------------------------------------------------------------------
reset role;
select pg_temp.expect_error('update public.e04_season_plan_log set player_count=1','55000','Protokoll nicht änderbar');
select pg_temp.expect_error('update public.e04_season_plan_log set executed_by=null','55000','„Ausgeführt von“ nicht einfach leerbar');
select pg_temp.expect_error('delete from public.e04_season_plan_log','55000','Protokoll nicht löschbar');
select pg_temp.expect_error('truncate public.e04_season_plan_log','55000','Protokoll nicht leerbar');
begin;
insert into public.e04_season_plan_entries(club_season_id,player_id,to_team_id,created_by,updated_by) values (public.fern(),(public.s(21))[1],public.t('E1'),'00000000-0000-0000-0000-000000000503','00000000-0000-0000-0000-000000000503');
delete from public.profiles where id='00000000-0000-0000-0000-000000000503';
insert into e21_private.l7_deleting values (txid_current(),'00000000-0000-0000-0000-000000000503');
delete from auth.users where id='00000000-0000-0000-0000-000000000503';
select pg_temp.check((select count(*)=2 and count(executed_by)=0 from public.e04_season_plan_log) and (select count(*)=1 and count(created_by)=0 and count(updated_by)=0 from public.e04_season_plan_entries where club_season_id=public.fern()),'E21 L7: Konto löschbar; Planung und Protokoll bleiben ohne Verweis');
rollback;

-- L. Großer Vorgang: 200 Spieler, je 20 Zusagen; Zeitlimit wie in Supabase (8 s) ---------------------------------------------
insert into public.players(id,team_id,name,created_at) select gen_random_uuid(),case when g%2=0 then public.t('F1') else public.t('F2') end,'G'||g,now()-interval '9 days' from generate_series(1,200) g;
insert into public.trainings(team_id,training_date,name) select x.t,current_date+g,'Groß' from generate_series(1,20) g,(values(public.t('F1')),(public.t('F2'))) x(t);
insert into public.training_responses select t.id,p.id,'yes' from public.trainings t join public.players p on p.team_id=t.team_id where t.name='Groß' and p.name like 'G%';
select array_agg(id) filter (where team_id=public.t('F1')) as g1, array_agg(id) filter (where team_id=public.t('F2')) as g2 from public.players where name ~ '^G[0-9]+$' \gset
set role authenticated; select public.u('va');
select public.e04_plan_set(public.neu(),:'g1'::uuid[],public.t('E1')); select public.e04_plan_set(public.neu(),:'g2'::uuid[],public.t('E2'));
set statement_timeout='8s';
select public.fp() as f \gset
select clock_timestamp() as t0 \gset
select public.e04_plan_execute(public.neu(),:'f')->>'count' as n \gset
reset statement_timeout;
select pg_temp.check(:'n'='200','200 Spieler in einem Vorgang innerhalb von 8 s (gemessen: '||round(extract(epoch from clock_timestamp()-:'t0'::timestamptz)::numeric,2)||' s)');
reset role;
