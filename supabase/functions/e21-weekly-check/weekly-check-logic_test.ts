import { parseResult, requestOk, run, secretMatches } from "./weekly-check-logic.ts";

function eq(a: unknown, b: unknown) {
  if (JSON.stringify(a) !== JSON.stringify(b)) throw new Error(`erwartet ${JSON.stringify(b)}, erhalten ${JSON.stringify(a)}`);
}
const KEY = "x".repeat(32);

Deno.test("Schlüssel: richtig, falsch, zu kurz, fehlt", () => {
  eq(secretMatches(KEY, KEY), true);
  eq(secretMatches(KEY + "y", KEY), false);
  eq(secretMatches("y".repeat(32), KEY), false);
  eq(secretMatches("kurz", "kurz"), false);
  eq(secretMatches(null, KEY), false);
  eq(secretMatches(KEY, undefined), false);
});

Deno.test("Anfrage: nur leeres Objekt", () => {
  eq(requestOk({}), true);
  eq(requestOk({ mode: "live" }), false);
  eq(requestOk([]), false);
  eq(requestOk(null), false);
});

Deno.test("Ergebnis: nur zwei Ja/Nein-Werte", () => {
  eq(parseResult({ faellig: true, unklar: false }), { faellig: true, unklar: false });
  eq(parseResult({ faellig: 1, unklar: false }), null);
  eq(parseResult({ faellig: true }), null);
  eq(parseResult({ faellig: true, unklar: false, konto: 3 }), null);
  eq(parseResult(null), null);
});

Deno.test("Ablauf: Antwort enthält nur ja/nein", async () => {
  eq(await run(async () => ({ faellig: false, unklar: true })), { status: 200, body: { faellig: false, unklar: true } });
});

Deno.test("Ablauf: Fehler der Datenbank → 500 ohne Details", async () => {
  const out = await run(async () => { throw new Error("geheim"); });
  eq(out.status, 500);
  eq(JSON.stringify(out.body).includes("geheim"), false);
});

Deno.test("Ablauf: ungültiges Ergebnis → 500", async () => {
  eq((await run(async () => ({ counts: { konto_faellig: 1 } }))).status, 500);
});
