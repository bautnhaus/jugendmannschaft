import { assertEquals, assert } from "jsr:@std/assert";
import { authorizePreviewTeam } from "./restore-preview-auth.ts";
import { validateBackupTeamClosure, validateRestorePreviewRequest } from "../../../src/backup/restore-preview-contract.js";

function clientStub({ user = { id: "synthetic-user" }, authError = null, allowed = true, rpcError = null }: { user?: { id: string } | null; authError?: unknown; allowed?: boolean; rpcError?: unknown }) {
  const calls: Array<Record<string, unknown>> = [];
  const createClient = (_url: string, _key: string, options: unknown) => {
    calls.push({ type: "client", options });
    return {
      auth: { getUser: async () => ({ data: { user }, error: authError }) },
      rpc: async (name: string, args: Record<string, unknown>) => {
        calls.push({ type: "rpc", name, args });
        return { data: allowed, error: rpcError };
      },
      from: (_table: string) => ({ select: (_columns: string) => ({ eq: (_field: string, _value: string) => ({ maybeSingle: async () => ({ data: null, error: null }) }) }) }),
    };
  };
  return { createClient, calls };
}

Deno.test("missing bearer blocks before client creation", async () => {
  const stub = clientStub({});
  const result = await authorizePreviewTeam({ ...stub, url: "synthetic", anonKey: "synthetic", authHeader: null, teamId: "team-fixture" });
  assertEquals(result, { ok: false, status: 401, code: "AUTH_REQUIRED" });
  assertEquals(stub.calls.length, 0);
});

Deno.test("invalid user blocks before permission RPC", async () => {
  const stub = clientStub({ user: null, authError: { message: "synthetic" } });
  const result = await authorizePreviewTeam({ ...stub, url: "synthetic", anonKey: "synthetic", authHeader: "Bearer fixture", teamId: "team-fixture" });
  assertEquals(result.ok, false);
  assertEquals(result.status, 401);
  assertEquals(stub.calls.filter(x => x.type === "rpc").length, 0);
});

Deno.test("permission RPC error fails closed", async () => {
  const stub = clientStub({ rpcError: { message: "synthetic" } });
  const result = await authorizePreviewTeam({ ...stub, url: "synthetic", anonKey: "synthetic", authHeader: "Bearer fixture", teamId: "team-fixture" });
  assertEquals(result, { ok: false, status: 500, code: "PERMISSION_CHECK_FAILED" });
});

Deno.test("non-admin denied", async () => {
  const stub = clientStub({ allowed: false });
  const result = await authorizePreviewTeam({ ...stub, url: "synthetic", anonKey: "synthetic", authHeader: "Bearer fixture", teamId: "team-fixture" });
  assertEquals(result, { ok: false, status: 403, code: "TEAM_ACCESS_DENIED" });
});

Deno.test("team admin passes only after exact team permission RPC", async () => {
  const stub = clientStub({ allowed: true });
  const result = await authorizePreviewTeam({ ...stub, url: "synthetic", anonKey: "synthetic", authHeader: "Bearer fixture", teamId: "team-fixture" });
  assert(result.ok);
  assertEquals(result.userId, "synthetic-user");
  assertEquals(stub.calls.at(-1), { type: "rpc", name: "is_team_admin", args: { p_team_id: "team-fixture" } });
});

const TEAM = "11111111-1111-4111-8111-111111111111";
Deno.test("backup direct team_id must equal authorized team", () => {
  const result = validateBackupTeamClosure({
    backupData: { players: [{ id: "p1", team_id: "other-team" }] },
    selectedTables: ["players"], teamId: TEAM, targetRows: { teams: [{ id: TEAM }] },
  });
  assertEquals(result.ok, false);
  assertEquals(result.code, "BACKUP_TEAM_OR_FOREIGN_KEY_SCOPE_INVALID");
});

Deno.test("backup FK resolves through same-team selected parent", () => {
  const result = validateBackupTeamClosure({
    backupData: {
      players: [{ id: "p1", team_id: TEAM }],
      positions: [{ id: "pos1", team_id: TEAM }],
      player_positions: [{ player_id: "p1", position_id: "pos1" }],
    },
    selectedTables: ["players", "positions", "player_positions"],
    teamId: TEAM, targetRows: { teams: [{ id: TEAM }] },
  });
  assertEquals(result.ok, true);
});

Deno.test("backup FK without backup or scoped target parent fails closed", () => {
  const result = validateBackupTeamClosure({
    backupData: { attendance: [{ training_id: "unknown-training", player_id: "unknown-player", present: true }] },
    selectedTables: ["attendance"], teamId: TEAM, targetRows: { trainings: [], players: [] },
  });
  assertEquals(result.ok, false);
});

Deno.test("child FK can resolve only against scope-filtered target parents", () => {
  const result = validateBackupTeamClosure({
    backupData: { attendance: [{ training_id: "tr1", player_id: "p1", present: true }] },
    selectedTables: ["attendance"], teamId: TEAM,
    targetRows: { trainings: [{ id: "tr1", team_id: TEAM }], players: [{ id: "p1", team_id: TEAM }] },
  });
  assertEquals(result.ok, true);
});

const CLUB = "22222222-2222-4222-8222-222222222222";
Deno.test("exact one-team club backup can be previewed only as that team", () => {
  const result = validateRestorePreviewRequest({
    selected_team_id: TEAM,
    manifest_scope: { type: "club", id: CLUB, club_id: CLUB, team_ids: [TEAM] },
  });
  assertEquals(result.scope_type, "team");
  assertEquals(result.scope_id, TEAM);
  assertEquals(result.package_scope_type, "club");
});
Deno.test("multi-team club package is blocked from team preview", () => {
  let code = "";
  try { validateRestorePreviewRequest({ selected_team_id: TEAM, manifest_scope: { type: "club", id: CLUB, club_id: CLUB, team_ids: [TEAM, "other-team"] } }); }
  catch (error) { code = error instanceof Error ? error.message : String(error); }
  assertEquals(code, "TEAM_SET_MISMATCH");
});
Deno.test("club identity mismatch is blocked", () => {
  let code = "";
  try { validateRestorePreviewRequest({ selected_team_id: TEAM, manifest_scope: { type: "club", id: CLUB, club_id: "other-club", team_ids: [TEAM] } }); }
  catch (error) { code = error instanceof Error ? error.message : String(error); }
  assertEquals(code, "MANIFEST_SCOPE_MISMATCH");
});
Deno.test("backup team root row must be exact selected team", () => {
  const result = validateBackupTeamClosure({
    backupData: { teams: [{ id: "other-team", club_id: CLUB }] },
    selectedTables: ["teams"], teamId: TEAM, targetRows: { teams: [{ id: TEAM, club_id: CLUB }] },
  });
  assertEquals(result.ok, false);
});


const CLUB_FIXTURE = "22222222-2222-4222-8222-222222222222";
function clubAdminStub({clubAllowed=true,teamAllowed=false,teamClub=CLUB_FIXTURE,clubQueryError=null}: {clubAllowed?:boolean;teamAllowed?:boolean;teamClub?:string|null;clubQueryError?:unknown}={}) {
  const calls: string[]=[];
  let clients=0;
  const createClient=(_url:string,_key:string,_options:unknown)=>{
    clients++;
    return {
      auth:{getUser:async()=>({data:{user:{id:"club-admin-fixture"}},error:null})},
      rpc:async(name:string,args:Record<string,unknown>)=>{
        calls.push("rpc:"+name+":"+String(args.p_team_id||args.p_club_id));
        if(name==="is_team_admin") return {data:teamAllowed,error:null};
        return {data:clubAllowed,error:null};
      },
      from:(table:string)=>{
        calls.push("from:"+table);
        return {select:(_columns:string)=>({eq:(_field:string,_value:string)=>({maybeSingle:async()=>({data:teamClub?{id:TEAM,club_id:teamClub}:null,error:clubQueryError})})})};
      }
    };
  };
  return {createClient,calls,get clients(){return clients;}};
}
Deno.test("club admin grant is checked through selected-club RPC and team RLS before privileged client",async()=>{
  const stub=clubAdminStub();
  const result=await authorizePreviewTeam({ ...stub,url:"synthetic",anonKey:"synthetic",authHeader:"Bearer fixture",teamId:TEAM,packageScopeType:"club",packageClubId:CLUB_FIXTURE});
  assert(result.ok);
  assertEquals(result.grant,"club");
  assertEquals(stub.calls,["rpc:is_team_admin:"+TEAM,"from:teams","rpc:can_manage_club_context:"+CLUB_FIXTURE]);
  assertEquals(stub.clients,1);
});
Deno.test("club admin cannot cross club boundary and fails before privileged client",async()=>{
  const stub=clubAdminStub({teamClub:"33333333-3333-4333-8333-333333333333"});
  const result=await authorizePreviewTeam({ ...stub,url:"synthetic",anonKey:"synthetic",authHeader:"Bearer fixture",teamId:TEAM,packageScopeType:"club",packageClubId:CLUB_FIXTURE});
  assertEquals(result,{ok:false,status:403,code:"TEAM_OUTSIDE_SELECTED_CLUB"});
  assertEquals(stub.clients,1);
});
Deno.test("club membership RPC error fails closed",async()=>{
  const stub=clubAdminStub({clubAllowed:false});
  const result=await authorizePreviewTeam({ ...stub,url:"synthetic",anonKey:"synthetic",authHeader:"Bearer fixture",teamId:TEAM,packageScopeType:"club",packageClubId:CLUB_FIXTURE});
  assertEquals(result,{ok:false,status:403,code:"TEAM_ACCESS_DENIED"});
});
Deno.test("club-team RLS lookup error fails closed",async()=>{
  const stub=clubAdminStub({clubQueryError:{message:"synthetic"}});
  const result=await authorizePreviewTeam({ ...stub,url:"synthetic",anonKey:"synthetic",authHeader:"Bearer fixture",teamId:TEAM,packageScopeType:"club",packageClubId:CLUB_FIXTURE});
  assertEquals(result,{ok:false,status:500,code:"CLUB_TEAM_CHECK_FAILED"});
});

Deno.test("team grant cannot bypass club-package ancestry check",async()=>{
  const stub=clubAdminStub({teamAllowed:true,teamClub:"33333333-3333-4333-8333-333333333333"});
  const result=await authorizePreviewTeam({ ...stub,url:"synthetic",anonKey:"synthetic",authHeader:"Bearer fixture",teamId:TEAM,packageScopeType:"club",packageClubId:CLUB_FIXTURE});
  assertEquals(result,{ok:false,status:403,code:"TEAM_OUTSIDE_SELECTED_CLUB"});
  assertEquals(stub.clients,1);
});


Deno.test("club admin can preview a team-scoped backup only in the selected own club context",async()=>{
  const stub=clubAdminStub();
  const result=await authorizePreviewTeam({ ...stub,url:"synthetic",anonKey:"synthetic",authHeader:"Bearer fixture",teamId:TEAM,packageScopeType:"team",packageClubId:null});
  assert(result.ok);
  assertEquals(result.grant,"club");
  assertEquals(stub.calls,["rpc:is_team_admin:"+TEAM,"from:teams","rpc:can_manage_club_context:"+CLUB_FIXTURE]);
  assertEquals(stub.clients,1);
});
Deno.test("club admin cannot preview a team outside their club",async()=>{
  const stub=clubAdminStub({teamClub:"33333333-3333-4333-8333-333333333333",clubAllowed:false});
  const result=await authorizePreviewTeam({ ...stub,url:"synthetic",anonKey:"synthetic",authHeader:"Bearer fixture",teamId:TEAM,packageScopeType:"team",packageClubId:null});
  assertEquals(result,{ok:false,status:403,code:"TEAM_ACCESS_DENIED"});
  assertEquals(stub.calls,["rpc:is_team_admin:"+TEAM,"from:teams","rpc:can_manage_club_context:33333333-3333-4333-8333-333333333333"]);
  assertEquals(stub.clients,1);
});
Deno.test("team-scoped club fallback fails closed when RLS cannot resolve the team",async()=>{
  const stub=clubAdminStub({teamClub:null});
  const result=await authorizePreviewTeam({ ...stub,url:"synthetic",anonKey:"synthetic",authHeader:"Bearer fixture",teamId:TEAM,packageScopeType:"team",packageClubId:null});
  assertEquals(result,{ok:false,status:403,code:"TEAM_ACCESS_DENIED"});
  assertEquals(stub.calls,["rpc:is_team_admin:"+TEAM,"from:teams"]);
});
