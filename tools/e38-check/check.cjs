// E-38 Prüfung: Kontomenü, „Verein“ statt „Mehr“, Rechtliches unter der Anmeldung (Nachbau statt Supabase, kein Netz).
//   [OUT=<Bildordner>] node tools/e38-check/check.cjs     (Ausgabe OK/FAIL, Exit 1 bei Fehler)
const {chromium}=require('playwright');const fs=require('fs');const path=require('path');
const REPO=path.resolve(__dirname,'../..'),OUT=process.env.OUT||'';if(OUT)fs.mkdirSync(OUT,{recursive:true});
const STUB=fs.readFileSync(REPO+'/docs/e04-paket-4b/test/app.cjs','utf8').split('const STUB=`')[1].split('`;\n')[0].replace("name:'SV Test'","name:'SV Musterstadt'");
const HOOK=";window.__x={load:async()=>{currentUser={id:'u1',email:'test@example.invalid'};await loadApp();}};";
const S='2026-12-e04-saisonplanung',W5='2026-12-e04-geplante-wechsel',T='2026-12-e06-teambildung';
let bad=0,cnt=0;const ok=(n,c,i='')=>{cnt++;if(!c)bad++;console.log((c?'OK   ':'FAIL ')+n,c?'':i);};
(async()=>{const b=await chromium.launch();
 const open=async({W=390,theme='light',now='2027-01-12T10:00:00Z',seen='',role='trainer',plan=false,prod=false,slow=0,name='Anna Muster',photo=null,noLogin=false}={})=>{
  const ctx=await b.newContext({viewport:{width:W,height:700},deviceScaleFactor:OUT?2:1,colorScheme:theme,locale:'de-DE',timezoneId:'Europe/Berlin'});
  await ctx.addInitScript(([t,s])=>{if(sessionStorage.getItem('i'))return;sessionStorage.setItem('i','1');localStorage.setItem('kaderkompass-theme-preference',t);if(s)localStorage.setItem('kadassist-news-seen',s);},[theme,seen]);
  const errs=[],ext=[];
  await ctx.route('**/*',r=>{const u=new URL(r.request().url());if(u.pathname.endsWith('/supabase.js'))return r.fulfill({contentType:'application/javascript',body:STUB});if(u.hostname!=='app.local'){ext.push(u.hostname);return r.abort();}
   const p=u.pathname==='/'?REPO+'/index.html':REPO+decodeURIComponent(u.pathname);if(!fs.existsSync(p)||fs.statSync(p).isDirectory())return r.fulfill({status:404,body:''});
   if(u.pathname==='/'){let s=fs.readFileSync(p,'utf8');if(prod)s=s.replace("SUPABASE_URL='https://pzazqvvoruqnqhcorbwx","SUPABASE_URL='https://qdugtpzgefpswnnqbusd");const i=s.indexOf('<script type="module">'),j=s.indexOf('</script>',i);return r.fulfill({contentType:'text/html',body:s.slice(0,j)+HOOK+s.slice(j)});}return r.fulfill({path:p});});
  const page=await ctx.newPage();page.setDefaultTimeout(5000);page.on('pageerror',e=>errs.push(e.message));await page.clock.setFixedTime(new Date(now));
  const login=async()=>{await page.goto('https://app.local/');await page.waitForFunction(()=>window.__x);
   await page.evaluate(async([role,plan,slow,name,photo])=>{__db.profiles=[{id:'u1',display_name:name,avatar_url:photo}];__cal.current_club_season_id='s27';__rpc.is_club_admin=role.startsWith('club_admin');__db.club_members=[{user_id:'u1',club_id:'c1'}];
    __db.team_member_roles=['trainer','admin','club_admin+trainer'].includes(role)?[{user_id:'u1',team_id:'t1',role:role==='admin'?'admin':'trainer'}]:[];if(role==='super')__db.global_user_roles=__db.user_global_roles=__db.global_roles=[{user_id:'u1',role:'super_admin'}];
    const v=plan?[{name:'2027/2028',start_date:'2027-07-01',leaving:[{player_name:'Ben Klein',team_name:'U12 A'}],joining:[{player_name:'Nele Winter',team_name:'U10 A'}]}]:[];
    __rpc.e04_plan_team=()=>new Promise(f=>setTimeout(()=>f({data:v,error:null}),slow));await __x.load();},[role,plan,slow,name,photo]);await page.waitForTimeout(250);};
  if(noLogin){await page.goto('https://app.local/');await page.waitForTimeout(400);}else await login();
 return {ctx,page,errs,ext,login};};
 const vis=(p,q)=>p.evaluate(q=>[...document.querySelectorAll(q)].filter(x=>x.getClientRects().length).map(x=>x.textContent.trim().replace(/\s+/g,' ')).join('|'),q);
 const jobs=[];
 const ROLES={trainer:['Verein','Trainer',''],admin:['Verein','Mannschaftsadmin',''],club_admin:['Verein','Vereinsadmin',''],'club_admin+trainer':['Verein','Vereinsadmin',''],member:['Verein','Vereinsmitglied',''],super:['Mehr','Superadmin','']};
 for(const [role,[tab,label]] of Object.entries(ROLES))jobs.push(async()=>{const o=await open({role,seen:S+','+W5+','+T}),p=o.page;
  ok(role+': Reiter heißt '+tab,await vis(p,'#bottomSettingsLabel')===tab,await vis(p,'#bottomSettingsLabel'));
  ok(role+': Symbol',await p.evaluate(()=>document.getElementById('bottomSettingsIcon').textContent)===(role==='super'?'more_horiz':'shield'));
  ok(role+': Initialen',await vis(p,'#accountButton')==='AM',await vis(p,'#accountButton'));
  await p.click('#accountButton');const m=await vis(p,'.accountMenu');ok(role+': Menü vollständig',['Anna Muster','test@example.invalid',label,'Dein Konto','Wie Gerät','Hell','Dunkel','Abmelden','Impressum','Datenschutz'].every(x=>m.includes(x)),m);
  await p.click('.accountMenu .playerListRow');ok(role+': Dein Konto offen',(await vis(p,'#mehrPageTitle, #mehrPageView h2')).includes('Dein Konto')&&(await vis(p,'#accountDeleteCard')).length>0,await vis(p,'#settings h2'));
  await p.evaluate(()=>window.backMehrPage());await p.waitForTimeout(80);ok(role+': Zurück, kein Konto mehr',!(await vis(p,'#accountDeleteCard')));
  await p.click('#bottomSettingsTab');const h=await vis(p,'#settings h2, #mehrHomeView .playerListName');console.log('  '+role+' unter '+tab+': '+h.slice(0,200));
  ok(role+': persönlicher Eintrag nur beim Superadmin',(await vis(p,'#mehrPersonalRow')).length>0===(role==='super'),h);
  if(role==='trainer')ok('trainer: direkt auf den Infos, ohne Zurück',!(await vis(p,'#mehrHomeView'))&&!(await vis(p,'#mehrPageView .mehrPageHeader .iconBack')),h);
  if(role==='admin'){await p.click('#mehrHomeView .playerListRow:visible');ok('admin: Zurück vorhanden',(await vis(p,'#mehrPageView .mehrPageHeader .iconBack')).length>0);}
  if(OUT){await p.evaluate(()=>{window.openMehrPage('home');});await p.screenshot({path:OUT+'/verein_'+role+'.png'});}
  ok(role+': keine Fehler, kein Netz',!o.errs.length&&!o.ext.length,o.errs+' '+o.ext);await o.ctx.close();});
 for(const [n,w] of [['Anna Muster','AM'],['Anna Maria von Muster','AM'],['Öz','Ö'],['  ',''],['Jan-Ole ß-Test','JS'],['👍 Eva (TW)','ET']])jobs.push(async()=>{const o=await open({name:n});const t=await o.page.evaluate(()=>[...document.querySelector('#accountButton .accountAvatar').childNodes].filter(x=>x.nodeType===3).map(x=>x.data).join(''));ok('Initialen „'+n+'“',t===w,t);await o.ctx.close();});
 jobs.push(async()=>{const o=await open({photo:'u1/a.jpg'});ok('Bild vorhanden: Bild vor Initialen',await o.page.evaluate(()=>!!document.querySelector('#accountButton img[data-private-image-path]')));await o.ctx.close();});
 jobs.push(async()=>{const o=await open({}),p=o.page;await p.click('#accountButton');await p.click('[data-theme-choice=dark]');ok('Darstellung wechselt und wird gemerkt',await p.evaluate(()=>document.documentElement.dataset.theme==='dark'&&localStorage.getItem('kaderkompass-theme-preference')==='dark'&&document.querySelector('[data-theme-choice=dark]').getAttribute('aria-checked')==='true'));
  await p.keyboard.press('Escape');ok('Esc schließt',!(await vis(p,'.accountMenu')));
  await p.evaluate(()=>showTab('players'));await p.click('#accountButton');await p.click('.accountMenu .playerListRow');await p.evaluate(()=>window.backMehrPage());ok('Zurück führt zur Seite davor',await p.evaluate(()=>!document.getElementById('players').classList.contains('hidden')));
  await p.click('#accountButton');await p.click('.accountMenu .playerListRow');await p.click('[data-tab=players]:visible');await p.click('#bottomSettingsTab');ok('Verein öffnet nicht wieder das Konto',!(await vis(p,'#accountDeleteCard')));
  await p.click('#accountButton');await p.click('.accountMenu > button');await p.waitForTimeout(200);ok('Abmelden: Anmeldung sichtbar, Initialen weg',(await vis(p,'#loginView')).length>0&&!(await p.evaluate(()=>document.getElementById('accountButton').textContent)).includes('AM'));ok('keine Fehler',!o.errs.length,o.errs);await o.ctx.close();});
 for(const W of [320,360,390,1280])for(const theme of ['light','dark']){jobs.push(async()=>{const o=await open({W,theme,role:'admin'}),p=o.page;await p.evaluate(()=>document.fonts.ready);if(OUT)await p.screenshot({path:`${OUT}/kopf_${W}_${theme}.png`});await p.click('#accountButton');await p.waitForTimeout(250);
   const m=await p.evaluate(()=>{const h=q=>Math.round(document.querySelector(q).getBoundingClientRect().height),b=document.querySelector('.modalbox').getBoundingClientRect(),hd=document.querySelector('header').getBoundingClientRect();return {k:h('#accountButton'),l:h('.accountMenu .legalLinks a'),c:h('.dlgClose'),seg:[...document.querySelectorAll('.accountTheme button')].some((x,i,a)=>x.scrollWidth>x.clientWidth||x.offsetTop!==a[0].offsetTop),o:document.documentElement.scrollWidth>innerWidth,in:b.left>=0&&b.right<=innerWidth+1&&b.bottom<=innerHeight+1,head:Math.round(hd.height),box:[b.left,b.top,b.right,b.bottom].map(Math.round)};});
   ok(`Maße ${W} ${theme}`,m.k>=40&&m.l>=40&&m.c>=40&&!m.seg&&!m.o&&m.in,JSON.stringify(m));if(theme==='light')console.log('  ',W,JSON.stringify(m));if(OUT)await p.screenshot({path:`${OUT}/menue_${W}_${theme}.png`});await o.ctx.close();});
  jobs.push(async()=>{const o=await open({W,theme,noLogin:true}),p=o.page;const m=await p.evaluate(()=>({l:[...document.querySelectorAll('#loginView .legalLinks a')].map(a=>a.getAttribute('href')+Math.round(a.getBoundingClientRect().height)).join(),o:document.documentElement.scrollWidth>innerWidth}));ok(`Anmeldung ${W} ${theme}: Links`,m.l==='./impressum.html44,./datenschutz.html44'&&!m.o,JSON.stringify(m));if(OUT)await p.screenshot({path:`${OUT}/anmeldung_${W}_${theme}.png`});await o.ctx.close();});}
 for(const [role,label] of [['super','Superadmin'],['club_admin','Vereinsadmin']])for(const [W,theme] of [[320,'light'],[390,'light'],[390,'dark'],[1280,'light']])jobs.push(async()=>{const o=await open({role,W,theme,seen:S+','+W5+','+T}),p=o.page,n=role+' '+W+' '+theme+': ',tabs=()=>vis(p,'nav button[data-tab] , #bottomSettingsLabel');
  const start=[await vis(p,'#settings h2, #mehrHomeView .playerListName'),await tabs()].join('/');
  await p.evaluate(()=>{__rpc.get_selected_team_context=()=>({data:[{team_id:'t1',club_id:'c1'}],error:null});return window.showSelectedAdminTeamDetail(__db.teams[0]);});await p.waitForTimeout(200);
  ok(n+'nach dem Öffnen genau ein Hinweis',await vis(p,'.contextLeave')==='U11 A · SV MusterstadtGeöffnet als '+label+'Verlassen',await vis(p,'.contextLeave'));
  if(OUT)await p.screenshot({path:`${OUT}/offen_${role}_${W}_${theme}.png`});
  ok(n+'Reiter heißt Verein',await vis(p,'#bottomSettingsLabel')==='Verein');
  for(const x of ['dashboard','players','trainings','matchday']){await p.evaluate(x=>showTab(x),x);ok(n+x+' ohne Hinweis',!(await vis(p,'.contextLeave')));}
  await p.evaluate(()=>{showTab('settings');openMehrPage('home');});ok(n+'Startseite von Verein mit Hinweis, ohne Dein Bereich',(await vis(p,'.contextLeave')).length>0&&!(await vis(p,'#mehrPersonalRow')));
  const m=await p.evaluate(()=>{const b=[...document.querySelectorAll('.contextLeave button')].find(x=>x.getClientRects().length).getBoundingClientRect();return {h:b.height,o:document.documentElement.scrollWidth>innerWidth};});ok(n+'Maße',m.h>=44&&!m.o,JSON.stringify(m));
  if(OUT)await p.screenshot({path:`${OUT}/verein_offen_${role}_${W}_${theme}.png`});
  ok(n+'keine doppelte Zeile',!(await vis(p,'#mehrActiveContext')));await p.evaluate(()=>openMehrPage('club'));await p.evaluate(()=>window.showSelectedAdminTeamDetail(__db.teams[0]));await p.waitForTimeout(150);ok(n+'Seite aus dem Praxistest: Hinweis da',(await vis(p,'#mehrPageView .contextLeave')).length>0&&(await vis(p,'#superAdminTeamDetailView')).length>0);if(OUT)await p.screenshot({path:`${OUT}/praxis_${role}_${W}_${theme}.png`});
  await p.click('#accountButton');await p.click('.accountMenu .playerListRow');ok(n+'Dein Konto ohne Hinweis',!(await vis(p,'.contextLeave')));await p.evaluate(()=>window.backMehrPage());
  await p.evaluate(()=>{__rpc.clear_team_context=()=>({data:null,error:{message:'Netz'}});});await p.click('.contextLeave button:visible');await p.waitForTimeout(150);ok(n+'Fehler: Mannschaft bleibt offen, Knopf wieder nutzbar',(await vis(p,'.contextLeave')).length>0&&await p.evaluate(()=>![...document.querySelectorAll('.contextLeave button')].some(b=>b.disabled)));
  await p.evaluate(()=>{__calls.length=0;__rpc.clear_team_context=()=>{delete __rpc.get_selected_team_context;return {data:null,error:null};};});await p.click('.contextLeave button:visible');await p.waitForTimeout(300);
  const end=[await vis(p,'#settings h2, #mehrHomeView .playerListName'),await tabs()].join('/');ok(n+'Verlassen: genau wie nach der Anmeldung',end===start,start+' <> '+end);
  ok(n+'keine alte Fehlermeldung',!(await p.evaluate(()=>document.body.innerText)).includes('konnte nicht verlassen'));ok(n+'Hinweis weg, Kontext gelöscht',!(await vis(p,'.contextLeave'))&&await p.evaluate(()=>__calls.some(c=>c[1]==='clear_team_context')));
  await p.evaluate(()=>exportJSON());const sc=await p.evaluate(()=>[...document.querySelectorAll('#apbr02Scope option')].map(x=>x.value).join());ok(n+'Backup-Umfang',sc===(role==='super'?'platform,club,team':'club,teams'),sc);
  if(OUT&&role==='super'){await p.keyboard.press('Escape');await p.screenshot({path:`${OUT}/danach_${W}_${theme}.png`});}
  await p.evaluate(()=>{closeModal();openMehrPage('club');});await p.waitForTimeout(100);ok(n+'danach Vereinsansicht, keine Mannschaft offen',!(await vis(p,'#superAdminTeamDetailView'))&&(await vis(p,role==='super'?'#superAdminClubListView':'#superAdminClubDetailView')).length>0);
  ok(n+'keine Fehler',!o.errs.length,o.errs);await o.ctx.close();});
 for(let i=0;i<jobs.length;i+=6)await Promise.all(jobs.slice(i,i+6).map(f=>f().catch(e=>ok('Abbruch',false,e.message.slice(0,300)))));
 await b.close();console.log(cnt+' Prüfungen, '+bad+' FAIL');process.exit(bad?1:0);
})();
