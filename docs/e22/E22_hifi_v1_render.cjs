const {chromium}=require('playwright');const fs=require('fs');
const path=require('path');const REPO=path.resolve(__dirname,'../..');const STUB=REPO+'/docs/design-system/mockup/stub.js';const OUT=process.argv[2]||'/tmp/e22-hifi';fs.mkdirSync(OUT,{recursive:true});
const CSS=fs.readFileSync(__dirname+'/E22_hifi_v1.css','utf8');
const I=(n,c='')=>`<span class="material-symbols-outlined ${c}" aria-hidden="true">${n}</span>`;
const row=(icon,tone,text,meta,unread)=>`<button type="button" class="rrRow notifRow${unread?' unread':''}">${unread?'<span class="notifDot" aria-label="ungelesen"></span>':''}${I(icon,'notifIcon '+tone)}<span class="notifBody"><span class="notifText">${text}</span><span class="rrRowSub">${meta}</span></span>${I('arrow_forward_ios','notifChev')}</button>`;
const LIST=(allRead)=>`<div class="detailHeader"><button class="iconBack" type="button" aria-label="Zurück">${I('arrow_back_ios_new')}</button><h2>Benachrichtigungen</h2></div>
${allRead?'':`<div class="notifToolbar"><span class="notifUnread">3 ungelesen</span><button type="button" class="accent md">${I('done_all')}Alle als gelesen</button></div>`}
<div class="rrSection notifDay">Heute</div><div class="rrList">
${row('block','tDanger','Max M. ist für den Spieltag am 19.12. gesperrt (5. gelbe Karte).','Anna K. · 14:32 Uhr',!allRead)}
${row('apparel','tNeutral','Kader für den Spieltag am 19.12. geändert (11 Spieler).','zuletzt Tom B. · 12:05 Uhr',!allRead)}
${row('bookmark_add','tInfo','Lena S. für den Spieltag am 26.12. vorgemerkt.','Tom B. · 09:15 Uhr',false)}
</div><div class="rrSection notifDay">Gestern</div><div class="rrList">
${row('event_busy','tDanger','Training am Di, 15.12., 18:00 Uhr abgesagt.','Anna K. · 19:40 Uhr',!allRead)}
${row('flag','tNeutral','3 Ereignisse beim Training am 14.12. erfasst (2 Sterne, 1 gelbe Karte).','Tom B. · 18:10 Uhr',false)}
${row('check_circle','tSuccess','Training am 14.12. als durchgeführt abgeschlossen (14 von 16 Spielern anwesend).','Tom B. · 18:02 Uhr',false)}
</div><div class="rrSection notifDay">Älter</div><div class="rrList">
${row('person_add','tNeutral','Lena S. in die Mannschaft aufgenommen.','Anna K. · 10.12.2026',false)}
${row('manage_accounts','tNeutral','Anna K. hat dir die Rolle Mannschaftsadmin gegeben.','Anna K. · 08.12.2026',false)}
</div>`;
const EMPTY=`<div class="detailHeader"><button class="iconBack" type="button" aria-label="Zurück">${I('arrow_back_ios_new')}</button><h2>Benachrichtigungen</h2></div><div class="notice neutral withIcon">${I('notifications')}<div><strong class="notifEmptyTitle">Keine Benachrichtigungen</strong>Hier erscheinen Änderungen in Deiner Mannschaft, zum Beispiel abgesagte Trainings oder neue Sperren.</div></div>`;
(async()=>{const b=await chromium.launch();
for(const theme of ['light','dark']){const ctx=await b.newContext({viewport:{width:390,height:844},deviceScaleFactor:2});const page=await ctx.newPage();
page.on('pageerror',e=>console.log('pageerror',e.message.slice(0,120)));
await page.route('**/*',async r=>{const u=new URL(r.request().url());
 if(u.hostname==='cdn.jsdelivr.net')return r.fulfill({contentType:'application/javascript',body:fs.readFileSync(STUB,'utf8')});
 if(u.hostname==='app.local'){let p=REPO+decodeURIComponent(u.pathname);if(u.pathname==='/')p=REPO+'/index.html';if(!fs.existsSync(p))return r.fulfill({status:404,body:''});
  let body=fs.readFileSync(p);if(p.endsWith('index.html'))body=body.toString().replace('<head>','<head><script>localStorage.setItem("kaderkompass-theme-preference","'+theme+'");</script>').replace('</body>','<style id="e22mock">'+CSS+'</style></body>');
  return r.fulfill({contentType:p.endsWith('.js')?'application/javascript':p.endsWith('.html')?'text/html':'application/octet-stream',body});}
 return r.continue();});
await page.goto('https://app.local/');await page.waitForTimeout(2500);
await page.evaluate(({EMPTY})=>{document.getElementById('loginView').classList.add('hidden');document.getElementById('appView').classList.remove('hidden');window.showTab('dashboard');
 const h=document.querySelector('header');h.insertAdjacentHTML('beforeend','<button type="button" class="iconButton notifBell" aria-label="Benachrichtigungen, 3 ungelesen"><span class="material-symbols-outlined" aria-hidden="true">notifications</span><span class="notifCount">3</span></button>');
 const d=document.getElementById('dashboard');d.insertAdjacentHTML('afterend','<section id="notifications" class="tab hidden"></section>');
 const hello=[...d.querySelectorAll('*')].find(e=>e.children.length===0&&e.textContent.trim()==='Hallo!');if(hello)hello.textContent='Hallo, Anna!';},{EMPTY});
await page.evaluate(()=>document.fonts.ready);await page.waitForTimeout(600);
const shot=async n=>{await page.waitForTimeout(400);await page.screenshot({path:`${OUT}/${n}_${theme}.png`});};
await shot('1_dashboard');
const show=async(html,count)=>page.evaluate(({html,count})=>{document.querySelectorAll('section.tab').forEach(s=>s.classList.add('hidden'));const n=document.getElementById('notifications');n.innerHTML=html;n.classList.remove('hidden');n.style.display='block';
 const c=document.querySelector('.notifCount');if(count){c.textContent=count;c.classList.remove('hidden')}else c.classList.add('hidden');window.scrollTo(0,0);},{html,count});
await show(LIST(false),'3');await shot('2_liste');
await show(LIST(true),'');await shot('3_alle_gelesen');
await show(EMPTY,'');await shot('4_leer');
await show(LIST(true),'');await page.evaluate(()=>{const el=document.getElementById('status');el.innerHTML='<span class="material-symbols-outlined" aria-hidden="true">info</span><span class="toastText">Dieser Eintrag ist nicht mehr vorhanden. Er wurde vermutlich gelöscht.</span>';el.className='status show';});await shot('5_nicht_vorhanden');
await page.evaluate(()=>{document.querySelector('.notifCount').textContent='99+';document.querySelector('.notifCount').classList.remove('hidden');document.getElementById('status').className='status'});await page.screenshot({path:`${OUT}/6_badge99_${theme}.png`,clip:{x:0,y:0,width:390,height:60}});
await ctx.close();}
await b.close();})();
