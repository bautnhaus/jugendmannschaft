// E24 Paket 4b-1: Anwesenheit und Zu-/Absagen nach einem Mannschaftswechsel werden übersprungen
// (Entscheidung P4-F1), statt dass die Datenbank (e24_guard_write_after_transfer) die ganze
// Wiederherstellung abbricht.
import { assert, assertEquals } from "jsr:@std/assert@1";
import { buildRestoreRowPlan, e24EventAtMs, transferredOutBefore } from "./restore-row-plan.js";
import { validateRestoreApplyPlan } from "./restore-apply-contract.ts";
import { buildRestoreReviewModel, confirmedRowKeys } from "../../../src/backup/restore-review-model.js";

const A = "e24b0000-0000-4000-8000-0000000000a1", B = "e24b0000-0000-4000-8000-0000000000b1";
const lena = "e24b0000-0000-4000-8000-0000000000e1", mia = "e24b0000-0000-4000-8000-0000000000e2";
const tBefore = "e24b0000-0000-4000-8000-000000000101", tAfter = "e24b0000-0000-4000-8000-000000000102";
const ts = "2026-11-01T10:00:00Z";
const now = Date.parse("2026-12-14T12:00:00Z");
// Wechsel von Lena am 05.12.2026 um 12:00 Uhr (UTC 11:00).
const transferAt = "2026-12-05T11:00:00Z";
const player = (id: string, name: string, active = true) => ({ id, team_id: A, name, first_name: name, last_name: "", birth_year: 2014, preferred_foot: "left", level: "medium", notes: null, active, created_at: ts, updated_at: ts });
const training = (id: string, date: string, time: string | null = "17:30:00") => ({ id, team_id: A, training_date: date, name: "Training", start_time: time, duration_minutes: 90, location: "Platz", status: "planned", note: null, series_id: null, overrides: null, season_id: null, created_at: ts, updated_at: ts });
const lenaPeriods = () => [
  { id: "m1", player_id: lena, team_id: A, valid_from: ts, valid_to: transferAt, start_reason: "initial", end_reason: "transfer_out" },
  { id: "m2", player_id: mia, team_id: A, valid_from: ts, valid_to: null, start_reason: "initial", end_reason: null },
];

function fixture(memberships = lenaPeriods()) {
  const backupData: any = {
    players: [player(lena, "Lena"), player(mia, "Mia")],
    trainings: [training(tBefore, "2026-12-01"), training(tAfter, "2026-12-10")],
    attendance: [
      { training_id: tBefore, player_id: lena, present: true },
      { training_id: tAfter, player_id: lena, present: true },
      { training_id: tAfter, player_id: mia, present: true },
    ],
    training_responses: [
      { training_id: tAfter, player_id: lena, status: "yes", created_at: "2026-12-01T08:00:00Z" },
      { training_id: tBefore, player_id: lena, status: "yes", created_at: "2026-11-28T08:00:00Z" },
    ],
  };
  const targetData: any = {
    players: [player(lena, "Lena", false), player(mia, "Mia")],
    trainings: [training(tBefore, "2026-12-01"), training(tAfter, "2026-12-10")],
    attendance: [], training_responses: [],
    player_team_memberships: memberships,
  };
  const tableNames = ["players", "trainings", "attendance", "training_responses"];
  return { backupData, targetData, tableNames };
}
const row = (plan: any, table: string, training: string, player: string) =>
  plan.rows.find((r: any) => r.table === table && r.identity?.training_id === training && r.identity?.player_id === player);

Deno.test("E24 4b-1: Zeitpunkt wie e24_event_at (Europe/Berlin, Sommer- und Winterzeit, ohne Uhrzeit 00:00)", () => {
  assertEquals(new Date(e24EventAtMs("2026-07-01", "18:00:00")!).toISOString(), "2026-07-01T16:00:00.000Z");
  assertEquals(new Date(e24EventAtMs("2026-12-01", "18:00")!).toISOString(), "2026-12-01T17:00:00.000Z");
  assertEquals(new Date(e24EventAtMs("2026-12-01", null)!).toISOString(), "2026-11-30T23:00:00.000Z");
  assertEquals(new Date(e24EventAtMs("2026-03-29", "03:30:00")!).toISOString(), "2026-03-29T01:30:00.000Z");
  assertEquals(e24EventAtMs("kaputt", "18:00"), null);
});

Deno.test("E24 4b-1: Einträge nach dem Wechsel werden übersprungen, davor ergänzt", () => {
  const { backupData, targetData, tableNames } = fixture();
  const plan: any = buildRestoreRowPlan({ backupData, targetData, tableNames, targetTeamId: A, now });
  const after = row(plan, "attendance", tAfter, lena);
  assertEquals([after.operation, after.status, after.reason], ["skip", "ready", "PLAYER_TRANSFERRED_OUT"]);
  assert(!("insertData" in after));
  assertEquals(row(plan, "training_responses", tAfter, lena).reason, "PLAYER_TRANSFERRED_OUT");
  assertEquals(row(plan, "attendance", tBefore, lena).operation, "insert");
  assertEquals(row(plan, "training_responses", tBefore, lena).operation, "insert");
  assertEquals(row(plan, "attendance", tAfter, mia).operation, "insert");
  assertEquals(plan.counts.skip, 2);
  // Der JS-Spiegel der Apply-RPC nimmt den neuen Grund an.
  const contract: any = validateRestoreApplyPlan({ plan, targetTeamId: A, confirmedRowKeys: confirmedRowKeys(plan) });
  assert(contract.ok, JSON.stringify(contract));
  // Übersprungene Zeilen brauchen keine Bestätigung und dürfen keine Einfügedaten tragen.
  assert(!confirmedRowKeys(plan).includes(`attendance:${tAfter}:${lena}`));
  const forged = structuredClone(plan);
  row(forged, "attendance", tAfter, lena).insertData = { training_id: tAfter, player_id: lena, present: true };
  assertEquals(validateRestoreApplyPlan({ plan: forged, targetTeamId: A, confirmedRowKeys: confirmedRowKeys(plan) }).code, "ROW_OPERATION_NOT_APPLYABLE");
  const wrongReason = structuredClone(plan);
  row(wrongReason, "attendance", tAfter, lena).reason = "MATCHDAY_PLAYER_INACTIVE";
  assertEquals(validateRestoreApplyPlan({ plan: wrongReason, targetTeamId: A, confirmedRowKeys: confirmedRowKeys(plan) }).code, "ROW_OPERATION_NOT_APPLYABLE");
});

Deno.test("E24 4b-1: Rückkehr in die Mannschaft deckt den Termin ab → kein Überspringen", () => {
  const periods = [...lenaPeriods(), { id: "m3", player_id: lena, team_id: A, valid_from: "2026-12-08T09:00:00Z", valid_to: null, start_reason: "return", end_reason: null }];
  const { backupData, targetData, tableNames } = fixture(periods);
  const plan: any = buildRestoreRowPlan({ backupData, targetData, tableNames, targetTeamId: A, now });
  assertEquals(row(plan, "attendance", tAfter, lena).operation, "insert");
  assertEquals(plan.counts.skip, 0);
});

Deno.test("E24 4b-1: Wechsel aus einer anderen Mannschaft oder ohne Zeiträume ändert nichts", () => {
  const other = [{ id: "x", player_id: lena, team_id: B, valid_from: ts, valid_to: transferAt, start_reason: "initial", end_reason: "transfer_out" }];
  for (const memberships of [other, [], null]) {
    const { backupData, targetData, tableNames } = fixture(memberships as any);
    const plan: any = buildRestoreRowPlan({ backupData, targetData, tableNames, targetTeamId: A, now });
    assertEquals(plan.counts.skip, 0);
  }
});

Deno.test("E24 4b-1: Termin genau zum Wechselzeitpunkt zählt als „nach dem Wechsel“ (wie die Datenbank)", () => {
  const at = Date.parse(transferAt);
  assert(transferredOutBefore(lenaPeriods(), A, lena, at));
  assert(!transferredOutBefore(lenaPeriods(), A, lena, at - 1));
  assert(!transferredOutBefore(lenaPeriods(), A, lena, null));
});

Deno.test("E24 4b-1: Neuere Trainingsdaten aus dem Backup („neuer gewinnt“) bestimmen den Termin", () => {
  const { backupData, targetData, tableNames } = fixture();
  // Aktuell liegt das Training nach dem Wechsel, das neuere Backup verschiebt es davor.
  backupData.trainings[1] = { ...training(tAfter, "2026-12-02"), updated_at: "2026-11-30T10:00:00Z" };
  const plan: any = buildRestoreRowPlan({ backupData, targetData, tableNames, targetTeamId: A, now });
  const update = plan.rows.find((r: any) => r.table === "trainings" && r.operation === "update_newer");
  assert(update, "Training wird aktualisiert");
  assertEquals(row(plan, "attendance", tAfter, lena).operation, "insert");
});

Deno.test("E24 4b-1: Anzeige nennt den Grund verständlich", () => {
  const { backupData, targetData, tableNames } = fixture();
  const plan: any = buildRestoreRowPlan({ backupData, targetData, tableNames, targetTeamId: A, now });
  const preview: any = {
    status: "read_only_ready", complete: true, write_count: 0, restore_plan: plan, tables: [],
    receipt: { preview_id: "7f3c0000-0000-4000-8000-0000000091a2", expires_at: "2026-12-14T12:15:00Z" },
    receipt_binding: { package_fingerprint: "a".repeat(64), preview_fingerprint: "b".repeat(64), target_fingerprint: "c".repeat(64) },
  };
  const model: any = buildRestoreReviewModel({ preview, manifest: { created_at: ts, snapshot: { data: backupData } }, now });
  assert(JSON.stringify(model).includes("Spieler hat vor diesem Termin die Mannschaft gewechselt"));
});
