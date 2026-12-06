import { assertEquals } from "jsr:@std/assert@1";
import { canIssuePreviewReceipt } from "./restore-preview-fingerprint.ts";

const base = {
  previewStatus: "read_only_ready",
  complete: true,
  rowPlan: { status: "ready", counts: { conflict: 0, blocked: 0 } },
  tableConflicts: 0,
  actorGate: "not_applicable",
  assetsGate: "not_selected",
};

Deno.test("receipt eligibility accepts a ready, conflict-free V1 plan", () => {
  assertEquals(canIssuePreviewReceipt(base), true);
});

Deno.test("receipt eligibility accepts manual review proposals when none are blocked", () => {
  assertEquals(canIssuePreviewReceipt({
    ...base,
    rowPlan: { status: "manual_review", counts: { conflict: 0, blocked: 0 } },
  }), true);
});

Deno.test("receipt eligibility rejects blocked rows when their exclusion reasons are not supplied", () => {
  assertEquals(canIssuePreviewReceipt({
    ...base,
    rowPlan: { status: "blocked", counts: { conflict: 0, blocked: 604 }, rows: [] },
  }), false);
});

Deno.test("receipt eligibility accepts a complete preview with explicitly known write-scope exclusions", () => {
  assertEquals(canIssuePreviewReceipt({
    ...base,
    rowPlan: {
      status: "blocked",
      counts: { conflict: 0, blocked: 6 },
      rows: [
        { status: "blocked", reason: "TABLE_NOT_IN_CORE_V1_WRITE_SCOPE", table: "attendance" },
        { status: "blocked", reason: "TABLE_NOT_IN_CORE_V1_WRITE_SCOPE", table: "player_positions" },
        { status: "blocked", reason: "TABLE_NOT_IN_CORE_V1_WRITE_SCOPE", table: "training_behavior_event_audit" },
        { status: "blocked", reason: "TABLE_NOT_IN_CORE_V1_WRITE_SCOPE", table: "training_suspension_audit" },
        { status: "blocked", reason: "TABLE_NOT_IN_CORE_V1_WRITE_SCOPE", table: "matchday_early_suspension_reset_audit" },
        { status: "blocked", reason: "TABLE_NOT_IN_CORE_V1_WRITE_SCOPE", table: "matchday_nomination_reminder_audit" },
      ],
    },
  }), true);
});

Deno.test("receipt eligibility rejects any unexpected blocked row", () => {
  assertEquals(canIssuePreviewReceipt({
    ...base,
    rowPlan: {
      status: "blocked",
      counts: { conflict: 0, blocked: 1 },
      rows: [{ status: "blocked", reason: "TARGET_ROWS_SCOPE_INVALID", table: "players" }],
    },
  }), false);
});

Deno.test("receipt eligibility rejects conflicts even when row plan reports ready", () => {
  assertEquals(canIssuePreviewReceipt({
    ...base,
    rowPlan: { status: "ready", counts: { conflict: 1, blocked: 0 } },
  }), false);
});

Deno.test("receipt eligibility rejects table-level conflicts", () => {
  assertEquals(canIssuePreviewReceipt({ ...base, tableConflicts: 1 }), false);
});

Deno.test("receipt eligibility rejects unresolved actors and selected assets", () => {
  assertEquals(canIssuePreviewReceipt({ ...base, actorGate: "manual_review_required_no_user_lookup" }), false);
  assertEquals(canIssuePreviewReceipt({ ...base, assetsGate: "deferred_not_restored_or_verified_by_preview" }), false);
});

Deno.test("receipt eligibility rejects incomplete or non-ready previews", () => {
  assertEquals(canIssuePreviewReceipt({ ...base, complete: false }), false);
  assertEquals(canIssuePreviewReceipt({ ...base, previewStatus: "blocked" }), false);
});


Deno.test("receipt eligibility accepts explicitly excluded assets for DB-only restore", () => {
  assertEquals(canIssuePreviewReceipt({
    ...base,
    assetsGate: "excluded_db_only_restore",
  }), true);
});

Deno.test("receipt eligibility still rejects unknown or ambiguous asset handling", () => {
  assertEquals(canIssuePreviewReceipt({
    ...base,
    assetsGate: "deferred_not_restored_or_verified_by_preview",
  }), false);
  assertEquals(canIssuePreviewReceipt({
    ...base,
    assetsGate: "assets_pending",
  }), false);
});
