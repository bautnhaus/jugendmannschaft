// E24 Paket 4a-1: Backups im Format 2 (mit Zugehörigkeitszeiträumen und Wechselprotokoll)
// werden geprüft und gelesen, die beiden Tabellen aber noch nicht wiederhergestellt.
import { CATEGORY_TABLES, validatePackageManifest, SNAPSHOT_VERSION } from "./restore-planner.js";

const TEAM_A = "33333333-3333-4333-8333-333333333333";
const TEAM_B = "44444444-4444-4444-8444-444444444444";
const PLAYER_A = "22222222-2222-4222-8222-222222222222";
const PLAYER_B = "55555555-5555-4555-8555-555555555555";

function manifest(formatVersion: number, extra: Record<string, unknown> = {}) {
  return {
    format: "KADAssist-Backup-Package",
    format_version: formatVersion,
    scope: { type: "team", id: TEAM_A, team_ids: [TEAM_A], club_ids: [] },
    categories: ["team_core"],
    snapshot: {
      format: "KADAssist-Teamdaten-JSON",
      version: SNAPSHOT_VERSION,
      data: {
        positions: [],
        players: [{ id: PLAYER_A, team_id: TEAM_A, name: "Lena", active: false }],
        player_positions: [],
        teams: [{ id: TEAM_A, name: "A" }],
        ...extra,
      },
    },
    assets: [],
    completeness: { asset_count: 0, asset_bytes: 0 },
  };
}
const membership = (over: Record<string, unknown> = {}) => ({
  id: "66666666-6666-4666-8666-666666666666", player_id: PLAYER_A, team_id: TEAM_A,
  valid_from: "2026-08-01T10:00:00+00:00", valid_to: "2026-12-01T10:00:00+00:00",
  start_reason: "initial", end_reason: "transfer_out", created_at: "2026-08-01T10:00:00+00:00", ...over,
});
const transfer = (over: Record<string, unknown> = {}) => ({
  id: "77777777-7777-4777-8777-777777777777", batch_id: "88888888-8888-4888-8888-888888888888", club_id: null,
  kind: "transfer", from_player_id: PLAYER_A, from_team_id: TEAM_A, from_team_name: "A",
  to_player_id: PLAYER_B, to_team_id: TEAM_B, to_team_name: "B", player_name: "Lena",
  transferred_at: "2026-12-01T10:00:00+00:00", transferred_by: null, effects: {}, ...over,
});
function expectFail(m: unknown, code: string) {
  try { validatePackageManifest(m); } catch (e) {
    if (!String((e as Error).message).includes(code)) throw new Error("Falscher Fehler: " + (e as Error).message + " statt " + code);
    return;
  }
  throw new Error("Erwarteter Fehler blieb aus: " + code);
}

Deno.test("4a-1: Format 1 bleibt unverändert gültig", () => {
  const v = validatePackageManifest(manifest(1));
  if (v.formatVersion !== 1 || v.backupOnlyTableNames.length !== 0) throw new Error("Format 1 falsch gelesen");
});

Deno.test("4a-1: Format 2 mit Zeiträumen und Wechseln wird akzeptiert, aber nicht zur Wiederherstellung geplant", () => {
  const v = validatePackageManifest(manifest(2, { player_team_memberships: [membership()], player_team_transfers: [transfer()] }));
  if (v.formatVersion !== 2) throw new Error("Format 2 nicht erkannt");
  if (v.tableNames.includes("player_team_memberships") || v.tableNames.includes("player_team_transfers")) throw new Error("Wechseldaten dürfen noch nicht wiederhergestellt werden");
  if (v.backupOnlyTableNames.join(",") !== "player_team_memberships,player_team_transfers") throw new Error("Wechseldaten nicht als nur gesichert gemeldet");
  if ((CATEGORY_TABLES as Record<string, string[]>).team_core.includes("player_team_transfers")) throw new Error("Preview-Kategorien dürfen die Wechseldaten noch nicht enthalten");
});

Deno.test("4a-1: Format 2 ohne Wechseldaten (leere Mannschaft) ist gültig", () => {
  validatePackageManifest(manifest(2, { player_team_memberships: [], player_team_transfers: [] }));
  validatePackageManifest(manifest(2));
});

Deno.test("4a-1: Wechseldaten in Format 1 werden abgelehnt", () => {
  expectFail(manifest(1, { player_team_transfers: [transfer()] }), "TABLE_NOT_ALLOWED");
});

Deno.test("4a-1: unbekannte Version und fremde Tabellen bleiben abgelehnt", () => {
  expectFail(manifest(3), "FORMAT_UNSUPPORTED");
  expectFail(manifest(2, { player_team_secrets: [] }), "TABLE_NOT_ALLOWED");
  const training = manifest(2, { player_team_transfers: [transfer()] });
  training.categories = ["training"];
  training.snapshot.data = { training_series: [], trainings: [], attendance: [], training_players: [], training_trainers: [], training_responses: [], player_team_transfers: [transfer()] } as any;
  expectFail(training, "TABLE_NOT_ALLOWED");
});

Deno.test("4a-1: Zeiträume werden auf Umfang, Spieler und Zeitspanne geprüft", () => {
  expectFail(manifest(2, { player_team_memberships: [membership({ team_id: TEAM_B })] }), "ROW_OUT_OF_SCOPE");
  expectFail(manifest(2, { player_team_memberships: [membership({ player_id: PLAYER_B })] }), "FOREIGN_KEY_INVALID");
  expectFail(manifest(2, { player_team_memberships: [membership({ valid_to: "2026-07-01T10:00:00+00:00" })] }), "ROW_RANGE_INVALID");
  expectFail(manifest(2, { player_team_memberships: [membership({ end_reason: null })] }), "ROW_RANGE_INVALID");
  expectFail(manifest(2, { player_team_memberships: [membership({ valid_from: null })] }), "ROW_FIELD_MISSING");
  expectFail(manifest(2, { player_team_memberships: [membership(), membership()] }), "ROW_KEY_DUPLICATE");
  validatePackageManifest(manifest(2, { player_team_memberships: [membership({ valid_to: null, end_reason: null })] }));
});

Deno.test("4a-1: Wechsel werden auf Umfang und Pflichtangaben geprüft", () => {
  expectFail(manifest(2, { player_team_transfers: [transfer({ from_team_id: TEAM_B, to_team_id: "99999999-9999-4999-8999-999999999999" })] }), "ROW_OUT_OF_SCOPE");
  expectFail(manifest(2, { player_team_transfers: [transfer({ kind: "loan" })] }), "ROW_VALUE_INVALID");
  expectFail(manifest(2, { player_team_transfers: [transfer({ player_name: "" })] }), "ROW_FIELD_MISSING");
  expectFail(manifest(2, { player_team_transfers: [transfer({ id: null })] }), "ROW_KEY_MISSING");
  // Wechsel in die Mannschaft hinein und gelöschte Mannschaft auf der anderen Seite sind gültig.
  validatePackageManifest(manifest(2, { player_team_transfers: [transfer({ from_team_id: null, to_team_id: TEAM_A, from_player_id: null })] }));
});
