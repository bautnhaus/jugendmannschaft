// Restore V2 Schritt 2 (Kaderempfehlung): Anwesenheit und Zu-/Absagen.
// Planer, Tabellenvorschau, Apply-Vertrag (JS-Spiegel der SQL-RPC) und Anzeige-Modell.
import { assert, assertEquals } from "jsr:@std/assert@1";
import { buildRestoreRowPlan } from "./restore-row-plan.js";
import { buildMergePreview } from "./restore-planner.js";
import { validateRestoreApplyPlan } from "./restore-apply-contract.ts";
import { buildRestoreReviewModel, confirmedRowKeys } from "../../../src/backup/restore-review-model.js";

const A = "a9b20000-0000-4000-8000-0000000000a1";
const p1 = "a9b20000-0000-4000-8000-0000000000e1", p2 = "a9b20000-0000-4000-8000-0000000000e2";
const t1 = "a9b20000-0000-4000-8000-000000000101", t2 = "a9b20000-0000-4000-8000-000000000102";
const tGone = "a9b20000-0000-4000-8000-000000000199";
const ts = "2026-11-01T10:00:00Z";
const now = Date.parse("2026-12-08T12:00:00Z");
const player = (id: string, name: string) => ({ id, team_id: A, name, first_name: name, last_name: "", birth_year: 2014, preferred_foot: "left", level: "medium", notes: null, active: true, created_at: ts, updated_at: ts });
const training = (id: string) => ({ id, team_id: A, training_date: "2026-11-20", name: "Training", start_time: "17:30:00", duration_minutes: 90, location: "Platz", status: "done", note: null, series_id: null, overrides: null, season_id: null, created_at: ts, updated_at: ts });

function fixture() {
  const backupData: any = {
    players: [player(p1, "Lena"), player(p2, "Mia")],
    trainings: [training(t1), training(t2)],
    attendance: [
      { training_id: t1, player_id: p1, present: true }, { training_id: t1, player_id: p2, present: false },
      { training_id: t2, player_id: p1, present: true }, { training_id: t2, player_id: p2, present: true },
    ],
    training_responses: [{ training_id: t1, player_id: p1, status: "yes", created_at: "2026-11-18T08:00:00Z" }],
  };
  const targetData: any = {
    players: [player(p1, "Lena"), player(p2, "Mia")],
    trainings: [training(t2)],
    attendance: [{ training_id: t2, player_id: p1, present: false }],
    training_responses: [],
  };
  const tableNames = ["players", "trainings", "attendance", "training_responses"];
  const plan: any = buildRestoreRowPlan({ backupData, targetData, tableNames, targetTeamId: A, now });
  return { backupData, targetData, tableNames, plan };
}
const rowsOf = (plan: any, table: string) => plan.rows.filter((r: any) => r.table === table);

Deno.test("Planer: fehlende Anwesenheit/Zusagen werden ergänzt, abweichender aktueller Wert bleibt", () => {
  const { plan } = fixture();
  const att = rowsOf(plan, "attendance");
  assertEquals(att.filter((r: any) => r.operation === "insert").length, 3);
  const kept = att.find((r: any) => r.operation === "keep");
  assertEquals(kept.reason, "LINK_CURRENT_VALUE_KEPT");
  assertEquals(kept.expectedCurrent, { training_id: t2, player_id: p1, present: false });
  const resp = rowsOf(plan, "training_responses")[0];
  assertEquals(resp.insertData, { training_id: t1, player_id: p1, status: "yes", created_at: "2026-11-18T08:00:00Z" });
  assertEquals(plan.counts, { insert: 5, update: 0, keep: 4, conflict: 0, blocked: 0, review: 5, skip: 0, relink: 0 });
  assertEquals(plan.status, "manual_review");
  // Zuordnungen kommen nach den Kern-Tabellen.
  const lastCore = plan.rows.findLastIndex((r: any) => r.table === "trainings");
  const firstLink = plan.rows.findIndex((r: any) => r.table === "attendance");
  assert(firstLink > lastCore);
});

Deno.test("Planer: Training/Spieler nach dem Restore nicht vorhanden → gesperrt", () => {
  const { backupData, targetData, tableNames } = fixture();
  backupData.attendance.push({ training_id: tGone, player_id: p1, present: true });
  const plan: any = buildRestoreRowPlan({ backupData, targetData, tableNames, targetTeamId: A, now });
  const row = rowsOf(plan, "attendance").find((r: any) => r.identity.training_id === tGone);
  assertEquals([row.operation, row.reason], ["blocked", "LINK_PARENT_NOT_AVAILABLE"]);
  assertEquals(plan.status, "blocked");
});

Deno.test("Planer: ungültige Werte, Zeitstempel und doppelte Schlüssel werden gesperrt", () => {
  const { backupData, targetData, tableNames } = fixture();
  backupData.attendance[0].present = "ja";
  backupData.training_responses[0].status = "maybe";
  backupData.attendance.push({ ...backupData.attendance[1] });
  let plan: any = buildRestoreRowPlan({ backupData, targetData, tableNames, targetTeamId: A, now });
  const reasons = plan.rows.filter((r: any) => r.operation === "blocked").map((r: any) => r.reason).sort();
  assertEquals(reasons, ["BACKUP_IDENTITY_INVALID", "LINK_VALUE_INVALID", "LINK_VALUE_INVALID"]);
  const f = fixture();
  f.backupData.training_responses[0].created_at = "2027-01-01T00:00:00Z";
  plan = buildRestoreRowPlan({ backupData: f.backupData, targetData: f.targetData, tableNames: f.tableNames, targetTeamId: A, now });
  assertEquals(rowsOf(plan, "training_responses")[0].reason, "BACKUP_TIMESTAMP_INVALID");
});

Deno.test("Tabellenvorschau: abweichende Anwesenheit ist kein Konflikt (Beleg bleibt ausstellbar)", () => {
  const { backupData, targetData, tableNames } = fixture();
  const preview: any = buildMergePreview(backupData, targetData, tableNames);
  const att = preview.tables.find((t: any) => t.table === "attendance");
  assertEquals([att.add, att.keep, att.conflict, att.currentKept], [3, 1, 0, 1]);
  assertEquals(preview.conflicts, 0);
});

Deno.test("Apply-Vertrag akzeptiert den Plan mit allen Bestätigungen und lehnt Lücken/Manipulation ab", () => {
  const { plan } = fixture();
  const keys = confirmedRowKeys(plan);
  assert(keys.includes(`attendance:${t1}:${p1}`));
  assert(keys.includes(`training_responses:${t1}:${p1}`));
  const ok = validateRestoreApplyPlan({ plan, targetTeamId: A, confirmedRowKeys: keys });
  assertEquals(ok.ok, true);
  if (ok.ok) assertEquals(ok.writeCount, 5);
  assertEquals(validateRestoreApplyPlan({ plan, targetTeamId: A, confirmedRowKeys: keys.filter((k: string) => !k.startsWith("attendance:")) }).code, "ROW_CONFIRMATION_MISMATCH");
  const forged = structuredClone(plan);
  rowsOf(forged, "attendance").find((r: any) => r.operation === "insert").insertData.team_id = A;
  assertEquals(validateRestoreApplyPlan({ plan: forged, targetTeamId: A, confirmedRowKeys: keys }).code, "INSERT_FIELD_NOT_ALLOWED");
  const upd = structuredClone(plan);
  rowsOf(upd, "attendance").find((r: any) => r.operation === "keep").operation = "update_newer";
  assertEquals(validateRestoreApplyPlan({ plan: upd, targetTeamId: A, confirmedRowKeys: keys }).code, "ROW_OPERATION_NOT_APPLYABLE");
});

Deno.test("Anzeige: Anwesenheit und Zu-/Absagen als eigene Bereiche mit Namen; keine technischen Tabellennamen", () => {
  const { plan, backupData } = fixture();
  plan.rows.push({ table: "matchday_players", identity: null, operation: "blocked", status: "blocked", reason: "TABLE_NOT_IN_CORE_V1_WRITE_SCOPE" });
  plan.rows.push({ table: "training_behavior_events", identity: null, operation: "blocked", status: "blocked", reason: "TABLE_NOT_IN_CORE_V1_WRITE_SCOPE" });
  plan.counts.blocked = 2;
  const preview: any = {
    status: "read_only_ready", complete: true, write_count: 0, restore_plan: plan, tables: [],
    receipt: { preview_id: "7f3c0000-0000-4000-8000-0000000091a2", expires_at: "2026-12-08T12:15:00Z" },
    receipt_binding: { package_fingerprint: "a".repeat(64), preview_fingerprint: "b".repeat(64), target_fingerprint: "c".repeat(64) },
  };
  const m = buildRestoreReviewModel({ preview, manifest: { created_at: ts, snapshot: { data: backupData } }, now });
  assertEquals(m.state, "ready");
  const att = m.areas.find((a: any) => a.table === "attendance");
  assertEquals(att.label, "Anwesenheit");
  assertEquals(att.inserts.length, 3);
  assertEquals(att.inserts.find((e: any) => e.key === `attendance:${t1}:${p1}`).title, "Lena");
  assertEquals(att.inserts.find((e: any) => e.key === `attendance:${t1}:${p1}`).subtitle, "20.11.2026 · anwesend");
  assertEquals(m.areas.find((a: any) => a.table === "training_responses").inserts[0].subtitle, "20.11.2026 · Zusage");
  assertEquals(m.totals.insert, 5);
  assertEquals(m.excludedLabels, ["Nominierungen und Einsätze", "Sterne und Karten", "Bilder und Dateien"]);
  assert(!m.excludedLabels.some((l: string) => l.includes("_")));
});

Deno.test("Anzeige: abweichender heutiger Wert erscheint als „bleibt wie heute“, nicht als „bereits aktuell“", () => {
  const backupData: any = { players: [player(p1, "Lena")], trainings: [training(t2)], attendance: [{ training_id: t2, player_id: p1, present: true }] };
  const targetData: any = { players: [player(p1, "Lena")], trainings: [training(t2)], attendance: [{ training_id: t2, player_id: p1, present: false }] };
  const plan: any = buildRestoreRowPlan({ backupData, targetData, tableNames: ["players", "trainings", "attendance"], targetTeamId: A, now });
  const preview: any = {
    status: "read_only_ready", complete: true, write_count: 0, restore_plan: plan, tables: [],
    receipt: { preview_id: "7f3c0000-0000-4000-8000-0000000091a3", expires_at: "2026-12-08T12:15:00Z" },
    receipt_binding: { package_fingerprint: "a".repeat(64), preview_fingerprint: "b".repeat(64), target_fingerprint: "c".repeat(64) },
  };
  const m: any = buildRestoreReviewModel({ preview, manifest: { created_at: ts, snapshot: { data: backupData } }, now });
  assertEquals(m.state, "nothing_to_do");
  assertEquals(m.totals.currentKept, 1);
  const att = m.areas.find((a: any) => a.table === "attendance");
  assertEquals(att.keepCount, 0);
  assertEquals(att.currentKept.length, 1);
  assert(att.hasDetails);
  assertEquals(att.currentKept[0].title, "Lena");
  assertEquals(att.currentKept[0].changes, [{ field: "present", label: "Anwesend", current: "nicht anwesend", backup: "anwesend" }]);
  assertEquals(m.currentKeptEntries[0].areaLabel, "Anwesenheit");
});
