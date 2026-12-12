// node c3apply.cjs in out filterKeys(json array of k-classes or 'all') [onlyIdx json]
const postcss=require('postcss');const fs=require('fs');
const [inF,outF,mapF,selF]=process.argv.slice(2);const M=JSON.parse(fs.readFileSync(mapF,'utf8'));
const want=selF?new Set(JSON.parse(fs.readFileSync(selF,'utf8'))):null;
const norm=x=>x.replace(/\s+/g,' ').trim();
const idx=new Map();M.forEach((x,i)=>{if(x.k!=='zuordnen')return;if(want&&!want.has(i))return;const key=norm(x.sel)+'\u0001'+x.prop+'\u0001'+x.val;if(!idx.has(key))idx.set(key,x);});
let s=fs.readFileSync(inF,'utf8');const re=/(<style([^>]*)>)([\s\S]*?)(<\/style>)/g;let m;const blocks=[];
while((m=re.exec(s)))blocks.push({attr:m[2],start:m.index+m[1].length,end:m.index+m[1].length+m[3].length,root:postcss.parse(m[3])});
let n=0;
for(const b of blocks){if(/designTokens/.test(b.attr))continue;b.root.walkDecls(d=>{const r=d.parent;if(r.type!=='rule')return;
 const x=r.selectors.map(sl=>idx.get(norm(sl)+'\u0001'+d.prop+'\u0001'+d.value)).find(Boolean);if(!x)return;
 let v=d.value;for(const [h,t] of x.best)v=v.split(h).join('var('+t+')');if(v!==d.value){d.value=v;n++;}});}
let out='',pos=0;for(const b of blocks){out+=s.slice(pos,b.start)+(/designTokens/.test(b.attr)?s.slice(b.start,b.end):b.root.toString());pos=b.end;}out+=s.slice(pos);
out=out.split('\\3c ').join('<');fs.writeFileSync(outF,out);console.log('geändert',n);
