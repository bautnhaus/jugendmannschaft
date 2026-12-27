// E04 Paket 5b · Ansichtsbilder „Saisonplanung und gesammelter Wechsel“ (Vorher/Nachher, 390px, Hell und Dunkel).
// Lädt das echte index.html mit einem Stub statt Supabase. „Vorher“ zeichnet die heutige App selbst, „Nachher“ nutzt nur
// vorhandene Bausteine (Hinweis E-12, Ergebnis E-14, Listengruppe E-15, Checkbox und Zustimmungs-Karte E-18,
// Ablauf-Dialog E-20, Aufklappbereich E-21, Badge E-05). Alle Daten sind erfunden. Kein Zugriff auf eine Datenbank.
//   OUT=<Ordner> node docs/design-system/mockup/E04_paket5b_mockup.cjs
const {chromium}=require('playwright');const fs=require('fs');const path=require('path');
const REPO=path.resolve(__dirname,'../../..');const OUT=process.env.OUT||'/tmp/e04-paket5b';fs.mkdirSync(OUT,{recursive:true});
const STUB=fs.readFileSync(path.join(__dirname,'E04_paket4b_mockup.cjs'),'utf8').split('const STUB=`')[1].split('`;\n')[0];
const HOOK="window.__x={set(o){Object.assign(state,o)},ctx(o){if('team'in o)team=o.team;if('role'in o)role=o.role;if('user'in o)currentUser=o.user;if('club'in o)currentClubId=o.club;if('cm'in o)canManageClub=o.cm;},renderAll,renderPlayers};";

const ic=n=>'<span class="material-symbols-outlined" aria-hidden="true">'+n+'</span>';
const chev='<span class="material-symbols-outlined playerListChevron" aria-hidden="true">arrow_forward_ios</span>';
const head=(title,back)=>'<div class="rrHeader dlgHead">'+(back?'<button type="button" class="iconBack" aria-label="Zurück">'+ic('arrow_back_ios_new')+'</button>':'')+'<h2>'+title+'</h2><button type="button" class="iconButton dlgClose" aria-label="Schließen">'+ic('close')+'</button></div>';
const main=(t,s)=>'<span class="rrRowMain"><span class="rrRowTitle">'+t+'</span>'+(s?'<span class="rrRowSub">'+s+'</span>':'')+'</span>';
const tap=(t,s,right,icon)=>'<button type="button" class="rrRow">'+(icon?ic(icon):'')+main(t,s)+(right||'')+chev+'</button>';
const row=(t,s,icon)=>'<div class="rrRow">'+(icon?ic(icon):'')+main(t,s)+'</div>';
const check=(t,s,on)=>'<label class="rrRow"><input type="checkbox"'+(on?' checked':'')+'>'+main(t,s)+'</label>';
const list=(...r)=>'<div class="rrList">'+r.join('')+'</div>';
const sec=t=>'<h3 class="rrSecTitle">'+t+'</h3>';
const box=(tone,icon,title,text,lines)=>'<div class="rrBox '+tone+'">'+ic(icon)+'<div><b>'+title+'</b>'+(text?'<div>'+text+'</div>':'')+(lines||[]).map(l=>'<div class="rrLi">• '+l+'</div>').join('')+'</div></div>';
const actions=(...b)=>'<div class="rrActions">'+b.join('')+'</div>';
const btn=(cls,t,dis)=>'<button type="button" class="'+cls+'"'+(dis?' disabled':'')+'>'+t+'</button>';
const sel=(l,v)=>'<label>'+l+'<select><option>'+v+'</option></select></label>';
const notice=(t,x)=>'<div class="notice warning e04SeasonNotice"><strong>'+t+'</strong>'+x+'</div>';
const kv=(...p)=>'<dl class="kvList">'+p.map(([a,b])=>'<dt>'+a+'</dt><dd>'+b+'</dd>').join('')+'</dl>';

const SEC='<div class="toolbar trainingPageHeader isFlush formSection"><h3>Saisons</h3><button type="button" class="primary iconAddButton" aria-label="Saison anlegen">'+ic('add')+'</button></div>';
const badge={l:'<span class="trainingStatus done">läuft</span>',p:'<span class="trainingStatus planned">geplant</span>',b:'<span class="trainingStatus">beendet</span>',a:'<span class="trainingStatus">abgeschlossen</span>'};
const S28=b=>tap('2027/2028','01.07.2027 – 30.06.2028',badge[b]),S27=b=>tap('2026/2027','01.07.2026 – 30.06.2027',badge[b]);
const block=t=>'<button type="button" class="accent isBlock adminListAction">'+t+'</button>';
const seasons=(...r)=>'<div class="rrList formField">'+r.join('')+'</div>';
const SECTIONS={
 fruehjahr:SEC+seasons(S28('p'),S27('l'))+block(ic('sync_alt')+'Wechsel für 2027/2028 planen'),
 faellig:SEC+notice('Die Saison 2026/2027 ist beendet.','Trage fehlende Karten und Spieltage nach. Schließe die Saison danach ab.')+block('Saison 2026/2027 abschließen')+
  notice('6 geplante Wechsel stehen aus.','Sie gehören zur Saison 2027/2028. Sieh sie Dir an und führe sie aus.')+block(ic('sync_alt')+'Geplante Wechsel ansehen')+seasons(S28('l'),S27('b'))
};
const T='Wechsel planen';
const overviewLists=sec('Neu in U12 A (4)')+list(tap('Ben Klein','aus U11 A'),tap('Lena Beispiel','aus U11 A'),tap('Ole Test','aus U11 B'),tap('Tim Muster','aus U11 A'))+
  sec('Neu in U12 B (2)')+list(tap('Ida Probe','aus U11 B'),tap('Mia Ruhe','aus U11 B'));
const season=kv(['Saison','2027/2028'],['Wechsel möglich ab','01.07.2027']);
const stays=box('rrNeutral','info','Alle anderen bleiben','Spieler ohne geplanten Wechsel bleiben in ihrer Mannschaft.');
const consent=on=>'<label class="rrConsent"><input type="checkbox"'+(on?' checked':'')+'><span>Ich habe die Vorschau geprüft. Entfallene Zusagen und Nominierungen kommen nicht zurück.</span></label>';
const preview=(warn,on)=>head('Wechsel prüfen',true)+
  '<section class="rrCard"><div><b class="rrCardTitle">6 Spieler wechseln</b><div class="rrMuted">Saison 2027/2028 · in 2 neue Mannschaften</div></div>'+
  '<div class="rrBox rrInfo">'+ic('visibility')+'<span><b>Nur Vorschau</b> – es wurde noch nichts geändert.</span></div>'+
  '<div class="rrLabel">Das passiert in den bisherigen Mannschaften</div><div class="rrBullets"><div>'+ic('cancel')+'<span>5 Zusagen werden zu Absagen</span></div><div>'+ic('apparel')+'<span>1 Nominierung wird entfernt</span></div></div></section>'+
  (warn?box('rrWarn','warning','Schließe am besten zuerst die Saison 2026/2027 ab','Nach dem Wechsel kannst Du für diese Spieler keine Karten und Sterne aus der alten Saison mehr nachtragen. Du kannst trotzdem weitermachen.'):'')+
  sec('Neu in U12 A (4)')+list(row('Ben Klein','aus U11 A · 2 Zusagen zu Absagen','person'),row('Lena Beispiel','aus U11 A · 3 Zusagen zu Absagen · 1 Nominierung entfernt','person'),row('Ole Test','aus U11 B · keine Folgen','person'),row('Tim Muster','aus U11 A · offene Sperre bleibt in U11 A','person'))+
  sec('Neu in U12 B (2)')+list(row('Ida Probe','aus U11 B · Rückkehr, frühere Daten sind wieder da','undo'),row('Mia Ruhe','aus U11 B · keine Folgen','person'))+
  box('rrNeutral','lock','Bleibt in der bisherigen Mannschaft','Anwesenheit, Einsätze, Karten, Sterne, Sperren und Notizen.')+
  box('rrNeutral','sync_alt','Geht mit','Name, Jahrgang, Spielbein, Level und Foto. Positionen nur, wenn es sie in der neuen Mannschaft mit gleichem Namen gibt.')+
  '<div class="rrBox rrInfo">'+ic('all_inclusive')+'<span><b>Alles oder nichts:</b> Klappt der Wechsel für einen Spieler nicht, wechselt keiner.</span></div>'+
  consent(on)+actions(btn('primary',ic('sync_alt')+'Jetzt alle wechseln',!on)+(on?'':'<p class="btnHelp">Bestätige zuerst, dass Du die Vorschau geprüft hast.</p>'),btn('secondary','Zurück zur Planung'));
const DIALOGS={
 leer:head(T)+season+box('rrInfo','info','Noch nichts geplant','Lege vorab fest, wer zur neuen Saison die Mannschaft wechselt. Bis Du die Wechsel ausführst, ändert sich nichts.')+stays+actions(btn('primary',ic('add')+'Wechsel hinzufügen')),
 auswahl:head('Spieler auswählen',true)+'<p class="muted">Wer wechselt zur Saison 2027/2028?</p>'+sel('Bisherige Mannschaft','U11 A')+sec('Spieler (3 ausgewählt)')+
  list(check('Alle auswählen','',false),check('Ben Klein','',true),check('Lena Beispiel','',true),check('Tim Muster','',true),check('Jan Neu','schon geplant: U12 B',false),check('Pia Nord','',false))+actions(btn('primary','Weiter '+ic('arrow_forward'))),
 ziel:head('Neue Mannschaft',true)+'<p class="muted">Wohin wechseln die 3 Spieler?</p>'+sel('Neue Mannschaft','U12 A')+'<p class="muted small">Fehlt eine Mannschaft, lege sie zuerst unter „Mannschaften“ an.</p>'+
  '<div class="rrBox rrNeutral">'+ic('visibility')+'<span>Trainer und Mannschaftsadmins beider Mannschaften sehen die Planung sofort als „vorläufig“.</span></div>'+actions(btn('primary','In die Planung übernehmen')),
 uebersicht:head(T)+season+'<div class="rrBox rrInfo">'+ic('visibility')+'<span><b>Nur geplant</b> – es wurde noch kein Spieler gewechselt.</span></div>'+overviewLists+stays+actions(btn('primary',ic('add')+'Wechsel hinzufügen')),
 aendern:head('Wechsel ändern',true)+kv(['Spieler','Ole Test'],['Bisherige Mannschaft','U11 B'])+sel('Neue Mannschaft','U12 A')+actions(btn('primary','Änderung speichern'),btn('secondary',ic('delete')+'Aus Planung entfernen')),
 nicht_moeglich:head(T)+season+box('rrWarn','block','2 Wechsel sind so nicht möglich','Solange sie in der Planung stehen, kannst Du keinen Wechsel ausführen. Tippe auf einen Spieler, um das zu klären.')+
  list(tap('Ida Probe','Ist inzwischen in U11 A. Geplant: U12 B'),tap('Mia Ruhe','Ist nicht mehr im Kader von U11 B'))+btn('secondary isBlock','Beide aus der Planung entfernen')+
  sec('Neu in U12 A (4)')+list(tap('Ben Klein','aus U11 A'),tap('Lena Beispiel','aus U11 A'),tap('Ole Test','aus U11 B'),tap('Tim Muster','aus U11 A'))+actions(btn('primary','Vorschau anzeigen '+ic('arrow_forward'),true)+'<p class="btnHelp">Kläre zuerst die Wechsel, die nicht möglich sind.</p>',btn('secondary',ic('add')+'Wechsel hinzufügen')),
 klaeren:head('Wechsel klären',true)+kv(['Spieler','Ida Probe'],['Geplant','von U11 B zu U12 B'],['Heute in','U11 A'])+box('rrWarn','sync_alt','Ida Probe hat inzwischen gewechselt','Du kannst die Planung übernehmen. Dann geht es zur neuen Saison von U11 A zu U12 B.')+actions(btn('primary','Planung übernehmen'),btn('secondary',ic('delete')+'Aus Planung entfernen')),
 bereit:head(T)+season+'<div class="rrBox rrInfo">'+ic('visibility')+'<span><b>Nur geplant</b> – es wurde noch kein Spieler gewechselt.</span></div>'+overviewLists+actions(btn('primary','Vorschau anzeigen '+ic('arrow_forward')),btn('secondary',ic('add')+'Wechsel hinzufügen')),
 vorschau:preview(true,false),
 bestaetigt:preview(false,true),
 geaendert:head('Wechsel prüfen')+box('rrWarn','sync','Seit der Vorschau hat sich etwas geändert.','Bitte sieh Dir die Vorschau noch einmal an. Es wurde kein Spieler gewechselt.')+actions(btn('primary','Vorschau neu laden')),
 ergebnis:head('Spieler wechseln')+'<section class="rrCard rrHero"><div class="rrHeroIcon success">'+ic('check_circle')+'</div><h3>6 Spieler gewechselt</h3><p class="rrHeroText">Die geplanten Wechsel zur Saison <b>2027/2028</b> sind erledigt.</p></section>'+
  list(row('Neu in U12 A: 4 Spieler','3 aus U11 A · 1 aus U11 B','groups'),row('Neu in U12 B: 2 Spieler','2 aus U11 B','groups'))+
  '<div class="rrBox rrNeutral"><div class="rrBullets"><div>'+ic('history')+'<span>Gewechselt am 05.07.2027 um 18:40 Uhr. Die Wechsel sind im Protokoll festgehalten.</span></div><div>'+ic('undo')+'<span>Ein Versehen? Hole einzelne Spieler über „Spieler wechseln“ zurück. Ihre früheren Daten sind dann wieder da.</span></div></div></div>'+actions(btn('primary','Fertig')),
 abschluss_vorher:null,
 abschluss_nachher:null,
 stilllegen:head('Mannschaft deaktivieren')+box('rrWarn','block','U11 B hat noch aktive Spieler','Du kannst die Mannschaft erst deaktivieren, wenn sie keine aktiven Spieler mehr hat. Es wurde nichts geändert.')+
  sec('Aktive Spieler (3)')+list(row('Ida Probe','','person'),row('Mia Ruhe','','person'),row('Ole Test','','person'))+
  box('rrNeutral','sync_alt','1 Wechsel in diese Mannschaft ist geplant','Plane ihn unter „Saisons“ um, bevor Du die Mannschaft deaktivierst.',['Jan Neu, Saison 2027/2028'])+
  '<p class="muted small">Spieler, die den Verein verlassen, nimmt der Mannschaftsadmin aus dem aktiven Kader.</p>'+actions(btn('primary',ic('sync_alt')+'Spieler wechseln'))
};
const teamCard=(name,items)=>'<section class="rrCard"><b class="rrCardTitle">'+name+'</b><div class="rrBullets">'+items.map(([i,t])=>'<div>'+ic(i)+'<span>'+t+'</span></div>').join('')+'</div></section>';
const abschluss=neu=>head('Saison abschließen')+kv(['Saison','2026/2027'],['Zeitraum','01.07.2026 – 30.06.2027'])+'<div class="rrBox rrNeutral">'+ic('visibility')+'<span><b>Nur Vorschau</b> – es wurde noch nichts geändert.</span></div>'+sec('Mannschaften (2)')+
  teamCard('U11 A',[['block','1 offene Sperre verfällt'],...(neu?[['sync_alt','3 geplante Wechsel zur neuen Saison stehen noch aus']]:[])])+teamCard('U11 B',neu?[['sync_alt','3 geplante Wechsel zur neuen Saison stehen noch aus']]:[['check_circle','Nichts mehr offen']])+
  (neu?box('rrNeutral','info','Geplante Wechsel bleiben erhalten','Du kannst sie nach dem Abschluss ausführen.'):'');
DIALOGS.abschluss_vorher=abschluss(false);DIALOGS.abschluss_nachher=abschluss(true);
const TEAM=open=>'<details class="rrList adminListAction"'+(open?' open':'')+'><summary class="rrRow">'+ic('sync_alt')+main('Geplante Wechsel','2 gehen · 1 kommt')+'<span class="trainingStatus">vorläufig</span>'+ic('expand_more')+'</summary>'+
  row('Ben Klein','geht zu U12 A','arrow_forward')+row('Lena Beispiel','geht zu U12 A','arrow_forward')+row('Nele West','kommt aus U10 A','person_add')+
  '<div class="rrRow">'+main('','Geplant zur Saison 2027/2028 ab 01.07.2027. Bis dahin kann der Vereinsadmin noch etwas ändern.')+'</div></details>';

(async()=>{
 const b=await chromium.launch();
 await Promise.all(['light','dark'].map(async theme=>{
  const ctx=await b.newContext({viewport:{width:390,height:844},deviceScaleFactor:2,colorScheme:theme,locale:'de-DE'});
  await ctx.addInitScript(t=>localStorage.setItem('kaderkompass-theme-preference',t),theme);
  const page=await ctx.newPage();page.setDefaultTimeout(5000);const errs=[];page.on('pageerror',e=>errs.push(e.message.slice(0,160)));
  await page.clock.setFixedTime(new Date('2027-04-12T10:00:00Z'));
  await page.route('**/*',async r=>{const u=new URL(r.request().url());
   if(u.pathname.endsWith('/supabase.js'))return r.fulfill({contentType:'application/javascript',body:STUB});
   if(u.hostname==='app.local'){const p=u.pathname==='/'?REPO+'/index.html':REPO+decodeURIComponent(u.pathname);if(!fs.existsSync(p))return r.fulfill({status:404,body:''});
    if(u.pathname==='/'){let s=fs.readFileSync(p,'utf8');const i=s.indexOf('<script type="module">'),j=s.indexOf('</script>',i);return r.fulfill({contentType:'text/html',body:s.slice(0,j)+HOOK+s.slice(j)});}
    return r.fulfill({path:p});}
   return r.abort();});
  await page.goto('https://app.local/');await page.waitForFunction(()=>window.__x);await page.waitForTimeout(500);
  await page.evaluate(()=>{
   __x.ctx({team:'tA',role:'admin',user:{id:'u'},club:'c1',cm:true});
   const mk=(i,f,l,lvl)=>({id:'p'+i,team_id:'tA',name:f+' '+l,first_name:f,last_name:l,birth_year:2016,level:lvl,active:true,positions:[],created_at:'2026-08-01T10:00:00Z'});
   __x.set({players:[mk(1,'Ben','Klein','Stark'),mk(2,'Lena','Beispiel','Profi')],inactivePlayers:[],trainings:[],matchdays:[]});
   document.getElementById('appView').classList.remove('hidden');document.getElementById('loginView').classList.add('hidden');try{__x.renderAll()}catch(e){}
   window.__db={clubs:{id:'c1',name:'FC Beispiel',short_name:'FCB'},teams:[{id:'tA',name:'U11 A',active:true}]};
   window.__rpc={e04_club_season_hints:[],e04_club_season_calendar:{migrated:true,current_club_season_id:'s27',seasons:[{id:'s27',name:'2026/2027',start_date:'2026-07-01',end_date:'2027-06-30',is_closed:false},{id:'s28',name:'2027/2028',start_date:'2027-07-01',end_date:'2028-06-30',is_closed:false}]}};
  });
  await page.evaluate(()=>document.fonts.ready);
  const over=async(name,root)=>{await page.setViewportSize({width:360,height:844});await page.waitForTimeout(60);
   const o=await page.evaluate(r=>[...document.querySelectorAll(r+' *')].filter(e=>e.clientWidth>0&&e.scrollWidth>e.clientWidth+1&&getComputedStyle(e).display!=='inline').map(e=>e.className||e.tagName),root);if(o.length)errs.push('360px '+name+': '+o.slice(0,4).join(','));};
  const shotEl=async(sel,name)=>page.locator(sel).first().screenshot({path:`${OUT}/${name}_${theme}.png`});
  // 1 · Vereinsbereich
  await page.evaluate(()=>{showTab('settings');openMehrPage('club');});await page.waitForTimeout(500);await page.evaluate(()=>{__x.ctx({club:'c1',cm:true});return e04RenderClubSeasons('c1');});await page.waitForTimeout(200);
  await page.setViewportSize({width:390,height:1800});await shotEl('#e04ClubSeasonsSection','1_vorher');
  for(const [n,h] of Object.entries(SECTIONS)){await page.evaluate(h=>{document.getElementById('e04ClubSeasonsSection').innerHTML=h;},h);await over(n,'#e04ClubSeasonsSection');await page.setViewportSize({width:390,height:1800});await shotEl('#e04ClubSeasonsSection','1_'+n);}
  // 2 · Dialoge
  for(const [n,h] of Object.entries(DIALOGS)){
   await page.evaluate(h=>{const c=document.getElementById('modalContent');c.innerHTML='<div class="rrView">'+h+'</div>';document.getElementById('modal').classList.add('show');const m=document.querySelector('.modalbox');for(const x of [m,c]){x.style.maxHeight='none';x.style.height='auto';x.style.overflow='visible';}},h);
   await over(n,'.modalbox');await page.setViewportSize({width:390,height:2600});await page.waitForTimeout(80);await shotEl('.modalbox','2_'+n);
  }
  // 3 · Mannschaft: Ansicht für Trainer und Mannschaftsadmins
  await page.evaluate(()=>{closeModal();__x.ctx({role:'trainer',cm:false});showTab('players');__x.renderPlayers();});await page.setViewportSize({width:390,height:1400});await page.waitForTimeout(300);
  await shotEl('#players','3_vorher');
  for(const [n,o] of [['zu',false],['offen',true]]){await page.evaluate(h=>{document.getElementById('mockPlan')?.remove();document.getElementById('playerTable').insertAdjacentHTML('beforebegin','<div id="mockPlan">'+h+'</div>');},TEAM(o));await over('trainer '+n,'#mockPlan');await page.setViewportSize({width:390,height:1400});await shotEl('#players','3_'+n);}
  console.log(theme,'Fehler:',errs);await ctx.close();
 }));
 await b.close();
})();
