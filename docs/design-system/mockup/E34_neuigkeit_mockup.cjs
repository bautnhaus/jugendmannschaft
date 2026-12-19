// E-34 Vorschlag · Hinweis „Neu in KADAssist“ auf der Startseite (einmalig, mit Tour).
// Vorher/Nachher bei 390px und 360px, Hell und Dunkel. Lädt das echte index.html mit einem Stub statt Supabase.
// Der Vorschlag nutzt nur vorhandene Bausteine: Hinweis (E-12, .notice.withIcon, Ton info),
// Button accent md (E-04), Icon-Button ghost md mit close (E-07, E-28).
//   OUT=<Ordner> node docs/design-system/mockup/E34_neuigkeit_mockup.cjs
const {chromium}=require('playwright');const fs=require('fs');const path=require('path');
const REPO=path.resolve(__dirname,'../../..');const OUT=process.env.OUT||'/tmp/e34';fs.mkdirSync(OUT,{recursive:true});
const STUB=`const chain=(r)=>{const p=new Proxy(function(){}, {get(t,k){if(k==='then')return (res,rej)=>Promise.resolve(typeof r==='function'?r():r).then(res,rej);return ()=>p;},apply(){return p;}});return p;};
export function createClient(){return {
 auth:{getSession:async()=>({data:{session:{access_token:'x'}},error:null}),getUser:async()=>({data:{user:null},error:null}),onAuthStateChange:()=>({data:{subscription:{unsubscribe(){}}}}),signOut:async()=>({})},
 from:(t)=>chain(()=>({data:[],error:null})),rpc:(n)=>chain(()=>({data:[],error:null})),
 storage:{from:()=>({createSignedUrl:async()=>({data:null}),upload:async()=>({})})},
 functions:{invoke:async()=>({data:null,error:{message:'stub'}})},
 channel:()=>({on(){return this},subscribe(){return this}}),removeChannel(){}};}`;
const HOOK="window.__x={st:()=>state,set(o){Object.assign(state,o)},ctx(o){if('team'in o)team=o.team;if('role'in o)role=o.role;if('user'in o)currentUser=o.user;},renderDashboard};";
// Vorschlag: Markup des Hinweises
const NEWS='<div class="notice withIcon appNews" role="region" aria-label="Neu in KADAssist">'+
 '<span class="material-symbols-outlined" aria-hidden="true">new_releases</span>'+
 '<div><b>Neu: Teams nach Stärke</b>Beim Teams bilden wählst Du jetzt „Gleich stark“ oder „Nach Stärke“. Die Tour zeigt Dir in 6 Schritten, wie es geht.'+
 '<div class="appNewsActions"><button type="button" class="accent md">Tour ansehen<span class="material-symbols-outlined" aria-hidden="true">arrow_forward</span></button></div></div>'+
 '<button type="button" class="iconButton appNewsClose" aria-label="Hinweis schließen"><span class="material-symbols-outlined" aria-hidden="true">close</span></button></div>';
// Vorschlag: CSS, nur Tokens
const CSS='html[data-theme] .appNews{margin:var(--space-5) 0}html[data-theme] .appNewsActions{margin:var(--space-4) 0 0}html[data-theme] .appNews button.appNewsClose{margin:calc(-1 * var(--space-3)) calc(-1 * var(--space-3)) 0 0}';
(async()=>{
 const b=await chromium.launch();const report=[];
 for(const theme of ['light','dark'])for(const W of [390,360]){
  const ctx=await b.newContext({viewport:{width:W,height:844},deviceScaleFactor:2,colorScheme:theme});
  await ctx.addInitScript(t=>localStorage.setItem('kaderkompass-theme-preference',t),theme);
  const page=await ctx.newPage();const errs=[];page.on('pageerror',e=>errs.push(e.message.slice(0,160)));
  await page.route('**/*',async r=>{const u=new URL(r.request().url());
   if(u.hostname==='cdn.jsdelivr.net')return r.fulfill({contentType:'application/javascript',body:STUB});
   if(u.hostname==='app.local'){let p=u.pathname==='/'?REPO+'/index.html':REPO+decodeURIComponent(u.pathname);if(!fs.existsSync(p))return r.fulfill({status:404,body:''});
    if(u.pathname==='/'){let s=fs.readFileSync(p,'utf8');const i=s.indexOf('<script type="module">');const j=s.indexOf('</script>',i);s=s.slice(0,j)+HOOK+s.slice(j);return r.fulfill({contentType:'text/html',body:s});}
    return r.fulfill({path:p});}
   return r.continue();});
  await page.goto('https://app.local/');await page.waitForTimeout(1200);
  await page.addStyleTag({content:CSS});
  await page.evaluate(()=>{
   const T='e3400000-0000-4000-8000-0000000000a1';const id=n=>'e3400000-0000-4000-8000-'+String(n).padStart(12,'0');
   __x.ctx({team:T,role:'admin',user:{id:'u',email:'trainer@example.org'}});
   const N=['Anna Ball','Ben Tor','Cem Lauf','Dana Pass','Emil Schuss','Finn Flanke','Greta Kopf','Hugo Ecke','Ida Wand','Jan Dribbel','Kira Fuß','Leo Netz'];
   const players=N.map((n,i)=>({id:id(i+1),team_id:T,name:n,first_name:n.split(' ')[0],last_name:n.split(' ')[1],birth_year:2019,level:'Fortgeschritten',active:true,positions:[]}));
   const t={id:id(900),date:'2026-12-22',name:'',startTime:'17:00',durationMinutes:90,location:'Sportplatz',status:'planned',note:'',seriesId:null,overrides:{},attendance:{},trainerAttendance:{},teams:{},goalkeepers:{}};
   const md={id:id(950),date:'2026-12-27',name:'Hallenturnier',opponent:'',location:'Sporthalle',notes:'',kickoffTime:'10:00',gameType:'Turnier',status:'planned',selected:[],playerRows:[],attendance:{},played:{},teams:{},goalkeepers:{}};
   __x.set({players,inactivePlayers:[],trainings:[t],matchdays:[md]});
   document.getElementById('appView').classList.remove('hidden');document.getElementById('loginView').classList.add('hidden');
   showTab('dashboard');__x.renderDashboard();
  });
  await page.evaluate(()=>document.fonts.ready);await page.waitForTimeout(300);
  const tag=`${W}_${theme}`;
  await page.screenshot({path:`${OUT}/1_vorher_${tag}.png`});
  await page.evaluate(n=>document.querySelector('#dashboard .dashboardWelcome').insertAdjacentHTML('afterend',n),NEWS);
  await page.waitForTimeout(200);
  await page.screenshot({path:`${OUT}/2_nachher_${tag}.png`});
  const m=await page.evaluate(()=>{const r=s=>document.querySelector(s).getBoundingClientRect();return {tour:Math.round(r('.appNews button.accent').height),close:Math.round(r('.appNewsClose').height),overflow:document.documentElement.scrollWidth>innerWidth};});
  report.push(tag+' '+JSON.stringify(m)+' Fehler:'+JSON.stringify(errs.slice(0,3)));
  await ctx.close();
 }
 await b.close();console.log(report.join('\n'));
})();
