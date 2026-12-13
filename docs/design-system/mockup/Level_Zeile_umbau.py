# Level-Zeile: In Trainings- und Spieltagslisten steht das Level unter den Positionen,
# Sterne und Level-Text stehen mittig auf einer Höhe (auch Spielerliste und Spielerkarte).
import sys
p=sys.argv[1] if len(sys.argv)>1 else 'index.html'
s=open(p).read()
css='''
/* Level-Zeile: Level unter den Positionen, Sterne mittig zum Text */
html[data-theme] .trainingPlayerTags > .trainingLevel{flex:0 0 100%}
html[data-theme] :is(.trainingLevel,.playerListLevel,.playerCardLevel){display:inline-flex;align-items:center;gap:var(--space-1)}
html[data-theme] :is(.trainingLevelStars,.playerListStars,.playerCardStars) .starIcon{vertical-align:0}
'''
assert 'Level-Zeile:' not in s
i=s.index('<style id="appStyles">');j=s.index('</style>',i)
s=s[:j]+css+s[j:]
open(p,'w').write(s)
