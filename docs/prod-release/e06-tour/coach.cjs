// E06 Tour (E-34) · Bilder mit Hervorhebung und Sprechblase, aus der echten index.html (Stub statt Supabase, erfundene Testspieler).
// Jedes Bild: die gezeigte Stelle bleibt hell, der Rest wird abgedunkelt; die Sprechblase erklärt den Schritt.
// Hervorhebung und Sprechblase nutzen nur Tokens der App (Abdunklung = erlaubte Ausnahme „Abdunklung hinter Dialogen“).
//   node docs/prod-release/e06-tour/coach.cjs   → schreibt neu/teambildung/<n>_<light|dark>.webp (über PNG, Umwandlung mit Python/Pillow)
const {chromium}=require('playwright');const fs=require('fs');const path=require('path');
const REPO=path.resolve(__dirname,'../../..');const OUT=process.env.OUT||require('os').tmpdir()+'/e06-coach';fs.mkdirSync(OUT,{recursive:true});
const STUB=`const chain=()=>{const p=new Proxy(function(){}, {get(_,k){if(k==='then')return (res,rej)=>Promise.resolve({data:[],error:null}).then(res,rej);return ()=>p;}});return p;};
export function createClient(){return {auth:{getSession:async()=>({data:{session:{access_token:'x'}},error:null}),getUser:async()=>({data:{user:null},error:null}),onAuthStateChange:()=>({data:{subscription:{unsubscribe(){}}}}),signOut:async()=>({})},
 from:()=>chain(),rpc:()=>chain(),storage:{from:()=>({createSignedUrl:async()=>({data:null}),upload:async()=>({})})},functions:{invoke:async()=>({data:null,error:{message:'stub'}})},channel:()=>({on(){return this},subscribe(){return this}}),removeChannel(){}};}`;
const HOOK="window.__x={st:()=>state,ctx(o){if('team'in o)team=o.team;if('role'in o)role=o.role;if('user'in o)currentUser=o.user;if('tid'in o)trainingOpenId=o.tid;if('mode'in o)trainingDetailMode=o.mode;if('mid'in o){currentMatchdayId=o.mid;matchdaySubTab='teams';matchdaySelection=new Set(state.matchdays.find(x=>x.id===o.mid).selected);}},renderAll,renderMatchday};";
// Text der Schritte. Steht auch als Bildbeschreibung (alt) in der Tour-Seite: build_tour.py liest steps.json.
const STEPS=require('./steps.json');
const CSS=`
.coachScrim{position:fixed;z-index:2147483646;border-radius:var(--radius-card);box-shadow:0 0 0 3px var(--accent-fill),0 0 0 9999px rgb(2 6 23 / .66);pointer-events:none}
.coachScrim.full{inset:0;box-shadow:none;background:rgb(2 6 23 / .66);border-radius:0}
.coachBubble{position:fixed;z-index:2147483647;left:var(--space-6);right:var(--space-6);box-sizing:border-box;padding:var(--space-5) var(--space-6) var(--space-6);background:var(--card);color:var(--text);border-radius:var(--radius-card);box-shadow:0 12px 32px rgb(2 6 23 / .35);font-family:var(--font-sans)}
.coachBubble::before{content:"";position:absolute;left:var(--ax);width:16px;height:16px;margin-left:-8px;background:var(--card);transform:rotate(45deg)}
html[data-theme="dark"] .coachBubble,html[data-theme="dark"] .coachBubble::before{background:var(--surface-2)}
.coachBubble.below::before{top:-7px}.coachBubble.above::before{bottom:-7px}.coachBubble.center::before{display:none}
.coachHead{display:flex;align-items:center;gap:var(--space-3);margin:0 0 var(--space-2)}
.coachStep{font-size:var(--fs-caption);font-weight:var(--fw-semibold);color:var(--accent)}
.coachNew{display:inline-flex;align-items:center;height:var(--size-badge);padding:0 var(--space-3);border-radius:var(--radius-pill);background:var(--accent-fill);color:var(--on-accent);font-size:var(--fs-micro);font-weight:var(--fw-semibold)}
.coachTitle{margin:0 0 var(--space-2);font-size:var(--fs-title-m);font-weight:var(--fw-bold);line-height:var(--lh-title)}
.coachText{margin:0;font-size:var(--fs-body-s);line-height:var(--lh-body);color:var(--text-soft)}
.coachList{margin:var(--space-3) 0 0;padding:0;list-style:none;display:grid;gap:var(--space-4)}
.coachList li{display:flex;gap:var(--space-3);font-size:var(--fs-body-s);line-height:var(--lh-body);color:var(--text-soft)}
.coachList li b{display:block;color:var(--text);font-weight:var(--fw-semibold)}
.coachList .material-symbols-outlined{font-size:20px;color:var(--accent);flex:0 0 auto}
`;
// Hervorhebung um die Elemente (Vereinigung der Rechtecke) und Sprechblase darunter oder darüber.
async function coach(page,i,sels){
 const s=STEPS[i];
 await page.evaluate(([s,i,n,sels])=>{
  document.querySelectorAll('.coachScrim,.coachBubble').forEach(e=>e.remove());
  const esc=t=>t.replace(/[&<>]/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;'}[c]));
  const scrim=document.createElement('div');scrim.className='coachScrim';document.body.appendChild(scrim);
  const bub=document.createElement('div');bub.className='coachBubble';
  bub.innerHTML='<div class="coachHead"><span class="coachStep">Schritt '+(i+1)+' von '+n+'</span>'+(s.neu?'<span class="coachNew">Neu</span>':'')+'</div><p class="coachTitle">'+esc(s.title)+'</p>'+
   (s.text?'<p class="coachText">'+esc(s.text)+'</p>':'')+
   (s.list?'<ul class="coachList">'+s.list.map(([ic,t,d])=>'<li><span class="material-symbols-outlined">'+ic+'</span><span><b>'+esc(t)+'</b>'+esc(d)+'</span></li>').join('')+'</ul>':'');
  document.body.appendChild(bub);
  const H=innerHeight,W=innerWidth,pad=6,gap=18;
  if(!sels){scrim.classList.add('full');bub.classList.add('center');bub.style.top=Math.max(16,(H-bub.offsetHeight)/2-30)+'px';return;}
  const rs=sels.map(q=>document.querySelector(q).getBoundingClientRect());
  const r={l:Math.min(...rs.map(x=>x.left))-pad,t:Math.min(...rs.map(x=>x.top))-pad,rr:Math.max(...rs.map(x=>x.right))+pad,b:Math.max(...rs.map(x=>x.bottom))+pad};
  Object.assign(scrim.style,{left:r.l+'px',top:r.t+'px',width:(r.rr-r.l)+'px',height:(r.b-r.t)+'px'});
  const bh=bub.offsetHeight,cx=(r.l+r.rr)/2,bl=16;
  bub.style.setProperty('--ax',Math.min(W-bl-28,Math.max(28,cx-bl))+'px');
  if(r.b+gap+bh<=H-72){bub.classList.add('below');bub.style.top=(r.b+gap)+'px';}
  else{bub.classList.add('above');bub.style.top=Math.max(8,r.t-gap-bh)+'px';}
 },[s,i,STEPS.length,sels]);
}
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
  await page.goto('https://app.local/');await page.waitForTimeout(1200);await page.addStyleTag({content:CSS});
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
  const scrollTo=(sel,off=110)=>page.evaluate(([s,o])=>{const e=document.querySelector(s);if(e)window.scrollTo(0,e.getBoundingClientRect().top+window.scrollY-o);},[sel,off]);
  const shot=async i=>{await page.waitForTimeout(250);await page.screenshot({path:`${OUT}/${i+1}_${theme}.png`});};
  const hideToast=()=>page.evaluate(()=>document.querySelectorAll('.toast,#status,.statusToast').forEach(e=>e.style.visibility='hidden'));
  const clear=()=>page.evaluate(()=>document.querySelectorAll('.coachScrim,.coachBubble').forEach(e=>e.remove()));
  // 1 Teams bilden
  await scrollTo('.trainingDetailTabs');await coach(page,0,['.trainingBuildTeamsButton']);await shot(0);
  // 2 Dialog: Einteilung, „Gleich stark“ vorausgewählt
  await clear();await page.evaluate(()=>balanceTrainingTeams());await page.waitForTimeout(300);await coach(page,1,['.teamModeField']);await shot(1);
  // 3 „Nach Stärke“ und Teamzahl
  await clear();await page.click('.teamModeSwitch [data-mode="by_strength"]');await coach(page,2,['.teamModeField','.teamCountOption:nth-child(2)']);await shot(2);
  // 4 Teams mit Hinweis
  await clear();await page.click('.teamCountOption:nth-child(2)');await page.waitForTimeout(500);await hideToast();await scrollTo('.trainingTeamActions',130);
  await coach(page,3,['#trainings .teamModeNotice','#trainings .trainingTeamTabs']);await shot(3);
  // 5 Verschieben
  await coach(page,4,['.trainingTeamPlayerAction']);await shot(4);
  // 6 Spieltag
  await clear();await page.evaluate(()=>{showTab('matchday');__x.ctx({mid:'e0600000-0000-4000-8000-000000000950'});__x.renderMatchday();balanceTeams();});await page.waitForTimeout(300);
  await page.click('.teamModeSwitch [data-mode="by_strength"]');await page.click('.teamCountOption:nth-child(3)');await page.waitForTimeout(500);await hideToast();
  await scrollTo('#matchday .trainingTeamActions',120);await coach(page,5,['#matchday .teamModeNotice','#matchday .trainingTeamTabs']);await shot(5);
  // 7 Gut zu wissen
  await coach(page,6,null);await shot(6);
  console.log(theme,'Fehler:',errs);await ctx.close();
 }
 await b.close();
 // PNG → WebP (Pillow) nach neu/teambildung/
 const dest=path.join(REPO,'neu','teambildung');fs.mkdirSync(dest,{recursive:true});
 for(const f of fs.readdirSync(dest))if(f.endsWith('.webp'))fs.unlinkSync(path.join(dest,f));
 require('child_process').execFileSync('python3',['-I','-c',`import sys,glob,os
from PIL import Image
src,dst=sys.argv[1],sys.argv[2]
for p in sorted(glob.glob(src+'/*.png')):
  im=Image.open(p).convert('RGB').resize((702,1368),Image.LANCZOS);im.save(dst+'/'+os.path.basename(p)[:-4]+'.webp','WEBP',quality=80,method=6)
  print(os.path.basename(p))`,OUT,dest],{stdio:'inherit'});
})();
