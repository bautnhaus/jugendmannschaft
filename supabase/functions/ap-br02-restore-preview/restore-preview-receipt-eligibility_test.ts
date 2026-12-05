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

Deno.test("receipt eligibility rejects intentionally blocked non-core tables", () => {
  assertEquals(canIssuePreviewReceipt({
    ...base,
    rowPlan: { status: "blocked", counts: { conflict: 0, blocked: 604 } },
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
