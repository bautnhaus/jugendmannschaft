// E21 / D07 – Paket L3 (Entscheidung T05): Nach Ablauf der Löschfrist gelöschte Einträge kommen mit
// einer Wiederherstellung nicht zurück. Der Filter entfernt sie (und alles, was an ihnen hängt) vor
// der Planung aus dem Backup. Reine Logik, keine Datenbank.
import { assert, assertEquals } from "jsr:@std/assert@1";
import { collectRetentionCandidateIds, filterRetentionDeleted } from "./restore-retention-filter.js";
import { PREVIEW_PARENT_REFS } from "./restore-preview-contract.js";
import { buildRestoreRowPlan } from "./restore-row-plan.js";
import { validateRestoreApplyPlan } from "./restore-apply-contract.ts";
import { buildRestoreReviewModel, confirmedRowKeys } from "../../../src/backup/restore-review-model.js";

const A = "e21c0000-0000-4000-8000-0000000000a1";
const lena = "e21c0000-0000-4000-8000-0000000000e1", mia = "e21c0000-0000-4000-8000-0000000000e2";
const t1 = "e21c0000-0000-4000-8000-000000000101", t2 = "e21c0000-0000-4000-8000-000000000102";
const ev = "e21c0000-0000-4000-8000-000000000201", su = "e21c0000-0000-4000-8000-000000000301";
const ex = "e21c0000-0000-4000-8000-000000000401", au = "e21c0000-0000-4000-8000-000000000501";
const tr = "e21c0000-0000-4000-8000-000000000601";
const ts = "2026-11-01T10:00:00Z";
const now = Date.parse("2026-12-20T12:00:00Z");
const REFS = PREVIEW_PARENT_REFS as any;
const player = (id: string, name: string) => ({ id, team_id: A, name, first_name: name, last_name: "", birth_year: 2014, preferred_foot: "left", level: "medium", notes: null, active: true, created_at: ts, updated_at: ts });
const training = (id: string, date: string) => ({ id, team_id: A, training_date: date, name: "Training", start_time: "17:30:00", duration_minutes: 90, location: "Platz", status: "planned", note: null, series_id: null, overrides: null, season_id: null, created_at: ts, updated_at: ts });

function backup(): any {
  return {
    players: [player(lena, "Lena"), player(mia, "Mia")],
    trainings: [training(t1, "2026-11-10"), training(t2, "2026-11-17")],
    attendance: [
      { training_id: t1, player_id: lena, present: true },
      { training_id: t1, player_id: mia, present: true },
      { training_id: t2, player_id: mia, present: false },
    ],
    training_responses: [{ training_id: t1, player_id: mia, status: "yes", created_at: ts }],
    training_behavior_events: [{ id: ev, team_id: A, player_id: mia, training_id: t1, season_id: null }],
    training_suspensions: [{ id: su, team_id: A, player_id: mia, source_event_id: ev }],
    training_suspension_exceptions: [{ id: ex, team_id: A, suspension_id: su, player_id: mia }],
    training_suspension_audit: [{ id: au, suspension_id: su, exception_id: ex }],
    player_team_transfers: [{ id: tr, from_player_id: null, from_player_id_snapshot: lena, to_player_id_snapshot: null, from_team_id: A }],
  };
}

Deno.test("E21 L3: Kandidaten sind eigene Kennungen und Verweise, ohne Mannschaft und Verein", () => {
  const ids = collectRetentionCandidateIds(backup(), REFS);
  for (const id of [lena, mia, t1, t2, ev, su, ex, au, tr]) assert(ids.includes(id), id);
  assert(!ids.includes(A));
  assertEquals(ids, [...new Set(ids)].sort());
  assertEquals(collectRetentionCandidateIds({ players: [{ id: "kein-uuid" }], kaputt: "x" }, REFS), []);
});

Deno.test("E21 L3: Ohne gelöschte Kennungen bleibt das Backup unverändert", () => {
  const data = backup();
  const result = filterRetentionDeleted(data, [], REFS);
  assertEquals(result.excluded, { total: 0, tables: {} });
  assertEquals(result.data, data);
});

Deno.test("E21 L3: Gelöschtes Training nimmt Anwesenheiten, Zu-/Absagen und Ereignis samt Kette mit", () => {
  const result = filterRetentionDeleted(backup(), [{ table_name: "trainings", record_id: t1 }], REFS);
  const d: any = result.data;
  assertEquals(d.trainings.map((t: any) => t.id), [t2]);
  assertEquals(d.attendance, [{ training_id: t2, player_id: mia, present: false }]);
  assertEquals(d.training_responses, []);
  // Ereignis hängt am Training → Sperre → Ausnahme → Protokoll (mehrere Stufen).
  assertEquals([d.training_behavior_events, d.training_suspensions, d.training_suspension_exceptions, d.training_suspension_audit], [[], [], [], []]);
  assertEquals(d.players.length, 2);
  assertEquals(result.excluded.total, 1 + 2 + 1 + 1 + 1 + 1 + 1);
  assertEquals(result.excluded.tables.attendance, 2);
});

Deno.test("E21 L3: Gelöschter Spieler nimmt seine Einträge und seinen Wechsel (Kopie der Kennung) mit", () => {
  const result = filterRetentionDeleted(backup(), [{ table_name: "players", record_id: lena.toUpperCase() }], REFS);
  const d: any = result.data;
  assertEquals(d.players.map((p: any) => p.id), [mia]);
  assertEquals(d.attendance.length, 2);
  assertEquals(d.player_team_transfers, []);
  assertEquals(result.excluded.tables, { players: 1, attendance: 1, player_team_transfers: 1 });
});

Deno.test("E21 L3: Kennung aus anderer Tabelle trifft nicht (Tabelle zählt mit)", () => {
  const result = filterRetentionDeleted(backup(), [{ table_name: "matchdays", record_id: t1 }], REFS);
  assertEquals(result.excluded.total, 0);
});

Deno.test("E21 L3: Plan ohne gelöschtes Training ist gültig, Vorschau nennt die Anzahl", () => {
  const targetData: any = { players: [player(lena, "Lena"), player(mia, "Mia")], trainings: [], attendance: [], training_responses: [], player_team_memberships: [] };
  const tableNames = ["players", "trainings", "attendance", "training_responses"];
  const filtered = filterRetentionDeleted(backup(), [{ table_name: "trainings", record_id: t1 }], REFS);
  const plan: any = buildRestoreRowPlan({ backupData: filtered.data, targetData, tableNames, targetTeamId: A, now });
  // Das gelöschte Training und seine Einträge tauchen im Plan nicht auf.
  assert(!plan.rows.some((r: any) => r.identity?.id === t1 || r.identity?.training_id === t1));
  assert(plan.rows.some((r: any) => r.table === "trainings" && r.identity?.id === t2 && r.operation === "insert"));
  const contract: any = validateRestoreApplyPlan({ plan, targetTeamId: A, confirmedRowKeys: confirmedRowKeys(plan) });
  assert(contract.ok, JSON.stringify(contract));
  const model: any = buildRestoreReviewModel({ preview: { restore_plan: plan, retention_excluded: filtered.excluded }, manifest: { snapshot: { data: filtered.data } }, now });
  assertEquals(model.retentionExcluded, 8); // Training, 2 Anwesenheiten, Zusage, Ereignis, Sperre, Ausnahme, Protokoll
  const none: any = buildRestoreReviewModel({ preview: { restore_plan: plan }, manifest: { snapshot: { data: filtered.data } }, now });
  assertEquals(none.retentionExcluded, 0);
  const forged: any = buildRestoreReviewModel({ preview: { restore_plan: plan, retention_excluded: { total: "-3" } }, manifest: {}, now });
  assertEquals(forged.retentionExcluded, 0);
});
