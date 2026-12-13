# Positions-Chips: Auf dunkler Positionsfarbe helle Schrift.
# Regel: Die Schrift nimmt die Farbe mit dem besseren Kontrast. --text (#172033) und --header-fg (#f8fafc)
# sind gleich gut bei einer relativen Leuchtdichte von etwa 0,205; darunter wird die Schrift hell.
import sys
p=sys.argv[1] if len(sys.argv)>1 else 'index.html'
s=open(p).read()
def rep(old,new):
    global s
    assert s.count(old)==1,old[:60]
    s=s.replace(old,new)
rep('''return `<span class="playerListPosition" style="--pos-bg:${esc(bg)}">${esc(name)}</span>`;}).join('');''',
    '''return `<span class="playerListPosition${isDarkPositionColor(bg)?' isOnDark':''}" style="--pos-bg:${esc(bg)}">${esc(name)}</span>`;}).join('');''')
rep('function orderedPositions(list){',
    "function isDarkPositionColor(hex){const m=/^#([0-9a-f]{2})([0-9a-f]{2})([0-9a-f]{2})$/i.exec(hex||'');if(!m)return false;const lin=v=>{v=parseInt(v,16)/255;return v<=0.03928?v/12.92:Math.pow((v+0.055)/1.055,2.4);};return 0.2126*lin(m[1])+0.7152*lin(m[2])+0.0722*lin(m[3])<0.205;}\nfunction orderedPositions(list){")
i=s.index('<style id="appStyles">');j=s.index('</style>',i)
s=s[:j]+'''
/* Positions-Chips: helle Schrift auf dunkler Positionsfarbe (nur hell; dunkel haben die Chips eine neutrale Fläche) */
html[data-theme="light"] .playerListPosition.isOnDark{color:var(--header-fg)}
'''+s[j:]
open(p,'w').write(s)
