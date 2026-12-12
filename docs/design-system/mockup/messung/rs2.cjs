// Misst vertikale Abstände zwischen den Bausteinen der Hauptseiten.
const {chromium}=require('playwright');const fs=require('fs');const path=require('path');
const root='/home/user/jugendmannschaft';const stub=fs.readFileSync(root+'/docs/design-system/mockup/stub.js','utf8');
const H="window.__s=o=>{if('pes' in o)playerEventStats=o.pes;if('susp' in o){matchdaySuspensionRows=o.susp;matchdayExceptionRows=o.exc;matchdaySuspensionLoadedFor=o.md;}};window.__tc=openTeamCountChoice;window.__h={openRestoreReview,exportJSON,openBackupVerification,set(o){}};window.__p={st:()=>state,set(o){Object.assign(state,o)},renderAll,showTab:window.showTab,setT(o){if('team'in o)team=o.team;if('role'in o)role=o.role;if('user'in o)currentUser=o.user;if('sa'in o)isSuperAdmin=o.sa;}};";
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
 const players=names.map(([f,l],i)=>({id:id(i+1),team_id:T,name:f+' '+l,first_name:f,last_name:l,birth_year:2014,level:['Profi','Stark','Fortgeschritten','Einsteiger','Stark'][i],active:true,positions:[['Sturm'],['Mittelfeld'],['Abwehr'],['Torwart'],['Sturm']][i]}));
 const tr=(n,d,st)=>({id:id(100+n),team_id:T,training_date:d,name:'Training',start_time:'17:30:00',duration_minutes:90,location:'Platz',status:st,responses:{},attendance:{}});
 const md=(n,d,st)=>({id:id(200+n),team_id:T,date:d,match_date:d,kickoff_time:'10:00',opponent:'FC Beispiel',status:st,nominated:[],attendance:{},played:{}});
 __p.set({players,trainings:[tr(1,'2026-12-18','planned'),tr(2,'2026-12-04','done')],matchdays:[md(1,'2026-12-19','planned'),md(2,'2026-12-05','done')]});
 document.getElementById('appView').classList.remove('hidden');document.getElementById('loginView').classList.add('hidden');try{__p.renderAll()}catch(e){console.log('render',e.message)}});

await p.evaluate(()=>document.fonts.ready);await p.waitForTimeout(800);
await p.evaluate(()=>{const ID=n=>'a9b20000-0000-4000-8000-'+String(n).padStart(12,'0');const st=__p.st();st.trainers=[{user_id:'u2',display_name:'Max Trainer',roles:['trainer']}];
 const t=st.trainings.find(x=>x.id===ID(101));t.note='Hütchen und Leibchen mitbringen';t.teams={1:[ID(1),ID(2)],2:[ID(3),ID(4)]};t.goalkeepers={1:ID(1)};t.attendance={[ID(1)]:true,[ID(2)]:true,[ID(3)]:true,[ID(4)]:true};
 const md=st.matchdays.find(x=>x.id===ID(201));md.notes='Treffpunkt 9 Uhr';md.recommendation=[ID(1),ID(2)];md.selected=[ID(1)];});
const V=[['tr_rueck',"showTab('trainings');toggleTrainingOpen(ID(101));setTrainingDetailMode('responses')"],['tr_notiz',"openTrainingNote(ID(101))"],['tr_ereig',"showTab('trainings');toggleTrainingOpen(ID(101));setTrainingDetailMode('events')"],
['md_kader',"closeTrainingDetail();showTab('matchday');openMatchday(ID(201));setMatchdayTab('squad')"],['md_sperre',"__s({susp:[{player_id:ID(3),intended_matchday_id:ID(201),status:'open'},{player_id:ID(4),intended_matchday_id:ID(201),status:'open'}],exc:[{player_id:ID(4),matchday_id:ID(201),revoked_at:null}],md:ID(201)});setMatchdayTab('squad')"],['md_menu',"toggleMatchdayPlayerOptions({preventDefault(){},stopPropagation(){}},ID(1))"],['md_notiz',"openMatchdayNote()"],
['sp_ereig',"closeModal();showTab('players');__s({pes:{[ID(1)]:{yellow:1,red:0,stars:0,suspensions:1},[ID(2)]:{yellow:4,red:0,stars:1,suspensions:0},[ID(3)]:{yellow:0,red:0,stars:2,suspensions:0}}});setPlayerListMode('events')"],
['sp_anw',"setPlayerListMode('attendance')"],['karte',"openPlayerCard(ID(2))"],['bearb',"closeModal();editPlayer(ID(2))"],['ereig_dlg',"closeModal();openTrainingBehaviorEvent(ID(101),ID(1))"],
['serie',"closeModal();addTraining();const c=document.getElementById('trainingIsSeries');if(c){c.checked=true;toggleTrainingSeriesFields()}"],['dash',"closeModal();showTab('dashboard')"],['mehr',"showTab('settings');openMehrPage('home')"]];
const R={};
for(const [n,code] of V){await p.evaluate(c=>{window.ID=n=>'a9b20000-0000-4000-8000-'+String(n).padStart(12,'0');try{(0,eval)(c)}catch(e){console.log('ERR',e.message)}},code);await p.waitForTimeout(450);if(process.env.SHOT)await p.screenshot({path:'/tmp/claude-0/s/562352272295/scratchpad/rs2/'+process.env.SHOT+'_'+n+'.png',fullPage:true});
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