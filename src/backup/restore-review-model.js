// AP-BR02 Restore V1 – reine Anzeige-Logik für die Restore-Ansicht in der App.
// Keine Netzwerkzugriffe, kein DOM: wandelt die Antwort der Edge Function
// ap-br02-restore-preview in ein Anzeige-Modell um, erzeugt die vollständige
// Bestätigungsliste (alles oder nichts) und ordnet Apply-Fehler verständlichen
// Fällen zu. Getestet mit tests/deno/restore-review-model_test.js.

export const CORE_TABLE_ORDER = Object.freeze(["players", "trainings", "matchdays", "training_series", "positions", "seasons"]);

export const TABLE_LABELS = Object.freeze({
  players: "Spieler",
  trainings: "Trainings",
  matchdays: "Spieltage",
  training_series: "Trainingsserien",
  positions: "Positionen",
  seasons: "Saisons",
  teams: "Mannschaftsdaten",
  player_positions: "Positionen der Spieler",
});

export const TABLE_ICONS = Object.freeze({
  players: "groups",
  trainings: "sports",
  matchdays: "stadium",
  training_series: "event_repeat",
  positions: "sports_soccer",
  seasons: "calendar_month",
});

// Bereiche, die Restore V1 grundsätzlich nicht verändert (Klartext für die Ansicht).
export const ALWAYS_EXCLUDED_LABELS = Object.freeze([
  "Anwesenheiten",
  "Nominierungen",
  "Verwarnungen und Sperren",
  "Bilder und Dateien",
]);

const FIELD_LABELS = Object.freeze({
  name: "Name",
  first_name: "Vorname",
  last_name: "Nachname",
  birth_year: "Jahrgang",
  preferred_foot: "Starker Fuß",
  level: "Level",
  notes: "Notiz",
  note: "Notiz",
  training_date: "Datum",
  match_date: "Datum",
  start_date: "Beginn",
  end_date: "Ende",
  start_time: "Uhrzeit",
  kickoff_time: "Anstoß",
  duration_minutes: "Dauer (Minuten)",
  weekdays: "Wochentage",
  location: "Ort",
  status: "Status",
  opponent: "Gegner",
  game_type: "Spielform",
  series_id: "Trainingsserie",
  season_id: "Saison",
  overrides: "Abweichungen",
});

const FOOT_LABELS = Object.freeze({ left: "links", right: "rechts", both: "beidfüßig" });
const STATUS_LABELS = Object.freeze({ planned: "geplant", done: "durchgeführt", cancelled: "abgesagt" });

export const REASON_LABELS = Object.freeze({
  MISSING_ALLOWED_ROW: "fehlt aktuell, kommt aus dem Backup zurück",
  BACKUP_STRICTLY_NEWER: "die Version im Backup ist neuer als der aktuelle Stand",
  SEASON_CONSISTENCY_PASSED: "Saison kann ergänzt werden",
  KEEP_CURRENT_SKIP_BACKUP: "aktueller Stand bleibt, Backup-Version wird übersprungen",
  TABLE_NOT_IN_CORE_V1_WRITE_SCOPE: "dieser Datenbereich wird noch nicht wiederhergestellt",
  SEASON_GUARD_DECISION_REQUIRED: "Saison benötigt eine gesonderte Prüfung",
  PLAYER_ACTIVE_SNAPSHOT_REQUIRED: "Aktiv-Status fehlt im Backup",
  BACKUP_TEAM_SCOPE_MISMATCH: "Eintrag gehört nicht zu dieser Mannschaft",
  TARGET_ROWS_SCOPE_INVALID: "aktueller Bestand enthält einen unerwarteten Mannschaftsbezug",
  BACKUP_IDENTITY_INVALID: "Eintrag im Backup ist nicht eindeutig",
  TIMESTAMP_UNVERIFIABLE: "Zeitstempel nicht sicher vergleichbar",
  INSERT_ONLY_IDENTITY_COLLISION: "vorhandener Eintrag weicht ab und darf nicht überschrieben werden",
  UNIQUE_CONSTRAINT_COLLISION: "ein gleichnamiger Eintrag existiert bereits",
  UPDATE_UNIQUE_CONSTRAINT_COLLISION: "Aktualisierung würde einen gleichnamigen Eintrag verdoppeln",
  TRAINING_STATUS_INVALID: "Trainingsstatus fehlt oder ist ungültig",
  MATCHDAY_STATUS_INVALID: "Spieltagstatus fehlt oder ist ungültig",
  BACKUP_TIMESTAMP_INVALID: "Zeitstempel im Backup ist ungültig oder liegt in der Zukunft",
  KEEP_TARGET_MISSING: "aktueller Eintrag nicht gefunden",
  UPDATE_FIELD_PROJECTION_EMPTY: "keine übernehmbaren Felder",
});

const own = (obj, key) => obj != null && Object.prototype.hasOwnProperty.call(obj, key);

function deDate(value) {
  const text = String(value || "");
  const m = /^(\d{4})-(\d{2})-(\d{2})/.exec(text);
  return m ? `${m[3]}.${m[2]}.${m[1]}` : text;
}

function deTime(value) {
  const m = /^(\d{2}):(\d{2})/.exec(String(value || ""));
  return m ? `${m[1]}:${m[2]} Uhr` : String(value || "");
}

export function formatFieldValue(field, value) {
  if (value === null || value === undefined || value === "") return "–";
  if (field === "preferred_foot") return FOOT_LABELS[value] || String(value);
  if (field === "status") return STATUS_LABELS[value] || String(value);
  if (/_date$/.test(field)) return deDate(value);
  if (field === "start_time" || field === "kickoff_time") return deTime(value);
  if (Array.isArray(value)) return value.join(", ");
  if (typeof value === "object") return "geändert";
  return String(value);
}

export function fieldLabel(field) {
  return FIELD_LABELS[field] || field;
}

function personName(row) {
  return String(row?.name || [row?.first_name, row?.last_name].filter(Boolean).join(" ") || "").trim();
}

/** Klartext-Titel und Untertitel für einen Eintrag (ohne IDs). */
export function describeEntry(table, row) {
  const r = row || {};
  switch (table) {
    case "players":
      return { title: personName(r) || "Spieler ohne Namen", subtitle: r.birth_year ? `Jahrgang ${r.birth_year}` : "" };
    case "trainings":
      return {
        title: r.name || "Training",
        subtitle: [deDate(r.training_date), r.start_time ? deTime(r.start_time) : ""].filter(Boolean).join(" · "),
      };
    case "matchdays":
      return {
        title: [deDate(r.match_date), r.opponent ? `gegen ${r.opponent}` : r.name || "Spieltag"].filter(Boolean).join(" "),
        subtitle: r.kickoff_time ? `Anstoß ${deTime(r.kickoff_time)}` : "",
      };
    case "training_series":
      return { title: r.name || "Trainingsserie", subtitle: [deDate(r.start_date), deDate(r.end_date)].filter(Boolean).join(" – ") };
    case "positions":
      return { title: r.name || "Position", subtitle: "" };
    case "seasons":
      return { title: r.name || "Saison", subtitle: [deDate(r.start_date), deDate(r.end_date)].filter(Boolean).join(" – ") };
    default:
      return { title: TABLE_LABELS[table] || table, subtitle: "" };
  }
}

/** Zeilenschlüssel im Format, das die Apply-RPC erwartet: tabelle:uuid */
export function rowKey(row) {
  return `${row.table}:${row?.identity?.id}`;
}

/** Alle insert/update-Vorschläge – alles oder nichts. */
export function confirmedRowKeys(plan) {
  const rows = Array.isArray(plan?.rows) ? plan.rows : [];
  return rows
    .filter(row => (row.operation === "insert" || row.operation === "update_newer") && row?.identity?.id)
    .map(rowKey);
}

function shortId(value) {
  const text = String(value || "");
  return text.length > 12 ? `${text.slice(0, 4)}…${text.slice(-4)}` : text;
}

/**
 * Baut das Anzeige-Modell aus der Preview-Antwort und dem geprüften Paket.
 * @param {{preview: any, manifest: any, now?: number}} input
 * @returns {any}
 */
export function buildRestoreReviewModel({ preview, manifest, now = Date.now() }) {
  const plan = preview?.restore_plan || {};
  const rows = Array.isArray(plan.rows) ? plan.rows : [];
  const data = manifest?.snapshot?.data || {};
  const backupRowsById = new Map();
  for (const table of Object.keys(data)) {
    if (!Array.isArray(data[table])) continue;
    for (const row of data[table]) if (row && row.id) backupRowsById.set(`${table}:${row.id}`, row);
  }
  const conflictDetailsById = new Map();
  for (const t of Array.isArray(preview?.tables) ? preview.tables : []) {
    for (const c of Array.isArray(t?.conflictDetails) ? t.conflictDetails : []) {
      const id = c?.identity?.id;
      if (id) conflictDetailsById.set(`${t.table}:${id}`, c);
    }
  }

  const areas = new Map(CORE_TABLE_ORDER.map(table => [table, {
    table,
    label: TABLE_LABELS[table],
    icon: TABLE_ICONS[table],
    inserts: [],
    updates: [],
    conflicts: [],
    blocked: [],
    keepCount: 0,
    keepEntries: [],
  }]));
  const excludedTables = new Set();
  const coreBlocked = [];

  for (const row of rows) {
    const key = row?.identity?.id ? rowKey(row) : `${row?.table}:?`;
    const backupRow = backupRowsById.get(key) || row?.insertData || null;
    if (row?.status === "blocked" && row?.reason === "TABLE_NOT_IN_CORE_V1_WRITE_SCOPE") {
      excludedTables.add(row.table);
      continue;
    }
    const area = areas.get(row?.table);
    if (!area) {
      if (row?.table) excludedTables.add(row.table);
      continue;
    }
    const entry = {
      key,
      ...describeEntry(row.table, backupRow),
      reason: row.reason || "",
      reasonText: REASON_LABELS[row.reason] || "",
    };
    if (row.status === "blocked" || row.operation === "blocked") {
      area.blocked.push(entry);
      coreBlocked.push(entry);
    } else if (row.operation === "insert") {
      area.inserts.push(entry);
    } else if (row.operation === "update_newer") {
      const fields = Array.isArray(row.updateFields) ? row.updateFields : Object.keys(row.updateData || {});
      entry.changes = fields.map(field => ({
        field,
        label: fieldLabel(field),
        current: formatFieldValue(field, row.expectedCurrent?.[field]),
        next: formatFieldValue(field, own(row.updateData, field) ? row.updateData[field] : backupRow?.[field]),
      }));
      // Für die Überschrift den aktuellen Namen bevorzugen, falls er sich ändert.
      if (row.expectedCurrent) entry.title = describeEntry(row.table, { ...backupRow, ...row.expectedCurrent }).title;
      area.updates.push(entry);
    } else if (row.operation === "conflict") {
      const detail = conflictDetailsById.get(key);
      const fields = Array.isArray(row.fields) && row.fields.length ? row.fields : (detail?.fields || []);
      entry.changes = fields.map(field => ({
        field,
        label: fieldLabel(field),
        current: formatFieldValue(field, detail?.current_values?.[field]),
        backup: formatFieldValue(field, detail?.backup_values?.[field] ?? backupRow?.[field]),
        hasCurrent: !!detail && own(detail.current_values, field),
      }));
      area.conflicts.push(entry);
    } else if (row.operation === "keep") {
      area.keepCount += 1;
      area.keepEntries.push(entry);
    }
  }

  const areaList = [...areas.values()].map(area => ({
    ...area,
    changeCount: area.inserts.length + area.updates.length,
    hasDetails: area.inserts.length + area.updates.length + area.conflicts.length + area.blocked.length > 0,
  })).filter(area => area.changeCount + area.conflicts.length + area.blocked.length + area.keepCount > 0);

  const totals = {
    insert: areaList.reduce((n, a) => n + a.inserts.length, 0),
    update: areaList.reduce((n, a) => n + a.updates.length, 0),
    keep: areaList.reduce((n, a) => n + a.keepCount, 0),
    conflict: areaList.reduce((n, a) => n + a.conflicts.length, 0),
    blocked: coreBlocked.length,
    delete: Number(plan.deleteCount || 0),
  };
  totals.changes = totals.insert + totals.update;

  const keys = confirmedRowKeys(plan);
  const receipt = preview?.receipt && preview.receipt.preview_id ? preview.receipt : null;
  const binding = preview?.receipt_binding || null;
  const expiresAtMs = receipt?.expires_at ? Date.parse(receipt.expires_at) : NaN;

  let state;
  if (totals.conflict > 0 || conflictDetailsById.size > 0) state = "conflicts";
  else if (totals.blocked > 0) state = "blocked";
  else if (!receipt || !binding) state = "no_receipt";
  else if (keys.length === 0) state = "nothing_to_do";
  else if (Number.isFinite(expiresAtMs) && expiresAtMs <= now) state = "expired";
  else state = "ready";

  const excludedLabels = [...excludedTables].map(table => TABLE_LABELS[table] || table);

  const technical = rows
    .filter(row => row?.operation !== "keep")
    .map(row => [row.table, shortId(row?.identity?.id), row.operation, row.reason, ...(row.updateFields?.length ? [row.updateFields.join(", ")] : [])]
      .filter(Boolean).join(" · "));
  if (receipt) technical.push(`Beleg ${shortId(receipt.preview_id)}${receipt.expires_at ? ` · gültig bis ${receipt.expires_at}` : ""}`);
  else if (preview?.receipt_error) technical.push(`Kein Beleg · ${preview.receipt_error}`);

  return {
    state,
    canApply: state === "ready",
    totals,
    areas: areaList,
    conflicts: areaList.flatMap(a => a.conflicts.map(c => ({ ...c, areaLabel: a.label }))),
    blockedEntries: coreBlocked,
    excludedLabels: [...excludedLabels, ...ALWAYS_EXCLUDED_LABELS],
    confirmedRowKeys: keys,
    receipt,
    receiptBinding: binding,
    receiptError: preview?.receipt_error || null,
    expiresAtMs: Number.isFinite(expiresAtMs) ? expiresAtMs : null,
    backupCreatedAt: manifest?.created_at || null,
    technical,
  };
}

/** Restlaufzeit als „mm:ss“; null, wenn abgelaufen oder unbekannt. */
export function formatRemaining(expiresAtMs, now = Date.now()) {
  if (!Number.isFinite(expiresAtMs)) return null;
  const rest = Math.floor((expiresAtMs - now) / 1000);
  if (rest <= 0) return null;
  return `${Math.floor(rest / 60)}:${String(rest % 60).padStart(2, "0")}`;
}

/** Baut den Request-Body für ap-br02-restore-apply. */
export function buildApplyRequest({ manifest, teamId, model }) {
  return {
    manifest,
    selected_team_id: teamId,
    preview_id: model.receipt.preview_id,
    receipt_binding: model.receiptBinding,
    confirmed_row_keys: [...model.confirmedRowKeys],
  };
}

/**
 * Ordnet eine Apply-Antwort einem verständlichen Fall zu.
 * kind: "succeeded" | "expired" | "changed" | "denied" | "auth" | "technical"
 */
export function classifyApplyOutcome(httpStatus, body) {
  const status = Number(httpStatus) || 0;
  const code = String(body?.error_code || "");
  const dbCode = String(body?.database_code || "");
  if (status >= 200 && status < 300 && body?.status === "succeeded") return { kind: "succeeded", code: "" };
  if (status === 401 || code.startsWith("AUTH_")) return { kind: "auth", code: code || "HTTP_401" };
  if (status === 403 || code === "TEAM_ACCESS_DENIED" || dbCode === "RESTORE_APPLY_SCOPE_DENIED") {
    return { kind: "denied", code: code || dbCode || "HTTP_403" };
  }
  if (dbCode === "RESTORE_APPLY_RECEIPT_INVALID_OR_EXPIRED") return { kind: "expired", code: dbCode };
  if (code === "RESTORE_PREVIEW_STALE_OR_CHANGED" || code === "RESTORE_PREVIEW_REVALIDATION_FAILED" ||
      dbCode === "RESTORE_APPLY_TARGET_CHANGED" || dbCode === "RESTORE_APPLY_KEEP_TARGET_CHANGED") {
    return { kind: "changed", code: dbCode || code };
  }
  return { kind: "technical", code: dbCode || code || (status ? `HTTP_${status}` : "UNKNOWN") };
}
