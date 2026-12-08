/**
 * AP-BR02 row-level restore plan builder (RS05.16).
 *
 * Pure deterministic planning only. Inputs must be server-validated backup rows
 * and server-read target rows. This module has no Supabase, network, SQL or writes.
 * It does not authorize an actor and is not an executor.
 */
import { decideRestoreOperation, OPERATION } from "./restore-operation-contract.js";

export const ROW_PLAN_STATUS = Object.freeze({
  READY: "ready",
  REVIEW: "manual_review",
  BLOCKED: "blocked"
});

const CORE_TABLES = new Set([
  "positions", "players", "seasons", "training_series", "trainings", "matchdays"
]);
// Restore V2 Schritt 2 (Kaderempfehlung): Zuordnungstabellen der Trainings.
// Nur ergänzen, nie überschreiben, nie löschen. Ein abweichender aktueller Wert
// bleibt erhalten (kein Zeitstempel vorhanden, daher keine sichere „neuer“-Regel).
// Schlüssel ist (training_id, player_id); Training und Spieler müssen nach dem
// Kern-Restore zur Zielmannschaft gehören (Prüfung zusätzlich in der Apply-RPC).
export const LINK_TABLES = Object.freeze({
  attendance: Object.freeze({ valueField: "present", insertFields: ["training_id", "player_id", "present"] }),
  training_responses: Object.freeze({ valueField: "status", insertFields: ["training_id", "player_id", "status", "created_at"] }),
});
const RESPONSE_STATUSES = new Set(["open", "yes", "no"]);
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const TRAINING_STATUSES = new Set(["planned", "done", "cancelled"]);
const MATCHDAY_STATUSES = new Set(["planned", "done", "cancelled"]);

// Explicit insert projection derived from the reviewed V1 table matrix.
// Scope and identity are checked separately and team_id is always rebound to targetTeamId.
// RS07 (F-RS07-02): original created_at/updated_at are restored as well, so a
// later preview of the same backup recognises restored rows as unchanged.
const INSERT_FIELDS = Object.freeze({
  positions: ["id", "name", "sort_order", "color", "created_at"],
  players: ["id", "name", "first_name", "last_name", "birth_year", "preferred_foot", "level", "notes", "active", "created_at", "updated_at"],
  seasons: ["id", "name", "start_date", "end_date", "is_active", "created_at", "updated_at"],
  training_series: ["id", "start_date", "end_date", "start_time", "duration_minutes", "weekdays", "location", "name", "created_at", "updated_at"],
  trainings: ["id", "training_date", "name", "start_time", "duration_minutes", "location", "status", "note", "series_id", "overrides", "season_id", "created_at", "updated_at"],
  matchdays: ["id", "match_date", "name", "opponent", "location", "notes", "kickoff_time", "duration_minutes", "game_type", "status", "season_id", "created_at", "updated_at"]
});
const TIMESTAMP_FIELDS = ["created_at", "updated_at"];

const UPDATE_FIELDS = Object.freeze({
  players: ["name", "first_name", "last_name", "birth_year", "preferred_foot", "level", "notes"],
  training_series: ["start_date", "end_date", "start_time", "duration_minutes", "weekdays", "location", "name"],
  trainings: ["training_date", "name", "start_time", "duration_minutes", "location", "status", "note", "series_id", "overrides", "season_id"],
  matchdays: ["match_date", "name", "opponent", "location", "notes", "kickoff_time", "duration_minutes", "game_type", "season_id"]
});

const ID_FIELDS = Object.freeze({
  positions: ["id"], players: ["id"], seasons: ["id"],
  training_series: ["id"], trainings: ["id"], matchdays: ["id"]
});

function own(obj, key) { return Object.prototype.hasOwnProperty.call(obj, key); }
function rowIdentity(table, row) {
  return Object.fromEntries(ID_FIELDS[table].map(field => [field, row?.[field] ?? null]));
}
function project(row, fields, targetTeamId) {
  const result = { team_id: targetTeamId };
  for (const field of fields) {
    if (own(row, field)) result[field] = row[field];
  }
  return result;
}
/** Restored timestamps must parse, must not lie in the future and keep created_at <= updated_at. */
function insertTimestampsValid(row, nowMs) {
  const parsed = {};
  for (const field of TIMESTAMP_FIELDS) {
    if (!own(row, field)) continue;
    const value = row[field];
    const ms = typeof value === "string" ? Date.parse(value) : NaN;
    if (!Number.isFinite(ms) || ms > nowMs) return false;
    parsed[field] = ms;
  }
  return !(parsed.created_at !== undefined && parsed.updated_at !== undefined && parsed.updated_at < parsed.created_at);
}
function result(table, row, operation, status, reason, extra = {}) {
  return { table, identity: rowIdentity(table, row), operation, status, reason, ...extra };
}

function linkValueValid(table, value) {
  if (table === "attendance") return typeof value === "boolean";
  return typeof value === "string" && RESPONSE_STATUSES.has(value);
}

/** Plant Anwesenheit bzw. Zu-/Absagen eines Trainings (nur ergänzen). */
function planLinkTable(table, incomingRows, currentRows, coreRows, backupData, targetData, targetTeamId, now) {
  const spec = LINK_TABLES[table];
  const rows = [];
  const linkResult = (identity, operation, status, reason, extra = {}) =>
    ({ table, identity, operation, status, reason, ...extra });
  // Eltern, die nach dem Restore sicher zur Mannschaft gehören: aktuell vorhanden
  // oder in diesem Plan als Einfügung / unverändert vorgesehen.
  const available = parent => {
    const ids = new Set((targetData[parent] || []).filter(r => r?.team_id === targetTeamId).map(r => String(r.id)));
    for (const r of coreRows) {
      if (r.table === parent && (r.operation === OPERATION.INSERT || r.operation === OPERATION.KEEP || r.operation === OPERATION.UPDATE_NEWER)) {
        ids.add(String(r.identity?.id));
      }
    }
    return ids;
  };
  const trainingIds = available("trainings");
  const playerIds = available("players");
  const currentByKey = new Map();
  for (const row of currentRows) currentByKey.set(String(row?.training_id) + ":" + String(row?.player_id), row);
  const seen = new Set();
  for (const backupRow of incomingRows) {
    const identity = { training_id: backupRow?.training_id ?? null, player_id: backupRow?.player_id ?? null };
    const key = String(identity.training_id) + ":" + String(identity.player_id);
    if (!UUID.test(String(identity.training_id || "")) || !UUID.test(String(identity.player_id || "")) || seen.has(key)) {
      rows.push(linkResult(identity, OPERATION.BLOCKED, ROW_PLAN_STATUS.BLOCKED, "BACKUP_IDENTITY_INVALID"));
      continue;
    }
    seen.add(key);
    if (!trainingIds.has(String(identity.training_id)) || !playerIds.has(String(identity.player_id))) {
      rows.push(linkResult(identity, OPERATION.BLOCKED, ROW_PLAN_STATUS.BLOCKED, "LINK_PARENT_NOT_AVAILABLE"));
      continue;
    }
    const value = backupRow[spec.valueField];
    if (!linkValueValid(table, value)) {
      rows.push(linkResult(identity, OPERATION.BLOCKED, ROW_PLAN_STATUS.BLOCKED, "LINK_VALUE_INVALID"));
      continue;
    }
    const current = currentByKey.get(key);
    if (current) {
      const expectedCurrent = { training_id: identity.training_id, player_id: identity.player_id, [spec.valueField]: current[spec.valueField] };
      rows.push(linkResult(identity, OPERATION.KEEP, ROW_PLAN_STATUS.READY,
        current[spec.valueField] === value ? "LINK_IDENTICAL" : "LINK_CURRENT_VALUE_KEPT", { expectedCurrent }));
      continue;
    }
    const insertData = { training_id: identity.training_id, player_id: identity.player_id, [spec.valueField]: value };
    if (table === "training_responses" && own(backupRow, "created_at") && backupRow.created_at != null) {
      const ms = typeof backupRow.created_at === "string" ? Date.parse(backupRow.created_at) : NaN;
      if (!Number.isFinite(ms) || ms > now) {
        rows.push(linkResult(identity, OPERATION.BLOCKED, ROW_PLAN_STATUS.BLOCKED, "BACKUP_TIMESTAMP_INVALID"));
        continue;
      }
      insertData.created_at = backupRow.created_at;
    }
    rows.push(linkResult(identity, OPERATION.INSERT, ROW_PLAN_STATUS.REVIEW, "MISSING_ALLOWED_ROW", { insertData }));
  }
  return rows;
}

/**
 * Builds a row-level proposal for the six reviewed core tables only.
 * seasonDecisions must come from the server-side season guard; without it,
 * season rows fail closed. Every non-core table is excluded from writes.
 */
/** @param {any} options */
export function buildRestoreRowPlan({
  backupData,
  targetData,
  tableNames = Object.keys(backupData || {}),
  targetTeamId,
  seasonDecisions = null,
  now = Date.now()
} = {}) {
  if (typeof targetTeamId !== "string" || !targetTeamId) {
    return { status: ROW_PLAN_STATUS.BLOCKED, reason: "TARGET_TEAM_REQUIRED", rows: [], counts: { insert: 0, update: 0, keep: 0, conflict: 0, blocked: 0, review: 0 }, deleteCount: 0 };
  }
  if (!backupData || typeof backupData !== "object" || Array.isArray(backupData) ||
      !targetData || typeof targetData !== "object" || Array.isArray(targetData) ||
      !Array.isArray(tableNames)) {
    return { status: ROW_PLAN_STATUS.BLOCKED, reason: "PLAN_INPUT_INVALID", rows: [], counts: { insert: 0, update: 0, keep: 0, conflict: 0, blocked: 0, review: 0 }, deleteCount: 0 };
  }

  const rows = [];
  const deferredLinks = [];
  for (const table of tableNames) {
    const incomingRows = backupData[table] || [];
    const currentRows = targetData[table] || [];
    if (!Array.isArray(incomingRows) || !Array.isArray(currentRows)) {
      rows.push({ table, operation: OPERATION.BLOCKED, status: ROW_PLAN_STATUS.BLOCKED, reason: "TABLE_ROWS_INVALID" });
      continue;
    }
    if (Object.hasOwn(LINK_TABLES, table)) {
      // Erst nach allen Kern-Tabellen planen, damit wiederhergestellte Trainings/Spieler zählen.
      deferredLinks.push({ table, incomingRows, currentRows });
      continue;
    }
    if (!CORE_TABLES.has(table)) {
      for (const row of incomingRows) rows.push({
        table, identity: null, operation: OPERATION.BLOCKED,
        status: ROW_PLAN_STATUS.BLOCKED, reason: "TABLE_NOT_IN_CORE_V1_WRITE_SCOPE"
      });
      continue;
    }
    const seen = new Set();
    for (const backupRow of incomingRows) {
      const identity = rowIdentity(table, backupRow);
      const rowId = String(identity.id || "");
      if (!rowId || seen.has(rowId)) {
        rows.push(result(table, backupRow, OPERATION.BLOCKED, ROW_PLAN_STATUS.BLOCKED, "BACKUP_IDENTITY_INVALID"));
        continue;
      }
      seen.add(rowId);
      if (backupRow.team_id !== targetTeamId) {
        rows.push(result(table, backupRow, OPERATION.BLOCKED, ROW_PLAN_STATUS.BLOCKED, "BACKUP_TEAM_SCOPE_MISMATCH"));
        continue;
      }
      if (currentRows.some(row => row.team_id !== targetTeamId)) {
        rows.push(result(table, backupRow, OPERATION.BLOCKED, ROW_PLAN_STATUS.BLOCKED, "TARGET_ROWS_SCOPE_INVALID"));
        continue;
      }

      if (table === "players" && typeof backupRow.active !== "boolean") {
        rows.push(result(table, backupRow, OPERATION.BLOCKED, ROW_PLAN_STATUS.BLOCKED, "PLAYER_ACTIVE_SNAPSHOT_REQUIRED"));
        continue;
      }
      // Preserve snapshot status values, but never let malformed values reach a
      // projected INSERT/UPDATE. Matchday status is nullable in the DEV schema.
      if (table === "trainings" && (!own(backupRow, "status") || !TRAINING_STATUSES.has(backupRow.status))) {
        rows.push(result(table, backupRow, OPERATION.BLOCKED, ROW_PLAN_STATUS.BLOCKED, "TRAINING_STATUS_INVALID"));
        continue;
      }
      if (table === "matchdays" && (!own(backupRow, "status") ||
          (backupRow.status !== null && !MATCHDAY_STATUSES.has(backupRow.status)))) {
        rows.push(result(table, backupRow, OPERATION.BLOCKED, ROW_PLAN_STATUS.BLOCKED, "MATCHDAY_STATUS_INVALID"));
        continue;
      }

      if (table === "seasons") {
        const decision = Array.isArray(seasonDecisions)
          ? seasonDecisions.find(item => item.seasonId === backupRow.id)
          : null;
        if (!decision) {
          rows.push(result(table, backupRow, OPERATION.BLOCKED, ROW_PLAN_STATUS.BLOCKED, "SEASON_GUARD_DECISION_REQUIRED"));
        } else if (decision.operation === "insert" && !insertTimestampsValid(backupRow, now)) {
          rows.push(result(table, backupRow, OPERATION.BLOCKED, ROW_PLAN_STATUS.BLOCKED, "BACKUP_TIMESTAMP_INVALID"));
        } else if (decision.operation === "insert") {
          rows.push(result(table, backupRow, OPERATION.INSERT, ROW_PLAN_STATUS.REVIEW, decision.reason || "SEASON_GUARD_INSERT", {
            insertData: project(backupRow, INSERT_FIELDS.seasons, targetTeamId)
          }));
        } else if (decision.operation === "keep") {
          const currentRow = currentRows.find(row => row.id === backupRow.id);
          if (!currentRow) {
            rows.push(result(table, backupRow, OPERATION.BLOCKED, ROW_PLAN_STATUS.BLOCKED, "SEASON_KEEP_TARGET_MISSING"));
          } else {
            rows.push(result(table, backupRow, OPERATION.KEEP, ROW_PLAN_STATUS.READY, decision.reason || "SEASON_KEEP_CURRENT", {
              expectedCurrent: currentRow
            }));
          }
        } else if (decision.operation === "conflict") {
          rows.push(result(table, backupRow, OPERATION.CONFLICT, ROW_PLAN_STATUS.REVIEW, decision.reason || "SEASON_CONFLICT", {
            resolution: "KEEP_CURRENT_SKIP_BACKUP",
            currentSeasonId: decision.currentSeasonId || null
          }));
        } else {
          rows.push(result(table, backupRow, OPERATION.BLOCKED, ROW_PLAN_STATUS.BLOCKED, decision.reason || "SEASON_GUARD_BLOCKED"));
        }
        continue;
      }

      const decision = decideRestoreOperation({
        table, backupRow, targetRows: currentRows, allowedTables: [...CORE_TABLES]
      });
      if (decision.operation === OPERATION.INSERT && !insertTimestampsValid(backupRow, now)) {
        rows.push(result(table, backupRow, OPERATION.BLOCKED, ROW_PLAN_STATUS.BLOCKED, "BACKUP_TIMESTAMP_INVALID"));
      } else if (decision.operation === OPERATION.INSERT) {
        rows.push(result(table, backupRow, OPERATION.INSERT, ROW_PLAN_STATUS.REVIEW, decision.reason, {
          insertData: project(backupRow, INSERT_FIELDS[table], targetTeamId)
        }));
      } else if (decision.operation === OPERATION.UPDATE_NEWER) {
        const allowed = UPDATE_FIELDS[table] || [];
        const updateFields = (decision.fields || []).filter(field => allowed.includes(field));
        if (!updateFields.length) {
          rows.push(result(table, backupRow, OPERATION.BLOCKED, ROW_PLAN_STATUS.BLOCKED, "UPDATE_FIELD_PROJECTION_EMPTY"));
        } else {
          const updateData = Object.fromEntries(updateFields.filter(field => own(backupRow, field)).map(field => [field, backupRow[field]]));
          const currentRow = currentRows.find(row => row.id === backupRow.id);
          const expectedFields = ["id", "team_id", "updated_at", ...allowed];
          const expectedCurrent = Object.fromEntries(expectedFields.map(field => [field, currentRow?.[field] ?? null]));
          rows.push(result(table, backupRow, OPERATION.UPDATE_NEWER, ROW_PLAN_STATUS.REVIEW, decision.reason, {
            updateFields, updateData, expectedCurrent
          }));
        }
      } else if (decision.operation === OPERATION.KEEP) {
        const currentRow = currentRows.find(row => row.id === backupRow.id);
        if (!currentRow) {
          rows.push(result(table, backupRow, OPERATION.BLOCKED, ROW_PLAN_STATUS.BLOCKED, "KEEP_TARGET_MISSING"));
        } else {
          rows.push(result(table, backupRow, OPERATION.KEEP, ROW_PLAN_STATUS.READY, decision.reason, {
            expectedCurrent: currentRow
          }));
        }
      } else if (decision.operation === OPERATION.CONFLICT) {
        rows.push(result(table, backupRow, OPERATION.CONFLICT, ROW_PLAN_STATUS.REVIEW, decision.reason, {
          resolution: "KEEP_CURRENT_SKIP_BACKUP",
          fields: decision.fields || []
        }));
      } else {
        rows.push(result(table, backupRow, OPERATION.BLOCKED, ROW_PLAN_STATUS.BLOCKED, decision.reason));
      }
    }
  }

  const coreRows = rows.slice();
  for (const link of deferredLinks) {
    rows.push(...planLinkTable(link.table, link.incomingRows, link.currentRows, coreRows, backupData, targetData, targetTeamId, now));
  }

  const counts = {
    insert: rows.filter(row => row.operation === OPERATION.INSERT).length,
    update: rows.filter(row => row.operation === OPERATION.UPDATE_NEWER).length,
    keep: rows.filter(row => row.operation === OPERATION.KEEP).length,
    conflict: rows.filter(row => row.operation === OPERATION.CONFLICT).length,
    blocked: rows.filter(row => row.status === ROW_PLAN_STATUS.BLOCKED).length,
    review: rows.filter(row => row.status === ROW_PLAN_STATUS.REVIEW).length
  };
  return {
    status: counts.blocked ? ROW_PLAN_STATUS.BLOCKED : counts.review ? ROW_PLAN_STATUS.REVIEW : ROW_PLAN_STATUS.READY,
    targetTeamId,
    rows,
    counts,
    deleteCount: 0,
    executionEnabled: false,
    policy: "same-team-merge-never-delete-v1"
  };
}
