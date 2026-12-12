const postcss=require('postcss');const fs=require('fs');
const [inF,outF,logF,skipF]=process.argv.slice(2);const skip=new Set(skipF&&fs.existsSync(skipF)?JSON.parse(fs.readFileSync(skipF,'utf8')):[]);
const TM=JSON.parse(fs.readFileSync(__dirname+'/../tokmap.json','utf8'));
const norm=h=>{h=h.toLowerCase();if(h.length===4)h='#'+[...h.slice(1)].map(c=>c+c).join('');return h;};
const PREF={bg:['--card','--bg','--surface-2','--surface-3','--tone-info-bg','--tone-success-bg','--tone-warning-bg','--tone-danger-bg','--tone-neutral-bg','--accent-fill','--danger-fill','--header-bg'],
 fg:['--text','--muted','--text-soft','--accent','--no','--yes','--tone-info-fg','--tone-success-fg','--tone-warning-fg','--tone-danger-fg','--tone-neutral-fg','--on-accent','--on-danger','--chev','--header-fg','--accent-fill'],
 bd:['--line','--line-strong','--tone-info-border','--tone-success-border','--tone-warning-border','--tone-danger-border','--accent-fill','--accent','--no']};
const BASE=['--bg','--card','--surface-2','--surface-3','--text','--text-soft','--muted','--line','--line-strong','--accent','--accent-fill','--on-accent','--danger-fill','--no','--yes','--on-danger','--chev','--header-bg','--header-fg'];
const cat=p=>/^(background|box-shadow)/.test(p)?'bg':/^(border|outline)/.test(p)?'bd':'fg';
const pick=(hex,th,p)=>{const c=Object.keys(TM).filter(t=>TM[t][th==='dark'?1:0]===hex);if(!c.length)return null;
 const order=[...PREF[cat(p)],...BASE,...c.filter(t=>/^--tone-/.test(t))];for(const t of order)if(c.includes(t))return t;return null;};
let s=fs.readFileSync(inF,'utf8');const re=/(<style([^>]*)>)([\s\S]*?)(<\/style>)/g;let m;const blocks=[];
while((m=re.exec(s)))blocks.push({attr:m[2],start:m.index+m[1].length,end:m.index+m[1].length+m[3].length,line:s.slice(0,m.index).split('\n').length,root:postcss.parse(m[3])});
const log=[];let id=0;
for(const b of blocks){if(/designTokens/.test(b.attr))continue;
 b.root.walkDecls(d=>{if(d.prop.startsWith('--'))return;const r=d.parent;if(r.type!=='rule')return;
  const sels=r.selectors;const dark=sels.every(x=>/data-theme="dark"/.test(x));const light=sels.every(x=>!/data-theme="dark"/.test(x));if(!dark&&!light)return;
  const th=dark?'dark':'light';
  d.value=d.value.replace(/#[0-9a-fA-F]{3,8}\b/g,h=>{const k=id++;const t=pick(norm(h),th,d.prop);if(!t||skip.has(k))return h;log.push({k,line:b.line+(d.source?.start?.line||0)-1,sel:r.selector.replace(/\s+/g,' ').slice(0,120),prop:d.prop,hex:h,tok:t,th});return 'var('+t+')';});});}
let out='',pos=0;for(const b of blocks){out+=s.slice(pos,b.start)+(/designTokens/.test(b.attr)?s.slice(b.start,b.end):b.root.toString());pos=b.end;}out+=s.slice(pos);
out=out.split('\\3c ').join('<');fs.writeFileSync(outF,out);fs.writeFileSync(logF,JSON.stringify(log,null,0));
console.log('ersetzt',log.length,'hell',log.filter(x=>x.th==='light').length,'dunkel',log.filter(x=>x.th==='dark').length);
