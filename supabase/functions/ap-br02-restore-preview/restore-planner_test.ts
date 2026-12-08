import { buildMergePreview, validatePackageManifest, SNAPSHOT_VERSION } from "./restore-planner.js";

Deno.test("AP-BR02 conflict preview exposes row identity and field differences", () => {
  const id = "11111111-1111-4111-8111-111111111111";
  const player = "22222222-2222-4222-8222-222222222222";
  // Schritt 4: matchday_players ist „aktueller Wert bleibt“; Konfliktprüfung daher an training_players.
  const backup = { trainings: [{ id, team_id: "33333333-3333-4333-8333-333333333333" }], training_players: [{ training_id: id, player_id: player, team_number: 2, goalkeeper: false }] };
  const current = { trainings: backup.trainings, training_players: [{ training_id: id, player_id: player, team_number: 1, goalkeeper: false }] };
  const plan = buildMergePreview(backup, current, ["training_players"]);
  if (plan.conflicts !== 1) throw new Error("Expected one conflict");
  const conflict = (plan.tables[0] as any).conflictDetails?.[0];
  if (conflict?.reason !== "INSERT_ONLY_ID_COLLISION") throw new Error("Wrong conflict reason");
  if (conflict?.resolution !== "KEEP_CURRENT_SKIP_BACKUP") throw new Error("Restore V1 conflict resolution missing");
  if (conflict?.identity?.training_id !== id || conflict?.identity?.player_id !== player) throw new Error("Conflict identity missing");
  const teamNumber = conflict?.differences?.find((x: any) => x.field === "team_number");
  if (teamNumber?.backup_value !== 2 || teamNumber?.current_value !== 1) throw new Error("Field-level values missing");
});

Deno.test("AP-BR02 unique constraint conflict exposes both colliding values", () => {
  const team = "33333333-3333-4333-8333-333333333333";
  const backupId = "11111111-1111-4111-8111-111111111111";
  const currentId = "44444444-4444-4444-8444-444444444444";
  const plan = buildMergePreview(
    { positions: [{ id: backupId, team_id: team, name: "Torwart" }] },
    { positions: [{ id: currentId, team_id: team, name: "Torwart" }] },
    ["positions"]
  );
  const conflict = (plan.tables[0] as any).conflictDetails?.[0];
  if (conflict?.reason !== "UNIQUE_CONSTRAINT_COLLISION") throw new Error("Wrong unique conflict reason");
  if (conflict?.current_identity?.id !== currentId) throw new Error("Current colliding row identity missing");
  if (conflict?.backup_values?.name !== "Torwart" || conflict?.current_values?.name !== "Torwart") throw new Error("Colliding values missing");
});

Deno.test("AP-BR02 accepts the current exported audit_history snapshot contract", () => {
  const id = "11111111-1111-4111-8111-111111111111";
  const manifest = {
    format: "KADAssist-Backup-Package",
    format_version: 1,
    scope: { type: "team", id, team_ids: [id], club_ids: [] },
    categories: ["audit_history"],
    snapshot: {
      format: "KADAssist-Teamdaten-JSON",
      version: SNAPSHOT_VERSION,
      data: {
        training_behavior_event_audit: [],
        training_suspension_audit: [],
        matchday_early_suspension_reset_audit: [],
        matchday_nomination_reminder_audit: [],
      },
    },
    assets: [],
    completeness: { asset_count: 0, asset_bytes: 0 },
  };
  const validated = validatePackageManifest(manifest);
  if (!validated.tableNames.includes("training_suspension_audit")) {
    throw new Error("Audit table missing from validated package");
  }
});
