const {chromium}=require('playwright');const fs=require('fs');
const REPO=require('path').resolve(__dirname,'../../..');const D=__dirname;
(async()=>{
 const b=await chromium.launch();const out=(process.env.OUT||'/tmp/ds-render')+'/nachher';fs.mkdirSync(out,{recursive:true});
 const S=require('./E-12-25_markup.cjs');
 const css=fs.readFileSync(REPO+'/docs/design-system/tokens/tokens.css','utf8')+fs.readFileSync(REPO+'/docs/design-system/vorschlaege/E-12-25_vorschlag.css','utf8');
 const items=[];for(const [k,v] of Object.entries(S)){if(typeof v==='function'){items.push([k+'_aus',v(false)]);items.push([k+'_an',v(true)]);}else items.push([k,v]);}
 for(const theme of ['light','dark']){
  const ctx=await b.newContext({viewport:{width:390,height:844},deviceScaleFactor:2,colorScheme:theme});const page=await ctx.newPage();
  page.on('pageerror',e=>console.log('pageerror',e.message.slice(0,150)));
  await page.route('**/*',async r=>{const u=new URL(r.request().url());
   if(u.hostname==='cdn.jsdelivr.net')return r.fulfill({contentType:'application/javascript',body:fs.readFileSync(D+'/stub.js','utf8')});
   if(u.hostname==='app.local'){let p=REPO+decodeURIComponent(u.pathname);if(u.pathname==='/')p=REPO+'/index.html';if(!fs.existsSync(p))return r.fulfill({status:404,body:''});
     let body=fs.readFileSync(p);if(p.endsWith('index.html'))body=body.toString().replace('<head>','<head><script>localStorage.setItem("kaderkompass-theme-preference","'+theme+'");</script>');
     return r.fulfill({contentType:p.endsWith('.js')?'application/javascript':'text/html',body});}
   return r.continue();});
  await page.goto('https://app.local/');await page.waitForTimeout(1500);
  await page.addStyleTag({content:css});await page.evaluate(()=>document.fonts.ready);
  for(const [name,html] of items){
   await page.evaluate(h=>{const c=document.getElementById('modalContent');c.innerHTML='<div class="ds">'+h+'</div>';document.getElementById('modal').classList.add('show');c.scrollTop=0;},html);
   await page.waitForTimeout(250);
   const h=await page.evaluate(()=>{const m=document.querySelector('.modalbox');m.style.maxHeight='none';m.style.height='auto';const c=document.getElementById('modalContent');c.style.maxHeight='none';c.style.overflow='visible';return m.scrollHeight;});
   await page.setViewportSize({width:390,height:Math.max(844,h+80)});await page.waitForTimeout(150);
   await (await page.$('.modalbox')).screenshot({path:`${out}/${name}_${theme}_full.png`});
   await page.setViewportSize({width:390,height:844});
  }
  await ctx.close();}
 await b.close();})();
