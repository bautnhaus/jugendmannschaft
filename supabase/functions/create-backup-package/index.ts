// AP-BR02 server-authorized backup snapshot (DEV source; deployment is a separate step).
import { createClient } from "npm:@supabase/supabase-js@2";
import { zipSync, strToU8 } from "npm:fflate@0.8.2";
import { mergeAuditRowsById, isAuditParentScopeValid, isSuspensionAuditScopeValid, normalizeBackupCategories } from "./audit-export-contract.ts";
import { BACKUP_FORMAT_VERSION, MEMBERSHIP_SELECT, TRANSFER_SELECT, transferScopeFilter, isMembershipScopeValid, isTransferScopeValid, mergeTransferRowsById } from "./transfer-export-contract.ts";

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
const CATEGORIES = new Set(["team_core", "training", "matchday", "season_history", "discipline_history", "audit_history", "files_images"]);
const TEAM_TABLES: Record<string, { table: string; select: string; key?: string }> = {
  positions: { table: "positions", select: "id,team_id,name,sort_order,color,created_at" },
  players: { table: "players", select: "id,team_id,name,first_name,last_name,birth_year,preferred_foot,level,photo_data,photo_path,notes,active,created_at,updated_at" },
  player_team_memberships: { table: "player_team_memberships", select: MEMBERSHIP_SELECT },
  player_team_transfers: { table: "player_team_transfers", select: TRANSFER_SELECT },
  player_positions: { table: "player_positions", select: "player_id,position_id", key: "player_id" },
  teams: { table: "teams", select: "id,name,club_id,active,birth_cohorts,abbreviation,recommended_squad_size,created_at,updated_at" },
  seasons: { table: "seasons", select: "id,team_id,name,start_date,end_date,is_active,created_at,updated_at" },
  training_series: { table: "training_series", select: "id,team_id,start_date,end_date,start_time,duration_minutes,weekdays,location,name,created_at,updated_at" },
  trainings: { table: "trainings", select: "id,team_id,training_date,name,start_time,duration_minutes,location,status,note,series_id,overrides,season_id,created_at,updated_at" },
  attendance: { table: "attendance", select: "training_id,player_id,present", key: "training_id" },
  training_players: { table: "training_players", select: "training_id,player_id,team_number,goalkeeper", key: "training_id" },
  training_trainers: { table: "training_trainers", select: "training_id,user_id,present,created_at", key: "training_id" },
  training_responses: { table: "training_responses", select: "training_id,player_id,status,created_at", key: "training_id" },
  matchdays: { table: "matchdays", select: "id,team_id,match_date,name,opponent,location,notes,kickoff_time,duration_minutes,game_type,status,season_id,created_at,updated_at" },
  matchday_players: { table: "matchday_players", select: "matchday_id,player_id,available,team_number,goalkeeper,played", key: "matchday_id" },
  matchday_attendance: { table: "matchday_attendance", select: "matchday_id,player_id,present,updated_at", key: "matchday_id" },
  matchday_trainers: { table: "matchday_trainers", select: "matchday_id,user_id,present,created_at", key: "matchday_id" },
  matchday_recommendation_runs: { table: "matchday_recommendation_runs", select: "id,matchday_id,created_at,created_by", key: "matchday_id" },
  matchday_recommendation_players: { table: "matchday_recommendation_players", select: "recommendation_id,player_id,rank", key: "recommendation_id" },
  training_behavior_events: { table: "training_behavior_events", select: "id,team_id,season_id,training_id,training_date_snapshot,training_name_snapshot,player_id,player_name_snapshot,event_type,reason,status,awarded_by,awarded_at,voided_by,voided_at,void_reason,created_at,updated_at" },
  training_suspensions: { table: "training_suspensions", select: "id,team_id,season_id,player_id,player_name_snapshot,source_event_id,suspension_type,status,intended_matchday_id,intended_matchday_date_snapshot,intended_matchday_opponent_snapshot,served_matchday_id,served_matchday_date_snapshot,served_matchday_opponent_snapshot,created_by,created_at,served_at,expired_at,voided_by,voided_at,void_reason,manual_target_locked" },
  training_suspension_exceptions: { table: "training_suspension_exceptions", select: "id,suspension_id,team_id,team_name_snapshot,player_id,player_name_snapshot,matchday_id,matchday_date_snapshot,matchday_opponent_snapshot,reason,granted_by,granted_by_snapshot,granted_at,revoked_by,revoked_by_snapshot,revoked_at,revoke_reason" },
  matchday_early_suspension_resets: { table: "matchday_early_suspension_resets", select: "id,team_id,team_name_snapshot,season_id,season_name_snapshot,player_id,player_name_snapshot,matchday_id,matchday_date_snapshot,matchday_opponent_snapshot,status,reason,created_by,created_by_snapshot,created_at,applied_at,cancelled_by,cancelled_by_snapshot,cancelled_at,cancel_reason" },
  matchday_nomination_reminders: { table: "matchday_nomination_reminders", select: "id,team_id,team_name_snapshot,player_id,player_name_snapshot,source_matchday_id,source_matchday_date_snapshot,source_matchday_opponent_snapshot,source_nomination_snapshot,status,reason,created_by,created_by_snapshot,created_at,fulfilled_matchday_id,fulfilled_matchday_date_snapshot,fulfilled_at,cancelled_by,cancelled_by_snapshot,cancelled_at,cancel_reason" },
  team_suspension_game_type_settings: { table: "team_suspension_game_type_settings", select: "team_id,updated_at,updated_by" },
  team_suspension_game_types: { table: "team_suspension_game_types", select: "team_id,game_type,created_at" },
  team_season_closure_audit: { table: "team_season_closure_audit", select: "id,team_id,season_id,closed_by,closed_at,reason,expired_suspensions_count,season_name_snapshot" },
  training_behavior_event_audit: { table: "training_behavior_event_audit", select: "id,event_id,action,old_values,new_values,reason,changed_by,changed_at,changed_by_snapshot", key: "event_id" },
  training_suspension_audit: { table: "training_suspension_audit", select: "id,suspension_id,action,old_values,new_values,reason,changed_by,changed_at,exception_id,changed_by_snapshot" },
  matchday_early_suspension_reset_audit: { table: "matchday_early_suspension_reset_audit", select: "id,reset_id,action,old_values,new_values,reason,changed_by,changed_by_snapshot,changed_at", key: "reset_id" },
  matchday_nomination_reminder_audit: { table: "matchday_nomination_reminder_audit", select: "id,reminder_id,action,old_values,new_values,reason,changed_by,changed_by_snapshot,changed_at", key: "reminder_id" },
};
const CATEGORY_TABLES: Record<string, string[]> = {
  team_core: ["positions", "players", "player_positions", "teams", "player_team_memberships", "player_team_transfers"],
  training: ["training_series", "trainings", "attendance", "training_players", "training_trainers", "training_responses"],
  matchday: ["matchdays", "matchday_players", "matchday_attendance", "matchday_trainers", "matchday_recommendation_runs", "matchday_recommendation_players"],
  season_history: ["seasons", "team_season_closure_audit"],
  discipline_history: ["training_behavior_events", "training_suspensions", "training_suspension_exceptions", "matchday_early_suspension_resets", "matchday_nomination_reminders", "team_suspension_game_type_settings", "team_suspension_game_types"],
  audit_history: ["training_behavior_event_audit", "training_suspension_audit", "matchday_early_suspension_reset_audit", "matchday_nomination_reminder_audit"],
};
Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { status: 200, headers: headers(req) });
  if (req.method !== "POST") return reply(req, { error: "Nur POST ist zulässig." }, 405);
  try {
    const url = Deno.env.get("SUPABASE_URL") || "";
    let anon = Deno.env.get("SUPABASE_ANON_KEY") || "";
    const publishableRaw = Deno.env.get("SUPABASE_PUBLISHABLE_KEYS") || "";
    if (!anon && publishableRaw) {
      try { anon = JSON.parse(publishableRaw).default || ""; } catch { /* validated below */ }
    }
    // Supabase-js v2 expects a JWT in Authorization; a newer sb_secret key is not a JWT.
    // Use the legacy service-role JWT until admin access is migrated to @supabase/server.
    const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") || "";
    if (!url || !anon || !serviceRoleKey) return reply(req, { error: "Backup-Backend ist nicht konfiguriert (Service-Role-Key fehlt)." }, 500);
    const auth = req.headers.get("Authorization");
    if (!auth?.startsWith("Bearer ")) return reply(req, { error: "Anmeldung erforderlich." }, 401);
    const user = createClient(url, anon, { global: { headers: { Authorization: auth } }, auth: { persistSession: false, autoRefreshToken: false } });
    const { data: authData, error: authError } = await user.auth.getUser();
    if (authError || !authData.user) return reply(req, { error: "Benutzer konnte nicht authentifiziert werden." }, 401);
    let body: any;
    try { body = await req.json(); } catch { return reply(req, { error: "Ungültiger JSON-Request." }, 400); }
    if (!body || !["team", "club", "platform"].includes(body.scope_type) || (body.scope_type === "platform" ? String(body.scope_id || "") !== "platform" : !UUID.test(String(body.scope_id || ""))) || (body.team_ids !== undefined && (body.scope_type !== "club" || !Array.isArray(body.team_ids) || !body.team_ids.length || body.team_ids.some((id: unknown) => typeof id !== "string" || !UUID.test(id)) || new Set(body.team_ids).size !== body.team_ids.length)) || !Array.isArray(body.categories) || !body.categories.length || body.categories.some((c: unknown) => typeof c !== "string" || !CATEGORIES.has(c)) || new Set(body.categories).size !== body.categories.length) {
      return reply(req, { error: "Scope oder Kategorien ungültig. Bitte ausschließlich erlaubte Kategorien ausdrücklich auswählen." }, 400);
    }
    // Selecting disciplinary history always carries its append-only audit trail.
    const selectedCategories = normalizeBackupCategories(body.categories as string[]);
    const admin = createClient(url, serviceRoleKey, { auth: { persistSession: false, autoRefreshToken: false } });
    const scopeId = String(body.scope_id);
    const authorizedTeamIds: string[] = [];
    const authorizedClubIds: string[] = [];
    let clubId: string | null = null;
    if (body.scope_type === "platform") {
      const { data: platformRole, error: roleError } = await admin.from("global_user_roles").select("role").eq("user_id", authData.user.id).eq("role", "super_admin").maybeSingle();
      if (roleError) return reply(req, { error: "Plattformberechtigung konnte nicht geprüft werden." }, 500);
      if (platformRole?.role !== "super_admin") return reply(req, { error: "Plattformbackup ist ausschließlich Superadmins erlaubt." }, 403);
      const allTeams: any[] = [];
      for (let offset = 0; ; offset += 500) {
        const { data, error } = await admin.from("teams").select("id,club_id").range(offset, offset + 499);
        if (error) return reply(req, { error: "Plattformmannschaften konnten nicht sicher ermittelt werden." }, 500);
        allTeams.push(...(data || [])); if ((data || []).length < 500) break;
        if (allTeams.length > 5000) return reply(req, { error: "Plattformumfang überschreitet die sichere Scope-Grenze (5.000 Mannschaften)." }, 413);
      }
      authorizedTeamIds.push(...allTeams.map(t => String(t.id)));
      authorizedClubIds.push(...new Set(allTeams.map(t => t.club_id).filter(Boolean).map(String)));
      for (let offset = 0; ; offset += 500) {
        const { data: clubs, error: clubsError } = await admin.from("clubs").select("id").range(offset, offset + 499);
        if (clubsError) return reply(req, { error: "Plattformvereine konnten nicht ermittelt werden." }, 500);
        for (const c of clubs || []) if (!authorizedClubIds.includes(String(c.id))) authorizedClubIds.push(String(c.id));
        if ((clubs || []).length < 500) break;
        if (offset >= 5000) return reply(req, { error: "Plattformumfang überschreitet die sichere Vereinsgrenze." }, 413);
      }
    } else if (body.scope_type === "team") {
      const { data: allowed, error } = await user.rpc("is_team_admin", { p_team_id: scopeId });
      if (error) return reply(req, { error: "Mannschaftsberechtigung konnte nicht geprüft werden." }, 500);
      if (allowed !== true) return reply(req, { error: "Kein Zugriff auf diesen Mannschaftskontext." }, 403);
      authorizedTeamIds.push(scopeId);
      const { data: team, error: teamError } = await admin.from("teams").select("id,club_id").eq("id", scopeId).maybeSingle();
      if (teamError || !team) return reply(req, { error: "Mannschaftskontext nicht gefunden." }, 404);
      clubId = team.club_id; if (clubId) authorizedClubIds.push(String(clubId));
    } else {
      const { data: allowed, error } = await user.rpc("can_manage_club_context", { p_club_id: scopeId });
      if (error) return reply(req, { error: "Vereinsberechtigung konnte nicht geprüft werden." }, 500);
      if (allowed !== true) return reply(req, { error: "Kein Zugriff auf diesen Vereinskontext." }, 403);
      clubId = scopeId; authorizedClubIds.push(scopeId);
      for (let offset = 0; ; offset += 500) {
        const { data: teams, error: teamError } = await admin.from("teams").select("id").eq("club_id", scopeId).range(offset, offset + 499);
        if (teamError) return reply(req, { error: "Mannschaften des Vereins konnten nicht ermittelt werden." }, 500);
        authorizedTeamIds.push(...(teams || []).map((t: any) => String(t.id)));
        if ((teams || []).length < 500) break;
        if (authorizedTeamIds.length > 5000) return reply(req, { error: "Vereinsumfang überschreitet die sichere Grenze (5.000 Mannschaften)." }, 413);
      }
      authorizedClubIds.push(scopeId);
      if (body.team_ids !== undefined) {
        const requestedTeamIds = body.team_ids as string[];
        const { data: selectedTeams, error: selectedTeamsError } = await admin.from("teams").select("id,club_id").in("id", requestedTeamIds);
        if (selectedTeamsError) return reply(req, { error: "Ausgewählte Mannschaften konnten nicht sicher geprüft werden." }, 500);
        if ((selectedTeams || []).length !== requestedTeamIds.length || selectedTeams!.some((t: any) => String(t.club_id) !== String(scopeId))) {
          return reply(req, { error: "Mindestens eine ausgewählte Mannschaft gehört nicht zu deinem Verein." }, 403);
        }
        authorizedTeamIds.splice(0, authorizedTeamIds.length, ...requestedTeamIds);
      }
    }
    const snapshot: Record<string, unknown[]> = {};
    const loadScopedIds = async (table: string): Promise<string[]> => {
      const ids: string[] = [];
      for (let offset = 0; ; offset += 500) {
        const { data, error } = await (admin.from(table) as any).select("id").in("team_id", authorizedTeamIds).range(offset, offset + 499);
        if (error) throw new Error("AP-BR02 audit parent scope query failed: " + table);
        const page = data || [];
        ids.push(...page.map((row: any) => String(row.id)));
        if (page.length < 500) break;
        if (ids.length > 100000) throw new Error("AP-BR02 audit parent scope exceeds safety limit.");
      }
      return ids;
    };
    const readAuditRows = async (table: string, foreignKey: string, parentIds: string[]) => {
      const rows = new Map<string, any>();
      for (let start = 0; start < parentIds.length; start += 200) {
        const batch = parentIds.slice(start, start + 200);
        for (let offset = 0; ; offset += 500) {
          const { data, error } = await (admin.from(table) as any).select(TEAM_TABLES[table].select).in(foreignKey, batch).order("changed_at", { ascending: true }).order("id", { ascending: true }).range(offset, offset + 499);
          if (error) throw new Error("AP-BR02 audit export query failed: " + table);
          const page = data || [];
          for (const row of page) rows.set(String(row.id), row);
          if (page.length < 500) break;
        }
      }
      return [...rows.values()];
    };
    for (const category of selectedCategories) {
      for (const name of (CATEGORY_TABLES[category] || [])) {
        const spec = TEAM_TABLES[name];
        if (name === "training_behavior_event_audit") {
          const parentIds = await loadScopedIds("training_behavior_events");
          const rows = await readAuditRows(name, "event_id", parentIds);
          const allowed = new Set(parentIds);
          if (!isAuditParentScopeValid(rows, "event_id", allowed)) throw new Error("AP-BR02 audit team scope mismatch: " + name);
          snapshot[name] = rows;
          continue;
        }
        if (name === "training_suspension_audit") {
          const suspensionIds = await loadScopedIds("training_suspensions");
          const exceptionIds = await loadScopedIds("training_suspension_exceptions");
          const [bySuspension, byException] = await Promise.all([
            readAuditRows(name, "suspension_id", suspensionIds),
            readAuditRows(name, "exception_id", exceptionIds),
          ]);
          const rows = mergeAuditRowsById(bySuspension, byException);
          const allowedSuspensions = new Set(suspensionIds), allowedExceptions = new Set(exceptionIds);
          if (!isSuspensionAuditScopeValid(rows, allowedSuspensions, allowedExceptions)) throw new Error("AP-BR02 audit team scope mismatch: " + name);
          snapshot[name] = rows;
          continue;
        }
        if (name === "matchday_early_suspension_reset_audit") {
          const parentIds = await loadScopedIds("matchday_early_suspension_resets");
          const rows = await readAuditRows(name, "reset_id", parentIds);
          const allowed = new Set(parentIds);
          if (!isAuditParentScopeValid(rows, "reset_id", allowed)) throw new Error("AP-BR02 audit team scope mismatch: " + name);
          snapshot[name] = rows;
          continue;
        }
        if (name === "matchday_nomination_reminder_audit") {
          const parentIds = await loadScopedIds("matchday_nomination_reminders");
          const rows = await readAuditRows(name, "reminder_id", parentIds);
          const allowed = new Set(parentIds);
          if (!isAuditParentScopeValid(rows, "reminder_id", allowed)) throw new Error("AP-BR02 audit team scope mismatch: " + name);
          snapshot[name] = rows;
          continue;
        }
        if (name === "player_team_transfers") {
          // E24 Paket 4a-2: Wechsel mit abgebender ODER aufnehmender Mannschaft im Umfang.
          const groups: any[][] = [];
          for (let start = 0; start < authorizedTeamIds.length; start += 200) {
            const filter = transferScopeFilter(authorizedTeamIds.slice(start, start + 200));
            for (let offset = 0; ; offset += 500) {
              const { data, error } = await (admin.from(spec.table) as any).select(spec.select).or(filter).order("id", { ascending: true }).range(offset, offset + 499);
              if (error) return reply(req, { error: "Exportabfrage fehlgeschlagen: " + spec.table }, 500);
              const page = data || [];
              groups.push(page);
              if (page.length < 500) break;
            }
          }
          const rows = mergeTransferRowsById(...groups);
          if (!isTransferScopeValid(rows, new Set(authorizedTeamIds))) throw new Error("AP-BR02 integrity violation in player_team_transfers.");
          snapshot[name] = rows;
          continue;
        }
        let query = admin.from(spec.table).select(spec.select);
        if (name === "player_team_memberships") query = query.order("id", { ascending: true });
        if (name === "teams") query = query.in("id", authorizedTeamIds);
        else if (spec.select.includes("team_id")) query = query.in("team_id", authorizedTeamIds);
        else {
          // Child relations are resolved from already authorized parent IDs, never queried unscoped.
          const parent = name === "matchday_recommendation_players" ? "matchday_recommendation_runs" : (name.startsWith("training_") || name === "attendance" ? "trainings" : "matchdays");
          const parentIds = (snapshot[parent] || []).map((row: any) => row.id).filter(Boolean);
          if (name === "player_positions") {
            const playerIds = (snapshot.players || []).map((row: any) => row.id).filter(Boolean);
            if (!playerIds.length) { snapshot[name] = []; continue; }
            query = query.in("player_id", playerIds);
          } else if (spec.key && parentIds.length) query = query.in(spec.key, parentIds);
          else if (spec.key && !parentIds.length) { snapshot[name] = []; continue; }
          else if (!spec.select.includes("team_id")) {
            snapshot[name] = [];
            continue;
          }
        }
        const rows: any[] = [];
        const pageSize = 500;
        for (let offset = 0; ; offset += pageSize) {
          const { data, error } = await query.range(offset, offset + pageSize - 1);
          if (error) return reply(req, { error: "Exportabfrage fehlgeschlagen: " + spec.table }, 500);
          const page = data || [];
          rows.push(...page);
          if (page.length < pageSize) break;
        }
        snapshot[name] = rows;
      }
    }
    // AP-BR02 integrity gate: never emit a successful snapshot with cross-scope child references.
    const idsOf = (table: string, field = "id") => new Set((snapshot[table] || []).map((row: any) => String(row[field])).filter(Boolean));
    let playerIds = idsOf("players");
    let positionIds = idsOf("positions");
    const trainingIds = idsOf("trainings");
    const matchdayIds = idsOf("matchdays");
    const recommendationIds = idsOf("matchday_recommendation_runs");
    // Categories can be selected independently; load scoped validation IDs internally when players are not part of the payload.
    const needsPlayerValidation = Boolean(snapshot.attendance || snapshot.training_players || snapshot.training_responses || snapshot.matchday_players || snapshot.matchday_attendance || snapshot.matchday_recommendation_players);
    if (needsPlayerValidation && !snapshot.players) {
      const internalPlayerIds = new Set<string>();
      for (let offset = 0; ; offset += 500) {
        const { data, error } = await admin.from("players").select("id").in("team_id", authorizedTeamIds).range(offset, offset + 499);
        if (error) return reply(req, { error: "Spielerbezüge konnten nicht geprüft werden." }, 500);
        const page = data || [];
        page.forEach((row: any) => internalPlayerIds.add(String(row.id)));
        if (page.length < 500) break;
      }
      playerIds = internalPlayerIds;
    }
    if (snapshot.player_positions && !snapshot.positions) {
      const scopedPositionIds = new Set<string>();
      for (let offset = 0; ; offset += 500) {
        const { data, error } = await admin.from("positions").select("id").in("team_id", authorizedTeamIds).range(offset, offset + 499);
        if (error) return reply(req, { error: "Positionsbezüge konnten nicht geprüft werden." }, 500);
        const page = data || [];
        page.forEach((row: any) => scopedPositionIds.add(String(row.id)));
        if (page.length < 500) break;
      }
      positionIds = scopedPositionIds;
    }
    const assertRefs = (table: string, rows: any[], refs: Array<[string, Set<string>]>) => {
      for (const row of rows) {
        for (const [field, allowed] of refs) {
          const value = row[field];
          if (value !== null && value !== undefined && !allowed.has(String(value))) {
            throw new Error(`AP-BR02 integrity violation in ${table}.`);
          }
        }
      }
    };
    if (snapshot.player_team_memberships && !isMembershipScopeValid(snapshot.player_team_memberships as any[], new Set(authorizedTeamIds), playerIds)) {
      throw new Error("AP-BR02 integrity violation in player_team_memberships.");
    }
    if (snapshot.player_positions) assertRefs("player_positions", snapshot.player_positions, [["player_id", playerIds], ["position_id", positionIds]]);
    for (const table of ["attendance", "training_players", "training_responses"]) {
      if (snapshot[table]) assertRefs(table, snapshot[table], [["training_id", trainingIds], ["player_id", playerIds]]);
    }
    for (const table of ["matchday_players", "matchday_attendance"]) {
      if (snapshot[table]) assertRefs(table, snapshot[table], [["matchday_id", matchdayIds], ["player_id", playerIds]]);
    }
    if (snapshot.matchday_recommendation_players) assertRefs("matchday_recommendation_players", snapshot.matchday_recommendation_players, [["recommendation_id", recommendationIds], ["player_id", playerIds]]);
    // A selected training/matchday category must validate season references against the authorized team scope.
    if (snapshot.trainings || snapshot.matchdays) {
      let scopedSeasonIds = idsOf("seasons");
      if (!snapshot.seasons) {
        const scopedSeasons = new Set<string>();
        for (let offset = 0; ; offset += 500) {
          const { data, error: seasonError } = await admin.from("seasons").select("id,team_id").in("team_id", authorizedTeamIds).range(offset, offset + 499);
          if (seasonError) return reply(req, { error: "Saisonbezüge konnten nicht geprüft werden." }, 500);
          const page = data || [];
          page.forEach((row: any) => scopedSeasons.add(String(row.id)));
          if (page.length < 500) break;
        }
        scopedSeasonIds = scopedSeasons;
      }
      if (snapshot.trainings) assertRefs("trainings", snapshot.trainings, [["season_id", scopedSeasonIds]]);
      if (snapshot.matchdays) assertRefs("matchdays", snapshot.matchdays, [["season_id", scopedSeasonIds]]);
    }

    // Package stage: assets are derived only from DB references within the already-authorized scope.
    const archiveEntries: Record<string, Uint8Array> = {};
    const assetManifest: Array<{ bucket: string; object_path: string; archive_path: string; bytes: number; source: string }> = [];
    let totalAssetBytes = 0;
    const MAX_ASSETS = 250, MAX_ONE = 8 * 1024 * 1024, MAX_TOTAL = 25 * 1024 * 1024;
    const addAsset = async (bucket: string, rawRef: string, archivePath: string, source: string, allowedPrefix?: string) => {
      const raw = String(rawRef || "").trim();
      if (!raw || raw.startsWith("data:")) return;
      let objectPath = raw.replace(/^\/+/, "");
      if (/^https?:\/\//i.test(raw)) {
        const markers = ["/storage/v1/object/sign/" + bucket + "/", "/storage/v1/object/public/" + bucket + "/", "/storage/v1/object/authenticated/" + bucket + "/"];
        const marker = markers.find(m => raw.includes(m));
        if (!marker) throw new Error("AP-BR02 invalid storage reference");
        objectPath = decodeURIComponent(raw.slice(raw.indexOf(marker) + marker.length).split("?")[0]);
      }
      if (!objectPath || objectPath.includes("..") || objectPath.includes("\\") || objectPath.includes("?") || objectPath.includes("#")) throw new Error("AP-BR02 invalid object path");
      if (allowedPrefix && !objectPath.startsWith(allowedPrefix)) throw new Error("AP-BR02 storage scope mismatch");
      if (assetManifest.some(a => a.bucket === bucket && a.object_path === objectPath)) return;
      if (assetManifest.length >= MAX_ASSETS) throw new Error("AP-BR02 asset count limit");
      const { data, error } = await admin.storage.from(bucket).download(objectPath);
      if (error || !data) throw new Error("AP-BR02 referenced asset unavailable");
      if (data.size > MAX_ONE || totalAssetBytes + data.size > MAX_TOTAL) throw new Error("AP-BR02 asset size limit");
      const bytes = new Uint8Array(await data.arrayBuffer());
      totalAssetBytes += bytes.byteLength;
      archiveEntries[archivePath] = bytes;
      assetManifest.push({ bucket, object_path: objectPath, archive_path: archivePath, bytes: bytes.byteLength, source });
    };
    if (selectedCategories.includes("files_images")) {
      // Team/club-scoped player photo references. Query only IDs belonging to authorized teams.
      const scopedPlayers: any[] = [];
      for (let offset = 0; ; offset += 500) {
        const { data: playerPage, error: playersErr } = await admin.from("players").select("id,team_id,photo_path,photo_data").in("team_id", authorizedTeamIds).range(offset, offset + 499);
        if (playersErr) return reply(req, { error: "Spielerbilder konnten nicht ermittelt werden." }, 500);
        scopedPlayers.push(...(playerPage || [])); if ((playerPage || []).length < 500) break;
        if (scopedPlayers.length > 50000) return reply(req, { error: "Datei-Backup überschreitet die sichere Spielergrenze." }, 413);
      }
      for (const p of scopedPlayers) {
        if (p.photo_path) await addAsset("player-photos", String(p.photo_path), "assets/player-photos/" + String(p.id) + "/" + String(p.photo_path).split("/").pop(), "player-photo", String(p.team_id) + "/" + String(p.id) + "/");
        if (p.photo_data && /^data:image\/(png|jpeg|webp);base64,/i.test(String(p.photo_data))) {
          const match = String(p.photo_data).match(/^data:image\/(png|jpeg|webp);base64,(.+)$/i);
          if (match) {
            const ext = match[1].toLowerCase() === "jpeg" ? "jpg" : match[1].toLowerCase();
            const bytes = Uint8Array.from(atob(match[2]), ch => ch.charCodeAt(0));
            const archivePath = "assets/player-legacy/" + String(p.id) + "." + ext;
            if (bytes.byteLength > MAX_ONE || totalAssetBytes + bytes.byteLength > MAX_TOTAL) throw new Error("AP-BR02 asset size limit");
            archiveEntries[archivePath] = bytes; totalAssetBytes += bytes.byteLength;
            assetManifest.push({ bucket: "inline:players.photo_data", object_path: String(p.id), archive_path: archivePath, bytes: bytes.byteLength, source: "legacy-inline-player-photo" });
          }
        }
      }
      // Profile avatars: users derive from team membership or club membership; no global profile query.
      let scopedUserIds = new Set<string>();
      if (body.scope_type === "team") {
        const { data: memberships, error: memberErr } = await admin.from("team_members").select("user_id").in("team_id", authorizedTeamIds);
        if (memberErr) return reply(req, { error: "Profilbild-Berechtigungen konnten nicht ermittelt werden." }, 500);
        scopedUserIds = new Set((memberships || []).map((m: any) => String(m.user_id)));
      } else {
        const clubMembershipRows: any[] = [];
        for (let offset = 0; ; offset += 500) {
          let query = admin.from("club_members").select("user_id");
          query = body.scope_type === "platform" ? query.in("club_id", authorizedClubIds) : query.eq("club_id", clubId);
          const { data: memberships, error: memberErr } = await query.range(offset, offset + 499);
          if (memberErr) return reply(req, { error: "Profilbild-Berechtigungen konnten nicht ermittelt werden." }, 500);
          clubMembershipRows.push(...(memberships || [])); if ((memberships || []).length < 500) break;
        }
        scopedUserIds = new Set(clubMembershipRows.map((m: any) => String(m.user_id)));
        for (let offset = 0; ; offset += 500) {
          const { data: teamMemberships, error: tmErr } = await admin.from("team_members").select("user_id").in("team_id", authorizedTeamIds).range(offset, offset + 499);
          if (tmErr) return reply(req, { error: "Profilbild-Berechtigungen konnten nicht ermittelt werden." }, 500);
          (teamMemberships || []).forEach((m: any) => scopedUserIds.add(String(m.user_id)));
          if ((teamMemberships || []).length < 500) break;
        }
      }
      const users = [...scopedUserIds];
      for (let start = 0; start < users.length; start += 200) {
        const { data: profiles, error: profileErr } = await admin.from("profiles").select("id,avatar_url").in("id", users.slice(start, start + 200));
        if (profileErr) return reply(req, { error: "Profilbilder konnten nicht ermittelt werden." }, 500);
        for (const profile of profiles || []) if (profile.avatar_url) await addAsset("profile-avatars", String(profile.avatar_url), "assets/profile-avatars/" + String(profile.id) + "/" + String(profile.avatar_url).split("/").pop(), "profile-avatar", String(profile.id) + "/");
      }
      // The crest is allowed only for the verified club that belongs to the requested context.
      if (authorizedClubIds.length) {
        for (let start = 0; start < authorizedClubIds.length; start += 200) {
          const { data: clubs, error: clubErr } = await admin.from("clubs").select("id,crest_path").in("id", authorizedClubIds.slice(start, start + 200));
          if (clubErr) return reply(req, { error: "Vereinswappen konnten nicht ermittelt werden." }, 500);
          for (const club of clubs || []) if (club.crest_path) await addAsset("club-assets", String(club.crest_path), "assets/club-crest/" + String(club.id) + "/" + String(club.crest_path).split("/").pop(), "club-crest", String(club.id) + "/");
        }
      }
    }
    // Readable labels for the local backup verifier; restricted to the already authorized scope.
    const displayNames: { clubs: Array<{ id: string; name: string }>; teams: Array<{ id: string; name: string }> } = { clubs: [], teams: [] };
    for (let start = 0; start < authorizedClubIds.length; start += 200) {
      const { data: clubLabels, error: clubLabelError } = await admin.from("clubs").select("id,name").in("id", authorizedClubIds.slice(start, start + 200));
      if (clubLabelError) return reply(req, { error: "Vereinsbezeichnungen für die Backup-Prüfung konnten nicht ermittelt werden." }, 500);
      displayNames.clubs.push(...(clubLabels || []).filter((row: any) => row.name).map((row: any) => ({ id: String(row.id), name: String(row.name) })));
    }
    for (let start = 0; start < authorizedTeamIds.length; start += 200) {
      const { data: teamLabels, error: teamLabelError } = await admin.from("teams").select("id,name").in("id", authorizedTeamIds.slice(start, start + 200));
      if (teamLabelError) return reply(req, { error: "Mannschaftsbezeichnungen für die Backup-Prüfung konnten nicht ermittelt werden." }, 500);
      displayNames.teams.push(...(teamLabels || []).filter((row: any) => row.name).map((row: any) => ({ id: String(row.id), name: String(row.name) })));
    }
    const packageManifest = {
      format: "KADAssist-Backup-Package",
      format_version: BACKUP_FORMAT_VERSION,
      created_at: new Date().toISOString(),
      scope: { type: body.scope_type, id: scopeId, club_id: clubId, club_ids: authorizedClubIds, team_ids: authorizedTeamIds, display_names: displayNames },
      categories: selectedCategories,
      snapshot: { format: "KADAssist-Teamdaten-JSON", version: 17, data: snapshot },
      assets: assetManifest,
      completeness: { snapshot: true, files_images_included: (body.categories as string[]).includes("files_images"), asset_count: assetManifest.length, asset_bytes: totalAssetBytes },
    };
    archiveEntries["manifest.json"] = strToU8(JSON.stringify(packageManifest));
    const archive = zipSync(archiveEntries, { level: 0 });
    return new Response(archive.buffer.slice(archive.byteOffset, archive.byteOffset + archive.byteLength) as ArrayBuffer, { status: 200, headers: { ...headers(req), "Content-Type": "application/zip", "Content-Disposition": 'attachment; filename="kadassist-backup.zip"', "X-KADAssist-Backup-Format": String(BACKUP_FORMAT_VERSION), "X-KADAssist-Asset-Count": String(assetManifest.length), "X-KADAssist-Asset-Bytes": String(totalAssetBytes) } });
  } catch (e) {
    console.error("AP-BR02 backup error", e);
    return reply(req, { error: "Backup-Snapshot konnte nicht erstellt werden." }, 500);
  }
});
