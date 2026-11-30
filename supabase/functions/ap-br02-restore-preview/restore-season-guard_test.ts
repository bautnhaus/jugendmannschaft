import { evaluateSeasonRestore } from "../../../src/backup/restore-season-guard.js";

const season = (id: string, is_active = false, name = id) => ({
  id, team_id: "team-a", name, is_active
});
const audit = (season_id: string) => ({ season_id });
const check = (input: Record<string, unknown>): any => (evaluateSeasonRestore as any)({ targetTeamId: "team-a", ...input });

Deno.test("RS05.12 inactive season can be inserted without closure audit", () => {
  const result = check({
    backupSeasons: [season("s-old")],
    targetSeasons: []
  });
  if (result.status !== "ready" || result.insertCount !== 1) throw new Error(JSON.stringify(result));
});

Deno.test("RS05.12 active season can be inserted when target has no active season", () => {
  const result = check({
    backupSeasons: [season("s-active", true)],
    targetSeasons: []
  });
  if (result.status !== "ready" || result.insertCount !== 1) throw new Error(JSON.stringify(result));
});

Deno.test("RS05.12 active backup season is blocked when target already has another active season", () => {
  const result = check({
    backupSeasons: [season("s-backup", true)],
    targetSeasons: [season("s-target", true)]
  });
  if (result.status !== "blocked" || result.reason !== "TARGET_ACTIVE_SEASON_ALREADY_EXISTS") throw new Error(JSON.stringify(result));
});

Deno.test("RS05.12 multiple active seasons in backup are blocked", () => {
  const result = check({
    backupSeasons: [season("s1", true), season("s2", true)]
  });
  if (result.status !== "blocked" || result.reason !== "BACKUP_MULTIPLE_ACTIVE_SEASONS") throw new Error(JSON.stringify(result));
});

Deno.test("RS05.12 multiple active seasons in target are blocked", () => {
  const result = check({
    backupSeasons: [season("s1")],
    targetSeasons: [season("t1", true), season("t2", true)]
  });
  if (result.status !== "blocked" || result.reason !== "TARGET_MULTIPLE_ACTIVE_SEASONS") throw new Error(JSON.stringify(result));
});

Deno.test("RS05.12 season with backup closure audit is not restorable", () => {
  const result = check({
    backupSeasons: [season("s-closed")],
    backupClosureAudit: [audit("s-closed")]
  });
  if (result.status !== "blocked" || result.reason !== "SEASON_CLOSURE_AUDIT_NOT_RESTORABLE") throw new Error(JSON.stringify(result));
});

Deno.test("RS05.12 active season with backup closure audit is inconsistent and blocked", () => {
  const result = check({
    backupSeasons: [season("s-closed", true)],
    backupClosureAudit: [audit("s-closed")]
  });
  if (result.status !== "blocked" || result.reason !== "BACKUP_ACTIVE_SEASON_HAS_CLOSURE_AUDIT") throw new Error(JSON.stringify(result));
});

Deno.test("RS05.12 existing season is kept and never updated", () => {
  const result = check({
    backupSeasons: [season("s-existing", false, "Changed name")],
    targetSeasons: [season("s-existing", false, "Original name")]
  });
  if (result.status !== "ready" || result.keepCount !== 1 || result.decisions[0].operation !== "keep") throw new Error(JSON.stringify(result));
});

Deno.test("RS05.12 same-team season name collision is surfaced, not renamed", () => {
  const result = check({
    backupSeasons: [season("s-new", false, "2026/2027")],
    targetSeasons: [season("s-existing", false, "2026/2027")]
  });
  if (result.status !== "ready" || result.conflictCount !== 1 || result.decisions[0].reason !== "SEASON_NAME_UNIQUE_COLLISION") throw new Error(JSON.stringify(result));
});

Deno.test("RS05.12 partial backup without season_history creates no seasons", () => {
  const result = check({
    backupSeasons: [season("s1", true)],
    targetSeasons: [],
    seasonHistorySelected: false
  });
  if (result.status !== "ready" || result.insertCount !== 0 || result.decisions.length !== 0) throw new Error(JSON.stringify(result));
});

Deno.test("RS05.12 invalid input fails closed", () => {
  const result = check({ backupSeasons: [{ id: "s1", team_id: "team-a", name: "x", is_active: "true" as any }] });
  if (result.status !== "blocked" || result.reason !== "SEASON_ROW_INVALID") throw new Error(JSON.stringify(result));
});


Deno.test("RS05.12 foreign-team season rows are rejected", () => {
  const result = check({
    backupSeasons: [{ ...season("foreign"), team_id: "team-b" }]
  });
  if (result.status !== "blocked" || result.reason !== "SEASON_TEAM_SCOPE_MISMATCH") throw new Error(JSON.stringify(result));
});


Deno.test("RS05.13 target active season with closure audit is blocked", () => {
  const result = check({
    backupSeasons: [season("s-backup")],
    targetSeasons: [season("s-target", true)],
    targetClosureAudit: [audit("s-target")]
  });
  if (result.status !== "blocked" || result.reason !== "TARGET_ACTIVE_SEASON_HAS_CLOSURE_AUDIT") throw new Error(JSON.stringify(result));
});

Deno.test("RS05.13 active backup season with target closure audit is blocked", () => {
  const result = check({
    backupSeasons: [season("s-backup", true)],
    targetClosureAudit: [audit("s-backup")]
  });
  if (result.status !== "blocked" || result.reason !== "BACKUP_ACTIVE_SEASON_HAS_TARGET_CLOSURE_AUDIT") throw new Error(JSON.stringify(result));
});
