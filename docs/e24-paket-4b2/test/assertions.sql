\set ON_ERROR_STOP on
\o /dev/null
-- E24 Paket 4b-2: Prüfungen nach der Migration (isolierte Testdatenbank, erfundene Daten).
-- Lena: A-Eintrag LA (…01a0), B-Eintrag LB (…01b0), Wechsel T1 (…07a1) am 01.06.2026 von A nach B.

-- Hilfsfunktionen nur für den Test ------------------------------------------------------------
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
create function pg_temp.apply(p_plan jsonb, p_version int, p_keys jsonb)
returns jsonb language plpgsql as $$
declare v_id uuid := gen_random_uuid(); v_now timestamptz := clock_timestamp();
begin
  insert into ap_br02_private.restore_receipts(preview_id, actor_user_id, team_id, selected_club_id,
    package_fingerprint, preview_fingerprint, target_fingerprint, contract_version, package_version,
    snapshot_version, created_at, expires_at, restore_plan)
  values (v_id, '00000000-0000-4000-8000-0000000000a1', '00000000-0000-4000-8000-00000000aaaa',
    '00000000-0000-4000-8000-00000000c001', repeat('a',64), repeat('b',64), repeat('c',64), 'restore-v1',
    p_version, 17, v_now, v_now + interval '10 minutes', p_plan);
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

-- Bausteine
create temp table t(k text primary key, v jsonb);
insert into t values
 ('player_la_inactive', '{"table":"players","identity":{"id":"00000000-0000-4000-8000-0000000001a0"},"operation":"insert","status":"manual_review","reason":"MISSING_ALLOWED_ROW","insertData":{"id":"00000000-0000-4000-8000-0000000001a0","team_id":"00000000-0000-4000-8000-00000000aaaa","name":"Lena Test","active":false,"created_at":"2026-01-01T10:00:00Z","updated_at":"2026-06-01T10:00:00Z"}}'),
 ('player_la_active',   '{"table":"players","identity":{"id":"00000000-0000-4000-8000-0000000001a0"},"operation":"insert","status":"manual_review","reason":"MISSING_ALLOWED_ROW","insertData":{"id":"00000000-0000-4000-8000-0000000001a0","team_id":"00000000-0000-4000-8000-00000000aaaa","name":"Lena Test","active":true,"created_at":"2026-01-01T10:00:00Z","updated_at":"2026-01-01T10:00:00Z"}}'),
 ('ms_la_closed', '{"table":"player_team_memberships","identity":{"player_id":"00000000-0000-4000-8000-0000000001a0"},"operation":"replace_initial","status":"ready","reason":"PLAYER_RESTORED_MEMBERSHIPS","memberships":[{"id":"00000000-0000-4000-8000-0000000005a1","team_id":"00000000-0000-4000-8000-00000000aaaa","valid_from":"2026-01-01T10:00:00Z","valid_to":"2026-06-01T10:00:00Z","start_reason":"initial","end_reason":"transfer_out"}]}'),
 ('ms_la_overlap', '{"table":"player_team_memberships","identity":{"player_id":"00000000-0000-4000-8000-0000000001a0"},"operation":"replace_initial","status":"ready","reason":"PLAYER_RESTORED_MEMBERSHIPS","memberships":[{"team_id":"00000000-0000-4000-8000-00000000aaaa","valid_from":"2026-01-01T10:00:00Z","valid_to":"2026-06-01T10:00:00Z","start_reason":"initial","end_reason":"transfer_out"},{"team_id":"00000000-0000-4000-8000-00000000aaaa","valid_from":"2026-05-01T10:00:00Z","valid_to":"2026-07-01T10:00:00Z","start_reason":"return","end_reason":"transfer_out"}]}'),
 ('ms_lb', '{"table":"player_team_memberships","identity":{"player_id":"00000000-0000-4000-8000-0000000001b0"},"operation":"replace_initial","status":"ready","reason":"PLAYER_RESTORED_MEMBERSHIPS","memberships":[{"team_id":"00000000-0000-4000-8000-00000000aaaa","valid_from":"2026-06-01T10:00:00Z","valid_to":null,"start_reason":"transfer_in","end_reason":null}]}'),
 ('t1_keep', '{"table":"player_team_transfers","identity":{"id":"00000000-0000-4000-8000-0000000007a1"},"operation":"keep","status":"ready","reason":"TRANSFER_PRESENT"}'),
 ('t2_insert', '{"table":"player_team_transfers","identity":{"id":"00000000-0000-4000-8000-0000000007a2"},"operation":"insert","status":"manual_review","reason":"MISSING_TRANSFER","insertData":{"id":"00000000-0000-4000-8000-0000000007a2","batch_id":"00000000-0000-4000-8000-0000000007b2","club_id":"00000000-0000-4000-8000-00000000c001","kind":"transfer","from_player_id":"00000000-0000-4000-8000-0000000001a0","from_team_id":"00000000-0000-4000-8000-00000000aaaa","from_team_name":"A-Jugend","to_player_id":"00000000-0000-4000-8000-0000000001b0","to_team_id":"00000000-0000-4000-8000-00000000bbbb","to_team_name":"B-Jugend","player_name":"Lena Test","transferred_at":"2026-03-01T10:00:00Z","transferred_by":"00000000-0000-4000-8000-0000000000ff","effects":{},"from_player_id_snapshot":"00000000-0000-4000-8000-0000000001a0","to_player_id_snapshot":"00000000-0000-4000-8000-0000000001b0"}}');

-- 1. Kopie der Spieler-ID nachgetragen ---------------------------------------------------------
do $$ begin
  if (select from_player_id_snapshot::text || '/' || to_player_id_snapshot::text from public.player_team_transfers
       where id = '00000000-0000-4000-8000-0000000007a1')
     is distinct from '00000000-0000-4000-8000-0000000001a0/00000000-0000-4000-8000-0000000001b0' then
    raise exception 'FEHLER: Kopie der Spieler-ID nicht nachgetragen';
  end if;
  raise notice 'OK: 1 Kopie der Spieler-ID für vorhandenen Wechsel nachgetragen';
end $$;

-- 2. Kopie unveränderlich, passend zum Verweis ------------------------------------------------
select pg_temp.expect_error($$update public.player_team_transfers set from_player_id_snapshot = gen_random_uuid()
  where id = '00000000-0000-4000-8000-0000000007a1'$$, 'Wechselprotokoll');
select pg_temp.expect_error($$insert into public.player_team_transfers(batch_id, kind, from_player_id, from_team_name,
  to_team_name, player_name, transferred_at, from_player_id_snapshot)
  values (gen_random_uuid(), 'transfer', '00000000-0000-4000-8000-0000000001a0', 'A', 'B', 'X', now(), gen_random_uuid())$$,
  'Kopie der Spieler-ID');
do $$ begin raise notice 'OK: 2 Kopie lässt sich nicht ändern und muss zum Verweis passen'; end $$;

-- 3. Neuer Wechsel füllt die Kopie selbst ------------------------------------------------------
begin;
insert into public.player_team_transfers(id, batch_id, kind, from_player_id, from_team_name, to_player_id, to_team_name, player_name, transferred_at)
values ('00000000-0000-4000-8000-0000000007a9', gen_random_uuid(), 'return', '00000000-0000-4000-8000-0000000001b0', 'B',
        '00000000-0000-4000-8000-0000000001a0', 'A', 'Lena Test', now());
do $$ begin
  if not exists (select 1 from public.player_team_transfers where id = '00000000-0000-4000-8000-0000000007a9'
                  and from_player_id_snapshot = '00000000-0000-4000-8000-0000000001b0'
                  and to_player_id_snapshot = '00000000-0000-4000-8000-0000000001a0') then
    raise exception 'FEHLER: neuer Wechsel ohne Kopie';
  end if;
  raise notice 'OK: 3 neuer Wechsel erhält die Kopie automatisch';
end $$;
rollback;

-- 4. A-Eintrag löschen: Verweis leer, Kopie bleibt ---------------------------------------------
delete from public.players where id = '00000000-0000-4000-8000-0000000001a0';
do $$ begin
  if not exists (select 1 from public.player_team_transfers where id = '00000000-0000-4000-8000-0000000007a1'
                  and from_player_id is null and from_player_id_snapshot = '00000000-0000-4000-8000-0000000001a0') then
    raise exception 'FEHLER: Kopie nach Löschen verloren';
  end if;
  raise notice 'OK: 4 nach Löschen des A-Eintrags ist der Verweis leer, die Kopie bleibt';
end $$;

-- 5. Wiederherstellung W2/W3: LA inaktiv mit geschlossenem Zeitraum ----------------------------
begin;
do $$ declare r jsonb; begin
  r := pg_temp.apply(pg_temp.plan(jsonb_build_array(
         (select v from t where k='player_la_inactive'), (select v from t where k='ms_la_closed'),
         (select v from t where k='t1_keep')), 1, 1), 2, '["players:00000000-0000-4000-8000-0000000001a0"]');
  if r->>'membership_count' <> '1' or r->>'insert_count' <> '1' or r->>'keep_count' <> '1' then
    raise exception 'FEHLER: Ergebnis %', r;
  end if;
  if (select count(*) from public.player_team_memberships where player_id = '00000000-0000-4000-8000-0000000001a0') <> 1
     or not exists (select 1 from public.player_team_memberships where id = '00000000-0000-4000-8000-0000000005a1'
                     and valid_to = '2026-06-01T10:00:00Z' and end_reason = 'transfer_out' and start_reason = 'initial')
     or exists (select 1 from public.players where id = '00000000-0000-4000-8000-0000000001a0' and active) then
    raise exception 'FEHLER: Zeiträume oder Aktiv-Status falsch';
  end if;
  raise notice 'OK: 5 gelöschter A-Eintrag inaktiv mit geschlossenem Zeitraum wiederhergestellt; B unverändert';
end $$;
-- 5b. Der Zeitraum von Lena in B bleibt unverändert.
do $$ begin
  if exists (select 1 from public.player_team_memberships where player_id = '00000000-0000-4000-8000-0000000001b0' and valid_to is not null) then
    raise exception 'FEHLER: Zeitraum in B verändert';
  end if;
  raise notice 'OK: 5b Zeitraum in B unverändert';
end $$;
rollback;

-- 6. W3-Schutz: aktiv einfügen trotz Wechsel aus A → Abbruch -----------------------------------
select pg_temp.expect_error($$select pg_temp.apply(pg_temp.plan(jsonb_build_array(
  (select v from t where k='player_la_active'), (select v from t where k='t1_keep')), 1, 1), 2,
  '["players:00000000-0000-4000-8000-0000000001a0"]')$$, 'RESTORE_APPLY_PLAYER_TRANSFERRED_ACTIVE');
do $$ begin raise notice 'OK: 6 aktive Wiederherstellung nach Wechsel wird abgelehnt (auch Format 1)'; end $$;
select pg_temp.expect_error($$select pg_temp.apply(pg_temp.plan(jsonb_build_array(
  (select v from t where k='player_la_active')), 1, 0), 1,
  '["players:00000000-0000-4000-8000-0000000001a0"]')$$, 'RESTORE_APPLY_PLAYER_TRANSFERRED_ACTIVE');

-- 7. W1: fehlender Wechsel wird ergänzt, Verweis auf gelöschten Spieler und unbekanntes Konto leer ---
begin;
do $$ declare r jsonb; begin
  r := pg_temp.apply(pg_temp.plan(jsonb_build_array((select v from t where k='t2_insert')), 1, 0), 2,
         '["player_team_transfers:00000000-0000-4000-8000-0000000007a2"]');
  if r->>'transfer_count' <> '1' then raise exception 'FEHLER: Ergebnis %', r; end if;
  if not exists (select 1 from public.player_team_transfers where id = '00000000-0000-4000-8000-0000000007a2'
                  and from_player_id is null and from_player_id_snapshot = '00000000-0000-4000-8000-0000000001a0'
                  and to_player_id = '00000000-0000-4000-8000-0000000001b0' and transferred_by is null
                  and club_id = '00000000-0000-4000-8000-00000000c001') then
    raise exception 'FEHLER: Wechsel falsch ergänzt';
  end if;
  raise notice 'OK: 7 fehlender Wechsel ergänzt, Verweise auf Fehlendes leer, Kopie erhalten';
end $$;
rollback;

-- 8. Wechsel nur mit Format 2; Einfügen eines vorhandenen Wechsels bricht ab ---------------------
select pg_temp.expect_error($$select pg_temp.apply(pg_temp.plan(jsonb_build_array((select v from t where k='t2_insert')), 1, 0), 1,
  '["player_team_transfers:00000000-0000-4000-8000-0000000007a2"]')$$, 'RESTORE_APPLY_PLAN_ROW_SCOPE_INVALID');
select pg_temp.expect_error($$select pg_temp.apply(pg_temp.plan(jsonb_build_array(
  jsonb_set(jsonb_set(jsonb_set((select v from t where k='t2_insert'), '{identity,id}', '"00000000-0000-4000-8000-0000000007a1"'),
  '{insertData,id}', '"00000000-0000-4000-8000-0000000007a1"'), '{insertData,from_player_id_snapshot}', 'null')), 1, 0), 2,
  '["player_team_transfers:00000000-0000-4000-8000-0000000007a1"]')$$, 'RESTORE_APPLY_TARGET_CHANGED');
do $$ begin raise notice 'OK: 8 Wechsel nur bei Format 2; vorhandener Wechsel wird nie überschrieben'; end $$;

-- 9. Zeiträume: keine Überschneidung, nur für eingefügte Spieler, nur Zielmannschaft -------------
select pg_temp.expect_error($$select pg_temp.apply(pg_temp.plan(jsonb_build_array(
  (select v from t where k='player_la_inactive'), (select v from t where k='ms_la_overlap')), 1, 0), 2,
  '["players:00000000-0000-4000-8000-0000000001a0"]')$$, 'RESTORE_APPLY_MEMBERSHIP_INVALID');
select pg_temp.expect_error($$select pg_temp.apply(pg_temp.plan(jsonb_build_array(
  (select v from t where k='ms_lb')), 0, 0), 2, '[]')$$, 'RESTORE_APPLY_LINK_SCOPE_INVALID');
select pg_temp.expect_error($$select pg_temp.apply(pg_temp.plan(jsonb_build_array(
  (select v from t where k='player_la_inactive'),
  jsonb_set((select v from t where k='ms_la_closed'), '{memberships,0,team_id}', '"00000000-0000-4000-8000-00000000bbbb"')), 1, 0), 2,
  '["players:00000000-0000-4000-8000-0000000001a0"]')$$, 'RESTORE_APPLY_INSERT_PAYLOAD_INVALID');
select pg_temp.expect_error($$select pg_temp.apply(pg_temp.plan(jsonb_build_array(
  (select v from t where k='player_la_inactive'),
  jsonb_set((select v from t where k='ms_la_closed'), '{operation}', '"insert"')), 1, 0), 2,
  '["players:00000000-0000-4000-8000-0000000001a0"]')$$, 'RESTORE_APPLY_PLAN_ROW_SCOPE_INVALID');
do $$ begin raise notice 'OK: 9 Zeiträume nur ohne Überschneidung, nur für eingefügte Spieler und nur in der Zielmannschaft'; end $$;

-- 10. Ohne neue Zeilen: Format-1-Plan wie bisher (Spieler ohne Wechsel aktiv einfügbar) --------
begin;
do $$ declare r jsonb; begin
  r := pg_temp.apply(pg_temp.plan(jsonb_build_array(jsonb_set(jsonb_set(jsonb_set((select v from t where k='player_la_active'),
         '{identity,id}', '"00000000-0000-4000-8000-0000000001c0"'), '{insertData,id}', '"00000000-0000-4000-8000-0000000001c0"'),
         '{insertData,name}', '"Neu Test"')), 1, 0), 1, '["players:00000000-0000-4000-8000-0000000001c0"]');
  if not exists (select 1 from public.player_team_memberships where player_id = '00000000-0000-4000-8000-0000000001c0'
                  and start_reason = 'initial' and valid_to is null) or r->>'membership_count' <> '0' then
    raise exception 'FEHLER: Format-1-Plan verändert %', r;
  end if;
  raise notice 'OK: 10 Format-1-Plan ohne Wechsel unverändert (Anfangszeitraum bleibt)';
end $$;
rollback;

-- 11. Beleg nimmt Format 1 und 2 an, 3 nicht ----------------------------------------------------
select pg_temp.expect_error($$insert into ap_br02_private.restore_receipts(actor_user_id, team_id, package_fingerprint,
  preview_fingerprint, target_fingerprint, contract_version, package_version, snapshot_version, created_at, expires_at)
  values ('00000000-0000-4000-8000-0000000000a1', '00000000-0000-4000-8000-00000000aaaa', repeat('a',64), repeat('b',64),
  repeat('c',64), 'restore-v1', 3, 17, now(), now() + interval '1 minute')$$, 'package_version_check');
begin;
set local request.jwt.claim.role = 'service_role';
do $$ declare r jsonb; begin
  r := ap_br02_private.issue_restore_preview_receipt_v2('00000000-0000-4000-8000-0000000000a1', '00000000-0000-4000-8000-00000000aaaa',
       '00000000-0000-4000-8000-00000000c001', repeat('d',64), repeat('e',64), repeat('f',64), '[]', 'restore-v1', 2, 17,
       pg_temp.plan('[]', 0, 0));
  if (select package_version from ap_br02_private.restore_receipts where preview_id = (r->>'preview_id')::uuid) <> 2 then
    raise exception 'FEHLER: Beleg Format 2';
  end if;
  perform pg_temp.expect_error($q$select ap_br02_private.issue_restore_preview_receipt_v2('00000000-0000-4000-8000-0000000000a1',
    '00000000-0000-4000-8000-00000000aaaa', '00000000-0000-4000-8000-00000000c001', repeat('d',64), repeat('e',64), repeat('1',64),
    '[]', 'restore-v1', 3, 17, pg_temp.plan('[]', 0, 0))$q$, 'RESTORE_RECEIPT_VERSION_UNSUPPORTED');
  raise notice 'OK: 11 Beleg nimmt Format 1 und 2 an, andere nicht';
end $$;
rollback;
