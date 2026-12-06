export function mergeAuditRowsById(...groups: Array<Array<Record<string, unknown>>>) {
  const rows = new Map<string, Record<string, unknown>>();
  for (const group of groups) for (const row of group) {
    const id = String(row.id ?? "");
    if (!id) throw new Error("Audit row without stable id.");
    rows.set(id, row);
  }
  return [...rows.values()].sort((a, b) =>
    String(a.changed_at ?? "").localeCompare(String(b.changed_at ?? "")) ||
    String(a.id ?? "").localeCompare(String(b.id ?? ""))
  );
}

export function isAuditParentScopeValid(
  rows: Array<Record<string, unknown>>,
  foreignKey: string,
  allowedParentIds: Set<string>
) {
  return rows.every(row => {
    const value = row[foreignKey];
    return value !== null && value !== undefined && allowedParentIds.has(String(value));
  });
}

export function isSuspensionAuditScopeValid(
  rows: Array<Record<string, unknown>>,
  allowedSuspensionIds: Set<string>,
  allowedExceptionIds: Set<string>
) {
  return rows.every(row => {
    const suspensionId = row.suspension_id;
    const exceptionId = row.exception_id;
    if (suspensionId == null && exceptionId == null) return false;
    if (suspensionId != null && !allowedSuspensionIds.has(String(suspensionId))) return false;
    if (exceptionId != null && !allowedExceptionIds.has(String(exceptionId))) return false;
    return true;
  });
}


/** Adds the append-only audit history whenever disciplinary history is selected. */
export function normalizeBackupCategories(categories: string[]) {
  const normalized = [...categories];
  if (normalized.includes("discipline_history") && !normalized.includes("audit_history")) normalized.push("audit_history");
  return normalized;
}
