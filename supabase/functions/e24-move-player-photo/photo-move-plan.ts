// E24 Paket 3b: Entscheidung, ob das Foto eines Wechsels verschoben wird (ohne Netzwerk, testbar).
// Das Foto „geht mit“ (T-06): vom bisherigen Eintrag in den Pfad des neuen Eintrags, ohne Doppelablage.

export type TransferRow = {
  id: string;
  batch_id: string;
  club_id: string;
  from_player_id: string | null;
  from_team_id: string | null;
  to_player_id: string | null;
  to_team_id: string | null;
};
export type PlayerRow = { id: string; team_id: string; active: boolean; photo_path: string | null };
export type PhotoMove =
  | { action: "move"; transferId: string; fromPlayerId: string; toPlayerId: string; source: string; target: string; replaced: string | null }
  | { action: "skip"; transferId: string; reason: SkipReason };
export type SkipReason = "player_missing" | "superseded" | "state_changed" | "no_photo" | "unexpected_path";

const FILE = /^[A-Za-z0-9][A-Za-z0-9._-]{0,127}$/;

// latestOutgoingId: Kennung des jüngsten Wechsels, der vom bisherigen Eintrag ausging.
export function planPhotoMove(t: TransferRow, from: PlayerRow | undefined, to: PlayerRow | undefined, latestOutgoingId: string | undefined): PhotoMove {
  const skip = (reason: SkipReason): PhotoMove => ({ action: "skip", transferId: t.id, reason });
  if (!t.from_player_id || !t.to_player_id || !from || !to) return skip("player_missing");
  if (latestOutgoingId !== t.id) return skip("superseded");
  // Nur wenn der heutige Stand noch genau diesem Wechsel entspricht.
  if (from.active || !to.active || from.team_id !== t.from_team_id || to.team_id !== t.to_team_id) return skip("state_changed");
  if (!from.photo_path) return skip("no_photo");
  const prefix = `${from.team_id}/${from.id}/`;
  if (!from.photo_path.startsWith(prefix)) return skip("unexpected_path");
  const file = from.photo_path.slice(prefix.length);
  if (!FILE.test(file) || file.includes("..")) return skip("unexpected_path");
  const target = `${to.team_id}/${to.id}/${file}`;
  const ownPrefix = `${to.team_id}/${to.id}/`;
  const replaced = to.photo_path && to.photo_path !== target && to.photo_path.startsWith(ownPrefix) ? to.photo_path : null;
  return { action: "move", transferId: t.id, fromPlayerId: from.id, toPlayerId: to.id, source: from.photo_path, target, replaced };
}

// Jüngster ausgehender Wechsel je bisherigem Eintrag (Zeitpunkt absteigend, dann Kennung absteigend).
export function latestOutgoing(rows: { id: string; from_player_id: string | null; transferred_at: string }[]): Map<string, string> {
  const sorted = [...rows].filter(r => r.from_player_id).sort((a, b) =>
    a.transferred_at === b.transferred_at ? (a.id < b.id ? 1 : -1) : (Date.parse(a.transferred_at) < Date.parse(b.transferred_at) ? 1 : -1));
  const out = new Map<string, string>();
  for (const r of sorted) if (!out.has(r.from_player_id!)) out.set(r.from_player_id!, r.id);
  return out;
}

// Speicherfehler „Ziel existiert schon“ (z. B. bei Wiederholung nach Teilfehler) gilt als erledigt.
export function isAlreadyExists(error: unknown): boolean {
  const e = error as { message?: string; statusCode?: string | number; error?: string } | null;
  const text = `${e?.message ?? ""} ${e?.error ?? ""}`.toLowerCase();
  return String(e?.statusCode ?? "") === "409" || text.includes("already exists") || text.includes("duplicate");
}
