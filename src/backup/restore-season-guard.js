/**
 * AP-BR02 season restore guard RS05.12.
 * Pure synthetic preflight only. No DB access and no writes.
 * Inputs must be supplied by a trusted server-side planner after scope validation.
 */
export function evaluateSeasonRestore({
  backupSeasons = [],
  targetSeasons = [],
  backupClosureAudit = [],
  targetClosureAudit = [],
  seasonHistorySelected = true,
  targetTeamId
} = {}) {
  const blocked = (reason, details = {}) => ({ status: "blocked", reason, details });
  if (![backupSeasons, targetSeasons, backupClosureAudit, targetClosureAudit].every(Array.isArray)) {
    return blocked("SEASON_INPUT_INVALID");
  }
  if (!seasonHistorySelected) {
    return {
      status: "ready",
      reason: "SEASON_HISTORY_NOT_SELECTED",
      decisions: [],
      insertCount: 0,
      keepCount: 0,
      blockedCount: 0
    };
  }
  const validRows = rows => rows.every(row =>
    row && typeof row === "object" && !Array.isArray(row) &&
    typeof row.id === "string" && row.id.length > 0 &&
    typeof row.team_id === "string" && row.team_id.length > 0 &&
    typeof row.is_active === "boolean" &&
    typeof row.name === "string" && row.name.trim().length > 0
  );
  if (!validRows(backupSeasons) || !validRows(targetSeasons)) return blocked("SEASON_ROW_INVALID");
  if (typeof targetTeamId !== "string" || !targetTeamId) return blocked("TARGET_TEAM_MISSING");
  if ([...backupSeasons, ...targetSeasons].some(row => row.team_id !== targetTeamId)) {
    return blocked("SEASON_TEAM_SCOPE_MISMATCH");
  }
  const validAudits = rows => rows.every(row =>
    row && typeof row === "object" && !Array.isArray(row) &&
    typeof row.season_id === "string" && row.season_id.length > 0
  );
  if (!validAudits(backupClosureAudit) || !validAudits(targetClosureAudit)) return blocked("SEASON_AUDIT_INVALID");

  const duplicateIds = rows => new Set(rows.map(row => row.id)).size !== rows.length;
  if (duplicateIds(backupSeasons) || duplicateIds(targetSeasons)) return blocked("SEASON_ID_DUPLICATE");

  const backupActive = backupSeasons.filter(row => row.is_active);
  const targetActive = targetSeasons.filter(row => row.is_active);
  if (backupActive.length > 1) return blocked("BACKUP_MULTIPLE_ACTIVE_SEASONS", { count: backupActive.length });
  if (targetActive.length > 1) return blocked("TARGET_MULTIPLE_ACTIVE_SEASONS", { count: targetActive.length });

  const backupAuditIds = new Set(backupClosureAudit.map(row => row.season_id));
  const targetAuditIds = new Set(targetClosureAudit.map(row => row.season_id));
  if (targetSeasons.some(row => row.is_active && targetAuditIds.has(row.id))) {
    return blocked("TARGET_ACTIVE_SEASON_HAS_CLOSURE_AUDIT");
  }
  const decisions = [];

  for (const season of backupSeasons) {
    if (backupAuditIds.has(season.id) && season.is_active) {
      return blocked("BACKUP_ACTIVE_SEASON_HAS_CLOSURE_AUDIT", { seasonId: season.id });
    }
    if (targetAuditIds.has(season.id) && season.is_active) {
      return blocked("BACKUP_ACTIVE_SEASON_HAS_TARGET_CLOSURE_AUDIT", { seasonId: season.id });
    }
    if (backupAuditIds.has(season.id)) {
      return blocked("SEASON_CLOSURE_AUDIT_NOT_RESTORABLE", { seasonId: season.id });
    }
    const current = targetSeasons.find(row => row.id === season.id);
    if (current) {
      decisions.push({ seasonId: season.id, operation: "keep", reason: "SEASON_EXISTS_NO_UPDATE" });
      continue;
    }
    const nameCollision = targetSeasons.find(row => row.team_id === season.team_id && row.name === season.name);
    if (nameCollision) {
      decisions.push({
        seasonId: season.id,
        operation: "conflict",
        reason: "SEASON_NAME_UNIQUE_COLLISION",
        currentSeasonId: nameCollision.id
      });
      continue;
    }
    if (season.is_active && targetActive.length > 0) {
      return blocked("TARGET_ACTIVE_SEASON_ALREADY_EXISTS", {
        backupSeasonId: season.id,
        targetActiveSeasonId: targetActive[0].id
      });
    }
    decisions.push({ seasonId: season.id, operation: "insert", reason: "SEASON_CONSISTENCY_PASSED" });
  }

  return {
    status: "ready",
    decisions,
    insertCount: decisions.filter(item => item.operation === "insert").length,
    keepCount: decisions.filter(item => item.operation === "keep").length,
    conflictCount: decisions.filter(item => item.operation === "conflict").length,
    blockedCount: 0
  };
}
