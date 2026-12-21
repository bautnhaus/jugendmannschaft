// E21 Paket L7: fristgerechtes Löschen von Benutzerkonten samt Profilbildern (Speicher profile-avatars).
// Aufruf nur von außen durch den GitHub-Ablauf „E21 Kontolauf“ (L7-F7) mit dem geheimen Schlüssel im
// Kopf x-e21-retention-secret. Kein Aufruf aus der App. Bereitstellung ohne JWT-Prüfung (verify_jwt=false);
// geschützt allein durch den eigenen Schlüssel E21_RETENTION_ACCOUNTS_SECRET (mindestens 32 Zeichen).
// Ablauf und Regeln: retention-accounts-logic.ts; Fristen, Sperren und das Löschen der Konten prüft
// bzw. erledigt die Datenbank (public.e21_l7_plan / public.e21_l7_finish, nur service_role).
import { createClient } from "npm:@supabase/supabase-js@2";
import { parseRequest, run, secretMatches, type Counts } from "./retention-accounts-logic.ts";

const BUCKET = "profile-avatars";
const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { "Content-Type": "application/json", "Cache-Control": "no-store" } });

Deno.serve(async (req: Request) => {
  if (req.method !== "POST") return json({ error: "Nur POST ist zulässig." }, 405);
  if (!secretMatches(req.headers.get("x-e21-retention-secret"), Deno.env.get("E21_RETENTION_ACCOUNTS_SECRET"))) {
    return json({ error: "Nicht berechtigt." }, 401);
  }
  const url = Deno.env.get("SUPABASE_URL") || "";
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") || "";
  if (!url || !serviceRoleKey) return json({ error: "Der Dienst ist nicht eingerichtet." }, 500);

  let body: unknown;
  try { body = await req.json(); } catch { return json({ error: "Ungültige Anfrage." }, 400); }
  const parsed = parseRequest(body);
  if (!parsed) return json({ error: "Ungültige Anfrage." }, 400);

  const admin = createClient(url, serviceRoleKey, { auth: { persistSession: false, autoRefreshToken: false } });
  try {
    const out = await run(parsed, {
      async plan(live: boolean, expected: Counts | null) {
        const { data, error } = await admin.rpc("e21_l7_plan", { p_live: live, p_expected: expected });
        if (error) throw new Error("plan");
        return data;
      },
      async remove(paths: string[]) {
        const { error } = await admin.storage.from(BUCKET).remove(paths);
        return !error;
      },
      async finish(accounts: string[], accountFiles: number, orphans: string[], counts: Counts, failed: number) {
        const { data, error } = await admin.rpc("e21_l7_finish",
          { p_accounts: accounts, p_account_files: accountFiles, p_orphans: orphans, p_counts: counts, p_failed: failed });
        if (error) throw new Error("finish");
        return data;
      },
    });
    return json(out.body, out.status);
  } catch (_e) {
    return json({ error: "Der Lauf ist fehlgeschlagen. Bitte Protokoll prüfen." }, 500);
  }
});
