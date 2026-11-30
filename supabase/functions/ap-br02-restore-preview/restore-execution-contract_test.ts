import {
  buildRestoreExecutionPlan,
  executionFailurePolicy,
  validateRestoreAttempt
} from "../../../src/backup/restore-execution-contract.js";

const base = {
  allowedTables: ["teams", "positions", "players", "matchdays", "matchday_players"],
  scopeTeamId: "team-a",
  targetTeamId: "team-a",
  previewFingerprint: "preview-fingerprint-0001",
  confirmedPreviewFingerprint: "preview-fingerprint-0001"
};

Deno.test("RS05.1 deterministic table ordering is retained for safe core rows", () => {
  const result = buildRestoreExecutionPlan({
    ...base,
    decisions: [
      { table: "players", operation: "insert", rowKey: "p-1" },
      { table: "positions", operation: "insert", rowKey: "pos-1" },
      { table: "teams", operation: "keep", rowKey: "team-a" }
    ]
  });
  if (result.status !== "ready") throw new Error(JSON.stringify(result));
  if (result.operations.map(x => x.table).join(",") !== "teams,positions,players") {
    throw new Error("Unexpected table order");
  }
});

Deno.test("RS05.3 trigger-sensitive matchday player conflict remains blocked pending review", () => {
  const result = buildRestoreExecutionPlan({
    ...base,
    decisions: [{
      table: "matchday_players",
      operation: "conflict",
      reason: "INSERT_ONLY_IDENTITY_COLLISION",
      resolution: "KEEP_CURRENT_SKIP_BACKUP",
      rowKey: "md-1|p-1"
    }]
  });
  if (result.status !== "blocked" || result.reason !== "TABLE_REQUIRES_SEPARATE_TRIGGER_REVIEW") {
    throw new Error(JSON.stringify(result));
  }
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
  if (result.status !== "blocked" || result.reason !== "UPDATE_FIELDS_NOT_ALLOWLISTED") throw new Error(JSON.stringify(result));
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

Deno.test("RS05.2 protected and unknown UPDATE fields are rejected", () => {
  for (const field of ["team_id", "id", "created_at", "team_number", "goalkeeper", "arbitrary_column"]) {
    const result = buildRestoreExecutionPlan({
      ...base,
      decisions: [{ table: "players", operation: "update_newer", reason: "BACKUP_STRICTLY_NEWER", rowKey: "p-1", fields: [field] }]
    });
    if (result.status !== "blocked" || result.reason !== "UPDATE_FIELDS_NOT_ALLOWLISTED") {
      throw new Error("Unsafe field accepted: " + field + " " + JSON.stringify(result));
    }
  }
});

Deno.test("RS05.2 INSERT-only tables cannot receive UPDATE decisions", () => {
  const result = buildRestoreExecutionPlan({
    ...base,
    decisions: [{ table: "matchday_players", operation: "update_newer", reason: "BACKUP_STRICTLY_NEWER", rowKey: "md-1|p-1", fields: ["team_number"] }]
  });
  if (result.status !== "blocked" || result.reason !== "TABLE_REQUIRES_SEPARATE_TRIGGER_REVIEW") throw new Error(JSON.stringify(result));
});

Deno.test("RS05.2 UPDATE requires the exact Newer-wins reason", () => {
  const result = buildRestoreExecutionPlan({
    ...base,
    decisions: [{ table: "players", operation: "update_newer", reason: "USER_REQUESTED", rowKey: "p-1", fields: ["name"] }]
  });
  if (result.status !== "blocked" || result.reason !== "UPDATE_REASON_INVALID") throw new Error(JSON.stringify(result));
});

Deno.test("RS05.2 valid allowlisted Newer-wins update is accepted", () => {
  const result = buildRestoreExecutionPlan({
    ...base,
    decisions: [{ table: "players", operation: "update_newer", reason: "BACKUP_STRICTLY_NEWER", rowKey: "p-1", fields: ["name", "notes"] }]
  });
  if (result.status !== "ready" || result.updateCount !== 1 ||
      (result.operations[0] as any).fields.join(",") !== "name,notes") throw new Error(JSON.stringify(result));
});

Deno.test("RS05.2 KEEP_CURRENT_SKIP_BACKUP is limited to insert-only identity conflicts", () => {
  const wrongTable = buildRestoreExecutionPlan({
    ...base,
    decisions: [{ table: "players", operation: "conflict", reason: "INSERT_ONLY_IDENTITY_COLLISION", resolution: "KEEP_CURRENT_SKIP_BACKUP", rowKey: "p-1" }]
  });
  const wrongReason = buildRestoreExecutionPlan({
    ...base,
    decisions: [{ table: "matchday_players", operation: "conflict", reason: "TIMESTAMP_UNVERIFIABLE", resolution: "KEEP_CURRENT_SKIP_BACKUP", rowKey: "md-1|p-1" }]
  });
  if (wrongTable.status !== "blocked" || wrongReason.status !== "blocked") {
    throw new Error("Conflict resolution accepted outside its defined case");
  }
});

Deno.test("RS05.3 team rows are context-only and cannot be inserted or updated", () => {
  for (const operation of ["insert", "update_newer"]) {
    const result = buildRestoreExecutionPlan({
      ...base,
      decisions: [{
        table: "teams",
        operation,
        reason: operation === "update_newer" ? "BACKUP_STRICTLY_NEWER" : "MISSING_ALLOWED_ROW",
        rowKey: "team-a",
        fields: operation === "update_newer" ? ["name"] : undefined
      }]
    });
    if (result.status !== "blocked" || result.reason !== "CONTEXT_TABLE_WRITE_FORBIDDEN") {
      throw new Error("Team context write was not blocked: " + JSON.stringify(result));
    }
  }
});

Deno.test("RS05.3 actor-, audit- and trigger-sensitive tables fail closed", () => {
  for (const table of ["training_trainers", "matchday_trainers", "training_suspensions", "team_season_closure_audit", "matchday_recommendation_runs"]) {
    const result = buildRestoreExecutionPlan({
      ...base,
      allowedTables: [table],
      decisions: [{ table, operation: "insert", rowKey: "synthetic-row" }]
    });
    if (result.status !== "blocked" || result.reason !== "TABLE_REQUIRES_SEPARATE_TRIGGER_REVIEW") {
      throw new Error("Sensitive table was not blocked: " + table + " " + JSON.stringify(result));
    }
  }
});


Deno.test("RS05.9 positions remain insert-only because no reliable updated_at marker exists", () => {
  const result = buildRestoreExecutionPlan({
    ...base,
    allowedTables: [...base.allowedTables, "trainings", "seasons"],
    decisions: [{ table: "positions", operation: "update_newer", reason: "BACKUP_STRICTLY_NEWER", rowKey: "pos-1", fields: ["name"] }]
  });
  if (result.status !== "blocked" || result.reason !== "UPDATE_FOR_INSERT_ONLY_TABLE") throw new Error(JSON.stringify(result));
});

Deno.test("RS05.9 seasons cannot be updated until active-season and closure-audit rules are resolved", () => {
  const result = buildRestoreExecutionPlan({
    ...base,
    allowedTables: [...base.allowedTables, "seasons"],
    decisions: [{ table: "seasons", operation: "update_newer", reason: "BACKUP_STRICTLY_NEWER", rowKey: "season-1", fields: ["is_active"] }]
  });
  if (result.status !== "blocked" || result.reason !== "UPDATE_FIELDS_NOT_ALLOWLISTED") throw new Error(JSON.stringify(result));
});

Deno.test("RS05.9 training status is an allowed Newer-wins field", () => {
  const result = buildRestoreExecutionPlan({
    ...base,
    allowedTables: [...base.allowedTables, "trainings"],
    decisions: [{ table: "trainings", operation: "update_newer", reason: "BACKUP_STRICTLY_NEWER", rowKey: "training-1", fields: ["status"] }]
  });
  if (result.status !== "ready" || result.updateCount !== 1) throw new Error(JSON.stringify(result));
});

Deno.test("RS05.9 matchday status remains protected because its trigger reconciles suspension resets", () => {
  const result = buildRestoreExecutionPlan({
    ...base,
    decisions: [{ table: "matchdays", operation: "update_newer", reason: "BACKUP_STRICTLY_NEWER", rowKey: "matchday-1", fields: ["status"] }]
  });
  if (result.status !== "blocked" || result.reason !== "UPDATE_FIELDS_NOT_ALLOWLISTED") throw new Error(JSON.stringify(result));
});
