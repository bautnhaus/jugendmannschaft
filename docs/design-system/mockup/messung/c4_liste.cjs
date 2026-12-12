const fs=require('fs'),postcss=require('postcss');
const html=fs.readFileSync(process.argv[2],'utf8');
const re=/<style([^>]*)>([\s\S]*?)<\/style>/g;let m,out=[],bi=0;
while((m=re.exec(html))){bi++;const id=(m[1].match(/id="([^"]+)"/)||[])[1]||('#'+bi);
 if(id==='designTokens')continue;
 postcss.parse(m[2]).walkDecls(d=>{if(d.important){let p=d.parent,at=[];let q=p.parent;while(q&&q.type==='atrule'){at.push('@'+q.name+' '+q.params);q=q.parent}
 out.push({block:id,sel:p.selector,prop:d.prop,val:d.value,at:at.join(' ')})}})}
// outside style
const rest=html.replace(re,'');const n2=(rest.match(/!important/g)||[]).length;
fs.writeFileSync(process.argv[3],JSON.stringify(out,null,1));
console.log('in CSS',out.length,'ausserhalb',n2);
const c=(f)=>{const r={};out.forEach(o=>{const k=f(o);r[k]=(r[k]||0)+1});return Object.entries(r).sort((a,b)=>b[1]-a[1])};
console.log('dark',out.filter(o=>/data-theme="dark"/.test(o.sel)).length,'light',out.filter(o=>/data-theme="light"/.test(o.sel)).length);
console.log(c(o=>o.block).slice(0,50).map(x=>x.join(':')).join('  '));
console.log(c(o=>o.prop).slice(0,30).map(x=>x.join(':')).join('  '));
