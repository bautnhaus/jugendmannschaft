// E06 Tour · Bilder aus der echten index.html (Stub statt Supabase, erfundene Testspieler).
//   OUT=<Ordner> node docs/prod-release/e06-tour/shots.cjs
//   Danach die Bilder in WebP umwandeln (585 × 1140, Qualität 74) und nach neu/teambildung/ legen, dann build_tour.py ausführen.
const {chromium}=require('playwright');const fs=require('fs');const path=require('path');
const REPO=path.resolve(__dirname,'../../..');const OUT=process.env.OUT||'/tmp/e06-tour';fs.mkdirSync(OUT,{recursive:true});
const STUB=`const chain=()=>{const p=new Proxy(function(){}, {get(_,k){if(k==='then')return (res,rej)=>Promise.resolve({data:[],error:null}).then(res,rej);return ()=>p;}});return p;};
export function createClient(){return {auth:{getSession:async()=>({data:{session:{access_token:'x'}},error:null}),getUser:async()=>({data:{user:null},error:null}),onAuthStateChange:()=>({data:{subscription:{unsubscribe(){}}}}),signOut:async()=>({})},
 from:()=>chain(),rpc:()=>chain(),storage:{from:()=>({createSignedUrl:async()=>({data:null}),upload:async()=>({})})},functions:{invoke:async()=>({data:null,error:{message:'stub'}})},channel:()=>({on(){return this},subscribe(){return this}}),removeChannel(){}};}`;
const HOOK="window.__x={st:()=>state,ctx(o){if('team'in o)team=o.team;if('role'in o)role=o.role;if('user'in o)currentUser=o.user;if('tid'in o)trainingOpenId=o.tid;if('mode'in o)trainingDetailMode=o.mode;if('mid'in o){currentMatchdayId=o.mid;matchdaySubTab='teams';matchdaySelection=new Set(state.matchdays.find(x=>x.id===o.mid).selected);}},renderAll,renderMatchday};";
// Nur für die Tour-Bilder: Markierung der gezeigten Stelle (kein Teil der App).
const MARK='.tourMark{outline:3px solid #f43f5e;outline-offset:3px;border-radius:12px}';
(async()=>{
 const b=await chromium.launch();
 for(const theme of ['light','dark']){
  const ctx=await b.newContext({viewport:{width:390,height:760},deviceScaleFactor:2,colorScheme:theme});
  await ctx.addInitScript(t=>localStorage.setItem('kaderkompass-theme-preference',t),theme);
  const page=await ctx.newPage();const errs=[];page.on('pageerror',e=>errs.push(e.message));
  await page.route('**/*',async r=>{const u=new URL(r.request().url());
   if(u.hostname==='cdn.jsdelivr.net')return r.fulfill({contentType:'application/javascript',body:STUB});
   if(u.hostname==='app.local'){let p=u.pathname==='/'?REPO+'/index.html':REPO+decodeURIComponent(u.pathname);if(!fs.existsSync(p))return r.fulfill({status:404,body:''});
    if(u.pathname==='/'){let s=fs.readFileSync(p,'utf8');const i=s.indexOf('<script type="module">');const j=s.indexOf('</script>',i);s=s.slice(0,j)+HOOK+s.slice(j);return r.fulfill({contentType:'text/html',body:s});}
    return r.fulfill({path:p});}
   return r.continue();});
  await page.goto('https://app.local/');await page.waitForTimeout(1200);await page.addStyleTag({content:MARK});
  await page.evaluate(()=>{
   const id=n=>'e0600000-0000-4000-8000-'+String(n).padStart(12,'0');const T=id(1000);
   __x.ctx({team:T,role:'admin',user:{id:'u'}});
   const N=[['Anna','Ball','Profi'],['Ben','Tor','Profi'],['Cem','Lauf','Stark'],['Dana','Pass','Stark'],['Emil','Schuss','Stark'],['Finn','Flanke','Fortgeschritten'],['Greta','Kopf','Fortgeschritten'],['Hugo','Ecke','Fortgeschritten'],['Ida','Wand','Einsteiger'],['Jan','Dribbel','Einsteiger'],['Kira','Fuß','Einsteiger'],['Leo','Netz','Einsteiger']];
   const players=N.map(([f,l,lv],i)=>({id:id(i+1),team_id:T,name:f+' '+l,first_name:f,last_name:l,level:lv,active:true,positions:[],created_at:'2026-08-01T10:00:00Z'}));
   const att=Object.fromEntries(players.map(p=>[p.id,true]));
   const st=__x.st();st.players=players;
   st.trainings=[{id:id(900),date:'2026-12-22',name:'',startTime:'17:00',durationMinutes:90,location:'Sportplatz',status:'planned',note:'',seriesId:null,overrides:{},attendance:att,trainerAttendance:{},teams:{},goalkeepers:{},teamMode:'balanced'}];
   st.matchdays=[{id:id(950),date:'2026-12-27',name:'Hallenturnier',opponent:'',location:'Sporthalle',notes:'',kickoffTime:'10:00',gameType:'Turnier',status:'planned',selected:players.map(p=>p.id),playerRows:[],attendance:{...att},played:{},trainerAttendance:{},recommendation:[],teams:{},goalkeepers:{},teamMode:'balanced'}];
   document.getElementById('appView').classList.remove('hidden');document.getElementById('loginView').classList.add('hidden');
   __x.ctx({tid:id(900),mode:'teams'});showTab('trainings');__x.renderAll();
  });
  await page.evaluate(()=>document.fonts.ready);
  const mark=sel=>page.evaluate(s=>{document.querySelectorAll('.tourMark').forEach(e=>e.classList.remove('tourMark'));if(s)document.querySelector(s)?.classList.add('tourMark');},sel);
  const scrollTo=sel=>page.evaluate(s=>{const e=document.querySelector(s);if(e)window.scrollTo(0,e.getBoundingClientRect().top+window.scrollY-110);},sel);
  const shot=async n=>{await page.waitForTimeout(250);await page.screenshot({path:`${OUT}/${n}_${theme}.png`});};
  const hideToast=()=>page.evaluate(()=>document.querySelectorAll('.toast,#status,.statusToast').forEach(e=>e.style.visibility='hidden'));
  // 1 Teams bilden
  await scrollTo('.trainingDetailTabs');await mark('.trainingBuildTeamsButton');await shot('1_teams_bilden');
  // 2 Dialog „Gleich stark“
  await mark(null);await page.evaluate(()=>balanceTrainingTeams());await page.waitForTimeout(300);await mark('.teamModeField');await shot('2_dialog_gleich');
  // 3 „Nach Stärke“ + Teamzahl
  await page.click('.teamModeSwitch [data-mode="by_strength"]');await mark('.teamModeSwitch');await page.evaluate(()=>document.querySelector('.teamCountOption:nth-child(2)').classList.add('tourMark'));await shot('3_dialog_staerke');
  // 4 Teams mit Hinweis
  await mark(null);await page.click('.teamCountOption:nth-child(2)');await page.waitForTimeout(500);await hideToast();await scrollTo('.trainingTeamActions');await mark('.teamModeNotice');await shot('4_hinweis');
  // 5 Verschieben
  await mark('.trainingTeamPlayerAction');await shot('5_verschieben');
  // 6 Spieltag
  await mark(null);await page.evaluate(()=>{showTab('matchday');__x.ctx({mid:'e0600000-0000-4000-8000-000000000950'});__x.renderMatchday();balanceTeams();});await page.waitForTimeout(300);
  await page.click('.teamModeSwitch [data-mode="by_strength"]');await page.click('.teamCountOption:nth-child(3)');await page.waitForTimeout(500);await hideToast();
  await scrollTo('#matchday .trainingTeamActions');await mark('#matchday .teamModeNotice');await shot('6_spieltag');
  console.log(theme,errs);await ctx.close();
 }
 await b.close();
})();
