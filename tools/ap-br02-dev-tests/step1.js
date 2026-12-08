const SECRET_DIR=process.env.APBR02_SECRET_DIR||(()=>{throw new Error("APBR02_SECRET_DIR fehlt")})();
const L=require("./lib.js"),fs=require("fs"),{execFileSync}=require("child_process");
(async()=>{
 const b=await L.call("create-backup-package","admin-a",{scope_type:"team",scope_id:L.TA,categories:["team_core","training","matchday","season_history"]});
 console.log("backup",b.status,b.buf.length,"bytes");
 fs.writeFileSync(SECRET_DIR+"/backup.zip",b.buf);
 execFileSync("unzip",["-o","-q",SECRET_DIR+"/backup.zip","manifest.json","-d",SECRET_DIR+"/pkg"]);
 const m=JSON.parse(fs.readFileSync(SECRET_DIR+"/pkg/manifest.json"));
 console.log("snapshot v",m.snapshot.version,"tables",Object.entries(m.snapshot.data).map(([k,v])=>k+":"+v.length).join(" "));
 const p=await L.call("ap-br02-restore-preview","admin-a",{manifest:m,selected_team_id:L.TA});
 const j=p.json;console.log("preview",p.status,j.status,"plan",j.restore_plan?.status,JSON.stringify(j.restore_plan?.counts),"receipt_error",j.receipt_error);
 console.log("receipt",JSON.stringify({id:j.receipt?.preview_id,exp:j.receipt?.expires_at,reused:j.receipt?.reused}));
 fs.writeFileSync(SECRET_DIR+"/r1.json",JSON.stringify({at:new Date().toISOString(),receipt:j.receipt,binding:j.receipt_binding}));
})();
