\set ON_ERROR_STOP on
-- E04 Paket 3a: Prüfungen nach der Migration. Lokal, keine Verbindung zu DEV oder PROD.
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

\set C  '''c0000000-0000-0000-0000-00000000000c'''
\set D  '''c0000000-0000-0000-0000-00000000000d'''
\set E  '''c0000000-0000-0000-0000-00000000000e'''
\set C1 '''10000000-0000-0000-0000-0000000000c1'''
\set C2 '''10000000-0000-0000-0000-0000000000c2'''
\set C3 '''10000000-0000-0000-0000-0000000000c3'''
\set ADMC '''00000000-0000-0000-0000-0000000000c3'''

-- Stand von Verein C vor allem, für den Vergleich nach der Rücknahme
create table public.test_3a_c_before as
  select 'season' as k, s.id, concat_ws('|', s.team_id, s.name, s.start_date, s.end_date, s.is_active, s.club_season_id) as v
    from public.seasons s join public.teams t on t.id = s.team_id where t.club_id = :C
  union all select 'training', x.id, coalesce(x.season_id::text, '-') from public.trainings x join public.teams t on t.id = x.team_id where t.club_id = :C
  union all select 'matchday', x.id, coalesce(x.season_id::text, '-') from public.matchdays x join public.teams t on t.id = x.team_id where t.club_id = :C;
grant select on public.test_3a_c_before to authenticated;
create view public.test_3a_c_now as
  select 'season' as k, s.id, concat_ws('|', s.team_id, s.name, s.start_date, s.end_date, s.is_active, s.club_season_id) as v
    from public.seasons s join public.teams t on t.id = s.team_id where t.club_id = 'c0000000-0000-0000-0000-00000000000c'
  union all select 'training', x.id, coalesce(x.season_id::text, '-') from public.trainings x join public.teams t on t.id = x.team_id where t.club_id = 'c0000000-0000-0000-0000-00000000000c'
  union all select 'matchday', x.id, coalesce(x.season_id::text, '-') from public.matchdays x join public.teams t on t.id = x.team_id where t.club_id = 'c0000000-0000-0000-0000-00000000000c';

-- A. Rechte ------------------------------------------------------------------------------
select pg_temp.check(not has_function_privilege('anon', 'public.e04_create_club_season(uuid,text,date,date)', 'execute')
  and not has_function_privilege('anon', 'public.e04_migration_preview(uuid)', 'execute'),
  'Rechte: ohne Anmeldung keine der neuen Funktionen');
select pg_temp.check(not has_function_privilege('authenticated', 'public.e04_revert_club_migration(uuid)', 'execute')
  and not has_function_privilege('authenticated', 'public.e04_migration_plan(uuid)', 'execute')
  and not has_table_privilege('authenticated', 'public.e04_club_migration_log', 'select')
  and not has_table_privilege('authenticated', 'public.e04_club_migration_log', 'insert'),
  'Rechte: Rücknahme, interner Plan und Protokoll für Nutzer gesperrt');
set role authenticated;
select pg_temp.as_user('00000000-0000-0000-0000-0000000000c1');
select pg_temp.expect_error($$select public.e04_create_club_season('c0000000-0000-0000-0000-00000000000c','X',current_date+1000,current_date+1100)$$, '42501', 'Rechte: Trainer legt keine Vereinssaison an');
select pg_temp.as_user('00000000-0000-0000-0000-0000000000c2');
select pg_temp.expect_error($$select public.e04_migration_preview('c0000000-0000-0000-0000-00000000000c')$$, '42501', 'Rechte: Mannschaftsadmin sieht keine Vorschau');
select pg_temp.as_user('00000000-0000-0000-0000-0000000000a3');
select pg_temp.expect_error($$select public.e04_create_club_season('c0000000-0000-0000-0000-00000000000c','X',current_date+1000,current_date+1100)$$, '42501', 'Rechte: Vereinsadmin eines anderen Vereins nicht');
select pg_temp.as_user('00000000-0000-0000-0000-0000000000a4');
select pg_temp.expect_error($$select public.e04_club_season_hints('c0000000-0000-0000-0000-00000000000c')$$, '42501', 'Rechte: Superadmin mit Kontext eines anderen Vereins nicht');
select pg_temp.as_user(null);
select pg_temp.expect_error($$select public.e04_club_season_hints('c0000000-0000-0000-0000-00000000000c')$$, '42501', 'Rechte: ohne Benutzer nicht');

-- B. Hinweise ------------------------------------------------------------------------------
select pg_temp.as_user(:ADMC);
select pg_temp.check(public.e04_club_season_hints(:C) = '[{"code": "not_migrated"}]'::jsonb, 'Hinweis: „Saisons noch nicht eingerichtet“ vor der Überführung');
select pg_temp.as_user('00000000-0000-0000-0000-0000000000d3');
select pg_temp.check((select h->>'code' = 'season_ending' and (h->>'days_left')::int = 10 and h->>'season_name' = 'D laufend'
                        from jsonb_array_elements(public.e04_club_season_hints(:D)) h),
  'Hinweis: „Saison endet in 10 Tagen, Folgesaison fehlt“');
select public.e04_create_club_season(:D, 'D kommend', current_date + 11, current_date + 300);
select pg_temp.check(public.e04_club_season_hints(:D) = '[]'::jsonb, 'Hinweis verschwindet, sobald die Folgesaison angelegt ist');

-- C. Vereinssaison anlegen: Prüfungen -------------------------------------------------------
select pg_temp.as_user(:ADMC);
select pg_temp.expect_error($$select public.e04_create_club_season('c0000000-0000-0000-0000-00000000000c','  ',current_date,current_date+1)$$, '22023', 'Anlegen: Name fehlt');
select pg_temp.expect_error($$select public.e04_create_club_season('c0000000-0000-0000-0000-00000000000c','X',current_date+1,current_date)$$, '22023', 'Anlegen: Start nach Ende');

-- D. Vorschau ohne Vereinssaisons: Vorschlag aus dem Altbestand, Überführung gesperrt -------------
select pg_temp.check((select (p->>'can_migrate')::boolean = false
       and jsonb_array_length(p->'club_seasons') = 0
       and jsonb_array_length(p->'team_seasons') = 4
       and jsonb_array_length(p->'events_without_season') = 8
       and (select array_agg(x->>'name' order by x->>'name') from jsonb_array_elements(p->'proposal') x) = array['2025/26','2026/27','Saison 26/27']
       and (select (x->>'team_seasons')::int from jsonb_array_elements(p->'proposal') x where x->>'name' = '2026/27') = 2
       and (select (x->>'overlaps')::boolean from jsonb_array_elements(p->'proposal') x where x->>'name' = 'Saison 26/27')
       from (select public.e04_migration_preview(:C) as p) q),
  'Vorschau: Vorschlag nach Namen gruppiert (2026/27 bei 2 Mannschaften), Überschneidung markiert, ohne Saisons gesperrt');
select pg_temp.expect_error(format('select public.e04_migrate_club(%L,%L)', :C, (select public.e04_migration_preview(:C)->>'fingerprint')),
  'EA411', 'Überführung: ohne Saisons abgelehnt');

-- E. Saisons anlegen, Termine ohne Saison, Überschneidung ------------------------------------
select public.e04_create_club_season(:C, '2026/27', current_date - 135, current_date + 230);
select pg_temp.expect_error($$select public.e04_create_club_season('c0000000-0000-0000-0000-00000000000c','2026/27',current_date+300,current_date+400)$$, 'EA413', 'Anlegen: gleicher Name im Verein');
select pg_temp.expect_error($$select public.e04_create_club_season('c0000000-0000-0000-0000-00000000000c','Lang',current_date-10,current_date+500)$$, 'EA407', 'Anlegen: Überschneidung');
select pg_temp.check((select jsonb_array_length(p->'events_without_season') = 2 and not (p->>'can_migrate')::boolean
                        and (select array_agg(x->>'id' order by x->>'id') from jsonb_array_elements(p->'events_without_season') x)
                            = array['a0000000-0000-0000-0000-0000000000c1','a0000000-0000-0000-0000-0000000000c7']
                        from (select public.e04_migration_preview(:C) as p) q),
  'Vorschau: zwei Termine ohne passende Saison werden genannt');
select pg_temp.expect_error(format('select public.e04_migrate_club(%L,%L)', :C, (select public.e04_migration_preview(:C)->>'fingerprint')),
  'EA411', 'Überführung: Termine ohne Saison sperren (T-14)');
select public.e04_create_club_season(:C, '2025/26', current_date - 500, current_date - 136);

-- F. E05-Schutz: Karte, deren Termin die Mannschaftssaison wechseln würde ------------------------
reset role;
insert into public.training_behavior_events(id, team_id, season_id, training_id) values
  ('e5000000-0000-0000-0000-000000000001', :C1, '50000000-0000-0000-0000-000000000c1a', 'a0000000-0000-0000-0000-0000000000c2');
set role authenticated;
select pg_temp.check((select jsonb_array_length(p->'conflicts') = 1 and p->'conflicts'->0->>'reason' = 'e05_data'
                        and p->'conflicts'->0->>'id' = 'a0000000-0000-0000-0000-0000000000c2' and not (p->>'can_migrate')::boolean
                        from (select public.e04_migration_preview(:C) as p) q),
  'Vorschau: Termin mit Karte, der die Saison wechseln würde, wird genannt (Konzept 3.4)');
select pg_temp.expect_error(format('select public.e04_migrate_club(%L,%L)', :C, (select public.e04_migration_preview(:C)->>'fingerprint')),
  'EA414', 'Überführung: E05-Konflikt sperrt');
reset role;
delete from public.training_behavior_events where id = 'e5000000-0000-0000-0000-000000000001';
set role authenticated;

-- G. Vorschau vollständig ---------------------------------------------------------------
select pg_temp.check((select (p->>'can_migrate')::boolean
       and (p->>'events_moving')::int = 2
       and (select x->>'target_name' = '2026/27' and (x->>'renamed')::boolean and (x->>'active_after')::boolean
              from jsonb_array_elements(p->'team_seasons') x where x->>'id' = '50000000-0000-0000-0000-000000000c2a')
       and (select x->>'target_name' = '2026/27' and not (x->>'renamed')::boolean and (x->>'active_after')::boolean
              from jsonb_array_elements(p->'team_seasons') x where x->>'id' = '50000000-0000-0000-0000-000000000c3a')
       and (select x->>'target_name' = '2025/26' and not (x->>'active_after')::boolean
              from jsonb_array_elements(p->'team_seasons') x where x->>'id' = '50000000-0000-0000-0000-000000000c1a')
       and jsonb_array_length(p->'new_team_seasons') = 1
       and p->'new_team_seasons'->0->>'team_name' = 'C2' and p->'new_team_seasons'->0->>'club_season_name' = '2025/26'
       and jsonb_array_length(p->'conflicts') = 0
       from (select public.e04_migration_preview(:C) as p) q),
  'Vorschau: Zuordnung (Name, sonst Termine), Umbenennung, „aktiv“, neue Mannschaftssaison, 2 Termine wechseln');
select pg_temp.check(public.e04_migration_preview(:C)->>'fingerprint' = public.e04_migration_preview(:C)->>'fingerprint',
  'Vorschau: Prüfwert stabil');

-- H. Änderung nach der Vorschau ---------------------------------------------------------------
select public.e04_migration_preview(:C)->>'fingerprint' as fp_alt \gset
select pg_temp.as_user('00000000-0000-0000-0000-0000000000c1');
insert into public.trainings(id, team_id, training_date) values ('a0000000-0000-0000-0000-0000000000c8', :C1, current_date + 3);
select pg_temp.as_user(:ADMC);
select pg_temp.expect_error(format('select public.e04_migrate_club(%L,%L)', :C, :'fp_alt'), 'EA412', 'Überführung: Änderung seit der Vorschau erkannt');
select pg_temp.expect_error(format('select public.e04_migrate_club(%L,%L)', :C, ''), 'EA412', 'Überführung: ohne Prüfwert abgelehnt');
reset role;
delete from public.trainings where id = 'a0000000-0000-0000-0000-0000000000c8';
set role authenticated;

-- I. Überführung durch den Superadmin im Vereinskontext ----------------------------------------
select pg_temp.as_user('00000000-0000-0000-0000-0000000000c9');
select public.e04_migration_preview(:C)->>'fingerprint' as fp \gset
select pg_temp.check((s->>'events_moved')::int = 2 and (s->>'team_seasons_created')::int = 1 and (s->>'events')::int = 8,
  'Überführung: ausgeführt, Zusammenfassung stimmt')
  from (select public.e04_migrate_club(:C, :'fp') as s) q;
select pg_temp.expect_error(format('select public.e04_migrate_club(%L,%L)', :C, :'fp'), 'EA412', 'Überführung: zweiter Lauf abgelehnt');
select pg_temp.check(public.e04_migration_preview(:C) = jsonb_build_object('club_id', :C, 'migrated', true), 'Vorschau nach der Überführung: nur „überführt“');
reset role;

-- J. Ergebnis ------------------------------------------------------------------------------
select pg_temp.check(not exists (
  select 1 from (select t.team_id, t.training_date as d, t.season_id from public.trainings t
                 union all select m.team_id, m.match_date, m.season_id from public.matchdays m) e
    join public.teams tm on tm.id = e.team_id and tm.club_id = :C
    left join public.seasons s on s.id = e.season_id
    left join public.club_seasons cs on cs.id = s.club_season_id
   where s.team_id is distinct from e.team_id or not (e.d between cs.start_date and cs.end_date)),
  'Ergebnis: jeder Termin in Verein C gehört zur Mannschaftssaison seines Datums (auch stillgelegte Mannschaft)');
select pg_temp.check(not exists (
  select 1 from public.seasons s join public.teams tm on tm.id = s.team_id and tm.club_id = :C
    left join public.club_seasons cs on cs.id = s.club_season_id
   where cs.id is null or s.name <> cs.name or s.start_date <> cs.start_date or s.end_date <> cs.end_date),
  'Ergebnis: alle Mannschaftssaisons zugeordnet, Name und Zeitraum wie Vereinssaison (T-17)');
select pg_temp.check((select count(*) from public.test_3a_c_before b where b.k = 'season'
                        and not exists (select 1 from public.seasons s where s.id = b.id)) = 0,
  'Ergebnis: keine Mannschaftssaison gelöscht');
select pg_temp.check((select array_agg(s.id::text || '=' || s.is_active order by s.id)
                        from public.seasons s join public.teams tm on tm.id = s.team_id where tm.club_id = :C and s.team_id <> :C2
                     ) = array['50000000-0000-0000-0000-000000000c1a=false','50000000-0000-0000-0000-000000000c1b=true',
                               '50000000-0000-0000-0000-000000000c3a=true']
  and (select count(*) filter (where is_active) = 1 and count(*) = 2 from public.seasons where team_id = :C2),
  'Ergebnis: aktiv ist je Mannschaft genau die Saison der laufenden Vereinssaison (3.5)');
select pg_temp.check(public.e04_club_is_migrated(:C)
  and (select count(*) = 1 and bool_and(reverted_at is null) and bool_and(migrated_by = '00000000-0000-0000-0000-0000000000c9')
              and bool_and(cardinality(created_seasons) = 1)
         from public.e04_club_migration_log where club_id = :C),
  'Ergebnis: Kennzeichen gesetzt, Protokoll geschrieben');

-- K. Nach der Überführung: Regeln aus Paket 2 und 3.6 -------------------------------------------
set role authenticated;
select pg_temp.as_user('00000000-0000-0000-0000-0000000000c2');
select pg_temp.expect_error($$delete from public.seasons where id = '50000000-0000-0000-0000-000000000c1a'$$, 'EA406', 'Mannschaftsadmin löscht keine Saison mehr');
select pg_temp.as_user('00000000-0000-0000-0000-0000000000c1');
insert into public.trainings(team_id, training_date) values (:C1, current_date + 7);
select pg_temp.check((select s.club_season_id from public.trainings t join public.seasons s on s.id = t.season_id
                       where t.team_id = :C1 and t.training_date = current_date + 7)
                     = (select id from public.club_seasons where club_id = :C and name = '2026/27'),
  'neuer Termin kommt automatisch in die richtige Saison');

-- L. Rücknahme (nur durch uns) ---------------------------------------------------------------
reset role;
insert into public.trainings(id, team_id, training_date) values ('a0000000-0000-0000-0000-0000000000c9', :C2, current_date - 190);
select pg_temp.expect_error(format('select public.e04_revert_club_migration(%L)', :C), 'P0001', 'Rücknahme: abgelehnt, solange ein neuer Termin an einer neu entstandenen Saison hängt', 'Rücknahme abgelehnt');
delete from public.trainings where id = 'a0000000-0000-0000-0000-0000000000c9';
delete from public.trainings where team_id = :C1 and training_date = current_date + 7;
select public.e04_revert_club_migration(:C);
select pg_temp.check(not exists (select * from public.test_3a_c_before except select * from public.test_3a_c_now)
                 and not exists (select * from public.test_3a_c_now except select * from public.test_3a_c_before)
                 and not public.e04_club_is_migrated(:C)
                 and (select reverted_at is not null from public.e04_club_migration_log where club_id = :C),
  'Rücknahme: Verein C genau wie vorher (Saisons, Namen, aktiv, Termine), Protokoll markiert');
select pg_temp.expect_error(format('select public.e04_revert_club_migration(%L)', :C), 'P0001', 'Rücknahme: zweites Mal abgelehnt');

-- Erneut überführen (wie nach einer Korrektur), dann Saisonverwaltung prüfen
set role authenticated;
select pg_temp.as_user(:ADMC);
select public.e04_migration_preview(:C)->>'fingerprint' as fp \gset
select public.e04_migrate_club(:C, :'fp');

-- M. Vereinssaison ändern und löschen (R-06, R-07, T-17) ------------------------------------
select id as cs27 from public.club_seasons where club_id = :C and name = '2026/27' \gset
select id as cs25 from public.club_seasons where club_id = :C and name = '2025/26' \gset
select pg_temp.expect_error(format('select public.e04_update_club_season(%L,%L,%L,%L)', :'cs27', '2026/27', current_date - 135, current_date + 19),
  'EA408', 'Ändern: Spieltag läge außerhalb (R-07)');
select pg_temp.expect_error(format('select public.e04_update_club_season(%L,%L,%L,%L)', :'cs27', '2026/27', current_date - 140, current_date + 230),
  'EA407', 'Ändern: Überschneidung mit 2025/26');
select public.e04_update_club_season(:'cs27', '2026/2027', current_date - 135, current_date + 260);
reset role;
select pg_temp.check((select bool_and(s.name = '2026/2027' and s.end_date = current_date + 260) and count(*) = 3
                        from public.seasons s where s.club_season_id = :'cs27'),
  'Ändern: neuer Name und neues Ende gehen an alle drei Mannschaftssaisons');
set role authenticated;
select pg_temp.as_user('00000000-0000-0000-0000-0000000000c1');
select pg_temp.expect_error(format('select public.e04_update_club_season(%L,%L,%L,%L)', :'cs27', 'X', current_date - 135, current_date + 260), '42501', 'Ändern: Trainer nicht');
select pg_temp.as_user(:ADMC);
select pg_temp.expect_error(format('select public.e04_delete_club_season(%L)', :'cs27'), 'EA410', 'Löschen: benutzte Saison nicht');
select public.e04_create_club_season(:C, '2027/28', current_date + 261, current_date + 600) as cs28 \gset
select public.e04_update_club_season(:'cs28', '2027/2028', current_date + 270, current_date + 600);
select public.e04_delete_club_season(:'cs28');
reset role;
select pg_temp.check(not exists (select 1 from public.club_seasons where id = :'cs28'), 'Anlegen, Ändern und Löschen einer unbenutzten Saison');
set role authenticated;
-- Mannschaft mit nicht zugeordneter Saison des neuen Namens (Altlast über den Systemweg): Umbenennen gesperrt
reset role;
begin;
insert into public.e04_season_tx(txid) values (txid_current());
insert into public.seasons(id, team_id, name) values ('50000000-0000-0000-0000-000000000c99', :C1, 'Neu');
delete from public.e04_season_tx where txid = txid_current();
commit;
set role authenticated;
select pg_temp.expect_error(format('select public.e04_update_club_season(%L,%L,%L,%L)', :'cs27', 'Neu', current_date - 135, current_date + 260), 'EA405', 'Ändern: Namenskonflikt bei einer Mannschaft');
reset role;
begin;
insert into public.e04_season_tx(txid) values (txid_current());
delete from public.seasons where id = '50000000-0000-0000-0000-000000000c99';
delete from public.e04_season_tx where txid = txid_current();
commit;
update public.club_seasons set closed_at = now() where id = :'cs25';
set role authenticated;
select pg_temp.expect_error(format('select public.e04_update_club_season(%L,%L,%L,%L)', :'cs25', '2025/26', current_date - 500, current_date - 137), 'EA409', 'Ändern: abgeschlossene Saison nicht');
select pg_temp.expect_error(format('select public.e04_delete_club_season(%L)', :'cs25'), 'EA409', 'Löschen: abgeschlossene Saison nicht');
select pg_temp.check(public.e04_club_season_hints(:C) = '[]'::jsonb, 'Hinweis: laufende Saison mit langem Rest, kein Hinweis');

-- N. Verein E: heute in einer Lücke, Termin aus einer in E05 abgeschlossenen Saison --------------
select pg_temp.as_user('00000000-0000-0000-0000-0000000000e3');
select pg_temp.check((select jsonb_array_length(p->'conflicts') = 1 and p->'conflicts'->0->>'reason' = 'closed_team_season'
                        from (select public.e04_migration_preview(:E) as p) q),
  'Vorschau: Termin aus abgeschlossener Saison, der wechseln würde, wird genannt');
reset role;
update public.trainings set season_id = '50000000-0000-0000-0000-000000000e1a' where id = 'a0000000-0000-0000-0000-0000000000e0';
set role authenticated;
select pg_temp.check((select (p->>'can_migrate')::boolean
       and (select (x->>'active_after')::boolean from jsonb_array_elements(p->'team_seasons') x where x->>'id' = '50000000-0000-0000-0000-000000000e1a')
       and not (select (x->>'active_after')::boolean from jsonb_array_elements(p->'team_seasons') x where x->>'id' = '50000000-0000-0000-0000-000000000e2a')
       and (select x->>'target_club_season_id' is null and not (x->>'active_after')::boolean
              from jsonb_array_elements(p->'team_seasons') x where x->>'id' = '50000000-0000-0000-0000-000000000e10')
       from (select public.e04_migration_preview(:E) as p) q),
  'Vorschau Lücke: bisher aktive Saison der zuletzt beendeten bleibt aktiv, kommende nicht, abgeschlossene bleibt ohne Zuordnung');
reset role;
