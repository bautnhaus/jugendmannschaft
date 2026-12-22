// E04 Paket 7a (R-22, Technikkonzept Paket 3, Abschnitt 2): Wiederherstellung in Vereinen, deren
// Saisons im Vereinsbereich verwaltet werden („überführt“). Eine Wiederherstellung legt dort keine
// Saison an und ändert keine; Termine, für deren Datum es keine offene Vereinssaison gibt, werden
// nicht wiederhergestellt (mit Hinweis); abgeschlossene Saisons bleiben abgeschlossen.
// Läuft nach dem E21-L3-Filter und vor der Planung. Reine Funktionen, keine Datenbankzugriffe.
import { filterRetentionDeleted } from "./restore-retention-filter.js";

const DATE = /^\d{4}-\d{2}-\d{2}$/;
const EVENT_DATE_FIELD = Object.freeze({ trainings: "training_date", matchdays: "match_date" });
/** Tabellen der Saison-Historie, die in überführten Vereinen nie aus dem Backup kommen. */
export const E04_CLUB_MANAGED_TABLES = Object.freeze(["seasons", "team_season_closure_audit"]);

/**
 * Prüft und normalisiert den Saisonkalender des Vereins (aus `club_season_migration` und `club_seasons`).
 * @param {{migrated?: unknown, seasons?: unknown}} calendar
 * @returns {{ok: true, migrated: boolean, seasons: Array<{id: string, start: string, end: string, closed: boolean}>} | {ok: false, code: string}}
 */
export function normalizeE04Calendar(calendar) {
  if (!calendar || typeof calendar !== "object" || typeof calendar.migrated !== "boolean" || !Array.isArray(calendar.seasons)) {
    return { ok: false, code: "E04_CALENDAR_INVALID" };
  }
  const seasons = [];
  for (const s of calendar.seasons) {
    if (!s || typeof s.id !== "string" || !DATE.test(String(s.start_date)) || !DATE.test(String(s.end_date)) ||
        String(s.start_date) > String(s.end_date)) {
      return { ok: false, code: "E04_CALENDAR_INVALID" };
    }
    seasons.push({ id: s.id, start: String(s.start_date), end: String(s.end_date), closed: s.closed_at != null });
  }
  return { ok: true, migrated: calendar.migrated, seasons };
}

/**
 * Wendet R-22 auf das Backup an. Nicht überführte Vereine: Backup unverändert.
 * @param {{backupData: Record<string, unknown>, targetData: Record<string, unknown>, calendar: {migrated: boolean, seasons: Array<object>}, parentRefs: Record<string, Array<{field: string, parent: string}>>}} input
 * @returns {{ok: true, applied: boolean, data: Record<string, unknown>, result: object} | {ok: false, code: string}}
 */
export function filterE04ClubSeasons({ backupData, targetData, calendar, parentRefs }) {
  const cal = normalizeE04Calendar(calendar);
  if (!cal.ok) return cal;
  const empty = { applied: false, seasons_not_restored: 0, skipped_events: 0, reasons: {}, excluded: { total: 0, tables: {} } };
  if (!cal.migrated) return { ok: true, applied: false, data: backupData, result: empty };

  const seasonFor = date => cal.seasons.find(s => DATE.test(String(date)) && s.start <= String(date) && String(date) <= s.end) || null;
  const data = { ...backupData };
  const clubManaged = {};
  let seasonsNotRestored = 0;
  for (const table of E04_CLUB_MANAGED_TABLES) {
    const rows = Array.isArray(data[table]) ? data[table] : [];
    if (rows.length) clubManaged[table] = rows.length;
    if (table === "seasons") seasonsNotRestored = rows.length;
    if (Array.isArray(data[table])) data[table] = [];
  }

  const reasons = {};
  const skipped = [];
  for (const [table, field] of Object.entries(EVENT_DATE_FIELD)) {
    if (!Array.isArray(data[table])) continue;
    const currentById = new Map((Array.isArray(targetData?.[table]) ? targetData[table] : []).map(r => [String(r?.id), r]));
    const kept = [];
    for (const row of data[table]) {
      if (!row || typeof row !== "object") { kept.push(row); continue; }
      const current = currentById.get(String(row.id));
      const season = seasonFor(row[field]);
      let reason = null;
      if (!season) reason = "E04_NO_CLUB_SEASON";
      else if (season.closed) reason = "E04_CLUB_SEASON_CLOSED";
      else if (current) {
        const currentSeason = seasonFor(current[field]);
        if (!currentSeason || currentSeason.id !== season.id) reason = "E04_OTHER_CLUB_SEASON";
      }
      if (reason) {
        reasons[reason] = (reasons[reason] || 0) + 1;
        skipped.push({ table_name: table, record_id: String(row.id) });
        kept.push(row); // wird unten samt allem, was daran hängt, entfernt
        continue;
      }
      // Die Saison ergibt sich in der Datenbank aus dem Datum (Paket 2). Vorhandene Termine behalten
      // ihre heutige Saison, neue werden ohne Saison geschickt und von der Datenbank zugeordnet.
      kept.push({ ...row, season_id: current ? (current.season_id ?? null) : null });
    }
    data[table] = kept;
  }

  const cascade = skipped.length ? filterRetentionDeleted(data, skipped, parentRefs) : { data, excluded: { total: 0, tables: {} } };
  return {
    ok: true,
    applied: true,
    data: cascade.data,
    result: {
      applied: true,
      seasons_not_restored: seasonsNotRestored,
      club_managed: clubManaged,
      skipped_events: skipped.length,
      reasons,
      excluded: cascade.excluded,
    },
  };
}
