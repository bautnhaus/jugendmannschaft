// E04 Paket 3b · Ansichtsbilder für den Bereich „Saisons“ im Vereinsbereich (Vorher/Nachher, 390px, Hell und Dunkel).
// Lädt das echte index.html mit einem Stub statt Supabase und setzt die Vorschläge nur aus vorhandenen
// Bausteinen zusammen (Hinweis E-12, Kennzahl E-13, Ergebnis E-14, Listengruppe E-15, Abschnittstitel E-16,
// Schlüssel/Wert E-22, Formularfeld E-10, Zustimmungs-Karte E-18, Ablauf-Dialog E-20, Fortschritt E-24,
// Badge E-05). Keine Netzwerk- oder Datenbankzugriffe außer auf die Icon-Schrift.
//   OUT=<Ordner> node docs/design-system/mockup/E04_paket3b_mockup.cjs
const {chromium}=require('playwright');const fs=require('fs');const path=require('path');
const REPO=path.resolve(__dirname,'../../..');const OUT=process.env.OUT||'/tmp/e04-paket3b';fs.mkdirSync(OUT,{recursive:true});
const STUB=`const chain=(r)=>{const p=new Proxy(function(){}, {get(t,k){if(k==='then')return (res,rej)=>Promise.resolve(typeof r==='function'?r():r).then(res,rej);return ()=>p;},apply(){return p;}});return p;};
export function createClient(){return {
 auth:{getSession:async()=>({data:{session:{access_token:'x'}},error:null}),getUser:async()=>({data:{user:null},error:null}),onAuthStateChange:()=>({data:{subscription:{unsubscribe(){}}}}),signOut:async()=>({})},
 from:(t)=>chain(()=>({data:(window.__db&&window.__db[t])||[],error:null})),
 rpc:(n)=>chain(()=>({data:(window.__rpc&&window.__rpc[n])||[],error:null})),
 storage:{from:()=>({createSignedUrl:async()=>({data:null}),upload:async()=>({})})},
 functions:{invoke:async()=>({data:null,error:{message:'stub'}})},
 channel:()=>({on(){return this},subscribe(){return this}}),removeChannel(){}};}`;
const HOOK="window.__x={st:()=>state,set(o){Object.assign(state,o)},ctx(o){if('team'in o)team=o.team;if('role'in o)role=o.role;if('user'in o)currentUser=o.user;if('club'in o)currentClubId=o.club;if('cm'in o)canManageClub=o.cm;},renderAll};";

const ic=(n,tone='')=>'<span class="material-symbols-outlined'+(tone?' fg-'+tone:'')+'" aria-hidden="true">'+n+'</span>';
const head=(title,back)=>'<div class="rrHeader dlgHead">'+(back?'<button type="button" class="iconBack" aria-label="Zurück">'+ic('arrow_back_ios_new')+'</button>':'')+'<h2>'+title+'</h2><button type="button" class="iconButton dlgClose" aria-label="Schließen">'+ic('close')+'</button></div>';
const step=(n,text)=>'<div class="notice small withIcon" role="status">'+ic('info')+'<div><b>Schritt '+n+' von 3</b><div>'+text+'</div><div class="progress" style="--progress:'+Math.round(n/3*100)+'"><i></i></div></div></div>';
// Status-Etiketten (Badge E-05, Ton nach §3): läuft = success, geplant = info, abgeschlossen = neutral
const badge=(t)=>t==='läuft'?'<span class="trainingStatus done">läuft</span>':t==='geplant'?'<span class="trainingStatus planned">geplant</span>':'<span class="badge">'+t+'</span>';
const row=(title,sub,right,arrow)=>'<div class="rrRow"><span class="rrRowMain"><span class="rrRowTitle">'+title+'</span>'+(sub?'<span class="rrRowSub">'+sub+'</span>':'')+'</span>'+(right||'')+(arrow?'<span class="material-symbols-outlined playerListChevron" aria-hidden="true">arrow_forward_ios</span>':'')+'</div>';

// 1 · Vereinsansicht: neuer Abschnitt „Saisons“ (unter „Mannschaften im Verein“, vor „Spielerwechsel“)
const SEC_HEAD=(add)=>'<div class="formSection"></div><div class="toolbar trainingPageHeader isFlush formSection"><h3>Saisons</h3>'+(add?'<button type="button" class="primary iconAddButton" aria-label="Saison anlegen" title="Saison anlegen">'+ic('add')+'</button>':'')+'</div>';
const SECTIONS={
 nicht_eingerichtet:SEC_HEAD(false)+
  '<div class="notice">Die Saisons Deines Vereins sind noch nicht eingerichtet. Die App arbeitet bis dahin wie bisher.</div>'+
  '<button type="button" class="accent isBlock adminListAction">Saisons einrichten</button>',
 eingerichtet:SEC_HEAD(true)+
  '<div class="notice warning e04SeasonNotice"><strong>Die Saison 2026/2027 endet in 30 Tagen.</strong>Lege die nächste Saison an.</div>'+
  '<div class="rrList formField">'+
   row('2026/2027','01.07.2026 – 30.06.2027',badge('läuft'),true)+
   row('2025/2026','01.07.2025 – 30.06.2026',badge('abgeschlossen'),true)+
   row('2024/2025','01.07.2024 – 30.06.2025',badge('abgeschlossen'),true)+'</div>',
 luecke:SEC_HEAD(true)+
  '<div class="notice warning e04SeasonNotice"><strong>Heute läuft keine Saison.</strong>In dieser Zeit können keine Termine angelegt werden.</div>'+
  '<div class="rrList formField">'+
   row('2027/2028','01.08.2027 – 31.07.2028',badge('geplant'),true)+
   row('2026/2027','01.07.2026 – 30.06.2027',badge('abgeschlossen'),true)+'</div>'
};

// 2 · Assistent „Saisons einrichten“ (Ablauf-Dialog E-20)
const DIALOGS={
 schritt1:head('Saisons einrichten')+step(1,'Vorschlag ansehen')+
  '<p class="muted">So heißen die Saisons Deiner Mannschaften heute. Daraus schlagen wir die Saisons für den Verein vor.</p>'+
  '<h3 class="rrSecTitle">Vorschlag (3 Saisons)</h3><div class="rrList">'+
   row('2024/2025','01.07.2024 – 30.06.2025 · 2 Mannschaften · 64 Termine')+
   row('2025/2026','01.07.2025 – 30.06.2026 · 3 Mannschaften · 97 Termine')+
   row('2026/2027','01.07.2026 – 30.06.2027 · 3 Mannschaften · 41 Termine')+'</div>'+
  '<div class="rrBox rrWarn">'+ic('warning')+'<div><b>Gleicher Zeitraum, anderer Name</b><div>U11 B nennt die laufende Saison „Saison 26/27“. Sie gehört zu 2026/2027 und heißt danach auch so.</div></div></div>'+
  '<div class="rrBox rrNeutral">'+ic('visibility')+'<span><b>Nur Vorschau</b> – es wurde noch nichts geändert.</span></div>'+
  '<div class="rrActions"><button type="button" class="primary">Weiter '+ic('arrow_forward')+'</button></div>',
 schritt2:head('Saisons anlegen',true)+step(2,'Saisons anlegen und anpassen')+
  '<p class="muted">Übernimm jede Saison oder passe Name, Start und Ende an. Die Saisons dürfen sich nicht überschneiden.</p>'+
  '<div class="rrList">'+
   row('2026/2027','01.07.2026 – 30.06.2027',badge('angelegt'),false)+
   row('2025/2026','01.07.2025 – 30.06.2026','<button type="button" class="iconButton" aria-label="2025/2026 ändern">'+ic('edit_square')+'</button>',false)+
   row('2024/2025','01.07.2024 – 30.06.2025','<button type="button" class="iconButton" aria-label="2024/2025 ändern">'+ic('edit_square')+'</button>',false)+'</div>'+
  '<button type="button" class="secondary isBlock adminListAction">Alle übrigen übernehmen</button>'+
  '<div class="rrBox rrWarn">'+ic('warning')+'<div><b>2 Termine ohne passende Saison</b><div>Lege dafür eine frühere Saison an.</div><div class="rrLi">• Training am 12.03.2024 · U11 A</div><div class="rrLi">• Spieltag am 16.03.2024 · U11 A</div></div></div>'+
  '<button type="button" class="accent isBlock adminListAction">'+ic('add')+'Saison anlegen</button>'+
  '<div class="rrActions"><button type="button" class="primary" disabled>Weiter '+ic('arrow_forward')+'</button><p class="btnHelp">Weiter geht es, wenn jeder Termin eine Saison hat.</p></div>',
 schritt3:head('Überführung prüfen',true)+step(3,'Überführen')+
  '<section class="rrCard"><div><b class="rrCardTitle">So werden die Termine zugeordnet</b><div class="rrMuted">Jeder Termin kommt in die Saison seines Datums.</div></div>'+
  '<div class="rrTiles"><div class="rrTile upd"><strong>4</strong><span>Saisons</span></div><div class="rrTile upd"><strong>157</strong><span>Trainings</span></div><div class="rrTile upd"><strong>47</strong><span>Spieltage</span></div></div></section>'+
  '<div class="rrList">'+
   row('2026/2027','28 Trainings und 13 Spieltage · 3 Mannschaften')+
   row('2025/2026','74 Trainings und 23 Spieltage · 3 Mannschaften')+
   row('2024/2025','54 Trainings und 10 Spieltage · 2 Mannschaften')+
   row('2023/2024','1 Training und 1 Spieltag · 1 Mannschaft')+'</div>'+
  '<div class="rrBox rrInfo">'+ic('info')+'<div><b>Das ändert sich</b><div class="rrLi">• U11 B: „Saison 26/27“ heißt danach „2026/2027“.</div><div class="rrLi">• U11 C bekommt die Saison 2024/2025 dazu.</div><div class="rrLi">• Neue Termine kommen automatisch in die Saison ihres Datums. Saisons legst nur noch Du hier an.</div></div></div>'+
  '<div class="rrBox rrNeutral">'+ic('lock')+'<div><b>Bleibt, wie es ist</b><div>Anwesenheit, Kader, Karten, Sperren und Notizen bleiben bei ihren Terminen. Keine Saison wird gelöscht.</div></div></div>'+
  '<div class="rrBox rrInfo">'+ic('all_inclusive')+'<span><b>Alles oder nichts:</b> Klappt es für einen Termin nicht, wird nichts geändert.</span></div>'+
  '<label class="rrConsent"><input type="checkbox"><span>Ich habe die Vorschau geprüft. Die Überführung kann ich nicht selbst rückgängig machen.</span></label>'+
  '<div class="rrActions"><button type="button" class="primary" disabled>Jetzt überführen</button><p class="btnHelp">Bestätige zuerst, dass Du die Vorschau geprüft hast.</p><button type="button" class="neutral">Zurück zu den Saisons</button></div>',
 gesperrt:head('Überführung prüfen',true)+
  '<div class="rrBox rrWarn">'+ic('block')+'<div><b>Überführung so nicht möglich</b><div>Termine mit Karten oder Sperren würden in eine andere Saison wandern. Passe Start oder Ende der Saison an. Es wurde nichts geändert.</div><div class="rrLi">• Spieltag am 28.06.2026 · U11 A: gehört heute zu 2025/2026, käme zu 2026/2027</div></div></div>'+
  '<div class="rrActions"><button type="button" class="primary">Zurück zu den Saisons</button></div>',
 geaendert:head('Überführung prüfen',true)+
  '<div class="rrBox rrWarn">'+ic('sync')+'<div><b>Seit der Vorschau hat sich etwas geändert.</b><div>Bitte sieh Dir die Vorschau noch einmal an. Es wurde nichts geändert.</div></div></div>'+
  '<div class="rrActions"><button type="button" class="primary">Vorschau neu laden</button></div>',
 ergebnis:head('Saisons einrichten')+
  '<section class="rrCard rrHero"><div class="rrHeroIcon success">'+ic('check_circle')+'</div><h3>Saisons eingerichtet</h3><p class="rrHeroText">157 Trainings und 47 Spieltage sind jetzt <b>4 Saisons</b> zugeordnet.</p></section>'+
  '<div class="rrBox rrNeutral"><div class="rrBullets"><div>'+ic('history')+'<span>Eingerichtet am 23.12.2026 um 18:40 Uhr. Die Überführung ist im Protokoll festgehalten.</span></div><div>'+ic('add')+'<span>Die nächste Saison legst Du unter „Saisons“ an.</span></div></div></div>'+
  '<div class="rrActions"><button type="button" class="primary">Fertig</button></div>'
};

// 3 · Formular-Dialoge (E-08: Kopf mit ✕, nur Hauptaktion)
const field=(label,val,type)=>'<label class="matchdayCreateField">'+label+'<input'+(type?' type="'+type+'"':'')+' value="'+val+'"></label>';
const FORMS={
 anlegen:'<form class="adminCreationForm">'+head('Saison anlegen')+
  field('Name','2027/2028')+field('Start','2027-07-01','date')+field('Ende','2028-06-30','date')+
  '<p class="muted small adminFormHelp">Vorschlag: Start am Tag nach dem Ende der letzten Saison, Dauer ein Jahr. Du kannst alles ändern.</p>'+
  '<div class="toolbar"><button type="button" class="primary">Saison anlegen</button></div></form>',
 bearbeiten_fehler:'<form class="adminCreationForm">'+head('Saison bearbeiten')+
  field('Name','2026/2027')+field('Start','2026-07-01','date')+field('Ende','2027-05-31','date')+
  '<div class="notice warning e04SeasonNotice" role="alert"><strong>Ein Termin läge danach außerhalb der Saison.</strong>Passe Start oder Ende an.</div>'+
  '<p class="muted small adminFormHelp">Ein neuer Name gilt auch für alle Mannschaften.</p>'+
  '<div class="toolbar"><button type="button" class="primary">Änderungen speichern</button></div></form>',
 bearbeiten_loeschen:'<form class="adminCreationForm">'+head('Saison bearbeiten')+
  field('Name','2027/2028')+field('Start','2027-07-01','date')+field('Ende','2028-06-30','date')+
  '<p class="muted small adminFormHelp">Ein neuer Name gilt auch für alle Mannschaften.</p>'+
  '<div class="toolbar"><button type="button" class="primary">Änderungen speichern</button></div>'+
  '<h3 class="formSection">Saison löschen</h3><p class="muted small">Diese Saison wird noch nicht verwendet. Du kannst sie löschen.</p>'+
  '<button type="button" class="danger isBlock adminListAction">'+ic('delete')+'Saison löschen</button></form>',
 abgeschlossen:head('Saison 2025/2026')+
  '<dl class="kvList"><dt>Zeitraum</dt><dd>01.07.2025 – 30.06.2026</dd><dt>Status</dt><dd>abgeschlossen</dd><dt>Termine</dt><dd>74 Trainings und 23 Spieltage</dd></dl>'+
  '<div class="rrBox rrNeutral">'+ic('lock')+'<span>Diese Saison ist abgeschlossen und kann nicht mehr geändert werden.</span></div>'
};

(async()=>{
 const b=await chromium.launch();
 for(const theme of ['light','dark']){
  const ctx=await b.newContext({viewport:{width:390,height:844},deviceScaleFactor:2,colorScheme:theme,locale:'de-DE'});
  await ctx.addInitScript(t=>localStorage.setItem('kaderkompass-theme-preference',t),theme);
  const page=await ctx.newPage();const errs=[];page.on('pageerror',e=>errs.push(e.message.slice(0,160)));
  await page.route('**/*',async r=>{const u=new URL(r.request().url());
   if(u.hostname==='cdn.jsdelivr.net')return r.fulfill({contentType:'application/javascript',body:STUB});
   if(u.hostname==='app.local'){let p=u.pathname==='/'?REPO+'/index.html':REPO+decodeURIComponent(u.pathname);if(!fs.existsSync(p))return r.fulfill({status:404,body:''});
    if(u.pathname==='/'){let s=fs.readFileSync(p,'utf8');const i=s.indexOf('<script type="module">');const j=s.indexOf('</script>',i);s=s.slice(0,j)+HOOK+s.slice(j);return r.fulfill({contentType:'text/html',body:s});}
    return r.fulfill({path:p});}
   return r.continue();});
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

  // 1 · Vereinsansicht
  await page.evaluate(()=>{showTab('settings');openMehrPage('club');});
  await page.waitForTimeout(800);
  await page.evaluate(()=>{document.getElementById('playerTransferEntry').classList.remove('hidden');const s=document.createElement('div');s.id='e04MockSeasons';document.getElementById('playerTransferEntry').before(s);});
  const clubClip=async name=>{const box=await page.evaluate(()=>{const v=document.getElementById('superAdminClubDetailView');const a=(v.querySelector('.detailHeader')||v).getBoundingClientRect();const z=document.getElementById('playerTransferEntry').getBoundingClientRect();return {x:0,y:Math.max(0,a.top+window.scrollY-12),width:390,height:z.bottom-a.top+24};});
   await page.screenshot({path:`${OUT}/${name}_${theme}.png`,clip:box,fullPage:true});};
  await page.setViewportSize({width:390,height:1800});
  await clubClip('1_verein_vorher');
  for(const [name,html] of Object.entries(SECTIONS)){
   await page.evaluate(h=>{document.getElementById('e04MockSeasons').innerHTML=h;},html);
   await clubClip('1_verein_'+name);
  }
  await page.setViewportSize({width:390,height:844});

  // 2 · Assistent und 3 · Formulare
  for(const [name,html] of [...Object.entries(DIALOGS).map(([n,h])=>['2_'+n,'<div class="rrView">'+h+'</div>']),...Object.entries(FORMS).map(([n,h])=>['3_'+n,h])]){
   await page.evaluate(h=>{const c=document.getElementById('modalContent');c.innerHTML=h;document.getElementById('modal').classList.add('show');c.scrollTop=0;},html);
   await shotModal(name);
  }
  await page.evaluate(()=>closeModal());
  console.log(theme,'Fehler:',errs.slice(0,5));
  await ctx.close();
 }
 await b.close();
})();
