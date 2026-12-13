// E24 Paket 3b: Foto nach einem Mannschaftswechsel mitnehmen (DEV-Quelle; Bereitstellung ist ein eigener Schritt).
// Aufruf durch die App direkt nach e24_transfer_players mit { batch_id }.
// Rechte: nur Vereinsadmin bzw. Superadmin im Vereinskontext des Wechsels (can_manage_club_context).
// Der Speicher erlaubt Fotos nur Mitgliedern der jeweiligen Mannschaft; deshalb verschiebt dieser Dienst
// mit Dienstrechten, aber nur für Wechsel, deren heutiger Stand noch genau dem Wechsel entspricht.
import { createClient } from "npm:@supabase/supabase-js@2";
import { planPhotoMove, latestOutgoing, isAlreadyExists, type PlayerRow, type TransferRow } from "./photo-move-plan.ts";

const BUCKET = "player-photos";
const corsOrigins = new Set(["https://dev.kadassist.de", "https://kadassist.de"]);
function headers(req: Request) {
  const origin = req.headers.get("Origin") || "";
  return {
    ...(corsOrigins.has(origin) ? { "Access-Control-Allow-Origin": origin } : {}),
    "Vary": "Origin",
    "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
    "Access-Control-Allow-Methods": "POST, OPTIONS",
    "Content-Type": "application/json",
    "Cache-Control": "no-store",
  };
}
function reply(req: Request, body: unknown, status = 200) {
  return new Response(JSON.stringify(body), { status, headers: headers(req) });
}
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { status: 200, headers: headers(req) });
  if (req.method !== "POST") return reply(req, { error: "Nur POST ist zulässig." }, 405);
  try {
    const url = Deno.env.get("SUPABASE_URL") || "";
    let anon = Deno.env.get("SUPABASE_ANON_KEY") || "";
    const publishableRaw = Deno.env.get("SUPABASE_PUBLISHABLE_KEYS") || "";
    if (!anon && publishableRaw) {
      try { anon = JSON.parse(publishableRaw).default || ""; } catch { /* unten geprüft */ }
    }
    const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") || "";
    if (!url || !anon || !serviceRoleKey) return reply(req, { error: "Der Dienst ist nicht eingerichtet." }, 500);
    const auth = req.headers.get("Authorization");
    if (!auth?.startsWith("Bearer ")) return reply(req, { error: "Anmeldung erforderlich." }, 401);
    const user = createClient(url, anon, { global: { headers: { Authorization: auth } }, auth: { persistSession: false, autoRefreshToken: false } });
    const { data: authData, error: authError } = await user.auth.getUser();
    if (authError || !authData.user) return reply(req, { error: "Anmeldung konnte nicht geprüft werden." }, 401);

    let body: any;
    try { body = await req.json(); } catch { return reply(req, { error: "Ungültige Anfrage." }, 400); }
    const batchId = String(body?.batch_id || "");
    if (!UUID.test(batchId)) return reply(req, { error: "Ungültige Anfrage." }, 400);

    const admin = createClient(url, serviceRoleKey, { auth: { persistSession: false, autoRefreshToken: false } });
    const { data: transfers, error: tError } = await admin.from("player_team_transfers")
      .select("id,batch_id,club_id,from_player_id,from_team_id,to_player_id,to_team_id").eq("batch_id", batchId);
    if (tError) return reply(req, { error: "Der Wechsel konnte nicht gelesen werden." }, 500);
    if (!transfers?.length) return reply(req, { error: "Wechsel nicht gefunden." }, 404);
    const clubIds = new Set(transfers.map((t: any) => String(t.club_id)));
    if (clubIds.size !== 1) return reply(req, { error: "Wechsel nicht gefunden." }, 404);
    const clubId = [...clubIds][0];
    // Rechteprüfung mit den Rechten des Aufrufers (gleiche Regel wie beim Wechsel selbst).
    const { data: allowed, error: rightsError } = await user.rpc("can_manage_club_context", { p_club_id: clubId });
    if (rightsError) return reply(req, { error: "Die Berechtigung konnte nicht geprüft werden." }, 500);
    if (allowed !== true) return reply(req, { error: "Wechsel nicht gefunden." }, 404);

    const playerIds = [...new Set(transfers.flatMap((t: any) => [t.from_player_id, t.to_player_id]).filter(Boolean).map(String))];
    const fromIds = [...new Set(transfers.map((t: any) => t.from_player_id).filter(Boolean).map(String))];
    const [{ data: players, error: pError }, { data: outgoing, error: oError }] = await Promise.all([
      admin.from("players").select("id,team_id,active,photo_path").in("id", playerIds),
      admin.from("player_team_transfers").select("id,from_player_id,transferred_at").in("from_player_id", fromIds),
    ]);
    if (pError || oError) return reply(req, { error: "Die Spieler konnten nicht gelesen werden." }, 500);
    const byId = new Map((players || []).map((p: any) => [String(p.id), p as PlayerRow]));
    const latest = latestOutgoing((outgoing || []) as any[]);

    const moved: string[] = [], skipped: { player_id: string | null; reason: string }[] = [], failed: string[] = [];
    for (const t of transfers as TransferRow[]) {
      const plan = planPhotoMove(t, byId.get(String(t.from_player_id)), byId.get(String(t.to_player_id)), latest.get(String(t.from_player_id)));
      if (plan.action === "skip") { skipped.push({ player_id: t.to_player_id, reason: plan.reason }); continue; }
      // 1. Kopieren (existiert das Ziel schon, war ein früherer Versuch bis hierhin erfolgreich).
      const { error: copyError } = await admin.storage.from(BUCKET).copy(plan.source, plan.target);
      if (copyError && !isAlreadyExists(copyError)) { failed.push(plan.toPlayerId); continue; }
      // 2. Neuer Eintrag zeigt auf das Foto; 3. bisheriger Eintrag gibt es ab (nur wenn unverändert).
      const { error: toError } = await admin.from("players").update({ photo_path: plan.target, photo_data: null }).eq("id", plan.toPlayerId).eq("active", true);
      if (toError) { failed.push(plan.toPlayerId); continue; }
      const { error: fromError } = await admin.from("players").update({ photo_path: null }).eq("id", plan.fromPlayerId).eq("photo_path", plan.source);
      if (fromError) { failed.push(plan.toPlayerId); continue; }
      // 4. Keine Doppelablage: Quelle und ein ersetztes altes Foto des Zieleintrags entfernen.
      const remove = [plan.source, ...(plan.replaced ? [plan.replaced] : [])];
      const { error: removeError } = await admin.storage.from(BUCKET).remove(remove);
      if (removeError) console.warn("E24 Foto: Aufräumen unvollständig", plan.transferId);
      moved.push(plan.toPlayerId);
    }
    return reply(req, { batch_id: batchId, moved, skipped, failed }, failed.length ? 207 : 200);
  } catch (e) {
    console.error("E24 Foto: unerwarteter Fehler", e instanceof Error ? e.message : String(e));
    return reply(req, { error: "Das Foto konnte nicht übernommen werden." }, 500);
  }
});
