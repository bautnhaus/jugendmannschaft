# Design System · Abgleich mit Backup & Wiederherstellung (10.12.2026)

**Zweck:** Bevor das Design System verbindlich wird, wird geprüft, ob die seit der Analyse (05.12.2026) gebauten Oberflächen Fälle enthalten, die `ENTSCHEIDUNGEN.md` (E-01 bis E-11) noch nicht abdeckt.
**Grundlage:** `index.html` auf `develop`, Stand `2a6758b`. Es gibt 14 Commits an `index.html` seit dem 04.12.2026 mit 246 neuen und 171 entfernten Zeilen, fast alle für Backup und Wiederherstellung (AP-BR02).
**Methode:** Ich habe den Code gelesen, aber die App nicht gerendert (sie braucht eine Anmeldung). Gerenderte Vorschläge folgen im nächsten Schritt.

---

## 1 · Was sich seit der Analyse geändert hat

| Bereich | Wo | Neu seit 05.12. |
|---|---|---|
| **Wiederherstellung** (`openRestoreReview`) | Vollbild-Ablauf im Dialog | Schritte Übersicht → Datenbereich → Bestätigen → Ergebnis oder Abbruch. Dazu 26 neue CSS-Regeln mit dem Präfix `.rr*` und eigene Dark-Regeln (wieder im alten System-Selektor-Muster aus E-01). |
| **Backup prüfen** (`openBackupVerification`) | Dialog | Ergebnis als Schlüssel/Wert-Liste. Datengruppen, Prüfnachweis-Status, Änderungshistorie und Übergang zur Vorschau. |
| **Backup erstellen** (`exportJSON`) | Dialog | Umfangsauswahl je Rolle, Checkbox-Gruppen für Datenbereiche und Mannschaften, Passwortfelder, Fortschritt „1/3 … 3/3“. |

## 2 · Was im Design System veraltet ist

1. **Zeilennummern:** Alle Zeilenangaben in `ENTSCHEIDUNGEN.md` und `DESIGN_AUDIT.md` beziehen sich auf den Stand `b7a7590`. Dieser Commit ist in diesem Repository nicht vorhanden, und `index.html` hat sich seitdem verschoben. Bei der Umsetzung deshalb **nach Selektor bzw. Funktionsname suchen**, nicht nach Zeile.
2. **E-08, Tabelle der `confirm()`-Aufrufe:** Die Zeile „4482 · Backup wiederherstellen?“ entfällt, weil der alte JSON-Import in Etappe A0 entfernt wurde. Heute gibt es **14× `confirm()` und 1× `prompt()`**: `deletePlayer`, `reactivatePlayer`, Serie (3×), Training absagen (+`prompt`), Training löschen, Spieltag absagen, Spieltag löschen, Mitglied entfernen, Position löschen, Backup erstellen, Mannschaft deaktivieren, Vereinsmitglied entfernen.
3. **Patch E-01/E-02:** Er lässt sich auf den heutigen Stand weiterhin sauber anwenden (`git apply --check` ohne Fehler). Die neuen `.rr*`-Dark-Regeln verwenden aber noch das alte Muster `html:not([data-theme="light"]):not([data-theme="dark"])`. Darum vor der Umsetzung erweitern.

## 3 · Neue Fälle ohne Entscheidung

Für jeden Fall gibt es einen **Vorschlag**, der sich an die bestehenden Entscheidungen hält.

> **Status: 🟢 Alle Vorschläge E-12 bis E-25 entschieden am 10.12.2026** („Passt“), in der Fassung der Vorher/Nachher-Bilder (Abschnitt 5) und mit den dort genannten Anpassungen. Übernommen in `ENTSCHEIDUNGEN.md` und `tokens/` (T-02).

### E-12 · Hinweis-Box: eine Komponente mit Icon, Titel und Liste
**Heute:** drei Umsetzungen für dieselbe Aufgabe.
- `.notice` (+ `.warning/.ok/.error`) mit r10.
- `.backupVerifyStatus` mit r12 und kräftigem Rand `#355da8`.
- `.rrBox` + `.rrInfo/.rrOk/.rrWarn/.rrNeutral`: r12, Padding 11/12, Titel 15px, **Orange** `#fff7ed/#fed7aa/#7c2d12`.

Im Dark Mode hat jede Variante ihre eigenen Farben. Listenpunkte entstehen über Inline-`margin-top:6px` und „•“.

**Vorschlag:** Eine Komponente `.notice` nach E-09 (r10, Padding 10/12, 1px Rand) mit den Tönen aus E-05:
- optionales **Icon** links (20px, Farbe `--tone-*-fg`);
- optionaler **Titel** in `--fs-title-s` (16/600);
- Text in `--fs-body-s` (14/400);
- optionale **Liste** (`ul` mit 6px Abstand, ohne Inline-Stile).

**Töne:**

| Ton | Wann |
|---|---|
| `info` | Information, „Nur Vorschau“, „Alles oder nichts“ |
| `success` | geschafft / sicher |
| `warning` | Konflikt, gesperrt, abgelaufen, kein Prüfnachweis. Gemeint ist: **nichts ist passiert, Du musst etwas tun**. |
| `danger` | ein Vorgang ist fehlgeschlagen |
| `neutral` | „bleibt wie heute“, „nicht Teil“, „Bitte beachten“ |

**Orange entfällt** (wie in E-05 entschieden): `.rrWarn` wird zu `warning`.

### E-13 · Kennzahl-Kacheln mit Ton
**Heute:** `.rrTiles`. Drei Kacheln (ergänzt / aktualisiert / gelöscht) mit Zahl **28px** (außerhalb der Skala), r12 und eigenen Tönen.
**Vorschlag:**
- Ebene-2-Box aus E-09 (r10, Padding 10), Fläche und Rand aus `--tone-*`.
- Zahl `--fs-display` (24/700), Beschriftung `--fs-caption` (13).
- Ton: ergänzt `success`, aktualisiert `info`, gelöscht/0 `neutral`.
- Dasselbe Muster gilt für `.trainingEventStat`.

### E-14 · Ergebnis-Ansicht (Erfolg / nicht ausgeführt)
**Heute:** `.rrHero`. Zentrierte Karte, Icon-Kreis 64px mit Icon 38px, Titel **20px** (außerhalb der Skala) und Text mit Inline-`font-size:15px`.
**Vorschlag:**
- Karte Ebene 1.
- Icon-Kreis 56px in `--tone-success-*` bzw. `--tone-warning-*`, Icon 32px.
- Titel `--fs-title-l` (22/700), Text `--fs-body` (16).
- Bei Datenvorgängen steht die **Sicherheitsaussage** fett im Text, z. B. „Es wurde nichts geändert.“

Das Muster ist für alle Abschlussseiten gedacht, auch für künftige Abläufe mit großen Backups.

### E-15 · Listengruppe (mehrere Zeilen in einer Karte)
**Heute:** `.rrList`/`.rrRow`. Das ist eine Karte mit Zeilen, die durch Linien getrennt sind (Padding 11/14). Laut E-09 gilt bisher „jedes Listenelement ist eine eigene Karte“; diese zweite Form ist noch nicht beschrieben.
**Vorschlag:** als zweite, erlaubte Listenform festhalten.

| Form | Wann |
|---|---|
| **Kartenliste** (E-09) | fachliche Objekte, die man öffnet: Spieler, Trainings, Spieltage |
| **Listengruppe** (neu) | Zusammenfassungen und Einträge innerhalb eines Ablaufs: Datenbereiche, Vorschau-Einträge, Ergebnis |

Aufbau einer Listengruppe:
- Karte Ebene 1 (r14).
- Zeilen mindestens 44px hoch mit Padding 12.
- Icon links 24px in Tonfarbe.
- Titel `--fs-title-s`, Untertitel `--fs-caption` in `--muted`.
- Rechts `chevron_right` in `--chev` oder ein Status-Icon.
- Aufklappbare Zeile „… anzeigen“ wie in E-21.
- **Keine Inline-Farben:** Icon-Farben kommen über Klassen `.tone-*`.

### E-16 · Abschnittstitel mit Status
**Heute:** `.rrSection ins/upd/warn/keep`. 15px (außerhalb der Skala), Farben Grün, Blau, **Orange**, Grau. Die Überschrift „Nach Datenbereich“ hat Inline-17px.
**Vorschlag:**
- Abschnittstitel normal: `--fs-title-m` (18/700) in `--text`.
- Statusgruppen in Abläufen: `--fs-title-s` (16/600) mit Icon 20px und Anzahl in Klammern, Farbe `--tone-*-fg`.
- Orange wird zu `warning`.

### E-17 · Vergleichstabelle „Heute / Danach“
**Heute:** `.rrDiff`. Drei Spalten mit Rand. Der neue Wert ist blau und fett; im Konflikt wird das per Inline-`color:inherit` umgedreht.
**Vorschlag:**
- Ebene-2-Box (gefüllt, r10, kein Rand).
- Kopfzeile `--fs-caption`/600 in `--muted`, Werte `--fs-body-s`.
- Der Wert, der **am Ende gilt**, ist immer 600: bei „wird aktualisiert“ in `--accent`, bei „bleibt wie heute“ in `--text`. Der andere Wert ist 400 in `--muted`.
- Spaltenköpfe sind fest benannt: „Heute“ · „Danach“ bzw. „Heute (bleibt)“ · „Im Backup“.

### E-18 · Checkbox, Checkbox-Gruppe und Zustimmung
**Heute:** E-10 deckt Checkboxen nicht ab.
- Backup erstellen: Checkboxen im Label, Gruppe in einer `.card`, Mannschaftsliste mit Inline-Stilen (`style="width:auto"`, `padding:5px 0`).
- Wiederherstellen: `.rrConsent`, eine Karte mit 2px-Rand und Checkbox 22px.

**Vorschlag:**
- Checkbox 22px, `accent-color: var(--accent-fill)`, Label `--fs-body`, ganze Zeile antippbar mit mindestens 44px.
- **Gruppe** als Ebene-2-Box. Eine „Alle auswählen“-Zeile steht oben und ist durch eine Linie abgetrennt.
- **Zustimmungs-Karte** nur vor kritischen, nicht rückgängig zu machenden Datenvorgängen: Karte Ebene 1 mit 2px Rand `--line-strong`, angehakt Rand `--accent`.

### E-19 · Datei-Auswahl
**Heute:** `.backupVerifyPicker`. Das versteckte `input[type=file]` hat ein Label, das wie ein Button aussieht; daneben steht ein Kasten mit dem Dateinamen. Beides hat eigene Farben in Hell und Dunkel.
**Vorschlag:**
- Button „Datei auswählen“ als **accent · md** (E-04).
- Darunter der Dateiname als schreibgeschütztes Feld md (E-10): 44px, r10, `--field-bg`. Ohne Auswahl steht dort „Noch keine Datei ausgewählt“ in `--muted`.
- Fokus-Ring wie bei Feldern.

### E-20 · Mehrstufige Abläufe im Dialog (Ergänzung zu E-08)
**Heute:** Die Wiederherstellung ist ein **vierter Dialogtyp**, den E-08 nicht kennt.
- Kopf mit Zurück-Pfeil und h2 21px, kein ✕.
- Fuß gestapelt mit Buttons 48px (statt 44): „Weiter zur Bestätigung →“ oben, „Abbrechen“/„Schließen“ darunter.
- Die Bestätigung hat lange Beschriftungen, z. B. „Jetzt wiederherstellen (12 Änderungen)“.

**Vorschlag:** Dialogtyp **„Ablauf“** aufnehmen.

| | Festlegung |
|---|---|
| Kopf | Titel `--fs-title-m` (18). In Unterschritten Zurück-Pfeil links. **✕ rechts immer**, schließt ohne Aktion. |
| Fuß | **gestapelt**: Hauptaktion oben, volle Breite, 44px (E-04 lg). Darunter optional **eine** neutrale Aktion, nur wenn sie navigiert („Zurück zur Vorschau“), nie „Abbrechen“ oder „Schließen“ (das ist das ✕). |
| Weiter-Buttons | Pfeil-Icon `arrow_forward` **rechts** vom Text. Alle anderen Icons stehen links. |
| Letzter Schritt | Ergebnis-Ansicht (E-14) und Button „Fertig“ (primary). |

Begründung: Lange Beschriftungen passen bei 360px nicht nebeneinander. ✕ und „Abbrechen“ dürfen nach E-08 nie zusammen erscheinen.

### E-21 · Aufklappbereich, technische Details, Rollenkennzeichen
**Heute:**
- `.rrTech`: gestrichelter Rand und Monospace 12px.
- Badge „nur Superadmin“ in **Lila** (`#ede9fe/#5b21b6`), einer Farbe außerhalb der Töne.
- Aufklappen über das native `details` ohne eigenes Pfeil-Icon.

**Vorschlag:**
- `details` als Ebene-2-Box: Kopfzeile mindestens 44px, `expand_more`-Icon rechts, das sich beim Öffnen dreht.
- Neues Token `--font-mono` (Systemschrift Monospace), 12px, nur für technische Details.
- Rollenkennzeichen als Badge Ton `neutral` (E-05). **Kein Lila.**
- Technische Details sehen nur Superadmins.

### E-22 · Schlüssel/Wert-Liste
**Heute:** `dl` in `.backupVerifyStatus` („Was ist gesichert?“). Zwei Spalten, Mindestbreite 110px.
**Vorschlag:**
- Schlüssel `--fs-caption`/600 in `--muted`, Wert `--fs-body-s` in `--text`.
- Ab 360px **untereinander** (Schlüssel über dem Wert), ab 480px zweispaltig.
- Zeilenabstand 8px.

### E-23 · Button-Zustände: deaktiviert, beschäftigt, Hilfetext
**Heute:**
- Deaktiviert über `button:disabled{opacity:.55}`.
- „Beschäftigt“ nur über einen geänderten Text („Wird wiederhergestellt…“).
- Hilfetext unter dem Button mit Inline-Stilen („Erst nach dem Häkchen oben möglich.“).

**Vorschlag:**
- **Deaktiviert:** `opacity:.5`, kein Zeiger, **Grund immer sichtbar** als Hilfetext darunter (`--fs-caption`, `--muted`, zentriert).
- **Beschäftigt:** Button deaktiviert, Text im Verlaufsmodus („… wird erstellt“), davor ein kleines Lade-Icon (`progress_activity`, dreht sich; bei „Bewegung reduzieren“ ohne Drehung).

### E-24 · Fortschritt und kurze Rückmeldungen
**Heute:**
- Backup erstellen zeigt „1/3 …“ im `.notice`-Kasten.
- Kurze Rückmeldungen laufen über `showStatus()` (Toast `.status` ok/error, 3,5 s).

Beides ist bisher im Design System nicht beschrieben.

**Vorschlag:**
- **Fortschritt** als Hinweis-Box `info` (E-12) mit `role="status"`, Text „Schritt 1 von 3 – …“, darunter eine Fortschrittsleiste 4px in `--accent-fill`.
- **Toast:** unten über der Navigation, r10, Fläche `--header-bg`, Text `--header-fg`, Icon links in `--yes`/`--no`, 3,5 s. Fehler bleiben stehen, bis man sie antippt.

### E-25 · Sprache und Sicherheitsaussagen (neuer Grundsatz)
**Heute:** Normale Nutzer sehen Fachbegriffe wie „AP-BR02-Paketprüfung“, „Asset-Bytegrößen“, „ZIP-Einträge“, „Paketmanifest“ und „Restore V1“. Der Button heißt „JSON sichern“, erstellt aber ein verschlüsseltes `.kadbackup`.
**Vorschlag (Text-Regeln):**
1. Anrede mit **Du**, kurze Sätze, keine Projekt- oder Technikbegriffe außerhalb der technischen Details.
2. Buttons nennen die Aktion als Verb („Backup erstellen“, „Backup prüfen“, „Jetzt wiederherstellen“), nie „OK“ und nie ein Dateiformat.
3. Bei jedem Abbruch, jeder Sperre und jeder Vorschau in Datenvorgängen steht ausdrücklich **„Es wurde nichts geändert.“**
4. Zahlen mit korrektem Singular/Plural („1 Eintrag“, „2 Einträge“).

---

## 4 · Neue Tokens (Vorschlag, Ergänzung zu `tokens/tokens.css`)

| Token | Hell | Dunkel | für |
|---|---|---|---|
| `--font-mono` | `ui-monospace, SFMono-Regular, Menlo, monospace` | gleich | E-21 |
| `--hero-icon` | 56px | gleich | E-14 |
| `--check-size` | 22px | gleich | E-18 |
| `--progress-h` | 4px | gleich | E-24 |
| `--toast-bg` / `--toast-fg` | `--header-bg` / `--header-fg` | gleich | E-24 |

Alles andere kommt mit den vorhandenen Tokens aus: Töne, Radien, Schriftstufen, Höhen.

## 5 · Gerenderte Vorschläge (Vorher/Nachher, 10.12.2026)

Gerendert bei 390px in Hell und Dunkel. **Vorher** ist das echte `index.html` mit Beispieldaten aus dem Server-Planer, **Nachher** zeigt die Vorschläge mit `tokens/tokens.css` + `vorschlaege/E-12-25_vorschlag.css`. Wie die Bilder entstehen, steht in `mockup/README.md`.

| Bild (`bilder/E-12-25_…_hell/_dunkel.png`) | zeigt |
|---|---|
| `01_uebersicht` | E-12 Hinweis, E-13 Kacheln, E-15 Listengruppe, E-16 Titel, E-20 Kopf/Fuß, E-21 Details |
| `02_bereich` | E-15, E-16 Statusgruppen, E-17 Vergleich „Danach“ und „bleibt wie heute“, E-21 Aufklappen |
| `03_bestaetigen` / `04_bestaetigen_angehakt` | E-18 Zustimmung, E-23 deaktiviert mit Grund, E-20 Fuß |
| `05_ergebnis` / `07_abbruch` | E-14 Ergebnis-Ansicht |
| `06_konflikt` | E-12 `warning` statt Orange |
| `08_backup_erstellen` | E-08 Kopf mit ✕, E-10 Label, E-18 Checkbox-Gruppe, E-24 Fortschritt, E-23 beschäftigt, E-25 Text |
| `09_backup_pruefen` | E-19 Datei-Auswahl, E-22 Schlüssel/Wert, E-25 Text |
| `10_bausteine` | E-12 alle fünf Töne, E-23 Button-Zustände, E-24 Toast |

**Beim Rendern aufgefallen und in die Vorschläge übernommen:**
1. **E-20:** „Jetzt wiederherstellen (5 Änderungen)“ bricht mit Icon bei 390px in zwei Zeilen um. Vorschlag: Der Button heißt nur „Jetzt wiederherstellen“. Die Anzahl steht schon im Zustimmungstext („alle 5 Änderungen“). Grundregel: **Button-Beschriftungen bleiben einzeilig**, Zahlen gehören in den Text darüber.
2. **E-19:** Lange Dateinamen werden im Feld mit „…“ gekürzt statt umgebrochen.
3. **E-24:** Ein Toast mit `--header-bg` hebt sich im Dark Mode kaum vom Hintergrund ab. Deshalb ist er dunkel `--surface-3` mit Rand `--line-strong`.
4. **E-06 bestätigt:** Im Dark Mode haben Primär-Buttons dunklen Text auf `#60a5fa`. Heute ist er weiß, weil globale Dark-Regeln mit `!important` greifen. Das muss bei der Umsetzung mit E-04 entfallen.

## 6 · Weiteres Vorgehen

1. **Entscheidungen** zu E-12 bis E-25. Davor rendere ich die Vorschläge mit dem echten App-CSS in Hell und Dunkel bei 390px (Vorher/Nachher), wie in den Runden E-03 bis E-11.
2. `ENTSCHEIDUNGEN.md` und `tokens/` aktualisieren (T-02), veraltete Zeilenangaben durch Selektoren ersetzen, E-08-Tabelle korrigieren.
3. **Verbindliche Fassung** `DESIGN_SYSTEM.md` als Regelwerk für künftige Entwicklung, dazu optional eine Referenzseite als Artefakt.
4. **Umsetzung in der App** in der Reihenfolge aus `TOKENS.md`, ergänzt um E-12 bis E-25. Immer zuerst DEV, je Entscheidung ein Commit und eine Prüfung durch Dich, erst danach PROD.
