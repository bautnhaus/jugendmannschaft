import { assertEquals } from "jsr:@std/assert@1";
import { PREVIEW_PARENT_REFS, resolvePreviewReadClosure, validateBackupTeamClosure, makePreviewEnvelope } from "./restore-preview-contract.js";
import { buildRestoreRowPlan } from "./restore-row-plan.js";

const team = "11111111-1111-4111-8111-111111111111";
const foreignTeam = "55555555-5555-4555-8555-555555555555";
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
        id: exception, team_id: foreignTeam, suspension_id: suspension,
      }],
    },
    targetRows: { training_suspensions: [{ id: suspension, team_id: team }] },
  });
  assertEquals(result.ok, false);
});

Deno.test("Schritt 5: Protokoll ohne vorhandenen Eintrag wird nicht ergänzt, ungültiges Protokoll blockiert", () => {
  const valid = { id: audit, suspension_id: suspension, exception_id: null, action: "created", old_values: null, new_values: {}, reason: null, changed_by: null, changed_at: "2026-11-01T10:00:00Z", changed_by_snapshot: null };
  const plan = buildRestoreRowPlan({
    backupData: { training_suspension_audit: [valid] },
    targetData: { training_suspension_audit: [], training_suspensions: [] },
    tableNames: ["training_suspension_audit"],
    targetTeamId: team,
  });
  assertEquals(plan.rows[0].operation, "skip");
  assertEquals(plan.rows[0].reason, "DISCIPLINE_PARENT_NOT_RESTORED");
  assertEquals(plan.deleteCount, 0);
  const invalid = buildRestoreRowPlan({
    backupData: { training_suspension_audit: [{ id: audit, suspension_id: suspension, exception_id: exception }] },
    targetData: { training_suspension_audit: [] },
    tableNames: ["training_suspension_audit"],
    targetTeamId: team,
  });
  assertEquals(invalid.counts.blocked, 1);
  assertEquals(invalid.rows[0].reason, "DISCIPLINE_VALUE_INVALID");
});

Deno.test("all four audit tables reject foreign parent ancestry", () => {
  const cases = [
    {
      table: "training_behavior_event_audit",
      parentTable: "training_behavior_events",
      parentField: "event_id",
      parentRow: { id: suspension, team_id: foreignTeam },
    },
    {
      table: "training_suspension_audit",
      parentTable: "training_suspension_exceptions",
      parentField: "exception_id",
      parentRow: { id: exception, team_id: foreignTeam, suspension_id: suspension },
    },
    {
      table: "matchday_early_suspension_reset_audit",
      parentTable: "matchday_early_suspension_resets",
      parentField: "reset_id",
      parentRow: { id: suspension, team_id: foreignTeam },
    },
    {
      table: "matchday_nomination_reminder_audit",
      parentTable: "matchday_nomination_reminders",
      parentField: "reminder_id",
      parentRow: { id: suspension, team_id: foreignTeam },
    },
  ];

  for (const item of cases) {
    const result = validateBackupTeamClosure({
      teamId: team,
      selectedTables: [item.table, item.parentTable],
      backupData: {
        [item.table]: [{ id: audit, [item.parentField]: item.parentRow.id }],
        [item.parentTable]: [item.parentRow],
      },
      targetRows: {},
    });
    assertEquals(result.ok, false, item.table + " must reject foreign parent ancestry");
  }
});

Deno.test("Schritt 5: unvollständige Protokollzeilen bleiben blockiert, Ausführung bleibt im Planer aus", () => {
  const tables = [
    "training_behavior_event_audit",
    "training_suspension_audit",
    "matchday_early_suspension_reset_audit",
    "matchday_nomination_reminder_audit",
  ];
  const backupData = Object.fromEntries(tables.map(table => [table, [{ id: audit }]]));
  const targetData = Object.fromEntries(tables.map(table => [table, []]));
  const plan = buildRestoreRowPlan({
    backupData,
    targetData,
    tableNames: tables,
    targetTeamId: team,
  });

  assertEquals(plan.counts.blocked, 4);
  assertEquals(plan.counts.insert, 0);
  assertEquals(plan.counts.update, 0);
  assertEquals(plan.deleteCount, 0);
  assertEquals(plan.executionEnabled, false);
  assertEquals(plan.rows.every(row => row.operation === "blocked"), true);
  assertEquals(plan.rows.every(row => row.reason === "DISCIPLINE_VALUE_INVALID"), true);
});

Deno.test("preview envelope always reports zero writes", () => {
  const ready = makePreviewEnvelope({ scope: { scope_type: "team", scope_id: team }, rowsByTable: {} });
  const blocked = makePreviewEnvelope({
    scope: { scope_type: "team", scope_id: team },
    rowsByTable: {},
    readErrors: [{ code: "TARGET_READ_FAILED" }],
  });
  assertEquals(ready.write_count, 0);
  assertEquals(blocked.write_count, 0);
  assertEquals(ready.status, "read_only_ready");
  assertEquals(blocked.status, "blocked");
});
