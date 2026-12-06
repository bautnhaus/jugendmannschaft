import { assertEquals, assertMatch, assertNotEquals } from "jsr:@std/assert@1";
import { fingerprintPackage, fingerprintPreview, fingerprintTargetRows, canIssuePreviewReceipt, collectRestoreV1ActorIds } from "./restore-preview-fingerprint.ts";

Deno.test("package fingerprint is stable and SHA-256 shaped", async () => {
  const manifest = { version: 1, scope: { type: "team", id: "team-1" }, snapshot: { data: { players: [{ id: "p1" }] } } };
  const a = await fingerprintPackage(manifest);
  assertEquals(a, await fingerprintPackage(manifest));
  assertMatch(a, /^[0-9a-f]{64}$/);
});

Deno.test("target fingerprint ignores ordering but detects changed target values", async () => {
  const a = await fingerprintTargetRows({ players: [{ id: "p2" }, { id: "p1" }], teams: [{ id: "t1" }] });
  const b = await fingerprintTargetRows({ teams: [{ id: "t1" }], players: [{ id: "p1" }, { id: "p2" }] });
  const c = await fingerprintTargetRows({ teams: [{ id: "t1" }], players: [{ id: "p1" }, { id: "p2", name: "changed" }] });
  assertEquals(a, b);
  assertNotEquals(a, c);
});

Deno.test("preview fingerprint detects changed decisions", async () => {
  assertNotEquals(
    await fingerprintPreview({ status: "read_only_ready", summary: { additions: 0 } }),
    await fingerprintPreview({ status: "read_only_ready", summary: { additions: 1 } }),
  );
});


Deno.test("receipt eligibility remains limited to explicit DB-only asset exclusion", () => {
  const base = {
    previewStatus: "read_only_ready",
    complete: true,
    rowPlan: { status: "ready", counts: { conflict: 0, blocked: 0 } },
    tableConflicts: 0,
    actorGate: "not_applicable",
  };
  assertEquals(canIssuePreviewReceipt({ ...base, assetsGate: "excluded_db_only_restore" }), true);
  assertEquals(canIssuePreviewReceipt({ ...base, assetsGate: "deferred_not_restored_or_verified_by_preview" }), false);
});

Deno.test("actor gate ignores references in blocked tables but checks V1 write tables", () => {
  const ids = collectRestoreV1ActorIds({
    training_trainers: [{ user_id: "11111111-1111-4111-8111-111111111111" }],
    matchday_trainers: [{ user_id: "22222222-2222-4222-8222-222222222222" }],
    players: [{ id: "p1", created_by: "33333333-3333-4333-8333-333333333333" }],
  }, ["training_trainers", "matchday_trainers", "players"], new Set(["positions", "players", "seasons", "training_series", "trainings", "matchdays"]));
  assertEquals([...ids], ["33333333-3333-4333-8333-333333333333"]);
});
