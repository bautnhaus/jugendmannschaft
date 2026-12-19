\set ON_ERROR_STOP on
-- E21 Paket L1: Prüfungen nach der Migration (isolierte Testumgebung)
create or replace function pg_temp.check(cond boolean, msg text) returns void language plpgsql as $$
begin if cond is not true then raise exception 'FEHLER: %', msg; end if; raise notice 'OK: %', msg; end $$;
create or replace function pg_temp.deact(p uuid) returns timestamptz language sql as $$
  select deactivated_at from e21_private.player_retention where player_id = p $$;
create or replace function pg_temp.noted(p uuid) returns timestamptz language sql as $$
  select notes_updated_at from e21_private.player_retention where player_id = p $$;
create or replace function pg_temp.ended(u uuid) returns timestamptz language sql as $$
  select access_ended_at from e21_private.account_access_end where user_id = u $$;

-- Kennungen: Teams A ..0a, B ..0b; Lena ..01 (Notiz), Tim ..02 (vor L1 nach B gewechselt),
-- Mia ..03 (inaktiv), Paul ..06; Konten a1 Admin A, dd ohne Berechtigung, ee Trainer A+B

-- A. Startwerte -------------------------------------------------------------------------
select pg_temp.check(pg_temp.deact('20000000-0000-0000-0000-000000000003') is not null, 'Mia (inaktiv) erhält Startwert „inaktiv seit“');
select pg_temp.check(pg_temp.deact('20000000-0000-0000-0000-000000000002') is null, 'Tim alt (inaktiv durch Wechsel) erhält keinen Startwert (Zusatzregel 9)');
select pg_temp.check(pg_temp.noted('20000000-0000-0000-0000-000000000001') is not null, 'Lena (Notiz) erhält Startwert „Notiz geändert“');
select pg_temp.check(pg_temp.deact('20000000-0000-0000-0000-000000000001') is null, 'Lena (aktiv) ohne „inaktiv seit“');
select pg_temp.check(not exists (select 1 from e21_private.player_retention where player_id = '20000000-0000-0000-0000-000000000006'), 'Paul (aktiv, ohne Notiz) ohne Zeile');
select pg_temp.check(pg_temp.ended('00000000-0000-0000-0000-0000000000dd') is not null, 'Konto dd ohne Berechtigung erhält Startwert');
select pg_temp.check((select count(*) from e21_private.account_access_end) = 1, 'nur dd ohne Berechtigung');

-- B. Rechte -----------------------------------------------------------------------------
select pg_temp.check(not has_schema_privilege('authenticated','e21_private','usage')
  and not has_schema_privilege('anon','e21_private','usage'), 'Nutzer haben keinen Zugriff auf e21_private');
select pg_temp.check(not has_function_privilege('authenticated','e21_private.has_any_access(uuid)','execute'), 'Hilfsfunktion nicht für Nutzer ausführbar');

-- C. Spieler deaktivieren / reaktivieren / bearbeiten ----------------------------------
set role authenticated;
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000a1'; -- Admin A
update public.players set active = false where id = '20000000-0000-0000-0000-000000000006';
reset role;
select pg_temp.check(pg_temp.deact('20000000-0000-0000-0000-000000000006') > now() - interval '1 minute', 'Deaktivieren setzt „inaktiv seit“');
update e21_private.player_retention set deactivated_at = '2025-01-01' where player_id = '20000000-0000-0000-0000-000000000006';
set role authenticated;
update public.players set name = 'Paul T.' where id = '20000000-0000-0000-0000-000000000006';
reset role;
select pg_temp.check(pg_temp.deact('20000000-0000-0000-0000-000000000006') = '2025-01-01', 'Bearbeiten eines inaktiven Spielers ändert das Datum nicht');
set role authenticated;
update public.players set active = true where id = '20000000-0000-0000-0000-000000000006';
reset role;
select pg_temp.check(not exists (select 1 from e21_private.player_retention where player_id = '20000000-0000-0000-0000-000000000006'), 'Reaktivieren entfernt das Datum (leere Zeile gelöscht)');

-- D. Notizen ---------------------------------------------------------------------------
set role authenticated;
update public.players set notes = 'Neue Notiz' where id = '20000000-0000-0000-0000-000000000006';
reset role;
select pg_temp.check(pg_temp.noted('20000000-0000-0000-0000-000000000006') > now() - interval '1 minute', 'Notiz anlegen setzt „Notiz geändert“');
update e21_private.player_retention set notes_updated_at = '2025-01-01' where player_id = '20000000-0000-0000-0000-000000000006';
set role authenticated;
update public.players set level = 'Stark' where id = '20000000-0000-0000-0000-000000000006';
update public.players set notes = 'Neue Notiz' where id = '20000000-0000-0000-0000-000000000006';
reset role;
select pg_temp.check(pg_temp.noted('20000000-0000-0000-0000-000000000006') = '2025-01-01', 'Andere Felder oder gleicher Notiztext ändern das Datum nicht');
set role authenticated;
update public.players set notes = 'Geänderte Notiz' where id = '20000000-0000-0000-0000-000000000006';
reset role;
select pg_temp.check(pg_temp.noted('20000000-0000-0000-0000-000000000006') > now() - interval '1 minute', 'Notiztext ändern setzt das Datum neu');
set role authenticated;
update public.players set notes = '  ' where id = '20000000-0000-0000-0000-000000000006';
reset role;
select pg_temp.check(not exists (select 1 from e21_private.player_retention where player_id = '20000000-0000-0000-0000-000000000006'), 'Notiz leeren entfernt das Datum');

-- E. Neue Spieler (App legt über Serverfunktion an, Wiederherstellung ebenso) ---------
insert into public.players(id, team_id, name, active) values ('20000000-0000-0000-0000-0000000000f1','10000000-0000-0000-0000-00000000000a','Neu inaktiv', false);
insert into public.players(id, team_id, name, active, notes) values ('20000000-0000-0000-0000-0000000000f2','10000000-0000-0000-0000-00000000000a','Neu mit Notiz', true, 'x');
insert into public.players(id, team_id, name, active) values ('20000000-0000-0000-0000-0000000000f3','10000000-0000-0000-0000-00000000000a','Neu aktiv', true);
select pg_temp.check(pg_temp.deact('20000000-0000-0000-0000-0000000000f1') is not null, 'Inaktiv angelegter Spieler erhält „inaktiv seit“');
select pg_temp.check(pg_temp.noted('20000000-0000-0000-0000-0000000000f2') is not null and pg_temp.deact('20000000-0000-0000-0000-0000000000f2') is null, 'Neuer Spieler mit Notiz erhält „Notiz geändert“');
select pg_temp.check(not exists (select 1 from e21_private.player_retention where player_id = '20000000-0000-0000-0000-0000000000f3'), 'Neuer aktiver Spieler ohne Notiz ohne Zeile');

-- F. Nutzer können Fristdaten nicht setzen ---------------------------------------------
set role authenticated;
do $$ begin
  update e21_private.player_retention set deactivated_at = null;
  raise exception 'FEHLER: Nutzer konnte Fristdaten ändern';
exception when insufficient_privilege then raise notice 'OK: Nutzer kann Fristdaten nicht ändern'; end $$;
reset role;

-- G. Mannschaftswechsel (D07 Zusatzregel 9) --------------------------------------------
set role authenticated;
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000ca'; -- Vereinsadmin Verein 1
create temp table w1 as select public.e24_transfer_players(array['20000000-0000-0000-0000-000000000001']::uuid[],'10000000-0000-0000-0000-00000000000b') as j;
reset role;
select pg_temp.check(pg_temp.deact('20000000-0000-0000-0000-000000000001') is null, 'Wechsel: alter Eintrag inaktiv, aber kein „inaktiv seit“');
select pg_temp.check(pg_temp.noted('20000000-0000-0000-0000-000000000001') is not null, 'Wechsel: Notiz bleibt beim alten Eintrag, Datum unverändert');
create temp table ids as select (select t.to_player_id from public.player_team_transfers t where t.from_player_id = '20000000-0000-0000-0000-000000000001' order by t.transferred_at desc limit 1) as lena_b;
grant select on ids to authenticated;
select pg_temp.check((select lena_b from ids) is not null and not exists (select 1 from e21_private.player_retention where player_id = (select lena_b from ids)), 'Wechsel: neuer Eintrag in B ohne Fristdaten');
-- Rückkehr nach A
set role authenticated;
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000ca';
select public.e24_transfer_players(array[(select lena_b from ids)]::uuid[],'10000000-0000-0000-0000-00000000000a');
reset role;
select pg_temp.check(pg_temp.deact((select lena_b from ids)) is null, 'Rückkehr: Eintrag in B inaktiv durch Wechsel, kein „inaktiv seit“');
select pg_temp.check((select active from public.players where id = '20000000-0000-0000-0000-000000000001') and pg_temp.deact('20000000-0000-0000-0000-000000000001') is null, 'Rückkehr: alter Eintrag wieder aktiv, kein „inaktiv seit“');

-- H. Spieler löschen -------------------------------------------------------------------
delete from public.players where id = '20000000-0000-0000-0000-0000000000f1';
select pg_temp.check(not exists (select 1 from e21_private.player_retention where player_id = '20000000-0000-0000-0000-0000000000f1'), 'Gelöschter Spieler: Fristdaten entfallen mit');

-- I. Konten ----------------------------------------------------------------------------
delete from public.team_member_roles where user_id = '00000000-0000-0000-0000-0000000000ee' and team_id = '10000000-0000-0000-0000-00000000000a';
select pg_temp.check(pg_temp.ended('00000000-0000-0000-0000-0000000000ee') is null, 'Eine von zwei Rollen entfernt: noch berechtigt, kein Datum');
delete from public.team_member_roles where user_id = '00000000-0000-0000-0000-0000000000ee';
select pg_temp.check(pg_temp.ended('00000000-0000-0000-0000-0000000000ee') > now() - interval '1 minute', 'Letzte Rolle entfernt: „ohne Berechtigung seit“ gesetzt');
update e21_private.account_access_end set access_ended_at = '2025-01-01' where user_id = '00000000-0000-0000-0000-0000000000ee';
insert into public.club_members values ('00000000-0000-0000-0000-0000000000ee','30000000-0000-0000-0000-000000000001');
select pg_temp.check(pg_temp.ended('00000000-0000-0000-0000-0000000000ee') is null, 'Neue Berechtigung entfernt das Datum');
delete from public.club_members where user_id = '00000000-0000-0000-0000-0000000000ee';
select pg_temp.check(pg_temp.ended('00000000-0000-0000-0000-0000000000ee') > now() - interval '1 minute', 'Erneuter Verlust setzt neues Datum');
-- Admin A: Rollen- und Mitgliedszeile wie admin_remove_team_role
delete from public.team_member_roles where user_id = '00000000-0000-0000-0000-0000000000a1';
select pg_temp.check(pg_temp.ended('00000000-0000-0000-0000-0000000000a1') is null, 'Rolle weg, Mannschaftsmitgliedschaft noch da: kein Datum');
delete from public.team_members where user_id = '00000000-0000-0000-0000-0000000000a1';
select pg_temp.check(pg_temp.ended('00000000-0000-0000-0000-0000000000a1') is not null, 'Mannschaftsmitgliedschaft auch weg: Datum gesetzt');
-- frühestes Datum bleibt
update e21_private.account_access_end set access_ended_at = '2025-01-01' where user_id = '00000000-0000-0000-0000-0000000000a1';
-- Zeile ohne Trigger anlegen, danach regulär löschen: Trigger läuft für a1, a1 bleibt ohne Berechtigung
alter table public.global_user_roles disable trigger e21_global_user_roles_track_access;
insert into public.global_user_roles values ('00000000-0000-0000-0000-0000000000a1','x');
alter table public.global_user_roles enable trigger e21_global_user_roles_track_access;
delete from public.global_user_roles where user_id = '00000000-0000-0000-0000-0000000000a1';
select pg_temp.check(pg_temp.ended('00000000-0000-0000-0000-0000000000a1') = '2025-01-01', 'Erneutes Löschen ohne Berechtigung behält das frühere Datum');
-- Superadmin
delete from public.global_user_roles where user_id = '00000000-0000-0000-0000-0000000000a0';
select pg_temp.check(pg_temp.ended('00000000-0000-0000-0000-0000000000a0') is not null, 'Superadmin-Rolle entfernt: Datum gesetzt');
-- Rolle für unbekanntes Konto (kein auth.users-Eintrag): keine Zeile
insert into public.global_user_roles values ('00000000-0000-0000-0000-0000000000ff','x');
delete from public.global_user_roles where user_id = '00000000-0000-0000-0000-0000000000ff';
select pg_temp.check(pg_temp.ended('00000000-0000-0000-0000-0000000000ff') is null, 'Ohne Konto in auth.users keine Zeile');
-- Konto gelöscht
delete from auth.users where id = '00000000-0000-0000-0000-0000000000dd';
select pg_temp.check(pg_temp.ended('00000000-0000-0000-0000-0000000000dd') is null, 'Gelöschtes Konto: Datum entfällt mit');
