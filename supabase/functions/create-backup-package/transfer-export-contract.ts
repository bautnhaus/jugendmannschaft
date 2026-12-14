// E24 Paket 4a-2: Zugehörigkeitszeiträume und Wechselprotokoll im Backup (Format 2).
// Reine Prüf- und Hilfsfunktionen, kein Supabase-Zugriff.

export const BACKUP_FORMAT_VERSION = 2;

export const MEMBERSHIP_SELECT = "id,player_id,team_id,valid_from,valid_to,start_reason,end_reason,created_at,created_by";
// E24 Paket 4b-2: inklusive Kopie der Spieler-IDs (erst nach der Datenbank-Migration 4b-2 ausrollen).
export const TRANSFER_SELECT = "id,batch_id,club_id,kind,from_player_id,from_team_id,from_team_name,to_player_id,to_team_id,to_team_name,player_name,transferred_at,transferred_by,effects,from_player_id_snapshot,to_player_id_snapshot";

/** Filter für Wechsel, bei denen die abgebende oder die aufnehmende Mannschaft im Umfang liegt. */
export function transferScopeFilter(teamIds: string[]): string {
  if (!teamIds.length) throw new Error("Transfer scope without teams.");
  const list = teamIds.join(",");
  return `from_team_id.in.(${list}),to_team_id.in.(${list})`;
}

/** Jeder Zeitraum gehört zu einer Mannschaft im Umfang und zu einem gesicherten Spieler. */
export function isMembershipScopeValid(
  rows: Array<Record<string, unknown>>,
  allowedTeamIds: Set<string>,
  allowedPlayerIds: Set<string>,
) {
  return rows.every(row =>
    row.id != null && allowedTeamIds.has(String(row.team_id)) && allowedPlayerIds.has(String(row.player_id))
  );
}

/** Jeder Wechsel berührt mindestens eine Mannschaft im Umfang. */
export function isTransferScopeValid(rows: Array<Record<string, unknown>>, allowedTeamIds: Set<string>) {
  return rows.every(row =>
    row.id != null && (allowedTeamIds.has(String(row.from_team_id)) || allowedTeamIds.has(String(row.to_team_id)))
  );
}

/** Führt Seiten mehrerer Abfragen zusammen (stabile id), sortiert nach Zeitpunkt und id. */
export function mergeTransferRowsById(...groups: Array<Array<Record<string, unknown>>>) {
  const rows = new Map<string, Record<string, unknown>>();
  for (const group of groups) for (const row of group) {
    const id = String(row.id ?? "");
    if (!id) throw new Error("Transfer row without stable id.");
    rows.set(id, row);
  }
  return [...rows.values()].sort((a, b) =>
    String(a.transferred_at ?? "").localeCompare(String(b.transferred_at ?? "")) ||
    String(a.id ?? "").localeCompare(String(b.id ?? ""))
  );
}
