import sys
s=open('/home/user/jugendmannschaft/index.html').read()
def R(a,b,n=1):
    global s
    c=s.count(a);assert c==n,(a[:80],c);s=s.replace(a,b)
# Abmelden allein, volle Breite
R('<div class="toolbar formField"><button onclick="logout()">Abmelden</button><button class="danger" onclick="deleteMyAccount()">Mein Konto löschen</button></div></div>',
  '<button type="button" class="isBlock formField" onclick="logout()">Abmelden</button></div>')
# Konto löschen als eigener Abschnitt unten, deaktiviert mit Grund (E-23)
R('<p id="themePreferenceHelp" class="small muted formHelp">Systemeinstellung verwendet das Erscheinungsbild deines Geräts.</p>\n    </div>',
  '<p id="themePreferenceHelp" class="small muted formHelp">Systemeinstellung verwendet das Erscheinungsbild deines Geräts.</p>\n    </div>\n    <div class="card isSpaced" id="accountDeleteCard">\n      <h3>Konto löschen</h3>\n      <p class="muted small">Dein Konto wird endgültig gelöscht. Das lässt sich nicht rückgängig machen.</p>\n      <button type="button" class="danger isBlock formField" disabled aria-describedby="accountDeleteHelp" onclick="deleteMyAccount()">Konto löschen</button>\n      <p id="accountDeleteHelp" class="small muted formHelp">Zurzeit nicht möglich. Bitte wende dich an den Systemadministrator.</p>\n    </div>')
open(sys.argv[1],'w').write(s)
