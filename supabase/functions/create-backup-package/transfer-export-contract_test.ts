import {
  BACKUP_FORMAT_VERSION,
  MEMBERSHIP_SELECT,
  TRANSFER_SELECT,
  isMembershipScopeValid,
  isTransferScopeValid,
  mergeTransferRowsById,
  transferScopeFilter,
} from "./transfer-export-contract.ts";
import { validatePackageManifest } from "../ap-br02-restore-preview/restore-planner.js";

const A = "33333333-3333-4333-8333-333333333333";
const B = "44444444-4444-4444-8444-444444444444";
const C = "99999999-9999-4999-8999-999999999999";
const P1 = "22222222-2222-4222-8222-222222222222";

Deno.test("4a-2: Backups werden im Format 2 geschrieben", () => {
  if (BACKUP_FORMAT_VERSION !== 2) throw new Error("Format muss 2 sein");
});

Deno.test("4a-2: Spaltenlisten entsprechen dem Schema aus Paket 1a/2a", () => {
  if (MEMBERSHIP_SELECT !== "id,player_id,team_id,valid_from,valid_to,start_reason,end_reason,created_at,created_by") throw new Error("Zeitraum-Spalten geändert");
  for (const col of ["batch_id", "kind", "from_player_id", "from_team_id", "from_team_name", "to_player_id", "to_team_id", "to_team_name", "player_name", "transferred_at", "effects"]) {
    if (!TRANSFER_SELECT.split(",").includes(col)) throw new Error("Wechsel-Spalte fehlt: " + col);
  }
});

Deno.test("4a-2: Wechsel-Filter erfasst abgebende und aufnehmende Mannschaft", () => {
  if (transferScopeFilter([A, B]) !== `from_team_id.in.(${A},${B}),to_team_id.in.(${A},${B})`) throw new Error("Filter falsch");
  let rejected = false;
  try { transferScopeFilter([]); } catch { rejected = true; }
  if (!rejected) throw new Error("Leerer Umfang muss abgelehnt werden");
});

Deno.test("4a-2: Umfangsprüfung für Zeiträume und Wechsel", () => {
  const teams = new Set([A]);
  if (!isMembershipScopeValid([{ id: "m1", team_id: A, player_id: P1 }], teams, new Set([P1]))) throw new Error("Gültiger Zeitraum abgelehnt");
  if (isMembershipScopeValid([{ id: "m1", team_id: B, player_id: P1 }], teams, new Set([P1]))) throw new Error("Fremde Mannschaft angenommen");
  if (isMembershipScopeValid([{ id: "m1", team_id: A, player_id: "x" }], teams, new Set([P1]))) throw new Error("Fremder Spieler angenommen");
  if (!isTransferScopeValid([{ id: "t1", from_team_id: A, to_team_id: B }, { id: "t2", from_team_id: null, to_team_id: A }], teams)) throw new Error("Gültiger Wechsel abgelehnt");
  if (isTransferScopeValid([{ id: "t1", from_team_id: B, to_team_id: C }], teams)) throw new Error("Wechsel außerhalb angenommen");
});

Deno.test("4a-2: Wechsel aus mehreren Abfragen werden ohne Doppelte zusammengeführt", () => {
  const rows = mergeTransferRowsById(
    [{ id: "t2", transferred_at: "2026-12-02T10:00:00Z" }],
    [{ id: "t1", transferred_at: "2026-12-01T10:00:00Z" }, { id: "t2", transferred_at: "2026-12-02T10:00:00Z" }],
  );
  if (rows.map(r => r.id).join(",") !== "t1,t2") throw new Error("Zusammenführung falsch");
});

Deno.test("4a-2: Ein so erzeugtes Backup besteht die Prüfung der Vorschau (4a-1)", () => {
  const manifest = {
    format: "KADAssist-Backup-Package",
    format_version: BACKUP_FORMAT_VERSION,
    scope: { type: "team", id: A, team_ids: [A], club_ids: [] },
    categories: ["team_core"],
    snapshot: { format: "KADAssist-Teamdaten-JSON", version: 17, data: {
      positions: [], players: [{ id: P1, team_id: A, name: "Lena", active: false }], player_positions: [], teams: [{ id: A, name: "A" }],
      player_team_memberships: [{ id: "66666666-6666-4666-8666-666666666666", player_id: P1, team_id: A, valid_from: "2026-08-01T10:00:00+00:00", valid_to: "2026-12-01T10:00:00+00:00", start_reason: "initial", end_reason: "transfer_out", created_at: "2026-08-01T10:00:00+00:00", created_by: null }],
      player_team_transfers: [{ id: "77777777-7777-4777-8777-777777777777", batch_id: "88888888-8888-4888-8888-888888888888", club_id: null, kind: "transfer", from_player_id: P1, from_team_id: A, from_team_name: "A", to_player_id: null, to_team_id: B, to_team_name: "B", player_name: "Lena", transferred_at: "2026-12-01T10:00:00+00:00", transferred_by: null, effects: {} }],
    } },
    assets: [],
    completeness: { snapshot: true, files_images_included: false, asset_count: 0, asset_bytes: 0 },
  };
  const v = validatePackageManifest(manifest);
  if (v.backupOnlyTableNames.length !== 2) throw new Error("Wechseldaten nicht erkannt");
});
