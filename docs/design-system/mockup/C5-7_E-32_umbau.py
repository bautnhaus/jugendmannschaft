import sys
src=sys.argv[2] if len(sys.argv)>2 else 'index.html'
s=open(src).read()
def R(a,b,n=1):
    global s
    c=s.count(a);assert c==n,(a[:90],c);s=s.replace(a,b)
# ---------- C5-7 Anmeldeseite + Name KADAssist ----------
R('''    <h1>Jugendmannschaft</h1>
    <p class="muted">Anmeldung für Trainer</p>''','''    <h1>KADAssist</h1>
    <p class="muted">Melde dich mit deiner E-Mail an.</p>''')
R('''      <hr style="border:0;border-top:1px solid var(--line);margin:18px 0">
      <label>E-Mail<input id="loginEmail" type="email" autocomplete="username" placeholder="trainer@example.de"></label>
      <label style="display:block;margin-top:10px">Passwort<input id="loginPassword" type="password" autocomplete="current-password"></label>
      <button class="primary" style="width:100%;margin-top:12px" onclick="login()">Anmelden</button>''','''      <hr>
      <label>E-Mail<input id="loginEmail" type="email" autocomplete="username" placeholder="name@beispiel.de"></label>
      <label class="formLead">Passwort<input id="loginPassword" type="password" autocomplete="current-password"></label>
      <button class="primary isBlock formField" onclick="login()">Anmelden</button>''')
R('''    <div id="inviteSetup" class="hidden" style="margin-top:18px;padding-top:18px;border-top:1px solid var(--line)">
      <h2 style="margin-top:0">Einladung als Trainer</h2>
      <p class="muted small">Lege jetzt dein persönliches Passwort fest. Danach kannst du die Mannschafts-App direkt nutzen.</p>
      <label>Neues Passwort<input id="invitePassword" type="password" autocomplete="new-password" placeholder="mindestens 6 Zeichen"></label>
      <label style="display:block;margin-top:10px">Passwort wiederholen<input id="invitePassword2" type="password" autocomplete="new-password"></label>
      <button class="primary" style="width:100%;margin-top:12px" onclick="finishInvitation()">Passwort festlegen</button>''','''    <div id="inviteSetup" class="hidden">
      <hr>
      <h2>Deine Einladung</h2>
      <p class="muted small">Lege jetzt dein Passwort fest. Danach kannst du KADAssist direkt nutzen.</p>
      <label>Neues Passwort<input id="invitePassword" type="password" autocomplete="new-password" placeholder="mindestens 6 Zeichen"></label>
      <label class="formLead">Passwort wiederholen<input id="invitePassword2" type="password" autocomplete="new-password"></label>
      <button class="primary isBlock formField" onclick="finishInvitation()">Passwort festlegen</button>''')
R("$('headerSub').textContent=(teamRow?.name||'Jugendmannschaft')","$('headerSub').textContent=(teamRow?.name||'Mannschaft')")
# ---------- E-32 ein Zurück-Pfeil (Seitenkopf) ----------
for a in ['class="iconBack" aria-label="Zurück zu den Vereinen" onclick="window.backToSuperAdminClubs()"',
          'class="iconBack" aria-label="Zurück zum Verein" onclick="window.backToSuperAdminClubDetail()"',
          'class="iconBack" aria-label="Zurück zum Verein" onclick="window.backToSuperAdminTeams()"',
          'class="iconBack" aria-label="Zurück zur Mannschaft" onclick="window.backToSelectedTeamDetail()"']:
    R(a,a.replace('class="iconBack"','class="iconBack hidden"'))
R("$('superAdminClubDetailView')?.querySelector('.detailHeader .iconBack')?.classList.remove('hidden');","")
R('''window.backMehrPage=()=>{
  const page=window.mehrCurrentPage||'home';
''','''// E-32: Es gibt nur den Zurück-Pfeil im Seitenkopf. Steht man in der Vereins- oder
// Mannschaftsverwaltung tiefer als beim Öffnen der Seite, geht er eine Ebene zurück.
window.mehrDrillLevel=()=>{const panel=$('superAdminPanel'),legacy=$('mehrLegacyContent');if(!panel||!legacy)return -1;for(let e=panel;e&&e!==legacy;e=e.parentElement){if(e.classList.contains('hidden'))return -1;}if(legacy.classList.contains('hidden'))return -1;const v=id=>{const e=$(id);return!!e&&!e.classList.contains('hidden');};if(v('superAdminTeamSettingView'))return 4;if(v('superAdminTeamDetailView'))return 3;if(v('superAdminClubSubView'))return 2;if(v('superAdminClubDetailView'))return 1;if(v('superAdminClubListView'))return 0;return -1;};
window.backMehrPage=()=>{
  const page=window.mehrCurrentPage||'home';
  const level=window.mehrDrillLevel();
  if(level>(window.mehrEntryLevel??-1)){
    if(level===4){window.backToSelectedTeamDetail();return;}
    if(level===3){window.backToSuperAdminTeams();return;}
    if(level===2&&(!isSuperAdmin||window.superAdminNavigationMode!=='management')){window.backToSuperAdminClubDetail();return;}
    if(isSuperAdmin){window.backToSuperAdminClubs();if(window.mehrCurrentPage!==page)window.openMehrPage(page);return;}
  }
''')
R("  window.mehrCurrentPage=page;\n","  const prevMehrPage=window.mehrCurrentPage;window.mehrCurrentPage=page;\n  {const level=window.mehrDrillLevel();if(prevMehrPage!==page||level<(window.mehrEntryLevel??-1))window.mehrEntryLevel=level;}\n")
# CSS
css='''
html[data-theme] #loginCard h1{margin:0 0 var(--space-2);font-size:var(--fs-display);font-weight:var(--fw-bold);line-height:var(--lh-title)}
html[data-theme] #loginCard > p.muted{margin:0 0 var(--space-5)}
html[data-theme] #loginCard hr{border:0;border-top:1px solid var(--line);margin:var(--space-6) 0}
html[data-theme] #inviteSetup h2{margin:0 0 var(--space-2);font-size:var(--fs-title-m);font-weight:var(--fw-bold);line-height:var(--lh-title)}
'''
i=s.rindex('</style>');s=s[:i]+css+s[i:]
open(sys.argv[1],'w').write(s)
