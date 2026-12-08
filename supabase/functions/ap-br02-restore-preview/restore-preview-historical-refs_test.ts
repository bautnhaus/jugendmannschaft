// F-RS08-02: Verweise ohne Datenbank-Fremdschlüssel (Historienreferenzen) dürfen
// auf gelöschte Trainings/Spieltage/Saisons zeigen. Alle übrigen Prüfungen bleiben hart.
import { assertEquals, assertThrows } from "jsr:@std/assert@1";
import { PREVIEW_PARENT_REFS, validateBackupTeamClosure } from "./restore-preview-contract.js";
import { SNAPSHOT_VERSION, validatePackageManifest } from "./restore-planner.js";

const team = "a9b20000-0000-4000-8000-0000000000a1";
const otherTeam = "a9b20000-0000-4000-8000-0000000000b1";
const player = { id: "p-1", team_id: team };
const goneTraining = "t-deleted";
const goneMatchday = "md-deleted";

const refs: Record<string, any[]> = PREVIEW_PARENT_REFS;
const historical = Object.entries(refs)
  .flatMap(([table, list]) => list.filter(ref => ref.historical).map(ref => table + "." + ref.field))
  .sort();

Deno.test("Genau die Verweise ohne Fremdschlüssel sind als Historienreferenz markiert", () => {
  assertEquals(historical, [
    "matchday_early_suspension_resets.matchday_id",
    "matchday_early_suspension_resets.season_id",
    "training_behavior_events.season_id",
    "training_behavior_events.training_id",
    "training_suspension_exceptions.matchday_id",
    "training_suspensions.intended_matchday_id",
    "training_suspensions.season_id",
    "training_suspensions.served_matchday_id",
  ]);
});

function check(backupData: Record<string, any[]>, targetRows: Record<string, any[]> = {}) {
  return validateBackupTeamClosure({
    backupData,
    selectedTables: Object.keys(backupData),
    teamId: team,
    targetRows: { teams: [{ id: team }], players: [player], ...targetRows },
  });
}

Deno.test("Ereignis zu gelöschtem Training ist erlaubt", () => {
  const event = { id: "e-1", team_id: team, player_id: "p-1", training_id: goneTraining, season_id: null };
  assertEquals(check({ training_behavior_events: [event] }), { ok: true });
});

Deno.test("Sperre, Ausnahme und Rücksetzung zu gelöschtem Spieltag sind erlaubt", () => {
  const event = { id: "e-1", team_id: team, player_id: "p-1", training_id: goneTraining };
  const suspension = { id: "s-1", team_id: team, player_id: "p-1", source_event_id: "e-1", intended_matchday_id: goneMatchday, served_matchday_id: goneMatchday };
  const exception = { id: "x-1", team_id: team, player_id: "p-1", suspension_id: "s-1", matchday_id: goneMatchday };
  const reset = { id: "r-1", team_id: team, player_id: "p-1", matchday_id: goneMatchday, season_id: "season-deleted" };
  assertEquals(check({
    training_behavior_events: [event],
    training_suspensions: [suspension],
    training_suspension_exceptions: [exception],
    matchday_early_suspension_resets: [reset],
  }), { ok: true });
});

Deno.test("Vorhandenes Training einer fremden Mannschaft bleibt verboten", () => {
  const foreignTraining = { id: "t-foreign", team_id: otherTeam };
  const event = { id: "e-1", team_id: team, player_id: "p-1", training_id: "t-foreign" };
  assertEquals(check({ trainings: [foreignTraining], training_behavior_events: [event] }).ok, false);
});

Deno.test("Harte Verweise bleiben hart: fehlender Spieler, fremde Mannschaft, fehlendes Ereignis", () => {
  assertEquals(check({ training_behavior_events: [{ id: "e-1", team_id: team, player_id: "p-missing", training_id: goneTraining }] }).ok, false);
  assertEquals(check({ training_behavior_events: [{ id: "e-1", team_id: otherTeam, player_id: "p-1", training_id: goneTraining }] }).ok, false);
  assertEquals(check({ training_suspensions: [{ id: "s-1", team_id: team, player_id: "p-1", source_event_id: "e-missing" }] }).ok, false);
  assertEquals(check({ matchday_players: [{ id: "mp-1", matchday_id: goneMatchday, player_id: "p-1" }] }).ok, false);
  assertEquals(check({ attendance: [{ id: "a-1", training_id: goneTraining, player_id: "p-1" }] }).ok, false);
});

function packageWith(data: Record<string, any[]>, categories: string[]) {
  return {
    format: "KADAssist-Backup-Package", format_version: 1,
    scope: { type: "team", id: team, team_ids: [team], club_ids: [] },
    categories,
    snapshot: { format: "KADAssist-Teamdaten-JSON", version: SNAPSHOT_VERSION, data },
    assets: [], completeness: { asset_count: 0, asset_bytes: 0 },
  };
}
const fullData = (event: Record<string, unknown>) => ({
  positions: [], players: [player], player_positions: [], teams: [{ id: team }],
  training_series: [], trainings: [{ id: "t-other", team_id: team }], attendance: [], training_players: [], training_trainers: [], training_responses: [],
  matchdays: [], matchday_players: [], matchday_attendance: [], matchday_trainers: [], matchday_recommendation_runs: [], matchday_recommendation_players: [],
  seasons: [], team_season_closure_audit: [],
  training_behavior_events: [event],
  training_suspensions: [{ id: "s-1", team_id: team, player_id: "p-1", source_event_id: "e-1", intended_matchday_id: goneMatchday, served_matchday_id: null }],
  training_suspension_exceptions: [], matchday_early_suspension_resets: [], matchday_nomination_reminders: [],
  team_suspension_game_type_settings: [], team_suspension_game_types: [],
});
const allCategories = ["team_core", "training", "matchday", "season_history", "discipline_history"];

Deno.test("Paketprüfung: Backup nach dem Löschen eines Trainings/Spieltags ist gültig", () => {
  const event = { id: "e-1", team_id: team, player_id: "p-1", training_id: goneTraining, season_id: "season-deleted" };
  validatePackageManifest(packageWith(fullData(event), allCategories));
});

Deno.test("Paketprüfung: harte Verweise innerhalb des Backups bleiben geprüft", () => {
  const event = { id: "e-1", team_id: team, player_id: "p-missing", training_id: goneTraining };
  assertThrows(() => validatePackageManifest(packageWith(fullData(event), allCategories)), Error, "RESTORE_PREFLIGHT_FOREIGN_KEY_INVALID");
});
