\set ON_ERROR_STOP on
-- E21 L3: Prüfungen nach der Migration (isolierte Testdatenbank, erfundene Daten).
-- Daten aus docs/e24-paket-4b2/test/before.sql: Mannschaft A (…aaaa), Admin a1.
-- Gelöscht nach Frist (nur für den Test eingetragen): Spieler …3d0, Training …3d1, Saisonabschluss …3d3.

create function pg_temp.plan(p_rows jsonb, p_insert int, p_keep int, p_skip int default 0)
returns jsonb language sql as $$
  select jsonb_build_object(
    'targetTeamId', '00000000-0000-4000-8000-00000000aaaa',
    'policy', 'same-team-merge-never-delete-v1',
    'deleteCount', 0,
    'status', case when p_insert > 0 then 'manual_review' else 'ready' end,
    'rows', p_rows,
    'counts', jsonb_build_object('insert', p_insert, 'update', 0, 'keep', p_keep, 'conflict', 0,
                                 'blocked', 0, 'review', p_insert, 'skip', p_skip, 'relink', 0))
$$;
create function pg_temp.apply(p_plan jsonb, p_keys jsonb)
returns jsonb language plpgsql as $$
declare v_id uuid := gen_random_uuid(); v_now timestamptz := clock_timestamp();
begin
  insert into ap_br02_private.restore_receipts(preview_id, actor_user_id, team_id, selected_club_id,
    package_fingerprint, preview_fingerprint, target_fingerprint, contract_version, package_version,
    snapshot_version, created_at, expires_at, restore_plan)
  values (v_id, '00000000-0000-4000-8000-0000000000a1', '00000000-0000-4000-8000-00000000aaaa',
    '00000000-0000-4000-8000-00000000c001', repeat('a',64), repeat('b',64), repeat('c',64), 'restore-v1',
    2, 17, v_now, v_now + interval '10 minutes', p_plan);
  perform set_config('request.jwt.claim.role', 'service_role', true);
  return ap_br02_private.apply_restore_preview_receipt_v1(v_id, '00000000-0000-4000-8000-0000000000a1',
    '00000000-0000-4000-8000-00000000aaaa', repeat('a',64), repeat('b',64), repeat('c',64), p_keys);
end $$;
create function pg_temp.expect_error(p_sql text, p_code text) returns void language plpgsql as $$
begin
  execute p_sql;
  raise exception 'FEHLER: erwartet % , aber kein Fehler', p_code;
exception when others then
  if sqlerrm not like '%' || p_code || '%' then
    raise exception 'FEHLER: erwartet %, erhalten %', p_code, sqlerrm;
  end if;
end $$;
create function pg_temp.player_row(p_id text) returns jsonb language sql as $$
  select jsonb_build_object('table','players','identity',jsonb_build_object('id',p_id),'operation','insert',
    'status','manual_review','reason','MISSING_ALLOWED_ROW','insertData',jsonb_build_object('id',p_id,
    'team_id','00000000-0000-4000-8000-00000000aaaa','name','Testspieler','active',true,
    'created_at','2026-01-01T10:00:00Z','updated_at','2026-01-01T10:00:00Z'))
$$;

insert into e21_private.deleted_records(table_name, record_id, category) values
  ('players',                   '00000000-0000-4000-8000-0000000003d0', 'test'),
  ('trainings',                 '00000000-0000-4000-8000-0000000003d1', 'test'),
  ('team_season_closure_audit', '00000000-0000-4000-8000-0000000003d3', 'test');

-- 1. Abfrage für die Vorschau -------------------------------------------------------------------
do $$ begin
  if (select string_agg(table_name || ':' || right(record_id::text, 3), ',' order by table_name)
        from public.e21_restore_deleted_ids(array['00000000-0000-4000-8000-0000000003d0','00000000-0000-4000-8000-0000000003d1',
                                                  '00000000-0000-4000-8000-0000000003d2']::uuid[]))
     is distinct from 'players:3d0,trainings:3d1' then
    raise exception 'FEHLER: Abfrage liefert nicht genau die beiden Treffer';
  end if;
  if exists (select 1 from public.e21_restore_deleted_ids(null)) or exists (select 1 from public.e21_restore_deleted_ids('{}')) then
    raise exception 'FEHLER: leere Abfrage liefert Treffer';
  end if;
  perform pg_temp.expect_error($q$select * from public.e21_restore_deleted_ids(array(select gen_random_uuid() from generate_series(1,5001)))$q$,
                               'E21_RESTORE_LOOKUP_TOO_LARGE');
  if (select count(*) from public.e21_restore_deleted_ids(array(select gen_random_uuid() from generate_series(1,5000)))) <> 0 then
    raise exception 'FEHLER: 5000 Kennungen müssen erlaubt sein';
  end if;
  raise notice 'OK: 1 Abfrage nennt nur Treffer, leer bleibt leer, mehr als 5000 Kennungen abgelehnt';
end $$;

-- 2. Rechte --------------------------------------------------------------------------------------
do $$ begin
  if has_function_privilege('anon','public.e21_restore_deleted_ids(uuid[])','execute')
     or has_function_privilege('authenticated','public.e21_restore_deleted_ids(uuid[])','execute')
     or not has_function_privilege('service_role','public.e21_restore_deleted_ids(uuid[])','execute')
     or has_function_privilege('authenticated','e21_private.guard_not_deleted()','execute')
     or has_table_privilege('authenticated','e21_private.deleted_records','select') then
    raise exception 'FEHLER: Rechte weichen ab';
  end if;
  raise notice 'OK: 2 nur service_role darf abfragen, App-Nutzer sehen die Liste nicht';
end $$;

-- 3. Sicherheitsnetz -----------------------------------------------------------------------------
do $$ begin
  if (select count(*) from pg_trigger where tgname = 'e21_guard_not_deleted' and tgenabled = 'O') <> 18 then
    raise exception 'FEHLER: nicht 18 aktive Trigger';
  end if;
  perform pg_temp.expect_error($q$insert into public.players(id, team_id, name) values
    ('00000000-0000-4000-8000-0000000003d0','00000000-0000-4000-8000-00000000aaaa','Gelöscht')$q$, 'E21_RECORD_DELETED_BY_RETENTION');
  perform pg_temp.expect_error($q$insert into public.trainings(id, team_id, training_date) values
    ('00000000-0000-4000-8000-0000000003d1','00000000-0000-4000-8000-00000000aaaa','2026-05-01')$q$, 'E21_RECORD_DELETED_BY_RETENTION');
  -- Dieselbe Kennung in einer anderen Tabelle ist nicht betroffen.
  insert into public.trainings(id, team_id, training_date) values
    ('00000000-0000-4000-8000-0000000003d0','00000000-0000-4000-8000-00000000aaaa','2026-05-01');
  delete from public.trainings where id = '00000000-0000-4000-8000-0000000003d0';
  -- Neue Kennungen gehen wie bisher.
  insert into public.players(id, team_id, name) values
    ('00000000-0000-4000-8000-0000000003e9','00000000-0000-4000-8000-00000000aaaa','Neu');
  delete from public.players where id = '00000000-0000-4000-8000-0000000003e9';
  raise notice 'OK: 3 18 Trigger aktiv; gelöschte Kennung abgelehnt, andere Tabelle und neue Kennung erlaubt';
end $$;

-- 4. Als App-Nutzer (ohne Zugriff auf e21_private) ----------------------------------------------
grant insert on public.team_season_closure_audit to authenticated;
set role authenticated;
insert into public.team_season_closure_audit(id, team_id) values
  ('00000000-0000-4000-8000-0000000003e8','00000000-0000-4000-8000-00000000aaaa');
\o /dev/null
select pg_temp.expect_error($q$insert into public.team_season_closure_audit(id, team_id) values
  ('00000000-0000-4000-8000-0000000003d3','00000000-0000-4000-8000-00000000aaaa')$q$, 'E21_RECORD_DELETED_BY_RETENTION');
\o
reset role;
revoke insert on public.team_season_closure_audit from authenticated;
do $$ begin raise notice 'OK: 4 als App-Nutzer: neue Kennung erlaubt, gelöschte abgelehnt'; end $$;

-- 5. Wiederherstellung: veralteter Plan mit gelöschter Kennung bricht ab, nichts geschrieben ------
do $$
declare v_before bigint := (select count(*) from public.players); v_receipts bigint := (select count(*) from ap_br02_private.restore_receipts);
        v_result jsonb;
begin
  perform pg_temp.expect_error(format('select pg_temp.apply(%L::jsonb, %L::jsonb)',
      pg_temp.plan(jsonb_build_array(pg_temp.player_row('00000000-0000-4000-8000-0000000003d0')), 1, 0),
      '["players:00000000-0000-4000-8000-0000000003d0"]'), 'E21_RECORD_DELETED_BY_RETENTION');
  if (select count(*) from public.players) <> v_before or (select count(*) from ap_br02_private.restore_receipts) <> v_receipts then
    raise exception 'FEHLER: nach Abbruch wurde etwas geschrieben';
  end if;
  v_result := pg_temp.apply(pg_temp.plan(jsonb_build_array(pg_temp.player_row('00000000-0000-4000-8000-0000000003e0')), 1, 0),
                            '["players:00000000-0000-4000-8000-0000000003e0"]');
  if (v_result->>'insert_count')::int <> 1 or not exists (select 1 from public.players where id = '00000000-0000-4000-8000-0000000003e0') then
    raise exception 'FEHLER: normale Wiederherstellung geht nicht mehr: %', v_result;
  end if;
  raise notice 'OK: 5 Plan mit gelöschtem Spieler bricht ab (nichts geschrieben), normaler Plan läuft';
end $$;
