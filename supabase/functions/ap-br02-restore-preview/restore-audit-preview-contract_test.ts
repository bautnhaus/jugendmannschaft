import { assertEquals } from "jsr:@std/assert@1";
import { PREVIEW_PARENT_REFS, resolvePreviewReadClosure, validateBackupTeamClosure } from "./restore-preview-contract.js";
import { buildRestoreRowPlan } from "./restore-row-plan.js";

const team = "11111111-1111-4111-8111-111111111111";
const suspension = "22222222-2222-4222-8222-222222222222";
const exception = "33333333-3333-4333-8333-333333333333";
const audit = "44444444-4444-4444-8444-444444444444";

Deno.test("audit preview closure includes the declared parent tables", () => {
  const closure = resolvePreviewReadClosure([
    "training_behavior_event_audit",
    "training_suspension_audit",
    "matchday_early_suspension_reset_audit",
    "matchday_nomination_reminder_audit",
  ]);
  for (const table of [
    "training_behavior_events",
    "training_suspensions",
    "training_suspension_exceptions",
    "matchday_early_suspension_resets",
    "matchday_nomination_reminders",
  ]) assertEquals(closure.has(table), true);
  assertEquals(PREVIEW_PARENT_REFS.training_suspension_audit.map(ref => ref.field), ["suspension_id", "exception_id"]);
});

Deno.test("exception-only suspension audit rows are scoped through their exception parent", () => {
  const result = validateBackupTeamClosure({
    teamId: team,
    selectedTables: ["training_suspension_audit"],
    backupData: { training_suspension_audit: [{ id: audit, suspension_id: null, exception_id: exception }] },
    targetRows: {
      training_suspension_exceptions: [{ id: exception, team_id: team, suspension_id: suspension }],
      training_suspensions: [{ id: suspension, team_id: team }],
    },
  });
  assertEquals(result.ok, true);
});

Deno.test("audit rows with an out-of-scope parent are rejected", () => {
  const result = validateBackupTeamClosure({
    teamId: team,
    selectedTables: ["training_suspension_audit", "training_suspension_exceptions"],
    backupData: {
      training_suspension_audit: [{ id: audit, suspension_id: null, exception_id: exception }],
      training_suspension_exceptions: [{
        id: exception, team_id: "55555555-5555-4555-8555-555555555555", suspension_id: suspension,
      }],
    },
    targetRows: { training_suspensions: [{ id: suspension, team_id: team }] },
  });
  assertEquals(result.ok, false);
});

Deno.test("audit history remains blocked from restore writes", () => {
  const plan = buildRestoreRowPlan({
    backupData: { training_suspension_audit: [{ id: audit, suspension_id: suspension, exception_id: null }] },
    targetData: { training_suspension_audit: [] },
    tableNames: ["training_suspension_audit"],
    targetTeamId: team,
  });
  assertEquals(plan.counts.blocked, 1);
  assertEquals(plan.rows[0].reason, "TABLE_NOT_IN_CORE_V1_WRITE_SCOPE");
  assertEquals(plan.rows[0].operation, "blocked");
  assertEquals(plan.deleteCount, 0);
});
