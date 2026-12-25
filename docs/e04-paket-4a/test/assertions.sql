\set ON_ERROR_STOP on
-- E04 Paket 4a: Prüfungen nach der Migration. Lokal, keine Verbindung zu DEV oder PROD.
create or replace function pg_temp.check(cond boolean, msg text) returns void language plpgsql as $$
begin if cond is not true then raise exception 'FEHLER: %', msg; end if; raise notice 'OK: %', msg; end $$;
create or replace function pg_temp.expect_error(p_sql text, p_state text, msg text, p_like text default null) returns void language plpgsql as $$
begin
  begin
    execute p_sql;
  exception when others then
    if sqlstate = p_state and (p_like is null or sqlerrm like '%' || p_like || '%') then
      raise notice 'OK: % (%: %)', msg, sqlstate, sqlerrm; return;
    end if;
    raise exception 'FEHLER: % – falscher Fehler % (%)', msg, sqlstate, sqlerrm;
  end;
  raise exception 'FEHLER: % – wurde nicht abgelehnt', msg;
end $$;
create or replace function pg_temp.as_user(p uuid) returns void language plpgsql as $$
begin perform set_config('request.jwt.claim.sub', coalesce(p::text, ''), false); end $$;
grant execute on function pg_temp.check(boolean,text), pg_temp.expect_error(text,text,text,text), pg_temp.as_user(uuid) to authenticated, anon;

\set M    '''c0000000-0000-0000-0000-0000000000ee'''
\set ALT  '''70000000-0000-0000-0000-00000000ee01'''
\set NEU  '''70000000-0000-0000-0000-00000000ee02'''
\set N1S  '''70000000-0000-0000-0000-00000000ff01'''
\set TR   '''00000000-0000-0000-0000-00000000ee01'''
\set TA   '''00000000-0000-0000-0000-00000000ee02'''
\set VA   '''00000000-0000-0000-0000-00000000ee03'''
create view public.test_m as   -- Mannschaftssaisons von Verein M mit kurzen Namen
  select s.*, t.name as team, cs.name as cs_name from public.seasons s join public.teams t on t.id = s.team_id
    join public.club_seasons cs on cs.id = s.club_season_id where t.club_id = 'c0000000-0000-0000-0000-0000000000ee';
create function public.test_state() returns text language sql security definer as $$
  select md5(concat((select string_agg(x::text,'|' order by x.id) from public.seasons x), (select string_agg(x::text,'|' order by x.id) from public.club_seasons x),
    (select string_agg(x::text,'|' order by x.id) from public.training_suspensions x), (select string_agg(x::text,'|' order by x.id) from public.team_season_closure_audit x),
    (select string_agg(x::text,'|' order by x.id) from public.training_suspension_audit x), (select string_agg(x::text,'|' order by x.id) from public.e04_club_season_closure_log x),
    (select string_agg(x::text,'|' order by x.id) from public.matchday_early_suspension_resets x), (select count(*) from public.matchday_early_suspension_reset_audit), (select count(*) from public.e04_season_tx))) $$;
create function public.test_fp(uuid) returns text language sql as $$ select public.e04_close_preview($1)->>'fingerprint' $$;

-- A. Rechte -------------------------------------------------------------------------------
select pg_temp.check(not has_function_privilege('anon','public.e04_close_preview(uuid)','execute')
  and not has_function_privilege('anon','public.e04_close_club_season(uuid,text)','execute'), 'Rechte: ohne Anmeldung weder Vorschau noch Abschluss');
set role authenticated;
select pg_temp.as_user(:TR);
select pg_temp.expect_error($$select public.e04_close_preview('70000000-0000-0000-0000-00000000ee01')$$,'42501','AK-02: Trainer sieht keine Vorschau');
select pg_temp.expect_error($$select public.e04_close_club_season('70000000-0000-0000-0000-00000000ee01','x')$$,'42501','AK-02: Trainer schließt nicht ab');
select pg_temp.as_user(:TA);
select pg_temp.expect_error($$select public.e04_close_club_season('70000000-0000-0000-0000-00000000ee01','x')$$,'42501','AK-02: Mannschaftsadmin schließt nicht ab');
select pg_temp.as_user('00000000-0000-0000-0000-00000000ff03');
select pg_temp.expect_error($$select public.e04_close_club_season('70000000-0000-0000-0000-00000000ee01','x')$$,'42501','AK-02: Vereinsadmin eines anderen Vereins nicht');
select pg_temp.as_user('00000000-0000-0000-0000-0000000000a4');
select pg_temp.expect_error($$select public.e04_close_preview('70000000-0000-0000-0000-00000000ee01')$$,'42501','AK-02: Superadmin ohne Kontext dieses Vereins nicht');
select pg_temp.as_user('00000000-0000-0000-0000-00000000ee09');
select pg_temp.check((public.e04_close_preview(:ALT)->>'can_close')::boolean,'Superadmin im Vereinskontext sieht die Vorschau');

-- B. Laufende Saison nach Datum (T-18, AK-06), vor dem Abschluss ---------------------------------
select pg_temp.as_user(:TR);
select public.award_training_behavior_event('a0000000-0000-0000-0000-00000000ee01','20000000-0000-0000-0000-00000000ee01','red_card','alt') as karte_alt \gset
select public.award_training_behavior_event('a0000000-0000-0000-0000-00000000ee02','20000000-0000-0000-0000-00000000ee02','red_card','neu') as karte_neu \gset
reset role;
select pg_temp.check((select s.cs_name='M alt' from public.training_behavior_events e join public.test_m s on s.id=e.season_id where e.id=:'karte_alt'),'AK-06: Karte auf den letzten Tag gehört zur alten Saison');
select pg_temp.check((select s.cs_name='M neu' and not s.is_active from public.training_behavior_events e join public.test_m s on s.id=e.season_id where e.id=:'karte_neu'),'AK-06: Karte auf den ersten Tag gehört zur neuen Saison, obwohl sie nicht „aktiv“ ist');
select pg_temp.check((select intended_matchday_id='b0000000-0000-0000-0000-00000000ee03' from public.training_suspensions where source_event_id=:'karte_neu'),'Sperre der neuen Saison bekommt deren nächsten Spieltag');
select pg_temp.check((select intended_matchday_id is null and status='open' from public.training_suspensions where source_event_id=:'karte_alt'),'Sperre der alten Saison bekommt keinen Spieltag der neuen');
-- Gelbes Konto: 4 in der alten + 1 in der neuen Saison ergibt keine Sperre, die 5. in der alten schon
insert into public.trainings(id,team_id,training_date,name)
  select ('a1000000-0000-0000-0000-00000000000'||g)::uuid,'10000000-0000-0000-0000-00000000ee01',current_date-60-g,'G'||g from generate_series(1,5) g;
insert into public.attendance select ('a1000000-0000-0000-0000-00000000000'||g)::uuid,'20000000-0000-0000-0000-00000000ee03',true from generate_series(1,5) g;
set role authenticated;
select count(public.award_training_behavior_event(('a1000000-0000-0000-0000-00000000000'||g)::uuid,'20000000-0000-0000-0000-00000000ee03','yellow_card','g')) from generate_series(1,4) g;
select public.award_training_behavior_event('a0000000-0000-0000-0000-00000000ee02','20000000-0000-0000-0000-00000000ee03','yellow_card','g');
reset role;
select pg_temp.check(not exists(select 1 from public.training_suspensions where player_id='20000000-0000-0000-0000-00000000ee03'),'AK-06: Gelbes Konto startet in der neuen Saison bei null');
set role authenticated;
select public.award_training_behavior_event('a1000000-0000-0000-0000-000000000005','20000000-0000-0000-0000-00000000ee03','yellow_card','g');
reset role;
select pg_temp.check((select count(*)=1 from public.training_suspensions x join public.test_m s on s.id=x.season_id where x.player_id='20000000-0000-0000-0000-00000000ee03' and s.cs_name='M alt'),'Fünfte gelbe Karte in der alten Saison löst dort die Sperre aus');
set role authenticated;
select public.schedule_early_suspension_reset('b0000000-0000-0000-0000-00000000ee04','20000000-0000-0000-0000-00000000ee01','neu') as reset_neu \gset
select pg_temp.check(true,'Vorzeitiger Sperrausgleich in der neuen Saison möglich');
select pg_temp.expect_error($$select public.close_team_season((select id from public.seasons where team_id='10000000-0000-0000-0000-00000000ee01' and name='M alt'),'x')$$,'EA415','T-19: Abschluss je Mannschaft im überführten Verein gesperrt (Trainer)');
select pg_temp.as_user(:TA);
select pg_temp.expect_error($$select public.close_team_season((select id from public.seasons where team_id='10000000-0000-0000-0000-00000000ee01' and name='M alt'),'x')$$,'EA415','T-19: ebenso für den Mannschaftsadmin');
reset role;

-- Offene Dinge der alten Saison für die Vorschau: Sperre bei M2, Ausnahme bei M1, offener Sperrausgleich
insert into public.training_behavior_events(id,team_id,season_id,training_id,training_date_snapshot,training_name_snapshot,player_id,player_name_snapshot,event_type,reason)
  select 'e0000000-0000-0000-0000-00000000ee04',s.team_id,s.id,'a0000000-0000-0000-0000-00000000ee04',current_date-30,'M2','20000000-0000-0000-0000-00000000ee04','P4','red_card','x' from public.test_m s where team='M2' and cs_name='M alt';
insert into public.training_suspensions(id,team_id,season_id,player_id,player_name_snapshot,source_event_id,suspension_type)
  select 'f0000000-0000-0000-0000-00000000ee04',team_id,season_id,player_id,player_name_snapshot,id,'red' from public.training_behavior_events where id='e0000000-0000-0000-0000-00000000ee04';
insert into public.training_suspension_exceptions(id,suspension_id,team_id,team_name_snapshot,player_id,player_name_snapshot,matchday_id,matchday_date_snapshot,reason)
  select 'ea000000-0000-0000-0000-00000000ee01',id,team_id,'M1',player_id,'P1','b0000000-0000-0000-0000-00000000ee01',current_date-10,'x' from public.training_suspensions where source_event_id=:'karte_alt';
insert into public.matchday_early_suspension_resets(id,team_id,team_name_snapshot,season_id,season_name_snapshot,player_id,player_name_snapshot,matchday_id,matchday_date_snapshot,reason)
  select 'ab000000-0000-0000-0000-00000000ee01',s.team_id,'M1',s.id,s.name,'20000000-0000-0000-0000-00000000ee02','P2','b0000000-0000-0000-0000-00000000ee01',current_date-10,'x' from public.test_m s where team='M1' and cs_name='M alt';

-- C. Hinweise und Vorschau (AK-07, AK-08) ----------------------------------------------------
set role authenticated;
select pg_temp.as_user(:VA);
select pg_temp.check((select h->0->>'code'='closure_due' and h->0->>'season_name'='M alt' and jsonb_array_length(h)=1 from public.e04_club_season_hints(:M) h),'AK-07: Hinweis „Saison beendet, Abschluss offen“ ab dem Tag nach Saisonende');
select pg_temp.as_user('00000000-0000-0000-0000-00000000ff03');
select pg_temp.check((select h->0->>'code'='season_ending' and (h->0->>'days_left')::int=0 and jsonb_array_length(h)=1 from public.e04_club_season_hints('c0000000-0000-0000-0000-0000000000ff') h),'AK-07: am letzten Tag noch kein Abschluss-Hinweis, aber „Folgesaison fehlt“');
select pg_temp.check((select p->>'can_close'='false' and (p->>'earliest_date')::date=(select end_date+1 from public.club_seasons where id=:N1S) from public.e04_close_preview(:N1S) p),'AK-07: Vorschau am letzten Tag nennt den frühesten Tag');
select pg_temp.expect_error($$select public.e04_close_club_season('70000000-0000-0000-0000-00000000ff01',public.test_fp('70000000-0000-0000-0000-00000000ff01'))$$,'EA417','AK-07: Abschluss am letzten Tag der Saison abgelehnt','frühestens am');
select pg_temp.as_user(:VA);
select pg_temp.expect_error($$select public.e04_close_club_season('70000000-0000-0000-0000-00000000ee02',public.test_fp('70000000-0000-0000-0000-00000000ee02'))$$,'EA417','Laufende Saison kann nicht abgeschlossen werden');
select public.test_state() as st \gset
select public.e04_close_preview(:ALT) as pv \gset
select pg_temp.check(public.test_state()=:'st','AK-08: Vorschau ändert nichts');
select pg_temp.check((:'pv')::jsonb @> '{"can_close":true}' and jsonb_array_length((:'pv')::jsonb->'teams')=4,'Vorschau: M1, M2, M3 (stillgelegt) und M4 (ohne Termine)');
select pg_temp.check((select x->>'expiring_suspensions'='2' and x->>'pending_early_resets'='1' and x->>'trainer_missing'='false' and jsonb_array_length(x->'planned_matchdays')=1 and x->'planned_matchdays'->0->>'opponent'='Gegner 1' from jsonb_array_elements((:'pv')::jsonb->'teams') x where x->>'team_name'='M1'),'Vorschau M1: 2 Sperren, 1 offener Sperrausgleich, 1 geplanter Spieltag, Trainer da');
select pg_temp.check((select x->>'expiring_suspensions'='1' and x->>'trainer_missing'='true' from jsonb_array_elements((:'pv')::jsonb->'teams') x where x->>'team_name'='M2'),'Vorschau M2: 1 Sperre, Trainer fehlt');
select pg_temp.check((select x->>'trainer_missing'='false' from jsonb_array_elements((:'pv')::jsonb->'teams') x where x->>'team_name'='M3'),'Vorschau M3 (stillgelegt): kein Trainer-Hinweis');
select pg_temp.check((select x->>'season_id' is null from jsonb_array_elements((:'pv')::jsonb->'teams') x where x->>'team_name'='M4 neu'),'Vorschau M4: ohne Mannschaftssaison');
select pg_temp.check((:'pv') not like '%P1%' and (:'pv') not like '%P4%','Vorschau enthält keine Spielernamen');

-- D. Ganz oder gar nicht (AK-09) -------------------------------------------------------------
select pg_temp.expect_error($$select public.e04_close_club_season('70000000-0000-0000-0000-00000000ee01',null)$$,'EA412','Ohne Fingerabdruck abgelehnt');
reset role;
update public.matchdays set opponent='Gegner 1b' where id='b0000000-0000-0000-0000-00000000ee01';
set role authenticated;
select pg_temp.expect_error(format($$select public.e04_close_club_season('70000000-0000-0000-0000-00000000ee01',%L)$$,(:'pv')::jsonb->>'fingerprint'),'EA412','Änderung seit der Vorschau: abgelehnt');
reset role;
create function public.test_boom() returns trigger language plpgsql as $$ begin raise exception 'Testfehler M3' using errcode='P0099'; end $$;
create trigger zz_test_boom before update on public.seasons for each row when (new.team_id='10000000-0000-0000-0000-00000000ee03') execute function public.test_boom();
select public.test_state() as st \gset
set role authenticated;
select pg_temp.expect_error($$select public.e04_close_club_season('70000000-0000-0000-0000-00000000ee01',public.test_fp('70000000-0000-0000-0000-00000000ee01'))$$,'P0099','AK-09: Fehler bei einer Mannschaft bricht den Abschluss ab');
reset role;
select pg_temp.check(public.test_state()=:'st','AK-09: danach ist keine Mannschaft abgeschlossen und nichts verändert');
drop trigger zz_test_boom on public.seasons;

-- E. Abschluss --------------------------------------------------------------------------------
truncate public.test_e22_log;
set role authenticated;
select public.e04_close_club_season(:ALT,public.test_fp(:ALT)) as erg \gset
reset role;
select pg_temp.check((:'erg')::jsonb @> '{"team_seasons":3,"expired_suspensions":3}','Abschluss: 3 Mannschaftssaisons, 3 verfallene Sperren');
select pg_temp.check((select closed_at is not null and closed_by=:VA from public.club_seasons where id=:ALT),'Vereinssaison ist abgeschlossen (wer, wann)');
select pg_temp.check((select bool_and(not is_active) from public.test_m where cs_name='M alt'),'Alle Mannschaftssaisons der alten Saison nicht mehr aktiv');
select pg_temp.check((select count(*)=3 from public.training_suspensions x join public.test_m s on s.id=x.season_id where s.cs_name='M alt' and x.status='expired' and x.expired_at is not null)
  and (select count(*)=3 from public.training_suspension_audit where action='expired' and reason like 'Saison beendet%' and changed_by=:VA),'AK-09: offene Sperren „Saison beendet“, jede mit Protokolleintrag');
select pg_temp.check((select status='open' from public.training_suspensions where source_event_id=:'karte_neu'),'Sperre der neuen Saison bleibt offen');
select pg_temp.check((select count(*)=3 and sum(expired_suspensions_count)=3 from public.team_season_closure_audit a join public.test_m s on s.id=a.season_id),'E05-Abschlussprotokoll je Mannschaftssaison');
select pg_temp.check((select team_name_snapshot='M1' and birth_cohorts_snapshot='2018/2019' from public.test_m where team='M1' and cs_name='M alt')
  and (select team_name_snapshot is null from public.test_m where team='M1' and cs_name='M neu'),'T-20: Name und Jahrgänge nur an der abgeschlossenen Saison');
select pg_temp.check((select count(*)=1 and min(expired_suspensions)=3 and min(jsonb_array_length(teams))=3 and min(teams::text) not like '%P1%' from public.e04_club_season_closure_log),'T-21: ein Protokolleintrag mit 3 Mannschaften, ohne Spielernamen');
select pg_temp.check((:'erg')::jsonb->>'cancelled_early_resets'='1' and (select status='cancelled' and cancelled_by=:VA and cancel_reason like '%Saison beendet%' from public.matchday_early_suspension_resets where id='ab000000-0000-0000-0000-00000000ee01'),'R-12: offener Sperrausgleich der alten Saison automatisch storniert');
select pg_temp.check((select count(*)=1 from public.matchday_early_suspension_reset_audit where reset_id='ab000000-0000-0000-0000-00000000ee01' and action='cancelled' and changed_by=:VA and old_values->>'status'='pending')
  and (select sum((t->>'cancelled_early_resets')::int)=1 from public.e04_club_season_closure_log l, jsonb_array_elements(l.teams) t),'Stornierung steht im Sperrausgleich- und im Abschlussprotokoll');
select pg_temp.check((select status='pending' from public.matchday_early_suspension_resets where id=:'reset_neu'),'Sperrausgleich der neuen Saison bleibt offen');
select pg_temp.check(not exists(select 1 from public.test_e22_log),'AK-19: keine Benachrichtigung');
select pg_temp.check(not exists(select 1 from public.e04_season_tx),'Systemweg-Kennzeichen wieder entfernt');

-- F. Nach dem Abschluss (AK-10, AK-11, R-12, R-13) -----------------------------------------------
set role authenticated;
select pg_temp.expect_error($$select public.e04_close_club_season('70000000-0000-0000-0000-00000000ee01','x')$$,'EA409','Zweiter Abschluss abgelehnt');
select pg_temp.expect_error($$select public.e04_close_preview('70000000-0000-0000-0000-00000000ee01')$$,'EA409','Keine Vorschau für eine abgeschlossene Saison');
select pg_temp.expect_error($$select public.e04_update_club_season('70000000-0000-0000-0000-00000000ee01','M alt',current_date-300,current_date-2)$$,'EA409','AK-11: Start und Ende fest');
select pg_temp.check(public.e04_club_season_hints(:M)='[]'::jsonb,'Kein Abschluss-Hinweis mehr');
select pg_temp.as_user(:TR);
update public.attendance set present=false where training_id='a0000000-0000-0000-0000-00000000ee03' and player_id='20000000-0000-0000-0000-00000000ee02';
select pg_temp.check((select not present from public.attendance where training_id='a0000000-0000-0000-0000-00000000ee03' and player_id='20000000-0000-0000-0000-00000000ee02'),'AK-10: Anwesenheit nachtragbar');
insert into public.matchday_players(matchday_id,player_id,played) values ('b0000000-0000-0000-0000-00000000ee02','20000000-0000-0000-0000-00000000ee01',true);
select pg_temp.check(true,'R-12: Einsatz nachtragbar');
select pg_temp.expect_error($$select public.award_training_behavior_event('a0000000-0000-0000-0000-00000000ee03','20000000-0000-0000-0000-00000000ee01','yellow_card','x')$$,'EA416','AK-10: keine Karte in der abgeschlossenen Saison');
select pg_temp.expect_error($$select public.award_training_behavior_event('a0000000-0000-0000-0000-00000000ee03','20000000-0000-0000-0000-00000000ee01','positive_star')$$,'EA416','R-12: kein Stern in der abgeschlossenen Saison');
select pg_temp.expect_error(format($$select public.correct_training_behavior_event(%L,'voided','x')$$,:'karte_alt'),'EA416','AK-10: Karte der alten Saison nicht stornierbar');
select pg_temp.expect_error(format($$select public.correct_suspension((select id from public.training_suspensions where source_event_id=%L),'b0000000-0000-0000-0000-00000000ee03','x')$$,:'karte_alt'),'EA416','R-12: Sperre nicht umlegbar');
select pg_temp.expect_error(format($$select public.grant_suspension_exception((select id from public.training_suspensions where source_event_id=%L),'b0000000-0000-0000-0000-00000000ee01','x')$$,:'karte_alt'),'EA416','R-12: keine Sperrausnahme');
select pg_temp.expect_error($$select public.revoke_suspension_exception('ea000000-0000-0000-0000-00000000ee01','x')$$,'EA416','R-12: Sperrausnahme nicht zurücknehmbar');
select pg_temp.expect_error($$select public.cancel_early_suspension_reset('ab000000-0000-0000-0000-00000000ee01','x')$$,'EA416','R-12: vorzeitiger Sperrausgleich nicht stornierbar');
select pg_temp.expect_error($$select public.serve_matchday_suspensions('b0000000-0000-0000-0000-00000000ee02')$$,'EA416','R-12: keine Sperre ableistbar');
select pg_temp.expect_error($$insert into public.trainings(team_id,training_date) values ('10000000-0000-0000-0000-00000000ee01',current_date-30)$$,'EA402','AK-10: kein neues Training in der abgeschlossenen Saison');
-- Neue Saison läuft normal weiter
insert into public.attendance values ('a0000000-0000-0000-0000-00000000ee02','20000000-0000-0000-0000-00000000ee01',true) on conflict do nothing;
select public.award_training_behavior_event('a0000000-0000-0000-0000-00000000ee02','20000000-0000-0000-0000-00000000ee01','positive_star');
select public.cancel_early_suspension_reset(:'reset_neu','x');
select public.correct_suspension((select id from public.training_suspensions where source_event_id=:'karte_neu'),'b0000000-0000-0000-0000-00000000ee04','x');
select public.grant_suspension_exception((select id from public.training_suspensions where source_event_id=:'karte_neu'),'b0000000-0000-0000-0000-00000000ee04','x') as ausn \gset
select public.revoke_suspension_exception(:'ausn','x');
select public.correct_training_behavior_event(:'karte_neu','voided','x');
select pg_temp.check((select status='voided' from public.training_suspensions where source_event_id=:'karte_neu'),'Neue Saison: Stern, Sperrausgleich, Umlegen, Ausnahme und Storno gehen weiter');
-- Direkte Änderungen an Saisonzeilen
select pg_temp.as_user(:TA);
select pg_temp.expect_error($$update public.seasons set team_name_snapshot='X' where team_id='10000000-0000-0000-0000-00000000ee01' and name='M alt'$$,'42501','Festgehaltener Name nicht direkt änderbar');
select pg_temp.expect_error($$update public.seasons set is_active=true where team_id='10000000-0000-0000-0000-00000000ee01' and name='M alt'$$,'EA409','Abgeschlossene Saison nicht wieder „aktiv“ setzbar');
reset role;
update public.teams set name='M1 umbenannt', birth_cohorts='x' where id='10000000-0000-0000-0000-00000000ee01';
select pg_temp.check((select team_name_snapshot='M1' and birth_cohorts_snapshot='2018/2019' from public.seasons where team_id='10000000-0000-0000-0000-00000000ee01' and name='M alt'),'AK-13: Umbenennen ändert die Historie nicht');
select pg_temp.expect_error($$update public.e04_club_season_closure_log set expired_suspensions=0$$,'55000','Protokoll nicht änderbar');
select pg_temp.expect_error($$update public.e04_club_season_closure_log set closed_by=null$$,'55000','„Abgeschlossen von“ nicht einfach leerbar');
select pg_temp.expect_error($$delete from public.e04_club_season_closure_log$$,'55000','Protokoll nicht löschbar');
select pg_temp.expect_error($$truncate public.e04_club_season_closure_log$$,'55000','Protokoll nicht leerbar');
insert into public.e04_club_migration_log(club_id,fingerprint,before_state,summary) values (:M,'x','{"events":[],"team_seasons":[]}','{}');
select pg_temp.expect_error($$select public.e04_revert_club_migration('c0000000-0000-0000-0000-0000000000ee')$$,'P0001','R-13: Rücknahme der Überführung nach einem Abschluss abgelehnt','bereits eine Saison abgeschlossen');
-- E21 L7: Konto dessen, der abgeschlossen hat, bleibt löschbar; das Protokoll verliert nur den Verweis
begin;
delete from public.profiles where id=:VA;
insert into e21_private.l7_deleting values (txid_current(),:VA);
delete from auth.users where id=:VA;
select pg_temp.check((select closed_by is null and expired_suspensions=3 from public.e04_club_season_closure_log),'E21 L7: Kontolöschung leert nur „abgeschlossen von“');
rollback;

-- G. Stornierter Sperrausgleich bleibt storniert, auch wenn der alte Spieltag später „durchgeführt“ wird
set role authenticated;
select pg_temp.as_user(:TR);
update public.matchdays set status='done' where id='b0000000-0000-0000-0000-00000000ee01';
reset role;
select pg_temp.check((select status='done' from public.matchdays where id='b0000000-0000-0000-0000-00000000ee01')
  and (select status='cancelled' and applied_at is null from public.matchday_early_suspension_resets where id='ab000000-0000-0000-0000-00000000ee01'),'R-12: alter Spieltag nachträglich „durchgeführt“, Sperrausgleich bleibt storniert');

-- H. Nicht überführter Verein B: alles wie heute ------------------------------------------------------
set role authenticated;
select pg_temp.as_user('00000000-0000-0000-0000-0000000000b1');
select public.award_training_behavior_event('a0000000-0000-0000-0000-0000000000b1','20000000-0000-0000-0000-0000000000b1','yellow_card','x');
select pg_temp.expect_error($$select public.award_training_behavior_event('a0000000-0000-0000-0000-0000000000b0','20000000-0000-0000-0000-0000000000b1','yellow_card','x')$$,'23514','Altverhalten: Karte nur in aktiver Saison','not an active season');
select pg_temp.expect_error($$select public.schedule_early_suspension_reset('b0000000-0000-0000-0000-0000000000b0','20000000-0000-0000-0000-0000000000b1','x')$$,'23514','Altverhalten: Sperrausgleich nur in aktiver Saison','must be active');
select public.correct_suspension('f0000000-0000-0000-0000-0000000000b0','b0000000-0000-0000-0000-0000000000b2','x');
select pg_temp.check((select intended_matchday_id='b0000000-0000-0000-0000-0000000000b2' from public.training_suspensions where id='f0000000-0000-0000-0000-0000000000b0'),'Altverhalten: Sperre einer nicht aktiven Saison weiter umlegbar');
select public.close_team_season('50000000-0000-0000-0000-0000000000b1','Ende');
select pg_temp.check((select not is_active from public.seasons where id='50000000-0000-0000-0000-0000000000b1'),'Altverhalten: Abschluss je Mannschaft weiter möglich');
select pg_temp.as_user('00000000-0000-0000-0000-0000000000b2');
select pg_temp.expect_error($$select public.e04_close_preview('70000000-0000-0000-0000-0000000000b9')$$,'42501','Unbekannte Saison abgelehnt');
select public.e04_create_club_season('c0000000-0000-0000-0000-00000000000b','B Test',current_date-30,current_date-2) as bcs \gset
select pg_temp.expect_error(format($$select public.e04_close_preview(%L)$$,:'bcs'),'EA418','Nicht überführt: keine Abschluss-Vorschau');
select pg_temp.expect_error(format($$select public.e04_close_club_season(%L,'x')$$,:'bcs'),'EA418','Nicht überführt: kein Abschluss');
reset role;

-- I. Neue Vereine (T-24) ------------------------------------------------------------------------------
insert into public.clubs values ('c0000000-0000-0000-0000-000000000099','Neuer Verein');
insert into public.teams(id,name,club_id) values ('10000000-0000-0000-0000-000000000099','Neu','c0000000-0000-0000-0000-000000000099');
select pg_temp.check(public.e04_club_is_migrated('c0000000-0000-0000-0000-000000000099'),'T-24: neuer Verein sofort überführt');
select pg_temp.expect_error($$insert into public.trainings(team_id,training_date) values ('10000000-0000-0000-0000-000000000099',current_date)$$,'EA401','T-24: Termine erst, wenn der Verein eine Saison angelegt hat');
