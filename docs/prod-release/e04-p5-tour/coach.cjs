// E04 Paket 5 · Bilder für die beiden Touren (E-34), aus der echten index.html mit erfundenen Daten statt Supabase, kein Netz.
// Hervorhebung und Sprechblase kommen unverändert aus ../e06-tour/coach.cjs, der Datennachbau aus den App-Prüfungen 4b und 5b.
//   node docs/prod-release/e04-p5-tour/coach.cjs   → neu/saisonplanung/ und neu/geplante-wechsel/<n>_<light|dark>.webp
const {chromium}=require('playwright');const fs=require('fs');const path=require('path');
const REPO=path.resolve(__dirname,'../../..');const OUT=process.env.OUT||require('os').tmpdir()+'/e04-coach';
const TOURS=require('./steps.json');for(const t in TOURS){fs.rmSync(`${OUT}/${t}`,{recursive:true,force:true});fs.mkdirSync(`${OUT}/${t}`,{recursive:true});}
const read=p=>fs.readFileSync(path.join(REPO,p),'utf8');const cut=(s,a,z)=>s.split(a)[1].split(z)[0];
const E06=read('docs/prod-release/e06-tour/coach.cjs');const CSS=cut(E06,'const CSS=`','`;\n');
const coach=new Function('STEPS','page','i','sels','return (async()=>{'+cut(E06,'async function coach(page,i,sels){','\n}\n(async')+'})()');
const STUB=cut(read('docs/e04-paket-4b/test/app.cjs'),'const STUB=`','`;\n').replace("{id:'c1',name:'SV Test'}","{id:'c1',name:'SV Musterstadt'}");
let SERVER=cut(read('docs/e04-paket-5b/test/app.cjs'),'const SERVER=`','`;\n');
for(const [a,b] of [['U12 B mit einem ziemlich langen Mannschaftsnamen','U12 B'],['Tim <b>Muster</b>','Tim Sommer'],['Lena Beispiel','Lena Berg'],['Ole Test','Ole Wald'],['Ida Probe','Ida Stein'],['Mia Ruhe','Mia Bach']]){if(!SERVER.includes(a))throw Error(a);SERVER=SERVER.replaceAll(a,b);}
const HOOK=";window.__x={load:async()=>{currentUser={id:'u1',email:'test@example.invalid'};await loadApp();}};";
const SPRING='2027-04-12T10:00:00Z',SUMMER='2027-07-05T08:00:00Z';
(async()=>{
 const b=await chromium.launch();
 for(const theme of ['light','dark'])for(const tour of Object.keys(TOURS)){
  const S=TOURS[tour].steps,admin=tour==='saisonplanung';
  const ctx=await b.newContext({viewport:{width:390,height:760},deviceScaleFactor:2,colorScheme:theme,locale:'de-DE',timezoneId:'Europe/Berlin'});
  await ctx.addInitScript(t=>localStorage.setItem('kaderkompass-theme-preference',t),theme);
  const page=await ctx.newPage();page.setDefaultTimeout(5000);await page.clock.setFixedTime(new Date(SPRING));const errs=[];page.on('pageerror',e=>errs.push(e.message));
  await page.route('**/*',r=>{const u=new URL(r.request().url());if(u.pathname.endsWith('/supabase.js'))return r.fulfill({contentType:'application/javascript',body:STUB});
   if(u.hostname!=='app.local')return r.abort();const p=u.pathname==='/'?REPO+'/index.html':REPO+decodeURIComponent(u.pathname);if(!fs.existsSync(p)||fs.statSync(p).isDirectory())return r.fulfill({status:404,body:''});
   if(u.pathname==='/'){let s=fs.readFileSync(p,'utf8');const i=s.indexOf('<script type="module">'),j=s.indexOf('</script>',i);return r.fulfill({contentType:'text/html',body:s.slice(0,j)+HOOK+s.slice(j)});}
   return r.fulfill({path:p});});
  await page.goto('https://app.local/');await page.waitForFunction(()=>window.__x);await page.addStyleTag({content:CSS});await page.evaluate(SERVER);
  // Echte Anmeldung: Vereinsadmin ohne Mannschaft bzw. Trainer der U11 A
  await page.evaluate(async admin=>{__cal.current_club_season_id='s27';
   if(admin){__db.team_member_roles=[];__db.club_members=[{user_id:'u1',club_id:'c1'}];}
   else{__db.team_member_roles=[{user_id:'u1',team_id:'t1',role:'trainer'}];__rpc.is_club_admin=false;
    __db.players=[['Ben','Klein'],['Emil','Vogt'],['Jule','Lorenz'],['Lena','Berg'],['Paul','Krause'],['Tim','Sommer']].map(([f,l],i)=>({id:'k'+i,team_id:'t1',name:f+' '+l,first_name:f,last_name:l,birth_year:2016,level:'Fortgeschritten',active:true,created_at:'2026-07-01'}));__db.training_behavior_events=[];__db.training_suspensions=[];
    __rpc.e04_plan_team=[{name:'2027/2028',start_date:'2027-07-01',leaving:[{player_name:'Ben Klein',team_name:'U12 A'},{player_name:'Lena Berg',team_name:'U12 A'}],joining:[{player_name:'Nele Winter',team_name:'U10 A'}]}];}
   await __x.load();},admin);
  await page.evaluate(()=>document.fonts.ready);await page.waitForTimeout(500);
  const wait=(n=250)=>page.waitForTimeout(n);
  const scrollTo=(sel,off)=>page.evaluate(([s,o])=>{const e=document.querySelector(s);let p=e.parentElement;while(p&&p!==document.body&&!(p.scrollHeight>p.clientHeight+1&&/auto|scroll/.test(getComputedStyle(p).overflowY)))p=p.parentElement;const y=e.getBoundingClientRect().top-o;(p&&p!==document.body?p:window).scrollBy(0,y);},[sel,off]);
  const step=async(n,sels)=>{await wait();await coach(S,page,n-1,sels);await wait(100);await page.screenshot({path:`${OUT}/${tour}/${n}_${theme}.png`});await page.evaluate(()=>document.querySelectorAll('.coachScrim,.coachBubble').forEach(e=>e.remove()));};
  const click=async s=>{await page.click(s);await wait();};
  if(admin){
   await page.evaluate(()=>openMehrPage('club'));await wait(500);
   await scrollTo('#e04ClubSeasonsSection',90);await step(1,['#e04ClubSeasonsSection']);
   await click('[data-e04cs="plan"]');await step(2,['#modalContent .rrBox:has(+ .rrBox) + .rrBox']);
   await click('[data-sp="add"]');await page.selectOption('[data-sp-source]','t1');await click('[data-sp-player="p1"]');await click('[data-sp-player="p2"]');await step(3,['#modalContent label:has([data-sp-source])','#modalContent .rrList']);
   await click('[data-sp="target"]');await page.selectOption('[data-sp-target]','t3');await step(4,['#modalContent label:has([data-sp-target])']);
   await click('[data-sp="save"]');await page.evaluate(()=>{__srv.plan.p4='t3';__srv.plan.p6='t4';});await click('.dlgClose');await click('[data-e04cs="plan"]');await step(5,['#modalContent .rrSecTitle','#modalContent .rrList']);
   await click('.dlgClose');await page.clock.setFixedTime(new Date(SUMMER));
   await page.evaluate(()=>{__cal.current_club_season_id='s28';__cal.seasons.find(s=>s.id==='s27').is_closed=true;__srv.started=true;__rpc.e04_club_season_hints=[{code:'planned_transfers_due',club_season_id:'s28',season_name:'2027/2028',count:4,blocked:0}];return e04RenderClubSeasons('c1');});
   await scrollTo('#e04ClubSeasonsSection',90);await step(6,['#e04ClubSeasonsSection .notice','#e04ClubSeasonsSection [data-e04cs="plan"]']);
   await click('[data-e04cs="plan"]');await click('[data-sp="preview"]');await click('[data-sp-consent]');await page.evaluate(()=>{document.querySelector('#modalContent').scrollTop=1e6;});await scrollTo('#modalContent .rrConsent',430);
   await step(7,['#modalContent .rrConsent','[data-sp="apply"]']);await step(8,null);
  }else{
   await page.evaluate(()=>showTab('players'));await wait(400);await step(1,['#e04TeamPlan']);
   await click('#e04TeamPlan summary');await step(2,['#e04TeamPlan details > :nth-child(2)','#e04TeamPlan details > :nth-child(4)']);await step(3,['#e04TeamPlan details > :last-child']);await step(4,null);
  }
  console.log(theme,tour,'Fehler:',errs);await ctx.close();
 }
 await b.close();
 for(const t in TOURS){const dest=path.join(REPO,'neu',t);fs.mkdirSync(dest,{recursive:true});for(const f of fs.readdirSync(dest))if(f.endsWith('.webp'))fs.unlinkSync(path.join(dest,f));
  require('child_process').execFileSync('python3',['-I','-c',`import sys,glob,os
from PIL import Image
src,dst=sys.argv[1],sys.argv[2]
for p in sorted(glob.glob(src+'/*.png')):
  im=Image.open(p).convert('RGB').resize((702,1368),Image.LANCZOS);im.save(dst+'/'+os.path.basename(p)[:-4]+'.webp','WEBP',quality=80,method=6)`,`${OUT}/${t}`,dest],{stdio:'inherit'});}
})();
