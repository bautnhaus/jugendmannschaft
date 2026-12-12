const postcss=require('postcss');const fs=require('fs');
const [inF,outF]=process.argv.slice(2);
let s=fs.readFileSync(inF,'utf8');const markup=s.replace(/<style[\s\S]*?<\/style>/g,'');
const has=c=>new RegExp('(^|[^\\w-])'+c.replace(/-/g,'\\-')+'($|[^\\w-])').test(markup);
const re=/(<style([^>]*)>)([\s\S]*?)(<\/style>)/g;let m;const blocks=[];
while((m=re.exec(s)))blocks.push({attr:m[2],start:m.index+m[1].length,end:m.index+m[1].length+m[3].length,root:postcss.parse(m[3])});
const st={selWeg:0,regelWeg:0,ersatz:0};const weg=[];
for(const b of blocks){if(/designTokens/.test(b.attr))continue;
 b.root.walkRules(r=>{if(r.parent.type==='atrule'&&/keyframes/.test(r.parent.name))return;
  const keep=r.selectors.filter(sl=>{const DEAD=new Set(['attendanceRow','trainingSectionHeading','top16Attendance','matchdayPlayer','playerTableRow','top16Row','trainingItem','emptyStar','matchdayRecommendedRow','matchdayRecommendationLabel','matchdayPlayedToggle','matchdaySectionIcon','playerName','playerLevel']);const dead=/^\s*body\.dark\b/.test(sl)||(!/:(is|where|not|has)\(/.test(sl)&&[...sl.matchAll(/\.([\w-]+)/g)].some(x=>DEAD.has(x[1])&&!has(x[1])));if(dead)weg.push(sl.trim());return !dead;});
  if(keep.length!==r.selectors.length){st.selWeg+=r.selectors.length-keep.length;if(!keep.length){const p=r.parent;r.remove();st.regelWeg++;if(p.type==='atrule'&&!p.nodes.some(n=>n.type!=='comment'))p.remove();}else r.selectors=keep;}});
 b.root.walkDecls(d=>{const v=d.value.replace(/var\((--[\w-]+)\s*,\s*#[0-9a-fA-F]{3,8}\s*\)/g,'var($1)');if(v!==d.value){d.value=v;st.ersatz++;}});}
let out='',pos=0;for(const b of blocks){out+=s.slice(pos,b.start)+(/designTokens/.test(b.attr)?s.slice(b.start,b.end):b.root.toString());pos=b.end;}out+=s.slice(pos);
out=out.split('\\3c ').join('<');fs.writeFileSync(outF,out);console.log(JSON.stringify(st));fs.writeFileSync(outF+'.weg.json',JSON.stringify([...new Set(weg)],null,1));
