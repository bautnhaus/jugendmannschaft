// E06 Teambildung „Gleich stark“ / „Nach Stärke“ · Wireframe-Bilder (Vorher/Nachher, 390px, Hell und Dunkel).
// Lädt das echte index.html mit einem Stub statt Supabase. Der Vorschlag nutzt nur vorhandene Bausteine:
// Segmented Control (E-03, .trainingSegmented), Hinweis (E-12, .notice neutral/warning), Teamzahl-Auswahl.
// Keine Netzwerk- oder Datenbankzugriffe außer auf die Icon-Schrift.
//   OUT=<Ordner> node docs/design-system/mockup/E06_teambildung_mockup.cjs
const {chromium}=require('playwright');const fs=require('fs');const path=require('path');
const REPO=path.resolve(__dirname,'../../..');const OUT=process.env.OUT||'/tmp/e06-teambildung';fs.mkdirSync(OUT,{recursive:true});
const STUB=`const chain=(r)=>{const p=new Proxy(function(){}, {get(t,k){if(k==='then')return (res,rej)=>Promise.resolve(typeof r==='function'?r():r).then(res,rej);return ()=>p;},apply(){return p;}});return p;};
export function createClient(){return {
 auth:{getSession:async()=>({data:{session:{access_token:'x'}},error:null}),getUser:async()=>({data:{user:null},error:null}),onAuthStateChange:()=>({data:{subscription:{unsubscribe(){}}}}),signOut:async()=>({})},
 from:(t)=>chain(()=>({data:[],error:null})),rpc:(n)=>chain(()=>({data:[],error:null})),
 storage:{from:()=>({createSignedUrl:async()=>({data:null}),upload:async()=>({})})},
 functions:{invoke:async()=>({data:null,error:{message:'stub'}})},
 channel:()=>({on(){return this},subscribe(){return this}}),removeChannel(){}};}`;
// Zugriff auf interne Variablen und Funktionen der App (nur im Bild-Werkzeug).
const HOOK="window.__x={st:()=>state,set(o){Object.assign(state,o)},ctx(o){if('team'in o)team=o.team;if('role'in o)role=o.role;if('user'in o)currentUser=o.user;if('tid'in o)trainingOpenId=o.tid;if('mode'in o)trainingDetailMode=o.mode;if('tab'in o)trainingTeamTab=o.tab;},renderAll,openTeamCountChoice,makeBalancedTeams,playerSortScore,teamSizes,sortTeamsForDisplay,displayName};";

// Vorschlag für den Dialog: Auswahl über den Teamzahlen (Segmented Control E-03).
const MODE=(sel)=>'<div class="teamModeField"><div class="teamModeLabel" id="teamModeLabel">Einteilung</div>'+
 '<div class="trainingSegmented teamModeSwitch" role="radiogroup" aria-labelledby="teamModeLabel">'+
 '<button type="button" role="radio" aria-checked="'+(sel==='balanced')+'" class="'+(sel==='balanced'?'active':'')+'">Gleich stark</button>'+
 '<button type="button" role="radio" aria-checked="'+(sel==='strength')+'" class="'+(sel==='strength'?'active':'')+'">Nach Stärke</button></div>'+
 '<p class="muted small teamModeHelp">'+(sel==='balanced'?'Alle Teams sind etwa gleich stark.':'Team 1 ist am stärksten, dann absteigend.')+'</p></div>';
// Mockup-CSS nur für Abstände des neuen Feldes, ausschließlich Tokens.
const CSS='.teamModeField{margin:var(--space-5) 0 0}.teamModeLabel{font-size:var(--fs-body-s);font-weight:var(--fw-semibold);margin:0 0 var(--space-2)}.teamModeSwitch{display:grid;grid-template-columns:1fr 1fr}.teamModeHelp{margin:var(--space-2) 0 0}.teamModeNotice{margin:var(--space-5) 0 0}';
const NOTE_STRENGTH='<div class="notice neutral small teamModeNotice"><b>Nach Stärke eingeteilt.</b> Team 1 ist am stärksten, dann absteigend.</div>';
const NOTE_NOLEVEL='<div class="notice warning small teamModeNotice"><b>1 Spieler ohne Level, bitte prüfen.</b> Spieler ohne Level werden reihum auf die Teams verteilt.</div>';

(async()=>{
 const b=await chromium.launch();
 for(const theme of ['light','dark']){
  const ctx=await b.newContext({viewport:{width:390,height:844},deviceScaleFactor:2,colorScheme:theme});
  await ctx.addInitScript(t=>localStorage.setItem('kaderkompass-theme-preference',t),theme);
  const page=await ctx.newPage();const errs=[];page.on('pageerror',e=>errs.push(e.message.slice(0,160)));
  await page.route('**/*',async r=>{const u=new URL(r.request().url());
   if(u.hostname==='cdn.jsdelivr.net')return r.fulfill({contentType:'application/javascript',body:STUB});
   if(u.hostname==='app.local'){let p=u.pathname==='/'?REPO+'/index.html':REPO+decodeURIComponent(u.pathname);if(!fs.existsSync(p))return r.fulfill({status:404,body:''});
    if(u.pathname==='/'){let s=fs.readFileSync(p,'utf8');const i=s.indexOf('<script type="module">');const j=s.indexOf('</script>',i);s=s.slice(0,j)+HOOK+s.slice(j);return r.fulfill({contentType:'text/html',body:s});}
    return r.fulfill({path:p});}
   return r.continue();});
  await page.goto('https://app.local/');await page.waitForTimeout(1200);
  await page.addStyleTag({content:CSS});
  await page.evaluate(()=>{
   const T='e0600000-0000-4000-8000-0000000000a1';const id=n=>'e0600000-0000-4000-8000-'+String(n).padStart(12,'0');
   __x.ctx({team:T,role:'admin',user:{id:'u'}});
   const L=['Profi','Profi','Stark','Stark','Stark','Fortgeschritten','Fortgeschritten','Fortgeschritten','Fortgeschritten','Einsteiger','Einsteiger','Einsteiger'];
   const N=[['Anna','Ball'],['Ben','Tor'],['Cem','Lauf'],['Dana','Pass'],['Emil','Schuss'],['Finn','Flanke'],['Greta','Kopf'],['Hugo','Ecke'],['Ida','Wand'],['Jan','Dribbel'],['Kira','Fuß'],['Leo','Netz']];
   const players=N.map(([f,l],i)=>({id:id(i+1),team_id:T,name:f+' '+l,first_name:f,last_name:l,birth_year:2019,level:L[i],preferred_foot:'rechts',active:true,positions:[],created_at:'2026-08-01T10:00:00Z'}));
   const att={};players.forEach(p=>att[p.id]=true);
   const t={id:id(900),date:'2026-12-18',name:'',startTime:'17:00',durationMinutes:90,location:'Sportplatz',status:'planned',note:'',seriesId:null,overrides:{},attendance:att,trainerAttendance:{},teams:{},goalkeepers:{}};
   __x.set({players,inactivePlayers:[],trainings:[t],matchdays:[]});
   window.__t=t;
   window.__byStrength=(sel,count)=>{const sizes=__x.teamSizes(sel.length,count);const teams=sizes.map(()=>[]);
     const known=sel.filter(p=>p.level).sort((a,b)=>(__x.playerSortScore(b)-__x.playerSortScore(a))||__x.displayName(a).localeCompare(__x.displayName(b),'de'));
     sel.filter(p=>!p.level).forEach((p,i)=>teams[i%count].push(p));
     let k=0;for(let i=0;i<count;i++)while(teams[i].length<sizes[i]&&k<known.length)teams[i].push(known[k++]);return teams;};
   window.__setTeams=teams=>{teams=__x.sortTeamsForDisplay(teams);t.teams={};teams.forEach((g,i)=>t.teams[i+1]=g.map(p=>p.id));};
   document.getElementById('appView').classList.remove('hidden');document.getElementById('loginView').classList.add('hidden');
  });
  await page.evaluate(()=>document.fonts.ready);
  const shotModal=async name=>{await page.waitForTimeout(250);
   const h=await page.evaluate(()=>{const m=document.querySelector('.modalbox');m.style.maxHeight='none';m.style.height='auto';const c=document.getElementById('modalContent');c.style.maxHeight='none';c.style.overflow='visible';return m.scrollHeight;});
   await page.setViewportSize({width:390,height:Math.max(844,h+80)});await page.waitForTimeout(150);await (await page.$('.modalbox')).screenshot({path:`${OUT}/${name}_${theme}.png`});await page.setViewportSize({width:390,height:844});};
  const shotTeams=async name=>{await page.setViewportSize({width:390,height:1400});await page.waitForTimeout(200);
   const box=await page.evaluate(()=>{const a=document.querySelector('.trainingDetailTabs').getBoundingClientRect();const z=document.querySelector('.trainingTeamPanel').getBoundingClientRect();return {x:0,y:Math.max(0,a.top-8+window.scrollY),width:390,height:Math.min(z.bottom,a.top+620)-a.top+16};});
   await page.screenshot({path:`${OUT}/${name}_${theme}.png`,clip:box,fullPage:true});await page.setViewportSize({width:390,height:844});};

  // 1 · Dialog „Wie viele Teams?“ (echter Dialog aus der App, Training mit 12 anwesenden Spielern)
  await page.evaluate(()=>{__x.ctx({tid:__t.id,mode:'teams',tab:0});showTab('trainings');__x.renderAll();});
  await page.evaluate(()=>balanceTrainingTeams());
  await shotModal('1_dialog_vorher');
  await page.evaluate(m=>{document.querySelector('#modalContent p.muted').insertAdjacentHTML('afterend',m);},MODE('balanced'));
  await shotModal('1_dialog_nachher_gleich');
  await page.evaluate(m=>{document.querySelector('.teamModeField').outerHTML=m;},MODE('strength'));
  await shotModal('1_dialog_nachher_staerke');
  await page.evaluate(()=>closeModal());

  // 2 · Teams im Training (3 Teams): heute „Gleich stark“, Vorschlag „Nach Stärke“ mit Hinweis
  const render=async()=>{await page.evaluate(()=>{__x.ctx({tid:__t.id,mode:'teams',tab:0});__x.renderAll();});await page.waitForTimeout(200);};
  await page.evaluate(()=>__setTeams(__x.makeBalancedTeams(__x.st().players,3)));
  await render();await shotTeams('2_teams_vorher');
  await page.evaluate(()=>__setTeams(__byStrength(__x.st().players,3)));
  await render();
  await page.evaluate(n=>document.querySelector('.trainingTeamActions').insertAdjacentHTML('afterend',n),NOTE_STRENGTH);
  await shotTeams('2_teams_nachher_staerke');
  // 3 · Sonderfall: ein Spieler ohne Level (nur bei Altdaten möglich)
  await page.evaluate(()=>{__x.st().players[11].level=null;__setTeams(__byStrength(__x.st().players,3));});
  await render();
  await page.evaluate(n=>document.querySelector('.trainingTeamActions').insertAdjacentHTML('afterend',n),NOTE_STRENGTH+NOTE_NOLEVEL);
  await shotTeams('3_teams_ohne_level');
  await page.evaluate(()=>{__x.st().players[11].level='Einsteiger';});
  console.log(theme,'Fehler:',errs.slice(0,5));
  await ctx.close();
 }
 await b.close();
})();
