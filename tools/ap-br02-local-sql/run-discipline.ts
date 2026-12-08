// Restore V2 Schritt 5 – lokaler Test: echter Planer (JS) + echte Apply-Funktion (SQL)
// mit den Disziplin-Tabellen nach DEV-Schema-Lesung 08.12.2026. Nur lokaler Wegwerf-Postgres.
import { buildRestoreRowPlan } from "../../src/backup/restore-row-plan.js";
import { confirmedRowKeys } from "../../src/backup/restore-review-model.js";
const SOCK = Deno.env.get("APBR02_PG_SOCKET") || "/var/tmp/apbr02pg";
const PORT = Deno.env.get("APBR02_PG_PORT") || "55432";
const REPO = new URL("../../", import.meta.url).pathname.replace(/\/$/, "");
const DIR = new URL("./", import.meta.url).pathname;
const MIG = "supabase/migrations/20261208220000_ap_br02_restore_apply_v1_discipline.sql";
const RB = "supabase/rollback/20261208220000_ap_br02_restore_apply_v1_discipline_rollback.sql";
const BASE = "supabase/migrations/20261208200000_ap_br02_restore_apply_v1_matchday_players.sql";
function psql(db: string, sql: string, file?: string) {
  const args = ["-h", SOCK, "-p", PORT, "-U", "postgres", "-d", db, "-tAq", "-v", "ON_ERROR_STOP=1"];
  if (file) args.push("-f", file); else args.push("-c", sql);
  const out = new Deno.Command("psql", { args, stdout: "piped", stderr: "piped" }).outputSync();
  return { ok: out.success, out: new TextDecoder().decode(out.stdout).trim(), err: new TextDecoder().decode(out.stderr).trim() };
}
const q = (v: unknown) => "'" + JSON.stringify(v).replaceAll("'", "''") + "'::jsonb";
const A = "a9b20000-0000-4000-8000-0000000000a1", B = "a9b20000-0000-4000-8000-0000000000b1";
const actor = "f2793be5-3ed2-4a08-819e-e5a0b6f3e3ee", ghost = "0d000000-0000-4000-8000-00000000dead";
const SEASON = "a9b20000-0000-4000-8000-0000000000c1";
const p1 = "a9b20000-0000-4000-8000-0000000000e1", p2 = "a9b20000-0000-4000-8000-0000000000e2";
const m1 = "a9b20000-0000-4000-8000-000000000201";
const TR1 = "a9b20000-0000-4000-8000-000000000101", TR2 = "a9b20000-0000-4000-8000-000000000102", TR3 = "a9b20000-0000-4000-8000-000000000103";
const id = (n: number) => "a9b20000-0000-4000-8000-" + String(n).padStart(12, "0");
const [e2, e3, e4, e5, s2, s3, x2, r2, n2, ae2, ae3, as3, eB] = [id(902), id(903), id(904), id(905), id(912), id(913), id(922), id(932), id(942), id(952), id(953), id(963), id(999)];
const ts = "2026-11-01T10:00:00+00:00";
const NOW = Date.parse("2026-12-08T12:00:00Z");

const player = (pid: string) => ({ id: pid, team_id: A, name: "Spieler " + pid.slice(-2), first_name: "S", last_name: pid.slice(-2), birth_year: 2014, preferred_foot: "left", level: "medium", notes: null, active: true, created_at: ts, updated_at: ts });
const matchday = { id: m1, team_id: A, match_date: "2026-12-20", name: "Spiel", opponent: "FC", location: "Platz", notes: null, kickoff_time: "10:00:00", duration_minutes: 60, game_type: "league", status: "planned", season_id: null, created_at: ts, updated_at: ts };
const event = (eid: string, pid: string | null, tr: string, type = "red_card", extra = {}) => ({
  id: eid, team_id: A, season_id: SEASON, training_id: tr, training_date_snapshot: "2026-11-01", training_name_snapshot: "Training",
  player_id: pid, player_name_snapshot: "Spieler", event_type: type, reason: "Grund", status: "active",
  awarded_by: actor, awarded_at: ts, voided_by: null, voided_at: null, void_reason: null, created_at: ts, updated_at: ts, ...extra });
const suspension = (sid: string, eid: string, pid: string | null, extra = {}) => ({
  id: sid, team_id: A, season_id: SEASON, player_id: pid, player_name_snapshot: "Spieler", source_event_id: eid, suspension_type: "red", status: "open",
  intended_matchday_id: m1, intended_matchday_date_snapshot: "2026-12-20", intended_matchday_opponent_snapshot: "FC",
  served_matchday_id: null, served_matchday_date_snapshot: null, served_matchday_opponent_snapshot: null,
  created_by: ghost, created_at: ts, served_at: null, expired_at: null, voided_by: null, voided_at: null, void_reason: null, manual_target_locked: false, ...extra });
const exception = (pid: string | null) => ({ id: x2, suspension_id: s2, team_id: A, team_name_snapshot: "A", player_id: pid, player_name_snapshot: "Spieler", matchday_id: m1,
  matchday_date_snapshot: "2026-12-20", matchday_opponent_snapshot: "FC", reason: "Ausnahme", granted_by: actor, granted_by_snapshot: "Admin", granted_at: ts,
  revoked_by: null, revoked_by_snapshot: null, revoked_at: null, revoke_reason: null });
const reset = (pid: string | null) => ({ id: r2, team_id: A, team_name_snapshot: "A", season_id: SEASON, season_name_snapshot: "S", player_id: pid, player_name_snapshot: "Spieler",
  matchday_id: m1, matchday_date_snapshot: "2026-12-20", matchday_opponent_snapshot: "FC", status: "pending", reason: "früher frei",
  created_by: actor, created_by_snapshot: "Admin", created_at: ts, applied_at: null, cancelled_by: null, cancelled_by_snapshot: null, cancelled_at: null, cancel_reason: null });
const reminder = (pid: string | null) => ({ id: n2, team_id: A, team_name_snapshot: "A", player_id: pid, player_name_snapshot: "Spieler", source_matchday_id: m1,
  source_matchday_date_snapshot: "2026-12-20", source_matchday_opponent_snapshot: "FC", source_nomination_snapshot: { goalkeeper: false }, status: "pending",
  reason: "später", created_by: actor, created_by_snapshot: "Admin", created_at: ts, fulfilled_matchday_id: null, fulfilled_matchday_date_snapshot: null,
  fulfilled_at: null, cancelled_by: null, cancelled_by_snapshot: null, cancelled_at: null, cancel_reason: null });
const eAudit = (aid: string, eid: string) => ({ id: aid, event_id: eid, action: "created", old_values: null, new_values: { status: "active" }, reason: null, changed_by: ghost, changed_at: ts, changed_by_snapshot: "Admin" });
const sAudit = (aid: string, sid: string) => ({ id: aid, suspension_id: sid, exception_id: null, action: "created", old_values: null, new_values: { status: "open" }, reason: null, changed_by: actor, changed_at: ts, changed_by_snapshot: "Admin" });

// Backup: p2 mit roter Karte → Sperre → Ausnahme, Rücksetzung, Vormerkung (Kette vollständig);
// p1 mit gelber Karte e3 + Sperre s3 + Protokolle (fehlen heute ganz); e4 (p1, TR2) kollidiert heute mit e5.
const backupData: any = {
  players: [player(p1), player(p2)],
  training_behavior_events: [event(e2, p2, TR1), event(e3, p1, TR3, "yellow_card"), event(e4, p1, TR2)],
  training_suspensions: [suspension(s2, e2, p2), suspension(s3, e3, p1, { suspension_type: "yellow" })],
  training_suspension_exceptions: [exception(p2)],
  matchday_early_suspension_resets: [reset(p2)],
  matchday_nomination_reminders: [reminder(p2)],
  training_behavior_event_audit: [eAudit(ae2, e2), eAudit(ae3, e3)],
  training_suspension_audit: [sAudit(as3, s3)],
  matchday_early_suspension_reset_audit: [],
  matchday_nomination_reminder_audit: [],
};
// Heute: Spieler p2 wurde gelöscht → alle seine player_id sind leer (ON DELETE SET NULL).
const targetData: any = {
  players: [player(p1)],
  matchdays: [matchday],
  matchday_players: [],
  training_behavior_events: [event(e2, null, TR1), event(e5, p1, TR2)],
  training_suspensions: [suspension(s2, e2, null, { created_by: null })],
  training_suspension_exceptions: [exception(null)],
  matchday_early_suspension_resets: [reset(null)],
  matchday_nomination_reminders: [reminder(null)],
  training_behavior_event_audit: [{ ...eAudit(ae2, e2), changed_by: null }],
  training_suspension_audit: [],
  matchday_early_suspension_reset_audit: [],
  matchday_nomination_reminder_audit: [],
};
const TABLES = ["players", "training_behavior_events", "training_suspensions", "training_suspension_exceptions", "matchday_early_suspension_resets",
  "matchday_nomination_reminders", "training_behavior_event_audit", "training_suspension_audit", "matchday_early_suspension_reset_audit", "matchday_nomination_reminder_audit"];
const fill = (table: string, rows: any[]) => rows.length ? `insert into public.${table} select * from jsonb_populate_recordset(null::public.${table}, ${q(rows)});\n` : "";
const seed = `
insert into auth.users values ('${actor}');
insert into teams values ('${A}', null), ('${B}', null);
insert into team_member_roles values ('${A}','${actor}','admin');
${fill("players", targetData.players)}${fill("matchdays", [matchday])}
${fill("training_behavior_events", [...targetData.training_behavior_events, event(eB, null, TR1, "red_card", { team_id: B })])}
${fill("training_suspensions", targetData.training_suspensions)}${fill("training_suspension_exceptions", targetData.training_suspension_exceptions)}
${fill("matchday_early_suspension_resets", targetData.matchday_early_suspension_resets)}${fill("matchday_nomination_reminders", targetData.matchday_nomination_reminders)}
${fill("training_behavior_event_audit", targetData.training_behavior_event_audit)}`;
const fp = (c: string) => c.repeat(64);
let dbn = 0;
const findRow = (plan: any, rid: string) => plan.rows.find((r: any) => r.identity?.id === rid);
function scenario(name: string, mutatePlan: (plan: any) => void, keys: (plan: any) => string[], between = "", migration = MIG, afterMigration = "") {
  const db = "d" + (++dbn);
  psql("postgres", `drop database if exists ${db}`); psql("postgres", `create database ${db}`);
  for (const f of [DIR + "schema.sql", DIR + "schema-matchday.sql", DIR + "schema-discipline.sql", REPO + "/" + migration, ...(afterMigration ? [REPO + "/" + afterMigration] : [])]) {
    const r = psql(db, "", f); if (!r.ok) throw new Error(f + ": " + r.err);
  }
  let r = psql(db, seed); if (!r.ok) throw new Error("seed: " + r.err);
  const plan: any = buildRestoreRowPlan({ backupData, targetData, tableNames: TABLES, targetTeamId: A, now: NOW });
  mutatePlan(plan);
  const pid = crypto.randomUUID();
  r = psql(db, `insert into ap_br02_private.restore_receipts(preview_id,actor_user_id,team_id,selected_club_id,package_fingerprint,preview_fingerprint,target_fingerprint,contract_version,package_version,snapshot_version,status,expires_at,restore_plan)
     values ('${pid}','${actor}','${A}',null,'${fp("a")}','${fp("b")}','${fp("c")}','restore-v1',1,17,'issued',now()+interval '15 minutes',${q(plan)});`);
  if (!r.ok) throw new Error(r.err);
  if (between) { r = psql(db, between); if (!r.ok) throw new Error("between: " + r.err); }
  const call = psql(db, `set request.jwt.claim.role='service_role'; select ap_br02_private.apply_restore_preview_receipt_v1('${pid}','${actor}','${A}','${fp("a")}','${fp("b")}','${fp("c")}',${q(keys(plan))})::text;`);
  const state = JSON.parse(psql(db, `select json_build_object(
    'players',(select count(*) from players where team_id='${A}'),
    'events',(select json_agg(right(id::text,3)||':'||coalesce(right(player_id::text,2),'-')||':'||coalesce(left(awarded_by::text,4),'-') order by id) from training_behavior_events where team_id='${A}'),
    'sus',(select json_agg(right(id::text,3)||':'||coalesce(right(player_id::text,2),'-')||':'||coalesce(left(created_by::text,4),'-') order by id) from training_suspensions),
    'exc',(select json_agg(coalesce(right(player_id::text,2),'-')) from training_suspension_exceptions),
    'res',(select json_agg(coalesce(right(player_id::text,2),'-')) from matchday_early_suspension_resets),
    'rem',(select json_agg(coalesce(right(player_id::text,2),'-')) from matchday_nomination_reminders),
    'ea',(select json_agg(right(id::text,3)||':'||coalesce(left(changed_by::text,4),'-') order by id) from training_behavior_event_audit),
    'sa',(select count(*) from training_suspension_audit),
    'attempts',(select count(*) from ap_br02_private.restore_attempts),
    'helper',(select count(*) from pg_proc where proname='apply_restore_discipline_rows_v1'))::text`).out);
  const code = (call.err.match(/RESTORE_[A-Z0-9_]+/) || [""])[0];
  console.log(`\n## ${name}\n  plan.counts=${JSON.stringify(plan.counts)} status=${plan.status}\n  result=${call.ok ? call.out : "ERROR " + (code || call.err)}\n  state=${JSON.stringify(state)}`);
  return { ok: call.ok, code, result: call.ok ? JSON.parse(call.out) : null, state };
}
const all = (plan: any) => confirmedRowKeys(plan);
const results: Record<string, boolean> = {};
const check = (n: string, cond: boolean) => { results[n] = cond; };
const before = (s: any) => s.state.players === 1 && JSON.stringify(s.state.events) === JSON.stringify(["902:-:f279", "905:e1:f279"]) && s.state.attempts === 0;

let s = scenario("1 Erfolgsfall: Spieler zurück, Kette neu verknüpft, fehlende Kette ergänzt, Widerspruch weggelassen", () => {}, all);
check("1", s.ok && s.result.relink_count === 5 && s.result.skip_count === 1 &&
  s.result.insert_count === 5 && // Spieler + e3 + s3 + ae3 + as3
  JSON.stringify(s.state.events) === JSON.stringify(["902:e2:f279", "903:e1:f279", "905:e1:f279"]) &&
  JSON.stringify(s.state.sus) === JSON.stringify(["912:e2:-", "913:e1:-"]) && // unbekanntes Konto → leer
  JSON.stringify(s.state.exc) === '["e2"]' && JSON.stringify(s.state.res) === '["e2"]' && JSON.stringify(s.state.rem) === '["e2"]' &&
  JSON.stringify(s.state.ea) === JSON.stringify(["952:-", "953:-"]) && s.state.sa === 1 && s.state.attempts === 1);
s = scenario("2 Fehlende Bestätigung einer Neu-Verknüpfung → Abbruch, nichts geändert", () => {}, (p) => all(p).filter((k: string) => k !== "training_suspensions:" + s2));
check("2", !s.ok && s.code === "RESTORE_APPLY_ROW_NOT_CONFIRMED" && before(s));
s = scenario("3 Inzwischen anders verknüpft → Abbruch (nie überschreiben)", () => {}, all, `update training_behavior_events set player_id='${p1}' where id='${e2}';`);
check("3", !s.ok && s.code === "RESTORE_APPLY_TARGET_CHANGED" && s.state.players === 1);
s = scenario("4 Inzwischen gleiche Karte angelegt → Abbruch", () => {}, all,
  `insert into training_behavior_events select * from jsonb_populate_record(null::training_behavior_events, ${q(event(e3, p1, TR3, "yellow_card"))});`);
check("4", !s.ok && s.code === "RESTORE_APPLY_TARGET_CHANGED" && s.state.players === 1);
s = scenario("5 Inzwischen andere aktive Karte im selben Training → Abbruch (Eindeutigkeit)", () => {}, all,
  `insert into training_behavior_events select * from jsonb_populate_record(null::training_behavior_events, ${q(event(id(906), p1, TR3))});`);
check("5", !s.ok && s.code === "RESTORE_APPLY_TARGET_CHANGED" && s.state.players === 1);
s = scenario("6 Manipulierter Plan: Ereignis für fremde Mannschaft", (plan) => { findRow(plan, e3).insertData.team_id = B; }, all);
check("6", !s.ok && s.code === "RESTORE_APPLY_LINK_SCOPE_INVALID" && before(s));
s = scenario("7 Manipulierter Plan: Sperre zeigt auf Ereignis einer fremden Mannschaft", (plan) => { findRow(plan, s3).insertData.source_event_id = eB; }, all);
check("7", !s.ok && s.code === "RESTORE_APPLY_LINK_SCOPE_INVALID" && before(s));
s = scenario("8 Manipulierter Plan: unerlaubtes Feld", (plan) => { findRow(plan, e3).insertData.extra = 1; }, all);
check("8", !s.ok && s.code === "RESTORE_APPLY_INSERT_PAYLOAD_INVALID" && before(s));
s = scenario("9 Manipulierter Plan: Neu-Verknüpfen eines Protokolls", (plan) => {
  const row = findRow(plan, ae2); row.operation = "relink"; row.status = "manual_review"; row.relinkData = { player_id: p2 };
  plan.counts.keep -= 1; plan.counts.relink += 1; plan.counts.review += 1;
}, all);
check("9", !s.ok && s.code === "RESTORE_APPLY_PLAN_ROW_SCOPE_INVALID" && before(s));
s = scenario("10 Manipulierter Plan: unbekannter Grund zum Weglassen", (plan) => { findRow(plan, e4).reason = "WHATEVER"; }, all);
check("10", !s.ok && s.code === "RESTORE_APPLY_PLAN_ROW_SCOPE_INVALID" && before(s));
s = scenario("11 Manipulierter Plan: Zeitpunkt in der Zukunft", (plan) => { findRow(plan, e3).insertData.created_at = "2099-01-01T00:00:00Z"; }, all);
check("11", !s.ok && s.code === "RESTORE_APPLY_INSERT_TIMESTAMP_INVALID" && before(s));
s = scenario("12 Manipulierter Plan: Neu-Verknüpfen auf Spieler einer fremden Mannschaft", (plan) => { findRow(plan, s2).relinkData.player_id = "a9b20000-0000-4000-8000-0000000000b9"; }, all);
check("12", !s.ok && s.code === "RESTORE_APPLY_LINK_SCOPE_INVALID" && before(s));
s = scenario("13 Manipulierter Plan: Ungültiger Status (CHECK) → Abbruch", (plan) => { findRow(plan, s3).insertData.status = "served"; }, all);
check("13", !s.ok && s.code === "RESTORE_APPLY_INSERT_PAYLOAD_INVALID" && before(s));
s = scenario("14 Alter Plan (Disziplin als Scope-Ausschluss) bleibt gültig", (plan) => {
  const disc = new Set(TABLES.slice(1));
  const n = plan.rows.filter((r: any) => disc.has(r.table)).length;
  plan.rows = plan.rows.map((r: any) => disc.has(r.table) ? { table: r.table, identity: null, operation: "blocked", status: "blocked", reason: "TABLE_NOT_IN_CORE_V1_WRITE_SCOPE" } : r);
  const keep = plan.rows.filter((r: any) => r.operation === "keep").length;
  plan.counts = { insert: 1, update: 0, keep, conflict: 0, blocked: n, review: 1, skip: 0 };
  plan.status = "blocked";
}, all);
check("14", s.ok && s.result.insert_count === 1 && s.result.relink_count === 0 && s.state.players === 2 &&
  JSON.stringify(s.state.events) === JSON.stringify(["902:-:f279", "905:e1:f279"]));
s = scenario("15 Nach Rollback: neuer Plan wird abgelehnt, Hilfsfunktion entfernt", () => {}, all, "", MIG, RB);
check("15", !s.ok && s.code === "RESTORE_APPLY_PLAN_ROW_SCOPE_INVALID" && s.state.helper === 0);
s = scenario("16 Basisstand (vor Migration) lehnt neuen Plan ebenfalls ab", () => {}, all, "", BASE);
check("16", !s.ok && s.code === "RESTORE_APPLY_PLAN_ROW_SCOPE_INVALID" && s.state.helper === 0);
console.log("\n" + Object.entries(results).map(([k, v]) => `${v ? "PASS" : "FAIL"} ${k}`).join("\n"));
if (Object.values(results).some(v => !v)) Deno.exit(1);
