// E04 5b · Prüfung und Bilder mit der umgesetzten index.html (Stub aus 4b mit erfundenen Daten statt Supabase, kein Netz).
// Aufruf: REPO=<Repo> OUT=<Bildordner> node docs/e04-paket-5b/test/app.cjs   (Ausgabe OK/FAIL, Exit 1 bei Fehler)
const {chromium}=require('playwright');const fs=require('fs');const path=require('path');
const REPO=process.env.REPO,OUT=process.env.OUT;fs.mkdirSync(OUT,{recursive:true});
const src=fs.readFileSync(path.join(REPO,'docs/e04-paket-4b/test/app.cjs'),'utf8');
const STUB=src.split('const STUB=`')[1].split('`;\n')[0].replace("invoke:async()=>({data:null,error:{message:'stub'}})","invoke:async(n,o)=>{window.__calls.push(['fn',n,o.body]);return window.__photo||{data:{moved:[],failed:[]},error:null};}");
const HOOK=`;window.__x={load:async()=>{currentUser={id:'u1',email:'test@example.invalid'};await loadApp();},club(){currentClubId='c1';canManageClub=true;},team(t){team=t;},plan:()=>e04LoadTeamPlan(),deact:t=>{window.selectedAdminTeam=t;currentClubId='c1';canManageClub=true;return removeSelectedAdminTeam();}};`;
// Kleiner Nachbau des Servers: genug, um Bedienung und Aufrufe zu prüfen. Die Regeln selbst prüft docs/e04-paket-5a/test.
const SERVER=`(()=>{
 const T={t1:'U11 A',t2:'U11 B',t3:'U12 A',t4:'U12 B mit einem ziemlich langen Mannschaftsnamen'};
 const P=[['p1','Ben Klein','t1'],['p2','Lena Beispiel','t1'],['p3','Tim <b>Muster</b>','t1'],['p4','Ole Test','t2'],['p5','Ida Probe','t2'],['p6','Mia Ruhe','t2']].map(([player_id,player_name,team_id])=>({player_id,player_name,team_id,team_name:T[team_id],active:true}));
 const S=window.__srv={P,plan:{},code:{},started:false,can:true,prev:null,set:[]};
 __db.teams=Object.entries(T).map(([id,name])=>({id,name,club_id:'c1',active:true,recommended_squad_size:16}));
 const row=id=>{const p=P.find(x=>x.player_id===id),c=S.code[id]||null,m=c==='moved';return {player_id:id,player_name:p.player_name,from_team_id:p.team_id,from_team_name:p.team_name,to_team_id:S.plan[id],to_team_name:T[S.plan[id]],current_player_id:m?'n'+id:null,current_team_id:m?'t1':null,current_team_name:m?'U11 A':null,code:c};};
 const rows=()=>Object.keys(S.plan).map(row);
 Object.assign(__rpc,{get_club_players:()=>({data:P,error:null}),
  e04_plan_get:a=>({data:{club_season_id:a.p_club_season_id,name:'2027/2028',start_date:'2027-07-01',end_date:'2028-06-30',can_plan:S.can,started:S.started,entries:a.p_club_season_id==='s28'?rows():[]},error:null}),
  e04_plan_set:a=>{if(S.fail)return {data:null,error:S.fail};a.p_player_ids.forEach(i=>{if(i[0]==='n'){i=i.slice(1);delete S.code[i];}S.plan[i]=a.p_to_team_id;if(S.code[i]==='target_inactive')delete S.code[i];});return {data:a.p_player_ids.length,error:null};},
  e04_plan_remove:a=>{a.p_player_ids.forEach(i=>{delete S.plan[i];delete S.code[i];});return {data:1,error:null};},
  e04_plan_preview:()=>{const r=rows(),ok=r.filter(x=>!x.code),t=[...new Set(ok.map(x=>x.to_team_id))];return {data:{club_season_id:'s28',name:'2027/2028',earliest_date:'2027-07-01',count:r.length,fingerprint:'fp5',previous_season_open:S.prev,can_execute:S.started&&!!r.length&&!r.some(x=>x.code),blocked:r.filter(x=>x.code),
    targets:t.map(id=>({team_id:id,team_name:T[id],players:ok.filter(x=>x.to_team_id===id).map(x=>({...x,kind:x.player_id==='p5'?'return':'new',open_suspension:x.player_id==='p3',training_responses_to_no:x.player_id==='p1'?2:x.player_id==='p2'?3:0,matchday_responses_to_no:0,nominations_removed:x.player_id==='p2'?1:0,training_assignments_removed:0,reminders_ended:0,positions_dropped:0,errors:[]}))}))},error:null};}});
 window.__exec=()=>{const r=rows(),m={};r.forEach(x=>{const k=x.from_team_id+x.to_team_id;m[k]=m[k]||{from_team_id:x.from_team_id,from_team_name:x.from_team_name,to_team_id:x.to_team_id,to_team_name:x.to_team_name,count:0};m[k].count++;});S.plan={};__rpc.e04_club_season_hints=[];return {data:{batch_id:'b1',transferred_at:'2027-07-05T16:40:00Z',name:'2027/2028',count:r.length,moves:Object.values(m),players:[]},error:null};};
})()`;
(async()=>{
 const b=await chromium.launch();const res=[];const ok=(n,c)=>res.push((c?'OK   ':'FAIL ')+n);
 await Promise.all([['light',390],['light',360],['dark',390],['dark',360]].map(async([theme,W])=>{
  const ctx=await b.newContext({viewport:{width:W,height:2000},deviceScaleFactor:2,colorScheme:theme,locale:'de-DE',timezoneId:'Europe/Berlin'});
  await ctx.addInitScript(t=>localStorage.setItem('kaderkompass-theme-preference',t),theme);
  const page=await ctx.newPage();page.setDefaultTimeout(5000);await page.clock.setFixedTime(new Date('2027-04-12T10:00:00Z'));
  const errs=[];page.on('pageerror',e=>errs.push(e.message.slice(0,200)));
  await page.route('**/*',r=>{const u=new URL(r.request().url());if(u.pathname.endsWith('/supabase.js'))return r.fulfill({contentType:'application/javascript',body:STUB});
   if(u.hostname!=='app.local')return r.abort();const p=u.pathname==='/'?REPO+'/index.html':REPO+decodeURIComponent(u.pathname);if(!fs.existsSync(p)||fs.statSync(p).isDirectory())return r.fulfill({status:404,body:''});
   if(u.pathname==='/'){let s=fs.readFileSync(p,'utf8');const i=s.indexOf('<script type="module">'),j=s.indexOf('</script>',i);return r.fulfill({contentType:'text/html',body:s.slice(0,j)+HOOK+s.slice(j)});}
   return r.fulfill({path:p});});
  await page.goto('https://app.local/');await page.waitForFunction(()=>window.__x);await page.waitForTimeout(400);
  const E=(f,a)=>page.evaluate(f,a),tag=W+'_'+theme,O=(n,c)=>ok(tag+' '+n,c),wait=(n=200)=>page.waitForTimeout(n);
  const text=(s='#modalContent')=>E(s=>document.querySelector(s).innerText.replace(/\s+/g,' '),s);
  const shot=async(n,sel='.modalbox')=>{const ov=await E(s=>document.documentElement.scrollWidth>innerWidth||[...document.querySelectorAll(s+' :is(.rrCard,.rrBox,.rrRow,button,select,.trainingStatus)')].some(e=>e.clientWidth&&e.scrollWidth>e.clientWidth+1),sel);O(n+' kein Überlauf',!ov);await page.locator(sel).first().screenshot({path:`${OUT}/${n}_${tag}.png`});};
  const click=async a=>{await page.click(`[data-sp="${a}"]`);await wait();};
  const calls=n=>E(n=>__calls.filter(x=>x[1]===n).map(x=>x[2]),n);
  const section=async()=>{await E(()=>{const s=document.getElementById('e04ClubSeasonsSection');showTab('settings');openMehrPage('club');for(let e=s;e&&e!==document.body;e=e.parentElement)e.classList.remove('hidden');__x.club();return e04RenderClubSeasons('c1');});await wait(120);return E(()=>document.getElementById('e04ClubSeasonsSection').innerText);};
  await E(SERVER);await E(async()=>{__cal.current_club_season_id='s27';await __x.load();});await wait(400);
  // Frühjahr: planen
  let s=await section();O('Bereich: Planen für die nächste Saison',/Wechsel für 2027\/2028 planen/.test(s)&&!/stehen aus/.test(s));await shot('1_bereich','#e04ClubSeasonsSection');
  await page.click('[data-e04cs="plan"]');await wait();s=await text();O('Leer: Hinweis Umbenennen',/Noch nichts geplant/.test(s)&&/benenne sie nach dem Saisonabschluss um/.test(s)&&!/Vorschau anzeigen/.test(s));await shot('2_leer');
  await click('add');await page.selectOption('[data-sp-source]','t1');await wait(80);O('Weiter gesperrt ohne Auswahl',await E(()=>document.querySelector('[data-sp="target"]').disabled));
  await page.click('[data-sp-all]');s=await text();O('Alle auswählen: 3',/3 ausgewählt/.test(s)&&s.includes('Tim <b>Muster</b>'));await shot('3_auswahl');
  await click('target');s=await text();O('Ziel: ohne Ausgangsmannschaft, Hinweis Umbenennen',/auch wenn sie später umbenannt wird/.test(s)&&!await page.locator('[data-sp-target] option[value="t1"]').count()&&await E(()=>document.querySelector('[data-sp="save"]').disabled));
  await page.selectOption('[data-sp-target]','t3');await wait(80);await shot('4_ziel');
  await E(()=>{__srv.fail={code:'EA420',message:'Mindestens ein Spieler ist nicht mehr im Kader. Bitte lade die Planung neu.'};});await click('save');s=await text();O('Serverfehler beim Speichern sichtbar',/Mindestens ein Spieler/.test(s)&&!await E(()=>document.querySelector('[data-sp="save"]').disabled));
  await E(()=>{delete __srv.fail;__calls.length=0;});await E(()=>{const b=document.querySelector('[data-sp="save"]');b.click();b.click();});await wait();let c=await calls('e04_plan_set');
  O('Speichern: genau ein Aufruf',c.length===1&&c[0].p_player_ids.length===3&&c[0].p_to_team_id==='t3'&&c[0].p_club_season_id==='s28');s=await text();O('Übersicht je Zielmannschaft, noch keine Vorschau',/Neu in U12 A \(3\)/.test(s)&&/Nur geplant/.test(s)&&!/Vorschau anzeigen/.test(s));
  await click('add');await page.selectOption('[data-sp-source]','t1');await wait(80);s=await text();O('Schon geplant ist markiert, kein „Alle“',/schon geplant: U12 A/.test(s)&&!await page.locator('[data-sp-all]').count());
  await page.click('[data-sp-player="p1"]');await click('target');s=await text();O('Ersetzen wird angekündigt',/Planung wird ersetzt/.test(s));await click('select');await click('plan');
  await E(()=>{Object.assign(__srv.plan,{p4:'t3',p5:'t4',p6:'t4'});});await page.click('.dlgClose');await wait();await page.click('[data-e04cs="plan"]');await wait();await shot('5_uebersicht');
  await page.click('[data-id="p4"][data-sp="edit"]');await wait(80);O('Ändern: Speichern erst nach Änderung',await E(()=>document.querySelector('[data-sp="retarget"]').disabled));await shot('6_aendern');
  await page.selectOption('[data-sp-retarget]','t4');await wait(80);await click('retarget');s=await text();O('Umgeplant',/langen Mannschaftsnamen \(3\)/.test(s));
  // nicht möglich
  await E(()=>{__srv.plan.p4='t3';__srv.code={p5:'moved',p6:'player_inactive',p4:'target_inactive',p3:'already_in_target',p2:'suspension_matchday_not_processed'};__srv.started=true;});await page.click('.dlgClose');await wait();await page.click('[data-e04cs="plan"]');await wait();
  s=await text();O('Nicht möglich: oben mit Grund, Vorschau gesperrt',/5 Wechsel sind so nicht möglich/.test(s)&&/inzwischen in U11 A/.test(s)&&/nicht mehr im Kader von U11 B/.test(s)&&await E(()=>document.querySelector('[data-sp="preview"]').disabled));await shot('7_nicht_moeglich');
  for(const [i,re] of [['p6',/nimm den Spieler zuerst/],['p4',/ist nicht mehr aktiv/],['p3',/ist schon in U12 A/],['p2',/Sperre ist noch offen/]]){await page.click(`[data-id="${i}"][data-sp="edit"]`);await wait(60);s=await text();O('Klären '+i,re.test(s)&&await page.locator('[data-sp="remove"]').count()===1);await click('plan');}
  await page.click('[data-id="p5"][data-sp="edit"]');await wait(60);await shot('8_klaeren');await E(()=>{__calls.length=0;});await click('adopt');c=await calls('e04_plan_set');O('Planung übernehmen: neuer Eintrag',c.length===1&&c[0].p_player_ids[0]==='np5'&&c[0].p_to_team_id==='t4');
  await click('removebad');await page.click('#confirmLayer button.danger');await wait();c=await calls('e04_plan_remove');O('Alle nicht möglichen entfernen',c.length===1&&c[0].p_player_ids.length===4);await page.click('.dlgClose');await wait();
  // ab 01.07.: ausführen
  await page.clock.setFixedTime(new Date('2027-07-05T16:40:00Z'));
  await E(()=>{__cal.current_club_season_id='s28';__srv.code={};__srv.plan={p1:'t3',p2:'t3',p3:'t3',p4:'t3',p5:'t4',p6:'t4'};__srv.prev={club_season_id:'s27',name:'2026/2027',end_date:'2027-06-30'};
   __rpc.e04_club_season_hints=[{code:'planned_transfers_due',club_season_id:'s28',season_name:'2027/2028',count:6,blocked:0},{code:'closure_due',club_season_id:'s27',season_name:'2026/2027'}];});
  s=await section();O('Bereich: Abschluss vor Wechsel-Hinweis',s.indexOf('ist beendet')>=0&&s.indexOf('ist beendet')<s.indexOf('6 geplante Wechsel stehen aus')&&!/2027\/2028 planen/.test(s));await shot('9_faellig','#e04ClubSeasonsSection');
  await page.click('[data-e04cs="plan"]');await wait();await click('preview');s=await text();
  O('Vorschau: Folgen, Empfehlung, Rückkehr',/6 Spieler wechseln/.test(s)&&/5 Zusagen werden zu Absagen/.test(s)&&/1 Nominierung wird entfernt/.test(s)&&/zuerst die Saison 2026\/2027 ab/.test(s)&&/Rückkehr/.test(s)&&/offene Sperre bleibt in U11 A/.test(s));
  O('Häkchen nötig',await E(()=>document.querySelector('[data-sp="apply"]').disabled));await shot('10_vorschau');
  const run=async v=>{if(!await E(()=>document.querySelector('[data-sp-consent]').checked)){await page.click('[data-sp-consent]');}await E(v=>{__rpc.e04_plan_execute=()=>({data:null,error:v});},v);await click('apply');return text();};
  s=await run({code:'EA412',message:'x'});O('EA412: neu laden',/hat sich etwas geändert/.test(s)&&/kein Spieler gewechselt/.test(s));await shot('11_geaendert');await click('preview');O('Danach Häkchen wieder leer',!await E(()=>document.querySelector('[data-sp-consent]').checked));
  s=await run({message:'Failed to fetch'});O('Keine Antwort: nichts behauptet',/Keine Antwort erhalten/.test(s)&&!/kein Spieler gewechselt/.test(s));await click('reload');await click('preview');
  s=await run({code:'42501',message:'x'});O('Ohne Recht',/fehlt Dir die Berechtigung/.test(s));await click('reload');await click('preview');
  await page.click('[data-sp-consent]');await E(()=>{__calls.length=0;__photo={data:{failed:['x']},error:null};__rpc.e04_plan_execute=()=>new Promise(f=>setTimeout(()=>f(__exec()),120));const b=document.querySelector('[data-sp="apply"]');b.click();b.click();});await wait(450);
  c=await calls('e04_plan_execute');const f=await calls('e24-move-player-photo');O('Doppeltipp: ein Aufruf mit Prüfwert, Fotos einmal',c.length===1&&c[0].p_fingerprint==='fp5'&&f.length===1&&f[0].batch_id==='b1');
  s=await text();O('Ergebnis mit Foto-Hinweis',/6 Spieler gewechselt/.test(s)&&/3 aus U11 A · 1 aus U11 B/.test(s)&&/Nicht alle Fotos/.test(s)&&/05.07.2027 um 18:40/.test(s));await shot('12_ergebnis_foto');
  await E(()=>{__photo=null;});await click('photos');s=await text();O('Fotos erneut: Hinweis weg',!/Nicht alle Fotos/.test(s));await shot('13_ergebnis');await click('close');await wait(500);
  O('Bereich danach ohne Hinweis',!/stehen aus|steht aus/.test(await E(()=>document.getElementById('e04ClubSeasonsSection').innerText)));
  // Saison bearbeiten (laufende Saison) → Planen
  await section();await page.click('[data-e04cs="open"][data-id="s28"]');await wait(100);await page.click('[data-cs="plan"]');await wait();O('Aus „Saison bearbeiten“ in die Planung',/Noch nichts geplant/.test(await text()));await page.click('.dlgClose');await wait(100);
  await page.click('[data-e04cs="open"][data-id="s27"]');await wait(100);O('Beendete Saison: kein Planen',await page.locator('[data-cs="plan"]').count()===0);await E(()=>closeModal());
  // Abschluss-Vorschau
  await E(()=>{__rpc.e04_close_preview={name:'2026/2027',start_date:'2026-07-01',end_date:'2027-06-30',can_close:true,fingerprint:'f',teams:[{team_id:'t1',team_name:'U11 A',season_id:'x',expiring_suspensions:1},{team_id:'t2',team_name:'U11 B',season_id:'y'}],planned_transfers:[{team_id:'t1',count:3},{team_id:'t2',count:1}],expiring_plan_entries:0};e04OpenClubSeasons('close','s27');});await wait();
  s=await text();O('Abschluss nennt geplante Wechsel',/3 geplante Wechsel zur neuen Saison stehen noch aus/.test(s)&&/1 geplanter Wechsel zur neuen Saison steht noch aus/.test(s)&&/bleiben erhalten/.test(s)&&!/entfall|Nichts mehr offen/.test(s));await shot('14_abschluss');
  await E(()=>{closeModal();Object.assign(__rpc.e04_close_preview,{planned_transfers:[],expiring_plan_entries:2});e04OpenClubSeasons('close','s27');});await wait();s=await text();O('Abschluss: eigene Planung entfällt',/2 geplante Wechsel entfallen/.test(s)&&/Nichts mehr offen/.test(s));
  await E(()=>{closeModal();__rpc.e04_close_preview={name:'2026/2027',can_close:true,fingerprint:'f',teams:[{team_id:'t1',team_name:'U11 A',season_id:'x'}]};e04OpenClubSeasons('close','s27');});await wait();O('Abschluss ohne 5a-Felder wie bisher',/Nichts mehr offen/.test(await text()));await E(()=>closeModal());
  // Deaktivieren
  await E(()=>{__calls.length=0;__srv.plan={p1:'t2'};__x.deact({id:'t2',name:'U11 B'});});await wait(300);s=await text();O('Deaktivieren gesperrt: Spieler und Planung',/U11 B hat noch aktive Spieler/.test(s)&&/Aktive Spieler \(3\)/.test(s)&&/Ben Klein, Saison 2027\/2028/.test(s)&&!(await calls('remove_team')).length);await shot('15_deaktivieren');await E(()=>closeModal());
  await E(()=>{__srv.plan={p1:'t3'};__x.deact({id:'t3',name:'U12 A'});});await wait(300);s=await text('#confirmLayer');O('Leere Mannschaft: Rückfrage nennt Planung',/1 geplanter Wechsel in diese Mannschaft ist dann nicht mehr möglich/.test(s));await page.click('#confirmLayer button.danger');await wait(200);O('Danach remove_team',(await calls('remove_team')).length===1);
  // Trainer
  const card=async v=>{await E(async v=>{__rpc.e04_plan_team=v;showTab('players');__x.team('t1');await __x.plan();},v);await wait(80);return page.locator('#e04TeamPlan:not(.hidden) details').count();};
  O('Mannschaft ohne Planung: keine Karte',await card([])===0);
  O('Mannschaft mit Planung: Karte',await card([{name:'2027/2028',start_date:'2027-07-01',leaving:[{player_name:'Ben <i>Klein</i>',team_name:'U12 A'},{player_name:'Lena Beispiel',team_name:'U12 A'}],joining:[{player_name:'Nele West',team_name:'U10 A'}]}])===1);
  await page.clock.setFixedTime(new Date('2027-04-12T10:00:00Z'));await E(()=>__x.plan());s=await text('#e04TeamPlan');O('Karte zugeklappt mit Anzahl',/2 gehen · 1 kommt/.test(s)&&/vorläufig/.test(s));await shot('16_mannschaft_zu','#players');
  await page.click('#e04TeamPlan summary');s=await text('#e04TeamPlan');O('Pfeil gedreht',await E(()=>getComputedStyle(document.querySelector('#e04TeamPlan summary > :last-child')).transform)!=='none');O('Karte offen, fremder Text nicht als HTML',s.includes('Ben <i>Klein</i>')&&/kommt aus U10 A/.test(s)&&/ab 01.07.2027/.test(s)&&/Bitte behandle diese Planung vertraulich\./.test(s));await shot('17_mannschaft_offen','#players');
  await E(async()=>{__rpc.e04_plan_team=()=>({data:null,error:{code:'42501',message:'x'}});await __x.plan();});O('Ohne Recht verborgen',await page.locator('#e04TeamPlan.hidden').count()===1);
  O('ohne Skriptfehler '+JSON.stringify(errs),!errs.length);await ctx.close();
 }));
 await b.close();console.log(res.join('\n'));const f=res.filter(x=>x.startsWith('FAIL')).length;console.log(res.length+' Prüfungen, '+f+' FAIL');process.exit(f?1:0);
})();
