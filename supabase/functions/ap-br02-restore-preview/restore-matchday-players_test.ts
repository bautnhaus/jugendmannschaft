// Restore V2 Schritt 4 (Kaderempfehlung): Nominierungen und Einsätze (matchday_players).
// Entscheidungen des Nutzers 08.12.2026: inaktive/gesperrte Spieler weglassen (mit Hinweis),
// automatische Folgen (Vormerkung erledigt, Rücksetzung storniert) zulassen und vorher anzeigen.
import { assert, assertEquals } from "jsr:@std/assert@1";
import { buildRestoreRowPlan, LINK_EXTRA_TARGET_TABLES } from "./restore-row-plan.js";
import { buildMergePreview } from "./restore-planner.js";
import { resolvePreviewReadClosure, PREVIEW_PARENT_REFS } from "./restore-preview-contract.js";
import { validateRestoreApplyPlan } from "./restore-apply-contract.ts";
import { buildRestoreReviewModel, confirmedRowKeys } from "../../../src/backup/restore-review-model.js";

const A = "a9b20000-0000-4000-8000-0000000000a1";
const p1 = "a9b20000-0000-4000-8000-0000000000e1", p2 = "a9b20000-0000-4000-8000-0000000000e2", p3 = "a9b20000-0000-4000-8000-0000000000e3";
const m1 = "a9b20000-0000-4000-8000-000000000201", m2 = "a9b20000-0000-4000-8000-000000000202";
const sus = "a9b20000-0000-4000-8000-000000000301", rem = "a9b20000-0000-4000-8000-000000000401", rst = "a9b20000-0000-4000-8000-000000000501";
const ts = "2026-11-01T10:00:00Z";
const now = Date.parse("2026-12-08T12:00:00Z");
const player = (id: string, name: string, active = true) => ({ id, team_id: A, name, first_name: name, last_name: "", birth_year: 2014, preferred_foot: "left", level: "medium", notes: null, active, created_at: ts, updated_at: ts });
const matchday = (id: string, date: string, opponent: string) => ({ id, team_id: A, match_date: date, name: "Spiel", opponent, location: "Platz", notes: null, kickoff_time: "10:00:00", duration_minutes: 60, game_type: "league", status: "done", season_id: null, created_at: ts, updated_at: ts });
const mp = (m: string, p: string, extra: Record<string, unknown> = {}) => ({ matchday_id: m, player_id: p, available: true, team_number: 1, goalkeeper: false, played: true, ...extra });

function fixture(targetExtra: Record<string, unknown> = {}) {
  const backupData: any = {
    players: [player(p1, "Lena"), player(p2, "Mia"), player(p3, "Ida", false)],
    matchdays: [matchday(m1, "2026-11-22", "FC Nord"), matchday(m2, "2026-11-29", "SV Süd")],
    matchday_players: [mp(m1, p1), mp(m1, p2, { goalkeeper: true }), mp(m1, p3), mp(m2, p1), mp(m2, p2)],
  };
  const targetData: any = {
    players: [player(p1, "Lena"), player(p2, "Mia"), player(p3, "Ida", false)],
    matchdays: [matchday(m2, "2026-11-29", "SV Süd")],
    matchday_players: [mp(m2, p1, { played: false })],
    training_suspensions: [{ id: sus, team_id: A, player_id: p2, status: "open", intended_matchday_id: m2 }],
    training_suspension_exceptions: [],
    matchday_nomination_reminders: [{ id: rem, team_id: A, player_id: p1, status: "pending", created_at: "2026-11-16T10:00:00Z", source_matchday_date_snapshot: "2026-11-15", source_matchday_opponent_snapshot: "Altgegner" }],
    matchday_early_suspension_resets: [{ id: rst, team_id: A, player_id: p2, matchday_id: m1, status: "pending" }],
    ...targetExtra,
  };
  const tableNames = ["players", "matchdays", "matchday_players"];
  const plan: any = buildRestoreRowPlan({ backupData, targetData, tableNames, targetTeamId: A, now });
  return { backupData, targetData, tableNames, plan };
}
const nominations = (plan: any) => plan.rows.filter((r: any) => r.table === "matchday_players");

Deno.test("Planer: ergänzen, aktuellen Wert behalten, inaktiv/gesperrt weglassen", () => {
  const { plan } = fixture();
  assertEquals(nominations(plan).map((r: any) => [r.identity.matchday_id.slice(-3), r.identity.player_id.slice(-2), r.operation, r.reason]), [
    ["201", "e1", "insert", "MISSING_ALLOWED_ROW"],
    ["201", "e2", "insert", "MISSING_ALLOWED_ROW"],
    ["201", "e3", "skip", "MATCHDAY_PLAYER_INACTIVE"],
    ["202", "e1", "keep", "LINK_CURRENT_VALUE_KEPT"],
    ["202", "e2", "skip", "MATCHDAY_PLAYER_SUSPENDED"],
  ]);
  assertEquals(plan.counts, { insert: 3, update: 0, keep: 5, conflict: 0, blocked: 0, review: 3, skip: 2, relink: 0 });
  assertEquals(plan.status, "manual_review");
  const kept = nominations(plan).find((r: any) => r.operation === "keep");
  assertEquals(kept.expectedCurrent, { matchday_id: m2, player_id: p1, available: true, team_number: 1, goalkeeper: false, played: false });
  assertEquals(nominations(plan)[1].insertData, { matchday_id: m1, player_id: p2, available: true, team_number: 1, goalkeeper: true, played: true });
});

Deno.test("Planer: Ausnahme von der Sperre erlaubt die Nominierung; widerrufene nicht", () => {
  const ok = fixture({ training_suspension_exceptions: [{ id: "x", suspension_id: sus, matchday_id: m2, revoked_at: null }] }).plan;
  assertEquals(nominations(ok)[4].operation, "insert");
  const revoked = fixture({ training_suspension_exceptions: [{ id: "x", suspension_id: sus, matchday_id: m2, revoked_at: ts }] }).plan;
  assertEquals(nominations(revoked)[4].reason, "MATCHDAY_PLAYER_SUSPENDED");
});

Deno.test("Planer: Folgen wie die Datenbank-Trigger (Vormerkung erledigt, Rücksetzung storniert)", () => {
  const { plan } = fixture();
  const [n1, n2] = nominations(plan);
  assertEquals(n1.sideEffects, [{ type: "reminder_fulfilled", id: rem, source_matchday_date: "2026-11-15", source_matchday_opponent: "Altgegner" }]);
  assertEquals(n2.sideEffects, [{ type: "early_reset_cancelled", id: rst }]);
  // Vormerkung nur für spätere Spieltage; bereits erledigte oder fremde nicht.
  const later = fixture({ matchday_nomination_reminders: [{ id: rem, team_id: A, player_id: p1, status: "pending", created_at: ts, source_matchday_date_snapshot: "2026-11-25" }] }).plan;
  assertEquals(nominations(later)[0].sideEffects, undefined);
  const done = fixture({ matchday_nomination_reminders: [{ id: rem, team_id: A, player_id: p1, status: "fulfilled", created_at: ts, source_matchday_date_snapshot: "2026-11-15" }] }).plan;
  assertEquals(nominations(done)[0].sideEffects, undefined);
});

Deno.test("Planer: ungültige Werte und fehlende Eltern werden gesperrt", () => {
  const { backupData, targetData, tableNames } = fixture();
  backupData.matchday_players = [mp(m1, p1, { team_number: 5 }), mp("a9b20000-0000-4000-8000-000000000299", p1), { matchday_id: m2, player_id: p2, available: true, goalkeeper: false }];
  const plan: any = buildRestoreRowPlan({ backupData, targetData, tableNames, targetTeamId: A, now });
  assertEquals(nominations(plan).map((r: any) => r.reason), ["LINK_VALUE_INVALID", "LINK_PARENT_NOT_AVAILABLE", "LINK_VALUE_INVALID"]);
});

Deno.test("Tabellenvorschau: abweichende Nominierung ist kein Konflikt", () => {
  const { backupData, targetData, tableNames } = fixture();
  const preview: any = buildMergePreview(backupData, targetData, tableNames);
  const table = preview.tables.find((t: any) => t.table === "matchday_players");
  assertEquals(table.conflict, 0);
  assertEquals(table.currentKept, 1);
  assertEquals(preview.conflicts, 0);
});

Deno.test("Vorschau liest Sperren, Ausnahmen, Vormerkungen und Rücksetzungen samt Eltern", () => {
  const extra = (LINK_EXTRA_TARGET_TABLES as Record<string, string[]>).matchday_players;
  const required = resolvePreviewReadClosure(["matchday_players", ...extra], PREVIEW_PARENT_REFS);
  for (const t of ["training_suspensions", "training_suspension_exceptions", "matchday_nomination_reminders", "matchday_early_suspension_resets", "training_behavior_events", "players", "matchdays"]) assert(required.has(t), t);
});

Deno.test("Apply-Vertrag (JS-Spiegel): gültiger Plan, Weglassen nur mit bekanntem Grund", () => {
  const { plan } = fixture();
  const keys = confirmedRowKeys(plan);
  assertEquals(keys.filter((k: string) => k.startsWith("matchday_players:")), ["matchday_players:" + m1 + ":" + p1, "matchday_players:" + m1 + ":" + p2]);
  const ok: any = validateRestoreApplyPlan({ plan, targetTeamId: A, confirmedRowKeys: keys });
  assertEquals(ok.ok, true);
  assertEquals(ok.counts.skip, 2);
  const bad = structuredClone(plan);
  bad.rows.find((r: any) => r.operation === "skip").reason = "IRGENDWAS";
  assertEquals(validateRestoreApplyPlan({ plan: bad, targetTeamId: A, confirmedRowKeys: keys }).code, "ROW_OPERATION_NOT_APPLYABLE");
  const payload = structuredClone(plan);
  payload.rows.find((r: any) => r.table === "matchday_players" && r.operation === "insert").insertData.team_number = 7;
  assertEquals(validateRestoreApplyPlan({ plan: payload, targetTeamId: A, confirmedRowKeys: keys }).code, "INSERT_VALUE_INVALID");
  const counts = structuredClone(plan);
  counts.counts.skip = 0;
  assertEquals(validateRestoreApplyPlan({ plan: counts, targetTeamId: A, confirmedRowKeys: keys }).code, "PLAN_COUNTS_MISMATCH");
});

Deno.test("Anzeige: Bereich Nominierungen, weggelassene Einträge und Folgen im Klartext", () => {
  const { backupData, plan } = fixture();
  const model = buildRestoreReviewModel({
    preview: { restore_plan: plan, receipt: { preview_id: "x", expires_at: "2026-12-08T12:15:00Z" }, receipt_binding: {} },
    manifest: { snapshot: { data: backupData } }, now,
  });
  const area = model.areas.find((a: any) => a.table === "matchday_players");
  assertEquals(area.label, "Nominierungen und Einsätze");
  assertEquals(area.inserts.map((e: any) => e.title), ["Lena", "Mia"]);
  assertEquals(area.inserts[1].subtitle, "22.11.2026 gegen FC Nord · eingesetzt, Torwart, Team 1");
  assertEquals(area.skipped.map((e: any) => [e.title, e.reasonText]), [["Ida", "Spieler ist heute inaktiv"], ["Mia", "Spieler ist für diesen Spieltag gesperrt"]]);
  assertEquals(model.totals.skip, 2);
  assertEquals(model.sideEffects.map((e: any) => e.text), [
    "Offene Vormerkung „später nominieren“ (aus dem Spiel 15.11.2026 gegen Altgegner) wird als erledigt markiert",
    "Offene vorzeitige Sperr-Aufhebung für diesen Spieltag wird storniert",
  ]);
  assertEquals(model.state, "ready");
  assert(!model.excludedLabels.includes("Nominierungen und Einsätze"));
});

// Test 4.2 in der App (09.12.2026): Spieler war im Backup aktiv und wurde danach inaktiv gesetzt.
// Erwartung: kein Konflikt, nicht gesperrt – der Spieler bleibt inaktiv, seine Nominierung
// wird weggelassen, der Rest kommt zurück und der Beleg ist ausstellbar.
Deno.test("Spieler nach dem Backup inaktiv gesetzt: bleibt wie heute, Nominierung weggelassen, kein Konflikt", async () => {
  const { canIssuePreviewReceipt } = await import("./restore-preview-fingerprint.ts");
  const backupData: any = {
    players: [player(p1, "Lena"), player(p3, "Ida", true)],
    matchdays: [matchday(m1, "2026-11-22", "FC Nord")],
    matchday_players: [mp(m1, p1), mp(m1, p3)],
  };
  const targetData: any = {
    players: [player(p1, "Lena"), { ...player(p3, "Ida", false), updated_at: "2026-12-08T09:00:00Z" }],
    matchdays: [], matchday_players: [], training_suspensions: [], training_suspension_exceptions: [],
    matchday_nomination_reminders: [], matchday_early_suspension_resets: [],
  };
  const tableNames = ["players", "matchdays", "matchday_players"];
  const plan: any = buildRestoreRowPlan({ backupData, targetData, tableNames, targetTeamId: A, now });
  const ida = plan.rows.find((r: any) => r.table === "players" && r.identity.id === p3);
  assertEquals([ida.operation, ida.status], ["keep", "ready"]);
  assertEquals(ida.expectedCurrent.active, false);
  assertEquals(nominations(plan).map((r: any) => [r.identity.player_id.slice(-2), r.operation, r.reason]), [
    ["e1", "insert", "MISSING_ALLOWED_ROW"], ["e3", "skip", "MATCHDAY_PLAYER_INACTIVE"],
  ]);
  assertEquals(plan.counts.blocked, 0);
  assertEquals(plan.counts.conflict, 0);
  const merge: any = buildMergePreview(backupData, targetData, tableNames);
  assertEquals(merge.conflicts, 0);
  assert(canIssuePreviewReceipt({ previewStatus: "read_only_ready", complete: true, rowPlan: plan, tableConflicts: merge.conflicts, actorGate: "not_applicable", assetsGate: "not_selected" }));
  const preview: any = {
    status: "read_only_ready", complete: true, write_count: 0, restore_plan: plan, tables: merge.tables,
    receipt: { preview_id: "7f3c0000-0000-4000-8000-0000000091a4", expires_at: "2026-12-08T12:15:00Z" },
    receipt_binding: { package_fingerprint: "a".repeat(64), preview_fingerprint: "b".repeat(64), target_fingerprint: "c".repeat(64) },
  };
  const m: any = buildRestoreReviewModel({ preview, manifest: { created_at: ts, snapshot: { data: backupData } }, now });
  assertEquals(m.state, "ready");
  assertEquals(m.totals.conflict, 0);
  const players = m.areas.find((a: any) => a.table === "players");
  assertEquals(players.currentKept.length, 1);
  assertEquals(players.currentKept[0].changes, [{ field: "active", label: "Aktiv", current: "nein", backup: "ja" }]);
});
