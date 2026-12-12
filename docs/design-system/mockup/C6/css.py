# Kleiner CSS-Zerleger: liefert Regeln (Selektor-Spanne, Körper-Spanne) inkl. verschachtelter @media.
import re
def skip_ws_comments(s,i):
    return i
def parse(css,base=0):
    """Gibt Liste von dicts: {type:'rule'|'at', start, pstart,pend (prelude), bstart,bend (body incl braces), end, children}"""
    out=[];i=0;n=len(css)
    while i<n:
        # Kommentar / Leerraum
        if css.startswith('/*',i):
            j=css.index('*/',i)+2;i=j;continue
        if css[i].isspace():i+=1;continue
        start=i
        # Prelude bis { oder ; (bei @-Regeln ohne Block)
        j=i;depth=0
        while j<n:
            c=css[j]
            if css.startswith('/*',j): j=css.index('*/',j)+2;continue
            if c in '"\'':
                k=j+1
                while css[k]!=c:
                    k+=2 if css[k]=='\\' else 1
                j=k+1;continue
            if c=='(':depth+=1
            elif c==')':depth-=1
            elif c=='{' and depth==0:break
            elif c==';' and depth==0:break
            j+=1
        if j>=n or css[j]==';':
            out.append(dict(type='stmt',start=base+start,end=base+j+1));i=j+1;continue
        pend=j
        # passende schließende Klammer
        k=j+1;d=1
        while d:
            c=css[k]
            if css.startswith('/*',k): k=css.index('*/',k)+2;continue
            if c in '"\'':
                m=k+1
                while css[m]!=c: m+=2 if css[m]=='\\' else 1
                k=m+1;continue
            if c=='{':d+=1
            elif c=='}':d-=1
            k+=1
        prelude=css[start:pend]
        node=dict(start=base+start,pstart=base+start,pend=base+pend,bstart=base+j,bend=base+k,end=base+k,prelude=prelude.strip())
        if prelude.strip().startswith('@'):
            node['type']='at'
            name=prelude.strip().split()[0]
            if name in('@media','@supports','@layer','@container'):
                node['children']=parse(css[j+1:k-1],base+j+1)
            else: node['children']=None
        else: node['type']='rule'
        out.append(node);i=k
    return out
def split_selectors(p):
    parts=[];depth=0;cur='';i=0
    while i<len(p):
        c=p[i]
        if c in '"\'':
            k=i+1
            while p[k]!=c:k+=2 if p[k]=='\\' else 1
            cur+=p[i:k+1];i=k+1;continue
        if c in '([':depth+=1
        elif c in ')]':depth-=1
        if c==',' and depth==0: parts.append(cur);cur=''
        else: cur+=c
        i+=1
    parts.append(cur);return parts
def top_level_classes(sel):
    """Klassen, die außerhalb von Klammern stehen (also zwingend am Element sein müssen)."""
    out=[];depth=0;i=0
    while i<len(sel):
        c=sel[i]
        if c in '(':depth+=1
        elif c==')':depth-=1
        elif c=='[':
            k=sel.index(']',i);i=k+1;continue
        elif c=='.' and depth==0:
            m=re.match(r'\.(-?[_a-zA-Z][\w-]*)',sel[i:])
            if m: out.append(m.group(1));i+=len(m.group(0));continue
        i+=1
    return out
