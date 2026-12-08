// Restore V2 Schritt 5 – Disziplin-Verbund: reine Planer-Tests (keine Datenbank).
import { assertEquals } from "jsr:@std/assert@1";
import { buildRestoreRowPlan } from "./restore-row-plan.js";
import { buildMergePreview } from "./restore-planner.js";
import { canIssuePreviewReceipt } from "./restore-preview-fingerprint.ts";
import { validateRestoreApplyPlan } from "./restore-apply-contract.ts";
import { areaOfTable, buildRestoreReviewModel, confirmedRowKeys } from "../../../src/backup/restore-review-model.js";

const T = "a9b20000-0000-4000-8000-0000000000a1";
const P1 = "a9b20000-0000-4000-8000-0000000000e1";
const P2 = "a9b20000-0000-4000-8000-0000000000e2";
const SEASON = "a9b20000-0000-4000-8000-0000000000c1";
const TR = "a9b20000-0000-4000-8000-000000000101";
const MD = "a9b20000-0000-4000-8000-000000000201";
const MD_PAST = "a9b20000-0000-4000-8000-000000000202";
const id = (n: number) => "a9b20000-0000-4000-8000-" + String(n).padStart(12, "0");
const ts = "2026-11-01T10:00:00+00:00";
const NOW = Date.parse("2026-12-08T12:00:00Z");

const player = (pid: string, extra = {}) => ({ id: pid, team_id: T, name: "Spieler " + pid.slice(-2), first_name: "S", last_name: pid.slice(-2), birth_year: 2014, preferred_foot: "left", level: "medium", notes: null, active: true, created_at: ts, updated_at: ts, ...extra });
const matchday = (mid: string, date: string) => ({ id: mid, team_id: T, match_date: date, name: null, opponent: "FC", location: null, notes: null, kickoff_time: null, duration_minutes: 60, game_type: "Meisterschaft", status: "planned", season_id: null, created_at: ts, updated_at: ts });
const event = (eid: string, pid: string | null, type = "yellow_card", extra = {}) => ({
  id: eid, team_id: T, season_id: SEASON, training_id: TR, training_date_snapshot: "2026-11-01", training_name_snapshot: "Training",
  player_id: pid, player_name_snapshot: "Spieler", event_type: type, reason: type === "positive_star" ? null : "Grund", status: "active",
  awarded_by: null, awarded_at: ts, voided_by: null, voided_at: null, void_reason: null, created_at: ts, updated_at: ts, ...extra,
});
const suspension = (sid: string, eid: string, pid: string | null, extra = {}) => ({
  id: sid, team_id: T, season_id: SEASON, player_id: pid, player_name_snapshot: "Spieler", source_event_id: eid, suspension_type: "red", status: "open",
  intended_matchday_id: MD, intended_matchday_date_snapshot: "2026-12-20", intended_matchday_opponent_snapshot: "FC",
  served_matchday_id: null, served_matchday_date_snapshot: null, served_matchday_opponent_snapshot: null,
  created_by: null, created_at: ts, served_at: null, expired_at: null, voided_by: null, voided_at: null, void_reason: null, manual_target_locked: false, ...extra,
});
const exception = (xid: string, sid: string, pid: string | null) => ({
  id: xid, suspension_id: sid, team_id: T, team_name_snapshot: "A", player_id: pid, player_name_snapshot: "Spieler", matchday_id: MD,
  matchday_date_snapshot: "2026-12-20", matchday_opponent_snapshot: "FC", reason: "Ausnahme", granted_by: null, granted_by_snapshot: null,
  granted_at: ts, revoked_by: null, revoked_by_snapshot: null, revoked_at: null, revoke_reason: null,
});
const reset = (rid: string, pid: string | null, mid = MD, status = "pending") => ({
  id: rid, team_id: T, team_name_snapshot: "A", season_id: SEASON, season_name_snapshot: "S", player_id: pid, player_name_snapshot: "Spieler",
  matchday_id: mid, matchday_date_snapshot: "2026-12-20", matchday_opponent_snapshot: "FC", status, reason: "früher frei",
  created_by: null, created_by_snapshot: null, created_at: ts, applied_at: null, cancelled_by: null, cancelled_by_snapshot: null, cancelled_at: null, cancel_reason: null,
});
const reminder = (nid: string, pid: string | null, extra = {}) => ({
  id: nid, team_id: T, team_name_snapshot: "A", player_id: pid, player_name_snapshot: "Spieler", source_matchday_id: MD,
  source_matchday_date_snapshot: "2026-12-20", source_matchday_opponent_snapshot: "FC", source_nomination_snapshot: null, status: "pending",
  reason: "später nominieren", created_by: null, created_by_snapshot: null, created_at: ts, fulfilled_matchday_id: null,
  fulfilled_matchday_date_snapshot: null, fulfilled_at: null, cancelled_by: null, cancelled_by_snapshot: null, cancelled_at: null, cancel_reason: null, ...extra,
});
const eventAudit = (aid: string, eid: string) => ({ id: aid, event_id: eid, action: "created", old_values: null, new_values: { status: "active" }, reason: null, changed_by: null, changed_at: ts, changed_by_snapshot: "Trainer" });
const susAudit = (aid: string, sid: string | null, xid: string | null) => ({ id: aid, suspension_id: sid, exception_id: xid, action: xid ? "exception_granted" : "created", old_values: null, new_values: {}, reason: xid ? "Ausnahme" : null, changed_by: null, changed_at: ts, changed_by_snapshot: null });

const DISC = ["training_behavior_events", "training_suspensions", "training_suspension_exceptions", "matchday_early_suspension_resets", "matchday_nomination_reminders"];
const AUD = ["training_behavior_event_audit", "training_suspension_audit", "matchday_early_suspension_reset_audit", "matchday_nomination_reminder_audit"];
const emptyTarget = () => Object.fromEntries([...DISC, ...AUD, "players", "matchdays", "matchday_players"].map(t => [t, []]));
const plan = (backup: any, target: any, tables = [...DISC, ...AUD]) =>
  buildRestoreRowPlan({ backupData: backup, targetData: { ...emptyTarget(), ...target }, tableNames: tables, targetTeamId: T, now: NOW }) as any;
const byId = (p: any, rid: string) => p.rows.find((r: any) => r.identity?.id === rid);

Deno.test("Schritt 5: gelöschter und wiederhergestellter Spieler – Einträge werden neu verknüpft", () => {
  const e1 = id(1), s1 = id(2), x1 = id(3), r1 = id(4), n1 = id(5);
  const backup = {
    players: [player(P1)],
    training_behavior_events: [event(e1, P1, "red_card")], training_suspensions: [suspension(s1, e1, P1)],
    training_suspension_exceptions: [exception(x1, s1, P1)], matchday_early_suspension_resets: [reset(r1, P1)],
    matchday_nomination_reminders: [reminder(n1, P1)],
    training_behavior_event_audit: [], training_suspension_audit: [], matchday_early_suspension_reset_audit: [], matchday_nomination_reminder_audit: [],
  };
  // Heute: Spieler gelöscht → alle player_id sind leer (ON DELETE SET NULL).
  const target = {
    players: [], matchdays: [matchday(MD, "2026-12-20")],
    training_behavior_events: [event(e1, null, "red_card")], training_suspensions: [suspension(s1, e1, null)],
    training_suspension_exceptions: [exception(x1, s1, null)], matchday_early_suspension_resets: [reset(r1, null)],
    matchday_nomination_reminders: [reminder(n1, null)],
  };
  const p = plan(backup, target, ["players", ...DISC, ...AUD]);
  for (const rid of [e1, s1, x1, r1, n1]) {
    const row = byId(p, rid);
    assertEquals(row.operation, "relink", rid);
    assertEquals(row.status, "manual_review");
    assertEquals(row.relinkData, { player_id: P1 });
  }
  assertEquals(p.counts.relink, 5);
  assertEquals(p.counts.insert, 1); // der Spieler selbst
  assertEquals(p.counts.review, 6);
  assertEquals(p.status, "manual_review");
  assertEquals(p.deleteCount, 0);
});

Deno.test("Schritt 5: vorhandene Einträge bleiben, auch wenn sie abweichen; kein Konflikt in der Tabellenvorschau", () => {
  const e1 = id(11);
  const backup = { training_behavior_events: [event(e1, P1)] };
  const target = { players: [player(P1)], training_behavior_events: [event(e1, P1, "yellow_card", { status: "voided", voided_at: ts, void_reason: "Irrtum" })] };
  const p = plan(backup, target, ["training_behavior_events"]);
  assertEquals(byId(p, e1).operation, "keep");
  assertEquals(byId(p, e1).reason, "DISCIPLINE_CURRENT_KEPT");
  const merge: any = buildMergePreview(backup, target, ["training_behavior_events"]);
  assertEquals(merge.conflicts, 0);
  assertEquals(merge.tables[0].currentKept, 1);
});

Deno.test("Schritt 5: fehlende Kette wird vollständig ergänzt (Karte → Sperre → Ausnahme → Protokolle)", () => {
  const e1 = id(21), s1 = id(22), x1 = id(23), a1 = id(24), a2 = id(25), a3 = id(26);
  const backup = {
    training_behavior_events: [event(e1, P1, "red_card")], training_suspensions: [suspension(s1, e1, P1)],
    training_suspension_exceptions: [exception(x1, s1, P1)], matchday_early_suspension_resets: [], matchday_nomination_reminders: [],
    training_behavior_event_audit: [eventAudit(a1, e1)], training_suspension_audit: [susAudit(a2, s1, null), susAudit(a3, null, x1)],
    matchday_early_suspension_reset_audit: [], matchday_nomination_reminder_audit: [],
  };
  const p = plan(backup, { players: [player(P1)], matchdays: [matchday(MD, "2026-12-20")] });
  for (const rid of [e1, s1, x1, a1, a2, a3]) assertEquals(byId(p, rid).operation, "insert", rid);
  assertEquals(byId(p, e1).insertData.team_id, T);
  assertEquals(Object.keys(byId(p, s1).insertData).length, 22);
  assertEquals(p.counts.insert, 6);
  assertEquals(p.counts.blocked, 0);
});

Deno.test("Schritt 5: Widersprüche werden weggelassen (Eltern vorhanden, doppelte aktive Karte, offene Vormerkung)", () => {
  const e1 = id(31), s1 = id(32), e2 = id(33), eCur = id(34), n1 = id(35), nCur = id(36);
  const backup = {
    training_behavior_events: [event(e2, P1)], training_suspensions: [suspension(s1, e1, P1)],
    matchday_nomination_reminders: [reminder(n1, P1)],
  };
  const target = {
    players: [player(P1)], matchdays: [matchday(MD, "2026-12-20")],
    training_behavior_events: [event(e1, P1, "red_card"), event(eCur, P1, "red_card")],
    matchday_nomination_reminders: [reminder(nCur, P1)],
  };
  const p = plan(backup, target, ["training_behavior_events", "training_suspensions", "matchday_nomination_reminders"]);
  assertEquals(byId(p, s1).reason, "DISCIPLINE_PARENT_PRESENT"); // Karte existiert noch, Sperre fehlt
  assertEquals(byId(p, e2).reason, "DISCIPLINE_UNIQUE_CONFLICT"); // schon eine aktive Karte in diesem Training
  assertEquals(byId(p, n1).reason, "DISCIPLINE_UNIQUE_CONFLICT"); // schon eine offene Vormerkung
  assertEquals(p.counts.skip, 3);
  assertEquals(p.status, "ready");
});

Deno.test("Schritt 5: Neu-Verknüpfen kollidiert mit heutiger aktiver Karte → weglassen", () => {
  const e1 = id(41), e2 = id(42);
  const backup = { training_behavior_events: [event(e1, P1)] };
  const target = { players: [player(P1)], training_behavior_events: [event(e1, null), event(e2, P1)] };
  const p = plan(backup, target, ["training_behavior_events"]);
  assertEquals(byId(p, e1).operation, "skip");
  assertEquals(byId(p, e1).reason, "DISCIPLINE_RELINK_CONFLICT");
});

Deno.test("Schritt 5: Spieler fehlt nach dem Restore → weder ergänzen noch verknüpfen", () => {
  const e1 = id(51), e2 = id(52);
  const backup = { training_behavior_events: [event(e1, P2), event(e2, P2, "positive_star")] };
  const target = { players: [player(P1)], training_behavior_events: [event(e2, null, "positive_star")] };
  const p = plan(backup, target, ["training_behavior_events"]);
  assertEquals(byId(p, e1).reason, "DISCIPLINE_PLAYER_NOT_AVAILABLE");
  assertEquals(byId(p, e2).reason, "DISCIPLINE_PLAYER_NOT_AVAILABLE");
});

Deno.test("Schritt 5: Hinweise für offene Sperre mit vergangenem Spieltag und für nominierten gesperrten Spieler", () => {
  const e1 = id(61), s1 = id(62), e2 = id(63), s2 = id(64), r1 = id(65);
  const backup = {
    training_behavior_events: [event(e1, P1, "red_card"), event(e2, P2, "red_card", { training_id: id(66) })],
    training_suspensions: [suspension(s1, e1, P1, { intended_matchday_id: MD_PAST }), suspension(s2, e2, P2)],
    matchday_early_suspension_resets: [reset(r1, P1, MD_PAST)],
  };
  const target = {
    players: [player(P1), player(P2)], matchdays: [matchday(MD, "2026-12-20"), matchday(MD_PAST, "2026-11-20")],
    matchday_players: [{ matchday_id: MD, player_id: P2, available: true, team_number: null, goalkeeper: false, played: null }],
  };
  const p = plan(backup, target, ["training_behavior_events", "training_suspensions", "matchday_early_suspension_resets"]);
  assertEquals(byId(p, s1).notices, ["OPEN_SUSPENSION_TARGET_OUTDATED"]);
  assertEquals(byId(p, s2).notices, ["SUSPENDED_PLAYER_NOMINATED"]);
  assertEquals(byId(p, r1).notices, ["PENDING_RESET_MATCHDAY_OUTDATED"]);
});

Deno.test("Schritt 5: ungültige Werte, fremde Mannschaft und Zeit in der Zukunft blockieren", () => {
  const p = plan({
    training_behavior_events: [
      event(id(71), P1, "yellow_card", { reason: " " }),
      event(id(72), P1, "red_card", { team_id: "a9b20000-0000-4000-8000-0000000000b1" }),
      event(id(73), P1, "red_card", { created_at: "2027-01-01T00:00:00Z" }),
    ],
    training_suspensions: [suspension(id(74), id(75), P1, { status: "served" })],
  }, { players: [player(P1)] }, ["training_behavior_events", "training_suspensions"]);
  assertEquals(p.counts.blocked, 4);
  assertEquals(p.rows.every((r: any) => r.reason === "DISCIPLINE_VALUE_INVALID"), true);
  assertEquals(p.status, "blocked");
});

Deno.test("Schritt 5: Spielarten-Einstellungen bleiben ausgenommen; Beleg weiterhin möglich", () => {
  const e1 = id(81);
  const p = plan({
    training_behavior_events: [event(e1, P1)],
    team_suspension_game_type_settings: [{ team_id: T, updated_at: ts, updated_by: null }],
    team_suspension_game_types: [{ team_id: T, game_type: "Meisterschaft", created_at: ts }],
  }, { players: [player(P1)] }, ["training_behavior_events", "team_suspension_game_type_settings", "team_suspension_game_types"]);
  assertEquals(byId(p, e1).operation, "insert");
  assertEquals(p.rows.filter((r: any) => r.reason === "TABLE_NOT_IN_CORE_V1_WRITE_SCOPE").length, 2);
  assertEquals(canIssuePreviewReceipt({ previewStatus: "read_only_ready", complete: true, rowPlan: p, tableConflicts: 0, actorGate: "not_applicable", assetsGate: "not_selected" }), true);
});

Deno.test("Schritt 5: Protokoll eines vorhandenen Eintrags wird ergänzt, eines fehlenden nicht", () => {
  const e1 = id(91), e2 = id(92), a1 = id(93), a2 = id(94);
  const p = plan({ training_behavior_event_audit: [eventAudit(a1, e1), eventAudit(a2, e2)] },
    { players: [player(P1)], training_behavior_events: [event(e1, P1)] }, ["training_behavior_event_audit"]);
  assertEquals(byId(p, a1).operation, "insert");
  assertEquals(byId(p, a2).operation, "skip");
  assertEquals(byId(p, a2).reason, "DISCIPLINE_PARENT_NOT_RESTORED");
});

Deno.test("Schritt 5 Anzeige: Neu-Verknüpfen als Aktualisierung, Hinweise, Weglassen, Protokolle in einem Bereich", () => {
  const e1 = id(101), s1 = id(102), e2 = id(103), s2 = id(104), a1 = id(105), e3 = id(106);
  const backup = {
    players: [player(P1)],
    training_behavior_events: [event(e1, P1, "red_card"), event(e2, P1, "red_card", { training_id: id(107) }), event(e3, P1, "yellow_card", { training_id: id(108) })],
    training_suspensions: [suspension(s1, e1, P1), suspension(s2, e2, P1, { intended_matchday_id: MD_PAST })],
    training_behavior_event_audit: [eventAudit(a1, e2)],
    team_suspension_game_types: [{ team_id: T, game_type: "Meisterschaft", created_at: ts }],
  };
  // Heute: Spieler gelöscht; e1/s1 vorhanden ohne Spieler; e3 heute mit abweichendem Grund vorhanden.
  const target = {
    players: [], matchdays: [matchday(MD, "2026-12-20"), matchday(MD_PAST, "2026-11-20")],
    training_behavior_events: [event(e1, null, "red_card"), event(e3, null, "yellow_card", { training_id: id(108), reason: "anders" })],
    training_suspensions: [suspension(s1, e1, null)],
  };
  const tables = ["players", "training_behavior_events", "training_suspensions", "training_behavior_event_audit", "team_suspension_game_types"];
  const p = plan(backup, target, tables);
  const model = buildRestoreReviewModel({
    preview: { restore_plan: p, receipt: { preview_id: "x", expires_at: new Date(NOW + 600000).toISOString() }, receipt_binding: {} },
    manifest: { snapshot: { data: backup } }, now: NOW,
  });
  const events = model.areas.find((a: any) => a.table === "training_behavior_events");
  assertEquals(events.label, "Sterne und Karten");
  const relinks = events.updates.filter((e: any) => e.relink);
  assertEquals(relinks.length, 2); // e1 und e3 (e3: Spieler wird wieder zugeordnet, Grund bleibt)
  assertEquals(relinks[0].changes, [{ field: "player_id", label: "Spieler", current: "– (nicht zugeordnet)", next: "Spieler e1" }]);
  assertEquals(relinks[0].reasonText, "Spieler wird wieder zugeordnet");
  assertEquals(events.inserts[0].subtitle, "Rote Karte · Training 01.11.2026");
  const audit = model.areas.find((a: any) => a.table === "discipline_audit");
  assertEquals(audit.label, "Änderungsprotokolle (Sterne, Karten, Sperren)");
  assertEquals(audit.inserts.length, 1);
  assertEquals(model.notices.map((n: any) => n.text), ["Offene Sperre: der geplante Spieltag fehlt oder liegt in der Vergangenheit. Bitte danach in der App prüfen."]);
  assertEquals(model.totals.relink, 3);
  assertEquals(model.totals.update, 3);
  assertEquals(model.excludedLabels.includes("Spielarten für Sperren"), true);
  assertEquals(model.state, "ready");
  const keys = confirmedRowKeys(p);
  assertEquals(keys.includes("training_behavior_events:" + e1) && keys.includes("training_suspensions:" + s1), true);
  assertEquals(areaOfTable("training_suspension_audit"), "discipline_audit");
  assertEquals(areaOfTable("players"), "players");
});

Deno.test("Schritt 5 Anzeige: weggelassene Einträge mit Klartext-Grund", () => {
  const e1 = id(111), s1 = id(112), s2 = id(113);
  const backup = { training_behavior_events: [event(e1, P1, "red_card")], training_suspensions: [suspension(s1, e1, P1), suspension(s2, id(119), P1)] };
  const target = { players: [player(P1)], matchdays: [matchday(MD, "2026-12-20")], training_behavior_events: [event(e1, P1, "red_card")] };
  const p = plan(backup, target, ["training_behavior_events", "training_suspensions"]);
  const model = buildRestoreReviewModel({ preview: { restore_plan: p }, manifest: { snapshot: { data: backup } }, now: NOW });
  const texts = model.skippedEntries.map((e: any) => e.areaLabel + ": " + e.reasonText).sort();
  assertEquals(texts, [
    "Sperren: der zugehörige Eintrag wird nicht wiederhergestellt",
    "Sperren: gehört zu einem Eintrag, der heute schon vorhanden ist – der aktuelle Stand bleibt",
  ]);
});

Deno.test("Schritt 5 Vertrag: Planer-Ausgabe ist gültig; Manipulationen werden abgelehnt", () => {
  const e1 = id(121), s1 = id(122), e2 = id(123), a1 = id(124);
  const backup = {
    players: [player(P1)],
    training_behavior_events: [event(e1, P1, "red_card"), event(e2, P1, "positive_star", { training_id: id(125) })],
    training_suspensions: [suspension(s1, e1, P1)],
    training_behavior_event_audit: [eventAudit(a1, e2)],
  };
  const target = { players: [], matchdays: [matchday(MD, "2026-12-20")], training_behavior_events: [event(e1, null, "red_card")], training_suspensions: [suspension(s1, e1, null)] };
  const p = plan(backup, target, ["players", "training_behavior_events", "training_suspensions", "training_behavior_event_audit"]);
  const keys = confirmedRowKeys(p);
  const ok = validateRestoreApplyPlan({ plan: p, targetTeamId: T, confirmedRowKeys: keys });
  assertEquals(ok.ok, true);
  assertEquals(ok.counts.relink, 2);
  assertEquals(ok.writeCount, 2 + 3); // 2× neu verknüpfen + Spieler, Stern, Protokoll
  const check = (mutate: (q: any) => void, k = keys) => {
    const q = structuredClone(p); mutate(q);
    return validateRestoreApplyPlan({ plan: q, targetTeamId: T, confirmedRowKeys: k }).code;
  };
  assertEquals(check(() => {}, keys.filter((k: string) => k !== "training_suspensions:" + s1)), "ROW_CONFIRMATION_MISMATCH");
  assertEquals(check((q) => { byId(q, e2).insertData.team_id = "a9b20000-0000-4000-8000-0000000000b1"; }), "INSERT_SCOPE_OR_ID_MISMATCH");
  assertEquals(check((q) => { byId(q, e2).insertData.extra = 1; }), "INSERT_FIELD_NOT_ALLOWED");
  assertEquals(check((q) => { delete byId(q, e2).insertData.reason; }), "INSERT_FIELD_NOT_ALLOWED");
  assertEquals(check((q) => { byId(q, s1).relinkData.extra = 1; }), "ROW_OPERATION_NOT_APPLYABLE");
  assertEquals(check((q) => { const r = byId(q, a1); r.operation = "relink"; r.relinkData = { player_id: P1 }; delete r.insertData; }), "ROW_OPERATION_NOT_APPLYABLE");
  assertEquals(check((q) => { byId(q, e1).identity = { id: e1, x: 1 }; }), "ROW_IDENTITY_INVALID");
  assertEquals(check((q) => { q.counts.relink = 1; }), "PLAN_COUNTS_MISMATCH");
  // Unbekannter Grund beim Weglassen
  const q = structuredClone(p);
  q.rows.push({ table: "training_suspensions", identity: { id: id(126) }, operation: "skip", status: "ready", reason: "WHATEVER" });
  assertEquals(validateRestoreApplyPlan({ plan: q, targetTeamId: T, confirmedRowKeys: keys }).code, "ROW_OPERATION_NOT_APPLYABLE");
});
