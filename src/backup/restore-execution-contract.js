/**
 * AP-BR02 Restore Execution Contract RS05.1.
 *
 * Pure synthetic contract only. This module MUST NOT execute SQL, access Supabase,
 * perform network requests, or write data. It validates a server-derived plan
 * before a future separately approved transactional executor is implemented.
 *
 * Never accepts a client-authored write payload as authority.
 */

export const EXECUTION_ACTION = Object.freeze({
  INSERT: "insert",
  UPDATE: "update",
  SKIP: "skip"
});

export const EXECUTION_STATUS = Object.freeze({
  READY: "ready",
  BLOCKED: "blocked"
});

// Ordering is retained only for deterministic presentation. It is NOT a DB write
// order or permission to bypass FK/trigger/business-rule validation.
export const RESTORE_TABLE_ORDER = Object.freeze([
  "teams",
  "positions",
  "players",
  "seasons",
  "training_series",
  "trainings",
  "matchdays",
  "player_positions",
  "attendance",
  "training_players",
  "training_trainers",
  "training_responses",
  "matchday_players",
  "matchday_attendance",
  "matchday_trainers",
  "matchday_recommendation_runs",
  "matchday_recommendation_players",
  "team_season_closure_audit",
  "training_behavior_events",
  "training_suspensions",
  "training_suspension_exceptions",
  "matchday_early_suspension_resets",
  "matchday_nomination_reminders",
  "team_suspension_game_type_settings",
  "team_suspension_game_types"
]);

const TABLE_ORDER = new Map(RESTORE_TABLE_ORDER.map((name, index) => [name, index]));

// V1 fail-closed write policy. Teams are context-only. Tables with actor,
// audit, discipline, recommendation, or known trigger side effects remain blocked
// until their complete DB trigger/FK behavior has a separately reviewed contract.
const CONTEXT_ONLY_TABLES = new Set(["teams"]);
const EXECUTION_BLOCKED_TABLES = new Set([
  "matchday_players", "training_behavior_events", "training_suspensions",
  "training_suspension_exceptions", "matchday_early_suspension_resets",
  "matchday_nomination_reminders", "team_suspension_game_type_settings",
  "team_suspension_game_types", "team_season_closure_audit",
  "matchday_recommendation_runs", "matchday_recommendation_players",
  "training_trainers", "matchday_trainers"
]);
const INSERT_ALLOWED_TABLES = new Set([
  "positions", "players", "seasons", "training_series", "trainings", "matchdays"
]);
const ALLOWED_ACTIONS = new Set(Object.values(EXECUTION_ACTION));

const INSERT_ONLY_TABLES = new Set([
  "positions", "player_positions", "attendance", "training_players", "training_trainers", "training_responses",
  "matchday_players", "matchday_trainers", "matchday_recommendation_runs", "matchday_recommendation_players",
  "training_behavior_events", "training_suspensions", "training_suspension_exceptions",
  "matchday_early_suspension_resets", "matchday_nomination_reminders",
  "team_suspension_game_type_settings", "team_suspension_game_types", "team_season_closure_audit"
]);

// Must remain aligned with restore-operation-contract.js MUTABLE_FIELDS.
// This second server-side allowlist is intentional defense in depth.
const UPDATE_FIELD_ALLOWLIST = Object.freeze({
  players: ["name", "first_name", "last_name", "birth_year", "preferred_foot", "level", "notes"],
  seasons: ["name", "start_date", "end_date", "is_active"],
  training_series: ["start_date", "end_date", "start_time", "duration_minutes", "weekdays", "location", "name"],
  trainings: ["training_date", "name", "start_time", "duration_minutes", "location", "note", "series_id", "overrides", "season_id"],
  matchdays: ["match_date", "name", "opponent", "location", "notes", "kickoff_time", "duration_minutes", "game_type", "season_id"],
  matchday_attendance: ["present"]
});

const fail = (code, details = {}) => ({
  status: EXECUTION_STATUS.BLOCKED,
  reason: code,
  details
});

function hasOwn(object, key) {
  return Object.prototype.hasOwnProperty.call(object, key);
}

/**
 * Validates a synthetic server-derived decision list.
 *
 * Expected decisions:
 * { table, operation, reason, resolution?, rowKey, fields? }
 *
 * The row data itself is intentionally absent. A future server executor must
 * derive and validate rows from the uploaded package on the server, never trust
 * a client-provided INSERT/UPDATE payload.
 */
/** @param {{ decisions?: any[], allowedTables?: string[], scopeTeamId?: string, targetTeamId?: string, previewFingerprint?: string, confirmedPreviewFingerprint?: string }} input */
export function buildRestoreExecutionPlan({
  decisions,
  allowedTables = [],
  scopeTeamId,
  targetTeamId,
  previewFingerprint,
  confirmedPreviewFingerprint
} = {}) {
  if (!Array.isArray(decisions)) return fail("DECISIONS_INVALID");
  if (!Array.isArray(allowedTables) || !allowedTables.length) return fail("TABLE_ALLOWLIST_MISSING");
  if (typeof scopeTeamId !== "string" || !scopeTeamId) return fail("SCOPE_TEAM_MISSING");
  if (targetTeamId !== scopeTeamId) return fail("TARGET_SCOPE_MISMATCH");
  if (typeof previewFingerprint !== "string" || !previewFingerprint ||
      previewFingerprint !== confirmedPreviewFingerprint) {
    return fail("PREVIEW_CONFIRMATION_STALE");
  }

  const allowed = new Set(allowedTables);
  for (const table of allowed) {
    if (!TABLE_ORDER.has(table)) return fail("TABLE_NOT_SUPPORTED", { table });
  }

  const seen = new Set();
  const operations = [];

  for (const decision of decisions) {
    if (!decision || typeof decision !== "object" || Array.isArray(decision)) {
      return fail("DECISION_SHAPE_INVALID");
    }
    const { table, operation, reason, resolution, rowKey, fields } = decision;
    if (!allowed.has(table) || !TABLE_ORDER.has(table)) {
      return fail("TABLE_NOT_ALLOWED", { table });
    }
    if (CONTEXT_ONLY_TABLES.has(table) && operation !== "keep") {
      return fail("CONTEXT_TABLE_WRITE_FORBIDDEN", { table, operation });
    }
    if (EXECUTION_BLOCKED_TABLES.has(table) && operation !== "keep") {
      return fail("TABLE_REQUIRES_SEPARATE_TRIGGER_REVIEW", { table, operation });
    }
    if (typeof rowKey !== "string" || !rowKey) return fail("ROW_IDENTITY_MISSING", { table });
    const identity = table + "\u001f" + rowKey;
    if (seen.has(identity)) return fail("DUPLICATE_DECISION", { table, rowKey });
    seen.add(identity);

    if (operation === "conflict" && resolution === "KEEP_CURRENT_SKIP_BACKUP") {
      if (!INSERT_ONLY_TABLES.has(table) || reason !== "INSERT_ONLY_IDENTITY_COLLISION") return fail("CONFLICT_RESOLUTION_NOT_ALLOWED", { table, rowKey, reason });
      if (EXECUTION_BLOCKED_TABLES.has(table)) return fail("TABLE_REQUIRES_SEPARATE_TRIGGER_REVIEW", { table, rowKey });
      operations.push({ table, action: EXECUTION_ACTION.SKIP, reason: "KEEP_CURRENT_SKIP_BACKUP", rowKey });
      continue;
    }
    if (operation === "keep") {
      operations.push({ table, action: EXECUTION_ACTION.SKIP, reason: reason || "KEEP_CURRENT", rowKey });
      continue;
    }
    if (operation === "insert") {
      if (!INSERT_ALLOWED_TABLES.has(table)) return fail("TABLE_INSERT_NOT_SUPPORTED", { table });
      operations.push({ table, action: EXECUTION_ACTION.INSERT, reason: reason || "MISSING_ALLOWED_ROW", rowKey });
      continue;
    }
    if (operation === "update_newer") {
      const allowedFields = UPDATE_FIELD_ALLOWLIST[table] || [];
      if (INSERT_ONLY_TABLES.has(table)) return fail("UPDATE_FOR_INSERT_ONLY_TABLE", { table, rowKey });
      if (!Array.isArray(fields) || !fields.length ||
          fields.some(field => typeof field !== "string" || !allowedFields.includes(field)) ||
          new Set(fields).size !== fields.length) {
        return fail("UPDATE_FIELDS_NOT_ALLOWLISTED", { table, rowKey, fields });
      }
      if (reason !== "BACKUP_STRICTLY_NEWER") return fail("UPDATE_REASON_INVALID", { table, rowKey, reason });
      operations.push({ table, action: EXECUTION_ACTION.UPDATE, reason: "BACKUP_STRICTLY_NEWER", rowKey, fields: [...fields] });
      continue;
    }
    if (operation === "conflict") return fail("UNRESOLVED_CONFLICT", { table, rowKey, resolution: resolution || null });
    if (operation === "blocked") return fail("PLANNER_BLOCKED_OPERATION", { table, rowKey, reason });
    if (ALLOWED_ACTIONS.has(operation)) return fail("RAW_ACTION_NOT_A_PLANNER_DECISION", { table, rowKey, operation });
    return fail("OPERATION_UNKNOWN", { table, rowKey, operation });
  }

  // Stable deterministic presentation order only; the future SQL executor must derive\n  // and validate actual FK dependency order independently.
  operations.sort((a, b) => TABLE_ORDER.get(a.table) - TABLE_ORDER.get(b.table));

  // Absolute safety invariant: this plan can never contain a delete operation.
  if (operations.some(item => item.action === "delete" || item.action === "truncate")) {
    return fail("NEVER_DELETE_INVARIANT");
  }

  return Object.freeze({
    status: EXECUTION_STATUS.READY,
    scopeTeamId,
    previewFingerprint,
    operationCount: operations.length,
    insertCount: operations.filter(x => x.action === EXECUTION_ACTION.INSERT).length,
    updateCount: operations.filter(x => x.action === EXECUTION_ACTION.UPDATE).length,
    skipCount: operations.filter(x => x.action === EXECUTION_ACTION.SKIP).length,
    deleteCount: 0,
    operations
  });
}

/** A retry token must be bound to one exact confirmed preview and scope. */
export function validateRestoreAttempt({ attemptId, scopeTeamId, previewFingerprint } = {}) {
  if (typeof attemptId !== "string" || attemptId.length < 16 || attemptId.length > 128) {
    return fail("ATTEMPT_ID_INVALID");
  }
  if (typeof scopeTeamId !== "string" || !scopeTeamId) return fail("SCOPE_TEAM_MISSING");
  if (typeof previewFingerprint !== "string" || !previewFingerprint) return fail("PREVIEW_FINGERPRINT_MISSING");
  return Object.freeze({ status: EXECUTION_STATUS.READY, attemptId, scopeTeamId, previewFingerprint });
}

/** Future executor contract: any unexpected failure must roll back the whole batch. */
export function executionFailurePolicy() {
  return Object.freeze({
    transaction: "single_atomic_transaction",
    onUnexpectedError: "rollback_all",
    partialCommitAllowed: false,
    retryRequiresSameAttemptIdAndFingerprint: true,
    deleteAllowed: false,
    storageWritesIncluded: false
  });
}
