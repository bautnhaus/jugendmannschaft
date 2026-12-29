// E-37 (Vorschlag) · Hinweis „Neu in KADAssist“ je Rolle. Vorher = heutige App, Nachher = eingesetzter Hinweis (vorhandene Bausteine E-34/E-35).
// Vereinsadmins starten immer unter „Mehr“, auch mit zusätzlicher Trainerrolle (loadApp: clubAdminHome). Darum gibt es genau zwei Fälle.
//   OUT=<Ordner> node docs/design-system/mockup/E37_neuigkeit_je_rolle_mockup.cjs
const {chromium}=require('playwright');const fs=require('fs');const path=require('path');
const REPO=path.resolve(__dirname,'../../..'),OUT=process.env.OUT;fs.mkdirSync(OUT,{recursive:true});
const STUB=fs.readFileSync(REPO+'/docs/e04-paket-4b/test/app.cjs','utf8').split('const STUB=`')[1].split('`;\n')[0].replace("name:'SV Test'","name:'SV Musterstadt'");
const HOOK=";window.__x={load:async()=>{currentUser={id:'u1',email:'test@example.invalid'};await loadApp();}};";
const ADMIN=['Wechsel zur neuen Saison planen','Lege vorab fest, wer die Mannschaft wechselt. Die Tour zeigt Dir in 8 Schritten, wie es geht.'],TRAINER=['Geplante Wechsel','Für Deine Mannschaft sind Wechsel zur neuen Saison geplant. Die Tour zeigt Dir in 4 Schritten, wo Du sie siehst.'];
const CASES={'1_vereinsadmin_mehr':[false,true,ADMIN],'2_trainer':[true,false,TRAINER]};
(async()=>{const b=await chromium.launch();
 await Promise.all(['light','dark'].flatMap(t=>[360,390].map(w=>[t,w])).map(async([theme,W])=>{for(const c in CASES){const [team,club,[title,text]]=CASES[c];
  const ctx=await b.newContext({viewport:{width:W,height:700},deviceScaleFactor:2,colorScheme:theme,locale:'de-DE',timezoneId:'Europe/Berlin'});
  await ctx.addInitScript(t=>{localStorage.setItem('kaderkompass-theme-preference',t);localStorage.setItem('kadassist-news-seen','2026-12-e06-teambildung');},theme);
  const page=await ctx.newPage();await page.clock.setFixedTime(new Date('2027-04-12T10:00:00Z'));
  await page.route('**/*',r=>{const u=new URL(r.request().url());if(u.pathname.endsWith('/supabase.js'))return r.fulfill({contentType:'application/javascript',body:STUB});if(u.hostname!=='app.local')return r.abort();
   const p=u.pathname==='/'?REPO+'/index.html':REPO+decodeURIComponent(u.pathname);if(!fs.existsSync(p)||fs.statSync(p).isDirectory())return r.fulfill({status:404,body:''});
   if(u.pathname==='/'){let s=fs.readFileSync(p,'utf8');const i=s.indexOf('<script type="module">'),j=s.indexOf('</script>',i);return r.fulfill({contentType:'text/html',body:s.slice(0,j)+HOOK+s.slice(j)});}return r.fulfill({path:p});});
  await page.goto('https://app.local/');await page.waitForFunction(()=>window.__x);
  await page.evaluate(async([team,club])=>{__cal.current_club_season_id='s27';__rpc.is_club_admin=club;__db.team_member_roles=team?[{user_id:'u1',team_id:'t1',role:'trainer'}]:[];__db.club_members=[{user_id:'u1',club_id:'c1'}];await __x.load();
   if(!team)openMehrPage('home');else showTab('dashboard');},[team,club]);
  await page.evaluate(()=>document.fonts.ready);await page.waitForTimeout(400);await page.screenshot({path:`${OUT}/${c}_vorher_${W}_${theme}.png`});
  const over=await page.evaluate(([team,title,text])=>{const ic=n=>'<span class="material-symbols-outlined" aria-hidden="true">'+n+'</span>';let s=document.getElementById('appNewsSlot');if(!team){s=document.createElement('div');document.querySelector('.mehrHomeHeader').after(s);}
   s.innerHTML='<div class="notice withIcon appNews">'+ic('new_releases')+'<div><b><span class="appNewsBadge">Neu</span>'+title+'</b>'+text+'<div class="appNewsActions"><button type="button" class="primary md">Tour ansehen'+ic('arrow_forward')+'</button></div></div><button type="button" class="iconButton appNewsClose">'+ic('close')+'</button></div>';return document.documentElement.scrollWidth>innerWidth;},[team,title,text]);
  await page.waitForTimeout(100);await page.screenshot({path:`${OUT}/${c}_nachher_${W}_${theme}.png`});console.log(c,W,theme,over?'FAIL Überlauf':'OK');await ctx.close();}}));
 await b.close();})();
