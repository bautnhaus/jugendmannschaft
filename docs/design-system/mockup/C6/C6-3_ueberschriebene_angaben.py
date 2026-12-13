# C6-3: Angaben entfernen, die später für genau denselben Selektor im selben Bildschirmbereich
# wieder gesetzt werden (die frühere Angabe wirkt heute schon nicht mehr).
import re,sys,os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from css import parse,split_selectors
src=sys.argv[2] if len(sys.argv)>2 else 'index.html'
s=open(src).read()
m=re.search(r'<style id="appStyles">(.*?)</style>',s,re.S);css=m.group(1)
SH={'margin':['margin-top','margin-right','margin-bottom','margin-left'],'padding':['padding-top','padding-right','padding-bottom','padding-left'],
 'inset':['top','right','bottom','left'],'gap':['row-gap','column-gap'],'overflow':['overflow-x','overflow-y'],
 'flex':['flex-grow','flex-shrink','flex-basis'],'outline':['outline-color','outline-style','outline-width'],
 'border-radius':['border-top-left-radius','border-top-right-radius','border-bottom-right-radius','border-bottom-left-radius'],
 'border-top':['border-top-color','border-top-style','border-top-width'],'border-bottom':['border-bottom-color','border-bottom-style','border-bottom-width'],
 'border-left':['border-left-color','border-left-style','border-left-width'],'border-right':['border-right-color','border-right-style','border-right-width'],
 'border-color':['border-top-color','border-right-color','border-bottom-color','border-left-color'],
 'border-width':['border-top-width','border-right-width','border-bottom-width','border-left-width'],
 'border-style':['border-top-style','border-right-style','border-bottom-style','border-left-style'],
 'background':['background-color','background-image','background-position','background-size','background-repeat','background-attachment','background-origin','background-clip'],
 'font':['font-style','font-variant','font-weight','font-size','line-height','font-family'],
 'grid-template':['grid-template-columns','grid-template-rows','grid-template-areas'],
 'place-items':['align-items','justify-items'],'place-content':['align-content','justify-content'],
 'text-decoration':['text-decoration-line','text-decoration-color','text-decoration-style']}
SH['border']=SH['border-top']+SH['border-bottom']+SH['border-left']+SH['border-right']+['border-top','border-bottom','border-left','border-right','border-color','border-width','border-style']
for k in ['border-top','border-bottom','border-left','border-right']: pass
def covers(later,earlier):
    if later==earlier:return True
    return earlier in SH.get(later,[])
FALLBACK=re.compile(r'color-mix|\bclip\b|dvh|svh|lvh|:has|env\(|@supports',re.I)
def norm(sel):
    x=re.sub(r'\s+',' ',sel.strip());x=re.sub(r'\s*([>+~])\s*',r'\1',x);x=re.sub(r'\s*,\s*',',',x);return x
def decls(body):
    """Deklarationen im Körper (ohne Klammern): Liste (start,end,prop,value,important)"""
    out=[];i=0;n=len(body);start=0;depth=0
    while i<=n:
        if i<n and body.startswith('/*',i): i=body.index('*/',i)+2;continue
        c=body[i] if i<n else ';'
        if c in '"\'' and i<n:
            k=i+1
            while body[k]!=c:k+=2 if body[k]=='\\' else 1
            i=k+1;continue
        if c=='(':depth+=1
        elif c==')':depth-=1
        if (c==';' and depth==0) or i==n:
            seg=body[start:i]
            txt=re.sub(r'/\*.*?\*/','',seg,flags=re.S)
            if ':' in txt and txt.strip():
                prop,val=txt.split(':',1);prop=prop.strip().lower()
                imp='!important' in val.replace(' ','')
                out.append((start,i+1 if i<n else i,prop,val.strip(),imp))
            start=i+1
        i+=1
    return out
rules=[]
def walk(ns,ctx):
    for nd in ns:
        if nd['type']=='rule':
            body=css[nd['bstart']+1:nd['bend']-1]
            rules.append(dict(node=nd,ctx=ctx,sels=[norm(x) for x in split_selectors(nd['prelude'])],decls=decls(body)))
        elif nd['type']=='at' and nd.get('children') is not None: walk(nd['children'],ctx+(norm(nd['prelude']),))
walk(parse(css),())
remove={}  # rule index -> set of decl indexes
count=0;examples=[]
for i,r in enumerate(rules):
    for di,(a,b,prop,val,imp) in enumerate(r['decls']):
        if prop.startswith('--'):continue  # Variablen nicht anfassen
        ok=True
        for sel in r['sels']:
            found=False
            for j in range(i+1,len(rules)):
                q=rules[j]
                if q['ctx']!=r['ctx'] or sel not in q['sels']:continue
                for (_,_,p2,v2,imp2) in q['decls']:
                    if covers(p2,prop) and (imp2 or not imp) and not FALLBACK.search(v2):
                        found=True;break
                if found:break
            if not found: ok=False;break
        if ok:
            remove.setdefault(i,set()).add(di);count+=1
            if len(examples)<15: examples.append(r['sels'][0][:60]+' { '+prop+':'+val[:40]+' }')
edits=[];emptied=0
for i,ds in remove.items():
    r=rules[i];nd=r['node'];base=nd['bstart']+1
    keep=[d for k,d in enumerate(r['decls']) if k not in ds]
    if not keep:
        edits.append((nd['start'],nd['end'],''));emptied+=1
    else:
        for k in sorted(ds,reverse=True):
            a,b=r['decls'][k][0],r['decls'][k][1];edits.append((base+a,base+b,''))
for a,b,t in sorted(edits,key=lambda e:e[0],reverse=True): css=css[:a]+t+css[b:]
for _ in range(3): css=re.sub(r'@media[^{};]*\{\s*\}','',css)
s=s[:m.start(1)]+css+s[m.end(1):]
open(sys.argv[1],'w').write(s)
print('Angaben entfernt',count,'Regeln ganz leer und entfernt',emptied,file=sys.stderr)
for e in examples:print('  ',e,file=sys.stderr)
