import { assertEquals } from "jsr:@std/assert@1";
import { planPhotoMove, latestOutgoing, isAlreadyExists, type TransferRow, type PlayerRow } from "./photo-move-plan.ts";

const A = "10000000-0000-4000-8000-00000000000a", B = "10000000-0000-4000-8000-00000000000b";
const pA = "20000000-0000-4000-8000-0000000000a1", pB = "20000000-0000-4000-8000-0000000000b1";
const t: TransferRow = { id: "t1", batch_id: "b1", club_id: "c1", from_player_id: pA, from_team_id: A, to_player_id: pB, to_team_id: B };
const from: PlayerRow = { id: pA, team_id: A, active: false, photo_path: `${A}/${pA}/abc.jpg` };
const to: PlayerRow = { id: pB, team_id: B, active: true, photo_path: null };

Deno.test("Foto wandert in den Pfad des neuen Eintrags", () => {
  assertEquals(planPhotoMove(t, from, to, "t1"), { action: "move", transferId: "t1", fromPlayerId: pA, toPlayerId: pB, source: `${A}/${pA}/abc.jpg`, target: `${B}/${pB}/abc.jpg`, replaced: null });
});
Deno.test("Rückkehr: altes Foto des Zieleintrags wird ersetzt und entfernt", () => {
  const r = planPhotoMove(t, from, { ...to, photo_path: `${B}/${pB}/old.png` }, "t1");
  assertEquals(r.action === "move" && r.replaced, `${B}/${pB}/old.png`);
});
Deno.test("Ziel hat schon dasselbe Foto (Wiederholung): nichts ersetzen", () => {
  const r = planPhotoMove(t, from, { ...to, photo_path: `${B}/${pB}/abc.jpg` }, "t1");
  assertEquals(r.action === "move" && r.replaced, null);
});
Deno.test("fremder Pfad am Zieleintrag wird nie gelöscht", () => {
  const r = planPhotoMove(t, from, { ...to, photo_path: `${A}/${pA}/x.jpg` }, "t1");
  assertEquals(r.action === "move" && r.replaced, null);
});
Deno.test("kein Foto: nichts zu tun", () => {
  assertEquals(planPhotoMove(t, { ...from, photo_path: null }, to, "t1").action, "skip");
});
Deno.test("späterer Wechsel vorhanden: alter Auftrag wird nicht ausgeführt", () => {
  assertEquals(planPhotoMove(t, from, to, "t2"), { action: "skip", transferId: "t1", reason: "superseded" });
});
Deno.test("Stand passt nicht mehr (bisheriger Eintrag wieder aktiv)", () => {
  assertEquals(planPhotoMove(t, { ...from, active: true }, to, "t1"), { action: "skip", transferId: "t1", reason: "state_changed" });
});
Deno.test("Stand passt nicht mehr (neuer Eintrag inaktiv)", () => {
  assertEquals(planPhotoMove(t, from, { ...to, active: false }, "t1"), { action: "skip", transferId: "t1", reason: "state_changed" });
});
Deno.test("Eintrag gelöscht", () => {
  assertEquals(planPhotoMove({ ...t, to_player_id: null }, from, undefined, "t1"), { action: "skip", transferId: "t1", reason: "player_missing" });
});
Deno.test("Pfad außerhalb des eigenen Ordners wird abgelehnt", () => {
  assertEquals(planPhotoMove(t, { ...from, photo_path: `${B}/${pB}/abc.jpg` }, to, "t1"), { action: "skip", transferId: "t1", reason: "unexpected_path" });
  assertEquals(planPhotoMove(t, { ...from, photo_path: `${A}/${pA}/../x.jpg` }, to, "t1"), { action: "skip", transferId: "t1", reason: "unexpected_path" });
  assertEquals(planPhotoMove(t, { ...from, photo_path: `${A}/${pA}/sub/x.jpg` }, to, "t1"), { action: "skip", transferId: "t1", reason: "unexpected_path" });
});
Deno.test("jüngster ausgehender Wechsel je Eintrag", () => {
  const m = latestOutgoing([
    { id: "t1", from_player_id: pA, transferred_at: "2026-12-13T10:00:00Z" },
    { id: "t3", from_player_id: pA, transferred_at: "2026-12-13T12:00:00Z" },
    { id: "t2", from_player_id: pB, transferred_at: "2026-12-13T11:00:00Z" },
  ]);
  assertEquals([m.get(pA), m.get(pB)], ["t3", "t2"]);
});
Deno.test("Speicherfehler „existiert schon“ wird erkannt", () => {
  assertEquals(isAlreadyExists({ message: "The resource already exists", statusCode: "409" }), true);
  assertEquals(isAlreadyExists({ message: "Object not found", statusCode: "404" }), false);
});
