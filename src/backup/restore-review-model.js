// AP-BR02 Restore V1 – reine Anzeige-Logik für die Restore-Ansicht in der App.
// Keine Netzwerkzugriffe, kein DOM: wandelt die Antwort der Edge Function
// ap-br02-restore-preview in ein Anzeige-Modell um, erzeugt die vollständige
// Bestätigungsliste (alles oder nichts) und ordnet Apply-Fehler verständlichen
// Fällen zu. Getestet mit supabase/functions/ap-br02-restore-preview/restore-review-model_test.ts.

export const CORE_TABLE_ORDER = Object.freeze(["players", "player_team_transfers", "trainings", "attendance", "training_responses", "matchdays", "matchday_players", "training_series", "positions", "seasons"]);

// Restore V2 Schritt 5: Sperren, Karten und zugehörige Protokolle. Die vier
// Protokoll-Tabellen erscheinen gemeinsam als ein Bereich.
export const DISCIPLINE_REVIEW_TABLES = Object.freeze(["training_behavior_events", "training_suspensions", "training_suspension_exceptions", "matchday_early_suspension_resets", "matchday_nomination_reminders"]);
export const DISCIPLINE_AUDIT_AREA = "discipline_audit";
const AREA_OF_TABLE = Object.freeze({
  // E24 Paket 4b-2: Zeiträume gehören zum Spieler (nur gesperrte Einträge erscheinen).
  player_team_memberships: "players",
  training_behavior_event_audit: DISCIPLINE_AUDIT_AREA,
  training_suspension_audit: DISCIPLINE_AUDIT_AREA,
  matchday_early_suspension_reset_audit: DISCIPLINE_AUDIT_AREA,
  matchday_nomination_reminder_audit: DISCIPLINE_AUDIT_AREA,
});
/** Bereich (Kachel) der Vorschau, zu dem eine Tabelle gehört. */
export const areaOfTable = table => AREA_OF_TABLE[table] || table;
export const REVIEW_AREA_ORDER = Object.freeze([...CORE_TABLE_ORDER, ...DISCIPLINE_REVIEW_TABLES, DISCIPLINE_AUDIT_AREA]);

export const TABLE_LABELS = Object.freeze({
  players: "Spieler",
  player_team_transfers: "Mannschaftswechsel",
  player_team_memberships: "Mannschaftszeiträume",
  trainings: "Trainings",
  matchdays: "Spieltage",
  training_series: "Trainingsserien",
  positions: "Positionen",
  seasons: "Saisons",
  attendance: "Anwesenheit",
  training_responses: "Zu- und Absagen",
  teams: "Mannschaftsdaten",
  player_positions: "Positionen der Spieler",
  training_players: "Trainingsteams",
  training_trainers: "Trainer beim Training",
  matchday_players: "Nominierungen und Einsätze",
  matchday_attendance: "Anwesenheit am Spieltag",
  matchday_trainers: "Trainer am Spieltag",
  matchday_recommendation_runs: "Gespeicherte Kaderempfehlungen",
  matchday_recommendation_players: "Gespeicherte Kaderempfehlungen",
  training_behavior_events: "Sterne und Karten",
  training_suspensions: "Sperren",
  training_suspension_exceptions: "Ausnahmen von Sperren",
  matchday_early_suspension_resets: "Vorzeitige Sperr-Aufhebungen",
  matchday_nomination_reminders: "Nominierungs-Vormerkungen",
  team_suspension_game_type_settings: "Spielarten für Sperren",
  team_suspension_game_types: "Spielarten für Sperren",
  team_season_closure_audit: "Saisonabschlüsse",
  training_behavior_event_audit: "Änderungsprotokolle",
  training_suspension_audit: "Änderungsprotokolle",
  matchday_early_suspension_reset_audit: "Änderungsprotokolle",
  matchday_nomination_reminder_audit: "Änderungsprotokolle",
  [DISCIPLINE_AUDIT_AREA]: "Änderungsprotokolle (Sterne, Karten, Sperren)",
});

export const TABLE_ICONS = Object.freeze({
  players: "groups",
  player_team_transfers: "sync_alt",
  trainings: "sports",
  matchdays: "stadium",
  training_series: "event_repeat",
  positions: "sports_soccer",
  seasons: "calendar_month",
  attendance: "how_to_reg",
  training_responses: "thumbs_up_down",
  matchday_players: "assignment_ind",
  training_behavior_events: "star",
  training_suspensions: "block",
  training_suspension_exceptions: "rule",
  matchday_early_suspension_resets: "lock_open",
  matchday_nomination_reminders: "bookmark_add",
  [DISCIPLINE_AUDIT_AREA]: "history",
});

// Bereiche, die Restore V1 grundsätzlich nicht verändert (Klartext für die Ansicht).
export const ALWAYS_EXCLUDED_LABELS = Object.freeze([
  "Bilder und Dateien",
]);
const RESPONSE_LABELS = Object.freeze({ yes: "Zusage", no: "Absage", open: "offen" });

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
  LINK_PARENT_NOT_AVAILABLE: "Training, Spieltag oder Spieler ist nach der Wiederherstellung nicht vorhanden",
  MATCHDAY_PLAYER_INACTIVE: "Spieler ist heute inaktiv",
  MATCHDAY_PLAYER_SUSPENDED: "Spieler ist für diesen Spieltag gesperrt",
  PLAYER_TRANSFERRED_OUT: "Spieler hat vor diesem Termin die Mannschaft gewechselt",
  LINK_VALUE_INVALID: "Wert im Backup ist ungültig",
  LINK_CURRENT_VALUE_KEPT: "aktueller Eintrag weicht ab und bleibt unverändert",
  DISCIPLINE_PLAYER_RELINK: "Spieler wird wieder zugeordnet",
  DISCIPLINE_IDENTICAL: "",
  DISCIPLINE_CURRENT_KEPT: "aktueller Eintrag weicht ab und bleibt unverändert",
  DISCIPLINE_PARENT_PRESENT: "gehört zu einem Eintrag, der heute schon vorhanden ist – der aktuelle Stand bleibt",
  DISCIPLINE_PARENT_NOT_RESTORED: "der zugehörige Eintrag wird nicht wiederhergestellt",
  DISCIPLINE_PLAYER_NOT_AVAILABLE: "Spieler ist nach der Wiederherstellung nicht vorhanden",
  DISCIPLINE_REFERENCE_MISSING: "der zugehörige Spieltag ist nicht vorhanden",
  DISCIPLINE_UNIQUE_CONFLICT: "widerspricht einem heutigen Eintrag (z. B. schon eine Karte im selben Training)",
  DISCIPLINE_RELINK_CONFLICT: "die Zuordnung würde einem heutigen Eintrag widersprechen",
  DISCIPLINE_VALUE_INVALID: "Eintrag im Backup ist unvollständig oder ungültig",
  MISSING_TRANSFER: "fehlt aktuell, kommt aus dem Backup zurück",
  TRANSFER_PRESENT: "",
  MEMBERSHIP_HISTORY_INVALID: "Mannschaftszeiträume im Backup passen nicht zusammen",
});

/** E24 Paket 4b-2: Hinweise zu Mannschaftswechseln (eigener Kasten in der Vorschau). */
export const TRANSFER_NOTICE_LABELS = Object.freeze({
  PLAYER_RESTORED_INACTIVE_AFTER_TRANSFER: "Wird inaktiv ergänzt, weil der Spieler laut Wechselprotokoll die Mannschaft gewechselt hat.",
  BACKUP_WITHOUT_TRANSFERS: "Dieses Backup enthält noch keine Wechsel. Die aktuelle Mannschaftszugehörigkeit bleibt unverändert.",
});

/** Hinweise zu ergänzten Einträgen (Schritt 5): Eintrag kommt unverändert zurück. */
export const NOTICE_LABELS = Object.freeze({
  OPEN_SUSPENSION_TARGET_OUTDATED: "Offene Sperre: der geplante Spieltag fehlt oder liegt in der Vergangenheit. Bitte danach in der App prüfen.",
  SUSPENDED_PLAYER_NOMINATED: "Der Spieler ist für den Spieltag dieser Sperre bereits nominiert. Bitte danach in der App prüfen.",
  PENDING_RESET_MATCHDAY_OUTDATED: "Offene vorzeitige Aufhebung: der Spieltag liegt in der Vergangenheit. Bitte danach in der App prüfen.",
});

const EVENT_LABELS = Object.freeze({ yellow_card: "Gelbe Karte", red_card: "Rote Karte", positive_star: "Stern" });
const SUSPENSION_TYPE_LABELS = Object.freeze({ yellow: "Gelb-Sperre", red: "Rot-Sperre" });
const DISCIPLINE_STATUS_LABELS = Object.freeze({
  active: "", voided: "zurückgenommen", open: "offen", served: "abgesessen", expired: "verfallen",
  pending: "offen", applied: "angewendet", fulfilled: "erledigt", cancelled: "storniert",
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

// Restore V2: Einträge, die heute vom Backup abweichen und unverändert bleiben
// („aktueller Stand gewinnt“). Sie werden in der Vorschau eigens angezeigt.
export const CURRENT_KEPT_REASONS = Object.freeze(["LINK_CURRENT_VALUE_KEPT", "DISCIPLINE_CURRENT_KEPT"]);
const KEPT_VALUE_FIELDS = Object.freeze({
  attendance: ["present"],
  training_responses: ["status"],
  matchday_players: ["available", "team_number", "goalkeeper", "played"],
});
// Kern-Tabellen: bei „keep“ werden diese Felder heute gegen das Backup verglichen.
// Unterschiede bleiben wie heute (aktiv/inaktiv wird nie zurückgeschrieben; ältere
// Backup-Werte überschreiben keinen neueren heutigen Stand).
const CORE_KEPT_FIELDS = Object.freeze({
  players: ["active", "name", "first_name", "last_name", "birth_year", "preferred_foot", "level", "notes"],
  training_series: ["start_date", "end_date", "start_time", "duration_minutes", "weekdays", "location", "name"],
  trainings: ["training_date", "name", "start_time", "duration_minutes", "location", "status", "note"],
  matchdays: ["match_date", "name", "opponent", "location", "notes", "kickoff_time", "duration_minutes", "game_type", "status"],
});
const KEPT_FIELD_LABELS = Object.freeze({
  present: "Anwesend", status: "Rückmeldung", available: "Verfügbar",
  team_number: "Team", goalkeeper: "Torwart", played: "Gespielt",
});
export function formatKeptValue(table, field, value) {
  if (value === null || value === undefined) return "–";
  if (table === "training_responses" && field === "status") return RESPONSE_LABELS[value] || String(value);
  if (field === "present") return value === true ? "anwesend" : value === false ? "nicht anwesend" : String(value);
  if (typeof value === "boolean") return value ? "ja" : "nein";
  return formatFieldValue(field, value);
}

export function fieldLabel(field) {
  return FIELD_LABELS[field] || field;
}

function personName(row) {
  return String(row?.name || [row?.first_name, row?.last_name].filter(Boolean).join(" ") || "").trim();
}

function disciplineName(row, lookup) {
  return personName(lookup("players", row?.player_id)) || String(row?.player_name_snapshot || "").trim() || "Spieler";
}

function matchText(prefix, date, opponent) {
  const text = [date ? deDate(date) : "", opponent ? `gegen ${opponent}` : ""].filter(Boolean).join(" ");
  return text ? `${prefix} ${text}` : "";
}

/** Klartext-Titel und Untertitel für einen Eintrag (ohne IDs).
 * lookup(table, id) liefert für Anwesenheit/Zu-/Absagen Spieler und Training. */
export function describeEntry(table, row, lookup = () => null) {
  const r = row || {};
  switch (table) {
    case "attendance":
    case "training_responses": {
      const player = lookup("players", r.training_id ? r.player_id : null);
      const training = lookup("trainings", r.training_id);
      const value = table === "attendance"
        ? (r.present === true ? "anwesend" : r.present === false ? "nicht anwesend" : "")
        : (RESPONSE_LABELS[r.status] || "");
      return {
        title: personName(player) || "Spieler",
        subtitle: [training ? deDate(training.training_date) : "", value].filter(Boolean).join(" · "),
      };
    }
    case "matchday_players": {
      const player = lookup("players", r.player_id);
      const matchday = lookup("matchdays", r.matchday_id);
      const value = [
        r.played === true ? "eingesetzt" : r.played === false ? "nicht eingesetzt" : "nominiert",
        r.goalkeeper === true ? "Torwart" : "",
        r.team_number ? `Team ${r.team_number}` : "",
      ].filter(Boolean).join(", ");
      return {
        title: personName(player) || "Spieler",
        subtitle: [matchday ? [deDate(matchday.match_date), matchday.opponent ? `gegen ${matchday.opponent}` : ""].filter(Boolean).join(" ") : "", value].filter(Boolean).join(" · "),
      };
    }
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
    case "training_behavior_events":
      return {
        title: disciplineName(r, lookup),
        subtitle: [EVENT_LABELS[r.event_type] || "", r.training_date_snapshot ? `Training ${deDate(r.training_date_snapshot)}` : "", DISCIPLINE_STATUS_LABELS[r.status] || ""].filter(Boolean).join(" · "),
      };
    case "training_suspensions":
      return {
        title: disciplineName(r, lookup),
        subtitle: [SUSPENSION_TYPE_LABELS[r.suspension_type] || "Sperre", DISCIPLINE_STATUS_LABELS[r.status] || "", matchText("für", r.intended_matchday_date_snapshot, r.intended_matchday_opponent_snapshot)].filter(Boolean).join(" · "),
      };
    case "training_suspension_exceptions":
      return {
        title: disciplineName(r, lookup),
        subtitle: ["Ausnahme von der Sperre", matchText("für", r.matchday_date_snapshot, r.matchday_opponent_snapshot), r.revoked_at ? "widerrufen" : ""].filter(Boolean).join(" · "),
      };
    case "matchday_early_suspension_resets":
      return {
        title: disciplineName(r, lookup),
        subtitle: ["Vorzeitige Aufhebung", matchText("am", r.matchday_date_snapshot, r.matchday_opponent_snapshot), DISCIPLINE_STATUS_LABELS[r.status] || ""].filter(Boolean).join(" · "),
      };
    case "matchday_nomination_reminders":
      return {
        title: disciplineName(r, lookup),
        subtitle: ["Vormerkung „später nominieren“", matchText("aus dem Spiel", r.source_matchday_date_snapshot, r.source_matchday_opponent_snapshot), DISCIPLINE_STATUS_LABELS[r.status] || ""].filter(Boolean).join(" · "),
      };
    case "training_behavior_event_audit":
    case "training_suspension_audit":
    case "matchday_early_suspension_reset_audit":
    case "matchday_nomination_reminder_audit":
      return { title: "Protokolleintrag", subtitle: [r.changed_at ? deDate(r.changed_at) : "", r.changed_by_snapshot || ""].filter(Boolean).join(" · ") };
    case "player_team_transfers":
      return {
        title: String(r.player_name || "").trim() || "Spieler",
        subtitle: [(r.kind === "return" ? "Rückkehr von " : "Wechsel von ") + (r.from_team_name || "?") + " nach " + (r.to_team_name || "?"),
          r.transferred_at ? deDate(r.transferred_at) : ""].filter(Boolean).join(" · "),
      };
    default:
      return { title: TABLE_LABELS[table] || table, subtitle: "" };
  }
}

/** Zeilenschlüssel im Format, das die Apply-RPC erwartet:
 * tabelle:uuid bzw. für Anwesenheit/Zu-/Absagen tabelle:training_id:player_id */
export function rowKey(row) {
  const identity = row?.identity || {};
  if (identity.id) return `${row.table}:${identity.id}`;
  const parent = identity.training_id || identity.matchday_id;
  if (parent && identity.player_id) return `${row.table}:${parent}:${identity.player_id}`;
  return `${row?.table}:?`;
}

const hasIdentity = row => !!(row?.identity?.id || ((row?.identity?.training_id || row?.identity?.matchday_id) && row?.identity?.player_id));

/** Klartext für automatische Folgen einer ergänzten Nominierung (Schritt 4). */
export function describeSideEffect(effect) {
  if (effect?.type === "reminder_fulfilled") {
    const from = [effect.source_matchday_date ? deDate(effect.source_matchday_date) : "", effect.source_matchday_opponent ? `gegen ${effect.source_matchday_opponent}` : ""].filter(Boolean).join(" ");
    return `Offene Vormerkung „später nominieren“${from ? ` (aus dem Spiel ${from})` : ""} wird als erledigt markiert`;
  }
  if (effect?.type === "early_reset_cancelled") return "Offene vorzeitige Sperr-Aufhebung für diesen Spieltag wird storniert";
  return "Weitere automatische Anpassung";
}

/** Alle insert/update/relink-Vorschläge – alles oder nichts. */
export function confirmedRowKeys(plan) {
  const rows = Array.isArray(plan?.rows) ? plan.rows : [];
  return rows
    .filter(row => (row.operation === "insert" || row.operation === "update_newer" || row.operation === "relink") && hasIdentity(row))
    .map(rowKey);
}

function shortId(value) {
  const text = String(value || "");
  return text.length > 12 ? `${text.slice(0, 4)}…${text.slice(-4)}` : text;
}

/**
 * Restore V2 Schritt 3 (Entscheidung Nutzer 08.12.2026: „Nur anzeigen“):
 * Die Kadergröße wird nie überschrieben. Weicht der Backup-Wert vom aktuellen
 * Wert ab, zeigt die Vorschau beide Werte; der aktuelle bleibt.
 */
export function squadSizeNotice(manifest, teamId, currentSquadSize) {
  const teams = manifest?.snapshot?.data?.teams;
  if (!Array.isArray(teams)) return null;
  const backupTeam = teams.find(row => row && String(row.id) === String(teamId));
  const backup = Number(backupTeam?.recommended_squad_size);
  const current = Number(currentSquadSize);
  if (!Number.isInteger(backup) || backup < 1 || !Number.isInteger(current) || current < 1) return null;
  return { backup, current, differs: backup !== current };
}

/**
 * Baut das Anzeige-Modell aus der Preview-Antwort und dem geprüften Paket.
 * @param {{preview: any, manifest: any, now?: number, teamId?: string | null, currentSquadSize?: number | null}} input
 * @returns {any}
 */
export function buildRestoreReviewModel({ preview, manifest, now = Date.now(), teamId = null, currentSquadSize = null }) {
  const plan = preview?.restore_plan || {};
  const rows = Array.isArray(plan.rows) ? plan.rows : [];
  const data = manifest?.snapshot?.data || {};
  const backupRowsById = new Map();
  for (const table of Object.keys(data)) {
    if (!Array.isArray(data[table])) continue;
    for (const row of data[table]) {
      if (row && row.id) backupRowsById.set(`${table}:${row.id}`, row);
      else if (row && (row.training_id || row.matchday_id) && row.player_id) backupRowsById.set(`${table}:${row.training_id || row.matchday_id}:${row.player_id}`, row);
    }
  }
  const lookup = (table, id) => (id ? backupRowsById.get(`${table}:${id}`) || null : null);
  const conflictDetailsById = new Map();
  for (const t of Array.isArray(preview?.tables) ? preview.tables : []) {
    for (const c of Array.isArray(t?.conflictDetails) ? t.conflictDetails : []) {
      const id = c?.identity?.id;
      if (id) conflictDetailsById.set(`${t.table}:${id}`, c);
    }
  }

  const areas = new Map(REVIEW_AREA_ORDER.map(table => [table, {
    table,
    label: TABLE_LABELS[table],
    icon: TABLE_ICONS[table],
    inserts: [],
    updates: [],
    conflicts: [],
    blocked: [],
    skipped: [],
    keepCount: 0,
    keepEntries: [],
    currentKept: [],
  }]));
  const excludedTables = new Set();
  const coreBlocked = [];

  for (const row of rows) {
    const key = rowKey(row);
    const backupRow = backupRowsById.get(key) || row?.insertData || null;
    if (row?.status === "blocked" && row?.reason === "TABLE_NOT_IN_CORE_V1_WRITE_SCOPE") {
      excludedTables.add(row.table);
      continue;
    }
    // E24 Paket 4b-2: Zeiträume eines ergänzten Spielers sind Teil seiner Einfügung (keine eigene Zeile).
    if (row?.operation === "replace_initial") continue;
    const area = areas.get(areaOfTable(row?.table));
    if (!area) {
      if (row?.table) excludedTables.add(row.table);
      continue;
    }
    const entry = {
      key,
      ...describeEntry(row.table, backupRow, lookup),
      reason: row.reason || "",
      reasonText: REASON_LABELS[row.reason] || "",
    };
    if (row.status === "blocked" || row.operation === "blocked") {
      area.blocked.push(entry);
      coreBlocked.push(entry);
    } else if (row.operation === "insert") {
      if (Array.isArray(row.sideEffects) && row.sideEffects.length) entry.effects = row.sideEffects.map(describeSideEffect);
      if (Array.isArray(row.notices) && row.notices.length) {
        entry.notices = row.notices.map(code => NOTICE_LABELS[code] || TRANSFER_NOTICE_LABELS[code] || "Bitte danach in der App prüfen.");
        entry.unchangedNotices = row.notices.filter(code => !Object.hasOwn(TRANSFER_NOTICE_LABELS, code)).map(code => NOTICE_LABELS[code] || "Bitte danach in der App prüfen.");
        entry.transferNotices = row.notices.filter(code => Object.hasOwn(TRANSFER_NOTICE_LABELS, code)).map(code => TRANSFER_NOTICE_LABELS[code]);
      }
      area.inserts.push(entry);
    } else if (row.operation === "relink") {
      // Schritt 5: nur die heute leere Spieler-Zuordnung wird wieder gefüllt.
      const player = lookup("players", row.relinkData?.player_id);
      entry.relink = true;
      entry.changes = [{
        field: "player_id",
        label: "Spieler",
        current: "– (nicht zugeordnet)",
        next: personName(player) || String(row.playerNameSnapshot || backupRow?.player_name_snapshot || "").trim() || "Spieler",
      }];
      area.updates.push(entry);
    } else if (row.operation === "skip") {
      area.skipped.push(entry);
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
    } else if (row.operation === "keep" && !CURRENT_KEPT_REASONS.includes(row.reason) &&
               CORE_KEPT_FIELDS[row.table] && row.expectedCurrent && backupRow &&
               CORE_KEPT_FIELDS[row.table].some(field => own(backupRow, field) &&
                 JSON.stringify(row.expectedCurrent[field] ?? null) !== JSON.stringify(backupRow[field] ?? null))) {
      const current = row.expectedCurrent;
      entry.changes = CORE_KEPT_FIELDS[row.table]
        .filter(field => own(backupRow, field) && JSON.stringify(current[field] ?? null) !== JSON.stringify(backupRow[field] ?? null))
        .map(field => ({
          field,
          label: field === "active" ? "Aktiv" : fieldLabel(field),
          current: formatKeptValue(row.table, field, current[field]),
          backup: formatKeptValue(row.table, field, backupRow[field]),
        }));
      area.currentKept.push(entry);
    } else if (row.operation === "keep" && CURRENT_KEPT_REASONS.includes(row.reason)) {
      const fields = KEPT_VALUE_FIELDS[row.table] || [];
      const current = row.expectedCurrent || {};
      entry.changes = fields
        .filter(field => Object.prototype.hasOwnProperty.call(current, field) &&
          JSON.stringify(current[field] ?? null) !== JSON.stringify(backupRow?.[field] ?? null))
        .map(field => ({
          field,
          label: KEPT_FIELD_LABELS[field] || fieldLabel(field),
          current: formatKeptValue(row.table, field, current[field]),
          backup: formatKeptValue(row.table, field, backupRow?.[field]),
        }));
      area.currentKept.push(entry);
    } else if (row.operation === "keep") {
      area.keepCount += 1;
      area.keepEntries.push(entry);
    }
  }

  const areaList = [...areas.values()].map(area => ({
    ...area,
    changeCount: area.inserts.length + area.updates.length,
    hasDetails: area.inserts.length + area.updates.length + area.conflicts.length + area.blocked.length + area.skipped.length + area.currentKept.length > 0,
  })).filter(area => area.changeCount + area.conflicts.length + area.blocked.length + area.skipped.length + area.keepCount + area.currentKept.length > 0);

  const totals = {
    insert: areaList.reduce((n, a) => n + a.inserts.length, 0),
    update: areaList.reduce((n, a) => n + a.updates.length, 0),
    keep: areaList.reduce((n, a) => n + a.keepCount, 0),
    conflict: areaList.reduce((n, a) => n + a.conflicts.length, 0),
    blocked: coreBlocked.length,
    skip: areaList.reduce((n, a) => n + a.skipped.length, 0),
    delete: Number(plan.deleteCount || 0),
    relink: areaList.reduce((n, a) => n + a.updates.filter(e => e.relink).length, 0),
    currentKept: areaList.reduce((n, a) => n + a.currentKept.length, 0),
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

  // Nur Klartext; unbekannte Tabellen erscheinen nicht mit technischem Namen.
  const excludedLabels = [...new Set([...excludedTables].map(table => TABLE_LABELS[table] || "Weitere Daten"))];

  const technical = rows
    .filter(row => row?.operation !== "keep")
    .map(row => [row.table, shortId(row?.identity?.id || row?.identity?.training_id || row?.identity?.matchday_id), row.operation, row.reason, ...(row.updateFields?.length ? [row.updateFields.join(", ")] : [])]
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
    currentKeptEntries: areaList.flatMap(a => a.currentKept.map(e => ({ ...e, areaLabel: a.label }))),
    skippedEntries: areaList.flatMap(a => a.skipped.map(e => ({ ...e, areaLabel: a.label }))),
    sideEffects: areaList.flatMap(a => a.inserts.flatMap(e => (e.effects || []).map(text => ({ text, title: e.title, subtitle: e.subtitle })))),
    notices: areaList.flatMap(a => a.inserts.flatMap(e => (e.unchangedNotices || []).map(text => ({ text, title: e.title, subtitle: e.subtitle, areaLabel: a.label })))),
    // E24 Paket 4b-2: Hinweise zu Wechseln (Format-1-Backup, inaktiv ergänzte Spieler).
    transferNotices: [
      ...(Array.isArray(plan.notices) ? plan.notices : []).filter(code => Object.hasOwn(TRANSFER_NOTICE_LABELS, code)).map(code => ({ text: TRANSFER_NOTICE_LABELS[code], title: "", subtitle: "" })),
      ...areaList.flatMap(a => a.inserts.flatMap(e => (e.transferNotices || []).map(text => ({ text, title: e.title, subtitle: e.subtitle })))),
    ],
    // E21 L3: Anzahl der Einträge, die nach Ablauf der Löschfrist gelöscht wurden und nicht zurückkommen.
    retentionExcluded: Math.max(0, Math.trunc(Number(preview?.retention_excluded?.total) || 0)),
    // E04 Paket 7a (R-22): Termine ohne offene Vereinssaison werden nicht übernommen; Saisons verwaltet der Verein.
    e04SkippedEvents: preview?.e04_season_filter?.applied === true ? Math.max(0, Math.trunc(Number(preview.e04_season_filter.skipped_events) || 0)) : 0,
    e04SeasonsNotRestored: preview?.e04_season_filter?.applied === true && Number(preview.e04_season_filter.seasons_not_restored) > 0,
    excludedLabels: [...excludedLabels, ...ALWAYS_EXCLUDED_LABELS],
    confirmedRowKeys: keys,
    receipt,
    receiptBinding: binding,
    receiptError: preview?.receipt_error || null,
    expiresAtMs: Number.isFinite(expiresAtMs) ? expiresAtMs : null,
    backupCreatedAt: manifest?.created_at || null,
    squadSize: squadSizeNotice(manifest, teamId ?? preview?.scope?.scope_id, currentSquadSize),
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
