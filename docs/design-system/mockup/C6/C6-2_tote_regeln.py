# C6-2: Regeln für Klassen entfernen, die in der App nirgends mehr vorkommen.
import re,sys,os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from css import parse,split_selectors,top_level_classes
src=sys.argv[2] if len(sys.argv)>2 else 'index.html'
s=open(src).read()
m=re.search(r'<style id="appStyles">(.*?)</style>',s,re.S);css=m.group(1)
other=re.sub(r'<style id="(designTokens|appStyles)">.*?</style>','',s,flags=re.S)
def used(c):
    if re.search(r'(?<![\w-])'+re.escape(c)+r'(?![\w-])',other):return True
    for L in range(len(c)-1,3,-1):
        if re.search(r'(?<![\w-])'+re.escape(c[:L])+r"""(['"`]\s*\+|\$\{)""",other):return True
    for L in range(3,len(c)):
        suf=c[L:]
        if len(suf)>=4 and re.search(r"""(\+\s*['"`]|\})"""+re.escape(suf)+r'(?![\w-])',other):return True
    return False
edits=[];removed_sel=0;removed_rules=0
def walk(ns):
    global removed_sel,removed_rules
    for n in ns:
        if n['type']=='rule':
            sels=split_selectors(css[n['pstart']:n['pend']])
            keep=[x for x in sels if all(used(c) for c in top_level_classes(x))]
            if len(keep)==len(sels):continue
            removed_sel+=len(sels)-len(keep)
            if not keep: edits.append((n['start'],n['end'],''));removed_rules+=1
            else: edits.append((n['pstart'],n['pend'],','.join(keep).strip()))
        elif n['type']=='at' and n.get('children') is not None: walk(n['children'])
walk(parse(css))
for a,b,t in sorted(edits,reverse=True): css=css[:a]+t+css[b:]
# leere @media-Blöcke entfernen
for _ in range(3):
    css=re.sub(r'@media[^{};]*\{\s*\}','',css)
s=s[:m.start(1)]+css+s[m.end(1):]
open(sys.argv[1],'w').write(s)
print('Selektoren entfernt',removed_sel,'Regeln ganz entfernt',removed_rules,file=sys.stderr)
