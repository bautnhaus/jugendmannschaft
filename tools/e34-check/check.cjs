// E-34 Prüfung: Hinweis „Neu in KADAssist“ auf der Startseite und Tour-Seite neu/teambildung.html.
// Lädt das echte index.html mit einem Stub statt Supabase (keine Datenbank, kein Netz außer Icon-Schrift).
//   node tools/e34-check/check.cjs            (Prüfungen)
//   SHOTS=<Ordner> node tools/e34-check/check.cjs   (zusätzlich Bilder hell/dunkel)
const {chromium}=require('playwright');const fs=require('fs');const path=require('path');
const REPO=path.resolve(__dirname,'../..');const SHOTS=process.env.SHOTS||'';if(SHOTS)fs.mkdirSync(SHOTS,{recursive:true});
const STUB=`const chain=(r)=>{const p=new Proxy(function(){}, {get(t,k){if(k==='then')return (res,rej)=>Promise.resolve(typeof r==='function'?r():r).then(res,rej);return ()=>p;},apply(){return p;}});return p;};
export function createClient(){return {
 auth:{getSession:async()=>({data:{session:{access_token:'x'}},error:null}),getUser:async()=>({data:{user:null},error:null}),onAuthStateChange:()=>({data:{subscription:{unsubscribe(){}}}}),signOut:async()=>({})},
 from:(t)=>chain(()=>({data:[],error:null})),rpc:(n)=>chain(()=>({data:[],error:null})),
 storage:{from:()=>({createSignedUrl:async()=>({data:null}),upload:async()=>({})})},
 functions:{invoke:async()=>({data:null,error:{message:'stub'}})},
 channel:()=>({on(){return this},subscribe(){return this}}),removeChannel(){}};}`;
const HOOK="window.__x={st:()=>state,set(o){Object.assign(state,o)},ctx(o){if('team'in o)team=o.team;if('member'in o)clubMemberOnlyMode=o.member;if('user'in o)currentUser=o.user;},renderDashboard};";
let ok=0,bad=0;const check=(name,cond,info='')=>{if(cond){ok++;console.log('OK  ',name);}else{bad++;console.log('FAIL',name,info);}};
async function open(b,{W=390,theme='light',now=null,storage={}}={}){
 const ctx=await b.newContext({viewport:{width:W,height:844},deviceScaleFactor:SHOTS?2:1,colorScheme:theme});
 await ctx.addInitScript(([t,st])=>{if(!sessionStorage.getItem('__init')){sessionStorage.setItem('__init','1');localStorage.setItem('kaderkompass-theme-preference',t);for(const k in st)localStorage.setItem(k,st[k]);}},[theme,storage]);
 if(now)await ctx.addInitScript(n=>{const R=Date;const f=new R(n).getTime();globalThis.Date=class extends R{constructor(...a){super(...(a.length?a:[f]));}static now(){return f;}};},now);
 const ext=[];
 await ctx.route('**/*',async r=>{const u=new URL(r.request().url());
  if(u.hostname==='cdn.jsdelivr.net')return r.fulfill({contentType:'application/javascript',body:STUB});
  if(u.hostname==='app.local'){let p=u.pathname==='/'?REPO+'/index.html':REPO+decodeURIComponent(u.pathname);if(!fs.existsSync(p))return r.fulfill({status:404,body:''});
   if(u.pathname==='/'){let s=fs.readFileSync(p,'utf8');const i=s.indexOf('<script type="module">');const j=s.indexOf('</script>',i);s=s.slice(0,j)+HOOK+s.slice(j);return r.fulfill({contentType:'text/html',body:s});}
   return r.fulfill({path:p});}
  ext.push(u.hostname);return r.continue();});
 const page=await ctx.newPage();const errs=[];page.on('pageerror',e=>errs.push(e.message.slice(0,160)));
 return {ctx,page,errs,ext};
}
async function dash(page,{team=true,member=false}={}){
 await page.goto('https://app.local/');await page.waitForTimeout(1000);
 await page.evaluate(([team,member])=>{const T='e3400000-0000-4000-8000-0000000000a1';
  __x.ctx({team:team?T:null,member,user:{id:'u'}});__x.set({players:[],inactivePlayers:[],trainings:[],matchdays:[]});
  document.getElementById('appView').classList.remove('hidden');document.getElementById('loginView').classList.add('hidden');
  showTab('dashboard');__x.renderDashboard();},[team,member]);
 await page.waitForTimeout(150);
}
const shown=page=>page.evaluate(()=>!!document.querySelector('#appNewsSlot .appNews'));
(async()=>{
 const b=await chromium.launch();
 // 1 · Hinweis sichtbar, Aufbau, Maße bei 360 und 390
 for(const W of [360,390])for(const theme of ['light','dark']){
  const {ctx,page,errs}=await open(b,{W,theme,now:'2026-12-20T10:00:00Z'});await dash(page);
  const m=await page.evaluate(()=>{const n=document.querySelector('.appNews');if(!n)return null;const r=s=>n.querySelector(s).getBoundingClientRect();
   return {title:n.querySelector('b').textContent,badge:n.querySelector('b .appNewsBadge')?.textContent,badgeH:Math.round(r('.appNewsBadge').height),tour:n.querySelector('button.primary').textContent.replace('arrow_forward','').trim(),close:n.querySelector('.appNewsClose').getAttribute('aria-label'),
    hidden:[...n.querySelectorAll('.material-symbols-outlined')].every(s=>s.getAttribute('aria-hidden')==='true'),
    tourH:Math.round(r('button.primary').height),closeH:Math.round(r('.appNewsClose').height),overflow:document.documentElement.scrollWidth>innerWidth,
    after:n.parentElement.nextElementSibling.id,before:n.parentElement.previousElementSibling.className};});
  check(`Hinweis sichtbar ${W} ${theme}`,m&&m.title==='NeuTeams nach Stärke'&&m.badge==='Neu'&&m.badgeH===22&&m.tour==='Tour ansehen'&&m.close==='Hinweis schließen',JSON.stringify(m));
  check(`Symbole für Screenreader ausgeblendet ${W} ${theme}`,m&&m.hidden);
  check(`Knöpfe 40px, nichts zu breit ${W} ${theme}`,m&&m.tourH>=40&&m.closeH>=40&&!m.overflow,JSON.stringify(m));
  check(`Position unter der Begrüßung ${W} ${theme}`,m&&m.before==='dashboardWelcome'&&m.after==='clubMemberWelcome',JSON.stringify(m));
  check(`keine Fehler ${W} ${theme}`,!errs.length,errs.join(' | '));
  if(SHOTS&&W===390){await page.screenshot({path:`${SHOTS}/E34_startseite_${theme}.png`});}
  await ctx.close();}
 // 2 · ✕ schließt und merkt sich das
 {const {ctx,page}=await open(b,{now:'2026-12-20T10:00:00Z'});await dash(page);
  await page.click('.appNewsClose');
  check('✕ blendet aus',!(await shown(page)));
  check('✕ merkt sich die Neuigkeit',await page.evaluate(()=>localStorage.getItem('kadassist-news-seen'))==='2026-12-e06-teambildung');
  await page.evaluate(()=>__x.renderDashboard());check('nach erneutem Anzeigen weg',!(await shown(page)));
  await page.reload();await dash(page);check('nach Neuladen weg',!(await shown(page)));
  await ctx.close();}
 // 3 · Tour ansehen öffnet die Tour in neuem Fenster und blendet aus
 {const {ctx,page}=await open(b,{now:'2026-12-20T10:00:00Z'});await dash(page);
  const [pop]=await Promise.all([ctx.waitForEvent('page'),page.click('.appNews button.primary')]);
  await pop.waitForLoadState();
  check('Tour öffnet sich in neuem Fenster',pop.url()==='https://app.local/neu/teambildung.html',pop.url());
  check('Tour ansehen blendet aus und merkt sich das',!(await shown(page))&&await page.evaluate(()=>localStorage.getItem('kadassist-news-seen'))==='2026-12-e06-teambildung');
  await ctx.close();}
 // 4 · Wer sieht den Hinweis nicht
 {const {ctx,page}=await open(b,{now:'2026-12-20T10:00:00Z'});
  await dash(page,{team:false});check('ohne Mannschaft kein Hinweis',!(await shown(page)));
  await dash(page,{member:true});check('reines Vereinsmitglied: kein Hinweis',!(await shown(page)));
  await ctx.close();}
 {const {ctx,page}=await open(b,{now:'2026-12-20T10:00:00Z',storage:{'kadassist-news-seen':'2026-12-e06-teambildung'}});await dash(page);
  check('schon gesehen: kein Hinweis',!(await shown(page)));await ctx.close();}
 {const {ctx,page}=await open(b,{now:'2026-12-20T10:00:00Z',storage:{'kadassist-news-seen':'alte-neuigkeit'}});await dash(page);
  check('andere (alte) Neuigkeit gesehen: Hinweis erscheint',await shown(page));await ctx.close();}
 // 5 · Zeitraum
 {const {ctx,page}=await open(b,{now:'2027-03-31T10:00:00Z'});await dash(page);check('am 31.03.2027 noch sichtbar',await shown(page));await ctx.close();}
 {const {ctx,page}=await open(b,{now:'2027-04-01T10:00:00Z'});await dash(page);check('ab 01.04.2027 ausgeblendet',!(await shown(page)));await ctx.close();}
 // 6 · Tour-Seite
 for(const W of [360,390])for(const theme of ['light','dark']){
  const {ctx,page,errs,ext}=await open(b,{W,theme});
  await page.goto('https://app.local/neu/teambildung.html');await page.waitForTimeout(600);
  const t=await page.evaluate(()=>{const img=[...document.querySelectorAll('.slide:first-child img')].find(x=>getComputedStyle(x).display!=='none');const ir=img.getBoundingClientRect(),nav=document.querySelector('.nav').getBoundingClientRect(),bar=document.querySelector('.bar').getBoundingClientRect();
   return {theme:document.documentElement.getAttribute('data-theme'),overflow:document.documentElement.scrollWidth>innerWidth||document.documentElement.scrollHeight>innerHeight,
   tokens:getComputedStyle(document.body).backgroundColor!=='rgba(0, 0, 0, 0)'&&getComputedStyle(document.documentElement).getPropertyValue('--accent-fill').trim()!=='',
   slides:document.querySelectorAll('.slide').length,img:img.complete&&img.naturalWidth>0?img.getAttribute('src'):null,alt:img.alt,
   fits:ir.top>=bar.bottom-1&&ir.bottom<=nav.top+1&&ir.width>=200,onlyImages:[...document.querySelectorAll('.slide')].every(sl=>sl.textContent.trim()===''),
   close:!!document.getElementById('close'),small:[...document.querySelectorAll('button.go')].every(x=>x.getBoundingClientRect().height>=44)};});
  check(`Tour ${W} ${theme}: Tokens geladen, Theme wie App, 7 Bilder, Bild passt ganz auf den Schirm`,t.theme===theme&&t.tokens&&t.slides===7&&t.img&&t.img.endsWith(`1_${theme}.webp`)&&t.fits&&!t.overflow&&t.small&&t.close,JSON.stringify(t));
  check(`Tour ${W} ${theme}: nur Bilder, Text als Bildbeschreibung`,t.onlyImages&&t.alt.startsWith('Schritt 1 von 7: Teams bilden.'),t.alt);
  if(SHOTS&&W===390)await page.screenshot({path:`${SHOTS}/E34_tour_${theme}.png`});
  await page.click('#next');await page.waitForTimeout(700);
  const cur=await page.evaluate(()=>[...document.querySelectorAll('.dot')].findIndex(d=>d.getAttribute('aria-current')==='true'));
  for(let k=0;k<5;k++){await page.click('#next');await page.waitForTimeout(600);}
  const last=await page.evaluate(()=>document.getElementById('next').textContent);
  check(`Tour ${W} ${theme}: Weiter blättert, am Ende „Fertig“`,cur===1&&last==='Fertig',cur+' '+last);
  const extTour=[...ext];
  await page.click('#next');await page.waitForTimeout(900);
  check(`Tour ${W} ${theme}: „Fertig“ führt zurück zur App`,page.url()==='https://app.local/',page.url());
  check(`Tour ${W} ${theme}: lädt nichts von fremden Servern`,extTour.length===0,extTour.join(','));
  check(`Tour ${W} ${theme}: keine Fehler`,!errs.length,errs.join(' | '));
  await ctx.close();}
 await b.close();
 console.log(`\n${ok} OK, ${bad} FAIL`);process.exit(bad?1:0);
})();
