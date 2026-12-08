// AP-BR02 RS06 static SQL contract checks.
// These inspect source only. They do not execute SQL or replace DEV integration tests.
import { assert, assertEquals, assertMatch, assertNotMatch } from "jsr:@std/assert@1";

const sql = await Deno.readTextFile(
  new URL("../../migrations/20261206190000_ap_br02_restore_apply_v1.sql", import.meta.url),
);

Deno.test("Apply SQL is transactional and has no DELETE or Storage writes", () => {
  assertMatch(sql, /\nBEGIN;/);
  assertMatch(sql, /COMMIT;\s*$/);
  assertNotMatch(sql, /\bDELETE\s+FROM\s+public\./i);
  assertNotMatch(sql, /storage\.objects|storage\.buckets/i);
});

Deno.test("Receipt plan issuance is service-role only and actor-bound", () => {
  assertMatch(sql, /issue_restore_preview_receipt_v2[\s\S]*?p_actor_user_id uuid/);
  assertMatch(sql, /RESTORE_RECEIPT_SERVICE_ROLE_REQUIRED/);
  assertMatch(sql, /GRANT EXECUTE ON FUNCTION ap_br02_private\.issue_restore_preview_receipt_v2[\s\S]*?TO service_role/);
  assertNotMatch(sql, /GRANT EXECUTE ON FUNCTION public\.ap_br02_issue_restore_preview_receipt_v2[\s\S]*?TO authenticated/);
});

Deno.test("Apply RPC is service-role only and pins snapshot/package contract", () => {
  assertMatch(sql, /RESTORE_APPLY_SERVICE_ROLE_REQUIRED/);
  assertMatch(sql, /v_receipt\.package_version <> 1/);
  assertMatch(sql, /v_receipt\.snapshot_version <> 17/);
  assertMatch(sql, /v_receipt\.status <> 'issued'/);
  assertMatch(sql, /v_receipt\.expires_at <= v_now/);
});

Deno.test("All six core tables are explicitly ordered and projected", () => {
  for (const table of ["positions", "players", "seasons", "training_series", "trainings", "matchdays"]) {
    assertMatch(sql, new RegExp("'" + table + "'"));
  }
  assertMatch(sql, /FOREACH v_table IN ARRAY ARRAY\['positions','players','seasons','training_series','trainings','matchdays'\]/);
});

Deno.test("Update and KEEP rows are locked and compared to expected state", () => {
  assertMatch(sql, /FOR UPDATE/);
  assertMatch(sql, /RESTORE_APPLY_TARGET_CHANGED/);
  assertMatch(sql, /RESTORE_APPLY_KEEP_TARGET_CHANGED/);
});

Deno.test("Apply SQL uses deterministic INSERT projection and rechecks receipt context after locking", () => {
  assertMatch(sql, /string_agg\(format\('%I', k\), ', ' ORDER BY k\)/);
  assertMatch(sql, /jsonb_populate_record\(NULL::public\.%I, \$1\)\)\.%I', v_table, k\), ', ' ORDER BY k\)/);
  assertMatch(sql, /v_now := clock_timestamp\(\);[\s\S]*?v_receipt\.selected_club_id IS DISTINCT FROM v_team_club/);
  assertMatch(sql, /jsonb_typeof\(v_row->'updateFields'\) IS DISTINCT FROM 'array'/);
});

Deno.test("Malformed receipt and row-plan arrays fail closed", () => {
  assertMatch(sql, /jsonb_typeof\(p_restore_plan->'rows'\) IS DISTINCT FROM 'array'/);
  assertMatch(sql, /jsonb_typeof\(v_plan->'rows'\) IS DISTINCT FROM 'array'/);
  assertMatch(sql, /CASE WHEN jsonb_typeof\(v_row->'updateFields'\) = 'array' THEN v_row->'updateFields' ELSE '\[\]'::jsonb END/);
  assertMatch(sql, /jsonb_object_keys\(CASE WHEN jsonb_typeof\(v_data\) = 'object' THEN v_data ELSE '\{\}'::jsonb END\)/);
});

Deno.test("Receipt TTL starts only after the serialization lock is acquired", () => {
  assertMatch(sql, /pg_advisory_xact_lock[\s\S]*?v_now := clock_timestamp\(\);[\s\S]*?SELECT r\.preview_id/);
});

Deno.test("UPDATE assignment projection has deterministic field ordering", () => {
  assertMatch(sql, /string_agg\(format\('%I = \(jsonb_populate_record\(NULL::public\.%I, \$1\)\)\.%I', f, v_table, f\), ', ' ORDER BY f\)/);
});

Deno.test("Restore plan status CASE is parenthesized for IS DISTINCT FROM", () => {
  assertMatch(sql, /IS DISTINCT FROM \(\s*CASE WHEN v_blocked_count > 0 THEN 'blocked'[\s\S]*?ELSE 'ready' END\s*\) THEN/);
});

Deno.test("Receipt consumption and attempt ledger are inside the same transaction", () => {
  assertMatch(sql, /SET status='consumed', consumed_at=v_now/);
  assertMatch(sql, /INSERT INTO ap_br02_private\.restore_attempts/);
  assertMatch(sql, /RESTORE_APPLY_RECEIPT_CONSUME_FAILED/);
});

Deno.test("Retry lookup returns the committed result without reapplying writes", () => {
  assertMatch(sql, /get_restore_attempt_result_v1/);
  assertMatch(sql, /jsonb_build_object\('replayed', true\)/);
  assertMatch(sql, /RESTORE_APPLY_REPLAY_BINDING_MISMATCH/);
});

Deno.test("Unknown rows, conflicts, blocked core rows and count mismatches fail closed", () => {
  assertMatch(sql, /RESTORE_APPLY_PLAN_ROW_SCOPE_INVALID/);
  assertMatch(sql, /RESTORE_APPLY_CORE_ROW_BLOCKED/);
  assertMatch(sql, /RESTORE_APPLY_PLAN_COUNTS_MISMATCH/);
  assertMatch(sql, /RESTORE_APPLY_CONFIRMATION_SET_MISMATCH/);
});

Deno.test("Public wrappers do not grant execution to anon or authenticated", () => {
  assertMatch(sql, /REVOKE ALL ON FUNCTION public\.ap_br02_apply_restore_preview_receipt_v1[\s\S]*?FROM PUBLIC, anon, authenticated/);
  assertMatch(sql, /GRANT EXECUTE ON FUNCTION public\.ap_br02_apply_restore_preview_receipt_v1[\s\S]*?TO service_role/);
});

// RS07 F-RS07-02: follow-up migration restores original timestamps on insert.
const rs07 = await Deno.readTextFile(
  new URL("../../migrations/20261208090000_ap_br02_restore_apply_v1_preserve_timestamps.sql", import.meta.url),
);
const rs07Rollback = await Deno.readTextFile(
  new URL("../../rollback/20261208090000_ap_br02_restore_apply_v1_preserve_timestamps_rollback.sql", import.meta.url),
);

Deno.test("RS07: timestamp migration is transactional, replaces only the private apply function", () => {
  assertMatch(rs07, /\nBEGIN;/);
  assertMatch(rs07, /COMMIT;\s*$/);
  assertMatch(rs07, /CREATE OR REPLACE FUNCTION ap_br02_private\.apply_restore_preview_receipt_v1\(/);
  assertNotMatch(rs07, /CREATE (OR REPLACE )?FUNCTION public\./);
  assertNotMatch(rs07, /\bDELETE\s+FROM\s+public\./i);
  assertNotMatch(rs07, /ALTER TABLE|DROP |storage\.objects|GRANT EXECUTE[\s\S]*?TO (anon|authenticated)/i);
  assertMatch(rs07, /REVOKE ALL ON FUNCTION ap_br02_private\.apply_restore_preview_receipt_v1\([\s\S]*?FROM PUBLIC, anon, authenticated, service_role;/);
  assertMatch(rs07, /SECURITY DEFINER/);
  assertMatch(rs07, /RESTORE_APPLY_SERVICE_ROLE_REQUIRED/);
});

Deno.test("RS07: insert allowlists accept original timestamps; positions only created_at", () => {
  assertMatch(rs07, /WHEN 'positions' THEN v_allowed := ARRAY\['id','team_id','name','sort_order','color','created_at'\];/);
  for (const table of ["players", "seasons", "training_series", "trainings", "matchdays"]) {
    assertMatch(rs07, new RegExp("WHEN '" + table + "' THEN v_allowed := ARRAY\\[[^\\]]*'created_at','updated_at'\\];"));
  }
  assertMatch(rs07, /RESTORE_APPLY_INSERT_TIMESTAMP_INVALID/);
  assertMatch(rs07, /::timestamptz > v_now/);
  assertMatch(rs07, /'updated_at'\)::timestamptz < \(v_data->>'created_at'\)::timestamptz/);
});

Deno.test("RS07: update allowlists are unchanged (timestamps never written by UPDATE)", () => {
  assertNotMatch(rs07, /v_allowed := ARRAY\['name','first_name'[^\]]*created_at/);
  assertNotMatch(rs07, /v_allowed := ARRAY\['training_date'[^\]]*updated_at/);
});

Deno.test("RS07: rollback restores the previous allowlists without timestamps", () => {
  assertMatch(rs07Rollback, /CREATE OR REPLACE FUNCTION ap_br02_private\.apply_restore_preview_receipt_v1\(/);
  assertNotMatch(rs07Rollback, /RESTORE_APPLY_INSERT_TIMESTAMP_INVALID/);
  assertMatch(rs07Rollback, /WHEN 'positions' THEN v_allowed := ARRAY\['id','team_id','name','sort_order','color'\];/);
});

// Restore V2 Schritt 2 – Anwesenheit und Zu-/Absagen (20261208180000).
const v2s2 = await Deno.readTextFile(
  new URL("../../migrations/20261208180000_ap_br02_restore_apply_v1_training_links.sql", import.meta.url),
);
const v2s2Rollback = await Deno.readTextFile(
  new URL("../../rollback/20261208180000_ap_br02_restore_apply_v1_training_links_rollback.sql", import.meta.url),
);

Deno.test("V2-S2: migration is transactional, replaces only the private apply function, no DELETE/UPDATE on link tables", () => {
  assertMatch(v2s2, /\nBEGIN;/);
  assertMatch(v2s2, /COMMIT;\s*$/);
  assertEquals((v2s2.match(/CREATE OR REPLACE FUNCTION/g) || []).length, 1);
  assertMatch(v2s2, /CREATE OR REPLACE FUNCTION ap_br02_private\.apply_restore_preview_receipt_v1\(/);
  assertNotMatch(v2s2, /\bDELETE\s+FROM\s+public\./i);
  assertNotMatch(v2s2, /UPDATE\s+public\.(attendance|training_responses)/i);
  assertNotMatch(v2s2, /ALTER TABLE|DROP |storage\.objects|GRANT EXECUTE[\s\S]*?TO (anon|authenticated)/i);
  assertMatch(v2s2, /REVOKE ALL ON FUNCTION ap_br02_private\.apply_restore_preview_receipt_v1\([\s\S]*?FROM PUBLIC, anon, authenticated, service_role;/);
  assertMatch(v2s2, /SECURITY DEFINER/);
  assertMatch(v2s2, /RESTORE_APPLY_SERVICE_ROLE_REQUIRED/);
});

Deno.test("V2-S2: link rows run after the six core tables with team scope and fixed column lists", () => {
  const core = v2s2.indexOf("FOREACH v_table IN ARRAY ARRAY['positions','players','seasons','training_series','trainings','matchdays']");
  const links = v2s2.indexOf("FOREACH v_table IN ARRAY ARRAY['attendance','training_responses']");
  assert(core > 0 && links > core);
  assertMatch(v2s2, /RESTORE_APPLY_LINK_SCOPE_INVALID/);
  assertMatch(v2s2, /t\.id = v_training_id AND t\.team_id = p_team_id/);
  assertMatch(v2s2, /p\.id = v_player_id AND p\.team_id = p_team_id/);
  assertMatch(v2s2, /INSERT INTO public\.attendance \(training_id, player_id, present\)/);
  assertMatch(v2s2, /INSERT INTO public\.training_responses \(training_id, player_id, status, created_at\)/);
  assertMatch(v2s2, /v_key := v_table \|\| ':' \|\| v_training_id::text \|\| ':' \|\| v_player_id::text;/);
  assertMatch(v2s2, /IF v_current IS NOT NULL THEN\s*RAISE EXCEPTION 'RESTORE_APPLY_TARGET_CHANGED'/);
});

Deno.test("V2-S2: rollback restores exactly the RS07 function body", () => {
  const body = (sql: string) => sql.slice(sql.indexOf("CREATE OR REPLACE FUNCTION"));
  assertEquals(body(v2s2Rollback), body(rs07));
  assertNotMatch(v2s2Rollback, /RESTORE_APPLY_LINK_SCOPE_INVALID/);
});

const v2s4 = await Deno.readTextFile(
  new URL("../../migrations/20261208200000_ap_br02_restore_apply_v1_matchday_players.sql", import.meta.url),
);
const v2s4Rollback = await Deno.readTextFile(
  new URL("../../rollback/20261208200000_ap_br02_restore_apply_v1_matchday_players_rollback.sql", import.meta.url),
);

Deno.test("V2-S4: migration is transactional, replaces only the private apply function, no DELETE/UPDATE on nominations", () => {
  assertMatch(v2s4, /\nBEGIN;/);
  assertMatch(v2s4, /COMMIT;\s*$/);
  assertEquals((v2s4.match(/CREATE OR REPLACE FUNCTION/g) || []).length, 1);
  assertNotMatch(v2s4, /\bDELETE\s+FROM\s+public\./i);
  assertNotMatch(v2s4, /UPDATE\s+public\.(matchday_players|matchday_nomination_reminders|matchday_early_suspension_resets)/i);
  assertNotMatch(v2s4, /ALTER TABLE|DISABLE TRIGGER|session_replication_role|DROP |storage\.objects|GRANT EXECUTE[\s\S]*?TO (anon|authenticated)/i);
  assertMatch(v2s4, /REVOKE ALL ON FUNCTION ap_br02_private\.apply_restore_preview_receipt_v1\([\s\S]*?FROM PUBLIC, anon, authenticated, service_role;/);
  assertMatch(v2s4, /SECURITY DEFINER/);
  assertMatch(v2s4, /RESTORE_APPLY_SERVICE_ROLE_REQUIRED/);
});

Deno.test("V2-S4: nominations run after the link tables with team scope, skip re-check and fixed columns", () => {
  const links = v2s4.indexOf("FOREACH v_table IN ARRAY ARRAY['attendance','training_responses']");
  const nominations = v2s4.indexOf("WHERE value->>'table' = 'matchday_players'\n       AND value->'identity'");
  assert(links > 0 && nominations > links);
  assertMatch(v2s4, /m\.id = v_matchday_id AND m\.team_id = p_team_id/);
  assertMatch(v2s4, /INSERT INTO public\.matchday_players \(matchday_id, player_id, available, team_number, goalkeeper, played\)/);
  assertMatch(v2s4, /v_key := 'matchday_players:' \|\| v_matchday_id::text \|\| ':' \|\| v_player_id::text;/);
  assertMatch(v2s4, /'MATCHDAY_PLAYER_INACTIVE','MATCHDAY_PLAYER_SUSPENDED'/);
  assertMatch(v2s4, /p\.active IS TRUE/);
  assertMatch(v2s4, /s\.intended_matchday_id = v_matchday_id/);
  assertMatch(v2s4, /set_config\('request\.jwt\.claim\.sub', p_actor_user_id::text, true\)/);
  assertMatch(v2s4, /COALESCE\(\(v_plan->'counts'->>'skip'\)::integer, 0\) <> v_skip_count/);
});

Deno.test("V2-S4: rollback restores exactly the V2-S2 function body", () => {
  const body = (sql: string) => sql.slice(sql.indexOf("CREATE OR REPLACE FUNCTION"));
  assertEquals(body(v2s4Rollback), body(v2s2));
  assertNotMatch(body(v2s4Rollback), /matchday_players/);
});

const v2s5 = await Deno.readTextFile(
  new URL("../../migrations/20261208220000_ap_br02_restore_apply_v1_discipline.sql", import.meta.url),
);
const v2s5Rollback = await Deno.readTextFile(
  new URL("../../rollback/20261208220000_ap_br02_restore_apply_v1_discipline_rollback.sql", import.meta.url),
);

Deno.test("V2-S5: migration is transactional, adds one private helper, no DELETE, no table/RLS/storage change", () => {
  assertMatch(v2s5, /\nBEGIN;/);
  assertMatch(v2s5, /COMMIT;\s*$/);
  assertEquals((v2s5.match(/CREATE OR REPLACE FUNCTION/g) || []).length, 2);
  assertMatch(v2s5, /CREATE OR REPLACE FUNCTION ap_br02_private\.apply_restore_discipline_rows_v1\(/);
  assertNotMatch(v2s5, /\bDELETE\s+FROM\s+public\./i);
  assertNotMatch(v2s5, /ALTER TABLE|DISABLE TRIGGER|session_replication_role|DROP |storage\.objects|GRANT /i);
  assertMatch(v2s5, /REVOKE ALL ON FUNCTION ap_br02_private\.apply_restore_discipline_rows_v1\(jsonb, uuid, jsonb, timestamptz\)\s+FROM PUBLIC, anon, authenticated, service_role;/);
  assertMatch(v2s5, /REVOKE ALL ON FUNCTION ap_br02_private\.apply_restore_preview_receipt_v1\([\s\S]*?FROM PUBLIC, anon, authenticated, service_role;/);
  // Hilfsfunktion läuft mit den Rechten der Apply-Funktion (kein eigenes SECURITY DEFINER).
  const helper = v2s5.slice(v2s5.indexOf("apply_restore_discipline_rows_v1("), v2s5.indexOf("$discipline$;"));
  assertNotMatch(helper, /SECURITY DEFINER/);
  assertMatch(v2s5, /RESTORE_APPLY_SERVICE_ROLE_REQUIRED/);
});

Deno.test("V2-S5: helper writes only fixed tables; relink fills only an empty player_id", () => {
  const helper = v2s5.slice(v2s5.indexOf("apply_restore_discipline_rows_v1("), v2s5.indexOf("$discipline$;"));
  assertMatch(helper, /v_all constant text\[\] := ARRAY\['training_behavior_events','training_suspensions','training_suspension_exceptions','matchday_early_suspension_resets','matchday_nomination_reminders','training_behavior_event_audit','training_suspension_audit','matchday_early_suspension_reset_audit','matchday_nomination_reminder_audit'\];/);
  assertMatch(helper, /FOREACH v_table IN ARRAY v_all LOOP/);
  // Das einzige UPDATE: Spieler-Zuordnung nur dort, wo sie heute leer ist.
  assertEquals((helper.match(/UPDATE public\./g) || []).length, 1);
  assertMatch(helper, /UPDATE public\.%I SET player_id = \$1 WHERE id = \$2 AND team_id = \$3 AND player_id IS NULL/);
  assertMatch(helper, /SELECT 1 FROM public\.players p WHERE p\.id = v_player_id AND p\.team_id = p_team_id/);
  assertMatch(helper, /SELECT 1 FROM auth\.users u WHERE u\.id = v_ref/);
  assertMatch(helper, /RESTORE_APPLY_INSERT_TIMESTAMP_INVALID/);
  assertMatch(helper, /RESTORE_APPLY_ROW_NOT_CONFIRMED/);
  assertMatch(helper, /WHEN unique_violation THEN\s+RAISE EXCEPTION 'RESTORE_APPLY_TARGET_CHANGED'/);
});

Deno.test("V2-S5: apply calls the helper after the nominations and counts relinks as writes", () => {
  const nominations = v2s5.indexOf("WHERE value->>'table' = 'matchday_players'\n       AND value->'identity'");
  const call = v2s5.indexOf("v_discipline := ap_br02_private.apply_restore_discipline_rows_v1(v_plan, p_team_id, p_confirmed_row_keys, v_now);");
  assert(nominations > 0 && call > nominations);
  assertMatch(v2s5, /COALESCE\(\(v_plan->'counts'->>'relink'\)::integer, 0\) <> v_relink_count/);
  assertMatch(v2s5, /'relink_count'/);
});

Deno.test("V2-S5: rollback restores exactly the V2-S4 function body and drops the helper", () => {
  const body = (sql: string) => sql.slice(sql.indexOf("CREATE OR REPLACE FUNCTION"));
  const drop = "DROP FUNCTION IF EXISTS ap_br02_private.apply_restore_discipline_rows_v1(jsonb, uuid, jsonb, timestamptz);\n\n";
  assertMatch(v2s5Rollback, /\nBEGIN;/);
  assertEquals(body(v2s5Rollback).replace(drop, ""), body(v2s4));
  assertNotMatch(body(v2s5Rollback).replace(drop, ""), /discipline/);
});
