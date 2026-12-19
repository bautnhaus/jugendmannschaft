// E-36 Vorschlag · Hinweise (.notice) ringsum 12px Innenabstand (--space-5) statt 10/12.
// Vorher/Nachher an typischen Stellen: Startseite (Neuigkeit), Dialog „Teams bilden“, Wiederherstellen (Bestätigen).
// Lädt das echte index.html mit einem Stub statt Supabase.
//   OUT=<Ordner> node docs/design-system/mockup/E36_hinweis_innenabstand_mockup.cjs
//   python3 docs/design-system/mockup/E36_hinweis_innenabstand_compose.py <Ordner> docs/design-system/bilder
const {chromium}=require('playwright');const fs=require('fs');const path=require('path');
const REPO=path.resolve(__dirname,'../../..');const OUT=process.env.OUT||'/tmp/e36';fs.mkdirSync(OUT,{recursive:true});
const STUB=`const chain=(r)=>{const p=new Proxy(function(){}, {get(t,k){if(k==='then')return (res,rej)=>Promise.resolve(typeof r==='function'?r():r).then(res,rej);return ()=>p;},apply(){return p;}});return p;};
export function createClient(){return {
 auth:{getSession:async()=>({data:{session:{access_token:'x'}},error:null}),getUser:async()=>({data:{user:null},error:null}),onAuthStateChange:()=>({data:{subscription:{unsubscribe(){}}}}),signOut:async()=>({})},
 from:(t)=>chain(()=>({data:[],error:null})),rpc:(n)=>chain(()=>({data:[],error:null})),
 storage:{from:()=>({createSignedUrl:async()=>({data:null}),upload:async()=>({})})},
 functions:{invoke:async()=>({data:null,error:{message:'stub'}})},
 channel:()=>({on(){return this},subscribe(){return this}}),removeChannel(){}};}`;
const HOOK="window.__x={st:()=>state,set(o){Object.assign(state,o)},ctx(o){if('team'in o)team=o.team;if('role'in o)role=o.role;if('user'in o)currentUser=o.user;},renderDashboard,exportJSON,openRestoreReview,openBackupVerification,renderTrainingOverview,openTeamCountChoice};";


// Nachher: Hinweise ringsum --space-5 (12px) statt 10/12. Gleiche Spezifität wie die App-Regel, steht danach.
const CSS='html[data-theme] :is(.notice,.rrBox,.backupVerifyStatus){padding:var(--space-5)}';
const T='e3600000-0000-4000-8000-0000000000a1';
const SCENES={
 a_startseite:async()=>{showTab('dashboard');__x.renderDashboard();},
 b_teams_bilden:async()=>{showTab('trainings');__x.openTeamCountChoice(__x.st().players,'training');},
 c_wiederherstellen:async()=>{
  const P=await import('/supabase/functions/ap-br02-restore-preview/restore-row-plan.js');
  const team=__x.st().__team||'e3600000-0000-4000-8000-0000000000a1',old='2026-12-01T10:00:00Z',newer='2026-12-02T10:00:00Z';
  const id=n=>'e3600000-0000-4000-8000-'+String(n).padStart(12,'0');
  const player=(i,x={})=>({id:i,team_id:team,name:'Lena Mustermann',first_name:'Lena',last_name:'Mustermann',birth_year:2014,preferred_foot:'left',level:'Stark',notes:'',active:true,created_at:old,updated_at:old,...x});
  const backupData={players:[player(id(1)),player(id(2),{name:'Mia Testfall',first_name:'Mia',last_name:'Testfall',notes:'Torwart',updated_at:newer}),player(id(3),{name:'Jonas Beispiel',first_name:'Jonas',last_name:'Beispiel'})],teams:[{id:team,name:'U12'}]};
  const targetData={players:[player(id(1)),player(id(2),{name:'Mia Testfall',first_name:'Mia',last_name:'Testfall',notes:null})],teams:[{id:team,name:'U12'}]};
  const plan=P.buildRestoreRowPlan({backupData,targetData,targetTeamId:team,now:Date.now()});
  const manifest={created_at:'2026-12-01T17:30:00Z',snapshot:{data:backupData}};
  const preview={status:'read_only_ready',complete:true,write_count:0,restore_plan:plan,tables:[],receipt:{preview_id:'7f3c0000-0000-4000-8000-0000000091a2',expires_at:new Date(Date.now()+12*60000).toISOString()},receipt_binding:{package_fingerprint:'a'.repeat(64),preview_fingerprint:'b'.repeat(64),target_fingerprint:'c'.repeat(64)},receipt_error:null};
  await __x.openRestoreReview(preview,manifest);
  await new Promise(r=>setTimeout(r,300));document.querySelector('[data-rr="confirm"]')?.click();
 },
};
(async()=>{
 const b=await chromium.launch();const report=[];
 for(const theme of ['light','dark'])for(const W of [360,390]){
  const ctx=await b.newContext({viewport:{width:W,height:760},deviceScaleFactor:2,colorScheme:theme});
  await ctx.addInitScript(t=>{localStorage.setItem('kaderkompass-theme-preference',t);localStorage.removeItem('kadassist-news-seen');},theme);
  const page=await ctx.newPage();const errs=[];page.on('pageerror',e=>errs.push(e.message.slice(0,160)));
  await page.route('**/*',async r=>{const u=new URL(r.request().url());
   if(u.hostname==='cdn.jsdelivr.net')return r.fulfill({contentType:'application/javascript',body:STUB});
   if(u.hostname==='app.local'){let p=u.pathname==='/'?REPO+'/index.html':REPO+decodeURIComponent(u.pathname);if(!fs.existsSync(p))return r.fulfill({status:404,body:''});
    if(u.pathname==='/'){let s=fs.readFileSync(p,'utf8');const i=s.indexOf('<script type="module">');const j=s.indexOf('</script>',i);s=s.slice(0,j)+HOOK+s.slice(j);return r.fulfill({contentType:'text/html',body:s});}
    return r.fulfill({path:p,contentType:p.endsWith('.js')?'application/javascript':undefined});}
   return r.continue();});
  await page.goto('https://app.local/');await page.waitForTimeout(1200);
  await page.evaluate(T=>{
   const id=n=>'e3600000-0000-4000-8000-'+String(n).padStart(12,'0');
   __x.ctx({team:T,role:'admin',user:{id:'u',email:'trainer@example.org'}});
   const N=['Anna Ball','Ben Tor','Cem Lauf','Dana Pass','Emil Schuss','Finn Flanke','Greta Kopf','Hugo Ecke'];
   const players=N.map((n,i)=>({id:id(i+1),team_id:T,name:n,first_name:n.split(' ')[0],last_name:n.split(' ')[1],birth_year:2019,level:'Stark',active:true,positions:[]}));
   __x.set({players,inactivePlayers:[],trainings:[],matchdays:[]});
   document.getElementById('appView').classList.remove('hidden');document.getElementById('loginView').classList.add('hidden');
  },T);
  await page.evaluate(()=>document.fonts.ready);
  const tag=`${W}_${theme}`;
  for(const [k,fn] of Object.entries(SCENES)){
   await page.evaluate(()=>{if(typeof closeModal==='function')closeModal();});
   await page.evaluate(fn);await page.waitForTimeout(500);
   const meas=()=>page.evaluate(()=>[...document.querySelectorAll('.notice,.rrBox,.backupVerifyStatus')].filter(n=>n.offsetParent).map(n=>Math.round(n.getBoundingClientRect().height)));
   const h0=await meas();
   await page.screenshot({path:`${OUT}/${k}_vorher_${tag}.png`});
   const clip=await page.evaluate(()=>{const n=[...document.querySelectorAll('.notice,.rrBox,.backupVerifyStatus')].filter(n=>n.offsetParent)[0].getBoundingClientRect();return {x:Math.max(0,n.left-8),y:Math.max(0,n.top-8),width:Math.min(innerWidth,n.width+16),height:n.height+24};});
   await page.screenshot({path:`${OUT}/${k}_detail_vorher_${tag}.png`,clip});
   const st=await page.addStyleTag({content:CSS});await page.waitForTimeout(150);
   const h1=await meas();
   const ov=await page.evaluate(()=>document.documentElement.scrollWidth>innerWidth);
   await page.screenshot({path:`${OUT}/${k}_nachher_${tag}.png`});
   await page.screenshot({path:`${OUT}/${k}_detail_nachher_${tag}.png`,clip});
   await st.evaluate(e=>e.remove());
   report.push(`${tag} ${k} Hinweise:${h0.length} Höhe vorher ${JSON.stringify(h0)} nachher ${JSON.stringify(h1)} Überlauf:${ov}`);
  }
  report.push(tag+' Fehler:'+JSON.stringify(errs.slice(0,3)));
  await ctx.close();
 }
 await b.close();console.log(report.join('\n'));
})();
