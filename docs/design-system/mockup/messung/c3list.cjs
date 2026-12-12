const postcss=require('postcss');const fs=require('fs');
const s=fs.readFileSync('/home/user/jugendmannschaft/index.html','utf8');
const markup=s.replace(/<style[\s\S]*?<\/style>/g,'');
const has=c=>new RegExp('(^|[^\\w-])'+c.replace(/[-]/g,'\\-')+'($|[^\\w-])').test(markup);
const re=/<style([^>]*)>([\s\S]*?)<\/style>/g;let m;const out=[];let id=0;
while((m=re.exec(s))){if(/designTokens/.test(m[1]))continue;const line0=s.slice(0,m.index).split('\n').length;
 postcss.parse(m[2]).walkDecls(d=>{const hs=d.value.match(/#[0-9a-fA-F]{3,8}\b/g);if(!hs)return;const r=d.parent;if(r.type!=='rule'){out.push({sel:'@'+r.name,prop:d.prop,val:d.value,live:true});return;}
  for(const sel of r.selectors){const cls=[...sel.matchAll(/\.([\w-]+)/g)].map(x=>x[1]);const ids=[...sel.matchAll(/#([\w-]+)/g)].map(x=>x[1]).filter(x=>!/^[0-9a-f]{3,8}$/i.test(x)||true);
   const dead=cls.filter(c=>!has(c));const th=/data-theme="dark"/.test(sel)?'dark':/data-theme="light"/.test(sel)?'light':'beide';
   out.push({line:line0+(d.source?.start?.line||1)-1,sel:sel.replace(/\s+/g,' ').trim(),prop:d.prop,val:d.value,hex:hs,th,dead,custom:d.prop.startsWith('--')});}});}
fs.writeFileSync('../c3_all.json',JSON.stringify(out));
const live=out.filter(x=>!x.dead||!x.dead.length);console.log('Einträge',out.length,'tot',out.length-live.length,'lebendig',live.length,'davon custom',live.filter(x=>x.custom).length);
