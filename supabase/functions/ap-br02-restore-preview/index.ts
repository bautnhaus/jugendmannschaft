// AP-BR02 target-state preview endpoint. SELECT-only; no Storage and no writes.
import { createClient } from "npm:@supabase/supabase-js@2";
import { authorizePreviewTeam } from "./restore-preview-auth.ts";
import { evaluateSeasonRestore } from "./restore-season-guard.js";
import { CATEGORY_TABLES, validatePackageManifest, buildMergePreview } from "./restore-planner.js";
import { buildRestoreRowPlan, LINK_EXTRA_TARGET_TABLES } from "./restore-row-plan.js";
import { canIssuePreviewReceipt, collectRestoreV1ActorIds, fingerprintPackage, fingerprintPreview, fingerprintTargetRows } from "./restore-preview-fingerprint.ts";
import { collectRetentionCandidateIds, filterRetentionDeleted, RETENTION_LOOKUP_BATCH } from "./restore-retention-filter.js";
import { filterE04ClubSeasons } from "./restore-e04-season-filter.js";
import { PREVIEW_SELECTS, PREVIEW_PARENT_REFS, validateRestorePreviewRequest, makePreviewEnvelope, resolvePreviewReadClosure, validateBackupTeamClosure, RESTORE_PREVIEW_MAX_ROWS_PER_TABLE } from "./restore-preview-contract.js";

const ORIGINS = new Set(["https://dev.kadassist.de", "https://kadassist.de"]);
const PAGE = 250;
const MAX_BODY = 32 * 1024 * 1024;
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
const fail = (code: string, status = 400) => ({ code, status });

const REFS: Record<string, { field: string; parent: string; parentKey?: string; historical?: boolean }[]> = PREVIEW_PARENT_REFS;

const RESTORE_V1_WRITE_TABLES = new Set(["positions", "players", "seasons", "training_series", "trainings", "matchdays"]);
const AUDIT_TABLES = new Set([
  "training_behavior_event_audit",
  "training_suspension_audit",
  "matchday_early_suspension_reset_audit",
  "matchday_nomination_reminder_audit",
]);

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { status: 200, headers: headers(req) });
  if (req.method !== "POST") return reply(req, { error: "Nur POST ist zulässig." }, 405);
  let stage = "request_validation";
  try {
    const length = Number(req.headers.get("Content-Length") || 0);
    if (length > MAX_BODY) return reply(req, { error: "Preview-Request überschreitet die sichere Paketgröße." }, 413);
    const raw = await req.text();
    if (new TextEncoder().encode(raw).byteLength > MAX_BODY) return reply(req, { error: "Preview-Request überschreitet die sichere Paketgröße." }, 413);
    let body: any; try { body = JSON.parse(raw); } catch { return reply(req, { error: "Ungültiger JSON-Request." }, 400); }
    if (!body?.manifest) return reply(req, { error: "Manifest fehlt." }, 400);
    // E24 Paket 4b-2: Backup-Format (1 oder 2) bestimmt, ob Wechsel und Zeiträume übernommen werden.
    const { formatVersion } = validatePackageManifest(body.manifest);
    const snapshotData = body.manifest.snapshot.data;
    if (!snapshotData || typeof snapshotData !== "object" || Array.isArray(snapshotData)) return reply(req, { error: "Snapshot fehlt oder ist ungültig." }, 400);
    const scope = validateRestorePreviewRequest({
      selected_team_id: body.selected_team_id,
      manifest_scope: body.manifest.scope,
    });

    if (!Array.isArray(body.manifest.categories) || !body.manifest.categories.every((category: unknown) => typeof category === "string")) return reply(req, { error: "Kategorien sind ungültig." }, 400);
    const categoryTables: Record<string, string[]> = CATEGORY_TABLES;
    const selectedTables: string[] = [...new Set((body.manifest.categories as string[]).flatMap((category: string) => Object.hasOwn(categoryTables, category) ? categoryTables[category] : []))];
    for (const table of selectedTables) {
      if (!Object.hasOwn(PREVIEW_SELECTS, table)) return reply(req, { error: "Tabelle ist nicht für die Preview freigegeben." }, 400);
      const rows = snapshotData[table];
      if (!Array.isArray(rows) || rows.length > RESTORE_PREVIEW_MAX_ROWS_PER_TABLE) return reply(req, { error: "Backup-Tabelle fehlt oder überschreitet das Preview-Limit: " + table }, 413);
    }

    const url = Deno.env.get("SUPABASE_URL") || "";
    const anon = Deno.env.get("SUPABASE_ANON_KEY") || "";
    const service = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") || "";
    const authHeader = req.headers.get("Authorization");
    if (!url || !anon || !service) return reply(req, { error: "Preview-Backend nicht konfiguriert." }, 500);
    if (!authHeader?.startsWith("Bearer ")) return reply(req, { error: "Anmeldung erforderlich." }, 401);
    stage = "authorization";
    const authorization = await authorizePreviewTeam({
      createClient, url, anonKey: anon, authHeader, teamId: scope.scope_id,
      packageScopeType: scope.package_scope_type,
      packageClubId: scope.package_club_id,
    });
    if (!authorization.ok) {
      const messages: Record<string, string> = {
        AUTH_REQUIRED: "Anmeldung erforderlich.",
        AUTH_INVALID: "Benutzer konnte nicht authentifiziert werden.",
        PERMISSION_CHECK_FAILED: "Mannschaftsberechtigung konnte nicht geprüft werden.",
        TEAM_ACCESS_DENIED: "Kein Zugriff auf diesen Mannschaftskontext.",
        CLUB_TEAM_CHECK_FAILED: "Vereins-/Mannschaftszugehörigkeit konnte nicht geprüft werden.",
        TEAM_OUTSIDE_SELECTED_CLUB: "Die ausgewählte Mannschaft gehört nicht zum ausgewählten Verein.",
      };
      return reply(req, { error: messages[String(authorization.code)] || "Autorisierung fehlgeschlagen." }, authorization.status);
    }
    stage = "target_read";
    const admin = createClient(url, service, { auth: { persistSession: false, autoRefreshToken: false } });
    const { data: team, error: teamError } = await admin.from("teams").select("id,club_id").eq("id", scope.scope_id).maybeSingle();
    if (teamError || !team) return reply(req, { error: "Zielmannschaft nicht eindeutig verfügbar." }, 404);
    if (scope.package_scope_type === "club" && String(team.club_id || "") !== String(scope.package_club_id || "")) {
      return reply(req, { status: "blocked", complete: false, write_count: 0, error_code: "TARGET_CLUB_SCOPE_MISMATCH" }, 400);
    }

    // Read dependency closure in topological order. All direct rows are team-filtered;
    // child tables are constrained by IDs obtained from already scoped target parents.
    const order = ["teams","positions","players","seasons","training_series","trainings","matchdays","matchday_recommendation_runs","player_positions","attendance","training_players","training_trainers","training_responses","matchday_players","matchday_attendance","matchday_trainers","matchday_recommendation_players","team_season_closure_audit","training_behavior_events","training_suspensions","training_suspension_exceptions","matchday_early_suspension_resets","matchday_nomination_reminders","team_suspension_game_type_settings","team_suspension_game_types","training_behavior_event_audit","training_suspension_audit","matchday_early_suspension_reset_audit","matchday_nomination_reminder_audit"];
    // Restore V2 Schritt 4: Nominierungen brauchen Sperren, Ausnahmen, Vormerkungen und
    // vorzeitige Rücksetzungen der Mannschaft (nur lesen, für Prüfung und Folgen-Anzeige).
    const extraTables: string[] = selectedTables.flatMap(table => (LINK_EXTRA_TARGET_TABLES as Record<string, string[]>)[table] || []);
    const required = resolvePreviewReadClosure([...selectedTables, ...extraTables], REFS);
    const current: Record<string, any[]> = {};
    const readErrors: { code: string }[] = [];
    for (const table of order) {
      if (!required.has(table)) continue;
      const select = (PREVIEW_SELECTS as Record<string, string>)[table];
      if (!select) { readErrors.push({ code: "TABLE_ALLOWLIST_MISSING" }); break; }
      const auditRefs = AUDIT_TABLES.has(table) ? (REFS[table] || []).filter(ref => ref.field !== "team_id") : [];
      if (auditRefs.length) {
        // Audit rows can reference more than one optional parent (notably suspension OR exception).
        // Query each authorized parent set separately, then deduplicate by immutable audit ID.
        const merged = new Map<string, any>();
        for (const parentRef of auditRefs) {
          if (!Array.isArray(current[parentRef.parent])) {
            readErrors.push({ code: "PARENT_SCOPE_UNRESOLVED" });
            break;
          }
          const ids = [...new Set(current[parentRef.parent]
            .map(row => row[parentRef.parentKey || "id"])
            .filter(Boolean)
            .map(String))];
          for (let start = 0; start < ids.length; start += 200) {
            const batch = ids.slice(start, start + 200);
            for (let offset = 0; ; offset += PAGE) {
              const { data, error } = await admin.from(table).select(select)
                .in(parentRef.field, batch)
                .order("changed_at", { ascending: true })
                .order("id", { ascending: true })
                .range(offset, offset + PAGE - 1);
              if (error) {
                readErrors.push({ code: "TARGET_SELECT_FAILED" });
                break;
              }
              const page = (data || []) as any[];
              for (const row of page) merged.set(String(row.id), row);
              if (merged.size > RESTORE_PREVIEW_MAX_ROWS_PER_TABLE) {
                readErrors.push({ code: "TARGET_ROW_LIMIT" });
                break;
              }
              if (page.length < PAGE) break;
            }
            if (readErrors.length) break;
          }
          if (readErrors.length) break;
        }
        if (readErrors.length) break;
        current[table] = [...merged.values()].sort((left, right) =>
          String(left.changed_at).localeCompare(String(right.changed_at)) ||
          String(left.id).localeCompare(String(right.id))
        );
        continue;
      }
      let query = admin.from(table).select(select);
      if (table === "teams") query = query.eq("id", scope.scope_id);
      else if (select.split(",").includes("team_id")) query = query.eq("team_id", scope.scope_id);
      else {
        const parentRef = (REFS[table] || []).find(ref => ref.field !== "team_id");
        if (!parentRef || !Array.isArray(current[parentRef.parent])) { readErrors.push({ code: "PARENT_SCOPE_UNRESOLVED" }); break; }
        const ids = current[parentRef.parent].map(row => row[parentRef.parentKey || "id"]).filter(Boolean);
        if (!ids.length) { current[table] = []; continue; }
        query = query.in(parentRef.field, ids);
      }
      const rows: any[] = [];
      for (let offset = 0; ; offset += PAGE) {
        const { data, error } = await query.range(offset, offset + PAGE - 1);
        if (error) { readErrors.push({ code: "TARGET_SELECT_FAILED" }); break; }
        rows.push(...(data || []));
        if (rows.length > RESTORE_PREVIEW_MAX_ROWS_PER_TABLE) { readErrors.push({ code: "TARGET_ROW_LIMIT" }); break; }
        if ((data || []).length < PAGE) break;
      }
      if (readErrors.length) break;
      current[table] = rows;
    }
    // E24 Paket 4b-1: Zugehörigkeitszeiträume der Mannschaft, damit Anwesenheiten und Zu-/Absagen
    // nach einem Mannschaftswechsel übersprungen statt von der Datenbank abgelehnt werden.
    if (!readErrors.length && (required.has("attendance") || required.has("training_responses"))) {
      const rows: any[] = [];
      for (let offset = 0; ; offset += PAGE) {
        const { data, error } = await admin.from("player_team_memberships")
          .select("id,player_id,team_id,valid_from,valid_to,start_reason,end_reason")
          .eq("team_id", scope.scope_id).order("id", { ascending: true })
          .range(offset, offset + PAGE - 1);
        if (error) { readErrors.push({ code: "TARGET_SELECT_FAILED" }); break; }
        rows.push(...(data || []));
        if (rows.length > RESTORE_PREVIEW_MAX_ROWS_PER_TABLE) { readErrors.push({ code: "TARGET_ROW_LIMIT" }); break; }
        if ((data || []).length < PAGE) break;
      }
      if (!readErrors.length) current.player_team_memberships = rows;
    }
    // E24 Paket 4b-2: Wechselprotokoll der Mannschaft (abgebend oder aufnehmend), für W1 und W3.
    if (!readErrors.length && selectedTables.includes("players")) {
      const rows: any[] = [];
      for (let offset = 0; ; offset += PAGE) {
        const { data, error } = await admin.from("player_team_transfers")
          .select("id,kind,from_player_id,from_team_id,to_player_id,to_team_id,transferred_at,from_player_id_snapshot,to_player_id_snapshot")
          .or(`from_team_id.eq.${scope.scope_id},to_team_id.eq.${scope.scope_id}`).order("id", { ascending: true })
          .range(offset, offset + PAGE - 1);
        if (error) { readErrors.push({ code: "TARGET_SELECT_FAILED" }); break; }
        rows.push(...(data || []));
        if (rows.length > RESTORE_PREVIEW_MAX_ROWS_PER_TABLE) { readErrors.push({ code: "TARGET_ROW_LIMIT" }); break; }
        if ((data || []).length < PAGE) break;
      }
      if (!readErrors.length) current.player_team_transfers = rows;
    }
    if (readErrors.length) return reply(req, makePreviewEnvelope({ scope, rowsByTable: {}, readErrors }), 200);

    stage = "scope_validation";
    // Check every known foreign key against the complete, authorized target parent rows.
    for (const table of required) {
      for (const row of current[table] || []) {
        for (const ref of REFS[table] || []) {
          const value = row[ref.field];
          if (value == null) continue;
          const allowedIds = new Set((current[ref.parent] || []).map(parent => String(parent[ref.parentKey || "id"])));
          // History references without a DB foreign key (F-RS08-02): the parent may
          // have been deleted on purpose. The row itself is already team-scoped.
          if (!allowedIds.has(String(value)) && !ref.historical) {
            return reply(req, makePreviewEnvelope({ scope, rowsByTable: {}, readErrors: [{ code: "TARGET_FOREIGN_KEY_SCOPE_INVALID" }] }), 200);
          }
        }
      }
    }

    // Treat every backup row/FK as untrusted: prove its exact team ancestry
    // against selected package parents or the already scope-filtered target closure.
    const backupScope = validateBackupTeamClosure({
      backupData: snapshotData,
      selectedTables,
      teamId: scope.scope_id,
      targetRows: current,
      parentRefs: REFS,
    });
    if (!backupScope.ok) {
      return reply(req, makePreviewEnvelope({ scope, rowsByTable: {}, readErrors: [{ code: backupScope.code }] }), 200);
    }

    // E21 L3 (Entscheidung T05): Nach Ablauf der Löschfrist gelöschte Einträge und alles, was an
    // ihnen hängt, werden vor der Planung aus dem Backup entfernt. Die Kennungen kennt nur die
    // Datenbank (e21_private.deleted_records); die Abfrage liefert nur Treffer aus diesem Backup.
    stage = "retention_filter";
    let restoreData: Record<string, any> = snapshotData;
    let retentionExcluded: { total: number; tables: Record<string, number> } = { total: 0, tables: {} };
    const retentionCandidates = collectRetentionCandidateIds(snapshotData, REFS);
    const deletedRows: any[] = [];
    for (let start = 0; start < retentionCandidates.length; start += RETENTION_LOOKUP_BATCH) {
      const { data, error } = await admin.rpc("e21_restore_deleted_ids", {
        p_ids: retentionCandidates.slice(start, start + RETENTION_LOOKUP_BATCH),
      });
      if (error || !Array.isArray(data)) {
        return reply(req, makePreviewEnvelope({ scope, rowsByTable: {}, readErrors: [{ code: "RETENTION_LOOKUP_FAILED" }] }), 200);
      }
      deletedRows.push(...data);
    }
    if (deletedRows.length) {
      const filtered = filterRetentionDeleted(snapshotData, deletedRows, REFS);
      restoreData = filtered.data;
      retentionExcluded = filtered.excluded;
    }

    // E04 Paket 7a (R-22): In Vereinen, deren Saisons im Vereinsbereich verwaltet werden, legt die
    // Wiederherstellung keine Saison an und ändert keine. Termine ohne offene Vereinssaison für ihr
    // Datum (oder mit Wechsel in eine andere Saison) werden samt allem, was an ihnen hängt, nicht übernommen.
    stage = "e04_season_filter";
    let e04Result: any = { applied: false, seasons_not_restored: 0, skipped_events: 0, reasons: {}, excluded: { total: 0, tables: {} } };
    if (team.club_id) {
      const { data: migration, error: migrationError } = await admin.from("club_season_migration").select("club_id").eq("club_id", team.club_id).maybeSingle();
      if (migrationError) {
        return reply(req, makePreviewEnvelope({ scope, rowsByTable: {}, readErrors: [{ code: "E04_CALENDAR_READ_FAILED" }] }), 200);
      }
      let clubSeasons: any[] = [];
      if (migration) {
        const { data: seasonsData, error: seasonsError } = await admin.from("club_seasons").select("id,start_date,end_date,closed_at").eq("club_id", team.club_id);
        if (seasonsError || !Array.isArray(seasonsData)) {
          return reply(req, makePreviewEnvelope({ scope, rowsByTable: {}, readErrors: [{ code: "E04_CALENDAR_READ_FAILED" }] }), 200);
        }
        clubSeasons = seasonsData;
      }
      const e04: any = filterE04ClubSeasons({ backupData: restoreData, targetData: current, calendar: { migrated: !!migration, seasons: clubSeasons }, parentRefs: REFS });
      if (!e04.ok) {
        return reply(req, makePreviewEnvelope({ scope, rowsByTable: {}, readErrors: [{ code: e04.code }] }), 200);
      }
      restoreData = e04.data;
      e04Result = e04.result;
    }

    // Avoid querying profiles for arbitrary IDs supplied by the untrusted backup:
    // this could expose a profile-existence oracle. Actor FK resolution is a
    // separate validation gate; the preview never silently remaps actors.
    const actorIds = collectRestoreV1ActorIds(restoreData, selectedTables, RESTORE_V1_WRITE_TABLES);
    const actorGate = actorIds.size ? "manual_review_required_no_user_lookup" : "not_applicable";

    stage = "plan_build";
    const backup = restoreData;
    const plan = buildMergePreview(backup, current, selectedTables);
    const seasonHistorySelected = (body.manifest.categories as string[]).includes("season_history");
    // E04 Paket 7a: Saisons verwaltet der Verein; die Saison-Prüfung je Mannschaft entfällt dann.
    const seasonGuard: any = e04Result.applied ? {
      status: "ready",
      reason: "E04_SEASONS_MANAGED_BY_CLUB",
      decisions: [],
      insertCount: 0,
      keepCount: 0,
      blockedCount: 0,
    } : (evaluateSeasonRestore as any)({
      backupSeasons: seasonHistorySelected ? (restoreData.seasons || []) : [],
      targetSeasons: seasonHistorySelected ? (current.seasons || []) : [],
      backupClosureAudit: seasonHistorySelected ? (restoreData.team_season_closure_audit || []) : [],
      targetClosureAudit: seasonHistorySelected ? (current.team_season_closure_audit || []) : [],
      seasonHistorySelected,
      targetTeamId: scope.scope_id,
    });
    const seasonTable: any = plan.tables.find((table: any) => table.table === "seasons");
    if (seasonTable && seasonHistorySelected && seasonGuard.status === "ready") {
      const decisions = new Map((seasonGuard.decisions || []).map((item: any) => [item.seasonId, item]));
      seasonTable.add = 0;
      seasonTable.update = 0;
      seasonTable.keep = 0;
      seasonTable.conflict = 0;
      seasonTable.newerBackup = 0;
      seasonTable.conflictDetails = [];
      for (const season of restoreData.seasons || []) {
        const decision: any = decisions.get(season.id);
        if (!decision) continue;
        if (decision.operation === "insert") seasonTable.add++;
        else if (decision.operation === "keep") seasonTable.keep++;
        else if (decision.operation === "conflict") {
          seasonTable.conflict++;
          seasonTable.keep++;
          seasonTable.conflictDetails.push({
            reason: decision.reason,
            identity: { id: season.id },
            current_identity: decision.currentSeasonId ? { id: decision.currentSeasonId } : null,
            backup_values: { name: season.name, is_active: season.is_active },
            resolution: "KEEP_CURRENT_SKIP_BACKUP",
          });
        }
      }
    }
    const rowPlan = buildRestoreRowPlan({
      backupData: restoreData,
      targetData: current,
      tableNames: selectedTables,
      targetTeamId: scope.scope_id,
      seasonDecisions: seasonGuard.status === "ready" ? seasonGuard.decisions : null,
      packageVersion: formatVersion,
    });
    const envelope = makePreviewEnvelope({ scope, rowsByTable: {} });
    const tableTotals = plan.tables.reduce((sum: any, table: any) => ({
      additions: sum.additions + table.add,
      updates: sum.updates + table.update,
      kept: sum.kept + table.keep,
      conflicts: sum.conflicts + table.conflict,
      never_delete: sum.never_delete + table.neverDelete,
    }), { additions: 0, updates: 0, kept: 0, conflicts: 0, never_delete: 0 });
    const previewResult = {
      ...envelope,
      ...(seasonGuard.status === "blocked" ? {
        status: "blocked",
        complete: false,
        message_code: "SEASON_RESTORE_GUARD_BLOCKED",
      } : {}),
      categories: body.manifest.categories,
      restore_mode: "database_only",
      excluded_categories: (body.manifest.categories as string[]).includes("files_images") || body.manifest.completeness?.files_images_included ? ["files_images"] : [],
      summary: { ...tableTotals, deletes: 0 },
      tables: plan.tables,
      restore_plan: rowPlan,
      // E21 L3: nur zur Anzeige („Nach Ablauf der Löschfrist gelöscht“), Anzahl je Tabelle.
      retention_excluded: retentionExcluded,
      // E04 Paket 7a: nur zur Anzeige (übersprungene Termine, nicht übernommene Saisons).
      e04_season_filter: e04Result,
      season_guard: seasonGuard,
      actor_gate: actorGate,
      assets_gate: (body.manifest.categories as string[]).includes("files_images") || body.manifest.completeness?.files_images_included
        ? "excluded_db_only_restore"
        : "not_selected",
    };

    // A receipt may bind either a ready plan or a manual-review plan whose
    // INSERT/UPDATE proposals still require explicit confirmation at Apply.
    // Any blocked row, conflict, unresolved actor or selected asset fails closed.
    stage = "receipt";
    const receiptEligible = canIssuePreviewReceipt({
      previewStatus: previewResult.status,
      complete: previewResult.complete === true,
      rowPlan,
      tableConflicts: tableTotals.conflicts,
      actorGate,
      assetsGate: previewResult.assets_gate,
    });
    let receipt: any = null;
    let receiptError: string | null = null;
    if (receiptEligible) {
      const [packageFingerprint, previewFingerprint, targetFingerprint] = await Promise.all([
        fingerprintPackage(body.manifest),
        fingerprintPreview({
          scope,
          categories: body.manifest.categories,
          restore_mode: previewResult.restore_mode,
          excluded_categories: previewResult.excluded_categories,
          summary: previewResult.summary,
          tables: previewResult.tables,
          restore_plan: previewResult.restore_plan,
          season_guard: previewResult.season_guard,
          actor_gate: previewResult.actor_gate,
          assets_gate: previewResult.assets_gate,
        }),
        fingerprintTargetRows(current),
      ]);
      const { data: issued, error: issueError } = await admin.rpc(
        "ap_br02_issue_restore_preview_receipt_v2",
        {
          p_actor_user_id: authorization.userId,
          p_team_id: scope.scope_id,
          p_selected_club_id: team.club_id,
          p_package_fingerprint: packageFingerprint,
          p_preview_fingerprint: previewFingerprint,
          p_target_fingerprint: targetFingerprint,
          p_confirmed_skip_conflict_ids: [],
          p_contract_version: "restore-v1",
          p_package_version: formatVersion,
          p_snapshot_version: 17,
          p_restore_plan: previewResult.restore_plan,
        },
      );
      if (issueError || !issued?.preview_id) {
        receiptError = "RESTORE_RECEIPT_ISSUE_FAILED";
        console.error("AP-BR02 receipt issuance failed", issueError);
      } else {
        receipt = issued;
      }
    } else {
      receiptError = "RESTORE_RECEIPT_NOT_ISSUABLE";
    }

    return reply(req, {
      ...previewResult,
      receipt,
      receipt_binding: receipt && receipt.preview_id ? {
        package_fingerprint: await fingerprintPackage(body.manifest),
        preview_fingerprint: await fingerprintPreview({
          scope,
          categories: body.manifest.categories,
          restore_mode: previewResult.restore_mode,
          excluded_categories: previewResult.excluded_categories,
          summary: previewResult.summary,
          tables: previewResult.tables,
          restore_plan: previewResult.restore_plan,
          season_guard: previewResult.season_guard,
          actor_gate: previewResult.actor_gate,
          assets_gate: previewResult.assets_gate,
        }),
        target_fingerprint: await fingerprintTargetRows(current),
      } : null,
      receipt_error: receiptError,
      notice: "Nur Vorschau – 0 Änderungen. Kein Restore wurde ausgeführt.",
    });
  } catch (e) {
    const message = String((e as Error)?.message || "");
    if (message.startsWith("RESTORE_PREFLIGHT_")) return reply(req, { status: "blocked", complete: false, write_count: 0, error_code: message.split(":")[0] }, 400);
    if (["REQUEST_INVALID","SCOPE_MISMATCH","MANIFEST_SCOPE_MISMATCH","TEAM_SET_MISMATCH"].includes(message)) return reply(req, { status: "blocked", complete: false, write_count: 0, error_code: message }, 400);
    console.error("AP-BR02 restore preview error", { stage, error: e });
    return reply(req, { status: "blocked", complete: false, write_count: 0, error_code: "PREVIEW_FAILED", error_stage: stage }, 500);
  }
});
