process.on('uncaughtException',e=>{console.log('FEHLER',String(e.message).slice(0,400));process.exit(1)});
const postcss=require('postcss');const fs=require('fs');
const [inF,outF,listF]=process.argv.slice(2);
let s=fs.readFileSync(inF,'utf8');
// A: kaputte Zeile mit wörtlichem \n
const bad=s.split('\n').find(l=>l.startsWith('\\n/* E05 status visibility'));
if(bad){s=s.replace(bad+'\n','.matchdaySuspensionExceptionBadge{display:inline-flex!important;align-items:center;width:max-content;max-width:100%;margin:4px 0 2px}\n');}
const NOT='html:not([data-theme="light"])',DARK='html[data-theme="dark"]';
const re=/(<style[^>]*>)([\s\S]*?)(<\/style>)/g;const blocks=[];let m;
while((m=re.exec(s)))blocks.push({start:m.index+m[1].length,end:m.index+m[1].length+m[2].length,root:postcss.parse(m[2])});
let stat={deadSel:0,unwrapped:0,removedMedia:0,renamed:0,declRemoved:0,rulesRemoved:0};
const DEAD='html:not([data-theme])';
for(const b of blocks){b.root.walkRules(r=>{if(!r.selector.includes(DEAD))return;const keep=r.selectors.filter(x=>!x.trim().startsWith(DEAD));if(keep.some(x=>x.includes(DEAD)))throw new Error('DEAD mitten drin');stat.deadSel+=r.selectors.length-keep.length;if(!keep.length){const p=r.parent;r.remove();}else r.selectors=keep;});}
for(const b of blocks){
 b.root.walkAtRules('media',a=>{if(!/prefers-color-scheme/.test(a.params))return;
  if(/light/.test(a.params)){let has=false;a.walkDecls(()=>has=true);if(has)throw new Error('light-Block mit Inhalt');a.remove();stat.removedMedia++;return;}
  let ok=true;a.each(n=>{if(n.type==='rule'&&!n.selectors.every(x=>x.trim().startsWith(NOT)||x.trim().startsWith(DARK)))ok=false;if(n.type==='atrule')ok=false;});
  if(!ok)throw new Error('unerwarteter Inhalt in '+a.params+' '+a.toString().slice(0,200));
  if(!a.nodes.some(n=>n.type==='rule')){a.remove();stat.removedMedia++;return;}
  a.replaceWith(a.nodes.map(n=>n.clone()));stat.unwrapped++;});
 b.root.walkRules(r=>{if(r.selector.includes(NOT)){r.selector=r.selector.split(NOT).join(DARK);stat.renamed++;}});
}
// D: überschriebene Angaben entfernen
const norm=x=>x.replace(/\s+/g,' ').replace(/\s*([>+~,])\s*/g,'$1').trim();
const all=[];blocks.forEach(b=>b.root.walkDecls(d=>{const r=d.parent;if(r.type!=='rule')return;const p=r.parent;const top=p.type==='root';const inMedia=p.type==='atrule'&&p.name==='media'&&p.parent.type==='root';if(!top&&!inMedia)return;if(r.parent.type==='atrule'&&/keyframes/.test(r.parent.name))return;all.push({d,top,sels:r.selectors.map(norm),prop:d.prop.toLowerCase(),imp:!!d.important});}));
const later=new Map();const removable=[];const winners=new Set();
for(let i=all.length-1;i>=0;i--){const x=all[i];
 const covered=x.sels.every(sl=>later.has(sl+'\u0001'+x.prop+'\u0001'+x.imp));
 if(covered&&!x.prop.startsWith('--')){removable.push(x);x.sels.forEach(sl=>winners.add(later.get(sl+'\u0001'+x.prop+'\u0001'+x.imp)));}
 if(x.top)for(const sl of x.sels){const k=sl+'\u0001'+x.prop+'\u0001'+x.imp;if(!later.has(k))later.set(k,x);}}
if(listF){fs.writeFileSync(listF,JSON.stringify([...winners].map(w=>[w.prop,w.d.value])));}
for(const x of removable){const r=x.d.parent;x.d.remove();stat.declRemoved++;if(!r.nodes.some(n=>n.type==='decl')){const p=r.parent;r.remove();stat.rulesRemoved++;if(p.type==='atrule'&&!p.nodes.some(n=>n.type!=='comment'))p.remove();}}
let out='',pos=0;for(const b of blocks){out+=s.slice(pos,b.start)+b.root.toString();pos=b.end;}out+=s.slice(pos);
out=out.split('\\3c ').join('<');fs.writeFileSync(outF,out);console.log(JSON.stringify(stat));
