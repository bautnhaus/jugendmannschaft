import { assertEquals, assertMatch, assertNotEquals } from "jsr:@std/assert@1";
import { fingerprintPackage, fingerprintPreview, fingerprintTargetRows } from "./restore-preview-fingerprint.ts";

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
