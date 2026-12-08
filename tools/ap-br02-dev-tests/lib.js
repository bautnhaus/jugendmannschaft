const SECRET_DIR=process.env.APBR02_SECRET_DIR||(()=>{throw new Error("APBR02_SECRET_DIR fehlt")})();
const fs=require("fs");
exports.tok=JSON.parse(fs.readFileSync(SECRET_DIR+"/tokens.secret.json"));
exports.key=fs.readFileSync(SECRET_DIR+"/anon.key","utf8").trim();
exports.F="https://pzazqvvoruqnqhcorbwx.supabase.co/functions/v1/";
exports.TA="a9b20000-0000-4000-8000-0000000000a1";exports.TB="a9b20000-0000-4000-8000-0000000000b1";
exports.call=async(fn,who,body,extra={})=>{const h={apikey:exports.key,"Content-Type":"application/json",Origin:"https://dev.kadassist.de",...extra};
 if(who&&exports.tok[who])h.Authorization="Bearer "+exports.tok[who]; else if(who&&who.startsWith("Bearer"))h.Authorization=who;
 const r=await fetch(exports.F+fn,{method:"POST",headers:h,body:typeof body==="string"?body:JSON.stringify(body)});
 const buf=Buffer.from(await r.arrayBuffer());let j=null;try{j=JSON.parse(buf.toString())}catch{}
 return {status:r.status,json:j,buf};};
