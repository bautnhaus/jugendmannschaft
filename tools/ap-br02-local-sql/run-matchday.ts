// Restore V2 Schritt 4 – lokaler Test: echter Planer (JS) + echte Apply-Funktion (SQL)
// + wörtlich übernommene Trigger von matchday_players. Nur lokaler Wegwerf-Postgres.
import { buildRestoreRowPlan } from "../../src/backup/restore-row-plan.js";
import { confirmedRowKeys } from "../../src/backup/restore-review-model.js";
const SOCK = Deno.env.get("APBR02_PG_SOCKET") || "/var/tmp/apbr02pg";
const PORT = Deno.env.get("APBR02_PG_PORT") || "55432";
const REPO = new URL("../../", import.meta.url).pathname.replace(/\/$/, "");
const DIR = new URL("./", import.meta.url).pathname;
const MIG = Deno.env.get("APBR02_MIG") ? "supabase/migrations/" + Deno.env.get("APBR02_MIG") : "supabase/migrations/20261208200000_ap_br02_restore_apply_v1_matchday_players.sql";
function psql(db: string, sql: string, file?: string) {
  const args = ["-h", SOCK, "-p", PORT, "-U", "postgres", "-d", db, "-tAq", "-v", "ON_ERROR_STOP=1"];
  if (file) args.push("-f", file); else args.push("-c", sql);
  const out = new Deno.Command("psql", { args, stdout: "piped", stderr: "piped" }).outputSync();
  return { ok: out.success, out: new TextDecoder().decode(out.stdout).trim(), err: new TextDecoder().decode(out.stderr).trim() };
}
const A = "a9b20000-0000-4000-8000-0000000000a1", B = "a9b20000-0000-4000-8000-0000000000b1";
const actor = "f2793be5-3ed2-4a08-819e-e5a0b6f3e3ee";
const p1 = "a9b20000-0000-4000-8000-0000000000e1", p2 = "a9b20000-0000-4000-8000-0000000000e2", p3 = "a9b20000-0000-4000-8000-0000000000e3";
const m1 = "a9b20000-0000-4000-8000-000000000201", m2 = "a9b20000-0000-4000-8000-000000000202", mB = "a9b20000-0000-4000-8000-0000000002b1";
const pB = "a9b20000-0000-4000-8000-0000000000b9";
const sus = "a9b20000-0000-4000-8000-000000000301", rem = "a9b20000-0000-4000-8000-000000000401", rst = "a9b20000-0000-4000-8000-000000000501";
const ts = "2026-11-01T10:00:00+00:00";
const player = (id: string, active = true) => ({ id, team_id: A, name: "Spieler " + id.slice(-2), first_name: "S", last_name: id.slice(-2), birth_year: 2014, preferred_foot: "left", level: "medium", notes: null, active, created_at: ts, updated_at: ts });
const matchday = (id: string, date: string) => ({ id, team_id: A, match_date: date, name: "Spiel", opponent: "Gegner " + id.slice(-1), location: "Platz", notes: null, kickoff_time: "10:00:00", duration_minutes: 60, game_type: "league", status: "done", season_id: null, created_at: ts, updated_at: ts });
const mp = (m: string, p: string, extra: Record<string, unknown> = {}) => ({ matchday_id: m, player_id: p, available: true, team_number: 1, goalkeeper: false, played: true, ...extra });
const backupData: any = {
  // p3 war im Backup aktiv und wurde danach inaktiv gesetzt (App-Test 4.2, 09.12.2026):
  // die Spieler-Zeile bleibt wie heute (keep), seine Nominierung wird weggelassen.
  players: [player(p1), player(p2), player(p3, true)],
  matchdays: [matchday(m1, "2026-11-22"), matchday(m2, "2026-11-29")],
  matchday_players: [mp(m1, p1), mp(m1, p2, { goalkeeper: true }), mp(m1, p3), mp(m2, p1, { played: true }), mp(m2, p2)],
};
// Ziel: Spieltag m1 gelöscht (Nominierungen per CASCADE weg); m2-p1 nachträglich auf played=false;
// m2-p2 fehlt, p2 ist für m2 gesperrt; p3 inzwischen inaktiv; offene Vormerkung (p1) und
// offene vorzeitige Rücksetzung (p2, m1).
const targetData: any = {
  players: [player(p1), player(p2), player(p3, false)],
  matchdays: [matchday(m2, "2026-11-29")],
  matchday_players: [mp(m2, p1, { played: false })],
  training_suspensions: [{ id: sus, team_id: A, player_id: p2, status: "open", intended_matchday_id: m2 }],
  training_suspension_exceptions: [],
  matchday_nomination_reminders: [{ id: rem, team_id: A, player_id: p1, status: "pending", created_at: "2026-11-16T10:00:00+00:00", source_matchday_date_snapshot: "2026-11-15", source_matchday_opponent_snapshot: "Altgegner" }],
  matchday_early_suspension_resets: [{ id: rst, team_id: A, player_id: p2, matchday_id: m1, status: "pending" }],
};
const seed = `
insert into teams values ('${A}', null), ('${B}', null);
insert into team_member_roles values ('${A}','${actor}','admin');
insert into profiles values ('${actor}','Admin A');
insert into players(id,team_id,name,first_name,last_name,birth_year,preferred_foot,level,notes,active,created_at,updated_at) values
 ('${p1}','${A}','Spieler e1','S','e1',2014,'left','medium',null,true,'${ts}','${ts}'),
 ('${p2}','${A}','Spieler e2','S','e2',2014,'left','medium',null,true,'${ts}','${ts}'),
 ('${p3}','${A}','Spieler e3','S','e3',2014,'left','medium',null,false,'${ts}','${ts}'),
 ('${pB}','${B}','Fremd','F','B',2014,'left','medium',null,true,'${ts}','${ts}');
insert into matchdays(id,team_id,match_date,name,opponent,location,notes,kickoff_time,duration_minutes,game_type,status,season_id,created_at,updated_at) values
 ('${m2}','${A}','2026-11-29','Spiel','Gegner 2','Platz',null,'10:00',60,'league','done',null,'${ts}','${ts}'),
 ('${mB}','${B}','2026-11-29','Fremd','X','Platz',null,'10:00',60,'league','done',null,'${ts}','${ts}');
insert into matchday_players values ('${m2}','${p1}',true,1,false,false);
insert into training_suspensions(id,team_id,player_id,status,intended_matchday_id) values ('${sus}','${A}','${p2}','open','${m2}');
insert into matchday_nomination_reminders(id,team_id,team_name_snapshot,player_id,player_name_snapshot,source_matchday_date_snapshot,source_matchday_opponent_snapshot,reason,created_at)
 values ('${rem}','${A}','A','${p1}','Spieler e1','2026-11-15','Altgegner','Vormerkung','2026-11-16T10:00:00+00:00');
insert into matchday_early_suspension_resets(id,team_id,team_name_snapshot,season_id,season_name_snapshot,player_id,player_name_snapshot,matchday_id,matchday_date_snapshot,reason)
 values ('${rst}','${A}','A','${A}','S','${p2}','Spieler e2','${m1}','2026-11-22','Rücksetzung');`;
const fp = (c: string) => c.repeat(64);
let dbn = 0;
function scenario(name: string, mutatePlan: (plan: any) => void, keys: (plan: any) => string[], between = "", migration = MIG, afterMigration = "") {
  const db = "m" + (++dbn);
  psql("postgres", `drop database if exists ${db}`); psql("postgres", `create database ${db}`);
  for (const f of [DIR + "schema.sql", DIR + "schema-matchday.sql", REPO + "/" + migration, ...(afterMigration ? [REPO + "/" + afterMigration] : [])]) {
    const r = psql(db, "", f); if (!r.ok) throw new Error(f + ": " + r.err);
  }
  let r = psql(db, seed); if (!r.ok) throw new Error(r.err);
  const plan: any = buildRestoreRowPlan({ backupData, targetData, tableNames: ["players", "matchdays", "matchday_players"], targetTeamId: A, now: Date.parse("2026-12-08T12:00:00Z") });
  mutatePlan(plan);
  const pid = crypto.randomUUID();
  r = psql(db, `insert into ap_br02_private.restore_receipts(preview_id,actor_user_id,team_id,selected_club_id,package_fingerprint,preview_fingerprint,target_fingerprint,contract_version,package_version,snapshot_version,status,expires_at,restore_plan)
     values ('${pid}','${actor}','${A}',null,'${fp("a")}','${fp("b")}','${fp("c")}','restore-v1',1,17,'issued',now()+interval '15 minutes','${JSON.stringify(plan).replaceAll("'", "''")}'::jsonb);`);
  if (!r.ok) throw new Error(r.err);
  if (between) { r = psql(db, between); if (!r.ok) throw new Error(r.err); }
  const call = psql(db, `set request.jwt.claim.role='service_role'; select ap_br02_private.apply_restore_preview_receipt_v1('${pid}','${actor}','${A}','${fp("a")}','${fp("b")}','${fp("c")}','${JSON.stringify(keys(plan)).replaceAll("'", "''")}'::jsonb)::text;`);
  const state = JSON.parse(psql(db, `select json_build_object(
    'matchdays',(select count(*) from matchdays where team_id='${A}'),
    'mp',(select json_agg(right(matchday_id::text,3)||'-'||right(player_id::text,2)||':'||played||':'||goalkeeper order by matchday_id,player_id) from matchday_players),
    'reminder',(select json_build_object('s',status,'f',right(fulfilled_matchday_id::text,3)) from matchday_nomination_reminders),
    'reminder_audit',(select json_agg(json_build_object('a',action,'by',changed_by,'snap',changed_by_snapshot)) from matchday_nomination_reminder_audit),
    'reset',(select json_build_object('s',status,'by',cancelled_by,'snap',cancelled_by_snapshot) from matchday_early_suspension_resets),
    'reset_audit',(select count(*) from matchday_early_suspension_reset_audit),
    'attempts',(select count(*) from ap_br02_private.restore_attempts),
    'p3_active',(select active from players where id='${p3}'))::text`).out);
  const code = (call.err.match(/RESTORE_[A-Z0-9_]+/) || [call.ok ? "" : call.err.split("\n")[0]])[0];
  console.log(`\n## ${name}\n  plan.counts=${JSON.stringify(plan.counts)} status=${plan.status}\n  result=${call.ok ? call.out : "ERROR " + code}\n  state=${JSON.stringify(state)}`);
  return { ok: call.ok, code, result: call.ok ? JSON.parse(call.out) : null, state, plan };
}
const all = (plan: any) => confirmedRowKeys(plan);
const results: Record<string, boolean> = {};
const check = (n: string, cond: boolean) => { results[n] = cond; };
const unchanged = (st: any) => st.matchdays === 1 && st.mp.length === 1 && st.reminder.s === "pending" && st.reset.s === "pending" && st.attempts === 0;

let s = scenario("1 Erfolgsfall: Spieltag samt Nominierungen zurück, inaktiv/gesperrt weggelassen, Folgen ausgelöst", () => {}, all);
const mpRows = s.plan.rows.filter((r: any) => r.table === "matchday_players");
check("1-plan", JSON.stringify(mpRows.map((r: any) => r.operation + ":" + r.reason)) === JSON.stringify([
  "insert:MISSING_ALLOWED_ROW", "insert:MISSING_ALLOWED_ROW", "skip:MATCHDAY_PLAYER_INACTIVE", "keep:LINK_CURRENT_VALUE_KEPT", "skip:MATCHDAY_PLAYER_SUSPENDED"]) &&
  JSON.stringify(mpRows[0].sideEffects?.map((e: any) => e.type)) === JSON.stringify(["reminder_fulfilled"]) &&
  JSON.stringify(mpRows[1].sideEffects?.map((e: any) => e.type)) === JSON.stringify(["early_reset_cancelled"]) && s.plan.counts.skip === 2);
check("1", s.ok && s.result.insert_count === 3 && s.result.skip_count === 2 && s.state.matchdays === 2 &&
  JSON.stringify(s.state.mp) === JSON.stringify(["201-e1:true:false", "201-e2:true:true", "202-e1:false:false"]) &&
  s.state.reminder.s === "fulfilled" && s.state.reminder.f === "201" &&
  s.state.reminder_audit[0].by === actor && s.state.reminder_audit[0].snap === "Admin A" &&
  s.state.reset.s === "cancelled" && s.state.reset.by === actor && s.state.reset_audit === 1 && s.state.attempts === 1 && s.state.p3_active === false &&
  s.plan.rows.some((r: any) => r.table === "players" && r.identity.id === p3 && r.operation === "keep" && r.expectedCurrent.active === false));
s = scenario("2a Inaktiver Spieler inzwischen wieder aktiv → Abbruch (Spieler-Zeile geändert), nichts geändert", () => {}, all, `update players set active=true where id='${p3}';`);
check("2a", !s.ok && s.code === "RESTORE_APPLY_KEEP_TARGET_CHANGED" && unchanged(s.state));
s = scenario("2b Wie 2a, Plan ohne Spieler-Zeilen → Weglass-Prüfung greift", (p) => {
  p.rows = p.rows.filter((r: any) => r.table !== "players"); p.counts.keep -= 3;
}, all, `update players set active=true where id='${p3}';`);
check("2b", !s.ok && s.code === "RESTORE_APPLY_TARGET_CHANGED" && unchanged(s.state));
s = scenario("3 Sperre inzwischen erledigt → Abbruch, nichts geändert", () => {}, all, `update training_suspensions set status='served' where id='${sus}';`);
check("3", !s.ok && s.code === "RESTORE_APPLY_TARGET_CHANGED" && unchanged(s.state));
s = scenario("4 Manipuliert: Weglassen mit unbekanntem Grund", (p) => { p.rows.find((r: any) => r.operation === "skip").reason = "WHATEVER"; }, all);
check("4", !s.ok && s.code === "RESTORE_APPLY_PLAN_ROW_SCOPE_INVALID" && unchanged(s.state));
s = scenario("5 Manipuliert: inaktiven Spieler doch einfügen → Datenbank-Regel greift, alles zurückgerollt", (p) => {
  const r = p.rows.find((x: any) => x.reason === "MATCHDAY_PLAYER_INACTIVE");
  Object.assign(r, { operation: "insert", status: "manual_review", reason: "MISSING_ALLOWED_ROW", insertData: mp(m1, p3) });
  p.counts.insert++; p.counts.review++; p.counts.skip--;
}, all);
check("5", !s.ok && unchanged(s.state));
s = scenario("6 Manipuliert: Nominierung für Spieltag einer fremden Mannschaft", (p) => {
  const r = p.rows.find((x: any) => x.table === "matchday_players" && x.operation === "insert");
  r.identity = { matchday_id: mB, player_id: pB }; r.insertData = mp(mB, pB);
}, all);
check("6", !s.ok && s.code === "RESTORE_APPLY_LINK_SCOPE_INVALID" && unchanged(s.state));
s = scenario("7 Fehlende Bestätigung einer Nominierung → Abbruch", () => {}, (p) => all(p).filter((k: string) => !k.startsWith("matchday_players:")));
check("7", !s.ok && s.code === "RESTORE_APPLY_ROW_NOT_CONFIRMED" && unchanged(s.state));
s = scenario("8 Manipuliert: ungültige Teamnummer", (p) => { p.rows.find((x: any) => x.table === "matchday_players" && x.operation === "insert").insertData.team_number = 5; }, all);
check("8", !s.ok && s.code === "RESTORE_APPLY_INSERT_PAYLOAD_INVALID" && unchanged(s.state));
s = scenario("9 Manipuliert: Zähler für Weggelassene", (p) => { p.counts.skip = 0; }, all);
check("9", !s.ok && s.code === "RESTORE_APPLY_PLAN_COUNTS_MISMATCH" && unchanged(s.state));
s = scenario("10 Alter Plan (Nominierungen als Scope-Ausschluss) bleibt gültig", (p) => {
  p.rows = p.rows.map((r: any) => r.table === "matchday_players" ? { table: r.table, identity: null, operation: "blocked", status: "blocked", reason: "TABLE_NOT_IN_CORE_V1_WRITE_SCOPE" } : r);
  const ins = p.rows.filter((r: any) => r.operation === "insert").length;
  p.counts = { insert: ins, update: 0, keep: p.rows.filter((r: any) => r.operation === "keep").length, conflict: 0, blocked: 5, review: ins };
  p.status = "blocked";
}, all);
check("10", s.ok && s.result.insert_count === 1 && s.state.mp.length === 1 && s.state.reminder.s === "pending");
s = scenario("11 Vorherige Funktion (Schritt 2) lehnt neuen Plan ab", () => {}, all, "", "supabase/migrations/20261208180000_ap_br02_restore_apply_v1_training_links.sql");
check("11", !s.ok && s.code === "RESTORE_APPLY_PLAN_ROW_SCOPE_INVALID" && unchanged(s.state));
s = scenario("12 Nach Rollback: neuer Plan wird abgelehnt", () => {}, all, "", MIG, "supabase/rollback/20261208200000_ap_br02_restore_apply_v1_matchday_players_rollback.sql");
check("12", !s.ok && s.code === "RESTORE_APPLY_PLAN_ROW_SCOPE_INVALID" && unchanged(s.state));
console.log("\n" + Object.entries(results).map(([k, v]) => `${v ? "PASS" : "FAIL"} ${k}`).join("\n"));
if (Object.values(results).some(v => !v)) Deno.exit(1);
