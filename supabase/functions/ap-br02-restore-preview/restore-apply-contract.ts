/**
 * AP-BR02 Restore Apply V1 contract.
 *
 * Pure fail-closed validator shared by the server-side Apply handler and tests.
 * It validates the reviewed six-table write scope and strips every unapproved field.
 * It is not a database executor and never performs writes.
 */

export const RESTORE_APPLY_TABLES = Object.freeze([
  "positions", "players", "seasons", "training_series", "trainings", "matchdays",
]);

const INSERT_FIELDS = Object.freeze({
  positions: ["id", "name", "sort_order", "color"],
  players: ["id", "name", "first_name", "last_name", "birth_year", "preferred_foot", "level", "notes", "active"],
  seasons: ["id", "name", "start_date", "end_date", "is_active"],
  training_series: ["id", "start_date", "end_date", "start_time", "duration_minutes", "weekdays", "location", "name"],
  trainings: ["id", "training_date", "name", "start_time", "duration_minutes", "location", "status", "note", "series_id", "overrides", "season_id"],
  matchdays: ["id", "match_date", "name", "opponent", "location", "notes", "kickoff_time", "duration_minutes", "game_type", "status", "season_id"],
});

const UPDATE_FIELDS = Object.freeze({
  players: ["name", "first_name", "last_name", "birth_year", "preferred_foot", "level", "notes"],
  training_series: ["start_date", "end_date", "start_time", "duration_minutes", "weekdays", "location", "name"],
  trainings: ["training_date", "name", "start_time", "duration_minutes", "location", "status", "note", "series_id", "overrides", "season_id"],
  matchdays: ["match_date", "name", "opponent", "location", "notes", "kickoff_time", "duration_minutes", "game_type", "season_id"],
});

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;
const own = (value: any, key: string): boolean => Object.prototype.hasOwnProperty.call(value, key);
const fail = (code: string): { ok: false; code: string } => ({ ok: false, code });

function exactKeys(value: any, allowed: string[]): boolean {
  return value && typeof value === "object" && !Array.isArray(value) &&
    Object.keys(value).every((key) => allowed.includes(key));
}

/**
 * Validates a server-derived row plan and the user's explicit confirmation
 * of every proposed INSERT/UPDATE. Returns a sanitized immutable operation list.
 *
 * confirmedRowKeys format: ["table:<uuid>", ...], derived from the exact plan shown
 * in the preview UI. Extra, missing or duplicate confirmations are rejected.
 */
export function validateRestoreApplyPlan(options: any = {}): any {
  const { plan, targetTeamId, confirmedRowKeys = [] } = options;
  if (typeof targetTeamId !== "string" || !UUID.test(targetTeamId)) return fail("TARGET_TEAM_INVALID");
  if (!plan || typeof plan !== "object" || Array.isArray(plan)) return fail("PLAN_INVALID");
  if (plan.targetTeamId !== targetTeamId) return fail("PLAN_TARGET_MISMATCH");
  if (plan.policy !== "same-team-merge-never-delete-v1") return fail("PLAN_POLICY_UNSUPPORTED");
  if (!["ready", "manual_review", "blocked"].includes(plan.status)) return fail("PLAN_NOT_APPLYABLE");
  if (plan.deleteCount !== 0) return fail("DELETE_OPERATION_FORBIDDEN");
  if (!Array.isArray(plan.rows) || !Array.isArray(confirmedRowKeys)) return fail("PLAN_ROWS_INVALID");

  const confirmations = new Set(confirmedRowKeys);
  if (confirmations.size !== confirmedRowKeys.length ||
      confirmedRowKeys.some((key) => typeof key !== "string")) return fail("CONFIRMATION_SET_INVALID");

  const seen = new Set();
  const requiredConfirmations = new Set();
  const operations = [];
  const counts = { insert: 0, update: 0, keep: 0, conflict: 0, blocked: 0, review: 0 };

  for (const row of plan.rows) {
    if (!row || typeof row !== "object" || Array.isArray(row)) return fail("PLAN_ROW_INVALID");
    const { table, identity, operation, status, reason } = row;
    const tableName = String(table);
    if (!RESTORE_APPLY_TABLES.includes(tableName)) {
      if (operation === "blocked" && status === "blocked" &&
          reason === "TABLE_NOT_IN_CORE_V1_WRITE_SCOPE" && tableName.length > 0) {
        counts.blocked++;
        operations.push({ table: tableName, operation: "blocked", reason });
        continue;
      }
      return fail("TABLE_OUTSIDE_V1_WRITE_SCOPE");
    }
    if (!identity || typeof identity !== "object" || !UUID.test(String(identity.id || ""))) return fail("ROW_IDENTITY_INVALID");
    const key = tableName + ":" + identity.id;
    if (seen.has(key)) return fail("DUPLICATE_ROW_OPERATION");
    seen.add(key);

    if (operation === "keep" && status === "ready") {
      counts.keep++;
      if (own(row, "insertData") || own(row, "updateData") || own(row, "updateFields")) return fail("KEEP_HAS_WRITE_PAYLOAD");
      operations.push({ table: tableName, id: identity.id, operation: "keep", reason });
      continue;
    }

    if (operation === "insert" && status === "review") {
      counts.insert++;
      counts.review++;
      requiredConfirmations.add(key);
      if (!exactKeys(row.insertData, ["team_id", ...INSERT_FIELDS[tableName as keyof typeof INSERT_FIELDS]])) return fail("INSERT_FIELD_NOT_ALLOWED");
      if (row.insertData.team_id !== targetTeamId || row.insertData.id !== identity.id) return fail("INSERT_SCOPE_OR_ID_MISMATCH");
      operations.push({ table: tableName, id: identity.id, operation: "insert", data: row.insertData, reason });
      continue;
    }

    if (operation === "update_newer" && status === "review") {
      counts.update++;
      counts.review++;
      requiredConfirmations.add(key);
      const allowed: string[] = UPDATE_FIELDS[tableName as keyof typeof UPDATE_FIELDS] || [];
      if (!allowed.length || !Array.isArray(row.updateFields) || !row.updateFields.length ||
          new Set(row.updateFields).size !== row.updateFields.length ||
          row.updateFields.some((field: string) => !allowed.includes(field)) ||
          !exactKeys(row.updateData, allowed) ||
          Object.keys(row.updateData).length !== row.updateFields.length ||
          row.updateFields.some((field: string) => !own(row.updateData, field))) return fail("UPDATE_FIELD_NOT_ALLOWED");
      operations.push({ table: tableName, id: identity.id, operation: "update_newer", fields: row.updateFields, data: row.updateData, reason });
      continue;
    }

    return fail("ROW_OPERATION_NOT_APPLYABLE");
  }

  if (confirmations.size !== requiredConfirmations.size ||
      [...requiredConfirmations].some((key) => !confirmations.has(key)) ||
      [...confirmations].some((key) => !requiredConfirmations.has(key))) return fail("ROW_CONFIRMATION_MISMATCH");

  if (!plan.counts || Object.keys(counts).some((key) => Number(plan.counts[key] || 0) !== counts[key as keyof typeof counts])) {
    return fail("PLAN_COUNTS_MISMATCH");
  }
  if (plan.status === "ready" && (counts.review > 0 || counts.blocked > 0)) return fail("PLAN_STATUS_MISMATCH");
  if (plan.status === "manual_review" && (counts.review === 0 || counts.blocked > 0)) return fail("PLAN_STATUS_MISMATCH");
  if (plan.status === "blocked" && (counts.blocked === 0 ||
      operations.some((item) => item.operation === "blocked" && item.reason !== "TABLE_NOT_IN_CORE_V1_WRITE_SCOPE"))) {
    return fail("PLAN_STATUS_MISMATCH");
  }

  return {
    ok: true,
    targetTeamId,
    operations,
    counts,
    writeCount: counts.insert + counts.update,
    deleteCount: 0,
    policy: "same-team-merge-never-delete-v1",
  };
}
