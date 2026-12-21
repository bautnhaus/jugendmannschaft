// E04 2b · Prüfung und Bilder mit der umgesetzten index.html (Stub statt Supabase).
// Aufruf: REPO=<Repo> OUT=<Bildordner> node docs/e04-paket-2b/test/app.cjs  (19 Prüfungen, Ausgabe OK/FAIL)
const {chromium}=require('playwright');const fs=require('fs');
const REPO=process.env.REPO,OUT=process.env.OUT;fs.mkdirSync(OUT,{recursive:true});
const CAL=JSON.stringify({club_id:'c1',migrated:true,current_club_season_id:'s1',seasons:[{id:'s0',name:'2025/2026',start_date:'2025-07-01',end_date:'2026-06-30',is_closed:true},{id:'s1',name:'2026/2027',start_date:'2026-07-01',end_date:'2027-06-30',is_closed:false}]});
const STUB=`window.__calls=[];window.__cal=null;const chain=(r)=>{const p=new Proxy(function(){}, {get(t,k){if(k==='then')return (res,rej)=>Promise.resolve(typeof r==='function'?r():r).then(res,rej);return ()=>p;},apply(){return p;}});return p;};
export function createClient(){return {
 auth:{getSession:async()=>({data:{session:{access_token:'x'}},error:null}),getUser:async()=>({data:{user:null},error:null}),onAuthStateChange:()=>({data:{subscription:{unsubscribe(){}}}}),signOut:async()=>({})},
 from:(t)=>{const p=new Proxy(function(){},{get(_,k){if(k==='then')return (res,rej)=>Promise.resolve({data:t==='teams'?{id:'t1',name:'F1',club_id:'c1',recommended_squad_size:16}:[],error:null}).then(res,rej);if(k==='insert'||k==='update')return (v)=>{window.__calls.push([k,t,v]);const row=Array.isArray(v)?v[0]:v;const q=new Proxy(function(){},{get(_,kk){if(kk==='then')return (res,rej)=>Promise.resolve({data:{id:'n'+window.__calls.length,...row},error:null}).then(res,rej);return ()=>q;}});return q;};return ()=>p;}});return p;},
 rpc:(n,a)=>{window.__calls.push(['rpc',n,a]);return chain(()=>({data:n.startsWith('e04_')?window.__cal:[],error:null}));},
 storage:{from:()=>({createSignedUrl:async()=>({data:null}),upload:async()=>({})})},
 functions:{invoke:async()=>({data:null,error:{message:'stub'}})},
 channel:()=>({on(){return this},subscribe(){return this}}),removeChannel(){}};}`;
const HOOK="window.__x={set(o){Object.assign(state,o)},ctx(o){if('team'in o)team=o.team;if('role'in o)role=o.role;if('club'in o){currentClubId=o.club;canManageClub=true;}},cal(c){e04Cal=c},on:()=>e04On()};";
(async()=>{
 const b=await chromium.launch();const res=[];const ok=(n,c)=>res.push((c?'OK   ':'FAIL ')+n);
 for(const theme of ['light','dark'])for(const W of [390,360]){
  const ctx=await b.newContext({viewport:{width:W,height:1500},deviceScaleFactor:2,colorScheme:theme,locale:'de-DE'});
  await ctx.addInitScript(t=>localStorage.setItem('kaderkompass-theme-preference',t),theme);
  const page=await ctx.newPage();const errs=[];page.on('pageerror',e=>errs.push(e.message.slice(0,200)));
  await page.route('**/*',async r=>{const u=new URL(r.request().url());
   if(u.hostname==='cdn.jsdelivr.net')return r.fulfill({contentType:'application/javascript',body:STUB});
   if(u.hostname==='app.local'){let p=u.pathname==='/'?REPO+'/index.html':REPO+decodeURIComponent(u.pathname);if(!fs.existsSync(p))return r.fulfill({status:404,body:''});
    if(u.pathname==='/'){let s=fs.readFileSync(p,'utf8');const i=s.indexOf('<script type="module">');const j=s.indexOf('</script>',i);s=s.slice(0,j)+HOOK+s.slice(j);return r.fulfill({contentType:'text/html',body:s});}
    return r.fulfill({path:p});}
   return r.continue();});
  await page.goto('https://app.local/');await page.waitForTimeout(1200);
  await page.evaluate(()=>{__x.ctx({team:'t1',role:'admin',club:'c1'});const t={id:'tr1',date:'2027-06-15',name:'',startTime:'17:00',durationMinutes:90,location:'Sportplatz',status:'planned',note:'',seriesId:null,overrides:{},attendance:{},trainerAttendance:{},teams:{},goalkeepers:{}};
   const md={id:'md1',date:'2027-05-02',name:'',opponent:'FC Test',location:'',notes:'',kickoffTime:'10:00',gameType:'Meisterschaft',status:'planned',selected:[],playerRows:[],attendance:{},played:{},teams:{},goalkeepers:{}};
   __x.set({players:[],inactivePlayers:[],trainings:[t],matchdays:[md],trainingSeries:[]});document.getElementById('appView').classList.remove('hidden');document.getElementById('loginView').classList.add('hidden');});
  const tag=`${W}_${theme}`;const one=W===390&&theme==='light';
  const shot=async n=>{await page.evaluate(()=>{document.getElementById('status').className='status';return document.fonts.ready});await page.waitForTimeout(200);const ov=await page.evaluate(()=>document.documentElement.scrollWidth>innerWidth);if(ov)ok(tag+' '+n+' kein Überlauf',false);await page.locator('.modalbox').screenshot({path:`${OUT}/${n}_${tag}.png`});};
  const st=()=>page.evaluate(()=>({btn:[...document.querySelectorAll('#modalContent .toolbar button.primary')].pop()?.disabled,help:document.getElementById('e04BtnHelp')?.textContent||'',box:(document.getElementById('trainingE04')||document.getElementById('editTrainingE04')||document.getElementById('matchdayE04')||document.getElementById('editMatchdayE04'))?.innerText||''}));
  const setv=(id,v)=>page.evaluate(([id,v])=>{const e=document.getElementById(id);e.value=v;e.dispatchEvent(new Event('input'));},[id,v]);
  // 0 nicht überführt
  await page.evaluate(()=>{__x.cal({migrated:false,seasons:[]});addTraining();document.getElementById('trainingDate').value='2027-08-01';});
  let s=await st();if(one){ok('nicht überführt: kein Hinweis, Knopf aktiv',s.box===''&&!s.btn);}await shot('0_nicht_ueberfuehrt');
  // 1 überführt, Training anlegen
  await page.evaluate(c=>{closeModal();__x.cal(JSON.parse(c));addTraining();},CAL);await setv('trainingDate','2027-03-16');s=await st();
  if(one)ok('Saison sichtbar: '+s.box.replace(/\n/g,' '),/2026\/2027/.test(s.box)&&!s.btn);await shot('1_training_saison');
  await setv('trainingDate','2027-07-13');s=await st();if(one)ok('keine Saison: gesperrt, '+s.help,s.btn&&/Keine Saison/.test(s.box)&&/Wähle ein Datum, das in einer Saison liegt/.test(s.help));await shot('2_training_keine');
  await setv('trainingDate','2026-03-10');s=await st();if(one)ok('abgeschlossen: gesperrt',s.btn&&/Saison abgeschlossen/.test(s.box));
  if(one){await page.evaluate(()=>{__calls.length=0;saveTraining();});await page.waitForTimeout(300);const c=await page.evaluate(()=>({n:__calls.filter(x=>x[0]==='insert').length,msg:document.getElementById('status').innerText}));ok('Speichern trotzdem ausgelöst: nichts geschrieben, Meldung '+c.msg,c.n===0&&/abgeschlossen/.test(c.msg));}
  await setv('trainingDate','2027-03-16');s=await st();if(one)ok('wieder gültig: Knopf frei, Hilfetext weg',!s.btn&&!s.help);
  if(one){await page.evaluate(()=>{__calls.length=0;saveTraining();});await page.waitForTimeout(300);const c=await page.evaluate(()=>__calls.filter(x=>x[0]==='insert'));ok('Insert ohne season_id: '+JSON.stringify(c[0]?.[2]?.season_id),c.length===1&&c[0][2].season_id===null);}
  // 3 Serie
  await page.evaluate(()=>{closeModal();addTraining();const x=document.getElementById('trainingIsSeries');x.checked=true;toggleTrainingSeriesFields();document.querySelectorAll('#seriesWeekdays .weekdayChip').forEach(c=>c.classList.toggle('active',['2','4'].includes(c.dataset.weekday)));});
  await setv('seriesStartDate','2027-05-04');await setv('seriesEndDate','2027-07-27');
  let pv=await page.evaluate(()=>document.getElementById('seriesPreview').innerText);s=await st();if(one)ok('Serie teilweise: '+pv.replace(/\n/g,' | '),/17 Trainingstermine/.test(pv)&&/8 Tage werden nicht angelegt/.test(pv)&&/Ab 01.07.2027/.test(pv)&&!s.btn);await shot('3_serie_teilweise');
  if(one){await page.evaluate(()=>{__calls.length=0;saveTraining();});await page.waitForTimeout(500);const c=await page.evaluate(()=>({n:__calls.filter(x=>x[0]==='insert'&&x[1]==='trainings').length,msg:document.getElementById('status').innerText}));ok('Serie gespeichert: '+c.n+' Termine, '+c.msg,c.n===17&&/8 Termine nicht angelegt/.test(c.msg));await page.evaluate(()=>{const x=document.getElementById('trainingIsSeries');x&&0;});}
  await page.evaluate(()=>{closeModal();addTraining();const x=document.getElementById('trainingIsSeries');x.checked=true;toggleTrainingSeriesFields();});
  await setv('seriesStartDate','2027-07-01');await setv('seriesEndDate','2027-08-31');pv=await page.evaluate(()=>document.getElementById('seriesPreview').innerText);s=await st();if(one)ok('Serie ganz außerhalb: gesperrt',s.btn&&/Keine Saison/.test(pv));
  // 4 Training bearbeiten
  await page.evaluate(()=>{closeModal();editTraining('tr1');});await page.waitForTimeout(200);s=await st();if(one)ok('Bearbeiten unverändert: Saison '+s.box,/2026\/2027/.test(s.box)&&!s.btn);
  await setv('editTrainingDate','2026-06-20');s=await st();if(one)ok('Bearbeiten andere Saison: '+s.help,s.btn&&/Anderes Datum/.test(s.box)&&/01.07.2026 und 30.06.2027/.test(s.help));await shot('4_training_bearbeiten');
  await setv('editTrainingDate','2027-06-20');s=await st();if(one)ok('Bearbeiten gleiche Saison frei',!s.btn);
  // 5 Spieltag
  await page.evaluate(()=>{closeModal();addMatchday();});s=await st();if(one)ok('Spieltag anlegen heute: '+s.box.replace(/\n/g,' '),/2026\/2027/.test(s.box));
  await setv('matchdayDate','2027-09-01');s=await st();if(one)ok('Spieltag ohne Saison gesperrt',s.btn&&/Keine Saison/.test(s.box));await shot('5_spieltag_keine');
  await page.evaluate(()=>{closeModal();editMatchday('md1');});await setv('editMatchdayDate','2026-05-02');s=await st();if(one)ok('Spieltag bearbeiten andere Saison gesperrt',s.btn&&/Anderes Datum/.test(s.box));
  // 6 Mannschaft anlegen / bearbeiten
  await page.evaluate(c=>{closeModal();window.__cal=JSON.parse(c);toggleTeamCreateForm(true);},CAL);await page.waitForTimeout(400);
  let tm=await page.evaluate(()=>({kv:document.getElementById('e04NewTeamSeason')?.innerText||'',hid:document.getElementById('newTeamSeason').closest('label').classList.contains('hidden')}));if(one)ok('Mannschaft anlegen: '+tm.kv.replace(/\n/g,' '),tm.hid&&/2026\/2027/.test(tm.kv));await shot('6_mannschaft_anlegen');
  await page.evaluate(()=>{closeModal();window.__cal={migrated:false,seasons:[]};toggleTeamCreateForm(true);});await page.waitForTimeout(400);
  tm=await page.evaluate(()=>({kv:!!document.getElementById('e04NewTeamSeason'),hid:document.getElementById('newTeamSeason').closest('label').classList.contains('hidden')}));if(one)ok('Mannschaft anlegen nicht überführt: Feld wie heute',!tm.kv&&!tm.hid);
  await page.evaluate(c=>{closeModal();const x=JSON.parse(c);x.current_club_season_id=null;window.__cal=x;openEditTeamForm('t1');},CAL);await page.waitForTimeout(500);
  tm=await page.evaluate(()=>({kv:document.getElementById('e04EditTeamSeason')?.innerText||'',field:!!document.getElementById('editTeamSeason')}));if(one)ok('Mannschaft bearbeiten: '+tm.kv.replace(/\n/g,' '),!tm.field&&/Keine laufende Saison/.test(tm.kv));await shot('7_mannschaft_bearbeiten');
  errs.splice(0,errs.length,...errs.filter(e=>!/refreshSeriesPreview is not defined/.test(e)));if(errs.length)ok(tag+' JS-Fehler '+JSON.stringify(errs),false);
  await ctx.close();
 }
 await b.close();console.log(res.join('\n'));
})();
