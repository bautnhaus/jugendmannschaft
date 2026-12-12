import sys
s=open('/home/user/jugendmannschaft/index.html').read()
def R(a,b,n=1):
    global s
    c=s.count(a);assert c==n,(a[:80],c);s=s.replace(a,b)
# M3 ein Name: Kadergröße
R('<label>Kader-Zielgröße (1-60)<input id="recommendedSquadSizeInput"','<label>Kadergröße (1–60)<input id="recommendedSquadSizeInput"')
R('onclick="saveRecommendedSquadSize()">Kader-Zielgröße speichern</button>','onclick="saveRecommendedSquadSize()">Kadergröße speichern</button>')
R("showStatus('Bitte eine Kader-Zielgröße zwischen 1 und 60 eingeben.','error')","showStatus('Bitte eine Kadergröße zwischen 1 und 60 eingeben.','error')")
R("showStatus('Kader-Zielgröße gespeichert.","showStatus('Kadergröße gespeichert.")
R("showStatus('Kader-Zielgröße konnte nicht gespeichert werden: '","showStatus('Kadergröße konnte nicht gespeichert werden: '")
R("setBackupRestorePhase('Kader-Zielgröße speichern');","setBackupRestorePhase('Kadergröße speichern');")
R('<h4 style="margin:0 0 4px">Kader-Zielgröße</h4>','<h4 style="margin:0 0 4px">Kadergröße</h4>')
R("Du kannst sie bei Bedarf selbst unter „Kaderplanung“ anpassen.","Du kannst sie bei Bedarf selbst unter Mehr → Verwaltung → Kadergröße anpassen.")
R("' · Zielkadergröße: '","' · Kadergröße: '")
# M4 ein Titel: Mitglieder und Rollen
R("section==='trainers'?'Trainerverwaltung':","section==='trainers'?'Mitglieder und Rollen':")
R("trainers:['Trainerverwaltung','Verwalte Trainer und ihre Rollen.'],","trainers:['Mitglieder und Rollen','Mitglieder der Mannschaft und ihre Rollen.'],")
R("members:['Mitglieder und Rollen','Mitgliedschaften und Rollen im ausgewählten Kontext.'],","members:['Mitglieder und Rollen','Mitglieder der Mannschaft und ihre Rollen.'],")
R("if(trainerHeading)trainerHeading.textContent='Mitglieder und Rollen der Mannschaft';","if(trainerHeading)trainerHeading.textContent='Mitglieder';",2)
R('<h3 id="teamMembersHeading">Mitglieder und Rollen</h3>','<h3 id="teamMembersHeading">Mitglieder</h3>')
# M5 kürzerer Weg: Verwaltung zeigt die Einstellungen der ausgewählten Mannschaft direkt
R("menu.innerHTML=((isTeamAdmin||hasClubOrPlatformAdmin)?row('Mitglieder und Rollen','Mitglieder, Trainer und Mannschaftsrollen verwalten','manage_accounts','members'):'')+row('Mannschaften','Mannschaftseinstellungen verwalten','groups','teams');",
  "const hasTeamSettings=!clubOnlyMode&&!!team;\n    menu.innerHTML=((isTeamAdmin||hasClubOrPlatformAdmin)?row('Mitglieder und Rollen','Mitglieder und ihre Rollen','manage_accounts','members'):'')+(hasTeamSettings?row('Kadergröße','Größe der Kaderempfehlung','groups','squad')+row('Positionen','Spielpositionen verwalten','sports_soccer','positions'):row('Mannschaften','Mannschaften im Verein','groups','teams'));")
R("menu.innerHTML=row('Kadergröße','Kader-Zielgröße einstellen','groups','squad')","menu.innerHTML=row('Kadergröße','Größe der Kaderempfehlung','groups','squad')")
R("squad:'teams',positions:'teams'","squad:'management',positions:'management'")
R('<span class="playerListName">Verwaltung</span><span class="muted small">Mitglieder, Rollen und Mannschaftseinstellungen</span>','<span class="playerListName">Verwaltung</span><span class="muted small">Mitglieder, Kadergröße und Positionen</span>')
# M6 Technikwörter, alter Name
R('<span class="muted small">Informationen und Arbeitskontext</span>','<span class="muted small">Infos zu Verein und Mannschaft</span>')
R("club:['Verein / Mannschaft','Vereinsinformationen und Arbeitskontext.'],","club:['Verein / Mannschaft','Infos zu Verein und Mannschaft.'],")
R('<label class="formLead">Mannschaft für Arbeitskontext<select id="superAdminTeamSelect">','<label class="formLead">Mannschaft<select id="superAdminTeamSelect">')
R('<label class="adminAction">Mannschaft für Arbeitskontext<select id="clubAdminTeamSelect">','<label class="adminAction">Mannschaft öffnen<select id="clubAdminTeamSelect">')
R('<div id="dashboardTeamSeason" class="dashboardTeamSeason">Dein Arbeitskontext</div>','<div id="dashboardTeamSeason" class="dashboardTeamSeason">Deine Mannschaft</div>')
R("else if(isSuperAdmin&&!currentClubId)contextParts.push('Plattformverwaltung');","else if(isSuperAdmin&&!currentClubId)contextParts.push('Alle Vereine');")
R("else if(currentClubId)contextParts.push('Vereinskontext');","else if(currentClubId)contextParts.push('Verein');")
R("else contextParts.push('Kein Arbeitskontext ausgewählt');","else contextParts.push('Keine Mannschaft ausgewählt');")
R("context.textContent=show?'Aktueller Kontext: '+text:'';","context.textContent=show?'Ausgewählt: '+text:'';")
R("trainerIntro.textContent='Mitglieder, Trainer und Mannschaftsrollen im ausgewählten Kontext verwalten.';","trainerIntro.textContent='Mitglieder der ausgewählten Mannschaft und ihre Rollen.';")
R("Wähle, ob Kaderkompass der Systemeinstellung folgt","Wähle, ob KADAssist der Systemeinstellung folgt")
open(sys.argv[1],'w').write(s)
