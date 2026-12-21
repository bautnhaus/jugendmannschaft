import { assertEquals } from "jsr:@std/assert@1";
import { chunk, parseRequest, run, secretMatches, type Account, type Counts, type Deps } from "./retention-accounts-logic.ts";

const S = "x".repeat(32);
const C: Counts = { konto_faellig: 2, konto_unklar: 1, profilbild_konto: 3, profilbild_verwaist: 1 };

Deno.test("Schlüssel: nur exakt gleich und mindestens 32 Zeichen", () => {
  assertEquals(secretMatches(S, S), true);
  assertEquals(secretMatches(S + "y", S), false);
  assertEquals(secretMatches(S.slice(1), S), false);
  assertEquals(secretMatches(null, S), false);
  assertEquals(secretMatches("kurz", "kurz"), false);
  assertEquals(secretMatches(S, undefined), false);
});

Deno.test("Anfrage: nur Trockenlauf oder echter Lauf mit genau vier ganzen Zahlen", () => {
  assertEquals(parseRequest({ mode: "dry_run" }), { mode: "dry_run" });
  assertEquals(parseRequest({ mode: "live", expected: C }), { mode: "live", expected: C });
  for (const bad of [null, "x", {}, { mode: "live" }, { mode: "dry_run", x: 1 }, { mode: "live", expected: null },
    { mode: "live", expected: { konto_faellig: 1 } }, { mode: "live", expected: { ...C, konto_faellig: -1 } },
    { mode: "live", expected: { ...C, profilbild_konto: 1.5 } }, { mode: "live", expected: { ...C, konto_unklar: "1" } },
    { mode: "live", expected: { ...C, mehr: 1 } }, { mode: "live", expected: [] }, { mode: "live", expected: C, x: 1 }]) {
    assertEquals(parseRequest(bad), null, JSON.stringify(bad));
  }
});

Deno.test("Blöcke zu 100", () => {
  assertEquals(chunk(Array.from({ length: 250 }, (_, i) => i)).map((c) => c.length), [100, 100, 50]);
  assertEquals(chunk([]), []);
});

function fake(opts: { accounts?: Account[]; orphans?: string[]; planFails?: boolean; failPath?: string; order?: string[] }) {
  const log = { plan: [] as unknown[], removed: [] as string[][], finish: [] as unknown[], order: opts.order ?? [] };
  const deps: Deps = {
    plan(live, expected) {
      log.plan.push({ live, expected });
      if (live && opts.planFails) return Promise.reject(new Error("abweichend"));
      return Promise.resolve(live ? { counts: C, accounts: opts.accounts, orphans: opts.orphans } : { counts: C });
    },
    remove(paths) {
      log.removed.push(paths);
      log.order.push("remove");
      return Promise.resolve(!(opts.failPath && paths.includes(opts.failPath)));
    },
    finish(accounts, accountFiles, orphans, counts, failed) {
      log.order.push("finish");
      log.finish.push({ accounts, accountFiles, orphans, counts, failed });
      return Promise.resolve({ fehler: failed });
    },
  };
  return { deps, log };
}
const A: Account[] = [{ id: "a", files: ["a/avatar-1.png", "a/avatar-2.png"] }, { id: "b", files: [] }, { id: "c", files: ["c/avatar-3.png"] }];

Deno.test("Trockenlauf löscht nichts und nennt nur Zahlen", async () => {
  const { deps, log } = fake({});
  const out = await run({ mode: "dry_run" }, deps);
  assertEquals(out, { status: 200, body: { mode: "dry_run", counts: C } });
  assertEquals(log.removed, []);
  assertEquals(log.finish, []);
});

Deno.test("Abweichende Zahl: nichts gelöscht, kein Abschluss", async () => {
  const { deps, log } = fake({ planFails: true, accounts: A });
  const out = await run({ mode: "live", expected: C }, deps);
  assertEquals(out.status, 409);
  assertEquals(log.removed, []);
  assertEquals(log.finish, []);
});

Deno.test("Erst alle Bilder, dann der Abschluss; Konto ohne Bild direkt; Antwort ohne Kennungen und Pfade", async () => {
  const { deps, log } = fake({ accounts: A, orphans: ["x/avatar-9.png"] });
  const out = await run({ mode: "live", expected: C }, deps);
  assertEquals(out.status, 200);
  assertEquals(log.order, ["remove", "remove", "remove", "finish"]);
  assertEquals(log.finish, [{ accounts: ["a", "b", "c"], accountFiles: 3, orphans: ["x/avatar-9.png"], counts: C, failed: 0 }]);
  const text = JSON.stringify(out.body);
  for (const secret of ["avatar-", "\"a\"", "x/"]) assertEquals(text.includes(secret), false, secret);
});

Deno.test("Bild nicht gelöscht: Konto bleibt stehen und wird beim nächsten Lauf erneut erfasst", async () => {
  const { deps, log } = fake({ accounts: A, orphans: ["x/avatar-9.png"], failPath: "c/avatar-3.png" });
  const out = await run({ mode: "live", expected: C }, deps);
  assertEquals(out.status, 207);
  assertEquals(log.finish, [{ accounts: ["a", "b"], accountFiles: 2, orphans: ["x/avatar-9.png"], counts: C, failed: 1 }]);
});

Deno.test("Ersetzte Bilder in Blöcken zu 100; fehlgeschlagener Block wird nur gezählt", async () => {
  const orphans = Array.from({ length: 150 }, (_, i) => `x/avatar-${i}.png`);
  const { deps, log } = fake({ accounts: [], orphans, failPath: "x/avatar-120.png" });
  const out = await run({ mode: "live", expected: C }, deps);
  assertEquals(out.status, 207);
  assertEquals(log.removed.map((r) => r.length), [100, 50]);
  assertEquals(log.finish, [{ accounts: [], accountFiles: 0, orphans: orphans.slice(0, 100), counts: C, failed: 50 }]);
});
