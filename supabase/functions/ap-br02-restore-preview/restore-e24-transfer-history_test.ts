// E24 Paket 4b-2: Wiederherstellung übernimmt Wechselprotokoll (W1) und Zeiträume (W2),
// legt einen gewechselten Spieler nie aktiv in der alten Mannschaft an (W3), überspringt seine
// Einträge nach dem Wechsel (W4) und weist bei alten Backups auf fehlende Wechsel hin (W5).
import { assert, assertEquals } from "jsr:@std/assert@1";
import { buildRestoreRowPlan } from "./restore-row-plan.js";
import { validateRestoreApplyPlan } from "./restore-apply-contract.ts";
import { buildRestoreReviewModel, confirmedRowKeys } from "../../../src/backup/restore-review-model.js";

const A = "e24c0000-0000-4000-8000-0000000000a1", B = "e24c0000-0000-4000-8000-0000000000b1";
const lenaA = "e24c0000-0000-4000-8000-0000000000e1", lenaB = "e24c0000-0000-4000-8000-0000000000e2";
const mia = "e24c0000-0000-4000-8000-0000000000e3";
const t1 = "e24c0000-0000-4000-8000-000000000701", t2 = "e24c0000-0000-4000-8000-000000000702";
const tBefore = "e24c0000-0000-4000-8000-000000000101", tAfter = "e24c0000-0000-4000-8000-000000000102";
const created = "2026-01-01T10:00:00Z";
const transferAt = "2026-06-01T10:00:00Z";
const now = Date.parse("2026-12-14T12:00:00Z");
const player = (id: string, name: string, active = true) => ({ id, team_id: A, name, first_name: name, last_name: "", birth_year: 2014, preferred_foot: "left", level: "medium", notes: null, active, created_at: created, updated_at: created });
const training = (id: string, date: string) => ({ id, team_id: A, training_date: date, name: "Training", start_time: "17:30:00", duration_minutes: 90, location: "Platz", status: "planned", note: null, series_id: null, overrides: null, season_id: null, created_at: created, updated_at: created });
const transfer = (id: string, over: Record<string, unknown> = {}) => ({
  id, batch_id: "e24c0000-0000-4000-8000-0000000007b1", club_id: "e24c0000-0000-4000-8000-00000000c001", kind: "transfer",
  from_player_id: lenaA, from_team_id: A, from_team_name: "A-Jugend", to_player_id: lenaB, to_team_id: B, to_team_name: "B-Jugend",
  player_name: "Lena Test", transferred_at: transferAt, transferred_by: null, effects: {}, ...over,
});
// Datenbank nach dem Löschen des A-Eintrags: Verweis leer, Kopie der Spieler-ID vorhanden.
const dbTransfer = () => ({ id: t1, kind: "transfer", from_player_id: null, from_team_id: A, to_player_id: lenaB, to_team_id: B,
  transferred_at: transferAt, from_player_id_snapshot: lenaA, to_player_id_snapshot: lenaB });

/** A-Backup von vor dem Wechsel; Lenas A-Eintrag fehlt heute in der Datenbank. */
function fixture({ withTransferInDb = true } = {}) {
  const backupData: any = {
    players: [player(lenaA, "Lena"), player(mia, "Mia")],
    trainings: [training(tBefore, "2026-05-20"), training(tAfter, "2026-06-10")],
    attendance: [
      { training_id: tBefore, player_id: lenaA, present: true },
      { training_id: tAfter, player_id: lenaA, present: true },
    ],
  };
  const targetData: any = {
    players: [player(mia, "Mia")],
    trainings: [training(tBefore, "2026-05-20"), training(tAfter, "2026-06-10")],
    attendance: [],
    player_team_memberships: [{ id: "m-mia", player_id: mia, team_id: A, valid_from: created, valid_to: null, start_reason: "initial", end_reason: null }],
    player_team_transfers: withTransferInDb ? [dbTransfer()] : [],
  };
  return { backupData, targetData, tableNames: ["players", "trainings", "attendance"] };
}
const find = (plan: any, table: string, pred: (r: any) => boolean = () => true) => plan.rows.find((r: any) => r.table === table && pred(r));

Deno.test("E24 4b-2 W3: gelöschter A-Eintrag wird über die Kopie der Spieler-ID inaktiv mit geschlossenem Zeitraum ergänzt", () => {
  const { backupData, targetData, tableNames } = fixture();
  const plan: any = buildRestoreRowPlan({ backupData, targetData, tableNames, targetTeamId: A, now, packageVersion: 1 });
  const lena = find(plan, "players", r => r.identity.id === lenaA);
  assertEquals(lena.operation, "insert");
  assertEquals(lena.insertData.active, false);
  assertEquals(lena.notices, ["PLAYER_RESTORED_INACTIVE_AFTER_TRANSFER"]);
  const ms = find(plan, "player_team_memberships");
  assertEquals(ms.operation, "replace_initial");
  assertEquals(ms.status, "ready");
  assertEquals(ms.memberships, [{ team_id: A, valid_from: created, valid_to: transferAt, start_reason: "initial", end_reason: "transfer_out" }]);
  // Mia (vorhanden, ohne Wechsel) bleibt unverändert, kein Zeitraum-Eintrag.
  assertEquals(plan.rows.filter((r: any) => r.table === "player_team_memberships").length, 1);
  // W5: altes Backup bei einer Mannschaft mit Wechseln.
  assertEquals(plan.notices, ["BACKUP_WITHOUT_TRANSFERS"]);
});

Deno.test("E24 4b-2 W4: Einträge des ergänzten Spielers nach dem Wechsel werden übersprungen, davor ergänzt", () => {
  const { backupData, targetData, tableNames } = fixture();
  const plan: any = buildRestoreRowPlan({ backupData, targetData, tableNames, targetTeamId: A, now });
  const after = find(plan, "attendance", r => r.identity.training_id === tAfter);
  const before = find(plan, "attendance", r => r.identity.training_id === tBefore);
  assertEquals([after.operation, after.reason], ["skip", "PLAYER_TRANSFERRED_OUT"]);
  assertEquals(before.operation, "insert");
});

Deno.test("E24 4b-2: ohne Wechsel bleibt alles wie bisher (kein Zeitraum-Eintrag, aktiv, kein Hinweis)", () => {
  const { backupData, targetData, tableNames } = fixture({ withTransferInDb: false });
  const plan: any = buildRestoreRowPlan({ backupData, targetData, tableNames, targetTeamId: A, now });
  assertEquals(find(plan, "players", r => r.identity.id === lenaA).insertData.active, true);
  assertEquals(find(plan, "player_team_memberships"), undefined);
  assertEquals(plan.notices, undefined);
  assertEquals(find(plan, "attendance", r => r.identity.training_id === tAfter).operation, "insert");
});

Deno.test("E24 4b-2 W3: letzter Vorgang ist eine Rückkehr nach A – keine Änderung", () => {
  const { backupData, targetData, tableNames } = fixture();
  targetData.player_team_transfers.push({ id: t2, kind: "return", from_player_id: lenaB, from_team_id: B, to_player_id: null, to_team_id: A,
    transferred_at: "2026-09-01T10:00:00Z", from_player_id_snapshot: lenaB, to_player_id_snapshot: lenaA });
  const plan: any = buildRestoreRowPlan({ backupData, targetData, tableNames, targetTeamId: A, now });
  assertEquals(find(plan, "players", r => r.identity.id === lenaA).insertData.active, true);
  assertEquals(find(plan, "player_team_memberships"), undefined);
});

Deno.test("E24 4b-2 W1/W2: Format 2 – Wechsel ergänzen bzw. behalten, Zeiträume aus dem Backup", () => {
  const { backupData, targetData, tableNames } = fixture({ withTransferInDb: false });
  backupData.players[0] = player(lenaA, "Lena", false);
  backupData.player_team_memberships = [
    { id: "e24c0000-0000-4000-8000-0000000005a1", player_id: lenaA, team_id: A, valid_from: created, valid_to: transferAt, start_reason: "initial", end_reason: "transfer_out", created_at: created, created_by: null },
    { id: "e24c0000-0000-4000-8000-0000000005a2", player_id: mia, team_id: A, valid_from: created, valid_to: null, start_reason: "initial", end_reason: null, created_at: created, created_by: null },
  ];
  backupData.player_team_transfers = [transfer(t1), transfer(t2, { from_team_id: B, to_team_id: "e24c0000-0000-4000-8000-0000000000d1", from_player_id: lenaB, to_player_id: null })];
  const plan: any = buildRestoreRowPlan({ backupData, targetData, tableNames, targetTeamId: A, now, packageVersion: 2 });
  const tr = find(plan, "player_team_transfers");
  assertEquals([tr.operation, tr.status, tr.reason], ["insert", "manual_review", "MISSING_TRANSFER"]);
  assertEquals(tr.insertData.from_player_id_snapshot, lenaA);
  assertEquals(tr.insertData.to_player_id_snapshot, lenaB);
  // Wechsel ohne Bezug zu A wird nicht geplant.
  assertEquals(plan.rows.filter((r: any) => r.table === "player_team_transfers").length, 1);
  const ms = find(plan, "player_team_memberships");
  assertEquals(ms.memberships, [{ id: "e24c0000-0000-4000-8000-0000000005a1", team_id: A, valid_from: created, valid_to: transferAt, start_reason: "initial", end_reason: "transfer_out", created_at: created }]);
  assertEquals(find(plan, "players", r => r.identity.id === lenaA).notices, undefined);
  assertEquals(plan.notices, undefined);
  assert(confirmedRowKeys(plan).includes("player_team_transfers:" + t1));
  // Vorhandener Wechsel bleibt unverändert.
  targetData.player_team_transfers = [dbTransfer()];
  const again: any = buildRestoreRowPlan({ backupData, targetData, tableNames, targetTeamId: A, now, packageVersion: 2 });
  assertEquals(find(again, "player_team_transfers").operation, "keep");
});

Deno.test("E24 4b-2: widersprüchliche Zeiträume im Backup sperren die Wiederherstellung", () => {
  const { backupData, targetData, tableNames } = fixture({ withTransferInDb: false });
  backupData.player_team_memberships = [
    { id: "x1", player_id: lenaA, team_id: A, valid_from: created, valid_to: transferAt, start_reason: "initial", end_reason: "transfer_out" },
    { id: "x2", player_id: lenaA, team_id: A, valid_from: "2026-05-01T10:00:00Z", valid_to: null, start_reason: "return", end_reason: null },
  ];
  const plan: any = buildRestoreRowPlan({ backupData, targetData, tableNames, targetTeamId: A, now, packageVersion: 2 });
  assertEquals(find(plan, "player_team_memberships").reason, "MEMBERSHIP_HISTORY_INVALID");
  assertEquals(plan.status, "blocked");
});

Deno.test("E24 4b-2: Prüfregeln (Spiegel der Datenbank) nehmen den Plan an, Wechsel nur bei Format 2", () => {
  const { backupData, targetData, tableNames } = fixture();
  backupData.player_team_transfers = [transfer("e24c0000-0000-4000-8000-000000000709")];
  const plan: any = buildRestoreRowPlan({ backupData, targetData, tableNames, targetTeamId: A, now, packageVersion: 2 });
  const keys = confirmedRowKeys(plan);
  assertEquals(validateRestoreApplyPlan({ plan, targetTeamId: A, confirmedRowKeys: keys, packageVersion: 2 }).ok, true);
  assertEquals(validateRestoreApplyPlan({ plan, targetTeamId: A, confirmedRowKeys: keys, packageVersion: 1 }).code, "TABLE_OUTSIDE_V1_WRITE_SCOPE");
  // Zeiträume nur für einen Spieler, der eingefügt wird.
  const forged = { ...plan, rows: plan.rows.map((r: any) => r.table === "player_team_memberships" ? { ...r, identity: { player_id: mia } } : r) };
  assertEquals(validateRestoreApplyPlan({ plan: forged, targetTeamId: A, confirmedRowKeys: keys, packageVersion: 2 }).code, "MEMBERSHIP_PLAYER_NOT_INSERTED");
});

Deno.test("E24 4b-2: Anzeige – Hinweise zu Wechseln, Wechsel als eigener Bereich, Zeiträume nicht als „nicht wiederhergestellt“", () => {
  const { backupData, targetData, tableNames } = fixture();
  const restorePlan: any = buildRestoreRowPlan({ backupData, targetData, tableNames, targetTeamId: A, now });
  const model: any = buildRestoreReviewModel({ preview: { restore_plan: restorePlan, tables: [] }, manifest: { snapshot: { data: backupData } } });
  const texts = model.transferNotices.map((n: any) => n.text);
  assert(texts.includes("Dieses Backup enthält noch keine Wechsel. Die aktuelle Mannschaftszugehörigkeit bleibt unverändert."));
  assert(texts.some((t: string) => t.startsWith("Wird inaktiv ergänzt")));
  assertEquals(model.notices, []);
  assert(!model.excludedLabels.includes("Mannschaftszeiträume"));

  const f2 = fixture({ withTransferInDb: false });
  f2.backupData.player_team_transfers = [transfer(t1)];
  const plan2: any = buildRestoreRowPlan({ ...f2, targetTeamId: A, now, packageVersion: 2 });
  const model2: any = buildRestoreReviewModel({ preview: { restore_plan: plan2, tables: [] }, manifest: { snapshot: { data: f2.backupData } } });
  const area = model2.areas.find((a: any) => a.table === "player_team_transfers");
  assertEquals(area.label, "Mannschaftswechsel");
  assertEquals(area.inserts[0].title, "Lena Test");
  assertEquals(area.inserts[0].subtitle, "Wechsel von A-Jugend nach B-Jugend · 01.06.2026");
});
