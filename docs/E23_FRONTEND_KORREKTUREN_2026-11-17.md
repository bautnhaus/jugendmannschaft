# Epic 23 – Frontend-Korrekturen zur Nominierungsvormerkung

**Branch:** `develop`  
**Datei:** `index.html`  
**Commits:** `ce54b42e25209e2b01eeb44c60cb0dde75d042ec`, `9ade1cb8554267c2f448a560116b9ce5baed764c`

## Umgesetzte Änderungen

- Nach einer Nominierung oder dem Abwählen eines Spielers lädt das Frontend die offenen Nominierungsvormerkungen erneut. Damit wird die serverseitige Erfüllung bzw. Wiederöffnung direkt in der Kachel dargestellt.
- Eine Vormerkung bleibt auf ihrem Ausgangsspieltag als Hinweis sichtbar.
- Die Priorisierung greift ausschließlich bei einem Spieltag, dessen Datum NACH dem Ausgangsspieltag liegt. Am Ausgangsspieltag selbst verändert sie weder Rangfolge noch Kaderempfehlung.
- Beim Erstellen einer Vormerkung wird eine bereits gespeicherte Empfehlung nicht automatisch neu berechnet oder überschrieben. Der Trainer berechnet die Empfehlung am späteren Zielspieltag ausdrücklich neu.
- Die Priorisierung bleibt Bestandteil der Sortierung: vorgemerkte Spieler stehen vor nicht vorgemerkten Spielern; die konfigurierte Kader-Zielgröße begrenzt weiterhin die gespeicherte Empfehlung. Vormerkungen erzeugen keine zusätzlichen Empfehlungsslots.
- Die vorherige automatische Neuberechnung am Ausgangsspieltag wurde entfernt, da sie fachlich nicht der Spezifikation entsprach.
- Das blaue Vormerkungslabel erhält explizite Farben für Hellmodus, manuell aktivierten Darkmode und systemgesteuerten Darkmode.
- Vormerkungsdialoge verwenden dieselbe 40/60-Buttonaufteilung wie die Sperrdialoge und einen definierten Abstand zwischen Begründungsfeld und Aktionen.

## Noch zu testen in DEV

1. Vormerkung auf der Kachel des Ausgangsspieltags sichtbar.
2. Vormerkung erscheint blau in System-Hell, System-Dunkel, manuellem Hell- und manuellem Dunkelmodus.
3. Vormerkung am Ausgangsspieltag verändert dessen gespeicherte Empfehlung nicht.
4. Am späteren Zielspieltag wird die Vormerkung erst nach „Neu berechnen“ priorisiert; die Anzahl bleibt exakt die konfigurierte Zielgröße.
5. Nominieren erfüllt die Vormerkung; versehentliches Abwählen öffnet sie erneut und zeigt den Hinweis wieder.
6. Rücknahme über das Optionenmenü entfernt die Vormerkung erst nach Bestätigung und mit Begründung.
7. Buttonbreiten und Abstand zur Textbox auf dem iPhone prüfen.

**PROD:** unverändert. Kein Merge nach `main` und kein PROD-Deploy.


## Ergänzende Korrektur – zeitliche Trennung von Ausgangs- und Zielspieltag (17.11.2026)

**Ursache:** Die zuvor implementierte Empfehlungslogik verwendete alle für den geöffneten Spieltag gelieferten offenen Vormerkungen auch am Ausgangsspieltag selbst. Außerdem löste das Erstellen einer Vormerkung die automatische Neuberechnung der gespeicherten Empfehlung dieses Ausgangsspieltags aus.

**Korrektur auf develop:**
- `top16Ranking()` priorisiert eine Vormerkung nur, wenn `source_matchday_date < currentMatchday.date`.
- Auf dem Ausgangsspieltag bleibt der Hinweis „Nominierung vorgemerkt“ sichtbar; die Vormerkung fließt dort nicht in die Empfehlungsrangfolge ein.
- Beim Erstellen wird keine vorhandene Empfehlung automatisch neu berechnet oder gespeichert.
- Die Vormerkung wird am späteren Zielspieltag erst nach einer ausdrücklichen Neuberechnung durch den Trainer berücksichtigt.
- Datenbank und Supabase-Migrationen bleiben unverändert.

**Commit:** `e9ae7a436557aa99de602da04565e088b0d6ffef`  
**index.html Blob-SHA:** `1f7492db8f5e21e0eead3e1f934a76ff3a8df2c2`

**DEV-Praxistest erforderlich:** Vormerkung am 21.11. erstellen; prüfen, dass die Empfehlung vom 21.11. unverändert bleibt; am 29.11. „Neu berechnen“ und prüfen, dass der Spieler priorisiert wird. Kaderzielgröße muss unverändert bleiben.

**PROD:** unverändert; keine Übernahme nach `main`.


## DEV-Praxistest-Status – Rückmeldung 17.11.2026

### Theme-Prüfung

- **System-Dunkelmodus:** bestanden.
- **Manueller Hellmodus:** bestanden.
- **Manueller Dunkelmodus:** bestanden.
- **System-Hellmodus:** noch offen; Nutzer prüft zu einem späteren Zeitpunkt.

Die drei geprüften Varianten zeigen das blaue Label „Nominierung vorgemerkt“ gut lesbar. Die Theme-Prüfung ist damit teilweise bestanden, aber noch nicht vollständig abgeschlossen.

### Weitere offene iPhone-Tests

- Vormerkung mit Begründung zurücknehmen.
- Rücknahme ohne Begründung verhindern.
- Dialoggestaltung prüfen (40/60-Buttonaufteilung und Abstand zwischen Begründungsfeld und Buttons).


### Rücknahme-Praxistest – Nutzerergebnis 17.11.2026

- **Rücknahme mit Begründung:** bestanden; Vormerkung konnte erfolgreich zurückgenommen werden.
- **Rücknahme ohne Begründung:** bestanden; die Aktion wurde verhindert.
- **Offen:** Dialoggestaltung auf dem iPhone (40/60-Buttonaufteilung und Abstand zwischen Begründungsfeld und Buttons).
- **Weiterhin offen:** System-Hellmodus.


## Separate UI-Anpassung E05 – Ausnahme zurücknehmen (17.11.2026)

Auf ausdrücklichen Wunsch wurde ausschließlich der Dialog **„Ausnahme zurücknehmen“** auf eine 40/60-Aufteilung der Aktionsbuttons angepasst.

- Die Änderung ist über die eigene Klasse `e05ExceptionRevokeDialog` und den CSS-Selektor `.e05ExceptionRevokeDialog` isoliert.
- Andere E05-Dialoge (z. B. vorzeitigen Sperrausgleich vormerken / Vormerkung zurücknehmen) bleiben unverändert.
- E23-Dialoge bleiben unverändert.
- Keine Funktions- oder Datenbankänderung.

**Commit:** `323d261f0617cf14c440b1dc8fb95b7ed8bdf8e4`  
**index.html Blob-SHA:** `5dfbbaedcfb0d75a6761cf5428dc4ba22bc46f89`

**DEV-Praxistest:** iPhone-Darstellung des Dialogs prüfen; übrige Dialoge auf unverändertes Layout kontrollieren.
**PROD:** unverändert; keine Übernahme nach `main`.


### Abschließender UI-Test – isolierter E05-Dialog (17.11.2026)

- **Dialog „Ausnahme zurücknehmen“ mit 40/60-Buttonaufteilung:** vom Nutzer auf DEV/iPhone geprüft und bestätigt.
- **Ergebnis:** bestanden.
- Die Änderung bleibt ausschließlich auf diesen Dialog begrenzt; andere E05- und E23-Dialoge sind nicht betroffen.
- **PROD:** unverändert.


## Abgrenzung Backup/Restore – Entscheidung 17.11.2026

**Verbindliche Entscheidung:** Die grundsätzliche Überarbeitung von Backup/Restore ist kein Blocker und kein Abnahmekriterium für Epic 23 (Nominierungsvormerkung).

- Epic 23 wird unabhängig von einer allgemeinen Backup-/Restore-Überarbeitung abgenommen und weitergeführt.
- Die Vormerkungs- und Audit-Historie bleibt regulärer Bestandteil der Datenbank und ihrer Datenbanksicherungen.
- Vor einer späteren PROD-Übernahme sind die für Epic 23 erforderlichen Datenbankmigrationen und die reguläre PROD-Sicherung separat nach dem bestehenden Freigabeprozess zu behandeln.
- Die Backup-/Restore-Funktion der Anwendung wird in einem separaten Vorhaben grundsätzlich analysiert und überarbeitet. Dabei ist insbesondere zu prüfen, ob sämtliche Stammdaten, Zustände, Ereignisse und Historien vollständig und referenziell konsistent exportiert und wiederhergestellt werden.
- Zu prüfen sind unter anderem Trainings/Anwesenheiten, Spieltage/Nominierungen/Einsätze, Sperren/Ausnahmen sowie Vormerkungen/Audit-Historie. Die vollständige fachliche und technische Bestandsaufnahme erfolgt im separaten Vorhaben.

**Status:** Abgrenzung beschlossen; separates Epic/Backlog-Thema zur Anlage und Ausarbeitung vorgesehen. Keine Backup-Code- oder Datenbankänderung im Rahmen von Epic 23.

### Abschließender Dialogtest E23 – Nutzerbestätigung 18.11.2026

- **E23-Dialoggestaltung:** vom Nutzer auf DEV/iPhone geprüft und bestätigt („Dialoge passen“).
- **Ergebnis:** bestanden.
- Damit ist die Prüfung der E23-Dialogdarstellung (Buttonaufteilung und Abstand zwischen Begründungsfeld und Aktionen) abgeschlossen.
- **PROD:** unverändert; keine Übernahme nach `main`.

### Abschließender Theme-Test – System-Hellmodus (18.11.2026)

- **System-Hellmodus:** vom Nutzer auf DEV/iPhone geprüft und als korrekt bestätigt.
- **Ergebnis:** bestanden.
- Damit sind alle vier Theme-Kombinationen geprüft:
  - System-Dunkelmodus: bestanden
  - System-Hellmodus: bestanden
  - Manueller Dunkelmodus: bestanden
  - Manueller Hellmodus: bestanden
- **PROD:** unverändert; keine Übernahme nach `main`.

## Technische Korrektur – konkurrierende Ladevorgänge beim Spieltag-Wechsel (18.11.2026)

**Befund:** Die Ladefunktionen für Nominierungsvormerkungen und Sperr-/Ausnahmedaten verwendeten jeweils eine gemeinsame globale Promise-Variable. Ein bereits laufender Abruf für Spieltag A konnte dadurch den Abruf für Spieltag B blockieren. Zusätzlich konnten verspätete Antworten eines nicht mehr geöffneten Spieltags globale Statusarrays überschreiben.

**Korrektur auf develop:**
- Ladevorgänge werden je Spieltag getrennt verwaltet.
- Ergebnisse werden nur dann in die globalen Anzeigezustände übernommen, wenn der zugehörige Spieltag weiterhin geöffnet ist.
- Die Sperrstatus-Abfrage liefert bei nicht passendem geladenem Spieltag keine veralteten Sperr-/Ausnahmedaten zurück.
- Ladefehler werden weiterhin angezeigt und lösen keine unbehandelten Promise-Rejections aus.
- Keine Änderung an RPCs, Tabellen, Policies oder gespeicherten Daten.

**Commits:**
- `c9486f9740c0758f977b54d571237a5750fd0512` – Ladezustände je Spieltag isolieren
- `af099d8048b1bf1fb3eb8c382db2f2f46ae7c6fd` – Ladefehler ohne unbehandelte Promise-Rejections behandeln

**Prüfstatus:** Änderung committed auf `develop`. Der Codepfad wurde statisch geprüft. Ein echter Browser-/iPhone-Test mit verzögerten Netzwerkantworten steht noch aus; daher ist die Regression technisch adressiert, aber noch nicht durch einen Laufzeittest abschließend bestätigt.

**PROD:** unverändert; keine Übernahme nach `main`.

### Laufzeittest Spieltag-Wechsel – Nutzerbestätigung 18.11.2026

- Nutzer hat die auf DEV bereitgestellte Korrektur zum Spieltag-Wechsel geprüft und zurückgemeldet: „Sieht gut aus“.
- Ergebnis: **bestanden**.
- Damit ist der zuvor offene manuelle Regressionstest für die Anzeige der spieltagbezogenen Vormerkungen und Sperr-/Ausnahmedaten abgeschlossen.
- **PROD:** unverändert; keine Übernahme nach `main`.

## Nachtest der nicht dokumentierten Abnahmepunkte (12.12.2026)

**Anlass:** E23 ist seit dem PROD-Deploy vom 18.11.2026 live. Vier Abnahmepunkte aus „Noch zu testen in DEV“ waren aber nicht als bestanden dokumentiert. Nachgetestet werden nur diese Punkte. Bereits dokumentierte Tests werden nicht wiederholt.

**Umgebung:** DEV (`https://dev.kadassist.de`), iPhone, Mannschaft **DEV Mannschaft** (25 Spieler, Kadergröße 16). Die G-Junioren-Testdaten sind dafür nicht geeignet: 5 Spieler, kein Spieltag ab heute. Sie bleiben unverändert.

**Testdaten (read-only DEV-Abfrage vom 12.12.2026, freigegeben):** Es gibt eine offene Vormerkung für **Spieler Vier** mit Ausgangsspieltag 21.11.2026. Der einzige Spieltag in der Zukunft ist der 26.12.2026. Er dient als Zielspieltag für C/D und als Ausgangsspieltag für B, weil „Nominierung vormerken“ nur bei Spieltagen ab heute angeboten wird.

### A – Hinweis auf der Kachel des Ausgangsspieltags

- Spieltag 21.11.2026, Spieler Vier: Die Kachel zeigt das blaue Label **„Nominierung vorgemerkt“**.
- Zusätzlich zeigt dieselbe Kachel gleichzeitig „Sperrausgleich vorgemerkt“. Beide Vormerkungsarten werden also getrennt nebeneinander angezeigt.
- **Ergebnis:** bestanden (Nutzer-Screenshot, 12.12.2026).

### C/D mit Spieler Vier nicht möglich

- Spieler Vier ist am 26.12.2026 gesperrt („Gesperrt · Ausnahme möglich“). Gesperrte Spieler werden absichtlich nicht empfohlen, die Sperre hat Vorrang vor der Vormerkung. Das ist kein E23-Fehler.
- Um keine Sperr-Testdaten zu verändern, wurde keine Ausnahme erteilt. Stattdessen hat der Nutzer in der DEV Mannschaft über die App einen zusätzlichen Test-Spieltag am **09.01.2027** (Gegner „E23 Test“) angelegt. Er dient als späterer Zielspieltag für C/D.

### B – Neue Vormerkung ändert die gespeicherte Empfehlung des Ausgangsspieltags nicht

- Spieltag 26.12.2026: zuerst „Neu berechnen“ (Ausgangslage). Danach für **Spieler Zwei** (nicht empfohlen, nicht gesperrt, nicht nominiert) „Nominierung vormerken“ mit der Begründung „E23 Nachtest 12.12.“.
- Die App meldet: „Nominierungsvormerkung gespeichert. Sie wird bei der Kaderempfehlung späterer Spieltage berücksichtigt.“ Eine Meldung, dass die Kaderempfehlung gespeichert wurde, erscheint nicht.
- Vorher/Nachher-Screenshot: Die Reihenfolge der Liste ist unverändert. Spieler Zwei bleibt ohne Empfehlungsrahmen an derselben Stelle und hat nur das Label „Nominierung vorgemerkt“ erhalten.
- **Klärung per read-only DEV-Abfrage (12.12.2026, freigegeben):** Kurz vor Spieler Zwei wurde für **Spieler Zwanzig** ebenfalls eine Vormerkung mit der Begründung „E23 Nachtest 12.12.“ angelegt (13:09:24 UTC). Die Empfehlung für den 26.12. wurde einmalig um 13:08:34 UTC gespeichert, also vor beiden Vormerkungen. Danach gibt es keinen weiteren Empfehlungslauf. Spieler Zwanzig (Profi) und Spieler Zwei bleiben am Ausgangsspieltag ohne Empfehlung. Das bestätigt: Das Anlegen einer Vormerkung berechnet und speichert keine Empfehlung neu, und am Ausgangsspieltag gibt es keinen Vorrang. Die frühere Vormerkung von Spieler Zwanzig (21.11.) ist weiterhin erfüllt.
- **Ergebnis:** bestanden (Nutzer-Screenshots und DEV-Abfrage, 12.12.2026). Offene Test-Vormerkungen danach: Spieler Zwanzig und Spieler Zwei, beide mit Ausgangsspieltag 26.12.2026.

### C – Zielspieltag: Vorrang erst nach „Neu berechnen“, Kadergröße bleibt exakt

- Zielspieltag 09.01.2027 („E23 Test“, neu angelegt, noch ohne gespeicherte Empfehlung). Offene Vormerkungen: Spieler Zwanzig und Spieler Zwei (Ausgangsspieltag 26.12.2026).
- Nach „Neu berechnen“ stehen **Spieler Zwanzig und Spieler Zwei ganz oben** in der Empfehlung. Spieler Zwei (Fortgeschritten) war am Ausgangsspieltag noch ganz unten und ohne Empfehlung.
- Genau **16** Kacheln sind als empfohlen markiert. Das entspricht der Kadergröße 16, die Vormerkungen schaffen keine zusätzlichen Plätze.
- Der Zeitpunkt „erst nach Neu berechnen“ ergibt sich aus Test B: Am 26.12. hat das Anlegen der Vormerkungen keinen Empfehlungslauf ausgelöst.
- **Ergebnis:** bestanden (Nutzerrückmeldung, 12.12.2026).

### D – Nominieren erfüllt die Vormerkung, versehentliches Abwählen öffnet sie wieder

- Spieler Zwei am 09.01.2027 per Tippen auf die Kachel nominiert. Ergebnis: Die Kachel ist grün mit „Kader“, das Label „Nominierung vorgemerkt“ verschwindet. Auch am Ausgangsspieltag 26.12.2026 ist das Label bei Spieler Zwei weg. Bei Spieler Zwanzig bleibt es sichtbar.
- Spieler Zwei am 09.01.2027 wieder abgewählt. Ergebnis: Das Label erscheint am 09.01.2027 und am 26.12.2026 wieder.
- **Verlauf per read-only DEV-Abfrage (12.12.2026, freigegeben)**, Vormerkung `f23dbd60…`:
  - `created` 13:10:12 UTC (Ausgangsspieltag 26.12.2026)
  - `fulfilled` 13:26:05 UTC (erfüllender Spieltag 09.01.2027)
  - `reopened` 13:26:43 UTC (alt: fulfilled/09.01.2027, neu: pending)
  - Aktueller Status: `pending`. Die ältere, bereits erfüllte Vormerkung von Spieler Zwei (21.11. → erfüllt am 29.11.) bleibt unverändert `fulfilled`.
- Damit ist auch der in `E23_PAKET_03_DB_REOPEN…` und `E23_HOTFIX_REOPENED_AUDIT…` offene Praxistest zur Wiederöffnung erstmals mit einer echten `reopened`-Audit-Zeile bestätigt.
- **Ergebnis:** bestanden (Nutzerrückmeldung und DEV-Abfrage, 12.12.2026).

### Zusammenfassung Nachtest 12.12.2026

| Punkt | Ergebnis |
|---|---|
| A – Hinweis auf der Kachel des Ausgangsspieltags | bestanden |
| B – Empfehlung des Ausgangsspieltags bleibt unverändert | bestanden |
| C – Vorrang am Zielspieltag erst nach „Neu berechnen“, genau 16 | bestanden |
| D – Nominieren erfüllt, Abwählen öffnet wieder | bestanden |

Zusammen mit den bereits dokumentierten Tests (Themes, Rücknahme, Dialoge, Spieltag-Wechsel) sind damit alle Punkte aus „Noch zu testen in DEV“ bestanden. Keine Code- oder Datenbankänderung.

**Verbleibende Testdaten in DEV (DEV Mannschaft):** Spieltag 09.01.2027 „E23 Test“, offene Vormerkungen für Spieler Zwanzig und Spieler Zwei (Ausgangsspieltag 26.12.2026), gespeicherte Empfehlungen am 26.12.2026 und am 09.01.2027.
