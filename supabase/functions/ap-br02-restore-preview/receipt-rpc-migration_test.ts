// AP-BR02 RS05.32 static migration contract tests.
// These tests inspect the versioned SQL source only. They do NOT execute SQL,
// emulate Postgres privileges, or replace authenticated DEV integration tests.
import { assert, assertEquals, assertMatch, assertNotMatch } from "jsr:@std/assert@1";

const migration = await Deno.readTextFile(
  new URL("../../migrations/20261204160000_ap_br02_restore_receipt_issue_rpc_v1.sql", import.meta.url),
);

Deno.test("receipt RPC derives actor only from auth.uid()", () => {
  assertMatch(migration, /v_actor uuid := auth\.uid\(\)/);
  assertNotMatch(migration, /p_actor|p_user_id|p_role|p_is_admin/i);
});

Deno.test("receipt RPC is SECURITY DEFINER with a fixed search_path", () => {
  assertMatch(migration, /SECURITY DEFINER[\s\S]*?SET search_path = pg_catalog, public, ap_br02_private, auth/);
});

Deno.test("receipt RPC enforces team admin or selected club admin context", () => {
  assertMatch(migration, /public\.is_team_admin\(p_team_id\)/);
  assertMatch(migration, /public\.can_manage_club_context\(v_team_club\)/);
  assertMatch(migration, /public\.user_club_context ctx[\s\S]*?ctx\.user_id = v_actor[\s\S]*?ctx\.club_id = v_team_club/);
});

Deno.test("receipt TTL uses one transaction timestamp and the exact 15-minute window", () => {
  assertMatch(migration, /v_now timestamptz := transaction_timestamp\(\)/);
  assertMatch(migration, /v_expires_at := v_now \+ interval '15 minutes'/);
  assertMatch(migration, /status, created_at, expires_at[\s\S]*?'issued', v_now, v_expires_at/);
});

Deno.test("receipt inputs are bounded and version-pinned", () => {
  assertMatch(migration, /\^\[0-9a-f\]\{64\}\$/);
  assertMatch(migration, /p_package_version IS DISTINCT FROM 1 OR p_snapshot_version IS DISTINCT FROM 16/);
  assertMatch(migration, /jsonb_array_length\(p_confirmed_skip_conflict_ids\) <> 0/);
  assertMatch(migration, /RESTORE_RECEIPT_CONFLICT_CONFIRMATION_NOT_YET_SUPPORTED/);
});

Deno.test("only the narrow public wrapper is executable by authenticated", () => {
  assertMatch(migration, /REVOKE ALL ON FUNCTION ap_br02_private\.issue_restore_preview_receipt_v1[\s\S]*?FROM PUBLIC, anon, authenticated, service_role/);
  assertMatch(migration, /CREATE FUNCTION public\.ap_br02_issue_restore_preview_receipt_v1/);
  assertMatch(migration, /GRANT EXECUTE ON FUNCTION public\.ap_br02_issue_restore_preview_receipt_v1[\s\S]*?TO authenticated/);
  assertNotMatch(migration, /GRANT USAGE ON SCHEMA ap_br02_private TO authenticated/);
});

Deno.test("receipt RPC updates the selected club column documentation", () => {
  assertMatch(migration, /COMMENT ON COLUMN ap_br02_private\.restore_receipts\.selected_club_id IS[\s\S]*?Canonical club anchor resolved from teams\.club_id/);
});

Deno.test("receipt RPC uses the canonical team-club anchor for lookup and insert", () => {
  assertMatch(migration, /v_receipt_club_id := v_team_club/);
  assertMatch(migration, /r\.selected_club_id IS NOT DISTINCT FROM v_receipt_club_id/);
  assertMatch(migration, /v_actor, 'team', p_team_id, v_receipt_club_id/);
  assertMatch(migration, /'selected_club_id', v_receipt_club_id/);
});

Deno.test("receipt RPC does not execute business restore writes", () => {
  assertNotMatch(migration, /\b(?:INSERT|UPDATE|DELETE)\s+INTO\s+public\./i);
  assertEquals((migration.match(/CREATE FUNCTION/g) || []).length, 2);
});
