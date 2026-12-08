/**
 * AP-BR02 Restore V2 Schritt 5 – Disziplin-Verbund (reine Planung, keine Schreibzugriffe).
 *
 * Entscheidungen des Nutzers (08.12.2026, „Vorschlag ok“):
 *  1. Neu verknüpfen + Fehlendes als ganze Kette ergänzen; nichts neu berechnen,
 *     nichts Vorhandenes ändern. Neu verknüpfen = nur ein heute LEERER player_id
 *     wird auf den Spieler aus dem Backup gesetzt (nach Löschen + Wiederherstellen).
 *  2. Benutzer-Verweise bleiben, wenn das Konto noch existiert, sonst leer
 *     (wird erst in der Apply-RPC geprüft; die Vorschau fragt keine Konten ab).
 *  3. Widersprüche zum heutigen Stand werden weggelassen (skip) und angezeigt.
 *  4. Offene Sperren/Rücksetzungen mit fehlendem oder vergangenem Spieltag kommen
 *     unverändert zurück, mit Hinweis (notices).
 * Schema-Lesung DEV 08.12.2026: keine Trigger auf den Disziplin-Tabellen, nur
 * Schreibschutz der Protokolle. Eindeutigkeitsregeln werden hier nachgebildet.
 */

export const DISCIPLINE_TABLES = Object.freeze([
  "training_behavior_events",
  "training_suspensions",
  "training_suspension_exceptions",
  "matchday_early_suspension_resets",
  "matchday_nomination_reminders",
]);
export const DISCIPLINE_AUDIT_TABLES = Object.freeze([
  "training_behavior_event_audit",
  "training_suspension_audit",
  "matchday_early_suspension_reset_audit",
  "matchday_nomination_reminder_audit",
]);
export const DISCIPLINE_WRITE_TABLES = Object.freeze([...DISCIPLINE_TABLES, ...DISCIPLINE_AUDIT_TABLES]);
export const RELINK_OPERATION = "relink";

// Exakte Spaltenlisten (DEV-Schema 08.12.2026 = PREVIEW_SELECTS = Snapshot v17).
export const DISCIPLINE_COLUMNS = Object.freeze({
  training_behavior_events: ["id", "team_id", "season_id", "training_id", "training_date_snapshot", "training_name_snapshot", "player_id", "player_name_snapshot", "event_type", "reason", "status", "awarded_by", "awarded_at", "voided_by", "voided_at", "void_reason", "created_at", "updated_at"],
  training_suspensions: ["id", "team_id", "season_id", "player_id", "player_name_snapshot", "source_event_id", "suspension_type", "status", "intended_matchday_id", "intended_matchday_date_snapshot", "intended_matchday_opponent_snapshot", "served_matchday_id", "served_matchday_date_snapshot", "served_matchday_opponent_snapshot", "created_by", "created_at", "served_at", "expired_at", "voided_by", "voided_at", "void_reason", "manual_target_locked"],
  training_suspension_exceptions: ["id", "suspension_id", "team_id", "team_name_snapshot", "player_id", "player_name_snapshot", "matchday_id", "matchday_date_snapshot", "matchday_opponent_snapshot", "reason", "granted_by", "granted_by_snapshot", "granted_at", "revoked_by", "revoked_by_snapshot", "revoked_at", "revoke_reason"],
  matchday_early_suspension_resets: ["id", "team_id", "team_name_snapshot", "season_id", "season_name_snapshot", "player_id", "player_name_snapshot", "matchday_id", "matchday_date_snapshot", "matchday_opponent_snapshot", "status", "reason", "created_by", "created_by_snapshot", "created_at", "applied_at", "cancelled_by", "cancelled_by_snapshot", "cancelled_at", "cancel_reason"],
  matchday_nomination_reminders: ["id", "team_id", "team_name_snapshot", "player_id", "player_name_snapshot", "source_matchday_id", "source_matchday_date_snapshot", "source_matchday_opponent_snapshot", "source_nomination_snapshot", "status", "reason", "created_by", "created_by_snapshot", "created_at", "fulfilled_matchday_id", "fulfilled_matchday_date_snapshot", "fulfilled_at", "cancelled_by", "cancelled_by_snapshot", "cancelled_at", "cancel_reason"],
  training_behavior_event_audit: ["id", "event_id", "action", "old_values", "new_values", "reason", "changed_by", "changed_at", "changed_by_snapshot"],
  training_suspension_audit: ["id", "suspension_id", "action", "old_values", "new_values", "reason", "changed_by", "changed_at", "exception_id", "changed_by_snapshot"],
  matchday_early_suspension_reset_audit: ["id", "reset_id", "action", "old_values", "new_values", "reason", "changed_by", "changed_by_snapshot", "changed_at"],
  matchday_nomination_reminder_audit: ["id", "reminder_id", "action", "old_values", "new_values", "reason", "changed_by", "changed_by_snapshot", "changed_at"],
});

export const DISCIPLINE_SKIP_REASONS = Object.freeze([
  "DISCIPLINE_PARENT_PRESENT",
  "DISCIPLINE_PARENT_NOT_RESTORED",
  "DISCIPLINE_PLAYER_NOT_AVAILABLE",
  "DISCIPLINE_REFERENCE_MISSING",
  "DISCIPLINE_UNIQUE_CONFLICT",
  "DISCIPLINE_RELINK_CONFLICT",
]);

const AUDIT_PARENTS = Object.freeze({
  training_behavior_event_audit: [["event_id", "training_behavior_events"]],
  training_suspension_audit: [["suspension_id", "training_suspensions"], ["exception_id", "training_suspension_exceptions"]],
  matchday_early_suspension_reset_audit: [["reset_id", "matchday_early_suspension_resets"]],
  matchday_nomination_reminder_audit: [["reminder_id", "matchday_nomination_reminders"]],
});
const AUDIT_ACTIONS = Object.freeze({
  training_behavior_event_audit: ["created", "corrected", "voided", "reinstated"],
  training_suspension_audit: ["created", "target_changed", "served", "expired", "exception_granted", "exception_revoked", "corrected", "voided", "reinstated"],
  matchday_early_suspension_reset_audit: ["created", "applied", "cancelled"],
  matchday_nomination_reminder_audit: ["created", "fulfilled", "cancelled", "reopened"],
});
// Zeitpunkte, die nicht in der Zukunft liegen dürfen (auch in der Apply-RPC geprüft).
export const DISCIPLINE_PAST_TIMESTAMPS = Object.freeze({
  training_behavior_events: ["awarded_at", "created_at", "updated_at"],
  training_suspensions: ["created_at"],
  training_suspension_exceptions: ["granted_at"],
  matchday_early_suspension_resets: ["created_at"],
  matchday_nomination_reminders: ["created_at"],
  training_behavior_event_audit: ["changed_at"],
  training_suspension_audit: ["changed_at"],
  matchday_early_suspension_reset_audit: ["changed_at"],
  matchday_nomination_reminder_audit: ["changed_at"],
});

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const DATE = /^\d{4}-\d{2}-\d{2}$/;
const own = (o, k) => o != null && Object.prototype.hasOwnProperty.call(o, k);
const isUuid = v => typeof v === "string" && UUID.test(v);
const optUuid = v => v === null || v === undefined || isUuid(v);
const text = v => typeof v === "string" && v.trim().length > 0;
const str = v => typeof v === "string";
const isNull = v => v === null || v === undefined;
const isDate = v => typeof v === "string" && DATE.test(v);
const optDate = v => isNull(v) || isDate(v);
const ts = v => typeof v === "string" && Number.isFinite(Date.parse(v));
const optTs = v => isNull(v) || ts(v);
const optText = v => isNull(v) || typeof v === "string";
const jsonObj = v => v !== null && typeof v === "object";

/** Spiegelt die CHECK-Regeln aus dem DEV-Schema (08.12.2026). */
function rowValid(table, r, targetTeamId, now) {
  if (!r || typeof r !== "object" || Array.isArray(r) || !isUuid(r.id)) return false;
  for (const field of DISCIPLINE_PAST_TIMESTAMPS[table] || []) {
    if (own(r, field) && !isNull(r[field]) && (!ts(r[field]) || Date.parse(r[field]) > now)) return false;
  }
  switch (table) {
    case "training_behavior_events":
      return r.team_id === targetTeamId && isUuid(r.season_id) && isUuid(r.training_id) && isDate(r.training_date_snapshot) &&
        str(r.training_name_snapshot) && optUuid(r.player_id) && text(r.player_name_snapshot) &&
        ["yellow_card", "red_card", "positive_star"].includes(r.event_type) &&
        (r.event_type === "positive_star" ? optText(r.reason) : text(r.reason)) &&
        optUuid(r.awarded_by) && ts(r.awarded_at) && optUuid(r.voided_by) && optTs(r.voided_at) && ts(r.created_at) && ts(r.updated_at) &&
        ((r.status === "active" && isNull(r.voided_by) && isNull(r.voided_at) && isNull(r.void_reason)) ||
         (r.status === "voided" && ts(r.voided_at) && text(r.void_reason)));
    case "training_suspensions":
      return r.team_id === targetTeamId && isUuid(r.season_id) && optUuid(r.player_id) && text(r.player_name_snapshot) &&
        isUuid(r.source_event_id) && ["yellow", "red"].includes(r.suspension_type) &&
        ["open", "served", "expired", "voided"].includes(r.status) && optUuid(r.intended_matchday_id) &&
        optDate(r.intended_matchday_date_snapshot) && optText(r.intended_matchday_opponent_snapshot) &&
        optUuid(r.served_matchday_id) && optDate(r.served_matchday_date_snapshot) && optText(r.served_matchday_opponent_snapshot) &&
        optUuid(r.created_by) && ts(r.created_at) && optTs(r.served_at) && optTs(r.expired_at) && optUuid(r.voided_by) && optTs(r.voided_at) &&
        typeof r.manual_target_locked === "boolean" &&
        ((r.status === "voided" && ts(r.voided_at) && text(r.void_reason)) || (r.status !== "voided" && isNull(r.voided_at) && isNull(r.void_reason))) &&
        ((r.status === "served" && isUuid(r.served_matchday_id) && ts(r.served_at)) || (r.status !== "served" && isNull(r.served_at) && isNull(r.served_matchday_id))) &&
        ((r.status === "expired" && ts(r.expired_at)) || (r.status !== "expired" && isNull(r.expired_at)));
    case "training_suspension_exceptions":
      return r.team_id === targetTeamId && isUuid(r.suspension_id) && str(r.team_name_snapshot) && optUuid(r.player_id) &&
        str(r.player_name_snapshot) && isUuid(r.matchday_id) && isDate(r.matchday_date_snapshot) && optText(r.matchday_opponent_snapshot) &&
        text(r.reason) && optUuid(r.granted_by) && optText(r.granted_by_snapshot) && ts(r.granted_at) &&
        optUuid(r.revoked_by) && optText(r.revoked_by_snapshot) && optTs(r.revoked_at) &&
        ((isNull(r.revoked_at) && isNull(r.revoked_by) && isNull(r.revoke_reason)) || (ts(r.revoked_at) && text(r.revoke_reason)));
    case "matchday_early_suspension_resets":
      return r.team_id === targetTeamId && str(r.team_name_snapshot) && isUuid(r.season_id) && str(r.season_name_snapshot) &&
        optUuid(r.player_id) && text(r.player_name_snapshot) && isUuid(r.matchday_id) && isDate(r.matchday_date_snapshot) &&
        optText(r.matchday_opponent_snapshot) && text(r.reason) && optUuid(r.created_by) && optText(r.created_by_snapshot) && ts(r.created_at) &&
        optUuid(r.cancelled_by) && optText(r.cancelled_by_snapshot) && optTs(r.applied_at) && optTs(r.cancelled_at) &&
        ((r.status === "pending" && isNull(r.applied_at) && isNull(r.cancelled_at) && isNull(r.cancelled_by) && isNull(r.cancel_reason)) ||
         (r.status === "applied" && ts(r.applied_at) && isNull(r.cancelled_at) && isNull(r.cancelled_by) && isNull(r.cancel_reason)) ||
         (r.status === "cancelled" && isNull(r.applied_at) && ts(r.cancelled_at) && text(r.cancel_reason)));
    case "matchday_nomination_reminders":
      return r.team_id === targetTeamId && str(r.team_name_snapshot) && optUuid(r.player_id) && text(r.player_name_snapshot) &&
        optUuid(r.source_matchday_id) && isDate(r.source_matchday_date_snapshot) && optText(r.source_matchday_opponent_snapshot) &&
        (isNull(r.source_nomination_snapshot) || jsonObj(r.source_nomination_snapshot)) && text(r.reason) &&
        optUuid(r.created_by) && optText(r.created_by_snapshot) && ts(r.created_at) && optUuid(r.fulfilled_matchday_id) &&
        optDate(r.fulfilled_matchday_date_snapshot) && optTs(r.fulfilled_at) && optUuid(r.cancelled_by) && optText(r.cancelled_by_snapshot) && optTs(r.cancelled_at) &&
        ((r.status === "pending" && isNull(r.fulfilled_at) && isNull(r.fulfilled_matchday_id) && isNull(r.cancelled_at) && isNull(r.cancelled_by) && isNull(r.cancel_reason)) ||
         (r.status === "fulfilled" && ts(r.fulfilled_at) && isUuid(r.fulfilled_matchday_id) && isNull(r.cancelled_at) && isNull(r.cancelled_by) && isNull(r.cancel_reason)) ||
         (r.status === "cancelled" && isNull(r.fulfilled_at) && isNull(r.fulfilled_matchday_id) && ts(r.cancelled_at) && text(r.cancel_reason)));
    default: {
      const parents = AUDIT_PARENTS[table];
      if (!parents) return false;
      const set = parents.filter(([field]) => !isNull(r[field]));
      if (set.length !== 1) return false; // Sperr-Protokoll: genau Sperre ODER Ausnahme
      if (!set.every(([field]) => isUuid(r[field]))) return false;
      const reasonOk = (table === "training_behavior_event_audit" || table === "training_suspension_audit")
        ? (r.action === "created" ? optText(r.reason) : text(r.reason))
        : text(r.reason);
      return AUDIT_ACTIONS[table].includes(r.action) && reasonOk && jsonObj(r.new_values) &&
        (isNull(r.old_values) || jsonObj(r.old_values)) && optUuid(r.changed_by) && optText(r.changed_by_snapshot) && ts(r.changed_at);
    }
  }
}

function project(table, row, targetTeamId) {
  const data = {};
  for (const field of DISCIPLINE_COLUMNS[table]) data[field] = own(row, field) ? row[field] ?? null : null;
  if (own(data, "team_id")) data.team_id = targetTeamId;
  return data;
}

const result = (table, row, operation, status, reason, extra = {}) =>
  ({ table, identity: { id: row?.id ?? null }, operation, status, reason, ...extra });

/**
 * @param {{backupData: any, targetData: any, tableNames: string[], coreRows: any[], linkRows: any[], targetTeamId: string, now: number}} input
 * @returns {any[]}
 */
export function planDisciplineRows({ backupData, targetData, tableNames, coreRows, linkRows, targetTeamId, now }) {
  const selected = new Set(tableNames);
  const rows = [];
  const cur = table => (Array.isArray(targetData?.[table]) ? targetData[table] : []).filter(r => r && (r.team_id === undefined || r.team_id === targetTeamId));
  const bak = table => (selected.has(table) && Array.isArray(backupData?.[table]) ? backupData[table] : []);
  const availableAfterCore = parent => {
    const ids = new Set(cur(parent).map(r => String(r.id)));
    for (const r of coreRows) if (r.table === parent && ["insert", "keep", "update_newer"].includes(r.operation)) ids.add(String(r.identity?.id));
    return ids;
  };
  const players = availableAfterCore("players");
  const matchdays = availableAfterCore("matchdays");
  const matchdayDate = id => {
    const current = cur("matchdays").find(m => m.id === id);
    if (current) return current.match_date;
    const ins = coreRows.find(r => r.table === "matchdays" && r.operation === "insert" && r.identity?.id === id);
    return ins?.insertData?.match_date ?? null;
  };
  const today = new Date(now).toISOString().slice(0, 10);

  // Endzustand je Tabelle (für Eindeutigkeitsregeln): heutige Zeilen, nach Neu-Verknüpfen und Einfügen.
  const finalRows = new Map(DISCIPLINE_TABLES.map(t => [t, new Map(cur(t).map(r => [String(r.id), { ...r }]))]));
  const inserted = new Map(DISCIPLINE_WRITE_TABLES.map(t => [t, new Set()]));
  const decided = new Map(); // table:id -> row result
  const uniqueClash = (table, cand) => {
    const others = [...finalRows.get(table).values()].filter(r => String(r.id) !== String(cand.id));
    switch (table) {
      case "training_behavior_events": {
        if (cand.status !== "active" || isNull(cand.player_id)) return false;
        const cardGroup = t => (t === "positive_star" ? "star" : "card");
        return others.some(o => o.status === "active" && o.player_id === cand.player_id && o.training_id === cand.training_id && cardGroup(o.event_type) === cardGroup(cand.event_type));
      }
      case "training_suspensions":
        return others.some(o => o.source_event_id === cand.source_event_id);
      case "training_suspension_exceptions":
        return isNull(cand.revoked_at) && others.some(o => isNull(o.revoked_at) && o.suspension_id === cand.suspension_id && o.matchday_id === cand.matchday_id);
      case "matchday_early_suspension_resets":
        return ["pending", "applied"].includes(cand.status) && !isNull(cand.player_id) &&
          others.some(o => ["pending", "applied"].includes(o.status) && o.matchday_id === cand.matchday_id && o.player_id === cand.player_id);
      case "matchday_nomination_reminders":
        return cand.status === "pending" && !isNull(cand.player_id) &&
          others.some(o => o.status === "pending" && o.player_id === cand.player_id);
      default:
        return false;
    }
  };

  // 1. Gültigkeit und Neu-Verknüpfen bzw. Behalten vorhandener Einträge.
  const pendingInserts = new Map(DISCIPLINE_WRITE_TABLES.map(t => [t, []]));
  for (const table of DISCIPLINE_WRITE_TABLES) {
    const seen = new Set();
    const currentById = new Map((Array.isArray(targetData?.[table]) ? targetData[table] : []).map(r => [String(r?.id), r]));
    for (const backupRow of bak(table)) {
      const id = String(backupRow?.id ?? "");
      if (!isUuid(id) || seen.has(id)) {
        rows.push(result(table, backupRow, "blocked", "blocked", "BACKUP_IDENTITY_INVALID"));
        continue;
      }
      seen.add(id);
      if (!rowValid(table, backupRow, targetTeamId, now)) {
        rows.push(result(table, backupRow, "blocked", "blocked", "DISCIPLINE_VALUE_INVALID"));
        continue;
      }
      const current = currentById.get(id);
      if (!current) { pendingInserts.get(table).push(backupRow); continue; }
      if (DISCIPLINE_TABLES.includes(table) && isNull(current.player_id) && isUuid(backupRow.player_id)) {
        if (!players.has(backupRow.player_id)) {
          const row = result(table, backupRow, "skip", "ready", "DISCIPLINE_PLAYER_NOT_AVAILABLE");
          rows.push(row); decided.set(table + ":" + id, row);
          continue;
        }
        const candidate = { ...current, player_id: backupRow.player_id };
        if (uniqueClash(table, candidate)) {
          const row = result(table, backupRow, "skip", "ready", "DISCIPLINE_RELINK_CONFLICT");
          rows.push(row); decided.set(table + ":" + id, row);
          continue;
        }
        finalRows.get(table).set(id, candidate);
        const row = result(table, backupRow, RELINK_OPERATION, "manual_review", "DISCIPLINE_PLAYER_RELINK", {
          relinkData: { player_id: backupRow.player_id },
          playerNameSnapshot: current.player_name_snapshot ?? backupRow.player_name_snapshot ?? null,
        });
        rows.push(row); decided.set(table + ":" + id, row);
        continue;
      }
      const identical = DISCIPLINE_COLUMNS[table].every(f => JSON.stringify(current[f] ?? null) === JSON.stringify(backupRow[f] ?? null));
      const row = result(table, backupRow, "keep", "ready", identical ? "DISCIPLINE_IDENTICAL" : "DISCIPLINE_CURRENT_KEPT");
      rows.push(row); decided.set(table + ":" + id, row);
    }
  }

  // 2. Fehlende Einträge als Kette: Ereignis → Sperre → Ausnahme; Rücksetzungen, Vormerkungen; Protokolle.
  const existsAfter = (table, id) => !isNull(id) && (finalRows.has(table) ? finalRows.get(table).has(String(id)) : false);
  const currentHas = (table, id) => cur(table).some(r => String(r.id) === String(id));
  const nominations = new Set([
    ...cur("matchday_players").map(r => r.matchday_id + ":" + r.player_id),
    ...linkRows.filter(r => r.table === "matchday_players" && r.operation === "insert").map(r => r.identity.matchday_id + ":" + r.identity.player_id),
  ]);
  for (const table of DISCIPLINE_TABLES) {
    for (const backupRow of pendingInserts.get(table)) {
      const id = String(backupRow.id);
      const skip = reason => { const row = result(table, backupRow, "skip", "ready", reason); rows.push(row); decided.set(table + ":" + id, row); };
      if (isUuid(backupRow.player_id) && !players.has(backupRow.player_id)) { skip("DISCIPLINE_PLAYER_NOT_AVAILABLE"); continue; }
      if (table === "training_suspensions" || table === "training_suspension_exceptions") {
        const [field, parent] = table === "training_suspensions" ? ["source_event_id", "training_behavior_events"] : ["suspension_id", "training_suspensions"];
        if (!inserted.get(parent).has(String(backupRow[field]))) {
          skip(currentHas(parent, backupRow[field]) ? "DISCIPLINE_PARENT_PRESENT" : "DISCIPLINE_PARENT_NOT_RESTORED");
          continue;
        }
      }
      if (table === "matchday_nomination_reminders" &&
          ((!isNull(backupRow.source_matchday_id) && !matchdays.has(backupRow.source_matchday_id)) ||
           (!isNull(backupRow.fulfilled_matchday_id) && !matchdays.has(backupRow.fulfilled_matchday_id)))) {
        skip("DISCIPLINE_REFERENCE_MISSING");
        continue;
      }
      const insertData = project(table, backupRow, targetTeamId);
      if (uniqueClash(table, insertData)) { skip("DISCIPLINE_UNIQUE_CONFLICT"); continue; }
      finalRows.get(table).set(id, insertData);
      inserted.get(table).add(id);
      const notices = [];
      if (table === "training_suspensions" && insertData.status === "open") {
        const md = insertData.intended_matchday_id;
        const date = md ? (matchdays.has(md) ? matchdayDate(md) : null) : null;
        if (!md || !matchdays.has(md) || (date && String(date) < today)) notices.push("OPEN_SUSPENSION_TARGET_OUTDATED");
        if (md && insertData.player_id && nominations.has(md + ":" + insertData.player_id)) notices.push("SUSPENDED_PLAYER_NOMINATED");
      }
      if (table === "matchday_early_suspension_resets" && insertData.status === "pending" &&
          (!matchdays.has(insertData.matchday_id) || String(matchdayDate(insertData.matchday_id) || "") < today)) {
        notices.push("PENDING_RESET_MATCHDAY_OUTDATED");
      }
      const row = result(table, backupRow, "insert", "manual_review", "MISSING_ALLOWED_ROW", { insertData, ...(notices.length ? { notices } : {}) });
      rows.push(row); decided.set(table + ":" + id, row);
    }
  }
  for (const table of DISCIPLINE_AUDIT_TABLES) {
    for (const backupRow of pendingInserts.get(table)) {
      const id = String(backupRow.id);
      const parentOk = AUDIT_PARENTS[table].every(([field, parent]) => isNull(backupRow[field]) || existsAfter(parent, backupRow[field]));
      if (!parentOk) {
        rows.push(result(table, backupRow, "skip", "ready", "DISCIPLINE_PARENT_NOT_RESTORED"));
        continue;
      }
      inserted.get(table).add(id);
      rows.push(result(table, backupRow, "insert", "manual_review", "MISSING_ALLOWED_ROW", { insertData: project(table, backupRow, targetTeamId) }));
    }
  }
  return rows;
}
