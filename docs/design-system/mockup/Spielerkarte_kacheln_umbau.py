# Spielerkarte: Inhalt der Statistik-Kacheln oben ausrichten (Knöpfe zentrieren ihren Inhalt sonst senkrecht).
import sys
src=sys.argv[2] if len(sys.argv)>2 else 'index.html'
s=open(src).read()
css='''html[data-theme] .playerCardTile{display:flex;flex-direction:column;justify-content:flex-start}
html[data-theme] .playerCardTile:is(.training,.matchday) .playerCardTileBody{align-items:flex-start}
html[data-theme] .playerCardTile.training .playerCardTileSide{align-self:center}
'''
i=s.index('</style>',s.index('<style id="appStyles">'));s=s[:i]+css+s[i:]
open(sys.argv[1],'w').write(s)
