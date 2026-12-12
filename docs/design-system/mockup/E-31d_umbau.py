import sys
s=open(sys.argv[2] if len(sys.argv)>2 else 'index.html').read()
def R(a,b,n=1):
    global s
    c=s.count(a);assert c==n,(a[:80],c);s=s.replace(a,b)
# M9 Vereinsansicht: ein Zurück-Pfeil
R("if(clubBack){clubBack.setAttribute('aria-label','Zurück zu Mehr');clubBack.onclick=()=>window.openMehrPage('home');}",
  "if(clubBack){clubBack.setAttribute('aria-label','Zurück zu Mehr');clubBack.onclick=()=>window.openMehrPage('home');clubBack.classList.add('hidden');}")
R("$('superAdminClubDetailView')?.classList.remove('hidden');$('superAdminClubDetailName').textContent=club.name||'Verein ohne Namen';",
  "$('superAdminClubDetailView')?.classList.remove('hidden');$('superAdminClubDetailView')?.querySelector('.detailHeader .iconBack')?.classList.remove('hidden');$('superAdminClubDetailName').textContent=club.name||'Verein ohne Namen';")
# M9 Vereinsinformationen als Schlüssel/Wert (E-22)
R('<p id="superAdminClubDetailInfo" class="muted small">Allgemeine Vereinsangaben.</p>','<div id="superAdminClubDetailInfo"><p class="muted small">Vereinsangaben werden geladen …</p></div>')
R("window.loadSuperAdminClubs=async()=>{","window.renderClubInfoList=(el,rows)=>{if(!el)return;el.innerHTML='<dl class=\"kvList\">'+rows.filter(r=>r&&r[1]).map(([k,v])=>'<dt>'+esc(k)+'</dt><dd>'+esc(v)+'</dd>').join('')+'</dl>';};\nwindow.loadSuperAdminClubs=async()=>{")
R("$('superAdminClubDetailInfo').textContent=[club.short_name?'Kurzname: '+String(club.short_name):'',venueText?'Heimspielstätte: '+venueText:'Heimspielstätte nicht hinterlegt','Trainingsort: '+trainingText].filter(Boolean).join(' · ');",
  "window.renderClubInfoList($('superAdminClubDetailInfo'),[['Kurzname',club.short_name?String(club.short_name):''],['Heimspielstätte',venueText||'Nicht hinterlegt'],['Trainingsort',trainingText]]);")
R("$('superAdminClubDetailInfo').textContent=[clubRow.short_name?'Kurzname: '+clubRow.short_name:'',venue?'Heimspielstätte: '+venue:'Heimspielstätte nicht hinterlegt','Trainingsort: '+training].filter(Boolean).join(' · ');",
  "window.renderClubInfoList($('superAdminClubDetailInfo'),[['Kurzname',clubRow.short_name||''],['Heimspielstätte',venue||'Nicht hinterlegt'],['Trainingsort',training]]);")
# Schlüssel/Wert-Regeln (E-22) auch für dl.kvList
R("html[data-theme] :is(.notice,.backupVerifyStatus) dl{margin:","html[data-theme] :is(.notice dl,.backupVerifyStatus dl,dl.kvList){margin:")
R("html[data-theme] :is(.notice,.backupVerifyStatus) dt{","html[data-theme] :is(.notice dt,.backupVerifyStatus dt,dl.kvList dt){")
R("html[data-theme] :is(.notice,.backupVerifyStatus) dd{margin:0 0 var(--space-2);","html[data-theme] :is(.notice dd,.backupVerifyStatus dd,dl.kvList dd){margin:0 0 var(--space-2);")
R("@media(min-width:480px){html[data-theme] :is(.notice,.backupVerifyStatus) dl{grid-template-columns:140px minmax(0,1fr);row-gap:var(--space-3)}html[data-theme] :is(.notice,.backupVerifyStatus) dd{margin:0}}","@media(min-width:480px){html[data-theme] :is(.notice dl,.backupVerifyStatus dl,dl.kvList){grid-template-columns:140px minmax(0,1fr);row-gap:var(--space-3)}html[data-theme] :is(.notice dd,.backupVerifyStatus dd,dl.kvList dd){margin:0}}")
# M10 Texte
R('<p class="muted">Lege fest, wie viele Spieler standardmäßig in der Kaderempfehlung berücksichtigt werden. Die Einstellung gilt für die Empfehlungsdarstellung in der Spielerliste und für neu berechnete Spieltagsempfehlungen. Bereits gespeicherte Spieltagsempfehlungen bleiben unverändert.</p>',
  '<p class="muted small">So viele Spieler schlägt die Kaderempfehlung vor. Bereits gespeicherte Spieltage bleiben unverändert.</p>')
R('<p class="muted small">Wähle, ob KADAssist der Systemeinstellung folgt oder dauerhaft hell bzw. dunkel angezeigt wird. Die Auswahl gilt auf diesem Gerät und in diesem Browser.</p>',
  '<p class="muted small">Hell, dunkel oder wie dein Gerät. Gilt nur auf diesem Gerät.</p>')
R("trainerIntro.textContent='Füge Trainer hinzu und verwalte ihre Mannschaftsrolle direkt in der Mitglieder- und Rollenverwaltung.';","trainerIntro.textContent='Lade Mitglieder ein und ändere ihre Rollen.';")
R('<p class="muted small">Mitglieder der Mannschaft anzeigen und ihre Rollen verwalten.</p>','<p class="muted small">Lade Mitglieder ein und ändere ihre Rollen.</p>')
open(sys.argv[1],'w').write(s)
