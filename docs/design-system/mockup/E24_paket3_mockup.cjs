// E24 Paket 3 · Ansichtsbilder für den Mannschaftswechsel (Vorher/Nachher, 390px, Hell und Dunkel).
// Lädt das echte index.html mit einem Stub statt Supabase und setzt die Vorschläge nur aus
// vorhandenen Bausteinen zusammen (Ablauf-Dialog E-20, Hinweis E-12, Kennzahl E-13, Ergebnis E-14,
// Listengruppe E-15, Checkbox E-18, Formularfeld E-10). Keine Netzwerk- oder Datenbankzugriffe
// außer auf die Icon-Schrift.
//   OUT=<Ordner> node docs/design-system/mockup/E24_paket3_mockup.cjs
const {chromium}=require('playwright');const fs=require('fs');const path=require('path');
const REPO=path.resolve(__dirname,'../../..');const OUT=process.env.OUT||'/tmp/e24-paket3';fs.mkdirSync(OUT,{recursive:true});
const STUB=`const chain=(r)=>{const p=new Proxy(function(){}, {get(t,k){if(k==='then')return (res,rej)=>Promise.resolve(typeof r==='function'?r():r).then(res,rej);return ()=>p;},apply(){return p;}});return p;};
export function createClient(){return {
 auth:{getSession:async()=>({data:{session:{access_token:'x'}},error:null}),getUser:async()=>({data:{user:null},error:null}),onAuthStateChange:()=>({data:{subscription:{unsubscribe(){}}}}),signOut:async()=>({})},
 from:(t)=>chain(()=>({data:(window.__db&&window.__db[t])||[],error:null})),
 rpc:(n)=>chain(()=>({data:(window.__rpc&&window.__rpc[n])||[],error:null})),
 storage:{from:()=>({createSignedUrl:async()=>({data:null}),upload:async()=>({})})},
 functions:{invoke:async()=>({data:null,error:{message:'stub'}})},
 channel:()=>({on(){return this},subscribe(){return this}}),removeChannel(){}};}`;
// Zugriff auf interne Variablen der App (nur im Bild-Werkzeug).
const HOOK="window.__x={st:()=>state,set(o){Object.assign(state,o)},ctx(o){if('team'in o)team=o.team;if('role'in o)role=o.role;if('user'in o)currentUser=o.user;if('club'in o)currentClubId=o.club;if('cm'in o)canManageClub=o.cm;if('view'in o)playerRosterView=o.view;},renderAll,renderPlayers};";

const ic=(n,tone='')=>'<span class="material-symbols-outlined'+(tone?' fg-'+tone:'')+'" aria-hidden="true">'+n+'</span>';
const head=(title,back)=>'<div class="rrHeader dlgHead">'+(back?'<button type="button" class="iconBack" aria-label="Zurück">'+ic('arrow_back_ios_new')+'</button>':'')+'<h2>'+title+'</h2><button type="button" class="iconButton dlgClose" aria-label="Schließen">'+ic('close')+'</button></div>';
const check=(label,sub,checked)=>'<label class="rrRow"><input type="checkbox"'+(checked?' checked':'')+'><span class="rrRowMain"><span class="rrRowTitle">'+label+'</span>'+(sub?'<span class="rrRowSub">'+sub+'</span>':'')+'</span></label>';

const DIALOGS={
 schritt1:head('Spieler wechseln')+
  '<p class="muted">Wähle die bisherige Mannschaft und die Spieler, die wechseln sollen.</p>'+
  '<label>Bisherige Mannschaft<select><option>U11 A</option></select></label>'+
  '<h3 class="rrSecTitle">Spieler (3 ausgewählt)</h3>'+
  '<div class="rrList"><label class="rrRow"><input type="checkbox"><span class="rrRowMain"><span class="rrRowTitle">Alle auswählen</span></span></label>'+
  check('Lena Beispiel','',true)+check('Tim Muster','',true)+check('Ida Probe','',true)+check('Ben Klein','',false)+check('Ole Test','',false)+'</div>'+
  '<div class="rrActions"><button type="button" class="primary">Weiter '+ic('arrow_forward')+'</button></div>',
 schritt2:head('Neue Mannschaft',true)+
  '<p class="muted">Wohin wechseln die 3 Spieler?</p>'+
  '<label>Neue Mannschaft<select><option>U11 B</option></select></label>'+
  '<p class="muted small">Zur Auswahl stehen nur aktive Mannschaften Deines Vereins. Fehlt eine Mannschaft, lege sie zuerst unter „Mannschaften“ an.</p>'+
  '<div class="rrActions"><button type="button" class="primary">Vorschau anzeigen '+ic('arrow_forward')+'</button></div>',
 schritt3:head('Wechsel prüfen',true)+
  '<section class="rrCard"><div><b class="rrCardTitle">3 Spieler wechseln</b><div class="rrMuted">Von U11 A zu U11 B: Lena Beispiel, Tim Muster, Ida Probe</div></div>'+
  '<div class="rrBox rrInfo">'+ic('visibility')+'<span><b>Nur Vorschau</b> – es wurde noch nichts geändert.</span></div>'+
  '<div class="rrLabel">Das passiert in U11 A ab heute</div>'+
  '<div class="rrTiles"><div class="rrTile upd"><strong>4</strong><span>Zusagen werden zu Absagen</span></div><div class="rrTile upd"><strong>1</strong><span>Nominierung wird entfernt</span></div><div class="rrTile upd"><strong>1</strong><span>Vormerkung wird beendet</span></div></div></section>'+
  '<div class="rrBox rrInfo">'+ic('info')+'<div><b>Offene Sperre bei Tim Muster</b><div>Die Sperre bleibt in U11 A. In U11 B gilt sie nicht. Kommt Tim in dieser Saison zurück, gilt sie dort wieder.</div></div></div>'+
  '<h3 class="rrSecTitle">Je Spieler</h3><div class="rrList">'+
   '<div class="rrRow">'+ic('person','neutral')+'<span class="rrRowMain"><span class="rrRowTitle">Lena Beispiel</span><span class="rrRowSub">2 Zusagen zu Absagen · 1 Nominierung entfernt · 2 Positionen übernommen</span></span></div>'+
   '<div class="rrRow">'+ic('person','neutral')+'<span class="rrRowMain"><span class="rrRowTitle">Tim Muster</span><span class="rrRowSub">1 Zusage zu Absage · offene Sperre bleibt in U11 A · 1 Position entfällt</span></span></div>'+
   '<div class="rrRow">'+ic('undo','neutral')+'<span class="rrRowMain"><span class="rrRowTitle">Ida Probe</span><span class="rrRowSub">Rückkehr nach U11 B · frühere Daten dort sind wieder da · 1 Vormerkung beendet</span></span></div></div>'+
  '<div class="rrBox rrNeutral">'+ic('lock')+'<div><b>Bleibt in U11 A</b><div>Anwesenheit, Einsätze, Karten, Sterne, Sperren und Notizen bleiben dort. U11 B sieht davon nichts.</div></div></div>'+
  '<div class="rrBox rrNeutral">'+ic('sync')+'<div><b>Geht mit nach U11 B</b><div>Name, Jahrgang, Spielbein, Level und Foto. Positionen nur, wenn es sie in U11 B mit gleichem Namen gibt.</div></div></div>'+
  '<div class="rrBox rrInfo">'+ic('all_inclusive')+'<span><b>Alles oder nichts:</b> Klappt der Wechsel für einen Spieler nicht, wechselt keiner.</span></div>'+
  '<div class="rrActions"><button type="button" class="primary">'+ic('sync_alt')+'Jetzt wechseln</button><button type="button" class="secondary">Zurück zur Auswahl</button></div>',
 abgelehnt:head('Wechsel prüfen',true)+
  '<div class="rrBox rrWarn">'+ic('block')+'<div><b>Wechsel so nicht möglich</b><div>Bei einem Spieler passt etwas nicht. Deshalb wechselt keiner. Es wurde nichts geändert.</div><div class="rrLi">• Ole Test ist nicht mehr im aktiven Kader. Nimm ihn zuerst in U11 A wieder auf.</div></div></div>'+
  '<div class="rrActions"><button type="button" class="primary">Zurück zur Auswahl</button></div>',
 ergebnis:head('Spieler wechseln')+
  '<section class="rrCard rrHero"><div class="rrHeroIcon success">'+ic('check_circle')+'</div><h3>3 Spieler gewechselt</h3><p class="rrHeroText">Lena Beispiel, Tim Muster und Ida Probe sind jetzt in <b>U11 B</b>.</p></section>'+
  '<div class="rrBox rrNeutral"><div class="rrBullets"><div>'+ic('history')+'<span>Gewechselt am 13.12.2026 um 18:40 Uhr. Der Wechsel ist im Protokoll festgehalten.</span></div><div>'+ic('undo')+'<span>Ein Versehen? Wechsle die Spieler einfach zurück. Ihre Daten in U11 A sind dann wieder da.</span></div></div></div>'+
  '<div class="rrActions"><button type="button" class="primary">Fertig</button></div>'
};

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
  await page.evaluate(()=>{
   const T='a9b20000-0000-4000-8000-0000000000a1';const id=n=>'a9b20000-0000-4000-8000-'+String(n).padStart(12,'0');
   __x.ctx({team:T,role:'admin',user:{id:'u'},club:'c1',cm:true});
   const mk=(i,f,l,lvl,active)=>({id:id(i),team_id:T,name:f+' '+l,first_name:f,last_name:l,birth_year:2015,level:lvl,preferred_foot:'rechts',active,positions:[],created_at:'2026-08-01T10:00:00Z'});
   __x.set({players:[mk(1,'Ben','Klein','Stark',true),mk(2,'Ole','Test','Fortgeschritten',true),mk(3,'Lena','Beispiel','Profi',true)],inactivePlayers:[mk(11,'Lena','Beispiel','Profi',false),mk(12,'Mia','Ruhe','Stark',false)],trainings:[],matchdays:[]});
   document.getElementById('appView').classList.remove('hidden');document.getElementById('loginView').classList.add('hidden');try{__x.renderAll()}catch(e){}
   window.__rpc={get_club_players:[
    {player_id:id(1),player_name:'Ben Klein',team_id:'tA',team_name:'U11 A',active:true,level:'Stark'},
    {player_id:id(2),player_name:'Ole Test',team_id:'tA',team_name:'U11 A',active:true,level:'Fortgeschritten'},
    {player_id:id(3),player_name:'Lena Beispiel',team_id:'tB',team_name:'U11 B',active:true,level:'Profi'},
    {player_id:id(11),player_name:'Lena Beispiel',team_id:'tA',team_name:'U11 A',active:false,level:'Profi'}]};
   window.__db={teams:[{id:'tA',name:'U11 A'},{id:'tB',name:'U11 B'}]};
  });
  await page.evaluate(()=>document.fonts.ready);
  const shotEl=async(sel,name)=>{const el=await page.$(sel);await el.screenshot({path:`${OUT}/${name}_${theme}.png`});};
  const shotModal=async name=>{await page.waitForTimeout(250);
   const h=await page.evaluate(()=>{const m=document.querySelector('.modalbox');m.style.maxHeight='none';m.style.height='auto';const c=document.getElementById('modalContent');c.style.maxHeight='none';c.style.overflow='visible';return m.scrollHeight;});
   await page.setViewportSize({width:390,height:Math.max(844,h+80)});await page.waitForTimeout(150);await shotEl('.modalbox',name);await page.setViewportSize({width:390,height:844});};

  // 1 · Vereinsverwaltung, Abschnitt „Spieler nach Mannschaft“
  await page.evaluate(async()=>{showTab('settings');openMehrPage('club');document.getElementById('clubAdminPanel').classList.remove('hidden');await renderClubMembers();});
  await page.waitForTimeout(500);
  const clubClip=async name=>{const box=await page.evaluate(()=>{const h=[...document.querySelectorAll('#clubAdminPanel h3')].find(x=>x.textContent.includes('Spieler nach'));h.scrollIntoView();const a=h.getBoundingClientRect(),z=document.getElementById('clubPlayerList').getBoundingClientRect();return {x:0,y:a.top-12,width:390,height:z.bottom-a.top+24};});
   await page.screenshot({path:`${OUT}/${name}_${theme}.png`,clip:box});};
  await page.setViewportSize({width:390,height:1600});
  await clubClip('1_verein_vorher');
  await page.evaluate(()=>{
   const h=[...document.querySelectorAll('#clubAdminPanel h3')].find(x=>x.textContent.includes('Spieler nach'));
   h.insertAdjacentHTML('afterend','<p class="muted small">Ein Spieler kann innerhalb des Vereins in eine andere Mannschaft wechseln. Seine bisherigen Daten bleiben bei der bisherigen Mannschaft.</p><button type="button" class="accent isBlock adminListAction"><span class="material-symbols-outlined" aria-hidden="true">sync_alt</span>Spieler wechseln</button>');
   // Nachher: die Person erscheint nur noch einmal, in ihrer aktuellen Mannschaft (Teil 3a).
   [...document.querySelectorAll('#clubPlayerList .clubPlayerRow')].forEach(r=>{if(r.textContent.includes('Lena')&&r.textContent.includes('Inaktiv')){const h=r.previousElementSibling;r.remove();if(h&&h.matches('h4')&&(!h.nextElementSibling||h.nextElementSibling.matches('h4')))h.remove();}});
   [...document.querySelectorAll('#clubPlayerList .clubPlayerRow')].forEach(r=>{if(r.textContent.includes('Lena')){r.querySelector('.muted').textContent='Aktiv · Niveau: Profi · seit 13.12.2026, vorher U11 A';}});
  });
  await clubClip('1_verein_nachher');
  await page.setViewportSize({width:390,height:844});

  // 2 · Ablauf-Dialog
  for(const [name,html] of Object.entries(DIALOGS)){
   await page.evaluate(h=>{const c=document.getElementById('modalContent');c.innerHTML='<div class="rrView">'+h+'</div>';document.getElementById('modal').classList.add('show');c.scrollTop=0;},html);
   await shotModal('2_'+name);
  }
  await page.evaluate(()=>closeModal());

  // 3 · Bisherige Mannschaft: Inaktive Spieler
  await page.evaluate(()=>{showTab('players');__x.ctx({view:'inactive'});__x.renderPlayers();});await page.waitForTimeout(300);
  await shotEl('#playerTable','3_inaktiv_vorher');
  await page.evaluate(()=>{const r=[...document.querySelectorAll('.inactivePlayerRow')].find(x=>x.textContent.includes('Lena'));
   r.querySelector('.playerListIdentity').insertAdjacentHTML('beforeend','<span class="muted small">Gewechselt zu U11 B am 13.12.2026</span>');});
  await shotEl('#playerTable','3_inaktiv_nachher');

  // 4 · Bisherige Mannschaft: Spielerkarte des gewechselten Spielers
  await page.evaluate(()=>openPlayerCard('a9b20000-0000-4000-8000-000000000011'));await page.waitForTimeout(500);
  await shotModal('4_karte_a_vorher');
  await page.evaluate(()=>{document.querySelector('.playerCardActions').insertAdjacentHTML('beforebegin','<div class="rrBox rrNeutral"><span class="material-symbols-outlined" aria-hidden="true">sync_alt</span><div><b>Gewechselt zu U11 B am 13.12.2026</b><div>Die Daten aus der Zeit in dieser Mannschaft bleiben hier sichtbar. Zurückholen geht nur über einen Wechsel in der Vereinsverwaltung.</div></div></div>');document.querySelector('.playerCardActions').remove();});
  await shotModal('4_karte_a_nachher');
  await page.evaluate(()=>closeModal());

  // 5 · Neue Mannschaft: Spielerkarte mit Vermerk und Sperrhinweis
  await page.evaluate(()=>{__x.ctx({view:'active'});openPlayerCard('a9b20000-0000-4000-8000-000000000003');});await page.waitForTimeout(500);
  await shotModal('5_karte_b_vorher');
  await page.evaluate(()=>{document.querySelector('.playerCardActions').insertAdjacentHTML('beforebegin','<div class="rrBox rrInfo"><span class="material-symbols-outlined" aria-hidden="true">sync_alt</span><div><b>Seit 13.12.2026 in der Mannschaft</b><div>Vorher U11 A. Hier zählen nur Termine ab dem Wechsel.</div><div class="rrLi">In U11 A ist noch eine Sperre offen. Hier gilt sie nicht.</div></div></div>');});
  await shotModal('5_karte_b_nachher');
  await page.evaluate(()=>closeModal());
  console.log(theme,'Fehler:',errs.slice(0,5));
  await ctx.close();
 }
 await b.close();
})();
