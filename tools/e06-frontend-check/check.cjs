// E06 Teambildung · Prüfung des Frontends ohne Datenbank (Stub statt Supabase).
// Prüft den echten Ablauf in index.html (Dialog → Teamzahl → Speichern) und die Einteilungsregeln AK-02 bis AK-07.
//   node tools/e06-frontend-check/check.cjs
// Optional: SHOTS=<Ordner> THEME=dark WIDTH=360 legt zusätzlich Bilder von Dialog und Spieltagsteams ab.
const {chromium}=require('playwright');const fs=require('fs');const path=require('path');
const REPO=path.resolve(__dirname,'../..');
const STUB=`const chain=(t,log)=>{const call={table:t,ops:[]};const p=new Proxy(function(){}, {get(_,k){if(k==='then'){(window.__calls=window.__calls||[]).push(call);return (res,rej)=>Promise.resolve({data:(window.__db&&window.__db[t])||[],error:null}).then(res,rej);}return (...a)=>{call.ops.push([k,a]);return p;};}});return p;};
export function createClient(){return {
 auth:{getSession:async()=>({data:{session:{access_token:'x'}},error:null}),getUser:async()=>({data:{user:null},error:null}),onAuthStateChange:()=>({data:{subscription:{unsubscribe(){}}}}),signOut:async()=>({})},
 from:(t)=>chain(t),rpc:(n)=>chain('rpc:'+n),
 storage:{from:()=>({createSignedUrl:async()=>({data:null}),upload:async()=>({})})},
 functions:{invoke:async()=>({data:null,error:{message:'stub'}})},
 channel:()=>({on(){return this},subscribe(){return this}}),removeChannel(){}};}`;
const HOOK="window.__x={st:()=>state,ctx(o){if('team'in o)team=o.team;if('role'in o)role=o.role;if('user'in o)currentUser=o.user;if('tid'in o)trainingOpenId=o.tid;if('mode'in o)trainingDetailMode=o.mode;if('mid'in o){currentMatchdayId=o.mid;matchdaySubTab='teams';matchdaySelection=new Set(state.matchdays.find(x=>x.id===o.mid).selected);}},renderAll,renderMatchday,makeBalancedTeams,makeStrengthTeams,distributeByLevel,teamSizes,playerSortScore};";
let fails=0;const ok=(c,l)=>{console.log((c?'OK   ':'FEHLER ')+l);if(!c)fails++;};
(async()=>{
 const b=await chromium.launch();const theme=process.env.THEME||'light';const ctx=await b.newContext({viewport:{width:Number(process.env.WIDTH||390),height:844},deviceScaleFactor:2,colorScheme:theme});await ctx.addInitScript(t=>localStorage.setItem('kaderkompass-theme-preference',t),theme);const page=await ctx.newPage();const SHOTS=process.env.SHOTS;const errs=[];page.on('pageerror',e=>errs.push(e.message));
 await page.route('**/*',async r=>{const u=new URL(r.request().url());
  if(u.hostname==='cdn.jsdelivr.net')return r.fulfill({contentType:'application/javascript',body:STUB});
  if(u.hostname==='app.local'){let p=u.pathname==='/'?REPO+'/index.html':REPO+decodeURIComponent(u.pathname);if(!fs.existsSync(p))return r.fulfill({status:404,body:''});
   if(u.pathname==='/'){let s=fs.readFileSync(p,'utf8');const i=s.indexOf('<script type="module">');const j=s.indexOf('</script>',i);s=s.slice(0,j)+HOOK+s.slice(j);return r.fulfill({contentType:'text/html',body:s});}
   return r.fulfill({path:p});}
  return r.continue();});
 await page.goto('https://app.local/');await page.waitForTimeout(1200);
 const res=await page.evaluate(()=>{
  const id=n=>'e0600000-0000-4000-8000-'+String(n).padStart(12,'0');const T=id(1000);
  __x.ctx({team:T,role:'admin',user:{id:'u'}});
  const lv=['Herausragend','Profi','Stark','Fortgeschritten','Einsteiger'];
  const players=Array.from({length:17},(_,i)=>({id:id(i+1),team_id:T,name:'S'+i,first_name:'Spieler',last_name:String.fromCharCode(65+i),level:lv[i%5],active:true,positions:[],created_at:'2026-08-01T10:00:00Z'}));
  const st=__x.st();
  // Trainingsbeteiligung: gleiche Level unterscheiden sich nur durch die Teilnahme (AK-05)
  const trainings=Array.from({length:17},(_,k)=>{const at={};players.forEach((p,i)=>{if(k<i)at[p.id]=true;});return {id:id(500+k),date:'2026-11-'+String(k+1).padStart(2,'0'),status:'done',attendance:at,teams:{},goalkeepers:{},overrides:{},trainerAttendance:{}};});
  st.players=players;st.trainings=trainings;
  const out={};
  // AK-02: „Gleich stark“ unverändert (gleiche Funktion wie vorher)
  out.ak02=JSON.stringify(__x.makeBalancedTeams(players,3).map(t=>t.map(p=>p.id)))===JSON.stringify(__x.distributeByLevel(players,3,__x.teamSizes(17,3)).map(t=>t.map(p=>p.id)));
  const check=(teams)=>{for(let a=0;a<teams.length-1;a++){const minA=Math.min(...teams[a].filter(p=>p.level).map(__x.playerSortScore));const maxB=Math.max(...teams[a+1].filter(p=>p.level).map(__x.playerSortScore));if(maxB>minA)return false;}return true;};
  out.ak03=check(__x.makeStrengthTeams(players,2));
  out.ak04=[3,4].every(n=>check(__x.makeStrengthTeams(players,n)));
  // AK-05: gleiches Level → höhere Trainingsbeteiligung im stärkeren Team; E05-Sterne werden nicht gelesen
  const pros=players.filter(p=>p.level==='Profi');const t2=__x.makeStrengthTeams(players,2);const team=p=>t2.findIndex(t=>t.includes(p));
  out.ak05=new Set(pros.map(__x.playerSortScore)).size===pros.length&&pros.every(a=>pros.every(b2=>__x.playerSortScore(a)>__x.playerSortScore(b2)?team(a)<=team(b2):true));
  out.ak06=[2,3,4].every(n=>{const s=__x.makeStrengthTeams(players,n).map(t=>t.length);return Math.max(...s)-Math.min(...s)<=1&&s.reduce((x,y)=>x+y)===17&&JSON.stringify(s)===JSON.stringify(__x.teamSizes(17,n));});
  // AK-07: ohne Level gleichmäßig verteilt
  const withNo=players.map((p,i)=>i<5?{...p,level:null}:p);const t3=__x.makeStrengthTeams(withNo,3);const cnt=t3.map(t=>t.filter(p=>!p.level).length);
  out.ak07=Math.max(...cnt)-Math.min(...cnt)<=1&&cnt.reduce((x,y)=>x+y)===5&&check(t3);
  out.alle=[2,3,4].every(n=>new Set(__x.makeStrengthTeams(withNo,n).flat().map(p=>p.id)).size===17);
  return out;});
 ok(res.ak02,'AK-02 „Gleich stark“ liefert dieselbe Einteilung wie vorher');
 ok(res.ak03,'AK-03 2 Teams: kein Spieler in Team 2 stärker als in Team 1');
 ok(res.ak04,'AK-04 3 und 4 Teams abgestuft');
 ok(res.ak05,'AK-05 gleiches Level: höhere Trainingsbeteiligung im stärkeren Team');
 ok(res.ak06,'AK-06 Teamgrößen wie heute (Unterschied höchstens 1)');
 ok(res.ak07,'AK-07 Spieler ohne Level gleichmäßig verteilt');
 ok(res.alle,'Jeder Spieler genau einmal eingeteilt');

 // Ablauf im Training: Dialog, Vorauswahl, Umschalten, Speichern
 await page.evaluate(()=>{const st=__x.st();const t={id:'e0600000-0000-4000-8000-000000000900',date:'2026-12-18',name:'',status:'planned',note:'',overrides:{},attendance:{},trainerAttendance:{},teams:{},goalkeepers:{},teamMode:'balanced'};st.players.slice(0,12).forEach(p=>t.attendance[p.id]=true);st.trainings.unshift(t);
  st.matchdays=[{id:'e0600000-0000-4000-8000-000000000950',date:'2026-12-20',name:'Turnier',status:'planned',selected:st.players.map(p=>p.id),playerRows:[],attendance:Object.fromEntries(st.players.map(p=>[p.id,true])),played:{},trainerAttendance:{},recommendation:[],teams:{},goalkeepers:{},teamMode:'balanced'}];
  document.getElementById('appView').classList.remove('hidden');document.getElementById('loginView').classList.add('hidden');
  __x.ctx({tid:t.id,mode:'teams'});showTab('trainings');__x.renderAll();window.__calls=[];balanceTrainingTeams();});
 await page.waitForTimeout(200);
 let d=await page.evaluate(()=>({sel:document.querySelector('.teamModeSwitch [aria-checked="true"]')?.textContent,help:document.querySelector('.teamModeHelp')?.textContent}));
 ok(d.sel==='Gleich stark'&&d.help==='Alle Teams sind etwa gleich stark.','AK-01 Training: Dialog mit Auswahl, „Gleich stark“ vorausgewählt');
 await page.click('.teamModeSwitch [data-mode="by_strength"]');
 d=await page.evaluate(()=>({sel:document.querySelector('.teamModeSwitch [aria-checked="true"]')?.textContent,help:document.querySelector('.teamModeHelp')?.textContent}));
 ok(d.sel==='Nach Stärke'&&d.help==='Team 1 ist am stärksten, dann absteigend.','Umschalten auf „Nach Stärke“ ändert Auswahl und Erklärsatz');
 await page.click('.teamCountOption:nth-child(3)');await page.waitForTimeout(400);
 d=await page.evaluate(()=>{const c=(window.__calls||[]).filter(x=>x.table==='team_formation_modes');const up=c.find(x=>x.ops.some(o=>o[0]==='upsert'));const t=__x.st().trainings[0];return {up:up&&up.ops.find(o=>o[0]==='upsert')[1],mode:t.teamMode,teams:Object.keys(t.teams).length,note:document.querySelector('.teamModeNotice')?.textContent||'',tabs:[...document.querySelectorAll('.trainingTeamTab')].map(x=>x.textContent)};});
 ok(d.up&&d.up[0].training_id==='e0600000-0000-4000-8000-000000000900'&&d.up[0].mode==='by_strength'&&d.up[1].onConflict==='training_id','Einteilungsart wird für das Training gespeichert (Upsert)');
 ok(d.mode==='by_strength'&&d.teams===3,'3 Teams gebildet, Einteilungsart lokal übernommen');
 ok(d.note.startsWith('Nach Stärke eingeteilt.')&&JSON.stringify(d.tabs)==='["Team 1","Team 2","Team 3"]','AK-08 Hinweis über den Teams, Teams heißen „Team 1/2/3“');
 // AK-10: von Hand verschieben, Hinweis bleibt, keine Neuoptimierung, Einteilungsart unverändert
 await page.evaluate(async()=>{window.__calls=[];const t=__x.st().trainings[0];await moveTrainingPlayer(t.teams[1][0],1,2);});await page.waitForTimeout(300);
 d=await page.evaluate(()=>({fm:(window.__calls||[]).filter(x=>x.table==='team_formation_modes').length,note:!!document.querySelector('.teamModeNotice'),t1:__x.st().trainings[0].teams[1].length,t2:__x.st().trainings[0].teams[2].length}));
 ok(d.fm===0&&d.note&&d.t1===3&&d.t2===5,'AK-10 Verschieben: Hinweis bleibt, Einteilungsart unangetastet, keine Neuoptimierung');
 // T-13: neu bilden startet wieder mit „Gleich stark“ und überschreibt
 await page.evaluate(()=>{window.__calls=[];balanceTrainingTeams();});await page.waitForTimeout(200);
 ok(await page.evaluate(()=>document.querySelector('.teamModeSwitch [aria-checked="true"]')?.textContent)==='Gleich stark','T-13 „Teams neu bilden“ startet wieder mit „Gleich stark“');
 await page.click('.teamCountOption:nth-child(2)');await page.waitForTimeout(400);
 d=await page.evaluate(()=>({up:(window.__calls||[]).find(x=>x.table==='team_formation_modes')?.ops.find(o=>o[0]==='upsert')?.[1][0].mode,note:!!document.querySelector('.teamModeNotice'),mode:__x.st().trainings[0].teamMode}));
 ok(d.up==='balanced'&&d.mode==='balanced'&&!d.note,'„Gleich stark“ gespeichert, kein Hinweis');
 // T-11: 1 Team nach Stärke → kein Hinweis
 await page.evaluate(()=>balanceTrainingTeams());await page.waitForTimeout(200);await page.click('.teamModeSwitch [data-mode="by_strength"]');await page.click('.teamCountOption:nth-child(1)');await page.waitForTimeout(400);
 ok(await page.evaluate(()=>!document.querySelector('.teamModeNotice')),'T-11 1 Team: kein Hinweis');

 // Spieltag
 await page.evaluate(()=>{showTab('matchday');__x.ctx({mid:'e0600000-0000-4000-8000-000000000950'});__x.renderMatchday();window.__calls=[];balanceTeams();});await page.waitForTimeout(300);
 d=await page.evaluate(()=>({sel:document.querySelector('.teamModeSwitch [aria-checked="true"]')?.textContent,txt:document.querySelector('#modalContent p.muted')?.textContent}));
 if(SHOTS){await page.click('.teamModeSwitch [data-mode="by_strength"]');await page.waitForTimeout(100);await (await page.$('.modalbox')).screenshot({path:SHOTS+'/dialog_'+theme+'.png'});await page.click('.teamModeSwitch [data-mode="balanced"]');}
 ok(d.sel==='Gleich stark'&&/diesen Spieltag/.test(d.txt),'AK-01 Spieltag: Dialog mit Auswahl, „Gleich stark“ vorausgewählt');
 await page.click('.teamModeSwitch [data-mode="by_strength"]');await page.click('.teamCountOption:nth-child(4)');await page.waitForTimeout(400);
 d=await page.evaluate(()=>{const up=(window.__calls||[]).find(x=>x.table==='team_formation_modes')?.ops.find(o=>o[0]==='upsert')?.[1];return {up,note:document.querySelector('#matchday .teamModeNotice')?.textContent||'',teams:Object.keys(__x.st().matchdays[0].teams).length};});
 ok(d.up&&d.up[0].matchday_id==='e0600000-0000-4000-8000-000000000950'&&d.up[0].mode==='by_strength'&&d.up[1].onConflict==='matchday_id'&&d.teams===4&&d.note.startsWith('Nach Stärke eingeteilt.'),'Spieltag: 4 Teams nach Stärke, gespeichert, Hinweis sichtbar');
 // Sonderfall ohne Level
 await page.evaluate(()=>{__x.st().players[0].level=null;__x.st().players[1].level=null;__x.renderMatchday();});
 d=await page.evaluate(()=>[...document.querySelectorAll('#matchday .teamModeNotice')].map(x=>x.textContent));
 if(SHOTS){await page.setViewportSize({width:Number(process.env.WIDTH||390),height:1400});await page.evaluate(()=>document.getElementById('modal').classList.remove('show'));await page.screenshot({path:SHOTS+'/teams_'+theme+'.png'});}
 ok(d.length===2&&d[1].startsWith('2 Spieler ohne Level, bitte prüfen.'),'Sonderfall: gelber Hinweis nennt die Anzahl ohne Level');
 // AK-09 Laden: Einteilungsart aus der Datenbank wird beim Start gelesen (Quelltext-Prüfung)
 const src=fs.readFileSync(REPO+'/index.html','utf8');
 ok(/from\('team_formation_modes'\)\.select\(col\+',mode'\)\.in\(col,ids\)/.test(src)&&/teamMode:formationModes\.get\(t\.id\)\|\|'balanced'/.test(src)&&/teamMode:formationModes\.get\(m\.id\)\|\|'balanced'/.test(src),'AK-09 Einteilungsart wird beim Laden gelesen (fehlt sie, gilt „Gleich stark“)');
 ok(!errs.length,'Keine Skriptfehler'+(errs.length?': '+errs.join(' | '):''));
 await b.close();console.log(fails?`${fails} Prüfung(en) fehlgeschlagen`:'Alle Prüfungen bestanden');process.exit(fails?1:0);
})();
