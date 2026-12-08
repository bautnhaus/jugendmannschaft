// Tests für die reine Anzeige-Logik der Restore-Ansicht (src/backup/restore-review-model.js).
// Die Pläne werden mit dem echten Server-Planer erzeugt, damit App und Edge Function
// dasselbe Datenformat verwenden. Keine Netzwerk- oder Supabase-Zugriffe.
import { assertEquals, assert } from "jsr:@std/assert@1";
import { buildRestoreRowPlan } from "./restore-row-plan.js";
import {
  buildApplyRequest,
  buildRestoreReviewModel,
  classifyApplyOutcome,
  confirmedRowKeys,
  formatRemaining,
} from "../../../src/backup/restore-review-model.js";

const team = "a9b20000-0000-4000-8000-0000000000a1";
const now = Date.parse("2026-12-08T12:00:00Z");
const old = "2026-12-01T10:00:00Z";
const newer = "2026-12-02T10:00:00Z";
const p1 = "a9b20000-0000-4000-8000-0000000000e1";
const p2 = "a9b20000-0000-4000-8000-0000000000e2";
const p3 = "a9b20000-0000-4000-8000-0000000000e3";
const t1 = "a9b20000-0000-4000-8000-000000000101";

const player = (id: string, extra: Record<string, unknown> = {}) => ({
  id, team_id: team, name: "Lena Mustermann", first_name: "Lena", last_name: "Mustermann",
  birth_year: 2014, preferred_foot: "left", level: "medium", notes: "", active: true,
  created_at: old, updated_at: old, ...extra,
});
const training = (id: string, extra: Record<string, unknown> = {}) => ({
  id, team_id: team, training_date: "2026-11-20", name: "Abendtraining", start_time: "17:30:00",
  duration_minutes: 90, location: "Platz", status: "done", note: null, series_id: null,
  overrides: null, season_id: null, created_at: old, updated_at: old, ...extra,
});

function scenario() {
  const backupData = {
    players: [
      player(p1),
      player(p2, { name: "Mia Testfall", first_name: "Mia", last_name: "Testfall", preferred_foot: "right", notes: "Torwart-Training", updated_at: newer }),
      player(p3, { name: "Jonas Beispiel", first_name: "Jonas", last_name: "Beispiel", birth_year: 2015 }),
    ],
    trainings: [training(t1)],
    teams: [{ id: team, name: "U12" }],
  };
  const targetData = {
    players: [
      player(p1),
      player(p2, { name: "Mia Testfall", first_name: "Mia", last_name: "Testfall", preferred_foot: "left", notes: null }),
    ],
    trainings: [],
    teams: [{ id: team, name: "U12" }],
  };
  const plan: any = buildRestoreRowPlan({ backupData, targetData, targetTeamId: team, now });
  const manifest = { created_at: "2026-12-01T17:30:00Z", snapshot: { data: backupData } };
  const preview: any = {
    status: "read_only_ready", complete: true, write_count: 0,
    restore_plan: plan,
    tables: [],
    receipt: { preview_id: "7f3c0000-0000-4000-8000-0000000091a2", expires_at: "2026-12-08T12:15:00Z" },
    receipt_binding: { package_fingerprint: "a".repeat(64), preview_fingerprint: "b".repeat(64), target_fingerprint: "c".repeat(64) },
    receipt_error: null,
  };
  return { plan, manifest, preview };
}

Deno.test("Anzeige-Modell: Summen, Bereiche und ausgeschlossene Tabellen", () => {
  const { preview, manifest } = scenario();
  const m = buildRestoreReviewModel({ preview, manifest, now });
  assertEquals(m.state, "ready");
  assertEquals(m.canApply, true);
  assertEquals(m.totals.insert, 2);
  assertEquals(m.totals.update, 1);
  assertEquals(m.totals.keep, 1);
  assertEquals(m.totals.conflict, 0);
  assertEquals(m.totals.delete, 0);
  assertEquals(m.totals.changes, 3);
  const players = m.areas.find((a: any) => a.table === "players")!;
  assertEquals(players.inserts.map((e: any) => e.title), ["Jonas Beispiel"]);
  assertEquals(players.inserts[0].subtitle, "Jahrgang 2015");
  assertEquals(players.updates[0].title, "Mia Testfall");
  const foot = players.updates[0].changes.find((c: any) => c.field === "preferred_foot");
  assertEquals(foot, { field: "preferred_foot", label: "Starker Fuß", current: "links", next: "rechts" });
  const trainings = m.areas.find((a: any) => a.table === "trainings")!;
  assertEquals(trainings.inserts[0].subtitle, "20.11.2026 · 17:30 Uhr");
  assert(m.excludedLabels.includes("Mannschaftsdaten"));
  assert(m.excludedLabels.includes("Bilder und Dateien"));
});

Deno.test("Alles oder nichts: alle insert/update-Vorschläge werden bestätigt, keep nie", () => {
  const { plan, preview, manifest } = scenario();
  const keys = confirmedRowKeys(plan);
  assertEquals(keys.sort(), [`players:${p2}`, `players:${p3}`, `trainings:${t1}`].sort());
  const m = buildRestoreReviewModel({ preview, manifest, now });
  const body = buildApplyRequest({ manifest, teamId: team, model: m });
  assertEquals(body.selected_team_id, team);
  assertEquals(body.preview_id, preview.receipt.preview_id);
  assertEquals(body.receipt_binding, preview.receipt_binding);
  assertEquals(body.confirmed_row_keys.sort(), keys.sort());
  assert(!body.confirmed_row_keys.some((k: string) => k.startsWith("teams:")));
});

Deno.test("Konflikt sperrt die Bestätigung (Server stellt keinen Beleg aus)", () => {
  const { preview, manifest } = scenario();
  const plan = structuredClone(preview.restore_plan);
  plan.rows.push({ table: "matchdays", identity: { id: "md-1" }, operation: "conflict", status: "manual_review", reason: "KEEP_CURRENT_SKIP_BACKUP", resolution: "KEEP_CURRENT_SKIP_BACKUP", fields: ["kickoff_time"] });
  const m = buildRestoreReviewModel({
    preview: {
      ...preview, restore_plan: plan, receipt: null, receipt_binding: null, receipt_error: "RESTORE_RECEIPT_NOT_ISSUABLE",
      tables: [{ table: "matchdays", conflictDetails: [{ identity: { id: "md-1" }, fields: ["kickoff_time"], current_values: { kickoff_time: "10:00:00" }, backup_values: { kickoff_time: "11:00:00" } }] }],
    },
    manifest: { ...manifest, snapshot: { data: { ...manifest.snapshot.data, matchdays: [{ id: "md-1", match_date: "2026-12-13", opponent: "SV Muster" }] } } },
    now,
  });
  assertEquals(m.state, "conflicts");
  assertEquals(m.canApply, false);
  assertEquals(m.conflicts.length, 1);
  assertEquals(m.conflicts[0].title, "13.12.2026 gegen SV Muster");
  assertEquals(m.conflicts[0].changes[0], { field: "kickoff_time", label: "Anstoß", current: "10:00 Uhr", backup: "11:00 Uhr", hasCurrent: true });
});

Deno.test("Ohne Vorschläge: nichts zu tun; ohne Beleg: nicht ausführbar; abgelaufen", () => {
  const { preview, manifest } = scenario();
  const keepOnly = structuredClone(preview);
  keepOnly.restore_plan.rows = keepOnly.restore_plan.rows.filter((r: any) => r.operation === "keep" || r.status === "blocked");
  assertEquals(buildRestoreReviewModel({ preview: keepOnly, manifest, now }).state, "nothing_to_do");
  const noReceipt = { ...preview, receipt: null, receipt_binding: null, receipt_error: "RESTORE_RECEIPT_ISSUE_FAILED" };
  const m = buildRestoreReviewModel({ preview: noReceipt, manifest, now });
  assertEquals(m.state, "no_receipt");
  assertEquals(m.receiptError, "RESTORE_RECEIPT_ISSUE_FAILED");
  assertEquals(buildRestoreReviewModel({ preview, manifest, now: Date.parse("2026-12-08T12:16:00Z") }).state, "expired");
});

Deno.test("Gesperrter Kern-Eintrag verhindert die Bestätigung", () => {
  const { preview, manifest } = scenario();
  const p = structuredClone(preview);
  p.restore_plan.rows.push({ table: "trainings", identity: { id: "t-x" }, operation: "blocked", status: "blocked", reason: "BACKUP_TIMESTAMP_INVALID" });
  const m = buildRestoreReviewModel({ preview: p, manifest, now });
  assertEquals(m.state, "blocked");
  assertEquals(m.blockedEntries[0].reasonText, "Zeitstempel im Backup ist ungültig oder liegt in der Zukunft");
});

Deno.test("Restlaufzeit", () => {
  assertEquals(formatRemaining(now + 822_000, now), "13:42");
  assertEquals(formatRemaining(now - 1, now), null);
  assertEquals(formatRemaining(NaN, now), null);
});

Deno.test("Apply-Ergebnisse werden verständlichen Fällen zugeordnet", () => {
  assertEquals(classifyApplyOutcome(200, { status: "succeeded", replayed: true }).kind, "succeeded");
  assertEquals(classifyApplyOutcome(401, { error_code: "AUTH_REQUIRED" }).kind, "auth");
  assertEquals(classifyApplyOutcome(403, { error_code: "TEAM_ACCESS_DENIED" }).kind, "denied");
  assertEquals(classifyApplyOutcome(409, { error_code: "RESTORE_PREVIEW_STALE_OR_CHANGED" }).kind, "changed");
  assertEquals(classifyApplyOutcome(409, { error_code: "RESTORE_APPLY_FAILED", database_code: "RESTORE_APPLY_TARGET_CHANGED" }).kind, "changed");
  assertEquals(classifyApplyOutcome(409, { error_code: "RESTORE_APPLY_FAILED", database_code: "RESTORE_APPLY_RECEIPT_INVALID_OR_EXPIRED" }).kind, "expired");
  const tech = classifyApplyOutcome(409, { error_code: "RESTORE_APPLY_FAILED", database_code: "RESTORE_APPLY_ROW_NOT_CONFIRMED" });
  assertEquals(tech, { kind: "technical", code: "RESTORE_APPLY_ROW_NOT_CONFIRMED" });
  assertEquals(classifyApplyOutcome(500, null).code, "HTTP_500");
});

// Restore V2 Schritt 3 – Kadergröße wird nur angezeigt, nie überschrieben.
Deno.test("Kadergröße: abweichender Backup-Wert wird nur angezeigt", () => {
  const manifest = { snapshot: { data: { teams: [{ id: team, recommended_squad_size: 16 }] } } };
  const plan = buildRestoreRowPlan({ backupData: manifest.snapshot.data, targetData: {}, tableNames: ["teams"], targetTeamId: team, now });
  const model = buildRestoreReviewModel({ preview: { restore_plan: plan }, manifest, teamId: team, currentSquadSize: 14, now });
  assertEquals(model.squadSize, { backup: 16, current: 14, differs: true });
  assertEquals(model.totals.changes, 0);
  assertEquals(model.confirmedRowKeys.length, 0);
});

Deno.test("Kadergröße: gleicher Wert, fremde Mannschaft oder unbekannter Wert", () => {
  const manifest = { snapshot: { data: { teams: [{ id: team, recommended_squad_size: 16 }] } } };
  const preview = { restore_plan: { rows: [] } };
  assertEquals(buildRestoreReviewModel({ preview, manifest, teamId: team, currentSquadSize: 16 }).squadSize?.differs, false);
  assertEquals(buildRestoreReviewModel({ preview, manifest, teamId: p1, currentSquadSize: 14 }).squadSize, null);
  assertEquals(buildRestoreReviewModel({ preview, manifest, teamId: team, currentSquadSize: null }).squadSize, null);
  assertEquals(buildRestoreReviewModel({ preview, manifest: { snapshot: { data: {} } }, teamId: team, currentSquadSize: 14 }).squadSize, null);
});
