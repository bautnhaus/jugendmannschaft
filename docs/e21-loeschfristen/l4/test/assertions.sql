\set ON_ERROR_STOP on
-- E21 Paket L4: Prüfungen nach der Migration (isolierte Testumgebung)
\o /dev/null
create or replace function pg_temp.check(cond boolean, msg text) returns void language plpgsql as $$
begin if cond is not true then raise exception 'FEHLER: %', msg; end if; raise notice 'OK: %', msg; end $$;
create or replace function pg_temp.fp() returns text language sql as $$
  select concat_ws('/', (select count(*) from auth.users), (select count(*) from public.profiles), (select count(*) from public.club_members),
    (select count(*) from public.club_member_roles), (select count(*) from public.team_members), (select count(*) from public.team_member_roles),
    (select count(*) from public.user_notifications), (select count(*) from public.team_role_change_log),
    (select count(*) from ap_br02_private.restore_receipts), (select count(*) from ap_br02_private.restore_attempts),
    (select count(*) from e22_private.purge_runs), (select count(*) from public.players), (select count(*) from public.trainings),
    (select count(*) from public.training_trainers), (select count(*) from e21_private.deleted_records)) $$;
create or replace function pg_temp.fails(sql text) returns boolean language plpgsql as $$
begin execute sql; return false; exception when others then return true; end $$;

-- Rechte
select pg_temp.check(not has_function_privilege('authenticated', 'e21_private.retention_run_l4(boolean,jsonb)', 'execute'), 'Nutzer dürfen den Lauf nicht aufrufen');
select pg_temp.check(not has_function_privilege('anon', 'e21_private.retention_run_l4(boolean,jsonb)', 'execute'), 'anon darf den Lauf nicht aufrufen');
select pg_temp.check(not has_function_privilege('service_role', 'e21_private.retention_run_l4(boolean,jsonb)', 'execute'), 'service_role darf den Lauf nicht aufrufen');
select pg_temp.check(not has_function_privilege('authenticated', 'e21_private.l4_account_has_traces(uuid)', 'execute'), 'Nutzer dürfen die Spurenprüfung nicht aufrufen');

-- Trockenlauf
create temp table soll as select '{"einladung_90t_loeschbar": 1, "einladung_unklar": 5,
  "protokoll_12m_wiederherstellung_versuche": 1, "protokoll_12m_wiederherstellung_belege": 2,
  "protokoll_12m_rollenaenderungen": 1, "protokoll_12m_e22_laeufe": 1, "protokoll_12m_e21_laeufe": 1}'::jsonb as c;
create temp table vorher as select pg_temp.fp() as f,
  (select array_agg(id order by id) from auth.users where id::text not like '00000000-0000-0000-0000-0000000004%') as bestand;
select pg_temp.check(e21_private.retention_run_l4() = (select c from soll), 'Trockenlauf zählt jede Kategorie richtig');
select pg_temp.check(e21_private.retention_run_l4(false) = (select c from soll), 'Trockenlauf mit false ebenso');
select pg_temp.check(pg_temp.fp() = (select f from vorher), 'Trockenlauf ändert keine Daten');
select pg_temp.check((select mode = 'dry_run' and counts->>'paket' = 'L4' and counts ? 'einladung_unklar' and counts::text !~ '0000-0000-0000'
  from e21_private.retention_runs order by id desc limit 1), 'Trockenlauf protokolliert nur Anzahlen');

-- Echter Lauf nur mit freigegebenen Zahlen
select pg_temp.check(pg_temp.fails('select e21_private.retention_run_l4(true)'), 'Echter Lauf ohne Freigabe-Zahlen bricht ab');
select pg_temp.check(pg_temp.fails($q$select e21_private.retention_run_l4(true, (select c || '{"einladung_90t_loeschbar": 2}' from soll))$q$), 'Echter Lauf mit abweichender Zahl bricht ab');
select pg_temp.check(pg_temp.fails('select e21_private.retention_run_l4(null)'), 'p_live leer bricht ab');
select pg_temp.check(pg_temp.fp() = (select f from vorher), 'Abgebrochene Läufe löschen nichts');

select pg_temp.check(e21_private.retention_run_l4(true, (select c from soll)) = (select c from soll), 'Echter Lauf mit freigegebenen Zahlen');

-- Einladung 401 weg, mit allem, was dazugehört
select pg_temp.check(not exists (select 1 from auth.users where id = '00000000-0000-0000-0000-000000000401'), 'Fällige Einladung: Konto gelöscht');
select pg_temp.check(not exists (select 1 from public.profiles where id = '00000000-0000-0000-0000-000000000401')
  and not exists (select 1 from public.club_members where user_id = '00000000-0000-0000-0000-000000000401')
  and not exists (select 1 from public.club_member_roles where user_id = '00000000-0000-0000-0000-000000000401')
  and not exists (select 1 from public.team_members where user_id = '00000000-0000-0000-0000-000000000401')
  and not exists (select 1 from public.team_member_roles where user_id = '00000000-0000-0000-0000-000000000401')
  and not exists (select 1 from public.user_team_context where user_id = '00000000-0000-0000-0000-000000000401')
  and not exists (select 1 from public.user_notifications where recipient_id = '00000000-0000-0000-0000-000000000401')
  and not exists (select 1 from e21_private.account_access_end where user_id = '00000000-0000-0000-0000-000000000401'),
  'Profil, Zuordnungen, Rollen (auch ohne Fremdschlüssel), Kontext, Benachrichtigung, Fristdatum mitgelöscht');
select pg_temp.check(exists (select 1 from public.team_role_change_log where affected_user_id = '00000000-0000-0000-0000-000000000401'),
  'Rollenprotokoll als Betroffener bleibt (läuft mit 12 Monaten ab)');
-- alle anderen Konten bleiben
select pg_temp.check((select count(*) from auth.users where id::text like '00000000-0000-0000-0000-0000000004%') = 12, 'Alle anderen Test-Konten bleiben (nicht fällig, angenommen, angemeldet, gesperrt, Superadmin, Spuren, nie eingeladen)');
select pg_temp.check((select array_agg(id order by id) from auth.users where id::text not like '00000000-0000-0000-0000-0000000004%')
  = (select bestand from vorher), 'Bestehende Konten unberührt');
select pg_temp.check(exists (select 1 from public.training_trainers where user_id = '00000000-0000-0000-0000-000000000408'), 'Spur Trainer am Termin bleibt');
select pg_temp.check(exists (select 1 from public.team_members where user_id = '00000000-0000-0000-0000-000000000406'), 'Zuordnung in gesperrter Mannschaft bleibt');

-- Protokolle
select pg_temp.check((select array_agg(preview_id::text order by preview_id) from ap_br02_private.restore_receipts)
  = array['60000000-0000-0000-0000-000000000002','60000000-0000-0000-0000-000000000004','60000000-0000-0000-0000-000000000005'],
  'Belege: fällige weg; mit jüngerem Versuch, neuer und gesperrter bleiben');
select pg_temp.check((select array_agg(attempt_id::text order by attempt_id) from ap_br02_private.restore_attempts)
  = array['70000000-0000-0000-0000-000000000002','70000000-0000-0000-0000-000000000005'], 'Versuche: fälliger weg; jüngerer und gesperrter bleiben');
select pg_temp.check(not exists (select 1 from public.team_role_change_log where changed_at < now() - interval '12 months' and team_id = '10000000-0000-0000-0000-00000000000a')
  and exists (select 1 from public.team_role_change_log where changed_at < now() - interval '12 months' and team_id = '10000000-0000-0000-0000-00000000000e'),
  'Rollenprotokoll: alter Eintrag weg, gesperrte Mannschaft bleibt');
select pg_temp.check((select count(*) from e22_private.purge_runs) = 1 and not exists (select 1 from e22_private.purge_runs where ran_at < now() - interval '12 months'), 'E22-Lauf alt weg, neu bleibt');
select pg_temp.check(not exists (select 1 from e21_private.retention_runs where ran_at < now() - interval '12 months'), 'E21-Lauf alt weg');
select pg_temp.check((select mode = 'live' and counts->>'paket' = 'L4' from e21_private.retention_runs order by id desc limit 1), 'Echter Lauf protokolliert (live)');
select pg_temp.check((select count(*) from e21_private.deleted_records) = 0, 'Löschliste bleibt leer');

-- Zweiter Lauf: nichts mehr fällig
select pg_temp.check(e21_private.retention_run_l4() = (select c || '{"einladung_90t_loeschbar": 0, "protokoll_12m_wiederherstellung_versuche": 0,
  "protokoll_12m_wiederherstellung_belege": 0, "protokoll_12m_rollenaenderungen": 0, "protokoll_12m_e22_laeufe": 0, "protokoll_12m_e21_laeufe": 0}' from soll),
  'Zweiter Trockenlauf: nichts mehr fällig, Spuren weiter gezählt');

-- Sperre aufheben wirkt
update e21_private.legal_holds set released_at = now() where scope_id = '00000000-0000-0000-0000-000000000405';
select pg_temp.check((e21_private.retention_run_l4()->>'einladung_90t_loeschbar')::int = 1, 'Aufgehobene Sperre: Konto wird fällig');
