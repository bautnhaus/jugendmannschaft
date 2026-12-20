// E21 / D07 – Paket L3 (Entscheidung T05): Einträge, die nach Ablauf der Löschfrist gelöscht
// wurden, kommen mit einer Wiederherstellung nicht zurück. Ihre Kennungen stehen in der
// Datenbank (e21_private.deleted_records). Dieser Filter entfernt sie vor der Planung aus dem
// Backup, dazu alles, was an ihnen hängt (z. B. Anwesenheiten eines gelöschten Trainings).
// Reine Funktionen, keine Datenbankzugriffe.

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

/** Verweise auf Spieler in den Backup-Tabellen aus E24 (Format 2), die nicht in den Vorschau-Verweisen stehen. */
export const RETENTION_EXTRA_REFS = Object.freeze({
  player_team_memberships: [{ field: "player_id", parent: "players" }],
  player_team_transfers: [
    { field: "from_player_id", parent: "players" },
    { field: "to_player_id", parent: "players" },
    { field: "from_player_id_snapshot", parent: "players" },
    { field: "to_player_id_snapshot", parent: "players" },
  ],
});

/** Maximal so viele Kennungen je Datenbankabfrage. */
export const RETENTION_LOOKUP_BATCH = 5000;

function refsFor(table, parentRefs) {
  return [...((parentRefs && parentRefs[table]) || []), ...(RETENTION_EXTRA_REFS[table] || [])]
    .filter(ref => ref.field !== "team_id" && ref.field !== "club_id");
}

/**
 * Alle Kennungen aus dem Backup, die gelöscht sein könnten: die eigene Kennung jeder Zeile und
 * jeder Verweis auf einen übergeordneten Eintrag (außer Mannschaft und Verein). Sortiert, ohne Doppel.
 * @param {Record<string, unknown>} backupData
 * @param {Record<string, Array<{field: string, parent: string}>>} parentRefs
 * @returns {string[]}
 */
export function collectRetentionCandidateIds(backupData, parentRefs) {
  const ids = new Set();
  for (const [table, rows] of Object.entries(backupData || {})) {
    if (!Array.isArray(rows)) continue;
    const refs = refsFor(table, parentRefs);
    for (const row of rows) {
      if (!row || typeof row !== "object") continue;
      if (typeof row.id === "string" && UUID.test(row.id)) ids.add(row.id.toLowerCase());
      for (const ref of refs) {
        const value = row[ref.field];
        if (typeof value === "string" && UUID.test(value)) ids.add(value.toLowerCase());
      }
    }
  }
  return [...ids].sort();
}

/**
 * Entfernt gelöschte Einträge und alles, was (auch über mehrere Stufen) an ihnen hängt.
 * @param {Record<string, unknown>} backupData
 * @param {Array<{table_name: string, record_id: string}>} deletedRows Antwort der Datenbank
 * @param {Record<string, Array<{field: string, parent: string}>>} parentRefs
 * @returns {{data: Record<string, unknown>, excluded: {total: number, tables: Record<string, number>}}}
 */
export function filterRetentionDeleted(backupData, deletedRows, parentRefs) {
  /** @type {Map<string, Set<string>>} */
  const removedIds = new Map();
  const mark = (table, id) => {
    if (!removedIds.has(table)) removedIds.set(table, new Set());
    removedIds.get(table).add(String(id).toLowerCase());
  };
  const isRemoved = (table, id) => typeof id === "string" && (removedIds.get(table)?.has(id.toLowerCase()) ?? false);
  for (const entry of deletedRows || []) {
    if (entry && typeof entry.table_name === "string" && typeof entry.record_id === "string") mark(entry.table_name, entry.record_id);
  }

  const tables = Object.entries(backupData || {}).filter(([, rows]) => Array.isArray(rows));
  /** @type {Map<string, Set<number>>} */
  const removedRows = new Map(tables.map(([table]) => [table, new Set()]));
  // Wiederholen, bis nichts mehr dazukommt (Kette: Spieler → Ereignis → Sperre → Ausnahme → Protokoll).
  for (let changed = true; changed;) {
    changed = false;
    for (const [table, rows] of tables) {
      const refs = refsFor(table, parentRefs);
      const gone = removedRows.get(table);
      rows.forEach((row, index) => {
        if (gone.has(index) || !row || typeof row !== "object") return;
        const hit = isRemoved(table, row.id) || refs.some(ref => isRemoved(ref.parent, row[ref.field]));
        if (!hit) return;
        gone.add(index);
        if (typeof row.id === "string") mark(table, row.id);
        changed = true;
      });
    }
  }

  const data = { ...backupData };
  const counts = {};
  let total = 0;
  for (const [table, rows] of tables) {
    const gone = removedRows.get(table);
    if (!gone.size) continue;
    data[table] = rows.filter((_, index) => !gone.has(index));
    counts[table] = gone.size;
    total += gone.size;
  }
  return { data, excluded: { total, tables: counts } };
}
