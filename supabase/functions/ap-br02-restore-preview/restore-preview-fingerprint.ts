/**
 * AP-BR02 receipt fingerprint helpers.
 * Deterministic SHA-256 over canonical JSON; no credentials, database access or writes.
 */

const ACTOR_UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;
const RESTORE_ACTOR_FIELDS = ["created_by","awarded_by","voided_by","granted_by","revoked_by","closed_by","updated_by","user_id","cancelled_by","fulfilled_by","served_by","changed_by"];

/** Collect only Actor references in rows that may enter the V1 write scope. */
export function collectRestoreV1ActorIds(snapshotData: Record<string, unknown>, selectedTables: string[], writeTables: Set<string>): Set<string> {
  const ids = new Set<string>();
  for (const table of selectedTables.filter(name => writeTables.has(name))) {
    const rows = snapshotData?.[table];
    if (!Array.isArray(rows)) continue;
    for (const row of rows as Record<string, unknown>[]) {
      for (const field of RESTORE_ACTOR_FIELDS) {
        const value = row?.[field];
        if (typeof value === "string" && ACTOR_UUID.test(value)) ids.add(value);
      }
    }
  }
  return ids;
}

function canonical(value: unknown): string {
  if (value === null || typeof value !== "object") return JSON.stringify(value);
  if (Array.isArray(value)) return "[" + value.map(canonical).join(",") + "]";
  const record = value as Record<string, unknown>;
  return "{" + Object.keys(record).sort().map(key => JSON.stringify(key) + ":" + canonical(record[key])).join(",") + "}";
}

async function sha256(value: unknown): Promise<string> {
  const bytes = new TextEncoder().encode(canonical(value));
  const digest = await crypto.subtle.digest("SHA-256", bytes);
  return [...new Uint8Array(digest)].map(byte => byte.toString(16).padStart(2, "0")).join("");
}

function sortRowsByCanonicalValue(rows: unknown[]): unknown[] {
  return [...rows].sort((a, b) => canonical(a).localeCompare(canonical(b)));
}

export async function fingerprintPackage(manifest: unknown): Promise<string> {
  return await sha256({ fingerprint_version: 1, manifest });
}

export async function fingerprintTargetRows(rowsByTable: Record<string, unknown[]>): Promise<string> {
  const normalized: Record<string, unknown[]> = {};
  for (const table of Object.keys(rowsByTable).sort()) {
    normalized[table] = sortRowsByCanonicalValue(rowsByTable[table] || []);
  }
  return await sha256({ fingerprint_version: 1, target_rows: normalized });
}

export async function fingerprintPreview(preview: unknown): Promise<string> {
  return await sha256({ fingerprint_version: 1, preview });
}

/**
 * A receipt binds a complete plan. INSERT/UPDATE rows are marked "review"
 * because they require later explicit user confirmation, not because they
 * are blocked. Conflicts, blocked rows, unresolved actors and assets fail closed.
 */
export function canIssuePreviewReceipt({
  previewStatus,
  complete,
  rowPlan,
  tableConflicts,
  actorGate,
  assetsGate,
}: {
  previewStatus: string;
  complete: boolean;
  rowPlan: { status?: string; counts?: { conflict?: number; blocked?: number }; rows?: Array<{ status?: string; reason?: string; table?: string }> } | null;
  tableConflicts: number;
  actorGate: string;
  assetsGate: string;
}): boolean {
  const blockedCount = Number(rowPlan?.counts?.blocked || 0);
  const blockedRows = (rowPlan?.rows || []).filter(row => row.status === "blocked");
  const onlyKnownScopeExclusions = blockedCount === 0
    ? true
    : blockedRows.length === blockedCount &&
      blockedRows.every(row => row.reason === "TABLE_NOT_IN_CORE_V1_WRITE_SCOPE");
  const planStatusAcceptable = rowPlan?.status === "ready" ||
    rowPlan?.status === "manual_review" ||
    (rowPlan?.status === "blocked" && blockedCount > 0 && onlyKnownScopeExclusions);
  return previewStatus === "read_only_ready" &&
    complete === true &&
    planStatusAcceptable &&
    Number(rowPlan?.counts?.conflict || 0) === 0 &&
    onlyKnownScopeExclusions &&
    tableConflicts === 0 &&
    actorGate === "not_applicable" &&
    (assetsGate === "not_selected" || assetsGate === "excluded_db_only_restore");
}
