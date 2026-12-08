import { assertEquals } from "jsr:@std/assert";
import { buildRestoreRowPlan } from "./restore-row-plan.js";
import { evaluateSeasonRestore } from "./restore-season-guard.js";

const team = "team-1";
const stamp = (value: string) => value;
const base = (id: string, extra: Record<string, unknown> = {}) => ({ id, team_id: team, ...extra });

Deno.test("missing allowed core row yields projected INSERT bound to target team", () => {
  const backup = { training_series: [base("series-1", { start_date: "2026-01-01", end_date: "2026-06-01", start_time: "17:00", duration_minutes: 90, weekdays: [2], location: "Platz", name: "Sommer" })] };
  const plan = buildRestoreRowPlan({ backupData: backup, targetData: { training_series: [] }, tableNames: ["training_series"], targetTeamId: team });
  assertEquals(plan.counts.insert, 1);
  assertEquals((plan.rows[0] as any).insertData.team_id, team);
  assertEquals((plan.rows[0] as any).insertData.id, "series-1");
  assertEquals(plan.deleteCount, 0);
  assertEquals(plan.executionEnabled, false);
});

Deno.test("newer training update contains only explicitly allowed mutable fields", () => {
  const backup = { trainings: [base("training-1", { training_date: "2026-02-01", status: "done", updated_at: stamp("2026-02-02T10:00:00Z") })] };
  const target = { trainings: [base("training-1", { training_date: "2026-01-01", status: "planned", updated_at: stamp("2026-02-01T10:00:00Z") })] };
  const plan = buildRestoreRowPlan({ backupData: backup, targetData: target, tableNames: ["trainings"], targetTeamId: team });
  assertEquals(plan.counts.update, 1);
  assertEquals((plan.rows[0] as any).updateData, { training_date: "2026-02-01", status: "done" });
  assertEquals((plan.rows[0] as any).updateFields, ["training_date", "status"]);
  assertEquals((plan.rows[0] as any).expectedCurrent, { id: "training-1", team_id: team, updated_at: "2026-02-01T10:00:00Z", training_date: "2026-01-01", name: null, start_time: null, duration_minutes: null, location: null, status: "planned", note: null, series_id: null, overrides: null, season_id: null });
});

Deno.test("matchday player with invalid identity is blocked, never update (Schritt 4)", () => {
  const row = { matchday_id: "md-1", player_id: "player-1", team_number: null };
  const plan = buildRestoreRowPlan({
    backupData: { matchday_players: [row] },
    targetData: { matchday_players: [{ ...row, team_number: 2 }] },
    tableNames: ["matchday_players"], targetTeamId: team
  });
  assertEquals(plan.counts.blocked, 1);
  assertEquals(plan.rows[0].reason, "BACKUP_IDENTITY_INVALID");
  assertEquals(plan.counts.update, 0);
});

Deno.test("season insert requires explicit season-guard decision", () => {
  const row = base("season-1", { name: "2026", is_active: false });
  const blocked = buildRestoreRowPlan({ backupData: { seasons: [row] }, targetData: { seasons: [] }, tableNames: ["seasons"], targetTeamId: team });
  assertEquals(blocked.rows[0].reason, "SEASON_GUARD_DECISION_REQUIRED");
  const ready = buildRestoreRowPlan({
    backupData: { seasons: [row] }, targetData: { seasons: [] }, tableNames: ["seasons"], targetTeamId: team,
    seasonDecisions: [{ seasonId: "season-1", operation: "insert", reason: "INACTIVE_SEASON_ALLOWED" }]
  });
  assertEquals(ready.counts.insert, 1);
  assertEquals((ready.rows[0] as any).insertData.is_active, false);
});

Deno.test("team scope mismatch fails closed and never creates cross-team projection", () => {
  const plan = buildRestoreRowPlan({
    backupData: { players: [base("player-1", { name: "A", active: true })] },
    targetData: { players: [] }, tableNames: ["players"], targetTeamId: "other-team"
  });
  assertEquals(plan.counts.blocked, 1);
  assertEquals(plan.rows[0].reason, "BACKUP_TEAM_SCOPE_MISMATCH");
  assertEquals("insertData" in plan.rows[0], false);
});

Deno.test("non-core tables never become writable operations", () => {
  const plan = buildRestoreRowPlan({
    backupData: { attendance: [{ training_id: "t", player_id: "p" }] },
    targetData: { attendance: [] }, tableNames: ["attendance"], targetTeamId: team
  });
  assertEquals(plan.counts.blocked, 1);
  assertEquals(plan.counts.insert, 0);
  assertEquals(plan.deleteCount, 0);
});

Deno.test("missing players.active snapshot value is blocked instead of using a database default", () => {
  const plan = buildRestoreRowPlan({
    backupData: { players: [base("player-1", { name: "A" })] },
    targetData: { players: [] }, tableNames: ["players"], targetTeamId: team
  });
  assertEquals(plan.rows[0].reason, "PLAYER_ACTIVE_SNAPSHOT_REQUIRED");
  assertEquals(plan.counts.insert, 0);
});

Deno.test("matchday insert preserves status while status remains non-updatable", () => {
  const row = base("matchday-1", { match_date: "2026-03-01", status: "done", game_type: "friendly" });
  const plan = buildRestoreRowPlan({ backupData: { matchdays: [row] }, targetData: { matchdays: [] }, tableNames: ["matchdays"], targetTeamId: team });
  assertEquals((plan.rows[0] as any).insertData.status, "done");
  assertEquals(plan.counts.insert, 1);
});

Deno.test("invalid training status is blocked before INSERT projection", () => {
  const row = base("training-invalid", { training_date: "2026-03-01", status: "completed" });
  const plan = buildRestoreRowPlan({ backupData: { trainings: [row] }, targetData: { trainings: [] }, tableNames: ["trainings"], targetTeamId: team });
  assertEquals(plan.counts.blocked, 1);
  assertEquals(plan.rows[0].reason, "TRAINING_STATUS_INVALID");
  assertEquals("insertData" in plan.rows[0], false);
});

Deno.test("invalid matchday status is blocked instead of being normalized or inserted", () => {
  const row = base("matchday-invalid", { match_date: "2026-03-01", status: "completed" });
  const plan = buildRestoreRowPlan({ backupData: { matchdays: [row] }, targetData: { matchdays: [] }, tableNames: ["matchdays"], targetTeamId: team });
  assertEquals(plan.counts.blocked, 1);
  assertEquals(plan.rows[0].reason, "MATCHDAY_STATUS_INVALID");
  assertEquals("insertData" in plan.rows[0], false);
});

Deno.test("nullable matchday status is preserved explicitly on INSERT", () => {
  const row = base("matchday-null-status", { match_date: "2026-03-01", status: null });
  const plan = buildRestoreRowPlan({ backupData: { matchdays: [row] }, targetData: { matchdays: [] }, tableNames: ["matchdays"], targetTeamId: team });
  assertEquals(plan.counts.insert, 1);
  assertEquals((plan.rows[0] as any).insertData.status, null);
});


Deno.test("missing training status is blocked before INSERT projection", () => {
  const row = base("training-missing-status", { training_date: "2026-03-02" });
  const plan = buildRestoreRowPlan({ backupData: { trainings: [row] }, targetData: { trainings: [] }, tableNames: ["trainings"], targetTeamId: team });
  assertEquals(plan.counts.blocked, 1);
  assertEquals(plan.rows[0].reason, "TRAINING_STATUS_INVALID");
  assertEquals("insertData" in plan.rows[0], false);
});

Deno.test("missing matchday status is blocked before INSERT projection", () => {
  const row = base("matchday-missing-status", { match_date: "2026-03-02" });
  const plan = buildRestoreRowPlan({ backupData: { matchdays: [row] }, targetData: { matchdays: [] }, tableNames: ["matchdays"], targetTeamId: team });
  assertEquals(plan.counts.blocked, 1);
  assertEquals(plan.rows[0].reason, "MATCHDAY_STATUS_INVALID");
  assertEquals("insertData" in plan.rows[0], false);
});


Deno.test("partial backup without season_history cannot produce a season INSERT in row plan", () => {
  const backupSeason = base("season-from-partial-backup", { name: "2026/2027", is_active: true });
  const guard: any = (evaluateSeasonRestore as any)({
    backupSeasons: [],
    targetSeasons: [],
    backupClosureAudit: [],
    targetClosureAudit: [],
    seasonHistorySelected: false,
    targetTeamId: team
  });
  assertEquals(guard.status, "ready");
  assertEquals(guard.reason, "SEASON_HISTORY_NOT_SELECTED");
  assertEquals(guard.decisions, []);
  const plan = buildRestoreRowPlan({
    backupData: { seasons: [backupSeason] },
    targetData: { seasons: [] },
    tableNames: ["seasons"],
    targetTeamId: team,
    seasonDecisions: guard.decisions
  });
  assertEquals(plan.counts.insert, 0);
  assertEquals(plan.counts.blocked, 1);
  assertEquals(plan.rows[0].reason, "SEASON_GUARD_DECISION_REQUIRED");
  assertEquals("insertData" in plan.rows[0], false);
  assertEquals(plan.deleteCount, 0);
  assertEquals(plan.executionEnabled, false);
});

// RS07 F-RS07-02: restored rows keep their original timestamps.
const T0 = "2026-12-07T17:03:19.081607+00:00";
const NOW = Date.parse("2026-12-08T09:00:00Z");
const player = (id: string, extra: Record<string, unknown> = {}) =>
  base(id, { name: "P " + id, first_name: "P", last_name: id, birth_year: 2014, preferred_foot: null, level: null, notes: "", active: true, created_at: T0, updated_at: T0, ...extra });

Deno.test("RS07: INSERT carries the backup's original created_at and updated_at", () => {
  const plan = buildRestoreRowPlan({ backupData: { players: [player("p-1")] }, targetData: { players: [] }, tableNames: ["players"], targetTeamId: team, now: NOW });
  assertEquals(plan.counts.insert, 1);
  assertEquals((plan.rows[0] as any).insertData.created_at, T0);
  assertEquals((plan.rows[0] as any).insertData.updated_at, T0);
});

Deno.test("RS07: positions INSERT carries created_at only (table has no updated_at)", () => {
  const position = base("pos-1", { name: "Tor", sort_order: 1, color: "#000", created_at: T0 });
  const plan = buildRestoreRowPlan({ backupData: { positions: [position] }, targetData: { positions: [] }, tableNames: ["positions"], targetTeamId: team, now: NOW });
  assertEquals((plan.rows[0] as any).insertData.created_at, T0);
  assertEquals("updated_at" in (plan.rows[0] as any).insertData, false);
});

Deno.test("RS07: a row restored with original timestamps is KEEP in the next preview (regression F-RS07-02)", () => {
  const backup = { players: [player("p-1")] };
  const restoredWithOriginal = { players: [player("p-1")] };
  const keep = buildRestoreRowPlan({ backupData: backup, targetData: restoredWithOriginal, tableNames: ["players"], targetTeamId: team, now: NOW });
  assertEquals(keep.counts, { insert: 0, update: 0, keep: 1, conflict: 0, blocked: 0, review: 0, skip: 0, relink: 0 });
  const restoredOldWay = { players: [player("p-1", { created_at: "2026-12-07T18:18:11.885415+00:00", updated_at: "2026-12-07T18:18:11.885415+00:00" })] };
  const blocked = buildRestoreRowPlan({ backupData: backup, targetData: restoredOldWay, tableNames: ["players"], targetTeamId: team, now: NOW });
  assertEquals(blocked.rows[0].reason, "PROTECTED_FIELD");
});

Deno.test("RS07: future or inconsistent backup timestamps block the INSERT", () => {
  for (const extra of [
    { created_at: "2099-01-01T00:00:00Z", updated_at: "2099-01-01T00:00:00Z" },
    { updated_at: "2099-01-01T00:00:00Z" },
    { created_at: "2026-12-07T10:00:00Z", updated_at: "2026-12-06T10:00:00Z" },
    { created_at: "kein-datum" },
    { created_at: 12345 },
  ]) {
    const plan = buildRestoreRowPlan({ backupData: { players: [player("p-1", extra)] }, targetData: { players: [] }, tableNames: ["players"], targetTeamId: team, now: NOW });
    assertEquals(plan.rows[0].reason, "BACKUP_TIMESTAMP_INVALID", JSON.stringify(extra));
    assertEquals("insertData" in plan.rows[0], false);
  }
});
