import sys
s=open('/home/user/jugendmannschaft/index.html').read()
def R(a,b,n=1):
    global s
    c=s.count(a);assert c==n,(a[:70],c);s=s.replace(a,b)
# 1 Seite statt Karte um alle Verwaltungsansichten
R('<div class="card hidden" id="superAdminPanel">','<div class="card trainingPageCard hidden" id="superAdminPanel">')
# 2 Kopf "Vereine" mit Plus wie Spieler/Mitglieder, ein kurzer Satz
R('<div id="superAdminClubListView"><h3>Plattformverwaltung</h3><p class="muted small">Wähle einen Verein aus. Antippen öffnet die Vereinsverwaltung.</p><button type="button" class="primary adminAction" onclick="window.toggleClubCreateForm()">+ Verein anlegen</button>',
  '<div id="superAdminClubListView"><div class="toolbar trainingPageHeader isFlush"><h3>Vereine</h3><button type="button" class="primary iconAddButton" onclick="window.toggleClubCreateForm()" aria-label="Verein anlegen" title="Verein anlegen"><span class="material-symbols-outlined" aria-hidden="true">add</span></button></div>')
R('''button[onclick="window.toggleClubCreateForm()"]''','''button[onclick="window.toggleClubCreateForm()"]''',1)
# 3 Kein zusätzlicher Hinweis, wenn Vereine da sind
R("status.textContent=clubs.length?'Tippe auf eine Vereinskachel, um sie zu öffnen.':'Lege zunächst einen Verein an, sobald die Vereinserstellung verfügbar ist.';status.classList.remove('hidden');",
  "status.textContent=clubs.length?'':'Lege zunächst einen Verein an.';status.classList.toggle('hidden',!!clubs.length);")
# 4 Untertitel nur Kurzname
R("<span class=\"muted small\">'+(club.short_name?esc(club.short_name)+' · ':'')+'Vereinsverwaltung öffnen</span>","'+(club.short_name?'<span class=\"muted small\">'+esc(club.short_name)+'</span>':'')+'")
R('<div id="superAdminClubCards" class="playerListRows"','<div id="superAdminClubCards" class="playerListRows formLead"')
open(sys.argv[1],'w').write(s)
