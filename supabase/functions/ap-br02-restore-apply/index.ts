// AP-BR02 Restore Apply endpoint.
// Authenticates the actor, re-runs the read-only preview against the submitted
// package, requires the same issued receipt, then invokes the service-role-only
// atomic SQL RPC. No Storage writes; database-only six-table scope.
import { createClient } from "npm:@supabase/supabase-js@2";
import { authorizePreviewTeam } from "../ap-br02-restore-preview/restore-preview-auth.ts";

const ORIGINS = new Set(["https://dev.kadassist.de"]);
const MAX_BODY = 32 * 1024 * 1024;
const HASH = /^[0-9a-f]{64}$/;
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;

const headers = (req: Request) => ({
  ...(ORIGINS.has(req.headers.get("Origin") || "") ? { "Access-Control-Allow-Origin": req.headers.get("Origin")! } : {}),
  "Vary": "Origin",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Content-Type": "application/json",
  "Cache-Control": "no-store",
});
const reply = (req: Request, body: unknown, status = 200) =>
  new Response(JSON.stringify(body), { status, headers: headers(req) });

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { status: 200, headers: headers(req) });
  if (req.method !== "POST") return reply(req, { error: "Nur POST ist zulässig." }, 405);

  try {
    const contentLength = Number(req.headers.get("Content-Length") || 0);
    if (contentLength > MAX_BODY) return reply(req, { error_code: "REQUEST_TOO_LARGE" }, 413);
    const raw = await req.text();
    if (new TextEncoder().encode(raw).byteLength > MAX_BODY) return reply(req, { error_code: "REQUEST_TOO_LARGE" }, 413);
    let body: any;
    try { body = JSON.parse(raw); } catch { return reply(req, { error_code: "REQUEST_JSON_INVALID" }, 400); }

    const authHeader = req.headers.get("Authorization");
    if (!authHeader?.startsWith("Bearer ")) return reply(req, { error_code: "AUTH_REQUIRED" }, 401);
    if (!body?.manifest || !UUID.test(String(body.selected_team_id || "")) ||
        !UUID.test(String(body.preview_id || ""))) {
      return reply(req, { error_code: "APPLY_REQUEST_INVALID" }, 400);
    }
    const binding = body.receipt_binding;
    if (!binding || !HASH.test(String(binding.package_fingerprint || "")) ||
        !HASH.test(String(binding.preview_fingerprint || "")) ||
        !HASH.test(String(binding.target_fingerprint || "")) ||
        !Array.isArray(body.confirmed_row_keys) ||
        body.confirmed_row_keys.some((key: unknown) => typeof key !== "string")) {
      return reply(req, { error_code: "APPLY_BINDING_OR_CONFIRMATIONS_INVALID" }, 400);
    }

    const url = Deno.env.get("SUPABASE_URL") || "";
    const anon = Deno.env.get("SUPABASE_ANON_KEY") || "";
    const service = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") || "";
    if (!url || !anon || !service) return reply(req, { error_code: "APPLY_BACKEND_NOT_CONFIGURED" }, 500);

    // Authenticate and authorize before any privileged lookup or re-preview.
    const userClient = createClient(url, anon, {
      global: { headers: { Authorization: authHeader } },
      auth: { persistSession: false, autoRefreshToken: false },
    });
    const { data: authData, error: authError } = await userClient.auth.getUser();
    if (authError || !authData?.user) return reply(req, { error_code: "AUTH_INVALID" }, 401);
    const teamGrant = await userClient.rpc("is_team_admin", { p_team_id: body.selected_team_id });
    let authorized = !teamGrant.error && teamGrant.data === true;
    if (!authorized) {
      const { data: team, error: teamError } = await userClient.from("teams")
        .select("id,club_id").eq("id", body.selected_team_id).maybeSingle();
      if (teamError || !team?.club_id) return reply(req, { error_code: "TEAM_ACCESS_DENIED" }, 403);
      const clubGrant = await userClient.rpc("can_manage_club_context", { p_club_id: team.club_id });
      authorized = !clubGrant.error && clubGrant.data === true;
    }
    if (!authorized) return reply(req, { error_code: "TEAM_ACCESS_DENIED" }, 403);

    const admin = createClient(url, service, {
      auth: { persistSession: false, autoRefreshToken: false },
    });

    // A committed retry must still return its result even though the target
    // fingerprint has changed because of the successful prior Restore.
    const replay = await admin.rpc("ap_br02_get_restore_attempt_result_v1", {
      p_preview_id: body.preview_id,
      p_actor_user_id: authData.user.id,
      p_team_id: body.selected_team_id,
      p_package_fingerprint: binding.package_fingerprint,
      p_preview_fingerprint: binding.preview_fingerprint,
      p_target_fingerprint: binding.target_fingerprint,
    });
    if (replay.error) {
      console.error("AP-BR02 attempt lookup failed", replay.error);
      return reply(req, { error_code: "RESTORE_ATTEMPT_LOOKUP_FAILED" }, 500);
    }
    if (replay.data) return reply(req, replay.data);

    // Re-run the entire read-only preview with the user's JWT. The preview
    // endpoint performs package/FK/season/actor checks and stores its exact
    // server-derived plan using the internal service-role receipt RPC.
    const previewResponse = await fetch(url.replace(/\/$/, "") + "/functions/v1/ap-br02-restore-preview", {
      method: "POST",
      headers: {
        "Authorization": authHeader,
        "apikey": anon,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        selected_team_id: body.selected_team_id,
        manifest: body.manifest,
      }),
    });
    let preview: any;
    try { preview = await previewResponse.json(); } catch { preview = null; }
    if (!previewResponse.ok || !preview || preview.status !== "read_only_ready" ||
        preview.complete !== true || !preview.receipt?.preview_id || !preview.receipt_binding) {
      return reply(req, {
        error_code: "RESTORE_PREVIEW_REVALIDATION_FAILED",
        preview_error: preview?.receipt_error || preview?.error_code || null,
      }, 409);
    }

    const freshBinding = preview.receipt_binding;
    if (preview.receipt.preview_id !== body.preview_id ||
        freshBinding.package_fingerprint !== binding.package_fingerprint ||
        freshBinding.preview_fingerprint !== binding.preview_fingerprint ||
        freshBinding.target_fingerprint !== binding.target_fingerprint) {
      return reply(req, { error_code: "RESTORE_PREVIEW_STALE_OR_CHANGED" }, 409);
    }

    const applied = await admin.rpc("ap_br02_apply_restore_preview_receipt_v1", {
      p_preview_id: body.preview_id,
      p_actor_user_id: authData.user.id,
      p_team_id: body.selected_team_id,
      p_package_fingerprint: freshBinding.package_fingerprint,
      p_preview_fingerprint: freshBinding.preview_fingerprint,
      p_target_fingerprint: freshBinding.target_fingerprint,
      p_confirmed_row_keys: body.confirmed_row_keys,
    });
    if (applied.error || !applied.data) {
      console.error("AP-BR02 atomic Apply failed", applied.error);
      return reply(req, {
        error_code: "RESTORE_APPLY_FAILED",
        // Return a stable code only; do not expose SQL details or payload values.
        database_code: String(applied.error?.message || "").match(/RESTORE_[A-Z0-9_]+/)?.[0] || null,
      }, 409);
    }
    return reply(req, applied.data);
  } catch (error) {
    console.error("AP-BR02 restore apply endpoint failed", error);
    return reply(req, { error_code: "RESTORE_APPLY_INTERNAL_ERROR" }, 500);
  }
});
