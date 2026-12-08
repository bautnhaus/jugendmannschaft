const SECRET_DIR=process.env.APBR02_SECRET_DIR||(()=>{throw new Error("APBR02_SECRET_DIR fehlt")})();
const L=require("./lib.js"),fs=require("fs");const m=JSON.parse(fs.readFileSync(SECRET_DIR+"/pkg/manifest.json"));const r1=JSON.parse(fs.readFileSync(SECRET_DIR+"/r1.json"));
(async()=>{console.log("jetzt",new Date().toISOString(),"R1 ablauf",r1.receipt.expires_at);
if(Date.now()<Date.parse(r1.receipt.expires_at)+30000){console.log("ABBRUCH: R1 noch nicht sicher abgelaufen");return;}
const r=await L.call("ap-br02-restore-apply","admin-a",{manifest:m,selected_team_id:L.TA,preview_id:r1.receipt.preview_id,receipt_binding:r1.binding,confirmed_row_keys:[]});
console.log((r.status===409&&r.json?.error_code==="RESTORE_PREVIEW_STALE_OR_CHANGED"?"PASS":"FAIL")+" | 3 Admin A: abgelaufener Beleg R1 | HTTP "+r.status+" | "+JSON.stringify(r.json));})();
