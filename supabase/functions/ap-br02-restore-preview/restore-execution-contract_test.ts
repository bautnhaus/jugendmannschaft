import {
  buildRestoreExecutionPlan,
  executionFailurePolicy,
  validateRestoreAttempt
} from "../../../src/backup/restore-execution-contract.js";

const base = {
  allowedTables: ["teams", "players", "matchdays", "matchday_players"],
  scopeTeamId: "team-a",
  targetTeamId: "team-a",
  previewFingerprint: "preview-fingerprint-0001",
  confirmedPreviewFingerprint: "preview-fingerprint-0001"
};

Deno.test("RS05.1 parent rows are ordered before dependent rows", () => {
  const result = buildRestoreExecutionPlan({
    ...base,
    decisions: [
      { table: "matchday_players", operation: "insert", rowKey: "md-1|p-1" },
      { table: "players", operation: "insert", rowKey: "p-1" },
      { table: "teams", operation: "keep", rowKey: "team-a" }
    ]
  });
  if (result.status !== "ready") throw new Error(JSON.stringify(result));
  if (result.operations.map(x => x.table).join(",") !== "teams,players,matchday_players") {
    throw new Error("Unexpected table order");
  }
});

Deno.test("RS05.1 INSERT-only identity conflict is skipped, never overwritten", () => {
  const result = buildRestoreExecutionPlan({
    ...base,
    decisions: [{
      table: "matchday_players",
      operation: "conflict",
      resolution: "KEEP_CURRENT_SKIP_BACKUP",
      rowKey: "md-1|p-1"
    }]
  });
  if (result.status !== "ready" || result.skipCount !== 1 || result.insertCount !== 0 || result.updateCount !== 0) {
    throw new Error(JSON.stringify(result));
  }
  if (result.operations[0].reason !== "KEEP_CURRENT_SKIP_BACKUP") throw new Error("Wrong conflict resolution");
});

Deno.test("RS05.1 unresolved conflict blocks the entire execution plan", () => {
  const result = buildRestoreExecutionPlan({
    ...base,
    decisions: [{ table: "players", operation: "conflict", rowKey: "p-1" }]
  });
  if (result.status !== "blocked" || result.reason !== "UNRESOLVED_CONFLICT") throw new Error(JSON.stringify(result));
});

Deno.test("RS05.1 planner-blocked and protected decisions fail closed", () => {
  const result = buildRestoreExecutionPlan({
    ...base,
    decisions: [{ table: "players", operation: "blocked", reason: "PROTECTED_FIELD", rowKey: "p-1" }]
  });
  if (result.status !== "blocked" || result.reason !== "PLANNER_BLOCKED_OPERATION") throw new Error(JSON.stringify(result));
});

Deno.test("RS05.1 unknown table and foreign team scope are rejected", () => {
  const unknown = buildRestoreExecutionPlan({
    ...base,
    decisions: [{ table: "profiles", operation: "insert", rowKey: "x" }]
  });
  const foreign = buildRestoreExecutionPlan({
    ...base,
    targetTeamId: "team-b",
    decisions: []
  });
  if (unknown.status !== "blocked" || foreign.status !== "blocked") throw new Error("Expected fail-closed rejection");
});

Deno.test("RS05.1 stale preview confirmation is rejected", () => {
  const result = buildRestoreExecutionPlan({
    ...base,
    confirmedPreviewFingerprint: "older-preview",
    decisions: []
  });
  if (result.status !== "blocked" || result.reason !== "PREVIEW_CONFIRMATION_STALE") throw new Error(JSON.stringify(result));
});

Deno.test("RS05.1 duplicate row decisions are rejected", () => {
  const result = buildRestoreExecutionPlan({
    ...base,
    decisions: [
      { table: "players", operation: "insert", rowKey: "p-1" },
      { table: "players", operation: "keep", rowKey: "p-1" }
    ]
  });
  if (result.status !== "blocked" || result.reason !== "DUPLICATE_DECISION") throw new Error(JSON.stringify(result));
});

Deno.test("RS05.1 update requires an explicit non-empty field allowlist", () => {
  const result = buildRestoreExecutionPlan({
    ...base,
    decisions: [{ table: "players", operation: "update_newer", rowKey: "p-1", fields: [] }]
  });
  if (result.status !== "blocked" || result.reason !== "UPDATE_FIELDS_INVALID") throw new Error(JSON.stringify(result));
});

Deno.test("RS05.1 attempt token is bound to scope and preview", () => {
  const valid = validateRestoreAttempt({
    attemptId: "attempt-identifier-0001",
    scopeTeamId: "team-a",
    previewFingerprint: "preview-fingerprint-0001"
  });
  const invalid = validateRestoreAttempt({ attemptId: "short", scopeTeamId: "team-a", previewFingerprint: "x" });
  if (valid.status !== "ready" || invalid.status !== "blocked") throw new Error("Attempt validation failed");
});

Deno.test("RS05.1 atomic rollback and never-delete invariants are explicit", () => {
  const policy = executionFailurePolicy();
  if (policy.transaction !== "single_atomic_transaction" ||
      policy.onUnexpectedError !== "rollback_all" ||
      policy.partialCommitAllowed !== false ||
      policy.deleteAllowed !== false ||
      policy.storageWritesIncluded !== false) {
    throw new Error("Unsafe execution failure policy");
  }
});
