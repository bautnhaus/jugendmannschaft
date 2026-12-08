const SECRET_DIR=process.env.APBR02_SECRET_DIR||(()=>{throw new Error("APBR02_SECRET_DIR fehlt")})();
const L=require("./lib.js"),fs=require("fs");const m=JSON.parse(fs.readFileSync(SECRET_DIR+"/pkg/manifest.json"));
(async()=>{
 const p=await L.call("ap-br02-restore-preview","admin-a",{manifest:m,selected_team_id:L.TA});const j=p.json;
 const rows=j.restore_plan.rows.filter(r=>r.operation==="insert"||r.operation==="update_newer");
 console.log("VORSCHAU",p.status,j.status,JSON.stringify(j.restore_plan.counts),"Beleg",j.receipt?.preview_id,"Vorschlaege:",rows.map(r=>r.table+":"+r.identity.id+"("+r.operation+")").join(", "));
 const keys=rows.map(r=>r.table+":"+r.identity.id);
 const body=k=>({manifest:m,selected_team_id:L.TA,preview_id:j.receipt.preview_id,receipt_binding:j.receipt_binding,confirmed_row_keys:k});
 fs.writeFileSync(SECRET_DIR+"/s5.json",JSON.stringify({receipt:j.receipt,binding:j.receipt_binding,keys}));
 // Fehler-Test: nur der Spieler bestaetigt (wird zuerst eingefuegt), Training fehlt -> Abbruch mitten in der Transaktion
 const partial=keys.filter(k=>k.startsWith("players:"));
 const f=await L.call("ap-br02-restore-apply","admin-a",body(partial));
 console.log("FEHLERTEST",f.status,JSON.stringify(f.json));
 const chk=await fetch("https://pzazqvvoruqnqhcorbwx.supabase.co/rest/v1/players?select=id&id=eq.a9b20000-0000-4000-8000-0000000000e3",{headers:{apikey:L.key,Authorization:"Bearer "+L.tok["admin-a"]}});
 console.log("Spieler Drei nach Fehlertest vorhanden?",(await chk.json()).length);
 if(f.status!==409){console.log("STOP: unerwartetes Ergebnis, kein echter Restore");return;}
 // Echter Restore
 const a=await L.call("ap-br02-restore-apply","admin-a",body(keys));
 console.log("RESTORE",a.status,JSON.stringify(a.json));
 // Doppeltes Absenden
 const r2=await L.call("ap-br02-restore-apply","admin-a",body(keys));
 console.log("WIEDERHOLUNG",r2.status,JSON.stringify(r2.json));
 // Neue Vorschau
 const p2=await L.call("ap-br02-restore-preview","admin-a",{manifest:m,selected_team_id:L.TA});
 console.log("NEUE VORSCHAU",p2.status,p2.json.status,JSON.stringify(p2.json.restore_plan.counts));
})();
