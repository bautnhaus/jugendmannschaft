// E04 4b · Prüfung und Bilder mit der umgesetzten index.html (Stub mit kleinen erfundenen Tabellen statt Supabase, kein Netz).
// Aufruf: REPO=<Repo> OUT=<Bildordner> node docs/e04-paket-4b/test/app.cjs   (Ausgabe OK/FAIL, Exit 1 bei Fehler)
const {chromium}=require('playwright');const fs=require('fs');
const REPO=process.env.REPO,OUT=process.env.OUT;fs.mkdirSync(OUT,{recursive:true});
const STUB=`(()=>{
const S27={id:'s27',name:'2026/2027',start_date:'2026-07-01',end_date:'2027-06-30',is_closed:false},S28={id:'s28',name:'2027/2028',start_date:'2027-07-01',end_date:'2028-06-30',is_closed:false};
window.__calls=[];window.__fail={};window.__rpc={};
window.__db={
 team_member_roles:[{user_id:'u1',team_id:'t1',role:'admin'}],
 teams:[{id:'t1',name:'U11 A',club_id:'c1',recommended_squad_size:16,birth_cohorts:'2016'}],clubs:[{id:'c1',name:'SV Test'}],
 seasons:[{id:'m27',team_id:'t1',club_season_id:'s27',name:'2026/2027',start_date:'2026-07-01',end_date:'2027-06-30',is_active:true}],
 players:[{id:'p1',team_id:'t1',name:'Max Muster',first_name:'Max',last_name:'Muster',active:true,created_at:'2026-07-01'}],
 training_behavior_events:[{id:'e1',team_id:'t1',player_id:'p1',season_id:'m27',event_type:'yellow_card',status:'active',training_date_snapshot:'2027-06-10'}],
 training_suspensions:[{id:'x1',team_id:'t1',player_id:'p1',season_id:'m27',source_event_id:'e1',status:'open'}]};
window.__cal={club_id:'c1',migrated:true,current_club_season_id:'s28',seasons:[S27,S28]};
const table=t=>{const f=[];let one=false,cnt=false;const run=()=>{window.__calls.push(['select',t,f.map(x=>x.slice(0,3))]);if(window.__fail[t])return {data:null,error:{message:'Netz'}};
  const rows=(window.__db[t]||[]).filter(r=>f.every(([o,k,v])=>o==='eq'?!(k in r)||r[k]===v:o==='neq'?r[k]!==v:o==='in'?v.includes(r[k]):true));return {data:one?rows[0]||null:rows,error:null,count:rows.length};};
 const p=new Proxy(function(){},{get(_,k){if(k==='then')return (a,b)=>Promise.resolve(run()).then(a,b);return (...x)=>{if(['eq','neq','in'].includes(k))f.push([k,x[0],x[1]]);if(k==='single'||k==='maybeSingle')one=true;return p;};}});return p;};
const user={id:'u1',email:'test@example.invalid'};
window.supabase={createClient:()=>({
 auth:{getSession:async()=>({data:{session:null},error:null}),getUser:async()=>({data:{user},error:null}),onAuthStateChange:()=>({data:{subscription:{unsubscribe(){}}}}),signOut:async()=>({})},
 from:table,
 rpc:(n,a)=>{const r=async()=>{window.__calls.push(['rpc',n,a]);if(n in window.__rpc){const v=window.__rpc[n];return typeof v==='function'?v(a):{data:v,error:null};}
   if(n==='e04_team_season_calendar'||n==='e04_club_season_calendar')return {data:window.__cal,error:null};if(n==='is_club_admin')return {data:true,error:null};if(/super/.test(n))return {data:false,error:null};return {data:[],error:null};};
   const p=new Proxy(function(){},{get(_,k){if(k==='then')return (x,y)=>r().then(x,y);return ()=>p;}});return p;},
 storage:{from:()=>({createSignedUrl:async()=>({data:null}),createSignedUrls:async()=>({data:[]})})},functions:{invoke:async()=>({data:null,error:{message:'stub'}})},
 channel:()=>({on(){return this},subscribe(){return this}}),removeChannel(){}})};})();`;
const HOOK=`;window.__x={load:async()=>{currentUser={id:'u1',email:'test@example.invalid'};await loadApp();},season:()=>season,name:()=>currentWelcomeSeasonName,stats:async()=>{await loadPlayerEventStats(true);return {s:playerEventStats,t:playerEventStatsTeam,i:playerEventStatsSeason};},club(){currentClubId='c1';canManageClub=true;},on:()=>e04On()};`;
const PREV={club_season_id:'s27',club_id:'c1',name:'2026/2027',start_date:'2026-07-01',end_date:'2027-06-30',earliest_date:'2027-07-01',can_close:true,fingerprint:'fp1',teams:[
 {team_id:'t1',team_name:'U11 A',team_active:true,season_id:'m27',expiring_suspensions:2,pending_early_resets:1,planned_matchdays:[{id:'d',date:'2027-06-19',opponent:'SV <b>Muster</b>'}],trainer_missing:false},
 {team_id:'t2',team_name:'U11 B mit einem ziemlich langen Mannschaftsnamen',team_active:true,season_id:'m2',expiring_suspensions:0,pending_early_resets:0,planned_matchdays:[],trainer_missing:true},
 {team_id:'t3',team_name:'U11 C',team_active:true,season_id:'m3',expiring_suspensions:0,pending_early_resets:0,planned_matchdays:[],trainer_missing:false}]};
const HINT=[{code:'closure_due',club_season_id:'s27',season_name:'2026/2027',end_date:'2027-06-30'}];
(async()=>{
 const b=await chromium.launch();const res=[];const ok=(n,c)=>res.push((c?'OK   ':'FAIL ')+n);
 const open=async(theme,W)=>{
  const ctx=await b.newContext({viewport:{width:W,height:1700},deviceScaleFactor:2,colorScheme:theme,locale:'de-DE',timezoneId:'Europe/Berlin'});
  await ctx.addInitScript(t=>localStorage.setItem('kaderkompass-theme-preference',t),theme);
  const page=await ctx.newPage();page.setDefaultTimeout(5000);await page.clock.setFixedTime(new Date('2027-07-05T16:40:00Z'));
  const errs=[];page.on('pageerror',e=>errs.push(e.message.slice(0,200)));
  await page.route('**/*',r=>{const u=new URL(r.request().url());if(u.pathname.endsWith('/supabase.js'))return r.fulfill({contentType:'application/javascript',body:STUB});
   if(u.hostname!=='app.local')return r.abort();const p=u.pathname==='/'?REPO+'/index.html':REPO+decodeURIComponent(u.pathname);if(!fs.existsSync(p)||fs.statSync(p).isDirectory())return r.fulfill({status:404,body:''});
   if(u.pathname==='/'){let s=fs.readFileSync(p,'utf8');const i=s.indexOf('<script type="module">'),j=s.indexOf('</script>',i);return r.fulfill({contentType:'text/html',body:s.slice(0,j)+HOOK+s.slice(j)});}
   return r.fulfill({path:p});});
  await page.goto('https://app.local/');await page.waitForFunction(()=>window.__x);await page.waitForTimeout(500);return {ctx,page,errs};};
 // Teil 1: laufende Saison nach Datum
 {const {ctx,page,errs}=await open('light',390);const E=(f,a)=>page.evaluate(f,a);
  await E(()=>__x.load());let r=await E(async()=>({s:__x.season(),n:__x.name(),h:document.getElementById('headerSub').textContent,st:await __x.stats()}));
  ok('01.07. ohne Termin: Saison 2027/2028 im Kopf ('+r.h+')',r.s&&r.s.id===null&&r.n==='2027/2028'&&/2027\/2028/.test(r.h));
  ok('01.07. ohne Termin: Karten-Übersicht bei null, gültig geladen',r.st.t==='t1'&&r.st.i===null&&!Object.keys(r.st.s).length);
  await E(()=>openPlayerCard('p1'));await page.waitForTimeout(300);let m=await E(()=>[...document.querySelectorAll('.playerCardEventMetric strong')].map(x=>x.textContent).join());ok('Spielerkarte neue Saison: '+m,m==='0,0,0');
  await E(()=>{closeModal();__fail.seasons=true;});r=await E(()=>__x.stats());ok('Nachladen schlägt fehl: Empfehlung bleibt gesperrt',r.t===null);
  await E(()=>{__fail={};__db.seasons.push({id:'m28',team_id:'t1',club_season_id:'s28',name:'2027/2028',start_date:'2027-07-01',end_date:'2028-06-30',is_active:false});__db.training_behavior_events.push({id:'e2',team_id:'t1',player_id:'p1',season_id:'m28',event_type:'red_card',status:'active',training_date_snapshot:'2027-07-03'});});
  r=await E(()=>__x.stats());ok('Nach erstem Termin: id nachgeladen, nur neue Karten',r.i==='m28'&&r.s.p1.red===1&&r.s.p1.yellow===0&&r.s.p1.suspensions===0);
  await E(async()=>{await selectSuperAdminTeam?.('t1')}).catch(()=>{});
  await E(async()=>{await refreshSelectedAdminTeamSummary({id:'t1',name:'U11 A',club_id:'c1'});});let t=await E(()=>document.getElementById('superAdminTeamDetailMeta').textContent);ok('Mannschaftsübersicht: '+t,t==='Saison 2027/2028');
  await E(async()=>{__cal={...__cal,current_club_season_id:null};await __x.load();await refreshSelectedAdminTeamSummary({id:'t1',name:'U11 A',club_id:'c1'});});r=await E(async()=>({s:__x.season(),h:document.getElementById('headerSub').textContent,t:document.getElementById('superAdminTeamDetailMeta').textContent,st:await __x.stats()}));
  ok('Saisonlücke: keine Saison, '+r.t,r.s===null&&!/Saison/.test(r.h)&&r.t==='Keine laufende Saison'&&r.st.t==='t1');
  await E(async()=>{__cal={club_id:'c1',migrated:false,seasons:[]};await __x.load();await refreshSelectedAdminTeamSummary({id:'t1',name:'U11 A',club_id:'c1'});});r=await E(async()=>({s:__x.season(),t:document.getElementById('superAdminTeamDetailMeta').textContent,st:await __x.stats()}));
  ok('Nicht überführt: wie heute aktive Saison mit Karten',r.s.id==='m27'&&r.t==='Saison 2026/2027'&&r.st.i==='m27'&&r.st.s.p1.yellow===1&&r.st.s.p1.suspensions===1);
  ok('Teil 1 ohne Skriptfehler '+JSON.stringify(errs),!errs.length);await ctx.close();}
 // Teil 2: Abschluss-Dialog in 390/360, hell/dunkel
 await Promise.all([['light',390],['light',360],['dark',390],['dark',360]].map(async([theme,W])=>{
  const {ctx,page,errs}=await open(theme,W);const E=(f,a)=>page.evaluate(f,a),tag=W+'_'+theme,O=(n,c)=>ok(tag+' '+n,c);
  const text=()=>E(()=>document.getElementById('modalContent').innerText.replace(/\s+/g,' '));
  const shot=async(n,sel='.modalbox')=>{const ov=await E(()=>document.documentElement.scrollWidth>innerWidth||[...document.querySelectorAll('.modalbox .rrCard,.modalbox .rrBox,.modalbox button,#e04ClubSeasonsSection button')].some(e=>e.clientWidth&&e.scrollWidth>e.clientWidth+1));O(n+' kein Überlauf',!ov);await page.locator(sel).screenshot({path:`${OUT}/${n}_${tag}.png`});};
  const click=async a=>{await page.click(`[data-cs="${a}"]`);await page.waitForTimeout(250);};
  await E(async([h,p])=>{await __x.load();__rpc.e04_club_season_hints=h;__rpc.e04_close_preview=p;
   const s=document.getElementById('e04ClubSeasonsSection');for(let e=s;e&&e!==document.body;e=e.parentElement)e.classList.remove('hidden');showTab('settings');openMehrPage('club');},[HINT,PREV]);
  await page.waitForTimeout(500);await E(()=>{__x.club();return e04RenderClubSeasons('c1');});await page.waitForTimeout(200);
  let s=await E(()=>document.getElementById('e04ClubSeasonsSection').innerText);O('Bereich: Hinweis, Knopf, Badge',/ist beendet/.test(s)&&/2026\/2027 abschließen/.test(s)&&/beendet\s*(arrow|$)/m.test(s)&&/läuft/.test(s));await shot('1_bereich','#e04ClubSeasonsSection');
  await page.click('[data-e04cs="close"]');await page.waitForTimeout(250);s=await text();
  O('Vorschau: Inhalte und Einzahl/Mehrzahl',/2 offene Sperren verfallen/.test(s)&&/1 vorgemerkter Sperrausgleich wird storniert/.test(s)&&/1 Spieltag steht noch auf „geplant“: 19.06.2027/.test(s)&&/kein Trainer/.test(s)&&/Nichts mehr offen/.test(s));
  O('Vorschau: fremder Text nicht als HTML',s.includes('SV <b>Muster</b>'));O('Knopf ohne Häkchen gesperrt',await E(()=>document.getElementById('e04CsApply').disabled));await shot('2_vorschau');
  await page.click('[data-cs-consent]');O('Knopf mit Häkchen frei',!await E(()=>document.getElementById('e04CsApply').disabled));
  await E(()=>{__rpc.e04_close_club_season=()=>({data:null,error:{code:'EA412',message:'x'}});});await click('closeapply');s=await text();O('EA412: neu laden',/Seit der Vorschau hat sich etwas geändert/.test(s)&&/nichts geändert/.test(s));await shot('3_geaendert');
  await click('closereload');O('Nach neu laden: Häkchen wieder leer',await E(()=>!document.querySelector('[data-cs-consent]').checked&&document.getElementById('e04CsApply').disabled));
  await page.click('[data-cs-consent]');await E(()=>{__rpc.e04_close_club_season=()=>({data:null,error:{code:'EA417',message:'Diese Saison kannst Du frühestens am 01.07.2027 abschließen.'}});});await click('closeapply');s=await text();O('EA417: Servertext',/frühestens am 01.07.2027/.test(s));await click('close');
  await page.click('[data-e04cs="close"]');await page.waitForTimeout(200);await page.click('[data-cs-consent]');await E(()=>{__rpc.e04_close_club_season=()=>({data:null,error:{message:'Failed to fetch'}});});await click('closeapply');s=await text();O('Keine Antwort: nichts behauptet',/Keine Antwort erhalten/.test(s)&&!/nichts geändert/.test(s));await shot('4_keine_antwort');await click('close');
  // über „Saison bearbeiten“ bis zum Ergebnis
  await page.click('[data-e04cs="open"][data-id="s27"]');await page.waitForTimeout(200);O('Bearbeiten: Abschnitt „Saison abschließen“',await page.locator('[data-cs="closeseason"]').count()===1);await shot('5_bearbeiten');await click('closeseason');await page.click('[data-cs-consent]');
  await E(()=>{__calls.length=0;__rpc.e04_close_club_season=()=>new Promise(f=>setTimeout(()=>{__cal.seasons[0].is_closed=true;__rpc.e04_club_season_hints=[];f({data:{club_season_id:'s27',name:'2026/2027',team_seasons:3,expired_suspensions:2,cancelled_early_resets:1},error:null});},150));const b=document.getElementById('e04CsApply');b.click();b.click();});await page.waitForTimeout(400);
  const c=await E(()=>__calls.filter(x=>x[1]==='e04_close_club_season'));O('Doppeltipp: genau ein Aufruf mit Prüfwert',c.length===1&&c[0][2].p_club_season_id==='s27'&&c[0][2].p_fingerprint==='fp1');
  s=await text();O('Ergebnis',/2026\/2027 abgeschlossen/.test(s)&&/3 Mannschaften/.test(s)&&/2 offene Sperren sind verfallen/.test(s)&&/05.07.2027 um 18:40 Uhr\./.test(s));await shot('6_ergebnis');
  await click('close');await page.waitForTimeout(300);s=await E(()=>document.getElementById('e04ClubSeasonsSection').innerText);O('Bereich danach: abgeschlossen, kein Hinweis',/abgeschlossen/.test(s)&&!/ist beendet/.test(s));
  await page.click('[data-e04cs="open"][data-id="s27"]');await page.waitForTimeout(200);s=await text();O('Abgeschlossene Saison nur lesbar',/weiter nachtragen/.test(s)&&await page.locator('.modalbox input').count()===0);await shot('7_abgeschlossen');await click('close').catch(()=>E(()=>closeModal()));await page.waitForTimeout(200);
  await page.click('[data-e04cs="open"][data-id="s28"]');await page.waitForTimeout(200);O('Laufende Saison: kein Abschluss angeboten',await page.locator('[data-cs="closeseason"]').count()===0);
  await E(p=>{closeModal();__rpc.e04_close_preview={...p,can_close:false};e04OpenClubSeasons('close','s27');},PREV);await page.waitForTimeout(250);s=await text();O('Zu früh: Datum, kein Abschlussknopf',/frühestens am 01.07.2027/.test(s)&&await page.locator('#e04CsApply').count()===0);
  O('ohne Skriptfehler '+JSON.stringify(errs),!errs.length);await ctx.close();
 }));
 await b.close();console.log(res.join('\n'));const f=res.filter(x=>x.startsWith('FAIL')).length;console.log(res.length+' Prüfungen, '+f+' FAIL');process.exit(f?1:0);
})();
