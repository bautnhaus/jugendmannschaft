import sys
s=open('/home/user/jugendmannschaft/index.html').read()
def R(a,b,n=1):
    global s
    c=s.count(a);assert c==n,(a[:70],c);s=s.replace(a,b)
# M7 Startseite: Kopf wie Spieler/Trainings/Spieltage
R('<div class="sectionHeading"><div class="sectionIcon"><span class="material-symbols-outlined">more_horiz</span></div><div><h2>Mehr</h2><p class="muted">Konto, Verein und weitere Einstellungen.</p></div></div>',
  '<div class="toolbar trainingPageHeader mehrHomeHeader"><h2>Mehr</h2></div>')
# M1 alte Abschnittsköpfe auf den Unterseiten
R('<div class="sectionHeading"><div class="sectionIcon"><span class="material-symbols-outlined" aria-hidden="true">person</span></div><div><h2>Mein Konto</h2>','<div class="sectionHeading hidden"><div class="sectionIcon"><span class="material-symbols-outlined" aria-hidden="true">person</span></div><div><h2>Mein Konto</h2>')
R('<div class="sectionHeading"><div class="sectionIcon"><span class="material-symbols-outlined" aria-hidden="true">settings</span></div><div><h2 id="settingsMainHeading">','<div class="sectionHeading hidden"><div class="sectionIcon"><span class="material-symbols-outlined" aria-hidden="true">settings</span></div><div><h2 id="settingsMainHeading">')
# M2 keine Seitenkarte, kein doppelter Titel
R('<div class="card" id="teamSquadSettingsCard"><h3>Kaderplanung</h3>','<div class="card trainingPageCard" id="teamSquadSettingsCard">')
R('<div class="card" id="teamPositionSettingsCard"><h3>Positionen</h3>','<div class="card trainingPageCard" id="teamPositionSettingsCard">')
R('<div class="card" id="teamTrainerSettingsCard">','<div class="card trainingPageCard" id="teamTrainerSettingsCard">')
R('<div class="card" id="dataBackupCard"><h3>Daten</h3>','<div class="card trainingPageCard" id="dataBackupCard">')
css='''/* E-31a Bereich Mehr (12.12.2026): ein Seitenkopf, keine Seitenkarte */
html[data-theme] .mehrHomeHeader{margin:0 0 var(--space-3)}
'''
i=s.rfind('</style>');s=s[:i]+css+s[i:]
open(sys.argv[1],'w').write(s)
