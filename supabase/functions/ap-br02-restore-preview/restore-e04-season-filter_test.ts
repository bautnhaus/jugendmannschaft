// E04 Paket 7a (R-22): In überführten Vereinen legt die Wiederherstellung keine Saison an und ändert
// keine; Termine ohne offene Vereinssaison für ihr Datum werden samt Anhang nicht übernommen.
// Reine Logik, keine Datenbank.
import { assert, assertEquals } from "jsr:@std/assert@1";
import { filterE04ClubSeasons, normalizeE04Calendar } from "./restore-e04-season-filter.js";
import { PREVIEW_PARENT_REFS } from "./restore-preview-contract.js";
import { buildRestoreRowPlan } from "./restore-row-plan.js";
import { validateRestoreApplyPlan } from "./restore-apply-contract.ts";
import { buildRestoreReviewModel, confirmedRowKeys } from "../../../src/backup/restore-review-model.js";

const A = "e04c0000-0000-4000-8000-0000000000a1";
const mia = "e04c0000-0000-4000-8000-0000000000e1";
const sOld = "e04c0000-0000-4000-8000-0000000000b1"; // Mannschaftssaison 2025/2026 (abgeschlossen)
const sNew = "e04c0000-0000-4000-8000-0000000000b2"; // Mannschaftssaison 2026/2027 (offen)
const csOld = "e04c0000-0000-4000-8000-0000000000c1", csNew = "e04c0000-0000-4000-8000-0000000000c2";
const tOk = "e04c0000-0000-4000-8000-000000000101";     // neu, offene Saison → wird übernommen
const tGap = "e04c0000-0000-4000-8000-000000000102";    // neu, keine Saison → übersprungen
const tClosed = "e04c0000-0000-4000-8000-000000000103"; // neu, abgeschlossene Saison → übersprungen
const tMove = "e04c0000-0000-4000-8000-000000000104";   // vorhanden, Backup-Datum in anderer Saison → übersprungen
const tSame = "e04c0000-0000-4000-8000-000000000105";   // vorhanden, Datum in derselben Saison → bleibt mit heutiger Saison
const md = "e04c0000-0000-4000-8000-000000000201";      // Spieltag in Lücke → übersprungen
const ev = "e04c0000-0000-4000-8000-000000000301";
const ts = "2026-11-01T10:00:00Z";
const now = Date.parse("2026-12-21T12:00:00Z");
const REFS = PREVIEW_PARENT_REFS as any;

const calendar = (migrated = true) => ({
  migrated,
  seasons: [
    { id: csOld, start_date: "2025-07-01", end_date: "2026-06-30", closed_at: "2026-07-05T10:00:00Z" },
    { id: csNew, start_date: "2026-08-01", end_date: "2027-06-30", closed_at: null },
  ],
});
const player = (id: string) => ({ id, team_id: A, name: "Mia", first_name: "Mia", last_name: "", birth_year: 2014, preferred_foot: "left", level: "medium", notes: null, active: true, created_at: ts, updated_at: ts });
const training = (id: string, date: string, season: string | null, name = "Training") => ({ id, team_id: A, training_date: date, name, start_time: "17:30:00", duration_minutes: 90, location: "Platz", status: "planned", note: null, series_id: null, overrides: null, season_id: season, created_at: ts, updated_at: ts });
const season = (id: string, name: string, active: boolean) => ({ id, team_id: A, name, start_date: null, end_date: null, is_active: active, created_at: ts, updated_at: ts });

function backup(): any {
  return {
    players: [player(mia)],
    seasons: [season(sOld, "2025/2026", false), season(sNew, "2026/2027", true)],
    team_season_closure_audit: [{ id: "e04c0000-0000-4000-8000-000000000401", team_id: A, season_id: sOld }],
    trainings: [
      training(tOk, "2026-12-01", sNew),
      training(tGap, "2026-07-15", sNew),
      training(tClosed, "2026-05-01", sOld),
      training(tMove, "2026-05-10", sOld),
      training(tSame, "2026-11-03", sOld),
    ],
    matchdays: [{ id: md, team_id: A, match_date: "2026-07-20", name: "Spiel", opponent: "X", location: null, notes: null, kickoff_time: null, duration_minutes: null, game_type: null, status: null, season_id: sNew, created_at: ts, updated_at: ts }],
    attendance: [
      { training_id: tOk, player_id: mia, present: true },
      { training_id: tGap, player_id: mia, present: true },
      { training_id: tMove, player_id: mia, present: false },
    ],
    training_behavior_events: [{ id: ev, team_id: A, player_id: mia, training_id: tClosed, season_id: sOld }],
  };
}
function target(): any {
  return {
    players: [player(mia)],
    seasons: [season(sNew, "2026/2027", true)],
    trainings: [training(tMove, "2026-11-10", sNew), training(tSame, "2026-11-04", sNew)],
    matchdays: [],
    attendance: [],
  };
}

Deno.test("E04 7a: Kalender wird streng geprüft", () => {
  assertEquals(normalizeE04Calendar(null as any), { ok: false, code: "E04_CALENDAR_INVALID" });
  assertEquals(normalizeE04Calendar({ migrated: "ja", seasons: [] } as any).ok, false);
  assertEquals(normalizeE04Calendar({ migrated: true, seasons: [{ id: csNew, start_date: "2027-01-01", end_date: "2026-01-01" }] }).ok, false);
  assertEquals(filterE04ClubSeasons({ backupData: backup(), targetData: target(), calendar: { migrated: true } as any, parentRefs: REFS }).ok, false);
});

Deno.test("E04 7a: Nicht überführter Verein: Backup bleibt unverändert", () => {
  const data = backup();
  const r: any = filterE04ClubSeasons({ backupData: data, targetData: target(), calendar: calendar(false), parentRefs: REFS });
  assert(r.ok);
  assertEquals(r.applied, false);
  assertEquals(r.data, data);
  assertEquals(r.result.skipped_events, 0);
});

Deno.test("E04 7a: Überführter Verein: keine Saisons, Termine nach Datum, Anhang fällt mit", () => {
  const r: any = filterE04ClubSeasons({ backupData: backup(), targetData: target(), calendar: calendar(), parentRefs: REFS });
  assert(r.ok && r.applied);
  const d = r.data;
  assertEquals(d.seasons, []);
  assertEquals(d.team_season_closure_audit, []);
  assertEquals(r.result.seasons_not_restored, 2);
  assertEquals(r.result.club_managed, { seasons: 2, team_season_closure_audit: 1 });
  assertEquals(d.trainings.map((t: any) => t.id), [tOk, tSame]);
  // Neuer Termin ohne Saison (die Datenbank ordnet nach Datum zu), vorhandener mit heutiger Saison.
  assertEquals(d.trainings.find((t: any) => t.id === tOk).season_id, null);
  assertEquals(d.trainings.find((t: any) => t.id === tSame).season_id, sNew);
  assertEquals(d.matchdays, []);
  assertEquals(d.attendance, [{ training_id: tOk, player_id: mia, present: true }]);
  assertEquals(d.training_behavior_events, []);
  assertEquals(r.result.skipped_events, 4);
  assertEquals(r.result.reasons, { E04_NO_CLUB_SEASON: 2, E04_CLUB_SEASON_CLOSED: 2 });
  assertEquals(r.result.excluded.tables, { trainings: 3, matchdays: 1, attendance: 2, training_behavior_events: 1 });
});

Deno.test("E04 7a: Vorhandener Termin, dessen Backup-Datum in einer anderen offenen Saison liegt, bleibt wie heute", () => {
  const cal = calendar();
  cal.seasons.push({ id: "e04c0000-0000-4000-8000-0000000000c3", start_date: "2027-07-01", end_date: "2028-06-30", closed_at: null });
  const b = backup();
  b.trainings = [training(tMove, "2027-08-01", sNew)];
  b.matchdays = [];
  const r: any = filterE04ClubSeasons({ backupData: b, targetData: target(), calendar: cal, parentRefs: REFS });
  assertEquals(r.data.trainings, []);
  assertEquals(r.result.reasons, { E04_OTHER_CLUB_SEASON: 1 });
});

Deno.test("E04 7a: Plan schreibt keine Saison und ändert keine Saison eines Termins; Vorschau nennt die Anzahl", () => {
  const tableNames = ["players", "seasons", "trainings", "matchdays", "attendance"];
  const r: any = filterE04ClubSeasons({ backupData: backup(), targetData: target(), calendar: calendar(), parentRefs: REFS });
  const plan: any = buildRestoreRowPlan({ backupData: r.data, targetData: target(), tableNames, targetTeamId: A, seasonDecisions: [], now });
  assert(!plan.rows.some((row: any) => row.table === "seasons"));
  const ins = plan.rows.find((row: any) => row.table === "trainings" && row.identity?.id === tOk);
  assertEquals(ins.operation, "insert");
  assertEquals(ins.insertData.season_id, null);
  for (const row of plan.rows.filter((x: any) => x.table === "trainings" && x.operation === "update_newer")) {
    assert(!(row.updateFields || []).includes("season_id"), JSON.stringify(row));
  }
  assert(!plan.rows.some((row: any) => [tGap, tClosed, tMove].includes(row.identity?.id ?? row.identity?.training_id)));
  const contract: any = validateRestoreApplyPlan({ plan, targetTeamId: A, confirmedRowKeys: confirmedRowKeys(plan) });
  assert(contract.ok, JSON.stringify(contract));
  const model: any = buildRestoreReviewModel({ preview: { restore_plan: plan, e04_season_filter: r.result }, manifest: { snapshot: { data: r.data } }, now });
  assertEquals(model.e04SkippedEvents, 4);
  assertEquals(model.e04SeasonsNotRestored, true);
  const none: any = buildRestoreReviewModel({ preview: { restore_plan: plan }, manifest: {}, now });
  assertEquals([none.e04SkippedEvents, none.e04SeasonsNotRestored], [0, false]);
  const forged: any = buildRestoreReviewModel({ preview: { restore_plan: plan, e04_season_filter: { applied: true, skipped_events: "-2" } }, manifest: {}, now });
  assertEquals(forged.e04SkippedEvents, 0);
});
