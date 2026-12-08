import { assertEquals } from "jsr:@std/assert@1";
import { validateRestoreApplyPlan } from "./restore-apply-contract.ts";

const team = "11111111-1111-4111-8111-111111111111";
const player = "22222222-2222-4222-8222-222222222222";

function plan(overrides = {}) {
  return {
    status: "manual_review",
    targetTeamId: team,
    policy: "same-team-merge-never-delete-v1",
    deleteCount: 0,
    counts: { insert: 1, update: 0, keep: 0, conflict: 0, blocked: 0, review: 1 },
    rows: [{
      table: "players",
      identity: { id: player },
      operation: "insert",
      status: "manual_review",
      reason: "MISSING_ALLOWED_ROW",
      insertData: { id: player, team_id: team, name: "Test", active: true },
    }],
    ...overrides,
  };
}

Deno.test("Apply plan accepts exact, explicitly confirmed insert projection", () => {
  const result = validateRestoreApplyPlan({
    plan: plan(),
    targetTeamId: team,
    confirmedRowKeys: ["players:" + player],
  });
  assertEquals(result.ok, true);
  if (result.ok) {
    assertEquals(result.writeCount, 1);
    assertEquals(result.deleteCount, 0);
    assertEquals(result.operations[0].data.team_id, team);
  }
});

Deno.test("Apply plan rejects missing or extra row confirmations", () => {
  assertEquals(validateRestoreApplyPlan({ plan: plan(), targetTeamId: team }).code, "ROW_CONFIRMATION_MISMATCH");
  assertEquals(validateRestoreApplyPlan({
    plan: plan(), targetTeamId: team, confirmedRowKeys: ["players:" + player, "players:33333333-3333-4333-8333-333333333333"],
  }).code, "ROW_CONFIRMATION_MISMATCH");
});

Deno.test("Apply plan rejects client-injected fields and foreign team rebinding", () => {
  const injected = plan();
  (injected.rows[0].insertData as Record<string, unknown>).is_admin = true;
  assertEquals(validateRestoreApplyPlan({
    plan: injected, targetTeamId: team, confirmedRowKeys: ["players:" + player],
  }).code, "INSERT_FIELD_NOT_ALLOWED");

  const foreign = plan();
  foreign.rows[0].insertData.team_id = "33333333-3333-4333-8333-333333333333";
  assertEquals(validateRestoreApplyPlan({
    plan: foreign, targetTeamId: team, confirmedRowKeys: ["players:" + player],
  }).code, "INSERT_SCOPE_OR_ID_MISMATCH");
});

Deno.test("Apply plan rejects updates to fields outside the explicit update allowlist", () => {
  const updatePlan = plan({
    counts: { insert: 0, update: 1, keep: 0, conflict: 0, blocked: 0, review: 1 },
    rows: [{
      table: "players", identity: { id: player }, operation: "update_newer", status: "manual_review",
      updateFields: ["active"], updateData: { active: false },
      expectedCurrent: { id: player, team_id: team, updated_at: "2026-01-01T00:00:00Z", name: "Test", first_name: null, last_name: null, birth_year: null, preferred_foot: null, level: null, notes: null },
    }],
  });
  assertEquals(validateRestoreApplyPlan({
    plan: updatePlan, targetTeamId: team, confirmedRowKeys: ["players:" + player],
  }).code, "UPDATE_FIELD_NOT_ALLOWED");
});

Deno.test("Apply plan rejects deletes, conflicts, blocked core rows and non-core writes", () => {
  assertEquals(validateRestoreApplyPlan({
    plan: plan({ deleteCount: 1 }), targetTeamId: team, confirmedRowKeys: ["players:" + player],
  }).code, "DELETE_OPERATION_FORBIDDEN");

  const conflict = plan({
    status: "manual_review",
    counts: { insert: 0, update: 0, keep: 0, conflict: 1, blocked: 0, review: 1 },
    rows: [{
      table: "players", identity: { id: player }, operation: "conflict", status: "manual_review",
      resolution: "KEEP_CURRENT_SKIP_BACKUP",
    }],
  });
  const conflictResult = validateRestoreApplyPlan({ plan: conflict, targetTeamId: team });
  assertEquals(conflictResult.ok, true);
  if (conflictResult.ok) assertEquals(conflictResult.writeCount, 0);

  const otherTable = plan({
    rows: [{ table: "training_players", identity: { id: player }, operation: "insert", status: "manual_review" }],
  });
  assertEquals(validateRestoreApplyPlan({
    plan: otherTable, targetTeamId: team, confirmedRowKeys: ["training_players:" + player],
  }).code, "TABLE_OUTSIDE_V1_WRITE_SCOPE");
  // Schritt 4: Nominierungen brauchen die Identität (matchday_id, player_id).
  assertEquals(validateRestoreApplyPlan({
    plan: plan({ rows: [{ table: "matchday_players", identity: { id: player }, operation: "insert", status: "manual_review" }] }),
    targetTeamId: team, confirmedRowKeys: ["matchday_players:" + player],
  }).code, "ROW_IDENTITY_INVALID");

  // Restore V2 Schritt 2: Anwesenheit braucht die Identität (training_id, player_id).
  const attendanceWithId = plan({
    rows: [{ table: "attendance", identity: { id: player }, operation: "insert", status: "manual_review" }],
  });
  assertEquals(validateRestoreApplyPlan({
    plan: attendanceWithId, targetTeamId: team, confirmedRowKeys: ["attendance:" + player],
  }).code, "ROW_IDENTITY_INVALID");
});

Deno.test("Apply plan accepts only explicit non-core exclusions and never counts them as writes", () => {
  const blocked = plan({
    status: "blocked",
    counts: { insert: 0, update: 0, keep: 0, conflict: 0, blocked: 1, review: 0 },
    rows: [{
      table: "attendance", identity: null, operation: "blocked", status: "blocked",
      reason: "TABLE_NOT_IN_CORE_V1_WRITE_SCOPE",
    }],
  });
  const result = validateRestoreApplyPlan({ plan: blocked, targetTeamId: team });
  assertEquals(result.ok, true);
  if (result.ok) {
    assertEquals(result.writeCount, 0);
    assertEquals(result.deleteCount, 0);
  }
});

Deno.test("Apply plan rejects mismatched counts and target team", () => {
  assertEquals(validateRestoreApplyPlan({
    plan: plan(), targetTeamId: "33333333-3333-4333-8333-333333333333",
    confirmedRowKeys: ["players:" + player],
  }).code, "PLAN_TARGET_MISMATCH");

  const wrongCounts = plan({ counts: { insert: 2, update: 0, keep: 0, conflict: 0, blocked: 0, review: 2 } });
  assertEquals(validateRestoreApplyPlan({
    plan: wrongCounts, targetTeamId: team, confirmedRowKeys: ["players:" + player],
  }).code, "PLAN_COUNTS_MISMATCH");
});


Deno.test("Apply plan requires exact expected target snapshot for update operations", () => {
  const validExpected = {
    id: player, team_id: team, updated_at: "2026-01-01T00:00:00Z",
    name: "Test", first_name: null, last_name: null, birth_year: null,
    preferred_foot: null, level: null, notes: null,
  };
  const makeUpdate = (expectedCurrent: unknown) => plan({
    counts: { insert: 0, update: 1, keep: 0, conflict: 0, blocked: 0, review: 1 },
    rows: [{
      table: "players", identity: { id: player }, operation: "update_newer", status: "manual_review",
      updateFields: ["name"], updateData: { name: "New name" }, expectedCurrent,
    }],
  });
  assertEquals(validateRestoreApplyPlan({
    plan: makeUpdate(validExpected), targetTeamId: team, confirmedRowKeys: ["players:" + player],
  }).ok, true);
  assertEquals(validateRestoreApplyPlan({
    plan: makeUpdate({ ...validExpected, team_id: "33333333-3333-4333-8333-333333333333" }),
    targetTeamId: team, confirmedRowKeys: ["players:" + player],
  }).code, "UPDATE_EXPECTED_STATE_INVALID");
  assertEquals(validateRestoreApplyPlan({
    plan: makeUpdate(null), targetTeamId: team, confirmedRowKeys: ["players:" + player],
  }).code, "UPDATE_EXPECTED_STATE_INVALID");
});
