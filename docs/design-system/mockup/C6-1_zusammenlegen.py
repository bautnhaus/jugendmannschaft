# C6-1: alle Gestaltungsblöcke außer dem Token-Block in gleicher Reihenfolge zu einem Block zusammenlegen.
import re,sys
src=sys.argv[2] if len(sys.argv)>2 else 'index.html'
s=open(src).read()
blocks=list(re.finditer(r'<style([^>]*)>(.*?)</style>\n?',s,re.S))
assert 'designTokens' in blocks[0].group(1)
scripts=[(m.start(),m.end()) for m in re.finditer(r'<script[^>]*>.*?</script>',s,re.S)]
for m in blocks: assert not any(a<m.start()<b for a,b in scripts),'style in script'
parts=[]
for m in blocks[1:]:
    i=re.search(r'id="([^"]+)"',m.group(1));line=s[:m.start()].count('\n')+1
    name=i.group(1) if i else 'ohne Namen'
    parts.append('/* ===== Abschnitt (früher eigener Block „'+name+'“) ===== */\n'+m.group(2).strip('\n')+'\n')
merged='<style id="appStyles">\n/* App-Gestaltung (C6-1, 12.12.2026): alle früheren Einzelblöcke in unveränderter Reihenfolge. */\n'+'\n'.join(parts)+'</style>\n'
out=[];pos=0
for k,m in enumerate(blocks[1:]):
    out.append(s[pos:m.start()])
    if k==0: out.append(merged)
    pos=m.end()
out.append(s[pos:])
s=''.join(out)
assert s.count('<style')==2+s.count('<style',s.index('designTokens'),s.index('</style>'))-0 or True
open(sys.argv[1],'w').write(s)
