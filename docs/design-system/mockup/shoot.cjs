const {chromium}=require('playwright');const fs=require('fs');
const REPO=require('path').resolve(__dirname,'../../..');
(async()=>{
 const b=await chromium.launch();
 const out=process.argv[2]||((process.env.OUT||'/tmp/ds-render')+'/vorher');fs.mkdirSync(out,{recursive:true});
 for(const theme of ['light','dark']){
  const ctx=await b.newContext({viewport:{width:390,height:844},deviceScaleFactor:2,colorScheme:theme});
  const page=await ctx.newPage();
  page.on('pageerror',e=>console.log('pageerror',e.message.slice(0,200)));
  await page.route('**/*',async r=>{
   const u=new URL(r.request().url());
   if(u.hostname==='cdn.jsdelivr.net')return r.fulfill({contentType:'application/javascript',body:fs.readFileSync(__dirname+'/stub.js','utf8')});
   if(u.hostname==='app.local'){
     let p=REPO+decodeURIComponent(u.pathname);if(u.pathname==='/')p=REPO+'/index.html';
     if(!fs.existsSync(p))return r.fulfill({status:404,body:''});
     let body=fs.readFileSync(p);
     if(p.endsWith('index.html')){let s=body.toString();const lines=s.split('\n');lines.splice(5370,0,"window.__h={openRestoreReview,exportJSON,openBackupVerification,set(o){if('team'in o)team=o.team;if('name'in o)currentWelcomeTeamName=o.name;if('sa'in o)isSuperAdmin=o.sa;if('role'in o)role=o.role;if('user'in o)currentUser=o.user;getClient();}};");s=lines.join('\n');
       s=s.replace('<head>','<head><script>localStorage.setItem("kaderkompass-theme-preference","'+theme+'");</script>');body=s;}
     const ct=p.endsWith('.js')?'application/javascript':p.endsWith('.html')?'text/html':p.endsWith('.css')?'text/css':'application/octet-stream';
     return r.fulfill({contentType:ct,body});
   }
   return r.continue();
  });
  await page.goto('https://app.local/');
  await page.waitForFunction(()=>window.__h,null,{timeout:15000});
  await page.evaluate(()=>document.fonts.ready);
  const scen=require('./scenarios.cjs');
  for(const [name,fn] of Object.entries(scen)){
    await page.evaluate(fn);
    await page.waitForTimeout(700);
    await page.screenshot({path:`${out}/${name}_${theme}.png`,fullPage:false});
    const h=await page.evaluate(()=>{const m=document.querySelector('#modalContent');return m?m.scrollHeight:0});
    // full modal content capture
    const el=await page.$('#modalContent');
    if(el){await page.evaluate(()=>{const m=document.querySelector('.modalbox');if(m){m.style.maxHeight='none';m.style.height='auto';}const c=document.querySelector('#modalContent');if(c){c.style.maxHeight='none';c.style.overflow='visible'}});
      await page.setViewportSize({width:390,height:Math.max(844,h+80)});await page.waitForTimeout(200);
      await (await page.$('.modalbox')||el).screenshot({path:`${out}/${name}_${theme}_full.png`});
      await page.setViewportSize({width:390,height:844});}
  }
  await ctx.close();
 }
 await b.close();
})();
