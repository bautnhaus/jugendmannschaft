const SECRET_DIR=process.env.APBR02_SECRET_DIR||(()=>{throw new Error("APBR02_SECRET_DIR fehlt")})();
const L=require("./lib.js"),fs=require("fs"),crypto=require("crypto");
const m=JSON.parse(fs.readFileSync(SECRET_DIR+"/pkg/manifest.json"));const r1=JSON.parse(fs.readFileSync(SECRET_DIR+"/r1.json"));
const applyBody=(o={})=>({manifest:m,selected_team_id:L.TA,preview_id:r1.receipt.preview_id,receipt_binding:r1.binding,confirmed_row_keys:[],...o});
const show=(name,r,expect)=>{const code=r.json?.error_code||r.json?.error||r.json?.message||r.json?.msg||"";const ok=expect(r);console.log((ok?"PASS":"FAIL")+" | "+name+" | HTTP "+r.status+" | "+code+(r.json?.preview_error?" ("+r.json.preview_error+")":""));};
const rej=r=>r.status>=400;
(async()=>{
 // Test 1: fremde Mannschaft
 show("1a Admin B: Vorschau fuer Mannschaft A",await L.call("ap-br02-restore-preview","admin-b",{manifest:m,selected_team_id:L.TA}),r=>r.status===403);
 show("1b Admin B: Ausfuehren fuer Mannschaft A mit Beleg R1",await L.call("ap-br02-restore-apply","admin-b",applyBody()),r=>r.status===403&&r.json?.error_code==="TEAM_ACCESS_DENIED");
 const mB=JSON.parse(JSON.stringify(m));mB.scope.id=L.TB;mB.scope.team_ids=[L.TB];
 show("1c Admin B: Paket A als Mannschaft B ausgeben",await L.call("ap-br02-restore-preview","admin-b",{manifest:mB,selected_team_id:L.TB}),r=>r.json?.status==="blocked"||r.status>=400);
 // Test 2: Trainer ohne Admin
 show("2a Trainer A: Vorschau Mannschaft A",await L.call("ap-br02-restore-preview","trainer-a",{manifest:m,selected_team_id:L.TA}),r=>r.status===403);
 show("2b Trainer A: Ausfuehren mit Beleg R1",await L.call("ap-br02-restore-apply","trainer-a",applyBody()),r=>r.status===403&&r.json?.error_code==="TEAM_ACCESS_DENIED");
 // Test 4: Anmeldung / Manipulation
 show("4a Ausfuehren ohne Anmeldung",await L.call("ap-br02-restore-apply",null,applyBody()),r=>r.status===401);
 show("4b Ausfuehren mit gefaelschtem Token",await L.call("ap-br02-restore-apply","Bearer eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiJ4In0.invalid",applyBody()),r=>r.status===401);
 const fake=crypto.randomBytes(32).toString("hex");
 show("4c Admin A: Beleg R1 mit veraendertem Zielzustand-Fingerprint",await L.call("ap-br02-restore-apply","admin-a",applyBody({receipt_binding:{...r1.binding,target_fingerprint:fake}})),r=>r.status===409&&r.json?.error_code==="RESTORE_PREVIEW_STALE_OR_CHANGED");
 show("4d Admin A: erfundene Beleg-ID",await L.call("ap-br02-restore-apply","admin-a",applyBody({preview_id:crypto.randomUUID()})),r=>r.status===409&&r.json?.error_code==="RESTORE_PREVIEW_STALE_OR_CHANGED");
 const m2=JSON.parse(JSON.stringify(m));m2.snapshot.data.players[0].notes="manipuliert";m2.snapshot.data.players[0].updated_at="2099-01-01T00:00:00Z";
 show("4e Admin A: manipuliertes Paket mit Beleg R1",await L.call("ap-br02-restore-apply","admin-a",applyBody({manifest:m2})),r=>r.status===409&&r.json?.error_code==="RESTORE_PREVIEW_STALE_OR_CHANGED");
 show("4f Admin A: Beleg ohne Bestaetigungsliste",await L.call("ap-br02-restore-apply","admin-a",applyBody({confirmed_row_keys:undefined})),r=>r.status===400);
 // direkter Datenbankaufruf an der Edge Function vorbei
 const rr=await fetch("https://pzazqvvoruqnqhcorbwx.supabase.co/rest/v1/rpc/ap_br02_apply_restore_preview_receipt_v1",{method:"POST",headers:{apikey:L.key,Authorization:"Bearer "+L.tok["admin-a"],"Content-Type":"application/json"},body:JSON.stringify({p_preview_id:crypto.randomUUID(),p_actor_user_id:"f2793be5-3ed2-4a08-819e-e5a0b6f3e3ee",p_team_id:L.TA,p_package_fingerprint:fake,p_preview_fingerprint:fake,p_target_fingerprint:fake,p_confirmed_row_keys:[]})});
 const rt=await rr.json().catch(()=>({}));show("4g Admin A: Apply-RPC direkt an der Funktion vorbei",{status:rr.status,json:{error_code:rt.code+" "+(rt.message||"").slice(0,60)}},r=>r.status===401||r.status===403||r.status===404);
 // Positiv-Gegenprobe: Vereinsadmin darf Vorschau (Fallback-Pfad)
 const c=await L.call("ap-br02-restore-preview","club-admin",{manifest:m,selected_team_id:L.TA});console.log("INFO | 5 Vereinsadmin: Vorschau Mannschaft A | HTTP "+c.status+" | "+c.json?.status+" | Beleg "+(c.json?.receipt?.preview_id?"ausgestellt":"nein "+c.json?.receipt_error));
})();
