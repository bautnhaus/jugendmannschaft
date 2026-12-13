# C7-1: Feste Farbwerte in appStyles durch Design-System-Farben ersetzen.
# Erlaubte Ausnahmen (DESIGN_SYSTEM.md §1) bleiben: Spielerkarten-Kacheln (--tile-*),
# Karten-Symbole Gelb, Kreisdiagramme der Spielerliste, Schatten und Abdunklung.
import sys
p=sys.argv[1] if len(sys.argv)>1 else 'index.html'
s=open(p).read()
i=s.index('<style id="appStyles">');j=s.index('</style>',i);css=s[i:j]
def rep(old,new,n=1):
    global css
    c=css.count(old)
    assert c==n,(old,c)
    css=css.replace(old,new)
# 1 · doppelte Dunkel-Kachelfarben (weiter hinten identisch noch einmal gesetzt)
for blk in ['''html[data-theme="dark"] .playerCardTile.training {
    --tile-bg:#14291f;
    --tile-border:#28533d;
    --tile-main:#4ade80;
    --tile-track:#244b37;
  }

''','''html[data-theme="dark"] .playerCardTile.events {
    --tile-bg:#241d35;
    --tile-border:#51406f;
    --tile-main:#b99be8;
    --tile-track:#403253;
  }

''','''html[data-theme="dark"] .playerCardTile.matchday {
    --tile-bg:#14243a;
    --tile-border:#294b75;
    --tile-main:#60a5fa;
    --tile-track:#263f5e;
  }

''']:
    rep(blk,'')
# 2 · Pfeil in den Kacheln: wird immer von var(--chev) überstimmt
rep('.playerCardTileArrow{color:#64748b;','.playerCardTileArrow{')
# 3 · Fokus der Kacheln
rep('.playerCardTile:focus-visible{outline:3px solid #93c5fd;','.playerCardTile:focus-visible{outline:3px solid var(--focus-color);')
# 4 · Ereignis-Knöpfe, -Auswahl und -Chips: Töne Warnung (gelb) und Gefahr (rot)
rep('.trainingEventAction.yellow{background:#fffbeb;border-color:#fcd34d}','.trainingEventAction.yellow{background:var(--tone-warning-bg);border-color:var(--tone-warning-border)}')
rep('.trainingEventAction.red{background:var(--tone-danger-bg);border-color:#fca5a5}','.trainingEventAction.red{background:var(--tone-danger-bg);border-color:var(--tone-danger-border)}')
rep('background:#450a0a;border-color:#991b1b;color:var(--tone-danger-fg)','background:var(--tone-danger-bg);border-color:var(--tone-danger-border);color:var(--tone-danger-fg)')
rep('.trainingEventChoiceIcon.yellow{background:#fff7df}','.trainingEventChoiceIcon.yellow{background:var(--tone-warning-bg)}')
rep('.trainingEventChoiceIcon.red{background:#ffeded}','.trainingEventChoiceIcon.red{background:var(--tone-danger-bg)}')
rep('.trainingEventChoiceIcon.red{background:#450a0a;','.trainingEventChoiceIcon.red{background:var(--tone-danger-bg);')
rep('.trainingEventChoiceIcon.red:after{color:#dc2626}','.trainingEventChoiceIcon.red:after{color:var(--danger-fill)}')
rep('.trainingEventChip.yellow{background:#FFF4BF;color:#A16207}','.trainingEventChip.yellow{background:var(--tone-warning-bg);color:var(--tone-warning-fg)}')
rep('.trainingEventChip.red{background:#FEE2E2;','.trainingEventChip.red{background:var(--tone-danger-bg);')
rep('.trainingEventChip.yellow{background:var(--tone-warning-bg);color:#FACC15}','.trainingEventChip.yellow{background:var(--tone-warning-bg);color:var(--tone-warning-fg)}')
rep('.trainingEventChip.red{background:#450A0A;','.trainingEventChip.red{background:var(--tone-danger-bg);')
# 5 · rote Karte: gleiche Werte wie die Töne (hell #b91c1c, dunkel #f87171)
rep('.trainingEventChip.red .trainingEventMark{background:#B91C1C}','.trainingEventChip.red .trainingEventMark{background:var(--tone-danger-fg)}')
rep('.trainingEventChip.red .trainingEventMark{background:#F87171}','.trainingEventChip.red .trainingEventMark{background:var(--no)}')
rep('.e05EventSymbol.red_card .e05CardMark{background:#B91C1C}','.e05EventSymbol.red_card .e05CardMark{background:var(--tone-danger-fg)}')
rep('.e05EventSymbol.red_card .e05CardMark{background:#F87171}','.e05EventSymbol.red_card .e05CardMark{background:var(--no)}')
# 6 · gesperrter Spieler im Kader (gilt nur noch, wenn er zugleich nominiert ist)
rep('''  background:#63343a;background-color:#63343a;
  border:2px solid #d97777;color:#fff1f2;''','''  background:var(--tone-danger-bg);
  border:2px solid var(--no);color:var(--text);''')
# 7 · Rand der Positions-Chips: 15 % dunkler als die Positionsfarbe (so deutlich wie der Rand normaler Karten);
#     davor --line als Rückfall für Browser ohne color-mix
rep('white-space:nowrap;color:var(--text);border:1px solid #0000000a}','white-space:nowrap;color:var(--text);border:1px solid var(--line);border-color:color-mix(in srgb,var(--pos-bg,var(--card)),var(--text) 15%)}')
s=s[:i]+css+s[j:]
open(p,'w').write(s)
