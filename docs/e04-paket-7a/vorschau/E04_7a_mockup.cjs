// E04 Paket 7a · Vorschau der Wiederherstellung in einem überführten Verein (R-22).
// Lädt das echte index.html mit einem Stub statt Supabase und zeigt die neuen Hinweiskästen.
//   OUT=<Ordner> node docs/e04-paket-7a/vorschau/E04_7a_mockup.cjs
const {chromium}=require('playwright');const fs=require('fs');const path=require('path');
const REPO=path.resolve(__dirname,'../../..');const OUT=process.env.OUT||'/tmp/e04-7a';fs.mkdirSync(OUT,{recursive:true});
const STUB=`const chain=(r)=>{const p=new Proxy(function(){}, {get(t,k){if(k==='then')return (res,rej)=>Promise.resolve(typeof r==='function'?r():r).then(res,rej);return ()=>p;},apply(){return p;}});return p;};
export function createClient(){return {
 auth:{getSession:async()=>({data:{session:{access_token:'x'}},error:null}),getUser:async()=>({data:{user:null},error:null}),onAuthStateChange:()=>({data:{subscription:{unsubscribe(){}}}}),signOut:async()=>({})},
 from:(t)=>chain(()=>({data:[],error:null})),rpc:(n)=>chain(()=>({data:[],error:null})),
 storage:{from:()=>({createSignedUrl:async()=>({data:null}),upload:async()=>({})})},
 functions:{invoke:async()=>({data:null,error:{message:'stub'}})},
 channel:()=>({on(){return this},subscribe(){return this}}),removeChannel(){}};}`;
const HOOK="window.__x={ctx(o){if('team'in o)team=o.team;if('role'in o)role=o.role;if('user'in o)currentUser=o.user;},openRestoreReview};";
const T='e04a0000-0000-4000-8000-0000000000a1';
(async()=>{
 const b=await chromium.launch();const errsAll=[];
 for(const theme of ['light','dark'])for(const W of [360,390]){
  const ctx=await b.newContext({viewport:{width:W,height:760},deviceScaleFactor:2,colorScheme:theme,locale:'de-DE'});
  await ctx.addInitScript(t=>{localStorage.setItem('kaderkompass-theme-preference',t);localStorage.setItem('kadassist-news-seen','9999');},theme);
  const page=await ctx.newPage();page.on('pageerror',e=>errsAll.push(e.message.slice(0,160)));
  await page.route('**/*',async r=>{const u=new URL(r.request().url());
   if(u.hostname==='cdn.jsdelivr.net')return r.fulfill({contentType:'application/javascript',body:STUB});
   if(u.hostname==='app.local'){let p=u.pathname==='/'?REPO+'/index.html':REPO+decodeURIComponent(u.pathname);if(!fs.existsSync(p))return r.fulfill({status:404,body:''});
    if(u.pathname==='/'){let s=fs.readFileSync(p,'utf8');const i=s.indexOf('<script type="module">');const j=s.indexOf('</script>',i);s=s.slice(0,j)+HOOK+s.slice(j);return r.fulfill({contentType:'text/html',body:s});}
    return r.fulfill({path:p,contentType:p.endsWith('.js')?'application/javascript':undefined});}
   return r.continue();});
  await page.goto('https://app.local/');await page.waitForTimeout(1200);
  await page.evaluate(async T=>{
   __x.ctx({team:T,role:'admin',user:{id:'u',email:'trainer@example.org'}});
   document.getElementById('appView').classList.remove('hidden');document.getElementById('loginView').classList.add('hidden');
   const P=await import('/supabase/functions/ap-br02-restore-preview/restore-row-plan.js');
   const F=await import('/supabase/functions/ap-br02-restore-preview/restore-e04-season-filter.js');
   const C=await import('/supabase/functions/ap-br02-restore-preview/restore-preview-contract.js');
   const id=n=>'e04a0000-0000-4000-8000-'+String(n).padStart(12,'0');const ts='2026-11-01T10:00:00Z';
   const tr=(i,d)=>({id:id(i),team_id:T,training_date:d,name:'Training',start_time:'17:30:00',duration_minutes:90,location:'Platz',status:'planned',note:null,series_id:null,overrides:null,season_id:id(900),created_at:ts,updated_at:ts});
   const backupData={seasons:[{id:id(900),team_id:T,name:'2026/2027',start_date:null,end_date:null,is_active:true,created_at:ts,updated_at:ts}],
     trainings:[tr(1,'2026-12-01'),tr(2,'2026-12-08'),tr(3,'2026-07-15'),tr(4,'2026-07-22'),tr(5,'2026-05-02')],teams:[{id:T,name:'U12'}]};
   const targetData={seasons:[{id:id(900),team_id:T,name:'2026/2027',start_date:'2026-08-01',end_date:'2027-06-30',is_active:true,created_at:ts,updated_at:ts}],trainings:[],teams:[{id:T,name:'U12'}]};
   const cal={migrated:true,seasons:[{id:id(801),start_date:'2025-07-01',end_date:'2026-06-30',closed_at:'2026-07-05T10:00:00Z'},{id:id(802),start_date:'2026-08-01',end_date:'2027-06-30',closed_at:null}]};
   const f=F.filterE04ClubSeasons({backupData,targetData,calendar:cal,parentRefs:C.PREVIEW_PARENT_REFS});
   const plan=P.buildRestoreRowPlan({backupData:f.data,targetData,tableNames:['seasons','trainings'],targetTeamId:T,seasonDecisions:[],now:Date.now()});
   const manifest={created_at:'2026-12-01T17:30:00Z',snapshot:{data:backupData}};
   const preview={status:'read_only_ready',complete:true,write_count:0,restore_plan:plan,tables:[],e04_season_filter:f.result,receipt:{preview_id:'7f3c0000-0000-4000-8000-0000000091a2',expires_at:new Date(Date.now()+12*60000).toISOString()},receipt_binding:{package_fingerprint:'a'.repeat(64),preview_fingerprint:'b'.repeat(64),target_fingerprint:'c'.repeat(64)},receipt_error:null};
   await __x.openRestoreReview(preview,manifest);
  },T);
  await page.evaluate(()=>document.fonts.ready);await page.waitForTimeout(400);
  const box=await page.evaluateHandle(()=>{const b=[...document.querySelectorAll('.rrBox')].find(x=>/nicht übernommen/.test(x.textContent));b?.scrollIntoView({block:'center'});return b;});
  await page.waitForTimeout(200);
  const overflow=await page.evaluate(()=>document.documentElement.scrollWidth>window.innerWidth);
  await page.screenshot({path:`${OUT}/7a_${W}_${theme}.png`});
  console.log(W,theme,'box:',!!(await box.evaluate(x=>!!x)),'overflow:',overflow);
  await ctx.close();
 }
 console.log('pageerrors:',JSON.stringify([...new Set(errsAll)]));
 await b.close();
})();
