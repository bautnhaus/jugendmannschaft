// AP-BR02 RS05.39 static contract tests for the snapshot v17 alignment migration.
// These inspect source only; they do not execute SQL or replace DEV integration tests.
import { assertMatch, assertNotMatch } from "jsr:@std/assert@1";

const migration = await Deno.readTextFile(
  new URL("../../migrations/20261205182000_ap_br02_restore_receipt_snapshot_v17_dev.sql", import.meta.url),
);

Deno.test("receipt RPC accepts package v1 with snapshot v17 only", () => {
  assertMatch(migration, /p_package_version IS DISTINCT FROM 1 OR p_snapshot_version IS DISTINCT FROM 17/);
  assertNotMatch(migration, /p_snapshot_version IS DISTINCT FROM 16/);
});

Deno.test("receipt table constraint is aligned to snapshot v17", () => {
  assertMatch(migration, /DROP CONSTRAINT restore_receipts_snapshot_version_check/);
  assertMatch(migration, /ADD CONSTRAINT restore_receipts_snapshot_version_check CHECK \(snapshot_version = 17\)/);
});

Deno.test("existing RPC security boundary is retained", () => {
  assertMatch(migration, /CREATE OR REPLACE FUNCTION ap_br02_private\.issue_restore_preview_receipt_v1/);
  assertMatch(migration, /CREATE OR REPLACE FUNCTION public\.ap_br02_issue_restore_preview_receipt_v1/);
  assertMatch(migration, /SECURITY DEFINER/);
  assertMatch(migration, /FROM PUBLIC, anon, authenticated, service_role/);
  assertMatch(migration, /TO authenticated/);
});

Deno.test("migration does not write business data or execute restore operations", () => {
  assertNotMatch(migration, /\b(?:INSERT|UPDATE|DELETE)\s+INTO\s+public\./i);
  assertNotMatch(migration, /CREATE TABLE/i);
});
