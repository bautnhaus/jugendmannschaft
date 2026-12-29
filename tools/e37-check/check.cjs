// E-37 Prüfung: Hinweise „Neu in KADAssist“ je Rolle (echte Anmeldung mit Nachbau statt Supabase, kein Netz) und die Touren zu E04 Paket 5.
//   [OUT=<Bildordner>] node tools/e37-check/check.cjs     (Ausgabe OK/FAIL, Exit 1 bei Fehler)
const {chromium}=require('playwright');const fs=require('fs');const path=require('path');
const REPO=path.resolve(__dirname,'../..'),OUT=process.env.OUT||'';if(OUT)fs.mkdirSync(OUT,{recursive:true});
const STUB=fs.readFileSync(REPO+'/docs/e04-paket-4b/test/app.cjs','utf8').split('const STUB=`')[1].split('`;\n')[0].replace("name:'SV Test'","name:'SV Musterstadt'");
const HOOK=";window.__x={load:async()=>{currentUser={id:'u1',email:'test@example.invalid'};await loadApp();}};";
const S='2026-12-e04-saisonplanung',W5='2026-12-e04-geplante-wechsel',T='2026-12-e06-teambildung';
let bad=0,cnt=0;const ok=(n,c,i='')=>{cnt++;if(!c)bad++;console.log((c?'OK   ':'FAIL ')+n,c?'':i);};
(async()=>{const b=await chromium.launch();
 const open=async({W=390,theme='light',now='2027-01-12T10:00:00Z',seen='',role='trainer',plan=false,prod=false,slow=0}={})=>{
  const ctx=await b.newContext({viewport:{width:W,height:700},deviceScaleFactor:OUT?2:1,colorScheme:theme,locale:'de-DE',timezoneId:'Europe/Berlin'});
  await ctx.addInitScript(([t,s])=>{if(sessionStorage.getItem('i'))return;sessionStorage.setItem('i','1');localStorage.setItem('kaderkompass-theme-preference',t);if(s)localStorage.setItem('kadassist-news-seen',s);},[theme,seen]);
  const errs=[],ext=[];
  await ctx.route('**/*',r=>{const u=new URL(r.request().url());if(u.pathname.endsWith('/supabase.js'))return r.fulfill({contentType:'application/javascript',body:STUB});if(u.hostname!=='app.local'){ext.push(u.hostname);return r.abort();}
   const p=u.pathname==='/'?REPO+'/index.html':REPO+decodeURIComponent(u.pathname);if(!fs.existsSync(p)||fs.statSync(p).isDirectory())return r.fulfill({status:404,body:''});
   if(u.pathname==='/'){let s=fs.readFileSync(p,'utf8');if(prod)s=s.replace("SUPABASE_URL='https://pzazqvvoruqnqhcorbwx","SUPABASE_URL='https://qdugtpzgefpswnnqbusd");const i=s.indexOf('<script type="module">'),j=s.indexOf('</script>',i);return r.fulfill({contentType:'text/html',body:s.slice(0,j)+HOOK+s.slice(j)});}return r.fulfill({path:p});});
  const page=await ctx.newPage();page.setDefaultTimeout(5000);page.on('pageerror',e=>errs.push(e.message));await page.clock.setFixedTime(new Date(now));
  const login=async()=>{await page.goto('https://app.local/');await page.waitForFunction(()=>window.__x);
   await page.evaluate(async([role,plan,slow])=>{__cal.current_club_season_id='s27';__rpc.is_club_admin=role.startsWith('club_admin');__db.club_members=[{user_id:'u1',club_id:'c1'}];
    __db.team_member_roles=['trainer','admin','club_admin+trainer'].includes(role)?[{user_id:'u1',team_id:'t1',role:role==='admin'?'admin':'trainer'}]:[];if(role==='super')__db.global_user_roles=__db.user_global_roles=__db.global_roles=[{user_id:'u1',role:'super_admin'}];
    const v=plan?[{name:'2027/2028',start_date:'2027-07-01',leaving:[{player_name:'Ben Klein',team_name:'U12 A'}],joining:[{player_name:'Nele Winter',team_name:'U10 A'}]}]:[];
    __rpc.e04_plan_team=()=>new Promise(f=>setTimeout(()=>f({data:v,error:null}),slow));await __x.load();},[role,plan,slow]);await page.waitForTimeout(250);};
  await login();
  const vis=()=>page.evaluate(()=>[...document.querySelectorAll('.appNews')].filter(x=>x.getClientRects().length).map(x=>x.parentElement.id+':'+x.querySelector('b').lastChild.textContent).join('|'));
  return {ctx,page,errs,ext,login,vis};};
 const A='mehrNewsSlot:Wechsel zur neuen Saison planen',B='appNewsSlot:Geplante Wechsel',C='appNewsSlot:Teams nach Stärke';
 const one=async(name,opt,want)=>{const o=await open(opt),v=await o.vis();ok(name,v===want&&!o.errs.length,v+' '+o.errs);await o.ctx.close();};
 const jobs=[
  ()=>one('Vereinsadmin: Saisonplanung unter „Mehr“',{role:'club_admin'},A),
  ()=>one('Vereinsadmin mit Trainerrolle: ebenso',{role:'club_admin+trainer',plan:true},A),
  ()=>one('Trainer ohne Planung: Teams nach Stärke',{},C),
  ()=>one('Trainer mit Planung: Geplante Wechsel',{plan:true},B),
  ()=>one('Mannschaftsadmin mit Planung: Geplante Wechsel',{role:'admin',plan:true},B),
  ()=>one('Trainer, neuer gesehen: beim nächsten Öffnen der ältere',{plan:true,seen:W5},C),
  ()=>one('Alter Eintrag (eine Kennung) gilt weiter',{seen:T},''),
  ()=>one('Beide gesehen: nichts',{plan:true,seen:W5+','+T},''),
  ()=>one('Vereinsmitglied: nichts',{role:'member'},''),
  ()=>one('Superadmin: nichts',{role:'super'},''),
  ()=>one('Vereinsadmin am 30.09.2027 noch',{role:'club_admin',now:'2027-09-30T10:00:00Z'},A),
  ()=>one('Vereinsadmin ab 01.10.2027 nicht mehr',{role:'club_admin',now:'2027-10-01T10:00:00Z'},''),
  ()=>one('Trainer nach dem 31.03.2027 ohne Planung: nichts',{now:'2027-04-12T10:00:00Z'},''),
  ()=>one('PROD: Vereinsadmin sieht nichts Neues',{role:'club_admin',prod:true},''),
  ()=>one('PROD: Trainer mit Planung sieht weiter Teams nach Stärke',{plan:true,prod:true},C),
  async()=>{const o=await open({plan:true,slow:900});const v=await o.vis();await o.page.waitForTimeout(900);ok('Kein Umspringen: wartet auf die Planung',v===''&&await o.vis()===B,v);await o.ctx.close();},
  async()=>{const o=await open({plan:true});await o.page.click('.appNewsClose');ok('✕: weg, kein zweiter Hinweis hinterher',await o.vis()==='');await o.page.evaluate(()=>{showTab('players');showTab('dashboard');});ok('bleibt weg beim Wechseln der Seiten',await o.vis()==='');await o.login();ok('nächstes Öffnen: der ältere Hinweis',await o.vis()===C);await o.page.click('.appNewsClose');ok('beide gemerkt',await o.page.evaluate(()=>localStorage.getItem('kadassist-news-seen'))===W5+','+T);await o.ctx.close();},
  async()=>{const o=await open({role:'club_admin'});const [p]=await Promise.all([o.ctx.waitForEvent('page'),o.page.click('.appNews button.primary')]);await p.waitForLoadState();ok('Vereinsadmin: Tour öffnet sich',p.url().endsWith('/neu/saisonplanung.html')&&await o.vis()==='',p.url());await o.ctx.close();},
  async()=>{const o=await open({plan:true});const [p]=await Promise.all([o.ctx.waitForEvent('page'),o.page.click('.appNews button.primary')]);await p.waitForLoadState();ok('Trainer: Tour öffnet sich',p.url().endsWith('/neu/geplante-wechsel.html'),p.url());
   await o.page.evaluate(()=>showTab('players'));ok('Karte: Symbole als Paar',await o.page.evaluate(()=>[...document.querySelectorAll('#e04TeamPlan details > div.rrRow > .material-symbols-outlined:first-child')].map(x=>x.textContent).join())==='person_remove,person_add');await o.ctx.close();}];
 for(const W of [360,390])for(const theme of ['light','dark']){for(const [role,plan] of [['club_admin',false],['trainer',true]])jobs.push(async()=>{const o=await open({W,theme,role,plan});await o.page.evaluate(()=>document.fonts.ready);
   const m=await o.page.evaluate(()=>{const n=[...document.querySelectorAll('.appNews')].find(x=>x.getClientRects().length),h=q=>Math.round(n.querySelector(q).getBoundingClientRect().height);return {t:h('button.primary'),c:h('.appNewsClose'),o:document.documentElement.scrollWidth>innerWidth};});
   ok(`Maße ${role} ${W} ${theme}`,m.t>=40&&m.c>=40&&!m.o&&!o.errs.length,JSON.stringify(m)+o.errs);if(OUT)await o.page.screenshot({path:`${OUT}/${role}_${W}_${theme}.png`});await o.ctx.close();});
  for(const [t,n] of [['saisonplanung',8],['geplante-wechsel',4]])jobs.push(async()=>{const c=await b.newContext({viewport:{width:W,height:W===360?640:844},colorScheme:theme}),p=await c.newPage(),ext=[],er=[];p.on('pageerror',e=>er.push(e.message));
   await p.route('**/*',r=>{const u=new URL(r.request().url());if(u.hostname!=='app.local'){ext.push(u.href);return r.abort();}const f=u.pathname==='/'?REPO+'/manifest.json':REPO+u.pathname;return fs.existsSync(f)?r.fulfill({path:f}):r.fulfill({status:404,body:''});});
   await p.goto('https://app.local/neu/'+t+'.html');await p.waitForTimeout(400);const errs=[];
   for(let i=0;i<n;i++){const s=await p.evaluate(i=>{const sl=document.querySelectorAll('.slide')[i],im=[...sl.querySelectorAll('img')].find(x=>getComputedStyle(x).display!=='none'),r=im.getBoundingClientRect();return {n:document.querySelectorAll('.slide').length,l:im.complete&&im.naturalWidth>0,src:im.getAttribute('src'),fit:r.top>=document.querySelector('.bar').getBoundingClientRect().bottom-1&&r.bottom<=document.querySelector('.nav').getBoundingClientRect().top+1&&r.left>=-1&&r.right<=innerWidth+1,o:document.documentElement.scrollWidth>innerWidth,cur:[...document.querySelectorAll('.dot')].findIndex(d=>d.getAttribute('aria-current')==='true'),nx:document.getElementById('next').textContent,alt:im.alt};},i);
    if(!(s.n===n&&s.l&&s.fit&&!s.o&&s.cur===i&&s.src===`${t}/${i+1}_${theme}.webp`&&s.nx===(i===n-1?'Fertig':'Weiter')&&s.alt.startsWith(`Schritt ${i+1} von ${n}: `)))errs.push(JSON.stringify(s));if(i<n-1){await p.click('#next');await p.waitForTimeout(700);}}
   ok(`Tour ${t} ${W} ${theme}: alle Bilder passen, nichts Fremdes`,!errs.length&&!ext.length&&!er.length,errs+ext+er);await p.click('#next');ok(`Tour ${t} ${W} ${theme}: „Fertig“ zurück zur App`,await p.waitForURL('https://app.local/',{timeout:4000}).then(()=>true,()=>false));await c.close();});}
 for(let i=0;i<jobs.length;i+=6)await Promise.all(jobs.slice(i,i+6).map(f=>f()));
 await b.close();console.log(cnt+' Prüfungen, '+bad+' FAIL');process.exit(bad?1:0);
})();
