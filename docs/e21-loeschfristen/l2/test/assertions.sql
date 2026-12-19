\set ON_ERROR_STOP on
-- E21 Paket L2: Prüfungen nach der Migration (isolierte Testumgebung)
create or replace function pg_temp.check(cond boolean, msg text) returns void language plpgsql as $$
begin if cond is not true then raise exception 'FEHLER: %', msg; end if; raise notice 'OK: %', msg; end $$;
create or replace function pg_temp.fingerprint() returns text language sql as $$
  select concat_ws('/', (select count(*) from public.players), (select count(*) from public.trainings), (select count(*) from public.matchdays),
    (select count(*) from public.attendance), (select count(*) from public.training_responses), (select count(*) from public.matchday_players),
    (select count(*) from public.training_behavior_events), (select count(*) from public.training_suspensions), (select count(*) from auth.users),
    (select count(*) from e21_private.player_retention), (select count(*) from e21_private.account_access_end),
    (select count(*) from ap_br02_private.restore_receipts), (select count(*) from e22_private.purge_runs),
    (select count(*) from public.players where photo_path is not null), (select count(*) from public.players where coalesce(btrim(notes),'') <> '')) $$;

-- A. Struktur und Rechte --------------------------------------------------------------
select pg_temp.check((select count(*) from pg_tables where schemaname = 'e21_private') = 5, '5 Tabellen in e21_private (2 aus L1, 3 aus L2)');
select pg_temp.check(not has_function_privilege('authenticated','e21_private.retention_dry_run()','execute')
  and not has_function_privilege('anon','e21_private.retention_dry_run()','execute'), 'Trockenlauf nicht für Nutzer ausführbar');
select pg_temp.check((select count(*) from e21_private.retention_runs) = 0 and (select count(*) from e21_private.deleted_records) = 0, 'Protokoll und Liste gelöschter Kennungen anfangs leer');
set role authenticated;
do $$ begin
  perform e21_private.retention_dry_run();
  raise exception 'FEHLER: Nutzer konnte Trockenlauf starten';
exception when insufficient_privilege then raise notice 'OK: Nutzer kann den Trockenlauf nicht starten'; end $$;
reset role;

-- B. Sperren anlegen; ein altes Protokoll ------------------------------------------
insert into e21_private.legal_holds(scope_type, scope_id, reason) values
  ('team',   '10000000-0000-0000-0000-00000000000b', 'Test: Mannschaft gesperrt'),
  ('player', '20000000-0000-0000-0000-0000000000c3', 'Test: Spieler gesperrt'),
  ('user',   '00000000-0000-0000-0000-0000000000e6', 'Test: Konto gesperrt');
insert into e21_private.legal_holds(scope_type, scope_id, reason, released_at) values
  ('player', '20000000-0000-0000-0000-0000000000c1', 'Test: aufgehoben', now());
do $$ begin
  insert into e21_private.legal_holds(scope_type, scope_id, reason) values ('player', gen_random_uuid(), '');
  raise exception 'FEHLER: Sperre ohne Grund angelegt';
exception when check_violation then raise notice 'OK: Sperre braucht einen Grund'; end $$;
insert into e21_private.retention_runs(ran_at, mode, duration_ms, counts) values (now() - interval '13 months', 'dry_run', 1, '{}');

-- C. Trockenlauf ----------------------------------------------------------------------
create temp table fp_before as select pg_temp.fingerprint() as fp;
create temp table r1 as select e21_private.retention_dry_run() as c;
select pg_temp.check(pg_temp.fingerprint() = (select fp from fp_before), 'Trockenlauf ändert keine Daten');
create or replace function pg_temp.n(k text) returns bigint language sql as $$ select (c ->> k)::bigint from r1 $$;
select pg_temp.check(pg_temp.n('training_2j_trainings') = 2,        'Training: 2 fällig (Saisonende > 2 Jahre); offene, jüngere und gesperrte Mannschaft nicht');
select pg_temp.check(pg_temp.n('training_2j_anwesenheiten') = 2,    'Training: 2 Anwesenheiten fällig');
select pg_temp.check(pg_temp.n('training_2j_rueckmeldungen') = 1,   'Training: 1 Rückmeldung fällig');
select pg_temp.check(pg_temp.n('training_2j_trainer') = 1,          'Training: 1 Trainer-Eintrag fällig');
select pg_temp.check(pg_temp.n('unklar_trainings_ohne_saison') = 1, 'Training ohne Saison als „unklar“ gezählt, nicht als fällig');
select pg_temp.check(pg_temp.n('spieltag_3j_spieltage') = 1,        'Spieltag: 1 fällig (Saisonende > 3 Jahre); 2-Jahre-Saison noch nicht');
select pg_temp.check(pg_temp.n('spieltag_3j_kader_einsaetze') = 1 and pg_temp.n('spieltag_3j_anwesenheiten') = 1 and pg_temp.n('spieltag_3j_trainer') = 1, 'Spieltag: Kader/Einsatz, Anwesenheit, Trainer je 1');
select pg_temp.check(pg_temp.n('unklar_spieltage_ohne_saison') = 1, 'Spieltag ohne Saison als „unklar“ gezählt');
select pg_temp.check(pg_temp.n('historie_3j_ereignisse') = 1 and pg_temp.n('historie_3j_sperren') = 1 and pg_temp.n('historie_3j_saisonabschluesse') = 1, 'Historie: Ereignis, Sperre, Saisonabschluss je 1');
select pg_temp.check(pg_temp.n('foto_30t_nach_ausscheiden') = 1,    'Foto: 1 fällig (40 Tage inaktiv); gesperrt und frisch inaktiv nicht');
select pg_temp.check(pg_temp.n('notiz_faellig') = 2,                'Notiz: 2 fällig (30 Tage nach Ausscheiden bzw. 13 Monate alt); gesperrt und frisch nicht');
select pg_temp.check(pg_temp.n('spieler_3_kalenderjahre') = 1,      'Stammdaten: 31.12. vor 4 Jahren fällig, 1.1. vor 3 Jahren noch nicht, gesperrt nicht');
select pg_temp.check(pg_temp.n('konto_30t_ohne_berechtigung') = 1,  'Konto: 1 fällig (40 Tage); 10 Tage und gesperrtes Konto nicht');
select pg_temp.check(pg_temp.n('einladung_90t_nicht_angenommen') = 1, 'Einladung: 1 fällig (100 Tage, nie bestätigt); bestätigt und 10 Tage nicht');
select pg_temp.check(pg_temp.n('protokoll_12m_wiederherstellung_belege') = 1 and pg_temp.n('protokoll_12m_wiederherstellung_versuche') = 1
  and pg_temp.n('protokoll_12m_e22_laeufe') = 1 and pg_temp.n('protokoll_12m_e21_laeufe') = 1, 'Protokolle älter als 12 Monate je 1');
select pg_temp.check(pg_temp.n('sperren_aktiv') = 3 and pg_temp.n('geloeschte_kennungen') = 0, '3 aktive Sperren (aufgehobene zählt nicht), 0 gelöschte Kennungen');

-- D. Protokoll ------------------------------------------------------------------------
select pg_temp.check((select count(*) from e21_private.retention_runs where mode = 'dry_run' and ran_at > now() - interval '1 minute') = 1, 'Lauf protokolliert');
select pg_temp.check((select counts from e21_private.retention_runs order by id desc limit 1) = (select c from r1), 'Protokoll enthält genau die Anzahlen');
select pg_temp.check(not exists (select 1 from e21_private.retention_runs r, jsonb_each(r.counts) e where jsonb_typeof(e.value) <> 'number'), 'Protokoll enthält nur Zahlen, keine Inhalte');
select e21_private.retention_dry_run();
select pg_temp.check((select count(*) from e21_private.retention_runs where ran_at > now() - interval '1 minute') = 2, 'Zweiter Lauf in derselben Sitzung möglich');

-- E. Sperre aufheben wirkt ------------------------------------------------------------
update e21_private.legal_holds set released_at = now() where scope_id = '00000000-0000-0000-0000-0000000000e6';
select pg_temp.check((e21_private.retention_dry_run() ->> 'konto_30t_ohne_berechtigung')::int = 2, 'Nach Aufheben der Sperre zählt das Konto mit');

-- F. Liste gelöschter Kennungen -------------------------------------------------------
insert into e21_private.deleted_records(table_name, record_id, category) values ('players', '20000000-0000-0000-0000-0000000000ff', 'test');
select pg_temp.check(e21_private.is_deleted('players', '20000000-0000-0000-0000-0000000000ff') and not e21_private.is_deleted('players', '20000000-0000-0000-0000-000000000001'), 'is_deleted erkennt gelöschte Kennung');
