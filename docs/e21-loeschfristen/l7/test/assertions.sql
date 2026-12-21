\set ON_ERROR_STOP on
-- E21 Paket L7: Prüfungen nach der Migration (isolierte Testumgebung)
\o /dev/null
create or replace function pg_temp.check(cond boolean, msg text) returns void language plpgsql as $$
begin if cond is not true then raise exception 'FEHLER: %', msg; end if; raise notice 'OK: %', msg; end $$;
create or replace function pg_temp.fails(sql text) returns boolean language plpgsql as $$
begin execute sql; return false; exception when others then return true; end $$;
create or replace function pg_temp.err(sql text) returns text language plpgsql as $$
begin execute sql; return null; exception when others then return sqlerrm; end $$;
create or replace function pg_temp.u(x text) returns uuid language sql as $$ select ('00000000-0000-0000-0000-000000000' || x)::uuid $$;
create or replace function pg_temp.fp() returns text language sql as $$
  select md5(concat_ws('#',
    (select string_agg(id::text, ',' order by id) from auth.users),
    (select string_agg(concat_ws('|', id, avatar_url), ',' order by id) from public.profiles),
    (select string_agg(name, ',' order by name) from storage.objects),
    (select string_agg(concat_ws('|', id, changed_by), ',' order by id) from public.training_suspension_audit),
    (select string_agg(concat_ws('|', attempt_id, actor_user_id), ',' order by attempt_id) from ap_br02_private.restore_attempts))) $$;

-- Rechte
select pg_temp.check(not has_function_privilege('authenticated', 'public.e21_l7_plan(boolean,jsonb)', 'execute')
  and not has_function_privilege('anon', 'public.e21_l7_plan(boolean,jsonb)', 'execute'), 'Nutzer und anon dürfen den Plan nicht aufrufen');
select pg_temp.check(not has_function_privilege('authenticated', 'public.e21_l7_finish(uuid[],integer,text[],jsonb,integer)', 'execute'), 'Nutzer dürfen den Abschluss nicht aufrufen');
select pg_temp.check(has_function_privilege('service_role', 'public.e21_l7_plan(boolean,jsonb)', 'execute')
  and has_function_privilege('service_role', 'public.e21_l7_finish(uuid[],integer,text[],jsonb,integer)', 'execute'), 'service_role darf Plan und Abschluss aufrufen');
select pg_temp.check(not has_function_privilege('service_role', 'e21_private.l7_account_due(uuid)', 'execute')
  and not has_table_privilege('service_role', 'e21_private.l7_deleting', 'insert')
  and not has_table_privilege('authenticated', 'e21_private.l7_deleting', 'insert'), 'Löschliste und Fälligkeitsprüfung nur für das System');
select pg_temp.check(not has_schema_privilege('authenticated', 'e21_private', 'usage'), 'Nutzer erhalten kein Recht auf das Schema e21_private');

-- Schutz der Protokolle bleibt außerhalb der Löschung voll wirksam
select pg_temp.check(pg_temp.fails($q$update public.training_suspension_audit set changed_by = null where changed_by = '00000000-0000-0000-0000-000000000707'$q$), 'Verweis leeren ohne Löschung bleibt verboten');
select pg_temp.check(pg_temp.fails($q$update public.training_suspension_audit set reason = 'x' where changed_by = '00000000-0000-0000-0000-000000000707'$q$), 'Inhalt ändern bleibt verboten');
select pg_temp.check(pg_temp.fails($q$delete from public.training_suspension_audit where changed_by = '00000000-0000-0000-0000-000000000707'$q$), 'Löschen bleibt verboten');
select pg_temp.check(pg_temp.fails('truncate public.training_suspension_audit'), 'Alles leeren bleibt verboten');
select pg_temp.check(pg_temp.err($q$update public.team_season_closure_audit set closed_by = null$q$) like '%append-only%', 'Fehlermeldung der Schutzfunktion unverändert');
-- auch mit Eintrag in der Löschliste: nur genau „Verweis auf dieses Konto leeren“ ist erlaubt
create temp table r1 as select pg_temp.fails($q$do $d$ begin
  insert into e21_private.l7_deleting values (txid_current(), '00000000-0000-0000-0000-000000000707');
  update public.training_suspension_audit set changed_by = null, reason = 'x' where changed_by = '00000000-0000-0000-0000-000000000707';
end $d$$q$) as f;
select pg_temp.check((select f from r1), 'Ausnahmeweg erlaubt keine weitere Änderung im selben Schritt');
create temp table r2 as select pg_temp.fails($q$do $d$ begin
  insert into e21_private.l7_deleting values (txid_current() + 1, '00000000-0000-0000-0000-000000000707');
  update public.training_suspension_audit set changed_by = null where changed_by = '00000000-0000-0000-0000-000000000707';
end $d$$q$) as f;
select pg_temp.check((select f from r2), 'Ausnahmeweg gilt nur in der eigenen Transaktion');
select pg_temp.check((select count(*) from e21_private.l7_deleting) = 0 and (select count(*) from public.training_suspension_audit where changed_by = pg_temp.u('707')) = 1, 'Abgelehnte Versuche hinterlassen nichts');
-- als Nutzer: gleiche Meldung wie bisher (kein Rechtefehler der neuen Bedingung)
grant select, update on public.training_suspension_audit to authenticated;
set role authenticated;
select pg_temp.check(pg_temp.err($q$update public.training_suspension_audit set changed_by = null$q$) like 'E05 suspension audit is append-only%', 'Nutzer erhalten beim Ändern weiter die Meldung der Schutzfunktion');
reset role;
revoke select, update on public.training_suspension_audit from authenticated;

-- Trockenlauf
create temp table vorher as select pg_temp.fp() as f;
select pg_temp.check(public.e21_l7_plan() = '{"counts": {"konto_faellig": 3, "konto_unklar": 2, "profilbild_konto": 3, "profilbild_verwaist": 2}}', 'Trockenlauf zählt richtig und liefert keine Kennungen');
select pg_temp.check((select mode = 'dry_run' and counts->>'paket' = 'L7' from e21_private.retention_runs order by id desc limit 1), 'Trockenlauf protokolliert');
select pg_temp.check((select counts::text not like '%0000-0000%' from e21_private.retention_runs order by id desc limit 1), 'Protokoll ohne Kennungen');
select pg_temp.check(pg_temp.fp() = (select f from vorher), 'Trockenlauf ändert nichts');

-- Echter Lauf nur mit freigegebenen Zahlen
select pg_temp.check(pg_temp.fails('select public.e21_l7_plan(true)'), 'Plan ohne Freigabe-Zahlen bricht ab');
select pg_temp.check(pg_temp.fails($q$select public.e21_l7_plan(true, '{"konto_faellig": 2, "konto_unklar": 2, "profilbild_konto": 3, "profilbild_verwaist": 2}')$q$), 'Plan mit abweichender Zahl bricht ab');
select pg_temp.check(pg_temp.fails('select public.e21_l7_plan(null)'), 'p_live leer bricht ab');
select pg_temp.check(pg_temp.fails('select public.e21_l7_finish(null, 0, null, $${}$$, 0)'), 'Abschluss ohne Konten-Liste bricht ab');

create temp table plan as select public.e21_l7_plan(true, '{"konto_faellig": 3, "konto_unklar": 2, "profilbild_konto": 3, "profilbild_verwaist": 2}') as p;
select pg_temp.check((select array_agg(a->>'id' order by a->>'id') from plan, jsonb_array_elements(p->'accounts') a)
  = array[pg_temp.u('701')::text, pg_temp.u('709')::text, pg_temp.u('710')::text], 'Plan nennt genau die fälligen Konten (nicht: 29 Tage, gesperrt, Superadmin-Sicherung, ohne Datum, Einladung, aktiv, Superadmin)');
select pg_temp.check((select jsonb_array_length(a->'files') from plan, jsonb_array_elements(p->'accounts') a where a->>'id' = pg_temp.u('701')::text) = 2, 'Plan nennt alle Bilder im Ordner des Kontos (aktuell und ersetzt)');
select pg_temp.check((select p->'orphans' from plan) = jsonb_build_array(pg_temp.u('707')::text || '/avatar-1700000000004.jpg', '0000aaaa-0000-0000-0000-000000000000/avatar-1700000000007.png'),
  'Ersetzte Bilder: nur älter als 30 Tage, ohne Verweis, nicht gesperrt, nicht anderer Speicher');

-- Edge Function nachgestellt: Dateien über die Speicher-Schnittstelle löschen
alter table storage.objects disable trigger protect_objects_delete;
delete from storage.objects where bucket_id = 'profile-avatars'
   and (name in (select jsonb_array_elements_text(a->'files') from plan, jsonb_array_elements(p->'accounts') a)
     or name in (select jsonb_array_elements_text(p->'orphans') from plan));
alter table storage.objects enable trigger protect_objects_delete;
-- zwischen Plan und Abschluss wird 710 wieder Mitglied
insert into public.team_member_roles values ('10000000-0000-0000-0000-00000000000a', pg_temp.u('710'), 'trainer');

create temp table fin as select public.e21_l7_finish(array[pg_temp.u('701'), pg_temp.u('709'), pg_temp.u('710')], 3,
  array[pg_temp.u('707')::text || '/avatar-1700000000004.jpg', '0000aaaa-0000-0000-0000-000000000000/avatar-1700000000007.png'],
  (select p->'counts' from plan), 0) as r;
select pg_temp.check((select r from fin) = '{"fehler": 0, "konto_geloescht": 2, "konto_uebersprungen": 1, "profilbild_konto_geloescht": 3, "profilbild_verwaist_geloescht": 2}', 'Abschluss: 2 Konten gelöscht, 1 übersprungen');
select pg_temp.check(not exists (select 1 from auth.users where id in (pg_temp.u('701'), pg_temp.u('709')))
  and not exists (select 1 from public.profiles where id in (pg_temp.u('701'), pg_temp.u('709'))), 'Fällige Konten und Profile gelöscht');
select pg_temp.check((select count(*) from auth.users where id in (pg_temp.u('702'), pg_temp.u('703'), pg_temp.u('704'), pg_temp.u('705'), pg_temp.u('706'), pg_temp.u('707'), pg_temp.u('708'), pg_temp.u('710'))) = 8, 'Alle anderen Konten bleiben');
select pg_temp.check(exists (select 1 from public.team_member_roles where user_id = pg_temp.u('710'))
  and (select avatar_url is null from public.profiles where id = pg_temp.u('710')), 'Übersprungenes Konto bleibt; Verweis auf sein gelöschtes Bild ist leer');
select pg_temp.check((select avatar_url from public.profiles where id = pg_temp.u('707')) = pg_temp.u('707')::text || '/avatar-1700000000003.jpg'
  and (select count(*) from storage.objects where name like pg_temp.u('707')::text || '/%') = 2, 'Aktives Konto: aktuelles und junges ersetztes Bild bleiben');
select pg_temp.check(not exists (select 1 from e21_private.l7_deleting), 'Löschliste nach dem Lauf leer');

-- Spuren: Daten bleiben, Verweis leer
select pg_temp.check((select count(*) from public.team_season_closure_audit where closed_by is null) >= 1
  and not exists (select 1 from public.team_season_closure_audit where closed_by = pg_temp.u('701')), 'Saisonabschluss-Protokoll bleibt, Verweis leer');
select pg_temp.check((select changed_by is null from public.matchday_early_suspension_reset_audit where action = 'created' and changed_by is null limit 1)
  and not exists (select 1 from public.matchday_early_suspension_reset_audit where changed_by = pg_temp.u('701')), 'Protokoll Sperr-Rücksetzungen bleibt, Verweis leer');
select pg_temp.check((select changed_by is null and changed_by_snapshot = 'Konto 701' from public.matchday_nomination_reminder_audit where reminder_id = '52000000-0000-0000-0000-000000000701'),
  'Vormerkungs-Protokoll bleibt, Verweis leer, Namenskopie bleibt bis zur eigenen Frist');
select pg_temp.check((select changed_by is null and changed_by_snapshot = 'Konto 701' from public.training_behavior_event_audit where event_id = '51000000-0000-0000-0000-000000000701'), 'Ereignis-Protokoll bleibt, Verweis leer');
select pg_temp.check((select count(*) from public.training_suspension_audit where changed_by is null and changed_by_snapshot = 'Konto 701') = 1
  and (select count(*) from public.training_suspension_audit where changed_by = pg_temp.u('707')) = 1, 'Sperren-Protokoll: nur der Verweis des gelöschten Kontos leer');
select pg_temp.check((select transferred_by is null from public.player_team_transfers where player_name = 'Test Spieler' and from_team_name = 'U11 A' limit 1), 'Wechselprotokoll bleibt, Verweis leer');
select pg_temp.check((select created_by is null from public.training_suspensions where source_event_id = '51000000-0000-0000-0000-000000000701'), 'Sperre bleibt, „angelegt von“ leer');
select pg_temp.check(not exists (select 1 from public.training_trainers where user_id = pg_temp.u('701'))
  and exists (select 1 from public.trainings where id = '50000000-0000-0000-0000-000000000701'), 'Training bleibt, Trainer-Eintrag entfällt (L7-F3)');
select pg_temp.check((select count(*) from ap_br02_private.restore_receipts where actor_user_id is null) = 2
  and (select actor_user_id is null from ap_br02_private.restore_attempts where attempt_id = '61000000-0000-0000-0000-000000000701'), 'Wiederherstellungs-Protokolle bleiben ohne Verweis (L7-F5)');
select pg_temp.check(exists (select 1 from public.user_notifications where recipient_id = '00000000-0000-0000-0000-0000000000a1' and actor_id is null), 'Benachrichtigung bleibt, Auslöser leer');
select pg_temp.check(exists (select 1 from public.team_role_change_log where actor_user_id = pg_temp.u('701')), 'Rollenprotokoll (ohne Verknüpfung) bleibt und läuft mit 12 Monaten ab (L4)');
select pg_temp.check(pg_temp.fails($q$update public.training_suspension_audit set changed_by = '00000000-0000-0000-0000-000000000707' where changed_by is null$q$), 'Geleerter Verweis kann nicht neu gesetzt werden');

-- Protokoll und zweiter Lauf
select pg_temp.check((select mode = 'live' and error is null and (counts->>'konto_geloescht')::int = 2 and counts->>'paket' = 'L7'
  and counts::text not like '%0000-0000%' from e21_private.retention_runs order by id desc limit 1), 'Echter Lauf protokolliert (nur Anzahlen)');
select pg_temp.check(public.e21_l7_plan() = '{"counts": {"konto_faellig": 0, "konto_unklar": 2, "profilbild_konto": 0, "profilbild_verwaist": 0}}', 'Zweiter Lauf findet nichts mehr zum Löschen');
create temp table f2 as select public.e21_l7_finish('{}', 0, '{}', '{"x": 1}', 2) as r;
select pg_temp.check((select error = 'Dateien nicht gelöscht: 2' from e21_private.retention_runs order by id desc limit 1), 'Fehlgeschlagene Dateien werden im Protokoll vermerkt');

-- L4 läuft weiter (Wiederherstellungs-Protokolle ohne Verweis)
select pg_temp.check((e21_private.retention_run_l4() ->> 'protokoll_12m_wiederherstellung_versuche') = '0', 'L4-Trockenlauf läuft mit leeren Verweisen');
\o
