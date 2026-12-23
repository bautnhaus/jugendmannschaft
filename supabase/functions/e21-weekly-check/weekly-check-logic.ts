// E21 Wochenprüfung: Prüfung ohne Netzwerk (testbar). Die Edge Function index.ts ruft damit die
// Datenbank-Funktion public.e21_weekly_check() auf. Es wird nur gezählt, nichts gelöscht.

export type Result = { faellig: boolean; unklar: boolean };

/** Vergleich in konstanter Zeit; der hinterlegte Schlüssel muss mindestens 32 Zeichen haben. */
export function secretMatches(given: string | null, expected: string | undefined): boolean {
  if (!expected || expected.length < 32 || !given) return false;
  const a = new TextEncoder().encode(given), b = new TextEncoder().encode(expected);
  let diff = a.length ^ b.length;
  for (let i = 0; i < b.length; i++) diff |= (a[i] ?? 0) ^ b[i];
  return diff === 0;
}

/** Erlaubt nur ein leeres Objekt {} als Anfrage. */
export function requestOk(body: unknown): boolean {
  return !!body && typeof body === "object" && !Array.isArray(body) && Object.keys(body as object).length === 0;
}

/** Nimmt nur genau { faellig: boolean, unklar: boolean } an; alles andere gilt als Fehler (null). */
export function parseResult(data: unknown): Result | null {
  if (!data || typeof data !== "object" || Array.isArray(data)) return null;
  const d = data as Record<string, unknown>;
  if (Object.keys(d).length !== 2 || typeof d.faellig !== "boolean" || typeof d.unklar !== "boolean") return null;
  return { faellig: d.faellig, unklar: d.unklar };
}

/** Ablauf: Datenbank fragen, Ergebnis prüfen. Antwort enthält nur die beiden Ja/Nein-Werte. */
export async function run(check: () => Promise<unknown>): Promise<{ status: number; body: Record<string, unknown> }> {
  let data: unknown;
  try {
    data = await check();
  } catch (_e) {
    return { status: 500, body: { error: "Die Prüfung ist fehlgeschlagen." } };
  }
  const r = parseResult(data);
  if (!r) return { status: 500, body: { error: "Die Prüfung hat kein gültiges Ergebnis geliefert." } };
  return { status: 200, body: { faellig: r.faellig, unklar: r.unklar } };
}
