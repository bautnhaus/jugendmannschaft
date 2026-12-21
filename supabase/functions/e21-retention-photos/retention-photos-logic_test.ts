import { assertEquals } from "jsr:@std/assert@1";
import { chunk, parseRequest, run, secretMatches, type Counts, type Deps, type PlayerFile } from "./retention-photos-logic.ts";

const S = "x".repeat(32);
Deno.test("Schlüssel: nur exakt gleich und mindestens 32 Zeichen", () => {
  assertEquals(secretMatches(S, S), true);
  assertEquals(secretMatches(S + "y", S), false);
  assertEquals(secretMatches(S.slice(1), S), false);
  assertEquals(secretMatches(null, S), false);
  assertEquals(secretMatches("kurz", "kurz"), false);
  assertEquals(secretMatches(S, undefined), false);
});

Deno.test("Anfrage: nur Trockenlauf oder echter Lauf mit genau zwei ganzen Zahlen", () => {
  assertEquals(parseRequest({ mode: "dry_run" }), { mode: "dry_run" });
  assertEquals(parseRequest({ mode: "live", expected: { foto_datei_faellig: 2, foto_verwaist: 0 } }),
    { mode: "live", expected: { foto_datei_faellig: 2, foto_verwaist: 0 } });
  for (const bad of [null, "x", {}, { mode: "live" }, { mode: "dry_run", x: 1 }, { mode: "live", expected: null },
    { mode: "live", expected: { foto_datei_faellig: 1 } }, { mode: "live", expected: { foto_datei_faellig: -1, foto_verwaist: 0 } },
    { mode: "live", expected: { foto_datei_faellig: 1.5, foto_verwaist: 0 } }, { mode: "live", expected: { foto_datei_faellig: "1", foto_verwaist: 0 } },
    { mode: "live", expected: { foto_datei_faellig: 1, foto_verwaist: 0, mehr: 1 } }, { mode: "live", expected: [] },
    { mode: "live", expected: { foto_datei_faellig: 1, foto_verwaist: 0 }, x: 1 }]) {
    assertEquals(parseRequest(bad), null, JSON.stringify(bad));
  }
});

Deno.test("Blöcke zu 100", () => {
  assertEquals(chunk(Array.from({ length: 250 }, (_, i) => i)).map((c) => c.length), [100, 100, 50]);
  assertEquals(chunk([]), []);
});

function fake(opts: { counts: Counts; players?: PlayerFile[]; orphans?: string[]; planFails?: boolean; failPath?: string }) {
  const log = { plan: [] as unknown[], removed: [] as string[][], finish: [] as unknown[] };
  const deps: Deps = {
    plan(live, expected) {
      log.plan.push({ live, expected });
      if (live && opts.planFails) return Promise.reject(new Error("abweichend"));
      return Promise.resolve(live ? { counts: opts.counts, players: opts.players, orphans: opts.orphans } : { counts: opts.counts });
    },
    remove(paths) {
      log.removed.push(paths);
      return Promise.resolve(!(opts.failPath && paths.includes(opts.failPath)));
    },
    finish(players, orphans, counts, failed) {
      log.finish.push({ players, orphans, counts, failed });
      return Promise.resolve({ foto_fehler: failed });
    },
  };
  return { deps, log };
}
const C: Counts = { foto_datei_faellig: 2, foto_verwaist: 1 };
const P: PlayerFile[] = [{ id: "a", path: "t/a/f.jpg" }, { id: "b", path: "t/b/f.jpg" }];

Deno.test("Trockenlauf löscht nichts und nennt nur Zahlen", async () => {
  const { deps, log } = fake({ counts: C });
  const out = await run({ mode: "dry_run" }, deps);
  assertEquals(out, { status: 200, body: { mode: "dry_run", counts: C } });
  assertEquals(log.removed, []);
  assertEquals(log.finish, []);
});

Deno.test("Abweichende Zahl: nichts gelöscht, kein Abschluss", async () => {
  const { deps, log } = fake({ counts: C, planFails: true });
  const out = await run({ mode: "live", expected: { foto_datei_faellig: 3, foto_verwaist: 1 } }, deps);
  assertEquals(out.status, 409);
  assertEquals(log.removed, []);
  assertEquals(log.finish, []);
});

Deno.test("Echter Lauf: erst Dateien, dann Abschluss; Antwort ohne Pfade", async () => {
  const { deps, log } = fake({ counts: C, players: P, orphans: ["t/x/alt.jpg"] });
  const out = await run({ mode: "live", expected: C }, deps);
  assertEquals(out.status, 200);
  assertEquals(log.removed, [["t/a/f.jpg", "t/b/f.jpg"], ["t/x/alt.jpg"]]);
  assertEquals(log.finish, [{ players: P, orphans: ["t/x/alt.jpg"], counts: C, failed: 0 }]);
  assertEquals(JSON.stringify(out.body).includes(".jpg"), false);
});

Deno.test("Fehlgeschlagener Block: Verweise bleiben, Fehler gezählt", async () => {
  const { deps, log } = fake({ counts: C, players: P, orphans: ["t/x/alt.jpg"], failPath: "t/x/alt.jpg" });
  const out = await run({ mode: "live", expected: C }, deps);
  assertEquals(out.status, 207);
  assertEquals(log.finish, [{ players: P, orphans: [], counts: C, failed: 1 }]);
});

Deno.test("Echter Lauf ohne fällige Fotos: Abschluss mit leeren Listen", async () => {
  const z: Counts = { foto_datei_faellig: 0, foto_verwaist: 0 };
  const { deps, log } = fake({ counts: z, players: [], orphans: [] });
  const out = await run({ mode: "live", expected: z }, deps);
  assertEquals(out.status, 200);
  assertEquals(log.removed, []);
  assertEquals(log.finish, [{ players: [], orphans: [], counts: z, failed: 0 }]);
});
