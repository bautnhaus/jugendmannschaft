import {
  isAuditParentScopeValid,
  isSuspensionAuditScopeValid,
  mergeAuditRowsById,
  normalizeBackupCategories,
} from "./audit-export-contract.ts";

Deno.test("audit rows are merged by stable id and sorted chronologically", () => {
  const rows = mergeAuditRowsById(
    [{ id: "b", changed_at: "2026-01-02" }],
    [{ id: "a", changed_at: "2026-01-01" }, { id: "b", changed_at: "2026-01-02" }],
  );
  if (rows.length !== 2 || rows[0].id !== "a" || rows[1].id !== "b") {
    throw new Error("Audit merge must deduplicate stable IDs and sort.");
  }
});

Deno.test("audit merge rejects rows without stable ids", () => {
  let rejected = false;
  try { mergeAuditRowsById([{ changed_at: "2026-01-01" }]); } catch { rejected = true; }
  if (!rejected) throw new Error("Missing audit ID must be rejected.");
});

Deno.test("single-parent audit rows must resolve inside the authorized scope", () => {
  const allowed = new Set(["event-1"]);
  if (!isAuditParentScopeValid([{ event_id: "event-1" }], "event_id", allowed)) throw new Error("Valid parent rejected.");
  if (isAuditParentScopeValid([{ event_id: "event-2" }], "event_id", allowed)) throw new Error("Foreign parent accepted.");
  if (isAuditParentScopeValid([{ event_id: null }], "event_id", allowed)) throw new Error("Null parent accepted.");
});

Deno.test("suspension audit accepts suspension and exception-only rows", () => {
  const suspensions = new Set(["s-1"]);
  const exceptions = new Set(["x-1"]);
  const rows = [
    { suspension_id: "s-1", exception_id: null },
    { suspension_id: null, exception_id: "x-1" },
    { suspension_id: "s-1", exception_id: "x-1" },
  ];
  if (!isSuspensionAuditScopeValid(rows, suspensions, exceptions)) throw new Error("Valid suspension/exception audit rejected.");
});

Deno.test("suspension audit rejects unresolved and out-of-scope references", () => {
  const suspensions = new Set(["s-1"]);
  const exceptions = new Set(["x-1"]);
  const invalid = [
    { suspension_id: null, exception_id: null },
    { suspension_id: "s-foreign", exception_id: null },
    { suspension_id: null, exception_id: "x-foreign" },
  ];
  if (isSuspensionAuditScopeValid(invalid, suspensions, exceptions)) throw new Error("Invalid audit scope accepted.");
});

Deno.test("discipline history automatically includes append-only audit history", () => {
  const categories = normalizeBackupCategories(["team_core", "discipline_history"]);
  if (!categories.includes("audit_history")) throw new Error("Discipline backup must include audit history.");
  if (categories.filter(category => category === "audit_history").length !== 1) throw new Error("Audit history must be included exactly once.");
});

Deno.test("audit history remains optional when discipline history is not selected", () => {
  const categories = normalizeBackupCategories(["team_core", "training"]);
  if (categories.includes("audit_history")) throw new Error("Unselected audit history must remain excluded.");
});
