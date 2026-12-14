/**
 * KADAssist AP-BR02 restore preflight – pure, read-only package validation.
 * No Supabase client, no writes, no credentials. Fail closed on unknown schema.
 */
export const PACKAGE_FORMAT = "KADAssist-Backup-Package";
export const PACKAGE_VERSION = 1;
// E24 Paket 4a: Format 2 enthält zusätzlich Zugehörigkeitszeiträume und Wechselprotokoll.
// Diese Tabellen werden geprüft, aber (bis Paket 4b-2) nicht wiederhergestellt.
export const SUPPORTED_PACKAGE_VERSIONS = Object.freeze([1, 2]);
export const BACKUP_ONLY_TABLES = Object.freeze({ team_core: ["player_team_memberships", "player_team_transfers"] });
export const SNAPSHOT_VERSION = 17;

export const CATEGORY_TABLES = Object.freeze({
  team_core: ["positions", "players", "player_positions", "teams"],
  training: ["training_series", "trainings", "attendance", "training_players", "training_trainers", "training_responses"],
  matchday: ["matchdays", "matchday_players", "matchday_attendance", "matchday_trainers", "matchday_recommendation_runs", "matchday_recommendation_players"],
  season_history: ["seasons", "team_season_closure_audit"],
  discipline_history: ["training_behavior_events", "training_suspensions", "training_suspension_exceptions", "matchday_early_suspension_resets", "matchday_nomination_reminders", "team_suspension_game_type_settings", "team_suspension_game_types"],
  audit_history: ["training_behavior_event_audit", "training_suspension_audit", "matchday_early_suspension_reset_audit", "matchday_nomination_reminder_audit"],
  files_images: []
});

const TABLE_KEYS = Object.freeze({
  teams: ["id"], positions: ["id"], players: ["id"], training_series: ["id"], trainings: ["id"], matchdays: ["id"],
  matchday_recommendation_runs: ["id"], seasons: ["id"], team_season_closure_audit: ["id"],
  training_behavior_events: ["id"], training_suspensions: ["id"], training_suspension_exceptions: ["id"],
  matchday_early_suspension_resets: ["id"], matchday_nomination_reminders: ["id"],
  team_suspension_game_type_settings: ["team_id"], team_suspension_game_types: ["team_id", "game_type"],
  player_positions: ["player_id", "position_id"], attendance: ["training_id", "player_id"],
  training_players: ["training_id", "player_id"], training_trainers: ["training_id", "user_id"],
  training_responses: ["training_id", "player_id"], matchday_players: ["matchday_id", "player_id"],
  matchday_attendance: ["matchday_id", "player_id"], matchday_trainers: ["matchday_id", "user_id"],
  matchday_recommendation_players: ["recommendation_id", "player_id"],
  training_behavior_event_audit: ["id"], training_suspension_audit: ["id"],
  matchday_early_suspension_reset_audit: ["id"], matchday_nomination_reminder_audit: ["id"]
});

// Actual DEV-schema unique constraints beyond the primary/merge key.
const TABLE_UNIQUE_KEYS = Object.freeze({
  positions: [["team_id", "name"]],
  seasons: [["team_id", "name"]],
  matchday_recommendation_runs: [["matchday_id"]],
  matchday_recommendation_players: [["recommendation_id", "rank"]],
  team_season_closure_audit: [["season_id"]]
});

// Only these tables may propose a field-level Newer-wins update in preview.
// All other tables are insert-only/keep-on-conflict for V1.
const UPDATE_FIELDS = Object.freeze({
  teams: ["name", "recommended_squad_size", "birth_cohorts", "abbreviation"],
  players: ["name", "first_name", "last_name", "birth_year", "preferred_foot", "level", "notes"],
  seasons: ["name", "start_date", "end_date", "is_active"],
  training_series: ["start_date", "end_date", "start_time", "duration_minutes", "weekdays", "location", "name"],
  trainings: ["training_date", "name", "start_time", "duration_minutes", "location", "status", "note", "series_id", "overrides", "season_id"],
  matchdays: ["match_date", "name", "opponent", "location", "notes", "kickoff_time", "duration_minutes", "game_type", "season_id"],
  matchday_attendance: ["present"]
});

const INSERT_ONLY_TABLES = new Set([
  "positions", "player_positions", "attendance", "training_players", "training_trainers", "training_responses",
  "matchday_players", "matchday_trainers", "matchday_recommendation_runs", "matchday_recommendation_players",
  "training_behavior_events", "training_suspensions", "training_suspension_exceptions",
  "matchday_early_suspension_resets", "matchday_nomination_reminders",
  "training_behavior_event_audit", "training_suspension_audit",
  "matchday_early_suspension_reset_audit", "matchday_nomination_reminder_audit",
  "team_suspension_game_type_settings", "team_suspension_game_types", "team_season_closure_audit"
]);

// History references without a database foreign key (training_id, season_id and
// matchday ids of the discipline tables, F-RS08-02) are deliberately not listed:
// their parent may have been deleted before the backup was created. Team ancestry
// of a parent that IS present is still checked by the server preview
// (PREVIEW_PARENT_REFS with historical:true).
const TABLE_REFS = Object.freeze({
  positions: [["team_id", "teams"]],
  players: [["team_id", "teams"]],
  seasons: [["team_id", "teams"]],
  training_series: [["team_id", "teams"]],
  trainings: [["team_id", "teams"], ["season_id", "seasons"], ["series_id", "training_series"]],
  matchdays: [["team_id", "teams"], ["season_id", "seasons"]],
  player_positions: [["player_id", "players"], ["position_id", "positions"]],
  attendance: [["training_id", "trainings"], ["player_id", "players"]],
  training_players: [["training_id", "trainings"], ["player_id", "players"]],
  training_trainers: [["training_id", "trainings"]],
  training_responses: [["training_id", "trainings"], ["player_id", "players"]],
  matchday_players: [["matchday_id", "matchdays"], ["player_id", "players"]],
  matchday_attendance: [["matchday_id", "matchdays"], ["player_id", "players"]],
  matchday_trainers: [["matchday_id", "matchdays"]],
  matchday_recommendation_runs: [["matchday_id", "matchdays"]],
  matchday_recommendation_players: [["recommendation_id", "matchday_recommendation_runs"], ["player_id", "players"]],
  training_behavior_events: [["team_id", "teams"], ["player_id", "players"]],
  training_suspensions: [["team_id", "teams"], ["player_id", "players"], ["source_event_id", "training_behavior_events"]],
  training_suspension_exceptions: [["team_id", "teams"], ["suspension_id", "training_suspensions"], ["player_id", "players"]],
  matchday_early_suspension_resets: [["team_id", "teams"], ["player_id", "players"]],
  matchday_nomination_reminders: [["team_id", "teams"], ["player_id", "players"], ["source_matchday_id", "matchdays"], ["fulfilled_matchday_id", "matchdays"]],
  team_suspension_game_type_settings: [["team_id", "teams"]],
  team_suspension_game_types: [["team_id", "team_suspension_game_type_settings", "team_id"]],
  team_season_closure_audit: [["team_id", "teams"], ["season_id", "seasons"]],
  training_behavior_event_audit: [["event_id", "training_behavior_events"]],
  training_suspension_audit: [["suspension_id", "training_suspensions"], ["exception_id", "training_suspension_exceptions"]],
  matchday_early_suspension_reset_audit: [["reset_id", "matchday_early_suspension_resets"]],
  matchday_nomination_reminder_audit: [["reminder_id", "matchday_nomination_reminders"]]
});

// Restore V2 Schritt 2: Bei Anwesenheit und Zu-/Absagen gewinnt ein abweichender
// aktueller Wert (kein Zeitstempel). Das ist kein Konflikt, sondern „bleibt“.
// Schritt 4: ebenso Nominierungen/Einsätze (matchday_players, alle Wertfelder).
// Schritt 5: Disziplin-Verbund und Protokolle – vorhandene Einträge bleiben immer
// (abweichend oder nur neu zu verknüpfen); null = jedes Feld zählt als Abweichung.
const CURRENT_WINS_TABLES = new Set(["attendance", "training_responses", "matchday_players",
  "training_behavior_events", "training_suspensions", "training_suspension_exceptions",
  "matchday_early_suspension_resets", "matchday_nomination_reminders",
  "training_behavior_event_audit", "training_suspension_audit",
  "matchday_early_suspension_reset_audit", "matchday_nomination_reminder_audit"]);
const CURRENT_WINS_VALUE = Object.freeze({ attendance: ["present"], training_responses: ["status"], matchday_players: ["available", "team_number", "goalkeeper", "played"] });

const isNonEmpty = value => value !== null && value !== undefined && String(value).length > 0;
const isTime = value => typeof value === "string" && !Number.isNaN(Date.parse(value));

// E24 Paket 4a: Pflichtfelder, Mannschaftsumfang und Spielerbezug der Wechseldaten.
function validateBackupOnlyTables(data, scope) {
  const scopeTeams = new Set(scope.team_ids.map(String));
  const players = Array.isArray(data.players) ? new Set(data.players.map(row => String(row.id))) : null;
  for (const row of data.player_team_memberships || []) {
    if (!["player_id", "team_id", "valid_from", "start_reason"].every(field => isNonEmpty(row[field]))) fail("ROW_FIELD_MISSING", "player_team_memberships");
    if (!scopeTeams.has(String(row.team_id))) fail("ROW_OUT_OF_SCOPE", "player_team_memberships");
    if (players && !players.has(String(row.player_id))) fail("FOREIGN_KEY_INVALID", "player_team_memberships.player_id");
    if (!isTime(row.valid_from) || (row.valid_to != null && (!isTime(row.valid_to) || Date.parse(row.valid_to) <= Date.parse(row.valid_from)))) fail("ROW_RANGE_INVALID", "player_team_memberships");
    if ((row.valid_to == null) !== (row.end_reason == null)) fail("ROW_RANGE_INVALID", "player_team_memberships");
  }
  for (const row of data.player_team_transfers || []) {
    if (!["batch_id", "kind", "from_team_name", "to_team_name", "player_name", "transferred_at"].every(field => isNonEmpty(row[field]))) fail("ROW_FIELD_MISSING", "player_team_transfers");
    if (!["transfer", "return"].includes(row.kind) || !isTime(row.transferred_at)) fail("ROW_VALUE_INVALID", "player_team_transfers");
    if (!scopeTeams.has(String(row.from_team_id)) && !scopeTeams.has(String(row.to_team_id))) fail("ROW_OUT_OF_SCOPE", "player_team_transfers");
  }
}

const fail = (code, detail) => { throw new Error("RESTORE_PREFLIGHT_" + code + (detail ? ":" + detail : "")); };
const safePath = value => typeof value === "string" && value.length > 0 &&
  !value.startsWith("/") && !value.includes("\\") && !value.split("/").some(part => !part || part === "." || part === "..");

export function validatePackageManifest(manifest) {
  if (!manifest || manifest.format !== PACKAGE_FORMAT || !SUPPORTED_PACKAGE_VERSIONS.includes(manifest.format_version)) fail("FORMAT_UNSUPPORTED");
  if (manifest.snapshot?.format !== "KADAssist-Teamdaten-JSON" || manifest.snapshot?.version !== SNAPSHOT_VERSION) fail("SNAPSHOT_VERSION_UNSUPPORTED");
  const scope = manifest.scope;
  if (!scope || !["team", "club", "platform"].includes(scope.type) || typeof scope.id !== "string") fail("SCOPE_INVALID");
  if (!Array.isArray(scope.team_ids) || !scope.team_ids.every(x => typeof x === "string") || !Array.isArray(scope.club_ids)) fail("SCOPE_IDS_INVALID");
  if (!Array.isArray(manifest.categories) || !manifest.categories.length) fail("CATEGORIES_MISSING");
  if (new Set(manifest.categories).size !== manifest.categories.length || manifest.categories.some(c => !Object.hasOwn(CATEGORY_TABLES, c))) fail("CATEGORY_UNKNOWN");
  const expected = new Set(manifest.categories.flatMap(c => CATEGORY_TABLES[c]));
  const backupOnly = new Set(manifest.format_version >= 2 ? manifest.categories.flatMap(c => BACKUP_ONLY_TABLES[c] || []) : []);
  const data = manifest.snapshot.data;
  if (!data || typeof data !== "object" || Array.isArray(data)) fail("SNAPSHOT_DATA_INVALID");
  for (const [table, rows] of Object.entries(data)) {
    if (!expected.has(table) && !backupOnly.has(table)) fail("TABLE_NOT_ALLOWED", table);
    if (!Array.isArray(rows) || rows.some(row => !row || typeof row !== "object" || Array.isArray(row))) fail("TABLE_SHAPE_INVALID", table);
    const keys = backupOnly.has(table) ? ["id"] : TABLE_KEYS[table];
    if (!keys) fail("TABLE_KEY_UNDEFINED", table);
    const seen = new Set();
    for (const row of rows) {
      if (keys.some(k => row[k] === null || row[k] === undefined || String(row[k]).length === 0)) fail("ROW_KEY_MISSING", table);
      const key = keys.map(k => String(row[k])).join("\u001f");
      if (seen.has(key)) fail("ROW_KEY_DUPLICATE", table);
      seen.add(key);
    }
    for (const fields of TABLE_UNIQUE_KEYS[table] || []) {
      const uniqueSeen = new Set();
      for (const row of rows) {
        if (fields.some(field => row[field] === null || row[field] === undefined)) continue;
        const uniqueKey = fields.map(field => String(row[field])).join("\u001f");
        if (uniqueSeen.has(uniqueKey)) fail("ROW_UNIQUE_CONFLICT", table + ":" + fields.join("+"));
        uniqueSeen.add(uniqueKey);
      }
    }
  }
  for (const [table, refs] of Object.entries(TABLE_REFS)) {
    const rows = data[table] || [];
    for (const row of rows) for (const [field, parent, parentKey = "id"] of refs) {
      if (row[field] == null) continue;
      const parentIds = new Set((data[parent] || []).map(x => String(x[parentKey])));
      // Parent tables not included as a selected category may have valid external references;
      // those are validated against the scoped current database during the next stage.
      if (data[parent] && !parentIds.has(String(row[field]))) fail("FOREIGN_KEY_INVALID", table + "." + field);
    }
  }
  validateBackupOnlyTables(data, scope);
  const assets = manifest.assets;
  if (!Array.isArray(assets)) fail("ASSETS_INVALID");
  const paths = new Set();
  for (const asset of assets) {
    if (!asset || !safePath(asset.archive_path) || paths.has(asset.archive_path) || !Number.isSafeInteger(asset.bytes) || asset.bytes < 0) fail("ASSET_ENTRY_INVALID");
    paths.add(asset.archive_path);
  }
  const declaredCount = Number(manifest.completeness?.asset_count);
  const declaredBytes = Number(manifest.completeness?.asset_bytes);
  if (declaredCount !== assets.length || declaredBytes !== assets.reduce((sum, a) => sum + a.bytes, 0)) fail("ASSET_TOTALS_MISMATCH");
  return { scope, categories: [...manifest.categories], data, assets, formatVersion: manifest.format_version,
    tableNames: [...expected].filter(t => Array.isArray(data[t])),
    backupOnlyTableNames: [...backupOnly].filter(t => Array.isArray(data[t])) };
}

/** Reads all ZIP entries with the vendored zip.js reader and validates actual asset bytes. */
export async function inspectRestoreArchive(zipBlob, zipApi = globalThis.zip) {
  if (!zipApi?.ZipReader || !(zipBlob instanceof Blob)) fail("ZIP_READER_UNAVAILABLE");
  const reader = new zipApi.ZipReader(new zipApi.BlobReader(zipBlob));
  try {
    const entries = await reader.getEntries();
    const byName = new Map();
    for (const entry of entries) {
      if (!safePath(entry.filename) || byName.has(entry.filename)) fail("ZIP_PATH_INVALID", entry.filename);
      byName.set(entry.filename, entry);
    }
    const manifestEntry = byName.get("manifest.json");
    if (!manifestEntry) fail("MANIFEST_NOT_FOUND");
    const manifestText = await manifestEntry.getData(new zipApi.TextWriter());
    let manifest;
    try { manifest = JSON.parse(manifestText); } catch { fail("MANIFEST_JSON_INVALID"); }
    const validated = validatePackageManifest(manifest);
    let actualBytes = 0;
    for (const asset of validated.assets) {
      const entry = byName.get(asset.archive_path);
      if (!entry) fail("ASSET_MISSING", asset.archive_path);
      const blob = await entry.getData(new zipApi.BlobWriter());
      if (blob.size !== asset.bytes) fail("ASSET_SIZE_MISMATCH", asset.archive_path);
      actualBytes += blob.size;
    }
    if (actualBytes !== Number(manifest.completeness.asset_bytes)) fail("ASSET_TOTAL_BYTES_MISMATCH");
    return { manifest, ...validated, archiveEntryCount: entries.length, verifiedAssetBytes: actualBytes };
  } finally {
    await reader.close();
  }
}

function rowKey(table, row) {
  const fields = TABLE_KEYS[table];
  if (!fields) fail("PLAN_KEY_UNDEFINED", table);
  return fields.map(f => String(row[f])).join("\u001f");
}
function timestamp(row) {
  // created_at is not a change marker; never use it for Newer-wins.
  for (const key of ["updated_at", "modified_at"]) {
    const value = row?.[key], parsed = value ? Date.parse(value) : NaN;
    if (Number.isFinite(parsed)) return parsed;
  }
  return null;
}
function uniqueConflict(table, incoming, currentRows) {
  for (const fields of TABLE_UNIQUE_KEYS[table] || []) {
    const candidate = fields.map(field => incoming[field]);
    if (candidate.some(value => value === null || value === undefined)) continue; // PostgreSQL UNIQUE permits multiple NULLs
    const hit = currentRows.find(row => fields.every((field, i) => row[field] === candidate[i]));
    if (hit) return { fields, currentKey: fields.map(field => String(hit[field])).join("\u001f") };
  }
  return null;
}

function conflictIdentity(table, row) {
  return Object.fromEntries((TABLE_KEYS[table] || []).map(field => [field, row?.[field] ?? null]));
}

function conflictFieldDifferences(backupRow, currentRow, fields = null) {
  const candidates = fields || [...new Set([...Object.keys(backupRow || {}), ...Object.keys(currentRow || {})])];
  return candidates
    .filter(field => JSON.stringify(backupRow?.[field]) !== JSON.stringify(currentRow?.[field]))
    .map(field => ({ field, backup_value: backupRow?.[field] ?? null, current_value: currentRow?.[field] ?? null }));
}

/**
 * Deterministic merge preview: missing rows are additions; existing rows are never deleted.
 * On changed matching keys, only a provably newer backup row is proposed as update.
 * Equal/unknown timestamps retain current data to avoid speculative overwrites.
 */
export function buildMergePreview(backupData, currentData, tableNames = Object.keys(backupData || {})) {
  const tables = [];
  let additions = 0, updates = 0, kept = 0, conflicts = 0;
  for (const table of tableNames) {
    const incoming = Array.isArray(backupData?.[table]) ? backupData[table] : [];
    const current = Array.isArray(currentData?.[table]) ? currentData[table] : [];
    const currentByKey = new Map(current.map(row => [rowKey(table, row), row]));
    const detail = { table, backupCount: incoming.length, currentCount: current.length, add: 0, update: 0, keep: 0, conflict: 0, newerBackup: 0 };
    const seenIncomingUnique = new Map();
    for (const row of incoming) {
      const old = currentByKey.get(rowKey(table, row));
      let duplicateIncomingUnique = null;
      for (const fields of TABLE_UNIQUE_KEYS[table] || []) {
        if (fields.some(field => row[field] === null || row[field] === undefined)) continue;
        const uniqueKey = fields.map(field => String(row[field])).join("\u001f");
        if (seenIncomingUnique.has(uniqueKey) && seenIncomingUnique.get(uniqueKey) !== rowKey(table, row)) duplicateIncomingUnique = fields;
        else seenIncomingUnique.set(uniqueKey, rowKey(table, row));
      }
      if (!old) {
        const unique = uniqueConflict(table, row, current);
        if (unique || duplicateIncomingUnique) {
          const fields = duplicateIncomingUnique || unique.fields;
          const currentHit = unique ? current.find(candidate => fields.every(field => candidate[field] === row[field])) : null;
          detail.conflict++; conflicts++; detail.conflictDetails ||= [];
          detail.conflictDetails.push({
            reason: duplicateIncomingUnique ? "BACKUP_UNIQUE_CONSTRAINT_COLLISION" : "UNIQUE_CONSTRAINT_COLLISION",
            identity: conflictIdentity(table, row), fields,
            backup_values: Object.fromEntries(fields.map(field => [field, row[field] ?? null])),
            current_identity: currentHit ? conflictIdentity(table, currentHit) : null,
            current_values: currentHit ? Object.fromEntries(fields.map(field => [field, currentHit[field] ?? null])) : null
          });
        } else { detail.add++; additions++; }
        continue;
      }
      if (JSON.stringify(old) === JSON.stringify(row)) { detail.keep++; kept++; continue; }
      if (CURRENT_WINS_TABLES.has(table)) {
        detail.keep++; kept++;
        const valueFields = CURRENT_WINS_VALUE[table] || [...new Set([...Object.keys(old), ...Object.keys(row)])];
        if (valueFields.some(field => JSON.stringify(old[field] ?? null) !== JSON.stringify(row[field] ?? null))) detail.currentKept = (detail.currentKept || 0) + 1;
        continue;
      }
      const allowed = UPDATE_FIELDS[table] || [];
      const mutableDifference = allowed.some(field => JSON.stringify(old[field]) !== JSON.stringify(row[field]));
      const backupTime = timestamp(row), currentTime = timestamp(old);
      const uniqueOnOtherRow = uniqueConflict(table, row, current.filter(candidate => rowKey(table, candidate) !== rowKey(table, old)));
      if (uniqueOnOtherRow) {
        detail.keep++; kept++; detail.conflict++; conflicts++; detail.conflictDetails ||= [];
        const fields = uniqueOnOtherRow.fields;
        const currentHit = current.find(candidate => rowKey(table, candidate) !== rowKey(table, old) && fields.every(field => candidate[field] === row[field]));
        detail.conflictDetails.push({
          reason: "UPDATE_UNIQUE_CONSTRAINT_COLLISION",
          identity: conflictIdentity(table, row),
          fields,
          backup_values: Object.fromEntries(fields.map(field => [field, row[field] ?? null])),
          current_identity: currentHit ? conflictIdentity(table, currentHit) : null,
          current_values: currentHit ? Object.fromEntries(fields.map(field => [field, currentHit[field] ?? null])) : null,
          differences: conflictFieldDifferences(row, old, allowed)
        });
      } else if (!INSERT_ONLY_TABLES.has(table) && mutableDifference && backupTime !== null && currentTime !== null && backupTime > currentTime) {
        detail.update++; detail.newerBackup++; updates++;
      } else {
        detail.keep++; kept++;
        // Same identity but differing content in an append-only table, or a restorable
        // difference whose age cannot be compared, is a review conflict. Differences only in
        // fields the restore never writes (e.g. players.active, photo) keep the current row.
        if (INSERT_ONLY_TABLES.has(table) || (mutableDifference && (backupTime === null || currentTime === null))) {
          detail.conflict++; conflicts++; detail.conflictDetails ||= []; detail.conflictDetails.push({
            reason: INSERT_ONLY_TABLES.has(table) ? "INSERT_ONLY_ID_COLLISION" : "NO_VALID_NEWER_MUTABLE_FIELDS",
            resolution: INSERT_ONLY_TABLES.has(table) ? "KEEP_CURRENT_SKIP_BACKUP" : "MANUAL_REVIEW",
            identity: conflictIdentity(table, row),
            differences: conflictFieldDifferences(row, old, INSERT_ONLY_TABLES.has(table) ? null : allowed)
          });
        }
      }
    }
    detail.neverDelete = current.length; // all current rows absent from backup remain untouched
    tables.push(detail);
  }
  return { tables, additions, updates, kept, conflicts, deletes: 0, policy: "merge-never-delete-table-aware-newer-wins-preflight" };
}
