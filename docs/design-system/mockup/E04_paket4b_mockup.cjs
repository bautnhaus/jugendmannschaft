// E04 Paket 4b · Ansichtsbilder „Saison abschließen“ im Vereinsbereich (Vorher/Nachher, 390px, Hell und Dunkel).
// Lädt das echte index.html mit einem Stub statt Supabase. „Vorher“ ist die heutige App am 01.07.2027, „Nachher“
// nutzt nur vorhandene Bausteine (Hinweis E-12, Listengruppe E-15, Schlüssel/Wert E-22, Zustimmungs-Karte E-18,
// Ablauf-Dialog E-20, Ergebnis E-14, Badge E-05). Alle Daten sind erfunden. Kein Zugriff auf eine Datenbank.
//   OUT=<Ordner> node docs/design-system/mockup/E04_paket4b_mockup.cjs
const {chromium}=require('playwright');const fs=require('fs');const path=require('path');
const REPO=path.resolve(__dirname,'../../..');const OUT=process.env.OUT||'/tmp/e04-paket4b';fs.mkdirSync(OUT,{recursive:true});
const STUB=`const chain=(r)=>{const p=new Proxy(function(){}, {get(t,k){if(k==='then')return (res,rej)=>Promise.resolve(typeof r==='function'?r():r).then(res,rej);return ()=>p;},apply(){return p;}});return p;};
window.supabase={createClient}; function createClient(){return {
 auth:{getSession:async()=>({data:{session:{access_token:'x'}},error:null}),getUser:async()=>({data:{user:null},error:null}),onAuthStateChange:()=>({data:{subscription:{unsubscribe(){}}}}),signOut:async()=>({})},
 from:(t)=>chain(()=>({data:(window.__db&&window.__db[t])||[],error:null})),
 rpc:(n)=>chain(()=>({data:(window.__rpc&&window.__rpc[n])||[],error:null})),
 storage:{from:()=>({createSignedUrl:async()=>({data:null}),upload:async()=>({})})},
 functions:{invoke:async()=>({data:null,error:{message:'stub'}})},
 channel:()=>({on(){return this},subscribe(){return this}}),removeChannel(){}};}`;
const HOOK="window.__x={st:()=>state,set(o){Object.assign(state,o)},ctx(o){if('team'in o)team=o.team;if('role'in o)role=o.role;if('user'in o)currentUser=o.user;if('club'in o)currentClubId=o.club;if('cm'in o)canManageClub=o.cm;},renderAll};";

const ic=n=>'<span class="material-symbols-outlined" aria-hidden="true">'+n+'</span>';
const head=(title,back)=>'<div class="rrHeader dlgHead">'+(back?'<button type="button" class="iconBack" aria-label="Zurück">'+ic('arrow_back_ios_new')+'</button>':'')+'<h2>'+title+'</h2><button type="button" class="iconButton dlgClose" aria-label="Schließen">'+ic('close')+'</button></div>';
const badge=t=>t==='läuft'?'<span class="trainingStatus done">läuft</span>':t==='geplant'?'<span class="trainingStatus planned">geplant</span>':'<span class="badge">'+t+'</span>';
const row=(title,sub,right)=>'<button type="button" class="rrRow"><span class="rrRowMain"><span class="rrRowTitle">'+title+'</span><span class="rrRowSub">'+sub+'</span></span>'+right+'<span class="material-symbols-outlined playerListChevron" aria-hidden="true">arrow_forward_ios</span></button>';
const notice=(t,x)=>'<div class="notice warning e04SeasonNotice"><strong>'+t+'</strong>'+x+'</div>';
const SEC='<div class="toolbar trainingPageHeader isFlush formSection"><h3>Saisons</h3><button type="button" class="primary iconAddButton" aria-label="Saison anlegen">'+ic('add')+'</button></div>';
const S28=b=>row('2027/2028','01.07.2027 – 30.06.2028',badge(b)),S27=b=>row('2026/2027','01.07.2026 – 30.06.2027',badge(b));
const closeBtn='<button type="button" class="accent isBlock adminListAction">Saison 2026/2027 abschließen</button>';
const due=notice('Die Saison 2026/2027 ist beendet.','Trage fehlende Karten und Spieltage nach. Schließe die Saison danach ab.')+closeBtn;
const SECTIONS={
 beendet:SEC+due+'<div class="rrList formField">'+S28('läuft')+S27('beendet')+'</div>',
 ohne_folge:SEC+notice('Heute läuft keine Saison.','In dieser Zeit können keine Termine angelegt werden.')+due+'<div class="rrList formField">'+S27('beendet')+'</div>',
 abgeschlossen:SEC+'<div class="rrList formField">'+S28('läuft')+S27('abgeschlossen')+'</div>'
};
const teamCard=(name,items)=>'<section class="rrCard"><b class="rrCardTitle">'+name+'</b><div class="rrBullets">'+items.map(([i,t])=>'<div>'+ic(i)+'<span>'+t+'</span></div>').join('')+'</div></section>';
const preview=checked=>head('Saison abschließen')+
  '<dl class="kvList"><dt>Saison</dt><dd>2026/2027</dd><dt>Zeitraum</dt><dd>01.07.2026 – 30.06.2027</dd></dl>'+
  '<div class="rrBox rrNeutral">'+ic('visibility')+'<span><b>Nur Vorschau</b> – es wurde noch nichts geändert.</span></div>'+
  '<h3 class="rrSecTitle">Mannschaften (3)</h3>'+
  teamCard('U11 A',[['block','2 offene Sperren verfallen'],['event_available','1 vorgemerkter Sperrausgleich wird storniert'],['emoji_events','1 Spieltag steht noch auf „geplant“: 19.06.2027 gegen SV Muster']])+
  teamCard('U11 B',[['person','Für diese Mannschaft ist kein Trainer eingetragen']])+
  teamCard('U11 C',[['check_circle','Nichts mehr offen']])+
  '<div class="rrBox rrInfo">'+ic('info')+'<div><b>Das ändert sich</b><div class="rrLi">• Karten, Sterne und Sperren dieser Saison können nicht mehr geändert werden.</div><div class="rrLi">• In dieser Saison können keine Termine mehr angelegt werden.</div><div class="rrLi">• Name und Jahrgänge jeder Mannschaft werden für diese Saison festgehalten.</div></div></div>'+
  '<div class="rrBox rrNeutral">'+ic('lock')+'<div><b>Bleibt, wie es ist</b><div>Anwesenheit, Rückmeldungen und Einsätze könnt Ihr weiter nachtragen. Nichts wird gelöscht.</div></div></div>'+
  '<div class="rrBox rrInfo">'+ic('all_inclusive')+'<span><b>Alles oder nichts:</b> Klappt es für eine Mannschaft nicht, wird keine abgeschlossen.</span></div>'+
  '<label class="rrConsent"><input type="checkbox"'+(checked?' checked':'')+'><span>Ich habe die Vorschau geprüft. Den Abschluss kann ich nicht rückgängig machen.</span></label>'+
  '<div class="rrActions"><button type="button" class="primary"'+(checked?'':' disabled')+'>Saison jetzt abschließen</button>'+(checked?'':'<p class="btnHelp">Bestätige zuerst, dass Du die Vorschau geprüft hast.</p>')+'</div>';
const field=(l,v,t)=>'<label class="matchdayCreateField">'+l+'<input'+(t?' type="'+t+'"':'')+' value="'+v+'"></label>';
const DIALOGS={
 vorschau:preview(false),
 bestaetigt:preview(true),
 geaendert:head('Saison abschließen')+'<div class="rrBox rrWarn">'+ic('sync')+'<div><b>Seit der Vorschau hat sich etwas geändert.</b><div>Bitte sieh Dir die Vorschau noch einmal an. Es wurde nichts geändert.</div></div></div><div class="rrActions"><button type="button" class="primary">Vorschau neu laden</button></div>',
 ergebnis:head('Saison abschließen')+'<section class="rrCard rrHero"><div class="rrHeroIcon success">'+ic('check_circle')+'</div><h3>Saison 2026/2027 abgeschlossen</h3><p class="rrHeroText">Der Abschluss gilt für <b>3 Mannschaften</b>.</p></section>'+
  '<div class="rrBox rrNeutral"><div class="rrBullets"><div>'+ic('block')+'<span>2 offene Sperren sind verfallen.</span></div><div>'+ic('event_available')+'<span>1 vorgemerkter Sperrausgleich wurde storniert.</span></div><div>'+ic('history')+'<span>Abgeschlossen am 05.07.2027 um 18:40 Uhr. Der Abschluss ist im Protokoll festgehalten.</span></div></div></div>'+
  '<div class="rrActions"><button type="button" class="primary">Fertig</button></div>',
 bearbeiten:'<form class="adminCreationForm">'+head('Saison bearbeiten')+field('Name','2026/2027')+field('Start','2026-07-01','date')+field('Ende','2027-06-30','date')+
  '<p class="muted small adminFormHelp">Ein neuer Name gilt auch für alle Mannschaften.</p><div class="toolbar"><button type="button" class="primary">Änderungen speichern</button></div>'+
  '<h3 class="formSection">Saison abschließen</h3><p class="muted small">Die Saison ist beendet. Vor dem Abschluss siehst Du eine Vorschau.</p><button type="button" class="accent isBlock adminListAction">Saison abschließen</button>'+
  '<h3 class="formSection">Saison löschen</h3><p class="muted small">Du kannst eine Saison nur löschen, solange sie noch nicht verwendet wird.</p><button type="button" class="danger isBlock adminListAction">'+ic('delete')+'Saison löschen</button></form>',
 abgeschlossen:head('Saison 2026/2027')+'<dl class="kvList"><dt>Zeitraum</dt><dd>01.07.2026 – 30.06.2027</dd><dt>Status</dt><dd>abgeschlossen</dd></dl><div class="rrBox rrNeutral">'+ic('lock')+'<span>Diese Saison ist abgeschlossen. Karten, Sterne und Sperren können nicht mehr geändert werden. Anwesenheit, Rückmeldungen und Einsätze könnt Ihr weiter nachtragen.</span></div>'
};

(async()=>{
 const b=await chromium.launch();
 for(const theme of ['light','dark']){
  const ctx=await b.newContext({viewport:{width:390,height:844},deviceScaleFactor:2,colorScheme:theme,locale:'de-DE'});
  await ctx.addInitScript(t=>localStorage.setItem('kaderkompass-theme-preference',t),theme);
  const page=await ctx.newPage();page.setDefaultTimeout(5000);const errs=[];page.on('pageerror',e=>errs.push(e.message.slice(0,160)));
  await page.route('**/*',async r=>{const u=new URL(r.request().url());
   if(u.pathname.endsWith('/supabase.js'))return r.fulfill({contentType:'application/javascript',body:STUB});
   if(u.hostname==='app.local'){let p=u.pathname==='/'?REPO+'/index.html':REPO+decodeURIComponent(u.pathname);if(!fs.existsSync(p))return r.fulfill({status:404,body:''});
    if(u.pathname==='/'){let s=fs.readFileSync(p,'utf8');const i=s.indexOf('<script type="module">');const j=s.indexOf('</script>',i);s=s.slice(0,j)+HOOK+s.slice(j);return r.fulfill({contentType:'text/html',body:s});}
    return r.fulfill({path:p});}
   return r.abort();});
  await page.goto('https://app.local/');await page.waitForTimeout(1200);
  await page.evaluate(()=>{
   __x.ctx({team:'tA',role:'admin',user:{id:'u'},club:'c1',cm:true});
   __x.set({players:[],inactivePlayers:[],trainings:[],matchdays:[]});
   document.getElementById('appView').classList.remove('hidden');document.getElementById('loginView').classList.add('hidden');try{__x.renderAll()}catch(e){}
   window.__db={clubs:{id:'c1',name:'FC Beispiel',short_name:'FCB'},teams:[{id:'tA',name:'U11 A',active:true},{id:'tB',name:'U11 B',active:true},{id:'tC',name:'U11 C',active:true}]};
  });
  await page.evaluate(()=>document.fonts.ready);
  const shotEl=async(sel,name)=>{const el=await page.$(sel);await el.screenshot({path:`${OUT}/${name}_${theme}.png`});};
  const shotModal=async name=>{await page.waitForTimeout(250);
   const h=await page.evaluate(()=>{const m=document.querySelector('.modalbox');m.style.maxHeight='none';m.style.height='auto';const c=document.getElementById('modalContent');c.style.maxHeight='none';c.style.overflow='visible';return m.scrollHeight;});
   await page.setViewportSize({width:390,height:Math.max(844,h+80)});await page.waitForTimeout(150);await shotEl('.modalbox',name);await page.setViewportSize({width:390,height:844});};

  // 1 · Vereinsansicht: „Vorher“ zeichnet die heutige App selbst (Tag nach Saisonende, Folgesaison läuft)
  await page.evaluate(()=>{window.__rpc={e04_club_season_hints:[],e04_club_season_calendar:{migrated:true,current_club_season_id:'s28',seasons:[{id:'s27',name:'2026/2027',start_date:'2026-07-01',end_date:'2027-06-30',is_closed:false},{id:'s28',name:'2027/2028',start_date:'2027-07-01',end_date:'2028-06-30',is_closed:false}]}};showTab('settings');openMehrPage('club');});
  await page.setViewportSize({width:390,height:1800});
  await page.waitForTimeout(700);await page.evaluate(()=>e04RenderClubSeasons('c1'));await page.waitForTimeout(300);
  await shotEl('#e04ClubSeasonsSection','1_vorher');
  for(const [name,html] of Object.entries(SECTIONS)){await page.evaluate(h=>{document.getElementById('e04ClubSeasonsSection').innerHTML=h;},html);await shotEl('#e04ClubSeasonsSection','1_'+name);}
  await page.setViewportSize({width:390,height:844});
  // 2 · Dialoge; dazu Überlaufprüfung bei 360px
  for(const [name,html] of Object.entries(DIALOGS)){
   await page.evaluate(h=>{const c=document.getElementById('modalContent');c.innerHTML='<div class="rrView">'+h+'</div>';document.getElementById('modal').classList.add('show');c.scrollTop=0;},html);
   await page.setViewportSize({width:360,height:844});
   const over=await page.evaluate(()=>[...document.querySelectorAll('.modalbox *')].filter(e=>e.scrollWidth>e.clientWidth+1&&e.clientWidth>0&&getComputedStyle(e).display!=='inline').map(e=>e.className||e.tagName));
   if(over.length)errs.push('360px '+name+': '+over.slice(0,4).join(','));
   await page.setViewportSize({width:390,height:844});await shotModal('2_'+name);
  }
  await page.evaluate(()=>closeModal());
  console.log(theme,'Fehler:',errs.slice(0,5));
  await ctx.close();
 }
 await b.close();
})();
