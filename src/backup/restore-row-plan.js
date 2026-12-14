/**
 * AP-BR02 row-level restore plan builder (RS05.16).
 *
 * Pure deterministic planning only. Inputs must be server-validated backup rows
 * and server-read target rows. This module has no Supabase, network, SQL or writes.
 * It does not authorize an actor and is not an executor.
 */
import { decideRestoreOperation, OPERATION } from "./restore-operation-contract.js";
import { planDisciplineRows, DISCIPLINE_WRITE_TABLES, RELINK_OPERATION } from "./restore-discipline-plan.js";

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
// Restore V2 Schritt 4: Nominierungen/Einsätze (matchday_players), Schlüssel
// (matchday_id, player_id). Entscheidungen des Nutzers 08.12.2026: heute inaktive
// oder für den Spieltag gesperrte Spieler werden weggelassen (skip, mit Hinweis);
// automatische Folgen der Datenbank (Vormerkung erledigt, vorzeitige
// Sperr-Rücksetzung storniert) sind erlaubt und werden vorab angezeigt.
export const LINK_TABLES = Object.freeze({
  attendance: Object.freeze({ parentField: "training_id", parentTable: "trainings", valueFields: ["present"], insertFields: ["training_id", "player_id", "present"] }),
  training_responses: Object.freeze({ parentField: "training_id", parentTable: "trainings", valueFields: ["status"], insertFields: ["training_id", "player_id", "status", "created_at"] }),
  matchday_players: Object.freeze({ parentField: "matchday_id", parentTable: "matchdays", valueFields: ["available", "team_number", "goalkeeper", "played"], insertFields: ["matchday_id", "player_id", "available", "team_number", "goalkeeper", "played"] }),
});
// Leseabhängigkeiten der Vorschau für die Prüfungen und Folgen bei Nominierungen.
export const LINK_EXTRA_TARGET_TABLES = Object.freeze({
  matchday_players: ["training_suspensions", "training_suspension_exceptions", "matchday_nomination_reminders", "matchday_early_suspension_resets"],
  // Schritt 5: Hinweis „gesperrter Spieler ist für den Spieltag nominiert“.
  training_suspensions: ["matchday_players"],
});
export const SKIP_OPERATION = "skip";
// E24 Paket 4b-2: Zeiträume eines neu eingefügten Spielers ersetzen seinen automatisch angelegten Anfangszeitraum.
export const REPLACE_INITIAL_OPERATION = "replace_initial";
export const TRANSFER_INSERT_FIELDS = Object.freeze(["id", "batch_id", "club_id", "kind", "from_player_id", "from_team_id",
  "from_team_name", "to_player_id", "to_team_id", "to_team_name", "player_name", "transferred_at", "transferred_by", "effects",
  "from_player_id_snapshot", "to_player_id_snapshot"]);
const MEMBERSHIP_FIELDS = Object.freeze(["id", "team_id", "valid_from", "valid_to", "start_reason", "end_reason", "created_at"]);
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

function linkValueValid(table, row) {
  if (table === "attendance") return typeof row.present === "boolean";
  if (table === "training_responses") return typeof row.status === "string" && RESPONSE_STATUSES.has(row.status);
  return typeof row.available === "boolean" && typeof row.goalkeeper === "boolean" &&
    own(row, "team_number") && (row.team_number === null || (Number.isInteger(row.team_number) && row.team_number >= 1 && row.team_number <= 4)) &&
    own(row, "played") && (row.played === null || typeof row.played === "boolean");
}

/** Spiegelt prevent_suspended_matchday_nomination (DEV, Schema-Lesung 08.12.2026). */
function openSuspensionBlocks(targetData, targetTeamId, matchdayId, playerId) {
  const exceptions = targetData.training_suspension_exceptions || [];
  return (targetData.training_suspensions || []).some(s =>
    s?.team_id === targetTeamId && s?.player_id === playerId && s?.status === "open" &&
    s?.intended_matchday_id === matchdayId &&
    !exceptions.some(e => e?.suspension_id === s.id && e?.matchday_id === matchdayId && e?.revoked_at == null));
}

/**
 * E24 Paket 4b-1: Zeitpunkt eines Termins wie public.e24_event_at (Datum + Uhrzeit, ohne Uhrzeit 00:00,
 * als Ortszeit Europe/Berlin). Gibt Millisekunden (UTC) oder null zurück.
 */
export function e24EventAtMs(dateValue, timeValue) {
  const dm = /^(\d{4})-(\d{2})-(\d{2})$/.exec(String(dateValue ?? ""));
  if (!dm) return null;
  const tm = /^(\d{2}):(\d{2})(?::(\d{2}))?/.exec(String(timeValue ?? "00:00"));
  if (!tm) return null;
  const wall = Date.UTC(+dm[1], +dm[2] - 1, +dm[3], +tm[1], +tm[2], +(tm[3] || 0));
  const fmt = new Intl.DateTimeFormat("en-US", { timeZone: "Europe/Berlin", hourCycle: "h23",
    year: "numeric", month: "2-digit", day: "2-digit", hour: "2-digit", minute: "2-digit", second: "2-digit" });
  const offsetAt = ms => {
    const parts = Object.fromEntries(fmt.formatToParts(new Date(ms)).map(x => [x.type, x.value]));
    return Date.UTC(+parts.year, +parts.month - 1, +parts.day, +parts.hour, +parts.minute, +parts.second) - ms;
  };
  let guess = wall - offsetAt(wall);
  guess = wall - offsetAt(guess);
  return guess;
}

/**
 * E24 Paket 4b-1: Spiegelt public.e24_guard_write_after_transfer (Paket 2a). Wahr, wenn der Spieler in
 * dieser Mannschaft einen per Wechsel beendeten Zeitraum mit Ende <= Termin hat und kein Zeitraum dieser
 * Mannschaft den Termin abdeckt. Die Datenbank würde den Eintrag dann ablehnen.
 */
export function transferredOutBefore(memberships, targetTeamId, playerId, eventMs) {
  if (eventMs === null || !Array.isArray(memberships)) return false;
  const mine = memberships.filter(m => m?.player_id === playerId && m?.team_id === targetTeamId);
  const ended = mine.some(m => m?.end_reason === "transfer_out" && m?.valid_to != null && Date.parse(m.valid_to) <= eventMs);
  if (!ended) return false;
  const covered = mine.some(m => Date.parse(m?.valid_from) <= eventMs && (m?.valid_to == null || eventMs < Date.parse(m.valid_to)));
  return !covered;
}

/** Termin eines Trainings nach dem Kern-Restore: aktueller Stand, sonst Backup, „neuer gewinnt“-Felder eingerechnet. */
function trainingEventMs(trainingId, targetData, backupData, coreRows, targetTeamId) {
  const current = (targetData.trainings || []).find(r => r?.id === trainingId && r?.team_id === targetTeamId);
  let row = current || (backupData.trainings || []).find(r => r?.id === trainingId);
  if (!row) return null;
  const update = coreRows.find(r => r.table === "trainings" && r.operation === OPERATION.UPDATE_NEWER && r.identity?.id === trainingId);
  if (update?.updateData) row = { ...row, ...update.updateData };
  return e24EventAtMs(row.training_date, row.start_time);
}

/** Plant Anwesenheit, Zu-/Absagen bzw. Nominierungen (nur ergänzen, nie überschreiben). */
function planLinkTable(table, incomingRows, currentRows, coreRows, backupData, targetData, targetTeamId, now, memberships = targetData.player_team_memberships) {
  const spec = LINK_TABLES[table];
  const pf = spec.parentField;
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
  const parentIds = available(spec.parentTable);
  const playerIds = available("players");
  // Aktiv-Status nach dem Kern-Restore: vorhandener Spieler behält seinen Wert,
  // ein eingefügter Spieler erhält den Backup-Wert (active wird nie aktualisiert).
  const playerActive = id => {
    const current = (targetData.players || []).find(r => r?.id === id && r?.team_id === targetTeamId);
    if (current) return current.active === true;
    const inserted = coreRows.find(r => r.table === "players" && r.operation === OPERATION.INSERT && r.identity?.id === id);
    return inserted?.insertData?.active === true;
  };
  const currentByKey = new Map();
  for (const row of currentRows) currentByKey.set(String(row?.[pf]) + ":" + String(row?.player_id), row);
  const seen = new Set();
  for (const backupRow of incomingRows) {
    const identity = { [pf]: backupRow?.[pf] ?? null, player_id: backupRow?.player_id ?? null };
    const key = String(identity[pf]) + ":" + String(identity.player_id);
    if (!UUID.test(String(identity[pf] || "")) || !UUID.test(String(identity.player_id || "")) || seen.has(key)) {
      rows.push(linkResult(identity, OPERATION.BLOCKED, ROW_PLAN_STATUS.BLOCKED, "BACKUP_IDENTITY_INVALID"));
      continue;
    }
    seen.add(key);
    if (!parentIds.has(String(identity[pf])) || !playerIds.has(String(identity.player_id))) {
      rows.push(linkResult(identity, OPERATION.BLOCKED, ROW_PLAN_STATUS.BLOCKED, "LINK_PARENT_NOT_AVAILABLE"));
      continue;
    }
    if (!linkValueValid(table, backupRow)) {
      rows.push(linkResult(identity, OPERATION.BLOCKED, ROW_PLAN_STATUS.BLOCKED, "LINK_VALUE_INVALID"));
      continue;
    }
    const current = currentByKey.get(key);
    if (current) {
      const expectedCurrent = { [pf]: identity[pf], player_id: identity.player_id };
      for (const field of spec.valueFields) expectedCurrent[field] = current[field] ?? null;
      const identical = spec.valueFields.every(field => (current[field] ?? null) === (backupRow[field] ?? null));
      rows.push(linkResult(identity, OPERATION.KEEP, ROW_PLAN_STATUS.READY,
        identical ? "LINK_IDENTICAL" : "LINK_CURRENT_VALUE_KEPT", { expectedCurrent }));
      continue;
    }
    if ((table === "attendance" || table === "training_responses") &&
        transferredOutBefore(memberships, targetTeamId, identity.player_id,
          trainingEventMs(identity.training_id, targetData, backupData, coreRows, targetTeamId))) {
      // E24 Paket 4b-1 (Entscheidung P4-F1): Einträge nach dem Mannschaftswechsel werden übersprungen.
      rows.push(linkResult(identity, SKIP_OPERATION, ROW_PLAN_STATUS.READY, "PLAYER_TRANSFERRED_OUT"));
      continue;
    }
    if (table === "matchday_players") {
      if (!playerActive(identity.player_id)) {
        rows.push(linkResult(identity, SKIP_OPERATION, ROW_PLAN_STATUS.READY, "MATCHDAY_PLAYER_INACTIVE"));
        continue;
      }
      if (openSuspensionBlocks(targetData, targetTeamId, identity[pf], identity.player_id)) {
        rows.push(linkResult(identity, SKIP_OPERATION, ROW_PLAN_STATUS.READY, "MATCHDAY_PLAYER_SUSPENDED"));
        continue;
      }
    }
    const insertData = { [pf]: identity[pf], player_id: identity.player_id };
    for (const field of spec.valueFields) insertData[field] = backupRow[field] ?? null;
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
  if (table === "matchday_players") attachNominationSideEffects(rows, backupData, targetData, targetTeamId, coreRows, now);
  return rows;
}

/**
 * Spiegelt die AFTER-INSERT-Trigger von matchday_players (DEV, 08.12.2026):
 * epic23_fulfill_nomination_reminder und e05_cancel_early_reset_on_nomination.
 * Die Apply-RPC fügt in der Reihenfolge (matchday_id, player_id) ein; die erste
 * passende Einfügung erledigt eine offene Vormerkung.
 */
function attachNominationSideEffects(rows, backupData, targetData, targetTeamId, coreRows, now) {
  const matchDate = id => {
    const current = (targetData.matchdays || []).find(m => m?.id === id && m?.team_id === targetTeamId);
    if (current) return current.match_date;
    const inserted = coreRows.find(r => r.table === "matchdays" && r.operation === OPERATION.INSERT && r.identity?.id === id);
    return inserted?.insertData?.match_date ?? null;
  };
  const pending = (targetData.matchday_nomination_reminders || [])
    .filter(r => r?.team_id === targetTeamId && r?.status === "pending" && r?.player_id && Date.parse(r.created_at) <= now);
  const fulfilled = new Set();
  const inserts = rows.filter(r => r.operation === OPERATION.INSERT)
    .sort((a, b) => (a.identity.matchday_id < b.identity.matchday_id ? -1 : a.identity.matchday_id > b.identity.matchday_id ? 1 :
      a.identity.player_id < b.identity.player_id ? -1 : a.identity.player_id > b.identity.player_id ? 1 : 0));
  for (const row of inserts) {
    const effects = [];
    const date = matchDate(row.identity.matchday_id);
    for (const reminder of pending) {
      if (fulfilled.has(reminder.id) || reminder.player_id !== row.identity.player_id) continue;
      if (date && String(date) > String(reminder.source_matchday_date_snapshot)) {
        fulfilled.add(reminder.id);
        effects.push({ type: "reminder_fulfilled", id: reminder.id, source_matchday_date: reminder.source_matchday_date_snapshot ?? null, source_matchday_opponent: reminder.source_matchday_opponent_snapshot ?? null });
      }
    }
    for (const reset of targetData.matchday_early_suspension_resets || []) {
      if (reset?.team_id === targetTeamId && reset?.status === "pending" &&
          reset?.matchday_id === row.identity.matchday_id && reset?.player_id === row.identity.player_id) {
        effects.push({ type: "early_reset_cancelled", id: reset.id });
      }
    }
    if (effects.length) row.sideEffects = effects;
  }
}

const fromPlayer = t => t?.from_player_id_snapshot ?? t?.from_player_id ?? null;
const toPlayer = t => t?.to_player_id_snapshot ?? t?.to_player_id ?? null;
const byTime = (a, b) => Date.parse(a.transferred_at) - Date.parse(b.transferred_at) || String(a.id).localeCompare(String(b.id));

/**
 * E24 Paket 4b-2 (W1–W3, W5). Plant Wechselprotokoll und Zeiträume neu eingefügter Spieler.
 * Setzt bei einem neu eingefügten Spieler active=false (mit Hinweis), wenn sein letzter Vorgang im
 * Protokoll (Datenbank oder Backup, über die Kopie der Spieler-ID) ein Wechsel aus dieser Mannschaft ist.
 * Verändert dafür die insert-Zeilen der Spieler in coreRows. Liefert zusätzliche Planzeilen und die
 * geplanten Zeiträume (für das Überspringen von Einträgen nach dem Wechsel).
 */
/** @param {any} options */
export function planTransferHistory({ coreRows, backupData, targetData, targetTeamId, packageVersion = 1, now = Date.now() }) {
  const rows = [];
  const planned = [];
  const notices = [];
  const withBackup = packageVersion >= 2;
  const inTeam = t => t?.from_team_id === targetTeamId || t?.to_team_id === targetTeamId;
  const current = (targetData.player_team_transfers || []).filter(inTeam);
  const currentIds = new Set(current.map(t => String(t.id)));
  const backupTransfers = withBackup ? (backupData.player_team_transfers || []).filter(inTeam) : [];
  const all = new Map();
  for (const t of backupTransfers) if (UUID.test(String(t?.id || ""))) all.set(String(t.id), t);
  for (const t of current) all.set(String(t.id), t);
  const history = [...all.values()].filter(t => Number.isFinite(Date.parse(t.transferred_at))).sort(byTime);

  // W1: Wechselprotokoll nur ergänzen.
  const seen = new Set();
  for (const t of backupTransfers) {
    const id = String(t?.id || "");
    const identity = { id: t?.id ?? null };
    const mismatch = (t?.from_player_id != null && t?.from_player_id_snapshot != null && t.from_player_id !== t.from_player_id_snapshot) ||
      (t?.to_player_id != null && t?.to_player_id_snapshot != null && t.to_player_id !== t.to_player_id_snapshot);
    if (!UUID.test(id) || seen.has(id) || mismatch) {
      rows.push({ table: "player_team_transfers", identity, operation: OPERATION.BLOCKED, status: ROW_PLAN_STATUS.BLOCKED, reason: "BACKUP_IDENTITY_INVALID" });
      continue;
    }
    seen.add(id);
    if (currentIds.has(id)) {
      rows.push({ table: "player_team_transfers", identity, operation: OPERATION.KEEP, status: ROW_PLAN_STATUS.READY, reason: "TRANSFER_PRESENT" });
      continue;
    }
    const at = Date.parse(t.transferred_at);
    if (!Number.isFinite(at) || at > now) {
      rows.push({ table: "player_team_transfers", identity, operation: OPERATION.BLOCKED, status: ROW_PLAN_STATUS.BLOCKED, reason: "BACKUP_TIMESTAMP_INVALID" });
      continue;
    }
    const insertData = Object.fromEntries(TRANSFER_INSERT_FIELDS.filter(field => own(t, field)).map(field => [field, t[field]]));
    insertData.from_player_id_snapshot = fromPlayer(t);
    insertData.to_player_id_snapshot = toPlayer(t);
    rows.push({ table: "player_team_transfers", identity, operation: OPERATION.INSERT, status: ROW_PLAN_STATUS.REVIEW, reason: "MISSING_TRANSFER", insertData });
  }

  // W2/W3: Zeiträume und Aktiv-Status neu eingefügter Spieler.
  for (const row of coreRows) {
    if (row.table !== "players" || row.operation !== OPERATION.INSERT || !row.insertData) continue;
    const playerId = row.identity?.id;
    const backupMs = withBackup
      ? (backupData.player_team_memberships || []).filter(m => m?.player_id === playerId && m?.team_id === targetTeamId)
        .map(m => Object.fromEntries(MEMBERSHIP_FIELDS.filter(field => own(m, field)).map(field => [field, m[field]])))
        .sort((a, b) => Date.parse(a.valid_from) - Date.parse(b.valid_from))
      : [];
    let list = backupMs.length ? backupMs : null;
    const events = history.filter(t => (fromPlayer(t) === playerId && t.from_team_id === targetTeamId) ||
                                       (toPlayer(t) === playerId && t.to_team_id === targetTeamId));
    const last = events[events.length - 1];
    if (last && fromPlayer(last) === playerId && last.from_team_id === targetTeamId) {
      const createdAt = row.insertData.created_at;
      if (!list && typeof createdAt === "string") {
        list = [{ team_id: targetTeamId, valid_from: createdAt, valid_to: null, start_reason: "initial", end_reason: null }];
      }
      const open = (list || []).find(m => m.valid_to == null);
      if (open && Date.parse(open.valid_from) < Date.parse(last.transferred_at)) {
        open.valid_to = last.transferred_at;
        open.end_reason = "transfer_out";
      }
      if (row.insertData.active === true) {
        row.insertData = { ...row.insertData, active: false };
        row.notices = [...(row.notices || []), "PLAYER_RESTORED_INACTIVE_AFTER_TRANSFER"];
      }
    }
    if (!list) continue;
    const ms = list.map(m => ({ ...m, team_id: targetTeamId }));
    const valid = ms.length <= 50 && ms.every(m => Number.isFinite(Date.parse(m.valid_from)) && Date.parse(m.valid_from) <= now &&
        (m.valid_to == null || (Date.parse(m.valid_to) > Date.parse(m.valid_from) && Date.parse(m.valid_to) <= now)) &&
        ["initial", "transfer_in", "return"].includes(m.start_reason) && ((m.valid_to == null) === (m.end_reason == null)) &&
        (m.end_reason == null || m.end_reason === "transfer_out")) &&
      ms.filter(m => m.valid_to == null).length <= 1 &&
      ms.every((a, i) => ms.every((b, j) => j <= i ||
        (a.valid_to != null && Date.parse(a.valid_to) <= Date.parse(b.valid_from)) ||
        (b.valid_to != null && Date.parse(b.valid_to) <= Date.parse(a.valid_from))));
    if (!valid) {
      rows.push({ table: "player_team_memberships", identity: { player_id: playerId }, operation: OPERATION.BLOCKED, status: ROW_PLAN_STATUS.BLOCKED, reason: "MEMBERSHIP_HISTORY_INVALID" });
      continue;
    }
    rows.push({ table: "player_team_memberships", identity: { player_id: playerId }, operation: REPLACE_INITIAL_OPERATION,
      status: ROW_PLAN_STATUS.READY, reason: "PLAYER_RESTORED_MEMBERSHIPS", memberships: ms });
    planned.push(...ms.map(m => ({ ...m, player_id: playerId })));
  }

  // W5: altes Backup ohne Wechseldaten bei einer Mannschaft mit Wechseln.
  if (!withBackup && current.length) notices.push("BACKUP_WITHOUT_TRANSFERS");
  return { rows, plannedMemberships: planned, notices };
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
  packageVersion = 1,
  now = Date.now()
} = {}) {
  if (typeof targetTeamId !== "string" || !targetTeamId) {
    return { status: ROW_PLAN_STATUS.BLOCKED, reason: "TARGET_TEAM_REQUIRED", rows: [], counts: { insert: 0, update: 0, keep: 0, conflict: 0, blocked: 0, review: 0 }, deleteCount: 0, executionEnabled: false };
  }
  if (!backupData || typeof backupData !== "object" || Array.isArray(backupData) ||
      !targetData || typeof targetData !== "object" || Array.isArray(targetData) ||
      !Array.isArray(tableNames)) {
    return { status: ROW_PLAN_STATUS.BLOCKED, reason: "PLAN_INPUT_INVALID", rows: [], counts: { insert: 0, update: 0, keep: 0, conflict: 0, blocked: 0, review: 0 }, deleteCount: 0, executionEnabled: false };
  }

  const rows = [];
  const deferredLinks = [];
  let disciplineSelected = false;
  for (const table of tableNames) {
    const incomingRows = backupData[table] || [];
    const currentRows = targetData[table] || [];
    if (!Array.isArray(incomingRows) || !Array.isArray(currentRows)) {
      rows.push({ table, operation: OPERATION.BLOCKED, status: ROW_PLAN_STATUS.BLOCKED, reason: "TABLE_ROWS_INVALID" });
      continue;
    }
    if (Object.hasOwn(LINK_TABLES, table)) {
      // Erst nach allen Kern-Tabellen planen, damit wiederhergestellte Trainings/Spieltage/Spieler zählen.
      deferredLinks.push({ table, incomingRows, currentRows });
      continue;
    }
    if (DISCIPLINE_WRITE_TABLES.includes(table)) {
      // Restore V2 Schritt 5: Disziplin-Verbund nach Kern-Tabellen und Nominierungen planen.
      disciplineSelected = true;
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
  // E24 Paket 4b-2: nach den Kern-Tabellen (Spieler-Einfügungen bekannt), vor den Zuordnungen.
  const history = tableNames.includes("players")
    ? planTransferHistory({ coreRows, backupData, targetData, targetTeamId, packageVersion, now })
    : { rows: [], plannedMemberships: [], notices: [] };
  // planTransferHistory ändert die Spieler-Zeilen direkt (dieselben Objekte wie in rows).
  const memberships = [...(targetData.player_team_memberships || []), ...history.plannedMemberships];
  rows.push(...history.rows);
  const linkRows = [];
  for (const link of deferredLinks) {
    linkRows.push(...planLinkTable(link.table, link.incomingRows, link.currentRows, coreRows, backupData, targetData, targetTeamId, now, memberships));
  }
  rows.push(...linkRows);
  if (disciplineSelected) {
    rows.push(...planDisciplineRows({ backupData, targetData, tableNames, coreRows, linkRows, targetTeamId, now }));
  }

  const counts = {
    insert: rows.filter(row => row.operation === OPERATION.INSERT).length,
    update: rows.filter(row => row.operation === OPERATION.UPDATE_NEWER).length,
    keep: rows.filter(row => row.operation === OPERATION.KEEP).length,
    conflict: rows.filter(row => row.operation === OPERATION.CONFLICT).length,
    blocked: rows.filter(row => row.status === ROW_PLAN_STATUS.BLOCKED).length,
    review: rows.filter(row => row.status === ROW_PLAN_STATUS.REVIEW).length,
    skip: rows.filter(row => row.operation === SKIP_OPERATION).length,
    relink: rows.filter(row => row.operation === RELINK_OPERATION).length
  };
  return {
    status: counts.blocked ? ROW_PLAN_STATUS.BLOCKED : counts.review ? ROW_PLAN_STATUS.REVIEW : ROW_PLAN_STATUS.READY,
    targetTeamId,
    rows,
    counts,
    deleteCount: 0,
    executionEnabled: false,
    policy: "same-team-merge-never-delete-v1",
    ...(history.notices.length ? { notices: history.notices } : {})
  };
}
