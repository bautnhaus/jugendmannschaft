import { assertEquals } from "jsr:@std/assert";
import { buildRestoreRowPlan } from "../../../supabase/functions/ap-br02-restore-preview/restore-row-plan.js";
const team = "team-1";
const photo = { photo_path: "team-1/player-1/alt.jpg", photo_data: "data:image/jpeg;base64,AAAA" };

Deno.test("J-24 a: Spieler vorhanden, Foto von Hand entfernt, Sicherung neuer -> kein Foto im Plan", () => {
  const backup = { players: [{ id: "player-1", team_id: team, name: "Neu", active: true, ...photo, updated_at: "2026-12-02T10:00:00Z" }] };
  const target = { players: [{ id: "player-1", team_id: team, name: "Alt", active: true, photo_path: null, photo_data: null, updated_at: "2026-12-01T10:00:00Z" }] };
  const plan = buildRestoreRowPlan({ backupData: backup, targetData: target, tableNames: ["players"], targetTeamId: team });
  const row: any = plan.rows[0];
  console.log("a:", row.operation, JSON.stringify(row.updateData ?? null));
  assertEquals("photo_path" in (row.updateData ?? {}), false);
  assertEquals("photo_data" in (row.updateData ?? {}), false);
});

Deno.test("J-24 b: Spieler vorhanden, nur Foto unterschiedlich -> nichts zu ändern", () => {
  const backup = { players: [{ id: "player-1", team_id: team, name: "A", active: true, ...photo, updated_at: "2026-12-02T10:00:00Z" }] };
  const target = { players: [{ id: "player-1", team_id: team, name: "A", active: true, photo_path: null, photo_data: null, updated_at: "2026-12-01T10:00:00Z" }] };
  const plan = buildRestoreRowPlan({ backupData: backup, targetData: target, tableNames: ["players"], targetTeamId: team });
  const row: any = plan.rows[0];
  console.log("b:", row.operation, plan.counts.update);
  assertEquals(plan.counts.update, 0);
});

Deno.test("J-24 c: Spieler fehlt, Sicherung mit Foto -> Einfügen ohne Foto", () => {
  const backup = { players: [{ id: "player-1", team_id: team, name: "A", active: true, ...photo, created_at: "2026-11-01T10:00:00Z", updated_at: "2026-12-02T10:00:00Z" }] };
  const plan = buildRestoreRowPlan({ backupData: backup, targetData: { players: [] }, tableNames: ["players"], targetTeamId: team });
  const row: any = plan.rows[0];
  console.log("c:", row.operation, Object.keys(row.insertData ?? {}).join(","));
  assertEquals(plan.counts.insert, 1);
  assertEquals("photo_path" in row.insertData, false);
  assertEquals("photo_data" in row.insertData, false);
});
