\set ON_ERROR_STOP on
-- E24 Paket 2a: Prüfungen nach der Migration (isolierte Testumgebung)
create or replace function pg_temp.check(cond boolean, msg text) returns void language plpgsql as $$
begin if cond is not true then raise exception 'FEHLER: %', msg; end if; raise notice 'OK: %', msg; end $$;

-- Kennungen (siehe bootstrap.sql)
-- A 10..0a, B 10..0b, D 10..0d (inaktiv), X 10..0e (anderer Verein)
-- Lena ..01, Tim ..02, Mia ..03 (inaktiv), Ole ..04 (B), Xaver ..05 (X), Paul ..06

-- A. Ausgangslage ------------------------------------------------------------------
select pg_temp.check((select count(*) from public.player_team_memberships)=6, 'Ausgangslage: 6 Spieler, 6 Zeiträume');
select pg_temp.check(not exists(select 1 from pg_constraint where conname='ptm_paket1_initial_open'), 'Paket-1-Regel ersetzt');
select pg_temp.check(has_function_privilege('authenticated','public.e24_transfer_players(uuid[],uuid)','execute')
  and has_function_privilege('authenticated','public.e24_preview_transfer(uuid[],uuid)','execute')
  and not has_function_privilege('anon','public.e24_transfer_players(uuid[],uuid)','execute')
  and not has_function_privilege('authenticated','public.e24_transfer_plan(uuid[],uuid,timestamptz)','execute')
  and not has_table_privilege('authenticated','public.e24_transfer_tx','select')
  and not has_table_privilege('authenticated','public.player_team_transfers','insert')
  and not has_table_privilege('authenticated','public.player_team_transfers','update')
  and not has_table_privilege('authenticated','public.player_team_transfers','delete'),
  'Rechte: nur Vorschau/Wechsel ausführbar; Protokoll und Kennzeichen nicht beschreibbar');

-- B. Berechtigungen (AK-13) ------------------------------------------------------------
set role authenticated;
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000a1'; -- Admin A
do $$ begin
  perform public.e24_transfer_players(array['20000000-0000-0000-0000-000000000001']::uuid[],'10000000-0000-0000-0000-00000000000b');
  raise exception 'FEHLER: Mannschaftsadmin konnte wechseln';
exception when insufficient_privilege then raise notice 'OK: Mannschaftsadmin A kann nicht wechseln'; end $$;
do $$ begin
  perform public.e24_preview_transfer(array['20000000-0000-0000-0000-000000000001']::uuid[],'10000000-0000-0000-0000-00000000000b');
  raise exception 'FEHLER: Mannschaftsadmin erhielt Vorschau';
exception when insufficient_privilege then raise notice 'OK: Mannschaftsadmin A erhält keine Vorschau'; end $$;
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000cf'; -- Vereinsadmin Verein 2
do $$ begin
  perform public.e24_transfer_players(array['20000000-0000-0000-0000-000000000001']::uuid[],'10000000-0000-0000-0000-00000000000b');
  raise exception 'FEHLER: fremder Vereinsadmin konnte wechseln';
exception when insufficient_privilege then raise notice 'OK: Vereinsadmin eines anderen Vereins kann nicht wechseln'; end $$;
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000a0'; -- Superadmin ohne Kontext
do $$ begin
  perform public.e24_transfer_players(array['20000000-0000-0000-0000-000000000001']::uuid[],'10000000-0000-0000-0000-00000000000b');
  raise exception 'FEHLER: Superadmin ohne Kontext konnte wechseln';
exception when insufficient_privilege then raise notice 'OK: Superadmin ohne Vereinskontext kann nicht wechseln'; end $$;
reset request.jwt.claim.sub;
do $$ begin
  perform public.e24_preview_transfer(array['20000000-0000-0000-0000-000000000001']::uuid[],'10000000-0000-0000-0000-00000000000b');
  raise exception 'FEHLER: ohne Anmeldung Vorschau erhalten';
exception when insufficient_privilege then raise notice 'OK: ohne Anmeldung keine Vorschau'; end $$;
reset role;
set role anon;
do $$ begin
  perform public.e24_transfer_players(array['20000000-0000-0000-0000-000000000001']::uuid[],'10000000-0000-0000-0000-00000000000b');
  raise exception 'FEHLER: anon konnte Funktion aufrufen';
exception when insufficient_privilege then raise notice 'OK: anon darf die Funktion nicht ausführen'; end $$;
reset role;

-- C. Ablehnungen, nichts geändert (AK-14, AK-10) -------------------------------------
set role authenticated;
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000ca'; -- Vereinsadmin Verein 1
select pg_temp.check((public.e24_preview_transfer(array['20000000-0000-0000-0000-000000000001']::uuid[],'10000000-0000-0000-0000-00000000000d') -> 'errors') ? 'target_inactive',
  'Vorschau: inaktive Zielmannschaft abgelehnt');
select pg_temp.check((public.e24_preview_transfer(array['20000000-0000-0000-0000-000000000001']::uuid[],'10000000-0000-0000-0000-00000000000a') -> 'players' -> 0 -> 'errors') ? 'same_team',
  'Vorschau: gleiche Mannschaft abgelehnt');
select pg_temp.check((public.e24_preview_transfer(array['20000000-0000-0000-0000-000000000003']::uuid[],'10000000-0000-0000-0000-00000000000b') -> 'players' -> 0 -> 'errors') ? 'player_inactive',
  'Vorschau: inaktiver Spieler abgelehnt');
select pg_temp.check((public.e24_preview_transfer(array['20000000-0000-0000-0000-000000000005']::uuid[],'10000000-0000-0000-0000-00000000000b') -> 'players' -> 0 -> 'errors') ? 'not_found'
  and (public.e24_preview_transfer(array['20000000-0000-0000-0000-000000000005']::uuid[],'10000000-0000-0000-0000-00000000000b') -> 'players' -> 0 -> 'player_name') is null,
  'Vorschau: Spieler eines anderen Vereins abgelehnt, ohne Details');
do $$ begin
  perform public.e24_transfer_players(array['20000000-0000-0000-0000-000000000001']::uuid[],'10000000-0000-0000-0000-00000000000e');
  raise exception 'FEHLER: Wechsel in fremden Verein';
exception when insufficient_privilege then raise notice 'OK: Wechsel in eine Mannschaft eines anderen Vereins nicht möglich'; end $$;
do $$ begin
  perform public.e24_transfer_players(array['20000000-0000-0000-0000-000000000006','20000000-0000-0000-0000-000000000003']::uuid[],'10000000-0000-0000-0000-00000000000b');
  raise exception 'FEHLER: Sammelwechsel mit ungültigem Spieler ausgeführt';
exception when check_violation then raise notice 'OK: Sammelwechsel mit einem ungültigen Spieler abgelehnt'; end $$;
do $$ begin
  perform public.e24_transfer_players(array['20000000-0000-0000-0000-000000000006','20000000-0000-0000-0000-000000000006']::uuid[],'10000000-0000-0000-0000-00000000000b');
  raise exception 'FEHLER: doppelter Spieler akzeptiert';
exception when check_violation then raise notice 'OK: doppelter Spieler in der Liste abgelehnt'; end $$;
reset request.jwt.claim.sub;
reset role;
select pg_temp.check((select active and team_id='10000000-0000-0000-0000-00000000000a' from public.players where id='20000000-0000-0000-0000-000000000006')
  and not exists(select 1 from public.player_team_transfers)
  and (select count(*) from public.players)=6,
  'AK-10: nach Ablehnung ist nichts geändert');

-- D. Vorschau (AK-11) -------------------------------------------------------------------
set role authenticated;
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000ca';
create temp table preview as select public.e24_preview_transfer(array['20000000-0000-0000-0000-000000000001','20000000-0000-0000-0000-000000000002']::uuid[],'10000000-0000-0000-0000-00000000000b') as j;
reset request.jwt.claim.sub;
reset role;
select pg_temp.check((select (j->>'is_valid')::boolean from preview), 'Vorschau Lena+Tim nach B: gültig');
select pg_temp.check((select x from preview, jsonb_array_elements(j->'players') x where x->>'player_id'='20000000-0000-0000-0000-000000000001')
  @> '{"kind":"transfer","training_responses_to_no":1,"matchday_responses_to_no":1,"nominations_removed":1,"training_assignments_removed":1,"reminders_ended":1,"open_suspension":false,"positions_taken":1,"positions_dropped":1}'::jsonb,
  'Vorschau Lena: Folgen-Zahlen stimmen');
select pg_temp.check((select (x->>'open_suspension')::boolean from preview, jsonb_array_elements(j->'players') x where x->>'player_id'='20000000-0000-0000-0000-000000000002'),
  'Vorschau Tim: Hinweis auf offene Sperre');
select pg_temp.check(not exists(select 1 from public.player_team_transfers) and (select status from public.training_responses where training_id='50000000-0000-0000-0000-0000000000a2' and player_id='20000000-0000-0000-0000-000000000001')='yes',
  'Vorschau ändert nichts');

-- E. Sammelwechsel Lena + Tim von A nach B durch Vereinsadmin -----------------------------
set role authenticated;
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000ca';
create temp table result1 as select public.e24_transfer_players(array['20000000-0000-0000-0000-000000000002','20000000-0000-0000-0000-000000000001']::uuid[],'10000000-0000-0000-0000-00000000000b') as j;
reset request.jwt.claim.sub;
reset role;
create temp table ids as
  select (select (x->>'to_player_id')::uuid from result1, jsonb_array_elements(j->'players') x where x->>'from_player_id'='20000000-0000-0000-0000-000000000001') as lena_b,
         (select (x->>'to_player_id')::uuid from result1, jsonb_array_elements(j->'players') x where x->>'from_player_id'='20000000-0000-0000-0000-000000000002') as tim_b,
         (select (j->>'transferred_at')::timestamptz from result1) as t1;
grant select on ids to authenticated;
select pg_temp.check((select count(*) from public.player_team_transfers)=2 and (select count(distinct batch_id) from public.player_team_transfers)=1,
  'AK-10/AK-12: zwei Protokollzeilen, ein gemeinsamer Vorgang');
-- AK-01: A inaktiv mit geschlossenem Zeitraum; B aktiv
select pg_temp.check((select not active from public.players where id='20000000-0000-0000-0000-000000000001')
  and exists(select 1 from public.player_team_memberships m, ids where m.player_id='20000000-0000-0000-0000-000000000001' and m.valid_to=ids.t1 and m.end_reason='transfer_out')
  and not exists(select 1 from public.player_team_memberships where player_id='20000000-0000-0000-0000-000000000001' and valid_to is null),
  'AK-01: Lena in A inaktiv, Zeitraum zum Wechselzeitpunkt mit transfer_out geschlossen');
select pg_temp.check((select p.active and p.team_id='10000000-0000-0000-0000-00000000000b' from public.players p, ids where p.id=ids.lena_b)
  and exists(select 1 from public.player_team_memberships m, ids where m.player_id=ids.lena_b and m.valid_from=ids.t1 and m.valid_to is null
             and m.start_reason='transfer_in' and m.created_by='00000000-0000-0000-0000-0000000000ca'),
  'AK-01/AK-08: Lena in B aktiv, Zeitraum ab Wechselzeitpunkt (Neuzugang)');
-- AK-15: Stammdaten, Foto, Positionen; keine Notizen
select pg_temp.check((select p.first_name='Lena' and p.last_name='Test' and p.level='Stark' and p.preferred_foot='links' and p.birth_year=2015
   and p.notes is null and p.photo_data='data:image/png;base64,TEST' from public.players p, ids where p.id=ids.lena_b),
  'AK-15: Stammdaten und Foto in B, keine Notizen');
select pg_temp.check((select notes='A-Notiz' and photo_data is null from public.players where id='20000000-0000-0000-0000-000000000001'),
  'R-12/T-06: Notiz bleibt in A, Foto ist verschoben');
select pg_temp.check((select array_agg(pp.position_id) from public.player_positions pp, ids where pp.player_id=ids.lena_b)='{40000000-0000-0000-0000-0000000000b1}'
  and (select count(*) from public.player_positions where player_id='20000000-0000-0000-0000-000000000001')=2,
  'AK-15: gleichnamige Position übernommen, A-Positionen bleiben');
-- AK-05: kommende Termine umgewandelt, vergangene unverändert
select pg_temp.check((select status from public.training_responses where training_id='50000000-0000-0000-0000-0000000000a2' and player_id='20000000-0000-0000-0000-000000000001')='no'
  and (select status from public.training_responses where training_id='50000000-0000-0000-0000-0000000000a1' and player_id='20000000-0000-0000-0000-000000000001')='yes',
  'AK-05: kommende Zusage -> Absage, vergangene Zusage unverändert');
select pg_temp.check((select present from public.matchday_attendance where matchday_id='70000000-0000-0000-0000-0000000000a2' and player_id='20000000-0000-0000-0000-000000000001') is false,
  'AK-05: kommender Spieltag „nimmt teil“ -> „nimmt nicht teil“');
select pg_temp.check(not exists(select 1 from public.matchday_players where matchday_id='70000000-0000-0000-0000-0000000000a2' and player_id='20000000-0000-0000-0000-000000000001')
  and exists(select 1 from public.matchday_players where matchday_id='70000000-0000-0000-0000-0000000000a1' and player_id='20000000-0000-0000-0000-000000000001')
  and not exists(select 1 from public.training_players where player_id='20000000-0000-0000-0000-000000000001')
  and exists(select 1 from public.attendance where training_id='50000000-0000-0000-0000-0000000000a1' and player_id='20000000-0000-0000-0000-000000000001'),
  'AK-05: kommende Nominierung und Gruppenzuordnung entfernt, vergangene Daten unverändert');
-- AK-06: Vormerkung beendet
select pg_temp.check((select status='cancelled' and cancel_reason='Durch Mannschaftswechsel beendet' and cancelled_by='00000000-0000-0000-0000-0000000000ca'
  from public.matchday_nomination_reminders where id='80000000-0000-0000-0000-000000000001')
  and exists(select 1 from public.matchday_nomination_reminder_audit where reminder_id='80000000-0000-0000-0000-000000000001' and action='reopened')
  and exists(select 1 from public.matchday_nomination_reminder_audit where reminder_id='80000000-0000-0000-0000-000000000001' and action='cancelled'),
  'AK-06: Vormerkung „durch Wechsel beendet“ (nach automatischem Wiederöffnen), im Protokoll vermerkt');
-- AK-07 / V9: Sperre bleibt offen, Spieltagszuordnung gelöst
select pg_temp.check((select status='open' and intended_matchday_id is null and team_id='10000000-0000-0000-0000-00000000000a'
  from public.training_suspensions where id='91000000-0000-0000-0000-000000000001')
  and exists(select 1 from public.training_suspension_audit where suspension_id='91000000-0000-0000-0000-000000000001' and action='target_changed'),
  'AK-07: Tims Sperre bleibt in A offen, Spieltagszuordnung gelöst (mit Audit)');
select pg_temp.check(not exists(select 1 from public.training_suspensions s, ids where s.player_id=ids.tim_b),
  'AK-07: Tim startet in B ohne Sperre');
select pg_temp.check((select effects @> '{"open_suspension":true}' from public.player_team_transfers where from_player_id='20000000-0000-0000-0000-000000000002')
  and (select effects @> '{"training_responses_to_no":1,"nominations_removed":1,"reminders_ended":1,"positions_taken":1}' from public.player_team_transfers where from_player_id='20000000-0000-0000-0000-000000000001')
  and (select from_team_name='U11 A' and to_team_name='U11 B' and transferred_by='00000000-0000-0000-0000-0000000000ca' and kind='transfer'
       from public.player_team_transfers where from_player_id='20000000-0000-0000-0000-000000000001'),
  'AK-12: Protokoll enthält wer, wann, von, nach und die Folgen');
select pg_temp.check(not exists(select 1 from public.e24_transfer_tx), 'Kennzeichen „Wechsel läuft“ nach dem Wechsel entfernt');

-- F. Sperrlogik nach dem Wechsel (V9): keine neue Zuordnung, kein „Absitzen“ in A
set role authenticated;
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000a1';
select public.e05_assign_player_suspensions('10000000-0000-0000-0000-00000000000a','20000000-0000-0000-0000-000000000002','00000000-0000-0000-0000-0000000000a1');
reset request.jwt.claim.sub;
reset role;
select pg_temp.check((select intended_matchday_id is null from public.training_suspensions where id='91000000-0000-0000-0000-000000000001'),
  'V9: Neuzuordnung in A ordnet dem gewechselten Tim keinen Spieltag zu');
update public.matchdays set status='done' where id='70000000-0000-0000-0000-0000000000a2';
set role authenticated;
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000a1';
select public.serve_matchday_suspensions('70000000-0000-0000-0000-0000000000a2');
reset request.jwt.claim.sub;
reset role;
select pg_temp.check((select status from public.training_suspensions where id='91000000-0000-0000-0000-000000000001')='open',
  'R-06: A spielt den Spieltag, Tims Sperre bleibt trotzdem offen');
update public.matchdays set status='planned' where id='70000000-0000-0000-0000-0000000000a2';

-- G. Sicht (AK-04) und Sperrhinweis (E-02) --------------------------------------------
set role authenticated;
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000b1'; -- Admin B
select pg_temp.check((select count(*) from public.players where id in ('20000000-0000-0000-0000-000000000001','20000000-0000-0000-0000-000000000002'))=0
  and (select count(*) from public.players)=3,
  'AK-04: B sieht nur eigene Einträge (Ole, Lena-B, Tim-B), keine A-Einträge');
select pg_temp.check((select count(*) from public.attendance)=0 and (select count(*) from public.training_responses where player_id='20000000-0000-0000-0000-000000000001')=0,
  'AK-04: B sieht keine A-Anwesenheit und keine A-Rückmeldungen');
select pg_temp.check((select count(*) from public.player_team_transfers)=2 and (select bool_and(from_team_name='U11 A') from public.player_team_transfers),
  'E-08: B sieht „vorher U11 A“ im Protokoll');
select pg_temp.check(public.e24_previous_team_open_suspension((select tim_b from ids)) and not public.e24_previous_team_open_suspension((select lena_b from ids)),
  'E-02: Sperrhinweis für Tim ja, für Lena nein');
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000a1'; -- Admin A
do $$ begin
  perform public.e24_previous_team_open_suspension((select tim_b from ids));
  raise exception 'FEHLER: A konnte Sperrhinweis eines B-Eintrags abfragen';
exception when insufficient_privilege then raise notice 'OK: Sperrhinweis nur für Mitglieder der Mannschaft des Eintrags'; end $$;
select pg_temp.check((select count(*) from public.players where id='20000000-0000-0000-0000-000000000001')=1
  and (select notes from public.players where id='20000000-0000-0000-0000-000000000001')='A-Notiz',
  'AK-03: A sieht Lena weiterhin (inaktiv) mit Notiz');

-- H. Schutzregeln in A (E-08, AK-20) -------------------------------------------------
do $$ begin
  update public.players set active=true where id='20000000-0000-0000-0000-000000000001';
  raise exception 'FEHLER: gewechselter Eintrag wurde über „Wieder aufnehmen“ aktiviert';
exception when insufficient_privilege then raise notice 'OK: E-08: „Wieder aufnehmen“ eines gewechselten Eintrags abgelehnt'; end $$;
update public.attendance set present=false where training_id='50000000-0000-0000-0000-0000000000a1' and player_id='20000000-0000-0000-0000-000000000001';
select pg_temp.check(true, 'AK-20: A kann Anwesenheit vor dem Wechsel korrigieren');
do $$ begin
  insert into public.attendance values ('50000000-0000-0000-0000-0000000000a2','20000000-0000-0000-0000-000000000001',true);
  raise exception 'FEHLER: Anwesenheit nach dem Wechsel erfasst';
exception when insufficient_privilege then raise notice 'OK: AK-20: keine Anwesenheit zu Terminen nach dem Wechsel'; end $$;
do $$ begin
  update public.training_responses set status='yes' where training_id='50000000-0000-0000-0000-0000000000a2' and player_id='20000000-0000-0000-0000-000000000001';
  raise exception 'FEHLER: Rückmeldung nach dem Wechsel geändert';
exception when insufficient_privilege then raise notice 'OK: AK-20: keine Rückmeldung zu Terminen nach dem Wechsel'; end $$;
do $$ begin
  insert into public.training_players values ('50000000-0000-0000-0000-0000000000a2','20000000-0000-0000-0000-000000000001',1,false);
  raise exception 'FEHLER: Gruppenzuordnung für inaktiven Eintrag';
exception when check_violation then raise notice 'OK: keine neue Zuordnung des inaktiven A-Eintrags'; end $$;
reset request.jwt.claim.sub;
reset role;

-- I. Protokoll unveränderbar (AK-12) -----------------------------------------------------
do $$ begin
  update public.player_team_transfers set player_name='geändert';
  raise exception 'FEHLER: Protokoll geändert';
exception when insufficient_privilege then raise notice 'OK: Protokoll kann auch vom Datenbankeigentümer nicht geändert werden'; end $$;
do $$ begin
  delete from public.player_team_transfers;
  raise exception 'FEHLER: Protokoll gelöscht';
exception when insufficient_privilege then raise notice 'OK: Protokoll kann nicht gelöscht werden'; end $$;
do $$ begin
  update public.player_team_transfers set to_team_id='10000000-0000-0000-0000-00000000000d';
  raise exception 'FEHLER: Verweis im Protokoll umgebogen';
exception when insufficient_privilege then raise notice 'OK: Verweise im Protokoll können nicht umgebogen werden'; end $$;

-- J. Rückkehr Lena von B nach A durch Superadmin im Vereinskontext (AK-09, R-11, T-05) ----
update public.players p set level='Profi' from ids where p.id=ids.lena_b;
set role authenticated;
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000aa';
create temp table preview2 as select public.e24_preview_transfer(array[(select lena_b from ids)]::uuid[],'10000000-0000-0000-0000-00000000000a') as j;
create temp table result2 as select public.e24_transfer_players(array[(select lena_b from ids)]::uuid[],'10000000-0000-0000-0000-00000000000a') as j;
reset request.jwt.claim.sub;
reset role;
select pg_temp.check((select j->'players'->0->>'kind' from preview2)='return' and (select j->'players'->0->>'return_player_id' from preview2)='20000000-0000-0000-0000-000000000001',
  'Vorschau erkennt Rückkehr auf den alten A-Eintrag');
select pg_temp.check((select (j->'players'->0->>'to_player_id')::uuid from result2)='20000000-0000-0000-0000-000000000001'
  and (select active from public.players where id='20000000-0000-0000-0000-000000000001')
  and (select count(*) from public.players where first_name='Lena')=2,
  'AK-09: Rückkehr reaktiviert den alten A-Eintrag, kein dritter Eintrag');
select pg_temp.check((select count(*) from public.player_team_memberships where player_id='20000000-0000-0000-0000-000000000001')=2
  and exists(select 1 from public.player_team_memberships where player_id='20000000-0000-0000-0000-000000000001' and valid_to is null and start_reason='return'),
  'AK-09: A-Zeiträume mit Lücke (B-Zeit zählt in A nicht als verpasst)');
select pg_temp.check((select not active from public.players p, ids where p.id=ids.lena_b)
  and exists(select 1 from public.player_team_memberships m, ids where m.player_id=ids.lena_b and m.end_reason='transfer_out'),
  'AK-09: B-Eintrag inaktiv, Zeitraum geschlossen, B-Daten bleiben bei B');
select pg_temp.check((select level='Profi' and notes='A-Notiz' and photo_data='data:image/png;base64,TEST' from public.players where id='20000000-0000-0000-0000-000000000001'),
  'T-05/T-06: Stammdaten aktuell, A-Notiz unverändert, Foto zurück');
select pg_temp.check((select status from public.matchday_nomination_reminders where id='80000000-0000-0000-0000-000000000001')='cancelled',
  'R-11: beendete Vormerkung lebt nicht wieder auf');
select pg_temp.check((select kind='return' and transferred_by='00000000-0000-0000-0000-0000000000aa' from public.player_team_transfers where to_player_id='20000000-0000-0000-0000-000000000001'),
  'Protokoll: Rückkehr durch Superadmin im Vereinskontext');
set role authenticated;
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000a1';
insert into public.attendance values ('50000000-0000-0000-0000-0000000000a2','20000000-0000-0000-0000-000000000001',true);
reset request.jwt.claim.sub;
reset role;
select pg_temp.check(true, 'Nach Rückkehr kann A für kommende Termine wieder eintragen');

-- K. Rückkehr mit offener Sperre: Sperre gilt in A wieder (AK-09, E-02) ------------------
set role authenticated;
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000ca';
select public.e24_transfer_players(array[(select tim_b from ids)]::uuid[],'10000000-0000-0000-0000-00000000000a');
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000a1';
select public.e05_assign_player_suspensions('10000000-0000-0000-0000-00000000000a','20000000-0000-0000-0000-000000000002','00000000-0000-0000-0000-0000000000a1');
reset request.jwt.claim.sub;
reset role;
select pg_temp.check((select status='open' and intended_matchday_id='70000000-0000-0000-0000-0000000000a2' from public.training_suspensions where id='91000000-0000-0000-0000-000000000001'),
  'AK-09: nach Rückkehr wird Tims offene A-Sperre wieder einem A-Spieltag zugeordnet');

-- L. Unverändert: normale Abläufe ohne Wechsel -------------------------------------------
set role authenticated;
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000b1';
update public.players set active=false where id='20000000-0000-0000-0000-000000000004';
update public.players set active=true where id='20000000-0000-0000-0000-000000000004';
reset request.jwt.claim.sub;
reset role;
select pg_temp.check((select count(*) from public.player_team_memberships where player_id='20000000-0000-0000-0000-000000000004')=1
  and exists(select 1 from public.player_team_memberships where player_id='20000000-0000-0000-0000-000000000004' and valid_to is null and start_reason='initial'),
  'Deaktivieren/Reaktivieren ohne Wechsel wie bisher, Zeitraum unverändert');
set role authenticated;
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000a1';
update public.players set active=false where id='20000000-0000-0000-0000-000000000004';
reset request.jwt.claim.sub;
reset role;
select pg_temp.check((select active from public.players where id='20000000-0000-0000-0000-000000000004'),
  'Fremde Mannschaft: Admin A kann Ole (B) nicht deaktivieren (Leserechte unverändert)');
-- Mitglied ohne Adminrolle in B: Aktivstatus-Schutz greift wie bisher
insert into public.team_member_roles values ('10000000-0000-0000-0000-00000000000b','00000000-0000-0000-0000-0000000000a1','trainer');
set role authenticated;
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000a1';
do $$ begin
  update public.players set active=false where id='20000000-0000-0000-0000-000000000004';
  raise exception 'FEHLER: Aktivstatus ohne Adminrolle geändert';
exception when insufficient_privilege then raise notice 'OK: Aktivstatus-Schutz unverändert wirksam (Trainer ohne Adminrolle)'; end $$;
reset request.jwt.claim.sub;
reset role;
delete from public.team_member_roles where team_id='10000000-0000-0000-0000-00000000000b' and user_id='00000000-0000-0000-0000-0000000000a1';
do $$ begin
  update public.players set team_id='10000000-0000-0000-0000-00000000000b' where id='20000000-0000-0000-0000-000000000006';
  raise exception 'FEHLER: direkter Teamwechsel';
exception when insufficient_privilege then raise notice 'OK: direkter Teamwechsel weiterhin gesperrt'; end $$;

-- M. Nachfolgeeintrag gelöscht (T-08) und Protokoll bleibt erhalten ----------------------
set role authenticated;
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000ca';
create temp table result3 as select public.e24_transfer_players(array['20000000-0000-0000-0000-000000000006']::uuid[],'10000000-0000-0000-0000-00000000000b') as j;
reset request.jwt.claim.sub;
reset role;
delete from public.players where id=(select (j->'players'->0->>'to_player_id')::uuid from result3);
select pg_temp.check((select count(*) from public.player_team_transfers where from_player_id='20000000-0000-0000-0000-000000000006' and to_player_id is null)=1,
  'Protokoll bleibt nach Löschen des Zieleintrags erhalten (Verweis geleert)');
set role authenticated;
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000a1';
update public.players set active=true where id='20000000-0000-0000-0000-000000000006';
reset request.jwt.claim.sub;
reset role;
select pg_temp.check((select active from public.players where id='20000000-0000-0000-0000-000000000006')
  and exists(select 1 from public.player_team_memberships where player_id='20000000-0000-0000-0000-000000000006' and valid_to is null and start_reason='return'),
  'T-08: ohne Nachfolgeeintrag ist „Wieder aufnehmen“ möglich, neuer Zeitraum beginnt');

-- N. Gesamtzustand ------------------------------------------------------------------------
select pg_temp.check(not exists(select player_id from public.player_team_memberships where valid_to is null group by player_id having count(*)>1),
  'R-01: höchstens ein offener Zeitraum je Eintrag');
select pg_temp.check(not exists(select 1 from public.player_team_memberships a join public.player_team_memberships b
   on a.player_id=b.player_id and a.id<>b.id and a.valid_from < coalesce(b.valid_to,'infinity') and b.valid_from < coalesce(a.valid_to,'infinity')),
  'Keine überlappenden Zeiträume');
select pg_temp.check(not exists(select 1 from public.players p where p.active and not exists(select 1 from public.player_team_memberships m where m.player_id=p.id and m.valid_to is null)),
  'Jeder aktive Eintrag hat einen offenen Zeitraum');
