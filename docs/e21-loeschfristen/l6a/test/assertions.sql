\set ON_ERROR_STOP on
-- E21 Paket L6a: Prüfungen nach der Migration (isolierte Testumgebung)
\o /dev/null
create or replace function pg_temp.check(cond boolean, msg text) returns void language plpgsql as $$
begin if cond is not true then raise exception 'FEHLER: %', msg; end if; raise notice 'OK: %', msg; end $$;
create or replace function pg_temp.fails(sql text) returns boolean language plpgsql as $$
begin execute sql; return false; exception when others then return true; end $$;
create or replace function pg_temp.fp() returns text language sql as $$
  select md5(string_agg(concat_ws('|', id, notes, photo_path, photo_data, updated_at), ',' order by id)) from public.players $$;
create or replace function pg_temp.p(x text) returns uuid language sql as $$ select ('20000000-0000-0000-0000-0000000006' || x)::uuid $$;

-- Rechte
select pg_temp.check(not has_function_privilege('authenticated', 'e21_private.retention_run_l6a(boolean,jsonb)', 'execute'), 'Nutzer dürfen den Notiz-Lauf nicht aufrufen');
select pg_temp.check(not has_function_privilege('service_role', 'e21_private.retention_run_l6a(boolean,jsonb)', 'execute'), 'service_role darf den Notiz-Lauf nicht aufrufen');
select pg_temp.check(not has_function_privilege('authenticated', 'public.e21_l6a_photo_plan(boolean,jsonb)', 'execute'), 'Nutzer dürfen den Foto-Plan nicht aufrufen');
select pg_temp.check(not has_function_privilege('anon', 'public.e21_l6a_photo_plan(boolean,jsonb)', 'execute'), 'anon darf den Foto-Plan nicht aufrufen');
select pg_temp.check(not has_function_privilege('authenticated', 'public.e21_l6a_photo_finish(jsonb,text[],jsonb,integer)', 'execute'), 'Nutzer dürfen den Foto-Abschluss nicht aufrufen');
select pg_temp.check(has_function_privilege('service_role', 'public.e21_l6a_photo_plan(boolean,jsonb)', 'execute')
  and has_function_privilege('service_role', 'public.e21_l6a_photo_finish(jsonb,text[],jsonb,integer)', 'execute'), 'nur die Edge Function (service_role) darf Plan und Abschluss aufrufen');
select pg_temp.check(pg_temp.fails($q$delete from storage.objects where name like '%/alt.jpg'$q$), 'Testumgebung: Dateien lassen sich wie in DEV nicht per SQL löschen');

-- Trockenläufe
create temp table vorher as select pg_temp.fp() as f, (select count(*) from storage.objects) as o;
select pg_temp.check(e21_private.retention_run_l6a() = '{"notiz_faellig": 2, "foto_altspalte_faellig": 1}', 'Trockenlauf Notizen/eingebettete Fotos zählt richtig');
select pg_temp.check((select mode = 'dry_run' and counts->>'paket' = 'L6a' from e21_private.retention_runs order by id desc limit 1), 'Trockenlauf protokolliert');
select pg_temp.check(public.e21_l6a_photo_plan() = '{"counts": {"foto_datei_faellig": 2, "foto_verwaist": 1}}', 'Trockenlauf Fotodateien zählt richtig und liefert keine Pfade');
select pg_temp.check((select mode = 'dry_run' and counts->>'paket' = 'L6a-Fotos' from e21_private.retention_runs order by id desc limit 1), 'Foto-Trockenlauf protokolliert');
select pg_temp.check(pg_temp.fp() = (select f from vorher), 'Trockenläufe ändern keine Spieler');

-- Echter Lauf nur mit freigegebenen Zahlen
select pg_temp.check(pg_temp.fails('select e21_private.retention_run_l6a(true)'), 'Notiz-Lauf ohne Freigabe-Zahlen bricht ab');
select pg_temp.check(pg_temp.fails($q$select e21_private.retention_run_l6a(true, '{"notiz_faellig": 3, "foto_altspalte_faellig": 1}')$q$), 'Notiz-Lauf mit abweichender Zahl bricht ab');
select pg_temp.check(pg_temp.fails('select e21_private.retention_run_l6a(null)'), 'p_live leer bricht ab');
select pg_temp.check(pg_temp.fails($q$select public.e21_l6a_photo_plan(true, '{"foto_datei_faellig": 2, "foto_verwaist": 0}')$q$), 'Foto-Plan mit abweichender Zahl bricht ab');
select pg_temp.check(pg_temp.fails('select public.e21_l6a_photo_plan(true)'), 'Foto-Plan ohne Freigabe-Zahlen bricht ab');
select pg_temp.check(pg_temp.fp() = (select f from vorher), 'Abgebrochene Läufe ändern nichts');

select pg_temp.check(e21_private.retention_run_l6a(true, '{"notiz_faellig": 2, "foto_altspalte_faellig": 1}') = '{"notiz_faellig": 2, "foto_altspalte_faellig": 1}', 'Notiz-Lauf mit freigegebenen Zahlen');
select pg_temp.check((select notes is null from public.players where id = pg_temp.p('a1')) and (select notes is null from public.players where id = pg_temp.p('a2')), 'Fällige Notizen geleert (inaktiv 40 Tage; 13 Monate unverändert)');
select pg_temp.check((select count(*) from public.players where id in (pg_temp.p('a3'), pg_temp.p('a4'), pg_temp.p('a5'), pg_temp.p('b1')) and notes is not null) = 4, 'Nicht fällige oder gesperrte Notizen bleiben (11 Monate, 29 Tage, Spieler- und Mannschaftssperre)');
select pg_temp.check((select notes = 'A-Notiz' from public.players where id = '20000000-0000-0000-0000-000000000001'), 'Notiz eines aktiven Spielers mit frischem Datum bleibt');
select pg_temp.check((select photo_data is null from public.players where id = pg_temp.p('a7'))
  and (select photo_data is not null from public.players where id = '20000000-0000-0000-0000-000000000001'), 'Eingebettetes Foto nur beim Ausgeschiedenen geleert');
select pg_temp.check((select updated_at > now() - interval '1 minute' from public.players where id = pg_temp.p('a1'))
  and (select updated_at < now() - interval '49 days' from public.players where id = pg_temp.p('a3')), 'Änderungsdatum nur bei geleerten Spielern neu (keine Rückkehr aus älterer Sicherung)');
select pg_temp.check((select notes_updated_at is null from e21_private.player_retention where player_id = pg_temp.p('a1')), 'Fristdatum der Notiz entfernt (L1)');
select pg_temp.check((select photo_path is not null from public.players where id = pg_temp.p('a1')), 'Notiz-Lauf lässt Fotodateien unberührt');
select pg_temp.check((select mode = 'live' and counts->>'paket' = 'L6a' and counts::text !~ '0000-0000' from e21_private.retention_runs order by id desc limit 1), 'Echter Lauf protokolliert nur Anzahlen');
select pg_temp.check(e21_private.retention_run_l6a() = '{"notiz_faellig": 0, "foto_altspalte_faellig": 0}', 'Zweiter Lauf findet nichts mehr');

-- Fotodateien: Plan, Dateien löschen (Edge Function), Abschluss
create temp table plan as select public.e21_l6a_photo_plan(true, '{"foto_datei_faellig": 2, "foto_verwaist": 1}') as j;
select pg_temp.check((select j->'players' = jsonb_build_array(
    jsonb_build_object('id', pg_temp.p('a1'), 'path', '10000000-0000-0000-0000-00000000000a/20000000-0000-0000-0000-0000000006a1/f.jpg'),
    jsonb_build_object('id', pg_temp.p('a9'), 'path', '10000000-0000-0000-0000-00000000000a/20000000-0000-0000-0000-0000000006a9/f.jpg')) from plan),
  'Plan nennt genau die fälligen Spielerfotos (nicht: 29 Tage, aktiv, gesperrt)');
select pg_temp.check((select j->'orphans' = '["10000000-0000-0000-0000-00000000000a/20000000-0000-0000-0000-000000000099/alt.jpg"]' from plan),
  'Plan nennt genau die verwaiste Datei (nicht: zu jung, gesperrte Mannschaft/Spieler, anderer Speicher)');
-- Zwischen Plan und Abschluss lädt jemand für N9 ein neues Foto hoch
update public.players set photo_path = '10000000-0000-0000-0000-00000000000a/20000000-0000-0000-0000-0000000006a9/neu.jpg' where id = pg_temp.p('a9');
select pg_temp.check(public.e21_l6a_photo_finish((select j->'players' from plan), array(select jsonb_array_elements_text(j->'orphans') from plan),
    (select j->'counts' from plan), 0)
  = '{"foto_fehler": 0, "foto_verweise_geleert": 1, "foto_dateien_geloescht": 2, "foto_verwaist_geloescht": 1}', 'Abschluss meldet Anzahlen');
select pg_temp.check((select photo_path is null from public.players where id = pg_temp.p('a1')), 'Verweis auf gelöschtes Foto geleert');
select pg_temp.check((select photo_path like '%/neu.jpg' from public.players where id = pg_temp.p('a9')), 'Neu hochgeladenes Foto bleibt');
select pg_temp.check((select count(*) from public.players where id in (pg_temp.p('a4'), pg_temp.p('a5'), pg_temp.p('a8'), pg_temp.p('b1')) and photo_path is not null) = 4, 'Andere Fotoverweise bleiben');
select pg_temp.check((select mode = 'live' and counts->>'paket' = 'L6a-Fotos' and error is null and counts::text !~ '0000-0000' and counts::text !~ '\.jpg'
  from e21_private.retention_runs order by id desc limit 1), 'Foto-Lauf protokolliert nur Anzahlen, ohne Kennungen und Pfade');
select pg_temp.check((public.e21_l6a_photo_finish('[]', '{}', '{}', 3))->>'foto_fehler' = '3', 'Abschluss meldet fehlgeschlagene Dateien');
select pg_temp.check((select error = 'Dateien nicht gelöscht: 3' from e21_private.retention_runs order by id desc limit 1), 'Fehlgeschlagene Dateien werden im Protokoll vermerkt');
select pg_temp.check(pg_temp.fails($q$select public.e21_l6a_photo_finish(null, '{}', '{}', 0)$q$) and pg_temp.fails($q$select public.e21_l6a_photo_finish('{}', '{}', '{}', 0)$q$)
  and pg_temp.fails($q$select public.e21_l6a_photo_finish('[]', '{}', '{}', -1)$q$), 'Unvollständiger Abschluss bricht ab');
\o
