const SECRET_DIR=process.env.APBR02_SECRET_DIR||(()=>{throw new Error("APBR02_SECRET_DIR fehlt")})();
// Usage: node login.js -> writes tokens.secret.json; prints only status per account
const fs=require("fs");
const acc=JSON.parse(fs.readFileSync(SECRET_DIR+"/accounts.secret.json")),key=fs.readFileSync(SECRET_DIR+"/anon.key","utf8").trim();
const URL="https://pzazqvvoruqnqhcorbwx.supabase.co";
(async()=>{const tok={};for(const [k,a] of Object.entries(acc)){
 const r=await fetch(URL+"/auth/v1/token?grant_type=password",{method:"POST",headers:{apikey:key,"Content-Type":"application/json"},body:JSON.stringify({email:a.email,password:a.password})});
 const j=await r.json();console.log(k,r.status,j.user?.id===a.id?"id-ok":"id-mismatch",j.error_code||"");
 if(j.access_token)tok[k]=j.access_token;}
 fs.writeFileSync(SECRET_DIR+"/tokens.secret.json",JSON.stringify(tok),{mode:0o600});})();
