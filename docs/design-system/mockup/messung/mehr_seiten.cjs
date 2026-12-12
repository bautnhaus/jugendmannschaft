// Misst vertikale Abstände zwischen den Bausteinen der Hauptseiten.
const {chromium}=require('playwright');const fs=require('fs');const path=require('path');
const root='/home/user/jugendmannschaft';const stub=fs.readFileSync('/tmp/claude-0/s/562352272295/scratchpad/cov/stub.js','utf8');
const H="window.__c=o=>{if('club'in o)currentClubId=o.club;if('cm'in o)canManageClub=o.cm;if('com'in o)clubOnlyMode=o.com;if('sa'in o)isSuperAdmin=o.sa;};window.__tc=openTeamCountChoice;window.__h={openRestoreReview,exportJSON,openBackupVerification,set(o){}};window.__p={st:()=>state,set(o){Object.assign(state,o)},renderAll,showTab:window.showTab,setT(o){if('team'in o)team=o.team;if('role'in o)role=o.role;if('user'in o)currentUser=o.user;if('sa'in o)isSuperAdmin=o.sa;}};";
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
const V=[
['m_home',"closeModal();__c({sa:false,com:false,club:'c1',cm:true});document.getElementById('loginView').classList.add('hidden');document.getElementById('appView').classList.remove('hidden');showTab('settings');openMehrPage('home');window.scrollTo(0,0)"],
['m_personal',"closeModal();__c({sa:false,com:false,club:'c1',cm:true});document.getElementById('loginView').classList.add('hidden');document.getElementById('appView').classList.remove('hidden');showTab('settings');openMehrPage('personal');window.scrollTo(0,0)"],
['m_club',"closeModal();__c({sa:false,com:false,club:'c1',cm:true});document.getElementById('loginView').classList.add('hidden');document.getElementById('appView').classList.remove('hidden');showTab('settings');openMehrPage('club');window.scrollTo(0,0)"],
['m_management',"closeModal();__c({sa:false,com:false,club:'c1',cm:true});document.getElementById('loginView').classList.add('hidden');document.getElementById('appView').classList.remove('hidden');showTab('settings');openMehrPage('management');window.scrollTo(0,0)"],
['m_members',"closeModal();__c({sa:false,com:false,club:'c1',cm:true});document.getElementById('loginView').classList.add('hidden');document.getElementById('appView').classList.remove('hidden');showTab('settings');openMehrPage('members');window.scrollTo(0,0)"],
['m_teams',"closeModal();__c({sa:false,com:false,club:'c1',cm:true});document.getElementById('loginView').classList.add('hidden');document.getElementById('appView').classList.remove('hidden');showTab('settings');openMehrPage('teams');window.scrollTo(0,0)"],
['m_squad',"closeModal();__c({sa:false,com:false,club:'c1',cm:true});document.getElementById('loginView').classList.add('hidden');document.getElementById('appView').classList.remove('hidden');showTab('settings');openMehrPage('squad');window.scrollTo(0,0)"],
['m_positions',"closeModal();__c({sa:false,com:false,club:'c1',cm:true});document.getElementById('loginView').classList.add('hidden');document.getElementById('appView').classList.remove('hidden');showTab('settings');openMehrPage('positions');window.scrollTo(0,0)"],
['m_trainers',"closeModal();__c({sa:false,com:false,club:'c1',cm:true});document.getElementById('loginView').classList.add('hidden');document.getElementById('appView').classList.remove('hidden');showTab('settings');openMehrPage('trainers');window.scrollTo(0,0)"],
['m_data',"closeModal();__c({sa:false,com:false,club:'c1',cm:true});document.getElementById('loginView').classList.add('hidden');document.getElementById('appView').classList.remove('hidden');showTab('settings');openMehrPage('data');window.scrollTo(0,0)"]
];
await p.evaluate(()=>{window.U=ids=>ids.forEach(i=>{let e=document.getElementById(i);while(e){e.classList&&e.classList.remove('hidden');e=e.parentElement}});window.H=ids=>ids.forEach(i=>document.getElementById(i)?.classList.add('hidden'));const T=__p.st&&0;window.__db={teams:[{id:'t1',name:'U12 Testteam',club_id:'c1',birth_cohorts:'2014/2015',recommended_squad_size:16,active:true}],clubs:[{id:'c1',name:'Testverein',short_name:'TV',crest_path:'c/x.png',home_venue_name:'Sportplatz',home_venue_city:'Teststadt'}],seasons:[{id:'s1',name:'2026/27',is_active:true}],team_members:[{user_id:'u2',team_id:'t1',role:'trainer'}],profiles:[{id:'u2',display_name:'Max Trainer',avatar_url:'a/x.png'}]};window.__rpc={get_club_members_v3:[{user_id:'u2',display_name:'Max Trainer',email:'max@example.org',avatar_url:'a/x.png',is_club_admin:false,teams:[{team_id:'t1',team_name:'U12 Testteam',roles:['trainer']}]}],get_club_players:[]};__c({club:'c1',cm:true});});const R={};
for(const [n,code] of V){await p.evaluate(c=>{window.ID=n=>'a9b20000-0000-4000-8000-'+String(n).padStart(12,'0');try{(0,eval)(c)}catch(e){console.log('ERR',e.message)}},code);await p.waitForTimeout(350);
 if(process.env.SHOT&&process.env.SHOT.split(',').includes(n))await p.screenshot({path:process.env.SDIR+'/'+n+'.png',fullPage:true});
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