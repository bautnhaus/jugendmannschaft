// E04 Paket 2b · Vorschau. Aufruf: REPO=<Repo> OUT=<Bildordner> node E04_2b_mockup.cjs, danach python3 compose.py <Bildordner> <Zielordner>
// E04 Paket 2b · Vorschau: Termine nach Datum (nur überführte Vereine). Echte index.html mit Stub, 390/360, Hell/Dunkel.
const {chromium}=require('playwright');const fs=require('fs');const path=require('path');
const REPO=process.env.REPO;const OUT=process.env.OUT;fs.mkdirSync(OUT,{recursive:true});
const STUB=`const chain=(r)=>{const p=new Proxy(function(){}, {get(t,k){if(k==='then')return (res,rej)=>Promise.resolve(typeof r==='function'?r():r).then(res,rej);return ()=>p;},apply(){return p;}});return p;};
export function createClient(){return {
 auth:{getSession:async()=>({data:{session:{access_token:'x'}},error:null}),getUser:async()=>({data:{user:null},error:null}),onAuthStateChange:()=>({data:{subscription:{unsubscribe(){}}}}),signOut:async()=>({})},
 from:(t)=>chain(()=>({data:[],error:null})),rpc:(n)=>chain(()=>({data:[],error:null})),
 storage:{from:()=>({createSignedUrl:async()=>({data:null}),upload:async()=>({})})},
 functions:{invoke:async()=>({data:null,error:{message:'stub'}})},
 channel:()=>({on(){return this},subscribe(){return this}}),removeChannel(){}};}`;
const HOOK="window.refreshSeriesPreview=refreshSeriesPreview;window.seriesDates=seriesDates;window.fmtDateLong=fmtDateLong;window.__x={set(o){Object.assign(state,o)},ctx(o){if('team'in o)team=o.team;if('role'in o)role=o.role;if('user'in o)currentUser=o.user;}};";
const CSS='html[data-theme] .e04SeasonInfo{margin:var(--space-3) 0 0}html[data-theme] .notice.e04SeasonNotice{margin:var(--space-4) 0 0}';
const KV=(v)=>`<dl class="kvList e04SeasonInfo"><dt>Saison</dt><dd>${v}</dd></dl>`;
const WARN=(t,x)=>`<div class="notice warning e04SeasonNotice" role="alert"><strong>${t}</strong>${x}</div>`;
async function disable(page,help){await page.evaluate(h=>{const b=document.querySelector('.modalbox .toolbar button.primary');b.disabled=true;b.closest('.toolbar').insertAdjacentHTML('afterend','<p class="btnHelp">'+h+'</p>');},help);}
(async()=>{
 const b=await chromium.launch();const report=[];
 for(const theme of ['light','dark'])for(const W of [390,360]){
  const ctx=await b.newContext({viewport:{width:W,height:1500},deviceScaleFactor:2,colorScheme:theme,locale:'de-DE'});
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
  await page.evaluate(()=>{const T='e0400000-0000-4000-8000-0000000000a1';__x.ctx({team:T,role:'admin',user:{id:'u',email:'trainer@example.org'}});
   const t={id:'e0400000-0000-4000-8000-000000000900',date:'2027-06-15',name:'',startTime:'17:00',durationMinutes:90,location:'Sportplatz',status:'planned',note:'',seriesId:null,overrides:{},attendance:{},trainerAttendance:{},teams:{},goalkeepers:{}};
   __x.set({players:[],inactivePlayers:[],trainings:[t],matchdays:[]});
   document.getElementById('appView').classList.remove('hidden');document.getElementById('loginView').classList.add('hidden');});
  const tag=`${W}_${theme}`;
  const shot=async n=>{await page.evaluate(()=>document.fonts.ready);await page.waitForTimeout(250);
    const m=await page.evaluate(()=>({ov:document.documentElement.scrollWidth>innerWidth||[...document.querySelectorAll('.modalbox *')].some(e=>e.scrollWidth>e.clientWidth+1&&getComputedStyle(e).overflowX==='hidden')}));report.push(tag+' '+n+' '+JSON.stringify(m));
    await page.locator('.modalbox').screenshot({path:`${OUT}/${n}_${tag}.png`});};
  // A/B Training anlegen
  await page.evaluate(()=>{addTraining();document.getElementById('trainingDate').value='2027-03-16';});await shot('A0_vorher');
  await page.evaluate(k=>document.getElementById('trainingDateField').insertAdjacentHTML('afterend',k),KV('2026/2027'));await shot('A1_nachher');
  await page.evaluate(w=>{document.querySelector('.e04SeasonInfo').remove();document.getElementById('trainingDate').value='2027-07-13';document.getElementById('trainingDateField').insertAdjacentHTML('afterend',w);},WARN('Keine Saison für dieses Datum','Für dieses Datum gibt es noch keine Saison. Wende Dich an Deinen Vereinsadmin.'));
  await disable(page,'Wähle ein Datum, das in einer Saison liegt.');await shot('B1_keine_saison');
  // C Serie
  await page.evaluate(()=>{closeModal();addTraining();const s=document.getElementById('trainingIsSeries');s.checked=true;toggleTrainingSeriesFields();document.getElementById('seriesStartDate').value='2027-05-04';document.getElementById('seriesEndDate').value='2027-07-27';
    document.querySelectorAll('#seriesWeekdays .weekdayChip').forEach(c=>c.classList.toggle('active',['2','4'].includes(c.dataset.weekday)));refreshSeriesPreview();});
  await shot('C0_vorher');
  await page.evaluate(w=>{const all=seriesDates('2027-05-04','2027-07-27',[2,4]);const ok=all.filter(d=>d<='2027-06-30');const p=document.querySelector('#seriesPreview .seriesPreview');
    p.querySelector('strong').textContent=ok.length+' Trainingstermine werden erstellt';p.children[2].textContent='Letzter Termin: '+fmtDateLong(ok[ok.length-1]);
    document.getElementById('seriesPreview').insertAdjacentHTML('beforeend',w.replace('#N',all.length-ok.length));},WARN('#N Tage werden nicht angelegt','Ab 01.07.2027 gibt es noch keine Saison. Diese Tage kannst Du später ergänzen, wenn Dein Vereinsadmin die Saison angelegt hat.'));
  await shot('C1_nachher');
  // D Training bearbeiten
  await page.evaluate(()=>{closeModal();editTraining('e0400000-0000-4000-8000-000000000900');});await page.waitForTimeout(300);
  await page.evaluate(()=>{document.getElementById('editTrainingDate').value='2027-07-06';});await shot('D0_vorher');
  await page.evaluate(w=>{const f=document.getElementById('editTrainingDate').closest('.formrow')||document.getElementById('editTrainingDate').closest('label');f.insertAdjacentHTML('afterend',w);},WARN('Anderes Datum, andere Saison','Ein Termin kann nur innerhalb seiner Saison verschoben werden. Sage ihn ab und lege ihn in der neuen Saison neu an.'));
  await disable(page,'Wähle ein Datum zwischen 01.07.2026 und 30.06.2027.');await shot('D1_nachher');
  // E Mannschaft anlegen
  await page.evaluate(()=>{closeModal();toggleTeamCreateForm(true);});await page.waitForTimeout(300);await shot('E0_vorher');
  await page.evaluate(()=>{const l=document.getElementById('newTeamSeason').closest('label');l.insertAdjacentHTML('afterend','<dl class="kvList e04SeasonInfo" id="e04TeamSeason"><dt>Saison</dt><dd>2026/2027</dd></dl><p class="muted small adminFormHelp">Die Saison ergibt sich aus der Vereinssaison.</p>');l.classList.add('hidden');});await shot('E1_nachher');
  await page.evaluate(()=>{document.querySelector('#e04TeamSeason dd').textContent='Keine laufende Saison';});await shot('E2_keine');
  report.push(tag+' Fehler:'+JSON.stringify(errs.slice(0,3)));await ctx.close();
 }
 await b.close();console.log(report.join('\n'));
})();
