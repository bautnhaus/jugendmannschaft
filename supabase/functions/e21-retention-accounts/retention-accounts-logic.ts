// E21 Paket L7: Ablauf des Kontolaufs ohne Netzwerk (testbar). Die Edge Function index.ts verbindet
// ihn mit der Datenbank (Plan/Abschluss) und dem Dateispeicher (Profilbilder löschen).

export type Counts = { konto_faellig: number; konto_unklar: number; profilbild_konto: number; profilbild_verwaist: number };
export type Account = { id: string; files: string[] };
export type Request =
  | { mode: "dry_run" }
  | { mode: "live"; expected: Counts };

export interface Deps {
  plan(live: boolean, expected: Counts | null): Promise<{ counts: Counts; accounts?: Account[]; orphans?: string[] }>;
  remove(paths: string[]): Promise<boolean>;
  finish(accounts: string[], accountFiles: number, orphans: string[], counts: Counts, failed: number): Promise<unknown>;
}

export const BATCH = 100;
const COUNT_KEYS = ["konto_faellig", "konto_unklar", "profilbild_konto", "profilbild_verwaist"] as const;

/** Vergleich in konstanter Zeit; der hinterlegte Schlüssel muss mindestens 32 Zeichen haben. */
export function secretMatches(given: string | null, expected: string | undefined): boolean {
  if (!expected || expected.length < 32 || !given) return false;
  const a = new TextEncoder().encode(given), b = new TextEncoder().encode(expected);
  let diff = a.length ^ b.length;
  for (let i = 0; i < b.length; i++) diff |= (a[i] ?? 0) ^ b[i];
  return diff === 0;
}

/** Erlaubt nur { mode: "dry_run" } oder { mode: "live", expected: { konto_faellig, konto_unklar, profilbild_konto, profilbild_verwaist } }. */
export function parseRequest(body: unknown): Request | null {
  if (!body || typeof body !== "object") return null;
  const b = body as Record<string, unknown>;
  if (b.mode === "dry_run" && Object.keys(b).length === 1) return { mode: "dry_run" };
  if (b.mode !== "live" || Object.keys(b).length !== 2) return null;
  const e = b.expected as Record<string, unknown> | null;
  if (!e || typeof e !== "object" || Array.isArray(e)) return null;
  if (Object.keys(e).length !== COUNT_KEYS.length) return null;
  for (const k of COUNT_KEYS) {
    const v = e[k];
    if (typeof v !== "number" || !Number.isInteger(v) || v < 0) return null;
  }
  return {
    mode: "live",
    expected: {
      konto_faellig: e.konto_faellig as number, konto_unklar: e.konto_unklar as number,
      profilbild_konto: e.profilbild_konto as number, profilbild_verwaist: e.profilbild_verwaist as number,
    },
  };
}

export function chunk<T>(items: T[], size = BATCH): T[][] {
  const out: T[][] = [];
  for (let i = 0; i < items.length; i += size) out.push(items.slice(i, i + size));
  return out;
}

/**
 * Trockenlauf: nur zählen. Echter Lauf: Plan nur mit den freigegebenen Zahlen (sonst bricht die
 * Datenbank ab und es wird nichts gelöscht), dann je Konto erst alle Profilbilder löschen, dann im
 * Abschluss das Konto (L7-F6). Schlägt das Löschen eines Bildes fehl, bleibt das Konto stehen und
 * wird beim nächsten Lauf erneut erfasst. Ersetzte Bilder werden in Blöcken gelöscht.
 * Die Antwort enthält nur Anzahlen, keine Kennungen oder Pfade.
 */
export async function run(req: Request, deps: Deps): Promise<{ status: number; body: Record<string, unknown> }> {
  if (req.mode === "dry_run") {
    const p = await deps.plan(false, null);
    return { status: 200, body: { mode: "dry_run", counts: p.counts } };
  }
  let p;
  try {
    p = await deps.plan(true, req.expected);
  } catch (_e) {
    return { status: 409, body: { error: "Die Anzahl weicht von der Freigabe ab oder der Plan ist fehlgeschlagen. Es wurde nichts gelöscht." } };
  }
  const accounts = p.accounts ?? [], orphans = p.orphans ?? [];
  const doneAccounts: string[] = [], doneOrphans: string[] = [];
  let doneFiles = 0, failed = 0;
  for (const a of accounts) {
    let ok = true, removed = 0;
    for (const part of chunk(a.files)) {
      if (await deps.remove(part)) removed += part.length; else { ok = false; failed += part.length; }
    }
    doneFiles += removed;
    if (ok) doneAccounts.push(a.id);
  }
  for (const part of chunk(orphans)) {
    if (await deps.remove(part)) doneOrphans.push(...part); else failed += part.length;
  }
  const result = await deps.finish(doneAccounts, doneFiles, doneOrphans, p.counts, failed);
  return { status: failed > 0 ? 207 : 200, body: { mode: "live", counts: p.counts, result } };
}
