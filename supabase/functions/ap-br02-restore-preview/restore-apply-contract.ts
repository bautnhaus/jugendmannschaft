/**
 * AP-BR02 Restore Apply V1 contract.
 *
 * Pure fail-closed validator for the server-derived row plan.
 * This module performs no database access or writes.
 */
import { DISCIPLINE_COLUMNS, DISCIPLINE_SKIP_REASONS, DISCIPLINE_TABLES, DISCIPLINE_WRITE_TABLES } from "./restore-discipline-plan.js";
import { TRANSFER_INSERT_FIELDS } from "./restore-row-plan.js";

export const RESTORE_APPLY_TABLES = Object.freeze([
  "positions", "players", "seasons", "training_series", "trainings", "matchdays",
]);

// Restore V2 Schritt 2: Zuordnungstabellen der Trainings, nur insert/keep.
// Restore V2 Schritt 4: Nominierungen/Einsätze, zusätzlich skip (inaktiv/gesperrt).
// E24 Paket 4b-1: Anwesenheit und Zu-/Absagen zusätzlich skip, wenn der Spieler vor dem Termin gewechselt ist.
type LinkSpec = { parent: string; values: string[]; insert: string[]; requiredInsert: string[]; skipReasons: string[] };
export const RESTORE_APPLY_LINK_TABLES: Readonly<Record<string, LinkSpec>> = Object.freeze({
  attendance: { parent: "training_id", values: ["present"], insert: ["training_id", "player_id", "present"], requiredInsert: ["training_id", "player_id", "present"], skipReasons: ["PLAYER_TRANSFERRED_OUT"] },
  training_responses: { parent: "training_id", values: ["status"], insert: ["training_id", "player_id", "status", "created_at"], requiredInsert: ["training_id", "player_id", "status"], skipReasons: ["PLAYER_TRANSFERRED_OUT"] },
  matchday_players: {
    parent: "matchday_id", values: ["available", "team_number", "goalkeeper", "played"],
    insert: ["matchday_id", "player_id", "available", "team_number", "goalkeeper", "played"],
    requiredInsert: ["matchday_id", "player_id", "available", "team_number", "goalkeeper", "played"],
    skipReasons: ["MATCHDAY_PLAYER_INACTIVE", "MATCHDAY_PLAYER_SUSPENDED"],
  },
});
function linkInsertValueValid(table: string, data: any): boolean {
  if (table === "attendance") return typeof data.present === "boolean";
  if (table === "training_responses") return ["open", "yes", "no"].includes(data.status);
  return typeof data.available === "boolean" && typeof data.goalkeeper === "boolean" &&
    (data.played === null || typeof data.played === "boolean") &&
    (data.team_number === null || (Number.isInteger(data.team_number) && data.team_number >= 1 && data.team_number <= 4));
}

const INSERT_FIELDS = Object.freeze({
  positions: ["id", "name", "sort_order", "color", "created_at"],
  players: ["id", "name", "first_name", "last_name", "birth_year", "preferred_foot", "level", "notes", "active", "created_at", "updated_at"],
  seasons: ["id", "name", "start_date", "end_date", "is_active", "created_at", "updated_at"],
  training_series: ["id", "start_date", "end_date", "start_time", "duration_minutes", "weekdays", "location", "name", "created_at", "updated_at"],
  trainings: ["id", "training_date", "name", "start_time", "duration_minutes", "location", "status", "note", "series_id", "overrides", "season_id", "created_at", "updated_at"],
  matchdays: ["id", "match_date", "name", "opponent", "location", "notes", "kickoff_time", "duration_minutes", "game_type", "status", "season_id", "created_at", "updated_at"],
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
  return value !== null && typeof value === "object" && !Array.isArray(value) &&
    Object.keys(value).every((key) => allowed.includes(key));
}

/**
 * Validates the exact planner output shape:
 * status values ready/manual_review/blocked; INSERT and UPDATE_NEWER proposals
 * are manual_review; conflicts are explicitly KEEP_CURRENT_SKIP_BACKUP;
 * known non-core rows are BLOCKED and carry no identity.
 */
export function validateRestoreApplyPlan(options: any = {}): any {
  const { plan, targetTeamId, confirmedRowKeys = [], packageVersion = 1 } = options;
  if (typeof targetTeamId !== "string" || !UUID.test(targetTeamId)) return fail("TARGET_TEAM_INVALID");
  if (!plan || typeof plan !== "object" || Array.isArray(plan)) return fail("PLAN_INVALID");
  if (plan.targetTeamId !== targetTeamId) return fail("PLAN_TARGET_MISMATCH");
  if (plan.policy !== "same-team-merge-never-delete-v1") return fail("PLAN_POLICY_UNSUPPORTED");
  if (!["ready", "manual_review", "blocked"].includes(plan.status)) return fail("PLAN_NOT_APPLYABLE");
  if (plan.deleteCount !== 0) return fail("DELETE_OPERATION_FORBIDDEN");
  if (!Array.isArray(plan.rows) || !Array.isArray(confirmedRowKeys)) return fail("PLAN_ROWS_INVALID");
  if (confirmedRowKeys.some((key: unknown) => typeof key !== "string")) return fail("CONFIRMATION_SET_INVALID");

  const confirmations = new Set(confirmedRowKeys);
  if (confirmations.size !== confirmedRowKeys.length) return fail("CONFIRMATION_SET_INVALID");
  const seen = new Set<string>();
  const requiredConfirmations = new Set<string>();
  const operations: any[] = [];
  const counts = { insert: 0, update: 0, keep: 0, conflict: 0, blocked: 0, review: 0, skip: 0, relink: 0 };

  for (const row of plan.rows) {
    if (!row || typeof row !== "object" || Array.isArray(row)) return fail("PLAN_ROW_INVALID");
    const table = typeof row.table === "string" ? row.table : "";
    const { identity, operation, status, reason } = row;

    const link = RESTORE_APPLY_LINK_TABLES[table];
    if (link && identity !== null) {
      const pf = link.parent;
      if (!identity || typeof identity !== "object" || !exactKeys(identity, [pf, "player_id"]) ||
          !UUID.test(String(identity[pf] || "")) || !UUID.test(String(identity.player_id || ""))) {
        return fail("ROW_IDENTITY_INVALID");
      }
      const key = table + ":" + identity[pf] + ":" + identity.player_id;
      if (seen.has(key)) return fail("DUPLICATE_ROW_OPERATION");
      seen.add(key);
      if (operation === "keep" && status === "ready") {
        const expected = row.expectedCurrent;
        if (own(row, "insertData") || !exactKeys(expected, [pf, "player_id", ...link.values]) ||
            expected[pf] !== identity[pf] || expected.player_id !== identity.player_id ||
            link.values.some((field) => !own(expected, field))) return fail("KEEP_EXPECTED_STATE_INVALID");
        counts.keep++;
        operations.push({ table, key, operation: "keep", expectedCurrent: expected, reason });
        continue;
      }
      if (operation === "skip" && status === "ready") {
        if (!link.skipReasons.includes(reason) || own(row, "insertData")) return fail("ROW_OPERATION_NOT_APPLYABLE");
        counts.skip++;
        operations.push({ table, key, operation: "skip", reason });
        continue;
      }
      if (operation === "insert" && status === "manual_review") {
        const data = row.insertData;
        if (!exactKeys(data, link.insert) || link.requiredInsert.some((field) => !own(data, field)) ||
            data[pf] !== identity[pf] || data.player_id !== identity.player_id) return fail("INSERT_FIELD_NOT_ALLOWED");
        if (!linkInsertValueValid(table, data)) return fail("INSERT_VALUE_INVALID");
        counts.insert++;
        counts.review++;
        requiredConfirmations.add(key);
        operations.push({ table, key, operation: "insert", data, reason, sideEffects: row.sideEffects || [] });
        continue;
      }
      if (operation === "blocked" && status === "blocked") return fail("CORE_ROW_BLOCKED");
      return fail("ROW_OPERATION_NOT_APPLYABLE");
    }

    // Restore V2 Schritt 5: Disziplin-Verbund (Spiegel von apply_restore_discipline_rows_v1).
    // Alte Pläne mit Scope-Ausschluss (identity null) laufen weiter über den Zweig unten.
    if ((DISCIPLINE_WRITE_TABLES as readonly string[]).includes(table) && identity !== null) {
      if (!identity || typeof identity !== "object" || !exactKeys(identity, ["id"]) || !UUID.test(String(identity.id || ""))) {
        return fail("ROW_IDENTITY_INVALID");
      }
      const key = table + ":" + identity.id;
      if (seen.has(key)) return fail("DUPLICATE_ROW_OPERATION");
      seen.add(key);
      const columns: string[] = (DISCIPLINE_COLUMNS as any)[table];
      if (operation === "keep" && status === "ready") {
        if (own(row, "insertData") || own(row, "relinkData")) return fail("KEEP_HAS_WRITE_PAYLOAD");
        counts.keep++;
        operations.push({ table, id: identity.id, operation: "keep", reason });
        continue;
      }
      if (operation === "skip" && status === "ready") {
        if (!(DISCIPLINE_SKIP_REASONS as readonly string[]).includes(reason) || own(row, "insertData") || own(row, "relinkData")) {
          return fail("ROW_OPERATION_NOT_APPLYABLE");
        }
        counts.skip++;
        operations.push({ table, id: identity.id, operation: "skip", reason });
        continue;
      }
      if (operation === "relink" && status === "manual_review") {
        if (!(DISCIPLINE_TABLES as readonly string[]).includes(table) || own(row, "insertData") ||
            !exactKeys(row.relinkData, ["player_id"]) || !UUID.test(String(row.relinkData.player_id || ""))) {
          return fail("ROW_OPERATION_NOT_APPLYABLE");
        }
        counts.relink++;
        counts.review++;
        requiredConfirmations.add(key);
        operations.push({ table, id: identity.id, operation: "relink", data: row.relinkData, reason });
        continue;
      }
      if (operation === "insert" && status === "manual_review") {
        const data = row.insertData;
        if (!exactKeys(data, columns) || columns.some((field) => !own(data, field))) return fail("INSERT_FIELD_NOT_ALLOWED");
        if (data.id !== identity.id || (columns.includes("team_id") && data.team_id !== targetTeamId)) return fail("INSERT_SCOPE_OR_ID_MISMATCH");
        counts.insert++;
        counts.review++;
        requiredConfirmations.add(key);
        operations.push({ table, id: identity.id, operation: "insert", data, reason, notices: row.notices || [] });
        continue;
      }
      if (operation === "blocked" && status === "blocked") return fail("CORE_ROW_BLOCKED");
      return fail("ROW_OPERATION_NOT_APPLYABLE");
    }

    // E24 Paket 4b-2 (Spiegel der Apply-RPC): Zeiträume neu eingefügter Spieler.
    if (table === "player_team_memberships" && identity !== null) {
      if (!identity || typeof identity !== "object" || !exactKeys(identity, ["player_id"]) || !UUID.test(String(identity.player_id || ""))) {
        return fail("ROW_IDENTITY_INVALID");
      }
      const key = table + ":" + identity.player_id;
      if (seen.has(key)) return fail("DUPLICATE_ROW_OPERATION");
      seen.add(key);
      if (operation !== "replace_initial" || status !== "ready") {
        return fail(operation === "blocked" ? "CORE_ROW_BLOCKED" : "ROW_OPERATION_NOT_APPLYABLE");
      }
      const playerInserted = plan.rows.some((r: any) => r?.table === "players" && r?.operation === "insert" &&
        r?.status === "manual_review" && r?.identity?.id === identity.player_id);
      if (!playerInserted) return fail("MEMBERSHIP_PLAYER_NOT_INSERTED");
      if (!Array.isArray(row.memberships) || row.memberships.length < 1 || row.memberships.length > 50 ||
          row.memberships.some((m: any) => !exactKeys(m, ["id", "team_id", "valid_from", "valid_to", "start_reason", "end_reason", "created_at"]) ||
            m.team_id !== targetTeamId || typeof m.valid_from !== "string" || typeof m.start_reason !== "string")) {
        return fail("INSERT_FIELD_NOT_ALLOWED");
      }
      operations.push({ table, key, operation: "replace_initial", memberships: row.memberships, reason });
      continue;
    }

    // E24 Paket 4b-2 (Spiegel der Apply-RPC): Wechselprotokoll nur ergänzen, nur Backup-Format 2.
    if (table === "player_team_transfers" && identity !== null) {
      if (packageVersion !== 2) return fail("TABLE_OUTSIDE_V1_WRITE_SCOPE");
      if (!identity || typeof identity !== "object" || !exactKeys(identity, ["id"]) || !UUID.test(String(identity.id || ""))) {
        return fail("ROW_IDENTITY_INVALID");
      }
      const key = table + ":" + identity.id;
      if (seen.has(key)) return fail("DUPLICATE_ROW_OPERATION");
      seen.add(key);
      if (operation === "keep" && status === "ready") {
        if (own(row, "insertData")) return fail("KEEP_HAS_WRITE_PAYLOAD");
        counts.keep++;
        operations.push({ table, id: identity.id, operation: "keep", reason });
        continue;
      }
      if (operation === "insert" && status === "manual_review") {
        const data = row.insertData;
        if (!exactKeys(data, [...TRANSFER_INSERT_FIELDS]) || data.id !== identity.id ||
            (data.from_team_id !== targetTeamId && data.to_team_id !== targetTeamId) ||
            !["transfer", "return"].includes(data.kind)) return fail("INSERT_FIELD_NOT_ALLOWED");
        counts.insert++;
        counts.review++;
        requiredConfirmations.add(key);
        operations.push({ table, id: identity.id, operation: "insert", data, reason });
        continue;
      }
      if (operation === "blocked" && status === "blocked") return fail("CORE_ROW_BLOCKED");
      return fail("ROW_OPERATION_NOT_APPLYABLE");
    }

    if (!RESTORE_APPLY_TABLES.includes(table)) {
      if (operation === "blocked" && status === "blocked" &&
          reason === "TABLE_NOT_IN_CORE_V1_WRITE_SCOPE" && identity === null) {
        counts.blocked++;
        operations.push({ table, operation: "blocked", reason });
        continue;
      }
      return fail("TABLE_OUTSIDE_V1_WRITE_SCOPE");
    }

    if (!identity || typeof identity !== "object" || !UUID.test(String(identity.id || ""))) {
      return fail("ROW_IDENTITY_INVALID");
    }
    const key = table + ":" + identity.id;
    if (seen.has(key)) return fail("DUPLICATE_ROW_OPERATION");
    seen.add(key);

    if (operation === "keep" && status === "ready") {
      counts.keep++;
      if (own(row, "insertData") || own(row, "updateData") || own(row, "updateFields")) return fail("KEEP_HAS_WRITE_PAYLOAD");
      const expected = row.expectedCurrent;
      if (!expected || typeof expected !== "object" || Array.isArray(expected) ||
          expected.id !== identity.id || expected.team_id !== targetTeamId) {
        return fail("KEEP_EXPECTED_STATE_INVALID");
      }
      operations.push({ table, id: identity.id, operation: "keep", expectedCurrent: expected, reason });
      continue;
    }

    if (operation === "insert" && status === "manual_review") {
      counts.insert++;
      counts.review++;
      requiredConfirmations.add(key);
      const data = row.insertData;
      if (!exactKeys(data, ["team_id", ...INSERT_FIELDS[table as keyof typeof INSERT_FIELDS]])) return fail("INSERT_FIELD_NOT_ALLOWED");
      if (data.team_id !== targetTeamId || data.id !== identity.id) return fail("INSERT_SCOPE_OR_ID_MISMATCH");
      operations.push({ table, id: identity.id, operation: "insert", data, reason });
      continue;
    }

    if (operation === "update_newer" && status === "manual_review") {
      counts.update++;
      counts.review++;
      requiredConfirmations.add(key);
      const allowed: string[] = UPDATE_FIELDS[table as keyof typeof UPDATE_FIELDS] || [];
      const expectedFields = ["id", "team_id", "updated_at", ...allowed];
      const expected = row.expectedCurrent;
      if (!allowed.length || !Array.isArray(row.updateFields) || !row.updateFields.length ||
          new Set(row.updateFields).size !== row.updateFields.length ||
          row.updateFields.some((field: string) => !allowed.includes(field)) ||
          !exactKeys(row.updateData, allowed) ||
          Object.keys(row.updateData).length !== row.updateFields.length ||
          row.updateFields.some((field: string) => !own(row.updateData, field))) {
        return fail("UPDATE_FIELD_NOT_ALLOWED");
      }
      if (!exactKeys(expected, expectedFields) ||
          expected.id !== identity.id || expected.team_id !== targetTeamId ||
          typeof expected.updated_at !== "string" || !Number.isFinite(Date.parse(expected.updated_at))) {
        return fail("UPDATE_EXPECTED_STATE_INVALID");
      }
      operations.push({
        table, id: identity.id, operation: "update_newer", fields: row.updateFields,
        data: row.updateData, expectedCurrent: expected, reason
      });
      continue;
    }

    if (operation === "conflict" && status === "manual_review" &&
        row.resolution === "KEEP_CURRENT_SKIP_BACKUP") {
      counts.conflict++;
      counts.review++;
      operations.push({ table, id: identity.id, operation: "keep", reason: "CONFLICT_KEEP_CURRENT_SKIP_BACKUP" });
      continue;
    }

    if (operation === "blocked" && status === "blocked") {
      // A blocked core row makes the entire Apply plan ineligible.
      return fail("CORE_ROW_BLOCKED");
    }
    return fail("ROW_OPERATION_NOT_APPLYABLE");
  }

  if (confirmations.size !== requiredConfirmations.size ||
      [...requiredConfirmations].some((key) => !confirmations.has(key)) ||
      [...confirmations].some((key) => !requiredConfirmations.has(key))) return fail("ROW_CONFIRMATION_MISMATCH");

  if (!plan.counts || Object.keys(counts).some((key) =>
    Number(plan.counts[key] || 0) !== counts[key as keyof typeof counts])) return fail("PLAN_COUNTS_MISMATCH");

  const expectedStatus = counts.blocked > 0 ? "blocked" : counts.review > 0 ? "manual_review" : "ready";
  if (plan.status !== expectedStatus) return fail("PLAN_STATUS_MISMATCH");

  return {
    ok: true,
    targetTeamId,
    operations,
    counts,
    writeCount: counts.insert + counts.update + counts.relink,
    deleteCount: 0,
    policy: "same-team-merge-never-delete-v1",
  };
}
