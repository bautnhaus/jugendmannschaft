// argv: in, out, [json list of indices to strip | 'all']
const fs=require('fs'),postcss=require('postcss');
const html=fs.readFileSync(process.argv[2],'utf8');const sel=process.argv[4]&&process.argv[4]!=='all'?new Set(JSON.parse(fs.readFileSync(process.argv[4]))):null;
let i=0;const re=/(<style([^>]*)>)([\s\S]*?)(<\/style>)/g;
const out=html.replace(re,(all,o,attrs,css,c)=>{if(/id="designTokens"/.test(attrs))return all;
 const root=postcss.parse(css);root.walkDecls(d=>{if(d.important){if(!sel||sel.has(i)){d.important=false;delete d.raws.important;if(d.raws.value)d.raws.value.raw=d.raws.value.raw.replace(/\s*!important\s*$/i,"").trimEnd();d.value=d.value.trimEnd();}i++}});return o+root.toString()+c});
fs.writeFileSync(process.argv[3],out);console.log('decls',i);
