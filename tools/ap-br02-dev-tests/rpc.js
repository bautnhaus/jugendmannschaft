const SECRET_DIR=process.env.APBR02_SECRET_DIR||(()=>{throw new Error("APBR02_SECRET_DIR fehlt")})();
const fs=require("fs");const tok=JSON.parse(fs.readFileSync(SECRET_DIR+"/tokens.secret.json")),key=fs.readFileSync(SECRET_DIR+"/anon.key","utf8").trim();
const U="https://pzazqvvoruqnqhcorbwx.supabase.co/rest/v1/rpc/";const TA="a9b20000-0000-4000-8000-0000000000a1",TB="a9b20000-0000-4000-8000-0000000000b1",C="a9b20000-0000-4000-8000-000000000001";
const call=async(k,fn,body)=>{const r=await fetch(U+fn,{method:"POST",headers:{apikey:key,Authorization:"Bearer "+tok[k],"Content-Type":"application/json"},body:JSON.stringify(body)});return r.status+":"+(await r.text());};
(async()=>{for(const k of Object.keys(tok)){console.log(k.padEnd(10),"adminA",await call(k,"is_team_admin",{p_team_id:TA}),"adminB",await call(k,"is_team_admin",{p_team_id:TB}),"club",await call(k,"can_manage_club_context",{p_club_id:C}));}})();
