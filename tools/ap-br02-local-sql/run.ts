// Local integration test: real planner (JS) + real apply function (SQL) on a throwaway Postgres.
import { buildRestoreRowPlan } from "../../src/backup/restore-row-plan.js";
import { confirmedRowKeys } from "../../src/backup/restore-review-model.js";
// Lokaler Wegwerf-Postgres (siehe README). Niemals gegen Supabase ausführen.
const SOCK = Deno.env.get("APBR02_PG_SOCKET") || "/var/tmp/apbr02pg";
const PORT = Deno.env.get("APBR02_PG_PORT") || "55432";
const REPO = new URL("../../", import.meta.url).pathname.replace(/\/$/, "");
const SCHEMA = new URL("./schema.sql", import.meta.url).pathname;
function psql(db: string, sql: string, file?: string) {
  const args = ["-h", SOCK, "-p", PORT, "-U", "postgres", "-d", db, "-tAq", "-v", "ON_ERROR_STOP=1"];
  if (file) args.push("-f", file); else args.push("-c", sql);
  const out = new Deno.Command("psql", { args, stdout: "piped", stderr: "piped" }).outputSync();
  return { ok: out.success, out: new TextDecoder().decode(out.stdout).trim(), err: new TextDecoder().decode(out.stderr).trim() };
}
const A = "a9b20000-0000-4000-8000-0000000000a1", B = "a9b20000-0000-4000-8000-0000000000b1";
const actor = "f2793be5-3ed2-4a08-819e-e5a0b6f3e3ee";
const p1 = "a9b20000-0000-4000-8000-0000000000e1", p2 = "a9b20000-0000-4000-8000-0000000000e2";
const t1 = "a9b20000-0000-4000-8000-000000000101", t2 = "a9b20000-0000-4000-8000-000000000102";
const tB = "a9b20000-0000-4000-8000-0000000001b1", pB = "a9b20000-0000-4000-8000-0000000000b9";
const ts = "2026-11-01T10:00:00+00:00";
const player = (id: string) => ({ id, team_id: A, name: "Spieler " + id.slice(-2), first_name: "S", last_name: id.slice(-2), birth_year: 2014, preferred_foot: "left", level: "medium", notes: null, active: true, created_at: ts, updated_at: ts });
const training = (id: string) => ({ id, team_id: A, training_date: "2026-11-20", name: "Training", start_time: "17:30:00", duration_minutes: 90, location: "Platz", status: "done", note: null, series_id: null, overrides: null, season_id: null, created_at: ts, updated_at: ts });
const backupData: any = {
  players: [player(p1), player(p2)],
  trainings: [training(t1), training(t2)],
  attendance: [
    { training_id: t1, player_id: p1, present: true }, { training_id: t1, player_id: p2, present: false },
    { training_id: t2, player_id: p1, present: true }, { training_id: t2, player_id: p2, present: true },
  ],
  training_responses: [
    { training_id: t1, player_id: p1, status: "yes", created_at: "2026-11-18T08:00:00+00:00" },
    { training_id: t2, player_id: p2, status: "no", created_at: "2026-11-18T09:00:00+00:00" },
  ],
};
// Target: t1 was deleted (cascade removed its links); t2-p1 later set to absent; t2-p2 missing.
const targetData: any = {
  players: [player(p1), player(p2)],
  trainings: [training(t2)],
  attendance: [{ training_id: t2, player_id: p1, present: false }],
  training_responses: [{ training_id: t2, player_id: p2, status: "no" }],
};
const seed = `
insert into teams values ('${A}', null), ('${B}', null);
insert into team_member_roles values ('${A}','${actor}','admin');
insert into players(id,team_id,name,first_name,last_name,birth_year,preferred_foot,level,notes,active,created_at,updated_at) values
 ('${p1}','${A}','Spieler e1','S','e1',2014,'left','medium',null,true,'${ts}','${ts}'),
 ('${p2}','${A}','Spieler e2','S','e2',2014,'left','medium',null,true,'${ts}','${ts}'),
 ('${pB}','${B}','Fremd','F','B',2014,'left','medium',null,true,'${ts}','${ts}');
insert into trainings(id,team_id,training_date,name,start_time,duration_minutes,location,status,note,series_id,overrides,season_id,created_at,updated_at) values
 ('${t2}','${A}','2026-11-20','Training','17:30',90,'Platz','done',null,null,null,null,'${ts}','${ts}'),
 ('${tB}','${B}','2026-11-20','Fremd','17:30',90,'Platz','done',null,null,null,null,'${ts}','${ts}');
insert into attendance values ('${t2}','${p1}',false);
insert into training_responses(training_id,player_id,status) values ('${t2}','${p2}','no');`;
const fp = (c: string) => c.repeat(64);
let dbn = 0;
function scenario(name: string, mutatePlan: (plan: any) => void, keys: (plan: any) => string[], between = "", migration = Deno.env.get("APBR02_MIG") || "20261208200000_ap_br02_restore_apply_v1_matchday_players.sql", afterMigration = "") {
  const db = "s" + (++dbn);
  psql("postgres", `drop database if exists ${db}`); psql("postgres", `create database ${db}`);
  let r = psql(db, "", SCHEMA); if (!r.ok) throw new Error(r.err);
  r = psql(db, "", SCHEMA.replace("schema.sql", "schema-matchday.sql")); if (!r.ok) throw new Error(r.err);
  r = psql(db, "", REPO + "/supabase/migrations/" + migration); if (!r.ok) throw new Error(r.err);
  if (afterMigration) { r = psql(db, "", REPO + "/" + afterMigration); if (!r.ok) throw new Error(r.err); }
  r = psql(db, seed); if (!r.ok) throw new Error(r.err);
  const plan: any = buildRestoreRowPlan({ backupData, targetData, tableNames: ["players", "trainings", "attendance", "training_responses"], targetTeamId: A, now: Date.parse("2026-12-08T12:00:00Z") });
  mutatePlan(plan);
  const pid = crypto.randomUUID();
  const planLit = JSON.stringify(plan).replaceAll("'", "''");
  r = psql(db, `insert into ap_br02_private.restore_receipts(preview_id,actor_user_id,team_id,selected_club_id,package_fingerprint,preview_fingerprint,target_fingerprint,contract_version,package_version,snapshot_version,status,expires_at,restore_plan)
     values ('${pid}','${actor}','${A}',null,'${fp("a")}','${fp("b")}','${fp("c")}','restore-v1',1,17,'issued',now()+interval '15 minutes','${planLit}'::jsonb);`);
  if (!r.ok) throw new Error(r.err);
  if (between) { r = psql(db, between); if (!r.ok) throw new Error(r.err); }
  const keyLit = JSON.stringify(keys(plan)).replaceAll("'", "''");
  const call = psql(db, `set request.jwt.claim.role='service_role'; select ap_br02_private.apply_restore_preview_receipt_v1('${pid}','${actor}','${A}','${fp("a")}','${fp("b")}','${fp("c")}','${keyLit}'::jsonb)::text;`);
  const state = psql(db, `select json_build_object(
    'trainings',(select count(*) from trainings where team_id='${A}'),
    'attendance',(select json_agg(json_build_object('t',right(training_id::text,3),'p',right(player_id::text,2),'v',present) order by training_id,player_id) from attendance),
    'responses',(select json_agg(json_build_object('t',right(training_id::text,3),'p',right(player_id::text,2),'v',status,'c',created_at) order by training_id,player_id) from training_responses),
    'attempts',(select count(*) from ap_br02_private.restore_attempts))::text`).out;
  const code = (call.err.match(/RESTORE_[A-Z0-9_]+/) || [""])[0];
  console.log(`\n## ${name}\n  plan.counts=${JSON.stringify(plan.counts)} status=${plan.status}\n  result=${call.ok ? call.out : "ERROR " + code}\n  state=${state}`);
  return { ok: call.ok, code, result: call.ok ? JSON.parse(call.out) : null, state: JSON.parse(state) };
}
const all = (plan: any) => confirmedRowKeys(plan);
const results: Record<string, boolean> = {};
const check = (n: string, cond: boolean) => { results[n] = cond; };

let s = scenario("1 Erfolgsfall: gelöschtes Training samt Anwesenheit/Zusagen zurück, abweichender Wert bleibt", () => {}, all);
check("1", s.ok && s.result.insert_count === 5 && s.result.keep_count === 5 && s.state.trainings === 2 &&
  JSON.stringify(s.state.attendance.map((a: any) => a.v)) === JSON.stringify([true, false, false, true]) && s.state.attendance.length === 4 && s.state.responses.length === 2 && s.state.attempts === 1);
s = scenario("2 Fehlende Bestätigung einer Anwesenheit → Abbruch, nichts geändert", () => {}, (p) => all(p).filter((k: string) => !k.startsWith("attendance:")));
check("2", !s.ok && s.code === "RESTORE_APPLY_ROW_NOT_CONFIRMED" && s.state.trainings === 1 && s.state.attendance.length === 1);
s = scenario("3 Zwischenzeitlich angelegte Anwesenheit → Abbruch (nie überschreiben)", () => {}, all, `insert into attendance values ('${t2}','${p2}',false);`);
check("3", !s.ok && s.code === "RESTORE_APPLY_TARGET_CHANGED" && s.state.trainings === 1);
s = scenario("4 Bestehender Wert zwischenzeitlich geändert → Abbruch", () => {}, all, `update attendance set present=true where training_id='${t2}' and player_id='${p1}';`);
check("4", !s.ok && s.code === "RESTORE_APPLY_KEEP_TARGET_CHANGED" && s.state.trainings === 1);
s = scenario("5 Manipulierter Plan: Anwesenheit für Training/Spieler einer fremden Mannschaft", (plan) => {
  const row = plan.rows.find((r: any) => r.table === "attendance" && r.operation === "insert");
  row.identity = { training_id: tB, player_id: pB }; row.insertData = { training_id: tB, player_id: pB, present: true };
}, all);
check("5", !s.ok && s.code === "RESTORE_APPLY_LINK_SCOPE_INVALID");
s = scenario("6 Manipulierter Plan: unerlaubtes Feld im Insert", (plan) => {
  plan.rows.find((r: any) => r.table === "training_responses" && r.operation === "insert").insertData.team_id = A;
}, all);
check("6", !s.ok && s.code === "RESTORE_APPLY_INSERT_PAYLOAD_INVALID" && s.state.trainings === 1);
s = scenario("7 Manipulierter Plan: Anwesenheit als update_newer", (plan) => {
  plan.rows.find((r: any) => r.table === "attendance" && r.operation === "keep").operation = "update_newer";
}, all);
check("7", !s.ok && s.code === "RESTORE_APPLY_PLAN_ROW_SCOPE_INVALID");
s = scenario("8 Alter Plan (Anwesenheit als Scope-Ausschluss) bleibt gültig", (plan) => {
  plan.rows = plan.rows.map((r: any) => ["attendance", "training_responses"].includes(r.table)
    ? { table: r.table, identity: null, operation: "blocked", status: "blocked", reason: "TABLE_NOT_IN_CORE_V1_WRITE_SCOPE" } : r);
  const ins = plan.rows.filter((r: any) => r.operation === "insert").length;
  plan.counts = { insert: ins, update: 0, keep: plan.rows.filter((r: any) => r.operation === "keep").length, conflict: 0, blocked: 6, review: ins };
  plan.status = "blocked";
}, all);
check("8", s.ok && s.result.insert_count === 1 && s.result.blocked_count === 6 && s.state.attendance.length === 1);
s = scenario("9 Nach Rollback: neuer Plan wird abgelehnt", () => {}, all, "", "20261208180000_ap_br02_restore_apply_v1_training_links.sql", "supabase/rollback/20261208180000_ap_br02_restore_apply_v1_training_links_rollback.sql");
check("9", !s.ok && s.code === "RESTORE_APPLY_PLAN_ROW_SCOPE_INVALID");
s = scenario("10 Basisstand (vor Migration) lehnt neuen Plan ebenfalls ab", () => {}, all, "", "20261208090000_ap_br02_restore_apply_v1_preserve_timestamps.sql");
check("10", !s.ok && s.code === "RESTORE_APPLY_PLAN_ROW_SCOPE_INVALID");
console.log("\n" + Object.entries(results).map(([k, v]) => `${v ? "PASS" : "FAIL"} ${k}`).join("\n"));
if (Object.values(results).some(v => !v)) Deno.exit(1);
