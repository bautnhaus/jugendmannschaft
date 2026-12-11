// Misst vertikale Abstände zwischen den Bausteinen der Hauptseiten.
const {chromium}=require('playwright');const fs=require('fs');const path=require('path');
const root='/home/user/jugendmannschaft';const stub=fs.readFileSync(root+'/docs/design-system/mockup/stub.js','utf8');
const H="window.__tc=openTeamCountChoice;window.__h={openRestoreReview,exportJSON,openBackupVerification,set(o){}};window.__p={st:()=>state,set(o){Object.assign(state,o)},renderAll,showTab:window.showTab,setT(o){if('team'in o)team=o.team;if('role'in o)role=o.role;if('user'in o)currentUser=o.user;if('sa'in o)isSuperAdmin=o.sa;}};";
const file=process.argv[2];const shotDir=process.argv[3];const theme=process.env.T||'light';const outFile=process.argv[3];
(async()=>{const b=await chromium.launch();const c=await b.newContext({colorScheme:process.env.SYS||'light',viewport:{width:360,height:1400},deviceScaleFactor:shotDir?2:1});
await c.addInitScript(t=>localStorage.setItem('kaderkompass-theme-preference',t),theme);
await c.route('**/*',r=>{const u=new URL(r.request().url());if(u.hostname==='cdn.jsdelivr.net')return r.fulfill({body:stub,contentType:'application/javascript'});
 if(u.hostname==='app.local'){const f=u.pathname==='/'?file:path.join(root,u.pathname);if(!fs.existsSync(f))return r.fulfill({status:404,body:''});
  if(u.pathname==='/'){let s=fs.readFileSync(f,'utf8');const i=s.indexOf('<script type="module">');const j=s.indexOf('</script>',i);s=s.slice(0,j)+H+s.slice(j);if(process.env.CSS)s=s.replace('</body>','<style>'+fs.readFileSync(process.env.CSS,'utf8')+'</style></body>');return r.fulfill({body:s,contentType:'text/html'});}
  return r.fulfill({path:f});}return r.continue();});
const p=await c.newPage();const errs=[];p.on('pageerror',e=>errs.push(e.message));await p.goto('https://app.local/');await p.waitForTimeout(600);
await p.evaluate(()=>{const T='a9b20000-0000-4000-8000-0000000000a1';__p.setT({team:T,role:'admin',user:{id:'u'},sa:false});
 const id=n=>'a9b20000-0000-4000-8000-'+String(n).padStart(12,'0');
 const names=[['Lena','Mustermann'],['Mia','Testfall'],['Jonas','Beispiel'],['Ben','Probe'],['Ida','Klein']];
 const players=names.map(([f,l],i)=>({id:id(i+1),team_id:T,name:f+' '+l,first_name:f,last_name:l,birth_year:2014,level:['Profi','Stark','Fortgeschritten','Einsteiger','Stark'][i],active:true,positions:[]}));
 const tr=(n,d,st)=>({id:id(100+n),team_id:T,training_date:d,name:'Training',start_time:'17:30:00',duration_minutes:90,location:'Platz',status:st,responses:{},attendance:{}});
 const md=(n,d,st)=>({id:id(200+n),team_id:T,date:d,match_date:d,kickoff_time:'10:00',opponent:'FC Beispiel',status:st,nominated:[],attendance:{},played:{}});
 __p.set({players,trainings:[tr(1,'2026-12-18','planned'),tr(2,'2026-12-04','done')],matchdays:[md(1,'2026-12-19','planned'),md(2,'2026-12-05','done')]});
 document.getElementById('appView').classList.remove('hidden');document.getElementById('loginView').classList.add('hidden');try{__p.renderAll()}catch(e){console.log('render',e.message)}});

await p.evaluate(()=>document.fonts.ready);await p.waitForTimeout(800);
const V=[['dashboard',"showTab('dashboard')"],['spieler_anw',"showTab('players');setPlayerListMode('attendance')"],['spieler_ereig',"showTab('players');setPlayerListMode('events')"],['spielerkarte',"openPlayerCard(ID(1))"],
['training_liste',"closeModal();showTab('trainings')"],['training_rueck',"showTab('trainings');toggleTrainingOpen(ID(101));setTrainingDetailMode('responses')"],['training_anw',"setTrainingDetailMode('attendance')"],['training_teams',"setTrainingDetailMode('teams')"],['training_ereig',"setTrainingDetailMode('events')"],
['spieltag_liste',"closeTrainingDetail();showTab('matchday')"],['spieltag_kader',"openMatchday(ID(201));setMatchdayTab('squad')"],['spieltag_anw',"setMatchdayTab('attendance')"],['spieltag_teams',"setMatchdayTab('teams')"],['spieltag_einsatz',"setMatchdayTab('played')"],
['mehr',"showTab('settings');openMehrPage('home')"],['mehr_verwaltung',"openMehrPage('management')"],['mehr_daten',"openMehrPage('data')"],['mehr_persoenlich',"openMehrPage('personal')"],['mehr_trainer',"openMehrPage('trainers')"],['mehr_verein',"openMehrPage('club')"],
['dlg_spieler_neu',"addPlayer()"],['dlg_spieler_bearb',"closeModal();editPlayer(ID(1))"],['dlg_training_neu',"closeModal();addTraining()"],['dlg_spieltag_neu',"closeModal();addMatchday()"],['dlg_einladen',"closeModal();openTeamMemberInvite()"],['dlg_profil',"closeModal();openMyProfileEditor()"],['dlg_ereignis',"closeModal();openTrainingBehaviorEvent(ID(101),ID(1))"],['dlg_backup',"closeModal();exportJSON()"],['dlg_pruefen',"closeModal();openBackupVerification()"],['dlg_teams',"closeModal();__tc(Array(12).fill('x'),'matchday')"],['dlg_bestaetigen',"closeModal();deleteTraining(ID(101))"]];
const R={};
for(const [n,code] of V){await p.evaluate(c=>{window.ID=n=>'a9b20000-0000-4000-8000-'+String(n).padStart(12,'0');try{(0,eval)(c)}catch(e){console.log('ERR',e.message)}},code);await p.waitForTimeout(350);
 R[n]=await p.evaluate(()=>{const P=['color','backgroundColor','backgroundImage','borderTopColor','borderRightColor','borderBottomColor','borderLeftColor','borderTopWidth','borderLeftWidth','borderRadius','fontSize','fontWeight','lineHeight','paddingTop','paddingRight','paddingBottom','paddingLeft','marginTop','marginBottom','display','opacity','boxShadow','outlineColor','gap','textDecorationLine','fontVariationSettings','visibility','letterSpacing','textTransform','justifyContent','alignItems','fill','stroke'];
  const out=[];const all=document.querySelectorAll('body *');
  for(const e of all){if(e.tagName==='SCRIPT'||e.tagName==='STYLE')continue;const r=e.getBoundingClientRect();if(!r.width&&!r.height)continue;const s=getComputedStyle(e);if(s.display==='none')continue;
   for(const ps of [null,'::before','::after']){const t=ps?getComputedStyle(e,ps):s;if(ps&&(t.content==='none'||t.content==='normal'))continue;
    const k=(e.id?'#'+e.id:e.tagName.toLowerCase()+'.'+String(e.className&&e.className.baseVal!==undefined?e.className.baseVal:e.className).trim().split(/\s+/).join('.'))+(ps||'')+' «'+(e.childElementCount?'':e.textContent.trim().slice(0,15))+'»';
    out.push([k,Math.round(r.x)+','+Math.round(r.y)+','+Math.round(r.width)+'x'+Math.round(r.height),P.map(x=>t[x]).join('|')]);}}
  return out;});
}
require('fs').writeFileSync(outFile,JSON.stringify(R));
console.log('errs',errs.slice(0,8));await b.close();})();