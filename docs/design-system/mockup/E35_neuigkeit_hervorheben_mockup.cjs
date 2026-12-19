// E-35 Vorschlag · Hinweis „Neu in KADAssist“ stärker hervorheben (Fassungen 1+2, 1+2+4, 5).
// Vorher = heutiger Hinweis (E-34). Lädt das echte index.html mit einem Stub statt Supabase.
//   OUT=<Ordner> node docs/design-system/mockup/E35_neuigkeit_hervorheben_mockup.cjs
//   python3 docs/design-system/mockup/E35_neuigkeit_hervorheben_compose.py <Ordner> docs/design-system/bilder
const {chromium}=require('playwright');const fs=require('fs');const path=require('path');
const REPO=path.resolve(__dirname,'../../..');const OUT=process.env.OUT||'/tmp/e35';fs.mkdirSync(OUT,{recursive:true});
const STUB=`const chain=(r)=>{const p=new Proxy(function(){}, {get(t,k){if(k==='then')return (res,rej)=>Promise.resolve(typeof r==='function'?r():r).then(res,rej);return ()=>p;},apply(){return p;}});return p;};
export function createClient(){return {
 auth:{getSession:async()=>({data:{session:{access_token:'x'}},error:null}),getUser:async()=>({data:{user:null},error:null}),onAuthStateChange:()=>({data:{subscription:{unsubscribe(){}}}}),signOut:async()=>({})},
 from:(t)=>chain(()=>({data:[],error:null})),rpc:(n)=>chain(()=>({data:[],error:null})),
 storage:{from:()=>({createSignedUrl:async()=>({data:null}),upload:async()=>({})})},
 functions:{invoke:async()=>({data:null,error:{message:'stub'}})},
 channel:()=>({on(){return this},subscribe(){return this}}),removeChannel(){}};}`;
const HOOK="window.__x={st:()=>state,set(o){Object.assign(state,o)},ctx(o){if('team'in o)team=o.team;if('role'in o)role=o.role;if('user'in o)currentUser=o.user;},renderDashboard};";

// Fassungen des Hinweises. Nur vorhandene Bausteine und Tokens.
const TXT='Beim Teams bilden wählst Du jetzt „Gleich stark“ oder „Nach Stärke“. Die Tour zeigt Dir in 6 Schritten, wie es geht.';
const SYM=n=>'<span class="material-symbols-outlined" aria-hidden="true">'+n+'</span>';
const CLOSE='<button type="button" class="iconButton appNewsClose" aria-label="Hinweis schließen">'+SYM('close')+'</button>';
const BADGE='<span class="appNewsBadge">Neu</span>';
const mk=(cls,icon,title,btn)=>'<div class="notice withIcon appNews '+cls+'" role="region" aria-label="Neu in KADAssist">'+icon+
 '<div><b>'+title+'</b>'+TXT+'<div class="appNewsActions"><button type="button" class="'+btn+' md">Tour ansehen'+SYM('arrow_forward')+'</button></div></div>'+CLOSE+'</div>';
const VARIANTS={
 v12: mk('v12',SYM('new_releases'),BADGE+'Teams nach Stärke','primary'),
 v124:mk('v124','<span class="appNewsIcon">'+SYM('new_releases')+'</span>',BADGE+'Teams nach Stärke','primary'),
 v5:  mk('v5',SYM('new_releases'),'Neu: Teams nach Stärke','primary'),
};
// Vorschlag-CSS (nur Tokens). Badge wie E-05 (22px, 12/600, Pille), aber gefüllt mit --accent-fill,
// weil ein info-Badge auf info-Fläche verschwindet. Icon-Kreis 32px (--size-xs) wie Icon-Button sm.
// v5: Fläche und Schrift wie der Toast (E-24).
const CSS=`
html[data-theme] .appNewsBadge{display:inline-flex;align-items:center;box-sizing:border-box;min-height:var(--badge-h);padding:0 var(--space-3);margin:0 var(--space-3) 0 0;border-radius:var(--radius-pill);background:var(--accent-fill);color:var(--on-accent);font-size:var(--badge-fs);font-weight:var(--fw-semibold);line-height:var(--lh-ui);vertical-align:2px}
html[data-theme] .appNews .appNewsIcon{display:inline-flex;align-items:center;justify-content:center;flex:0 0 auto;width:var(--size-xs);height:var(--size-xs);border-radius:var(--radius-pill);background:var(--accent-fill);color:var(--on-accent);margin:calc(-1 * var(--space-1)) 0 0}
html[data-theme] .appNews .appNewsIcon .material-symbols-outlined{font-size:20px;color:inherit}
html[data-theme] .appNews.v5{--nt-bg:var(--toast-bg);--nt-border:var(--toast-border);--nt-fg:var(--accent-fill);color:var(--toast-fg)}
html[data-theme] .appNews.v5 > div > b:first-child{color:var(--toast-fg)}
html[data-theme] .appNews.v5 .appNewsClose{color:var(--toast-fg)}
`;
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
    return r.fulfill({path:p});}
   return r.continue();});
  await page.goto('https://app.local/');await page.waitForTimeout(1200);
  await page.addStyleTag({content:CSS});
  await page.evaluate(()=>{
   const T='e3500000-0000-4000-8000-0000000000a1';const id=n=>'e3500000-0000-4000-8000-'+String(n).padStart(12,'0');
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
  const has=await page.evaluate(()=>!!document.querySelector('#appNewsSlot .appNews'));
  await page.screenshot({path:`${OUT}/0_vorher_${tag}.png`});
  for(const [k,html] of Object.entries(VARIANTS)){
   await page.evaluate(h=>{document.getElementById('appNewsSlot').innerHTML=h;},html);
   await page.waitForTimeout(150);
   await page.screenshot({path:`${OUT}/${k}_${tag}.png`});
   const m=await page.evaluate(()=>{const n=document.querySelector('.appNews');const r=s=>n.querySelector(s)?.getBoundingClientRect();
    const cs=getComputedStyle(n);return {btn:Math.round(r('button.md').height),close:Math.round(r('.appNewsClose').height),badge:r('.appNewsBadge')?Math.round(r('.appNewsBadge').height):null,bg:cs.backgroundColor,fg:cs.color,overflow:document.documentElement.scrollWidth>innerWidth};});
   report.push(tag+' '+k+' '+JSON.stringify(m));
  }
  report.push(tag+' vorherHinweisDa:'+has+' Fehler:'+JSON.stringify(errs.slice(0,3)));
  await ctx.close();
 }
 await b.close();console.log(report.join('\n'));
})();
