// E21 Wochenprüfung (Zeitplan der Löschläufe, Z-F1 A): zählt nur, löscht nichts.
// Aufruf nur von außen durch den GitHub-Ablauf „E21 Wochenprüfung“ mit dem geheimen Schlüssel im Kopf
// x-e21-retention-secret. Kein Aufruf aus der App. Bereitstellung ohne JWT-Prüfung (verify_jwt=false);
// geschützt allein durch den eigenen Schlüssel E21_WEEKLY_CHECK_SECRET (mindestens 32 Zeichen).
// Die Datenbank-Funktion public.e21_weekly_check() (nur service_role) startet die Trockenläufe und
// liefert nur {faellig, unklar}; die Anzahlen bleiben im Protokoll der Datenbank.
import { createClient } from "npm:@supabase/supabase-js@2";
import { requestOk, run, secretMatches } from "./weekly-check-logic.ts";

const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: { "Content-Type": "application/json", "Cache-Control": "no-store" } });

Deno.serve(async (req: Request) => {
  if (req.method !== "POST") return json({ error: "Nur POST ist zulässig." }, 405);
  if (!secretMatches(req.headers.get("x-e21-retention-secret"), Deno.env.get("E21_WEEKLY_CHECK_SECRET"))) {
    return json({ error: "Nicht berechtigt." }, 401);
  }
  const url = Deno.env.get("SUPABASE_URL") || "";
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") || "";
  if (!url || !serviceRoleKey) return json({ error: "Der Dienst ist nicht eingerichtet." }, 500);

  let body: unknown;
  try { body = await req.json(); } catch { return json({ error: "Ungültige Anfrage." }, 400); }
  if (!requestOk(body)) return json({ error: "Ungültige Anfrage." }, 400);

  const admin = createClient(url, serviceRoleKey, { auth: { persistSession: false, autoRefreshToken: false } });
  const out = await run(async () => {
    const { data, error } = await admin.rpc("e21_weekly_check");
    if (error) throw new Error("check");
    return data;
  });
  return json(out.body, out.status);
});
