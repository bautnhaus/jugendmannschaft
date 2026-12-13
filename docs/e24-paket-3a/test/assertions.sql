\set ON_ERROR_STOP on
-- E24 Paket 3a: Prüfungen nach der Migration (isolierte Testumgebung)
create or replace function pg_temp.check(cond boolean, msg text) returns void language plpgsql as $$
begin if cond is not true then raise exception 'FEHLER: %', msg; end if; raise notice 'OK: %', msg; end $$;
-- Kennungen (siehe docs/e24-paket-2a/test/bootstrap.sql)
-- Verein 1: A 10..0a, B 10..0b, D 10..0d (inaktiv) · Verein 2: X 10..0e
-- Lena ..01, Tim ..02, Mia ..03 (inaktiv), Ole ..04 (B), Xaver ..05 (X), Paul ..06 (A)
-- ca Vereinsadmin V1, cf Vereinsadmin V2, a1 Mannschaftsadmin A, aa Superadmin mit Kontext V1, a0 Superadmin ohne Kontext

-- A. Form unverändert -----------------------------------------------------------------
select pg_temp.check(pg_get_function_result('public.get_club_players(uuid)'::regprocedure)
  = 'TABLE(player_id uuid, team_id uuid, team_name text, player_name text, active boolean, level text)', 'Rückgabe unverändert');
select pg_temp.check(has_function_privilege('authenticated','public.get_club_players(uuid)','execute'), 'authenticated darf ausführen');

set role authenticated;
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000ca';

-- B. Ohne Wechsel: Liste wie bisher ------------------------------------------------------
select pg_temp.check((select count(*) from public.get_club_players('30000000-0000-0000-0000-000000000001'))=5, 'ohne Wechsel: 5 Einträge (Lena, Mia, Paul, Tim in A; Ole in B)');
select pg_temp.check(exists(select 1 from public.get_club_players('30000000-0000-0000-0000-000000000001') where player_id='20000000-0000-0000-0000-000000000003' and active is false),
  'Mia (inaktiv, nie gewechselt) bleibt sichtbar');
select pg_temp.check(not exists(select 1 from public.get_club_players('30000000-0000-0000-0000-000000000001') where player_name like 'Xaver%'), 'fremder Verein nicht enthalten');

-- C. Wechsel Paul A → B: Paul genau einmal, in B ----------------------------------------
select public.e24_transfer_players(array['20000000-0000-0000-0000-000000000006']::uuid[],'10000000-0000-0000-0000-00000000000b') is not null as transferred \gset
select pg_temp.check((select count(*) from public.get_club_players('30000000-0000-0000-0000-000000000001') where player_name='Paul Test')=1, 'nach Wechsel: Paul genau einmal');
select pg_temp.check((select team_id='10000000-0000-0000-0000-00000000000b' and active from public.get_club_players('30000000-0000-0000-0000-000000000001') where player_name='Paul Test'), 'Paul aktiv in B');
select pg_temp.check((select count(*) from public.get_club_players('30000000-0000-0000-0000-000000000001'))=5, 'weiter 5 Einträge');

-- D. Rückkehr Paul B → A: genau einmal, in A (alter Eintrag) ----------------------------
select to_player_id as paul_b from public.player_team_transfers where from_player_id='20000000-0000-0000-0000-000000000006' \gset
select public.e24_transfer_players(array[:'paul_b']::uuid[],'10000000-0000-0000-0000-00000000000a') is not null as returned \gset
select pg_temp.check((select count(*) from public.get_club_players('30000000-0000-0000-0000-000000000001') where player_name='Paul Test')=1, 'nach Rückkehr: Paul genau einmal');
select pg_temp.check((select player_id='20000000-0000-0000-0000-000000000006' and active from public.get_club_players('30000000-0000-0000-0000-000000000001') where player_name='Paul Test'), 'Paul aktiv mit altem A-Eintrag');

-- E. Erneut A → B (Rückkehr zum B-Eintrag): genau einmal, in B --------------------------
select public.e24_transfer_players(array['20000000-0000-0000-0000-000000000006']::uuid[],'10000000-0000-0000-0000-00000000000b') is not null as again \gset
select pg_temp.check((select count(*) from public.get_club_players('30000000-0000-0000-0000-000000000001') where player_name='Paul Test')=1, 'nach zweitem Wechsel: Paul genau einmal');
select pg_temp.check((select player_id=:'paul_b'::uuid and active from public.get_club_players('30000000-0000-0000-0000-000000000001') where player_name='Paul Test'), 'Paul aktiv mit B-Eintrag');

-- F. Neuer Eintrag gelöscht (T-08): alter Eintrag erscheint wieder als inaktiv ------------
select public.e24_transfer_players(array['20000000-0000-0000-0000-000000000004']::uuid[],'10000000-0000-0000-0000-00000000000a') is not null as ole \gset
select to_player_id as ole_a from public.player_team_transfers where from_player_id='20000000-0000-0000-0000-000000000004' \gset
select pg_temp.check((select count(*) from public.get_club_players('30000000-0000-0000-0000-000000000001') where player_name='Ole Test')=1, 'Ole nach Wechsel genau einmal');
reset role;
delete from public.players where id=:'ole_a';
set role authenticated;
select pg_temp.check((select count(*) from public.get_club_players('30000000-0000-0000-0000-000000000001') where player_name='Ole Test')=1
  and (select not active and team_id='10000000-0000-0000-0000-00000000000b' from public.get_club_players('30000000-0000-0000-0000-000000000001') where player_name='Ole Test'),
  'neuer Eintrag gelöscht: alter B-Eintrag wieder sichtbar (inaktiv)');

-- G. Rechte unverändert ---------------------------------------------------------------
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000aa';
select pg_temp.check((select count(*) from public.get_club_players('30000000-0000-0000-0000-000000000001'))=5, 'Superadmin mit Vereinskontext sieht dieselbe Liste');
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000a1';
do $$ begin perform public.get_club_players('30000000-0000-0000-0000-000000000001'); raise exception 'FEHLER: Mannschaftsadmin erhielt Vereinsliste';
exception when insufficient_privilege then raise notice 'OK: Mannschaftsadmin erhält keine Vereinsliste'; end $$;
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000cf';
do $$ begin perform public.get_club_players('30000000-0000-0000-0000-000000000001'); raise exception 'FEHLER: fremder Vereinsadmin erhielt Liste';
exception when insufficient_privilege then raise notice 'OK: Vereinsadmin eines anderen Vereins erhält keine Liste'; end $$;
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000a0';
do $$ begin perform public.get_club_players('30000000-0000-0000-0000-000000000001'); raise exception 'FEHLER: Superadmin ohne Kontext erhielt Liste';
exception when insufficient_privilege then raise notice 'OK: Superadmin ohne Vereinskontext erhält keine Liste'; end $$;
reset request.jwt.claim.sub;
do $$ begin perform public.get_club_players('30000000-0000-0000-0000-000000000001'); raise exception 'FEHLER: ohne Anmeldung Liste erhalten';
exception when insufficient_privilege then raise notice 'OK: ohne Anmeldung keine Liste'; end $$;
reset role;
