# Prüfung der ganzen App gegen das Design System (11.12.2026)

> **Status:** Teil A ✅ umgesetzt und auf DEV geprüft laut Deiner Rückmeldung (11.12.2026, inkl. Vereinswappen). A9 war ein Messfehler, siehe unten. Teil B und C offen.
> **Wie geprüft:**
> 1. Code durchsucht: feste Farben, `!important`, Inline-Styles, Textzeichen als Icons, Schriftgrößen.
> 2. 31 Ansichten und Dialoge im Browser geöffnet, bei 360px Breite, hell und dunkel. Gemessen wurden Schriftgrößen außerhalb der Skala, Farben, die keinem Token entsprechen, Höhe der antippbaren Flächen, Icon-Knöpfe ohne Beschriftung für Screenreader, Überlauf nach rechts und Zeichenabstand.
>
> Ergebnis vorab: Keine Icon-Knöpfe ohne Beschriftung, kein Zeichenabstand, keine Seitenfehler. Der Überlauf der Filter-Chips im Training ist gewollt (waagerecht scrollbar).

## A · Sichtbare Abweichungen, die vorhandene Regeln schon lösen (keine neue Entscheidung nötig)

| # | Wo | Heute | Regel | Vorschlag |
|---|---|---|---|---|
| A1 | Spieltag → Kader, empfohlene Kacheln | feste Farben mit `!important`, dunkel fast kartenfarben, hell blasser Rand | E-29 | wie Spielerliste: Rand `--accent-fill`, Fläche `--tone-info-bg` (**von Dir freigegeben, noch nicht umgesetzt**) |
| A2 | Mehr → Verein (Wappen-Platzhalter) | Inline-Style `#eef2ff` und Icon `#64748b`: **im Dunkelmodus eine hellblaue Fläche** | §1 nur Tokens | Fläche `--surface-2`, Icon `--muted`, Klasse statt Inline-Style |
| A3 | Mehr → Daten, Darstellung, Mitglieder und Rollen | Abschnittstitel 18,7px | E-11 Skala (18) | auf `--fs-title-m` 18 |
| A4 | Dialog „Training anlegen“, Hinweis unter der Auswahl | 13,3px | E-11 (13) | auf `--fs-caption` 13 |
| A5 | Karte „Nächstes Training“ / „Nächster Spieltag“ | Pfeil im Dunkelmodus blau (`#93c5fd`), sonst überall grau | E-09/E-27 `--chev` | Pfeil `--chev` |
| A6 | Uhrzeit in Trainings-/Spieltagskarten, Icons in den Auswahlknöpfen der Spieler-Dialoge (hell) | reines Schwarz `#000` | §1 `--text` | auf `--text` |
| A7 | Spielerkarte ohne Leistungsstufe | Platzhalter „–“ in 17px | E-11 | 16px, Farbe `--muted` |
| A8 | Trainingsliste leer | „Tippe oben auf „+ Training“.“, der Knopf zeigt aber nur „+“ | E-25 | „Tippe oben auf „+“, um ein Training anzulegen.“ |
| ~~A9~~ | ~~Suchfelder (Spieler, Training, Spieltag)~~ | **Messfehler:** gemessen war das innere Eingabefeld (40px). Der sichtbare Rahmen `.playerSearchWrap` und der Sortier-Knopf sind bereits 44px (`--field-h`). Keine Änderung nötig. | Feldhöhen 44 oder 36 (`--field-h`, `--field-h-sm`) | auf 44 (gleich hoch wie der Sortier-Knopf daneben) oder 36, Entscheidung mit Bild |
| A10 | Graue Icons in Listen (Ort, Uhr, Avatar) | alte Grautöne (`#64748b` hell, `#94a3b8` dunkel) | `--muted` | auf `--muted` (kaum sichtbarer Unterschied) |
| A11 | Vergangene Trainings-/Spieltagskarten, Auswahlknöpfe in Dialogen (dunkel) | Fläche `#172033`, Text `#e2e8f0` | `--card`, `--text` | auf Tokens (kaum sichtbarer Unterschied) |
| A12 | Fehlertexte bei Anmeldung, Passwort und Einladung | im JavaScript fest `#b91c1c`, im Dunkelmodus dunkelrot auf dunkel | `--no` bzw. Hinweis `danger` (E-12) | Klasse statt fester Farbe |

## B · Abweichungen, für die eine kleine Entscheidung nötig ist (mit Bildern)

| # | Wo | Heute | Problem | Vorschlag |
|---|---|---|---|---|
| B1 | Leistungsstufe (Spielerliste, Training, Spieltag, Spielerkarte, Dialog „Spieler“) | Sterne als Textzeichen ★☆, Farbe fest (hell `#d69e26`, dunkel `#fbbf24`) | §7: keine Textzeichen als Icons; Farbe kein Token | Material `star` gefüllt/leer (Füllung der Icon-Schrift laden) und Token `--star`. Das ist der offene Punkt „gefüllter Stern“ aus E-28. |
| B2 | Spielerkarte, Kacheln Training/Spieltag/Ereignisse | feste Farben | §1 erlaubt hier eine Ausnahme mit `--tile-*`, diese Tokens gibt es aber nicht | Tokens `--tile-*` anlegen (hell/dunkel), Aussehen bleibt gleich |
| B3 | Auswahlknöpfe (Position, Stufe, Fuß, Rolle) | Häkchen als Textzeichen ✓ | §7 | Icon `check` |
| B4 | Teams bilden → Spieler verschieben | Knopf „→ Team 2“ mit Textpfeil | §7, E-27 | Icon `arrow_forward` links im Knopf oder nur „Zu Team 2“ |

**Bilder und Nachprüfung Teil B (11.12.2026):**
- **B1 + B3:** `bilder/B1-B3_sterne_haken_{hell,dunkel}.png` (aus der echten App, links heute, rechts Vorschlag). Sterne als Material `star` gefüllt/leer, Größe 1,15 × Textgröße, Farbe `--star`. Vorschlag: hell `#d97706` (3,2:1 auf Weiß; heute `#d69e26` nur 2,4:1, zu schwach für Symbole), dunkel `#fbbf24` (wie heute). Neu: auch in „Spieler bearbeiten“ sind die Sterne gold statt in Textfarbe. Haken als Icon `check` statt ✓, gleicher blauer Kreis.
- **B2:** Keine sichtbare Änderung. §1 erlaubt `--tile-*` bereits als Ausnahme, `tokens.css` legt fest, dass sie in der Komponente bleiben. Bild nur zur Orientierung: `bilder/B2_kacheln_{hell,dunkel}.png`. Vorschlag: so lassen, nur die doppelten Dunkel-Blöcke im Rahmen von Teil C zusammenführen.
- **B4:** Nachgeprüft: Der Knopf „→ Team 2“ steht in `renderTeams()`, das nirgends aufgerufen wird. Training und Spieltag verschieben Spieler über eine Auswahlliste „Team 1/2/…“. Nicht sichtbar, daher kein Bild. Vorschlag: ungenutzten Code in Teil C löschen.

**Umsetzung B1 + B3 (11.12.2026, ✅ auf DEV geprüft laut Deiner Rückmeldung):**
- Symbolschrift lädt jetzt auch die gefüllte Form (`FILL 0..1`).
- Neues Token `--star`: hell `#d97706`, dunkel `#fbbf24` (in `tokens.css` und `index.html` gleich).
- Alle 8 Stellen mit ★/☆ nutzen `levelStarsHtml()`: Spielerliste, inaktive Spieler, Spielerkarte, Leistungsstufe im Dialog, Trainings-Listen, Teams in Training und Spieltag. Sterne sind `<i>`-Elemente, damit alte Regeln für `span` sie nicht umfärben.
- Haken im Auswahlknopf: `check` (14px, fett) statt ✓, 3 Stellen.
- Entfernt: 4 feste Sternfarben (`#d69e26`) und 2 Dunkel-Blöcke mit `#fbbf24 !important`.
- Gemessen: Höhen von Spielerliste, Dialogknöpfen, Kacheln und Spieltags-Kader (76/104px) unverändert. Sterne auf grüner Kader-Kachel gold. Keine ★☆✓ mehr in 31 Ansichten, 0 Seitenfehler.

## C · Aufräumen im Code (unsichtbar)

- 622 feste Farbwerte und 463 `!important` stehen noch im CSS, meist in alten Regeln, die von neueren überdeckt werden.
- 304 Regeln für `html:not([data-theme…])` und 25 Blöcke `prefers-color-scheme`. Seit E-01 ist `data-theme` immer gesetzt, diese Regeln greifen nie.
- 162 Inline-Styles (meist Abstände), 7 Stellen setzen Farben oder Abstände per JavaScript.
- 42 einzelne `<style>`-Blöcke.

Vorschlag: in Etappen je Bereich aufräumen, jeweils mit Vorher/Nachher-Messung, dass sich nichts Sichtbares ändert.

**Korrektur zur Zeile oben:** `html:not([data-theme="light"])` greift sehr wohl, nämlich im Dunkelmodus. Nie greift nur `html:not([data-theme])` (12 Stellen). Die meisten Dunkel-Regeln standen aber in Blöcken `prefers-color-scheme: dark` und galten deshalb nur, wenn auch das Handy dunkel eingestellt war.

### Etappe C1 (11.12.2026, ✅ auf DEV geprüft laut Deiner Rückmeldung)

**Was gemacht wurde** (Werkzeug: `mockup/messung/c1_aufraeumen.cjs`):
- 16 Blöcke `prefers-color-scheme: dark` aufgelöst: Ihre Regeln gelten jetzt immer bei „Dunkel“, egal wie das Handy eingestellt ist. 9 leere Blöcke (davon 2 für „hell“) entfernt.
- 124 Regeln `html:not([data-theme="light"])` heißen jetzt `html[data-theme="dark"]` (gleiches Gewicht).
- 12 Selektoren `html:not([data-theme])` entfernt (greifen nie).
- 394 Angaben entfernt, die eine spätere Regel mit genau gleichem Selektor, gleicher Eigenschaft und gleichem Rang sowieso überschreibt. Dadurch fallen 184 Regeln ganz weg. Jede überschreibende Angabe ist vom Browser als gültig geprüft.
- Kaputte Zeile mit wörtlichem „\n“ im CSS: Die erste Regel (rote Fläche für gesperrte Kader-Kacheln) war dadurch ungültig und wirkte nie, die zweite nur für `.matchdaySuspensionExceptionBadge`. Ersetzt durch genau diese eine wirksame Regel.
- Ungenutzter Code gelöscht: `renderTeams()`, `renderTeamsHtml()` mit dem Knopf „→ Team N“ (B4) und `groupScore()`. `movePlayer()` bleibt, die Auswahlliste im Spieltag nutzt es.

**Gemessen** (Werkzeug: `mockup/messung/snap.cjs` + `snapdiff.py`; 31 Ansichten, jedes sichtbare Element mit 33 Stilwerten und Lage):
- App hell + Handy hell, App hell + Handy dunkel, App dunkel + Handy dunkel: **0 Unterschiede**.
- App dunkel + Handy hell: jetzt **identisch** mit App dunkel + Handy dunkel. Behoben sind damit 3 Abweichungen, die es vorher nur bei hellem Handy gab: Zusammenfassungs-Boxen im Training (Rückmeldungen, Anwesenheit, Teams) und der Serien-Schalter bei „Training anlegen“ (war hell im Dunkelmodus).
- Spieltags-Kader mit Empfehlung und Nominierung: Bilder pixelgleich, hell und dunkel.
- 0 Seitenfehler, JavaScript-Syntax geprüft, alle `onclick`-Funktionen vorhanden. Tokens-Block identisch mit `tokens.css`.

**Zahlen im CSS:** feste Farbwerte 670 → 507, `!important` 446 → 319, `html:not(…)` 294 → 0, `prefers-color-scheme`-Blöcke 25 → 0, Zeilen 6689 → 5774.

**Noch offen für Teil C:** restliche Hex-Werte auf Tokens, `!important` abbauen, Inline-Styles, `<style>`-Blöcke zusammenführen.

### Etappe C2 (12.12.2026, ✅ auf DEV geprüft laut Deiner Rückmeldung)

**Was gemacht wurde** (Werkzeug: `mockup/messung/c2_tokens.cjs`):
- 188 feste Farbwerte ersetzt durch `var(--token)`, jeweils nur, wo der Wert im passenden Modus **genau** einem Token entspricht. Hell-Regeln wurden mit hellen Werten verglichen, Dunkel-Regeln mit dunklen. Bei mehreren passenden Tokens entscheidet die Art der Angabe: Fläche zuerst `--card`/`--surface-*`/`--tone-*-bg`, Text zuerst `--text`/`--muted`/`--text-soft`, Rand zuerst `--line`/`--line-strong`.
- Nicht angefasst: der Tokens-Block, die `--tile-*`-Werte, Regeln, die für hell und dunkel zugleich gelten, sowie 16 Stellen (Liste: `mockup/messung/c2_ausgelassen.json`):
  - Karten-Symbole Gelb/Rot: erlaubte Ausnahme.
  - Torwart-Hinweis, Sperr-Punkte im Verlauf, Farben in geöffneten Auswahllisten, Tastatur-Fokus: ließen sich nicht echt nachstellen.
  - „Entfernen“ im Mitglieder-Menü: wäre im Dunkelmodus heller rot geworden (`--no` wie in den Training- und Spieltag-Menüs). Kommt mit Bild in C3.

**Gemessen:**
- 31 Ansichten in den 4 Fällen (App hell/dunkel × Handy hell/dunkel): **0 Unterschiede**.
- Zusätzlich echte Daten (`mockup/messung/snap_echte_daten.cjs`): Training mit Notiz, Trainer-Zeile, Teams mit Torwart, Spieltag mit Notiz und geöffnetem Spieler-Menü. Hell und dunkel: **0 Unterschiede**.
- Spieltags-Kader mit Empfehlung und Nominierung: pixelgleich.
- Hell-Regeln, deren Token im Dunkelmodus einen anderen Wert hat und die in keiner Ansicht vorkommen: 37 werden im Dunkelmodus von einer eigenen Dunkel-Regel mit gleichem Selektor überdeckt. 10 Klassen erzeugt die App nicht mehr (toter Code, z. B. alte Notiz- und Kader-Zeilen). Der Rest wurde echt nachgestellt oder ausgelassen (siehe oben).
- 0 Seitenfehler, JavaScript-Syntax geprüft, Tokens-Block identisch mit `tokens.css`.

**Zahlen:** feste Farbwerte außerhalb des Tokens-Blocks 429 → 240 (im ganzen CSS 507 → 319).

## D · Geprüft und in Ordnung

- Gelb/Rot der Karten-Symbole bei Ereignissen: erlaubte Ausnahme (§1).
- Icon-Knöpfe 40px, Segment-Tabs 38px, Status-Auswahl 36px, Knöpfe md 40px: entsprechen der Skala.
- Alle Icon-Knöpfe haben eine Beschriftung für Screenreader.

## Umsetzung Teil A (11.12.2026, auf DEV geprüft laut Deiner Rückmeldung)

- **A1:** Empfohlene, nicht nominierte Kacheln im Spieltags-Kader: Rand `--accent-fill`, Fläche `--tone-info-bg`. 4 Dunkel-Regeln mit Hex/`!important` entfernt, Hex aus 3 hellen Regeln entfernt. Nominiert (grün) und gesperrt (rot) unverändert. Höhen unverändert (76/104px). Bild: `bilder/A1_spieltagskader_vorher-nachher.png`.
- **A2:** Wappen-Platzhalter als Klasse `.clubCrestPlaceholder` (Fläche `--surface-2`, Icon `--muted`). Keine hellblaue Fläche mehr im Dunkelmodus.
- **A3:** Überschriften `h3` ohne eigene Klasse in Karten: 18/700 (`--fs-title-m`). Vorher 18,7px.
- **A4:** `small`: 13px (`--fs-caption`). Vorher 13,3px.
- **A5:** Pfeil der Karte „Nächstes Training/Spieltag“ im Dunkelmodus jetzt `--chev` wie alle Karten. Die blaue Datumszeile bleibt.
- **A6:** Knöpfe ohne eigene Textfarbe erben jetzt `--text` statt Schwarz (Regel ohne Gewicht: `:where(html[data-theme] button)`).
- **A7:** Sterne/Platzhalter auf der Spielerkarte 16px.
- **A8:** Leere Trainingsliste: „Tippe oben auf „+“, um ein Training anzulegen.“
- **A10:** Avatar-, Notiz-, Wappen- und Navigations-Symbole (inaktiv) in `--muted`.
- **A11:** Vergangene Karten im Dunkelmodus `--card` (wie hell), Auswahlknöpfe und Positionsfelder `--surface-2`. „Offen“-Zahl und Trainingsname `--text`, Symbolflächen unter „Mehr“ `--tone-info-bg`.
  - **Nachbesserung A11 (11.12.2026):** Nach dem Entfernen der alten Dunkel-Regel griff eine Regel mit festem Weiß, die nur für hell gedacht war. Vergangene Trainings und Spieltage waren im Dunkelmodus deshalb weiß und kaum lesbar (Bildschirmfotos vom Product Owner). Diese Regel ist jetzt entfernt, die Fläche ist für beide Modi `--card`. Die Prüfung meldet Weiß ab jetzt ebenfalls als feste Farbe.
- **A12:** Fehlertexte bei Anmeldung und Einladung über Klasse `.fg-danger` statt `#b91c1c` im JavaScript.
- **Gemessen** (31 Ansichten, 360px, hell und dunkel): keine Schriftgröße mehr außerhalb der Skala, kein Schwarz, keine helle Fläche im Dunkelmodus, 0 Seitenfehler. Im CSS 23 Hex-Werte und 15 `!important` weniger, im JavaScript keine feste Fehlerfarbe mehr.
- **Bleibt für Teil B:** Sternfarbe (B1), Spielerkarten-Kacheln (B2).

**Nachtrag A2 (11.12.2026, laut Deinem Screenshot Mehr → Verein / Mannschaft, auf DEV geprüft laut Deiner Rückmeldung):** Das Vereinswappen wurde dort als kaputtes Bild „?“ mit hartem Rand angezeigt. Ursache (seit 30.10.2026, nicht durch Teil A): Der Code steckte ein fertiges Bild-Element als Bildadresse in ein zweites Bild. Jetzt steht das Wappen in `.clubCrestBox` (76px, `--radius-card`, Fläche `--surface-2`, Bild `object-fit: contain`), gleiche Form wie der Platzhalter. Kein Inline-Style mehr. Daten und Dateien nicht angefasst.

**Korrektur A9 (11.12.2026):** Du hattest Variante A (44px) gewählt. Beim Umsetzen gemessen: Der sichtbare Rahmen ist bereits 44px, Feld und Sortier-Knopf sind gleich hoch. Die 40px aus der ersten Messung waren das innere Eingabefeld ohne Rahmen. Das Bild `bilder/A9_suchfeld_hoehe.png` zeigt bei „A“ ein zusätzlich vergrößertes inneres Feld und ist deshalb nicht maßgeblich. Nichts geändert.

### Etappe C3 · Vorschlag (12.12.2026, alle Gruppen freigegeben laut Deiner Rückmeldung)

Übrig sind 292 Angaben mit festen Farben (Regeln mit mehreren Selektoren zählen je Selektor). Werkzeuge: `mockup/messung/c3list.cjs`, `c3map.py`, `c3apply.cjs`, `c3img.py`, Vorschlag: `c3_vorschlag.json`. Erweiterter Test mit echten Zuständen `rs2.cjs`: Sperre und Ausnahme im Kader, Spielerliste mit Sperre/Warnung/Stern, Ereignisse, Serien-Felder.

**Gruppen mit Vorschlag** (Bilder: links heute, rechts Vorschlag):

| # | Bereich | Vorschlag | Sichtbar? | Bild |
|---|---|---|---|---|
| 1 | Grautöne, Trennlinien, kleine Textfarben (72 + 8) | `--text`, `--text-soft`, `--muted`, `--line`, `--surface-*`, `--card` | kaum: Trennlinien etwas kräftiger. Im Dunkelmodus „Entfernen“ im Mitglieder-Menü heller rot wie in Training/Spieltag | `C3-1_grau_linien.png`, `C3-1b_mitglieder_entfernen.png` |
| 2 | Blau für Datum, Links, Symbole im Dunkelmodus (11) | `--tone-info-fg` (wie hell) | ja: etwas helleres Blau | `C3-2_blau_dunkel.png` |
| 3 | Ausgewählter Auswahlknopf (5) | Rand `--accent-fill`, Fläche `--tone-info-bg`, Text `--tone-info-fg` | ja: hell kräftigerer blauer Rand | `C3-3_auswahl_aktiv.png` |
| 4 | Nominiert im Spieltags-Kader (24) | Fläche `--tone-success-bg`, Rand `--yes` (wie „Empfohlen“: kräftiger Rand + Ton-Fläche) | ja: hell dunkelgrüner Rand statt hellgrün | `C3-4_kader_nominiert.png` |
| 5 | Sperren und Warnungen (35) | `--tone-danger-*`, `--tone-warning-*` | ja: hell kräftigerer roter Rand; dunkel Warnung bräunlich-orange statt oliv | `C3-5_sperren_warnungen.png` |
| 6 | Hinweis-Kästen, „Inaktiv“-Etikett (9) | `--tone-warning-*`, `--tone-success-*` | in den Tests nicht sichtbar | `C3-6-9-10_farbtafel.png` |
| 7 | Stern bei Ereignissen (10) | Symbol `--star` (wie Leistungsstufe), Fläche `--tone-warning-bg` | ja: Stern-Gold wie bei der Leistungsstufe | `C3-7_ereignis_stern.png` |
| 8 | Serien-Felder im Dunkelmodus (6) | `--tone-info-bg`, `--tone-info-border` (wie hell) | ja: Serien-Kasten blau statt fast schwarz | `C3-8_serien_dunkel.png` |
| 9 | Alte Stärke-Etiketten (5) | `--tone-danger-bg`, `--tone-success-fg`, `--tone-info-*` (Lila entfällt) | in den Tests nicht sichtbar | Farbtafel |
| 10 | Punkte im Sperr-Verlauf (4) | `--chev`, `--no`, `--yes` | in den Tests nicht sichtbar | Farbtafel |

**Ohne Entscheidung:**
- Erlaubte Ausnahmen, bleiben: Spielerkarten-Kacheln `--tile-*` (38), Karten-Symbole Gelb/Rot (25), Kreisdiagramme in der Spielerliste (2), Schatten und Abdunklung hinter Dialogen (7).
- Aufräumen ohne sichtbare Wirkung: 23 Angaben für Klassen, die die App nicht mehr erzeugt, 4 Regeln für `body.dark` (wird nie gesetzt), 5 Ersatzwerte in `var(--x, #…)`, Regeln direkt hinter einem versehentlich ins CSS geratenen `<style id=…>`-Text (greifen nie).

### Etappe C3 · Umsetzung (12.12.2026, ✅ auf DEV geprüft laut Deiner Rückmeldung)

- **Korrektur aus C1:** Beim Ersetzen der kaputten „\n“-Zeile war das schließende `</style>` derselben Zeile mit entfernt worden. Dadurch wurde der Text `<style id="e05-suspension-tile-visual-priority">` Teil des CSS, und die erste Regel danach (gesperrte Kader-Kachel) griff nicht mehr. Sichtbar war nur ein feiner roter Innenrand im Dunkelmodus, der fehlte. `</style>` ist wieder da. Gemessen: identisch mit dem Stand vor C1. Die C1-Messung hatte keine gesperrten Spieler enthalten, deshalb fiel es nicht auf.
- **Gruppen 1–11 umgesetzt** wie im Vorschlag (`c3_vorschlag.json`): 140 Angaben mit fester Farbe auf Tokens. Einzige Anpassung gegenüber der ersten Bildreihe: Das Kader-Symbol auf der Spielerkarte bleibt blau (`--tone-info-bg`), weil das Symbol dort blau ist.
- **Aufgeräumt:** 52 Selektoren mit Klassen, die die App nicht mehr erzeugt, darunter 38 ganze Regeln. Dazu 4 Regeln `body.dark` (wird nie gesetzt) und 5 Ersatzwerte `var(--x, #…)`. Nur geprüfte Klassen; Selektoren mit `:is()`/`:where()` und zusammengesetzte Klassen wie `fg-…` bleiben unangetastet. Gemessen: 0 Unterschiede (31 Ansichten × 4 Fälle + echte Zustände).
- **Gemessen Endstand:** Gesperrte Kachel hell und dunkel wie im freigegebenen Bild. App dunkel sieht bei hellem und dunklem Handy weiterhin gleich aus. 0 Seitenfehler, JavaScript-Syntax geprüft, Tokens-Block identisch mit `tokens.css`, kein undefiniertes Token.
- **Zahlen:** feste Farbwerte außerhalb des Tokens-Blocks 240 → 75. Der Rest sind erlaubte Ausnahmen (Kacheln, Karten-Symbole, Kreisdiagramme, Schatten) und die in C2 ausgelassenen Stellen.
- `DESIGN_SYSTEM.md` §1: Kreisdiagramme sowie Schatten und Abdunklung als erlaubte Ausnahmen ergänzt.

### Nachtrag Randstärke Spielerliste (12.12.2026) – ✅ auf DEV geprüft laut Deiner Rückmeldung

- Laut Deiner Rückmeldung: Spielerliste informativ = dünner Rand (1px), Spieltags-Kader wirksam = dicker Rand (2px).
- Kaderempfehlung in der Spielerliste jetzt 1px `--accent-fill` wie Sperre und Verwarnung. Höhe gleich (81px), hell und dunkel gemessen. Details: `ENTSCHEIDUNGEN.md` E-29, Regel in `DESIGN_SYSTEM.md` §4.

### Etappe C4 · Vorschlag `!important` abbauen (12.12.2026, freigegeben laut Deiner Rückmeldung „Ja“)

Ausgangslage: 309 `!important` im CSS und 28 in 4 Rollen-Auswahlfeldern im HTML (Mitglied einladen / bearbeiten).

Gemessen: Ich habe jedes `!important` testweise entfernt (31 Ansichten und 15 echte Zustände, hell und dunkel) und geprüft, ob sich etwas ändert.

| Gruppe | Anzahl | Ergebnis der Messung | Vorschlag |
|---|---|---|---|
| **C4-1** Überflüssig | 286 | Entfernen ändert nichts. Ausnahme: zwei Regeln für den Rand der Ausnahme-Kachel stehen gegeneinander. Davon bleibt nur eine. | `!important` streichen, nichts sichtbar |
| **C4-2** Hilfsklasse „versteckt“ (`.hidden`) | 1 | Wird gebraucht (sonst erscheint z. B. die Anmeldung) | behalten, im Design-System als erlaubte Ausnahme eintragen |
| **C4-3** Spielerfoto-Größen (Karte 88, Liste 44) | 5 | Wird gebraucht, weil ältere Regeln dagegen stehen | ältere Gegenregeln entfernen, dann `!important` streichen |
| **C4-4** Spieltags-Kacheln (Innenabstand, Mindesthöhe, Farben gesperrt / Ausnahme) | 11 | Wird gebraucht, gleiche Ursache | Regeln der Kachel an einer Stelle zusammenführen, dann streichen |
| **C4-5** Dunkelmodus-Farben (Positions-Chip, Kader-Symbol, Texte Trainingskarte) | 6 | Wird gebraucht, gleiche Ursache | Gegenregeln entfernen, dann streichen |
| **C4-6** Rollen-Auswahl im HTML | 28 | Feste Werte direkt im HTML | in eine CSS-Regel verschieben, Werte aus Tokens |

Ziel: von 337 auf 1 (`.hidden`). Jede Gruppe einzeln mit Messung vorher/nachher (Ziel 0 Unterschiede), dann auf DEV. Die App soll danach genau gleich aussehen.

### Etappe C4-1 · Umsetzung (12.12.2026, ✅ auf DEV geprüft laut Deiner Rückmeldung)

- 284 überflüssige `!important` gestrichen. Die zwei Rand-Regeln der Ausnahme-Kachel, die gegeneinander stehen, behalten ihr `!important` vorerst und werden in C4-4 aufgelöst (damit 286 → 284 + 2).
- Gemessen: 31 Ansichten und 15 echte Zustände, App hell/dunkel × Handy hell/dunkel: 0 Unterschiede. Spieltags-Kader hell und dunkel pixelgleich. Nicht gemessene Zustände geprüft: keine betroffenen Regeln für Tippen/Fokus; Platzhalter-Farbe im Dunkelmodus kommt weiter aus derselben Farbe `--muted`.
- Zahlen: `!important` in der Datei 337 → 54 (25 im CSS, 28 in der Rollen-Auswahl im HTML, 1 nur als Wort in einem Kommentar des Tokens-Blocks).
- Werkzeuge: `mockup/messung/c4_liste.cjs` (Liste aller `!important`), `mockup/messung/c4_strip.cjs` (streicht ausgewählte).

### Etappe C4-2 bis C4-6 · Umsetzung (12.12.2026, ✅ auf DEV geprüft laut Deiner Rückmeldung)

- Neu gemessen nach C4-1: Von den 25 restlichen `!important` im CSS wurden nur noch 3 gebraucht (die anderen hatten nur gegen inzwischen entfernte `!important` gekämpft). 22 gestrichen, 0 Unterschiede.
- **C4-2** `.hidden` bleibt mit `!important`, als einzige erlaubte Ausnahme in `DESIGN_SYSTEM.md` §1 eingetragen.
- **C4-3 / C4-4** Spielerfoto-Größen und Spieltags-Kacheln: brauchten nach C4-1 kein `!important` mehr. Nominierte Kachel: Mindesthöhe 104px jetzt über einen genaueren Selektor (`.playerListRow.matchdaySquadTile.isNominated`) statt `!important`.
- **C4-5** Positions-Chips: Die Farbe aus den Positionsdaten stand als Inline-Hintergrund im Markup, im Dunkelmodus per `!important` überstimmt. Jetzt kommt sie als Variable `--pos-bg`, hell nutzt sie, dunkel bleibt `--surface-2`. Gleiches Aussehen.
- **C4-6** Rollen-Auswahl (Mitglied einladen / bearbeiten): 4 Inline-Stile mit 28 `!important` ersetzt durch eine CSS-Regel mit Tokens. Einzige sichtbare Änderung: Innenabstand links/rechts 14px → 16px (`--space-6`, 14px gibt es nicht als Token), Text dadurch 2px weiter rechts. Höhe unverändert. Bild: `bilder/C4_rollenauswahl_vorher-nachher.png`.
- Gemessen: 31 Ansichten und 15 echte Zustände, alle 4 Kombinationen App/Handy hell/dunkel: 0 Unterschiede außer der Rollen-Auswahl (12 Werte, nur der Abstand). Spieltags-Kader pixelgleich.
- Zahlen: `!important` in der Datei 54 → 2 (`.hidden` und das Wort in einem Kommentar). Gesamt C4: 337 → 1 echtes.


### Etappe C5 · Vorschlag Inline-Stile abbauen (12.12.2026, freigegeben laut Deiner Rückmeldung „Ja“)

Ausgangslage: 151 `style="…"` im HTML und im JavaScript (106 mit festen Pixel- oder Farbwerten), dazu 5 Stil-Texte, die beim Einfügen von Bildern mitgegeben werden.

Gemessen wie bei C4 (jede Stelle einzeln testweise entfernt, hell): 38 wirken in den bisher gemessenen Ansichten, 5 sind sichtbar und ohne Wirkung, **108 liegen in Ansichten, die meine Messung noch nicht abdeckt** (Anmeldung, Vereins- und Mannschaftsverwaltung, Super-Admin, Mitglied bearbeiten, Mannschafts-Info, Teile des Backup-Bereichs). Diese Ansichten nehme ich vor dem Umbau in die Messung auf.

Abstände ohne Token werden auf die Skala 4 · 6 · 8 · 10 · 12 · 16 gebracht: 7 → 8, 9 → 10, 3/5 → 4, 14 → 12 (Innenabstand) bzw. 16 (Abstand zwischen Abschnitten), 18/20/22 → 16. Regeln aus E-26 und §5: Dialog-Fuß 16 über dem letzten Feld (diese Regel gibt es schon, die Inline-Werte 12/14 überstimmen sie bisher), Abschnitt → Abschnitt 16, Titel → Inhalt 8, Label → Feld 6.

| Gruppe | Anzahl | Was | Sichtbar? |
|---|---|---|---|
| **C5-1** Werte aus Daten | 5 | Positionsfarbe, Füllstand der Kreisdiagramme und des Fortschrittsbalkens (`--pos-bg`, `--progress`) | bleiben (erlaubte Ausnahme laut §1) |
| **C5-2** Ein-/Ausblenden | 5 | `display:none` bei Datei-Auswahl, Serienfeldern, Vereinsliste im Backup → Klasse `.hidden` | nein |
| **C5-3** Bilder füllen | 2 + 5 | Wappen und Profilbilder füllen ihren Rahmen → eine CSS-Regel | nein |
| **C5-4** Dialog-Formulare | 49 | Spieler, Training, Spieltag, Einladen, Mitglied bearbeiten, Positionen, Backup: Feldabstände, Dialog-Fuß, Auswahl-Raster, Rollen-Auswahl innen, Farbfeld Position | ja, wenige Pixel |
| **C5-5** Seitenköpfe und Überschriften | 29 | Mehr, Darstellung, Verwaltung: Titel, Untertitel, Abschnittsüberschriften | ja, wenige Pixel |
| **C5-6** Verwaltung | 42 | Super-Admin, Verein, Mannschaften, Mitglieder: Karten, Listenzeilen, Knöpfe volle Breite → vorhandene Komponenten (Karte, Listenzeile, Button) | ja, wenige Pixel |
| **C5-7** Anmeldeseite | 7 | Trennlinie, Feldabstände, Anmelde-Knopf | ja, wenige Pixel |
| **C5-8** Mannschafts-Info | 12 | Karte, Wappen-Zeile, Abschnitte | ja, wenige Pixel |

Reihenfolge: erst C5-1 bis C5-3 (nichts sichtbar), dann C5-4, dann C5-5 bis C5-8. Ab C5-4 jeweils mit Vorher/Nachher-Bildern. Nicht Teil von C5: Stellen, an denen JavaScript beim Bedienen ein Aussehen setzt (`element.style…`), die kommen bei Bedarf in einem eigenen Schritt.

### Etappe C5-1 bis C5-3 · Umsetzung (12.12.2026, ✅ auf DEV geprüft laut Deiner Rückmeldung)

- **Messung erweitert:** neue Ansichten für Anmeldung, Super-Admin (Vereinsliste, Verein, Mannschaft), Vereinsverwaltung mit Mitgliederliste, Mitglied bearbeiten/einladen, Verein/Mannschaft bearbeiten, Rolle ändern, Teamliste Spieltag, Spieltag bearbeiten, Backup für Verein, Mehr-Seiten. Abgedeckt sind jetzt 110 statt 43 der 151 Stellen. Werkzeug: `mockup/messung/cov_verwaltung.cjs` mit `cov_stub.js` (Testdaten ohne Datenbank).
- **C5-1** Werte aus Daten (`--pos-bg`, `--progress`): bleiben, laut §1 erlaubt.
- **C5-2** Ein-/Ausblenden: 3 Datei-Auswahlen, Serienfelder (Training anlegen) und Vereinsliste im Backup nutzen jetzt die Klasse `.hidden` statt `display:none`. Das JavaScript schaltet die Klasse um statt den Stil. Gemessen: Serie ein/aus gleich. Die Umschaltung „Ausgewählte Mannschaften“ im Backup-Dialog ließ sich im Test nicht auslösen; die Änderung dort ist 1:1 (sichtbar = ohne `.hidden`, wie vorher ohne `display:none`).
- **C5-3** Bilder füllen: Wappen und Profilbilder bekommen statt eines Stil-Textes die Klasse `imgFill` (Wappen: einpassen) bzw. `imgFill isCover` (Profilbild: rund, füllend, Radius `--radius-pill`). Geprüft: keine andere Regel mit höherem Gewicht überstimmt sie.
- **Gemessen:** 31 Ansichten, 15 echte Zustände und 16 neue Verwaltungs-Ansichten, hell und dunkel: 0 Unterschiede (der Kreis-Radius steht als 999px statt 50%, gleiches Bild).
- Zahlen: `style="…"` 151 → 145, Stil-Texte für Bilder 5 → 0.

### Nebenbefund · Mitgliederliste im Superadmin-Kontext leer (12.12.2026, ✅ auf DEV geprüft laut Deiner Rückmeldung)

- Laut Deiner Rückmeldung (Bildschirmvideo): Superadmin öffnet „DEV Mannschaft“ über Mehr → Verein / Mannschaft → TuS Hoberge; unter Verwaltung → Mitglieder und Rollen steht „Alle (0)“.
- Ursache: Das Superadmin-Konto ist in DEV Mannschaft selbst als Trainer eingetragen. Die App setzte deshalb die Rolle „Trainer“ und lud die Mitgliederliste nicht, zeigte sie aber an. Details: `DB_MIGRATION_LOG.md` DB-READ-2026-12-12-01 bis -03.
- Reparatur (nur App): Die Liste wird jetzt geladen, wenn die Rolle Admin ist **oder** ein Superadmin eine Mannschaft ausgewählt hat – dieselbe Bedingung wie bei der Anzeige. Der Server erlaubt das (geprüft).
- Getestet in der Testumgebung: vorher leer, nachher 2 Einträge. Alle anderen Ansichten unverändert (0 Unterschiede).


### Etappe C5-4 · Dialog-Formulare (12.12.2026, freigegeben laut Deiner Rückmeldung „Ja“, ✅ auf DEV geprüft laut Deiner Rückmeldung „Passt“)

- Messung erweitert (`mockup/messung/cov_dialoge.cjs`): Training bearbeiten, Serie bearbeiten, Spieltag bearbeiten, Teamliste, Einladen, Rollen ändern, Positionen, Backup Verein (inkl. „Ausgewählte Mannschaften“), Vereinsmitglieder, Mitglied bearbeiten, Mitglied in den Verein einladen. 45 der 51 Stellen sind jetzt messbar; die übrigen 6 (2 Statusmeldungen, Teamliste-Datum, Super-Admin-Backup, Mannschaftsfeld beim Vereins-Einladen) nutzen dieselben Regeln.
- Umbau: 51 Inline-Stile → sechs Regeln mit Tokens: `formField` (Feld-Abstand 10), `formLead` (Auswahl unter Überschrift 8), `formSection` (Abschnitt 16), `formStack` (Liste mit Abstand 8), `formBlock` (Karte im Formular, Abstand 8), `formScrollList` (Höhe = 6 × 44). Dazu Rollen-Auswahl innen und Farbfeld Position (44 × 44). Dialog-Fuß nutzt die vorhandene Regel (16); die zwei älteren Regeln mit 14px für den Fuß werden ebenfalls auf 16 gestellt.
- Sichtbar (gemessen): Feldabstände 9/12 → 10, Auswahl-Raster 7 → 8, Dialog-Fuß 12/14 → 16, Abschnitt 14 → 16, Mannschaftskarte in „Mitglied bearbeiten“ Innenabstand 10 → 12 und Abstand 7 → 8, Backup: Karte 12 → 8, Häkchen-Zeilen wie überall (Abstand 12, ohne Extra-Rand), Farbfeld Positionen 58 → 44 breit. Sonst 0 Unterschiede.
- Bilder: `bilder/C5-4_spieler_anlegen.png`, `bilder/C5-4_mitglied_bearbeiten.png`, `bilder/C5-4_backup_verein.png`, `bilder/C5-4_einladen.png`.
- Umgesetzt wie im Vorschlag gemessen (hell und dunkel gleiche Abweichungen). `style="…"` 145 → 94.

### Etappe C5-5 · Seitenköpfe und Überschriften (12.12.2026, freigegeben laut Deiner Rückmeldung „Ja“, ✅ auf DEV geprüft laut Deiner Rückmeldung „Ja“)

- Messung erweitert (`mockup/messung/cov_verwaltung.cjs`): neu sind die Superadmin-Ansichten „Vereinsmitglieder“ und „Mannschaften“. Damit sind alle 29 Stellen gemessen (hell und dunkel). Neue Klassennamen werden beim Vergleich herausgerechnet (`mockup/messung/klassen_normieren.py`), damit nur echte Änderungen übrig bleiben.
- Umbau: 29 Inline-Stile → Regeln mit Tokens:
  - Seitenkopf mit Plus-Knopf (Spieler, Trainings, Spieltage, Mitglieder und Rollen, Vereinsmitglieder): Titel füllt die Zeile, ohne Außenabstand. Eine Regel für alle.
  - Detailkopf (Mehr-Seiten, Superadmin Verein/Mannschaft/Einstellungen): Untertitel 4 unter dem Titel (`pageHeaderSub`), Kopf 12 unter dem Inhalt davor (`detailHeader.isSpaced`), Textspalte füllt die Zeile (`detailHeaderText`).
  - Abschnittstitel in der Verwaltung: nutzen `formSection` aus C5-4 (Abstand 16). Die vorhandene Schrift-Regel für Titel in Karten gilt auch für diese Titel.
  - Dein Bereich: Knopfzeile „Abmelden / Konto löschen“ (10, wie bisher), Karte „Darstellung“ (12), Auswahlfeld 6 unter dem Label, Hilfetext 8 darunter. Alles wie bisher.
  - Startseite: 1 Stelle ohne Wirkung entfernt.
- Sichtbar (gemessen, hell und dunkel gleich):
  - Abschnittstitel „Vereinsmitglieder“, „Mannschaften im Verein“, „Mannschaft auswählen“: 18 → 16.
  - „Spieler nach Mannschaft“: 22 → 16.
  - Kopf „Mitglieder und Rollen des Vereins“: Abstand Titel → Plus-Knopf 10 → 8.
  - Sonst 0 Unterschiede (Spieler, Trainings, Spieltage, Mehr, Dialoge, Spieltags-Kader).
- Bilder: `bilder/C5-5_verein_verwalten.png`, `bilder/C5-5_superadmin_verein.png`, `bilder/C5-5_superadmin_mannschaft.png`, `bilder/C5-5_vereinsmitglieder.png`. Das offene Menü in „Superadmin: Mannschaft“ kommt nur aus der Testumgebung.
- Zahlen: `style="…"` 94 → 65.
- Umgesetzt wie im Vorschlag gemessen (hell und dunkel gleiche Abweichungen).

### Etappe C5-6 · Verwaltung (12.12.2026, freigegeben laut Deiner Rückmeldung „Ja“, ✅ auf DEV geprüft laut Deiner Rückmeldung „C5-6 passen“)

- Gemessen mit `mockup/messung/cov_verwaltung.cjs` und den bisherigen Messungen, hell und dunkel. 39 der 41 Stellen sind sichtbar gemessen. Nicht gemessen: das Formular „Neue Mannschaft anlegen“ und die Liste „Spieler nach Mannschaft“ mit Einträgen (in der Testumgebung leer). Beide bekommen dieselben Werte wie bisher.
- Umbau: 41 Inline-Stile → Regeln mit Tokens:
  - Knöpfe über die volle Breite: eine Klasse `isBlock` (8 Stellen).
  - Abstände wie bisher, jetzt aus der Skala: `formField` (10), `formLead` (8), `formBlock` (8 oben und unten), `formSection` (16), `adminAction` (10 oben und unten), `card.isSpaced` (12), Knopf über der Mitgliederliste (4 oben, 12 unten).
  - Mannschafts-Kurzinfo (Saison, Jahrgänge, Spieler, Spielstätte): eine Regel statt 5 einzelner Angaben.
  - Mannschaftszeile mit „Bearbeiten“: eigene Regeln für Zeile, Antippfläche und Knopf. Der Knopf ist jetzt ein Standard-Knopf md.
  - Mitgliederkarte: Kopf mit Profilbild, Text, Knöpfe gleich breit. Karte mit Standard-Innenabstand.
  - Spielerliste nach Mannschaft: Gruppenüberschrift (12/6) und Zeile (8/4, Trennlinie) wie bisher.
  - Menü bei der Mannschaft (⋮): bleibt an derselben Stelle, jetzt als Regel (`isBelowHeader`, 44 unter dem Kopf). Ohne diese Regel hätte das Menü den Untertitel verdeckt.
- Sichtbar (gemessen, hell und dunkel gleich):
  - Mitgliederkarten (Verein verwalten): Innenabstand 10 → 12 (Karten-Standard), Profilbild 48 → 44.
  - Karte „Mitglieder und Rollen des Vereins“ (Superadmin): Innenabstand 14 → 12.
  - „Bearbeiten“ in der Mannschaftsliste: Knopf md wie überall: 40 hoch statt 44, Schrift 14 statt 16.
  - Mannschafts-Kurzinfo: 4 statt 3 Abstand unter dem Namen.
  - „Neuen Verein anlegen“: Knöpfe 16 statt 14 unter dem letzten Feld (wie Dialog-Fuß).
  - Sonst 0 Unterschiede.
- Bilder: `bilder/C5-6_mitgliederkarte.png`, `bilder/C5-6_mannschaften.png`.
- Zahlen: `style="…"` 65 → 24. Danach bleiben: 5 Werte aus Daten (erlaubt), 7 Anmeldeseite (C5-7), 12 Mannschafts-Info (C5-8).
- Umgesetzt wie im Vorschlag gemessen (hell und dunkel gleiche Abweichungen).

### Nebenbefund · Dialog-Fuß in drei Verwaltungs-Dialogen (12.12.2026, ✅ auf DEV geprüft laut Deiner Rückmeldung „Die Dialoge passen“)

- Laut Deiner Rückmeldung (Screenshots bei der Prüfung von C5-6): In „Neuen Verein anlegen“ stehen ✕ und „Abbrechen“ zusammen, in „Mitglied einladen“ ist der Knopf „Einladen“ nur halb breit. Das gab es schon vor C5-6.
- Regel (§5, E-08): Formular-Dialog → nur ✕ oben, im Fuß nur die Hauptaktion über die volle Breite. ✕ und „Abbrechen“ nie zusammen.
- Ursache: „Neuen Verein anlegen“ und „Neue Mannschaft anlegen“ hatten noch ihr altes „Abbrechen“. „Mitglied einladen“ nutzte ein eigenes Raster mit zwei Spalten, dessen zweiter Knopf („Abbrechen“) mit E-08 entfallen war.
- Reparatur: „Abbrechen“ in beiden Anlege-Dialogen entfernt. „Mitglied einladen“ nutzt jetzt den Standard-Fuß (`dlgFoot`); die alten Regeln `.inviteFormActions` sind entfernt. Der Knopf „Einladen“ ist jetzt ein Standard-Knopf lg (volle Breite, Schrift 16 statt 14).
- Geprüft: weitere Dialoge mit ✕ und „Abbrechen“ gibt es nicht mehr (übrig: Bestätigungen, dort so gewollt, und die Foto-Auswahl). Sonst 0 Unterschiede.
- Bilder: `bilder/E-08_nachtrag_verein_anlegen.png`, `bilder/E-08_nachtrag_mannschaft_anlegen.png`, `bilder/E-08_nachtrag_mitglied_einladen.png`.

### Nebenbefund · Vereinsliste (Superadmin) passt nicht ins Design System (12.12.2026, E-30 freigegeben laut Deiner Rückmeldung „Ja“, ✅ auf DEV geprüft laut Deiner Rückmeldung „Passen beide“)

- Laut Deiner Rückmeldung (Screenshot „Verein / Mannschaft“): Die Übersicht passt noch nicht ins Design System.
- Geprüft und als Vorschlag E-30 in `ENTSCHEIDUNGEN.md` beschrieben: Karte in Karte, Text-Knopf statt Plus im Kopf, doppelte Erklärung mit blauem Hinweis, überflüssiger Zeilen-Untertitel, Technikwort „Plattformverwaltung“.
- Bilder: `bilder/E-30_vereine.png`, `bilder/E-30_verein.png`.

### Gesamtprüfung · Bereich „Mehr“ (12.12.2026, Befund E-31; umgesetzt in E-31a bis E-31d, siehe ENTSCHEIDUNGEN.md)

- Anlass: Deine Rückmeldung nach E-30. Alle 10 Mehr-Seiten nachgestellt und gegen das Design System geprüft.
- 10 Befunde (M1–M10) und ein Vorschlag in vier Etappen (E-31a–d): siehe `ENTSCHEIDUNGEN.md` E-31.
- Bilder des heutigen Stands: `bilder/E-31_heute_1_start_konto_verein.png`, `bilder/E-31_heute_2_verwaltung.png`, `bilder/E-31_heute_3_einstellungen_daten.png`.

### Etappe E-31a · Aufbau der Mehr-Seiten (12.12.2026, freigegeben laut Deiner Rückmeldung „Ja“, ✅ auf DEV geprüft laut Deiner Rückmeldung „Passen beide“)

- Ein Kopf je Seite, keine Seitenkarte, keine doppelten Titel. Details und Messung in `ENTSCHEIDUNGEN.md` E-31.
- Bilder: `bilder/E-31a_start_konto.png`, `bilder/E-31a_kadergroesse_positionen.png`, `bilder/E-31a_mitglieder_daten.png`.

### Etappe E-31b · Namen und Wege (12.12.2026, freigegeben laut Deiner Rückmeldung „Ja“, ✅ auf DEV geprüft laut Deiner Rückmeldung „Passt“)

- Ein Name „Kadergröße“, ein Titel „Mitglieder und Rollen“, Verwaltung zeigt die Einstellungen der ausgewählten Mannschaft direkt, Technikwörter ersetzt. Details in `ENTSCHEIDUNGEN.md` E-31.
- Zurück-Wege geprüft. Nur Texte und Menüeinträge ändern sich.
- Bilder: `bilder/E-31b_mehr_verwaltung.png`, `bilder/E-31b_kadergroesse_mitglieder.png`, `bilder/E-31b_verein_konto.png`.

### Etappe E-31c · Konto (12.12.2026, freigegeben laut Deiner Rückmeldung „Ja“, ✅ auf DEV geprüft laut Deiner Rückmeldung „Passt“)

- „Abmelden“ allein in voller Breite; „Konto löschen“ als eigener Abschnitt unten, deaktiviert mit Grund (die Funktion ist in der App abgeschaltet). Details in `ENTSCHEIDUNGEN.md` E-31.
- Bild: `bilder/E-31c_konto.png`.

### Etappe E-31d · Vereinsansicht und Texte (12.12.2026, freigegeben laut Deiner Rückmeldung „Ja“, ✅ auf DEV geprüft laut Deiner Rückmeldung „Passt“)

- Vereinsadmin: nur noch ein Zurück-Pfeil auf „Verein / Mannschaft“. Vereinsinformationen als Liste (Bezeichnung über Wert, nach E-22), auch für Superadmins.
- Erklärtexte bei Kadergröße, Darstellung und Mitglieder und Rollen auf einen kurzen Satz gekürzt.
- Messung (Kopie, 360 px, hell und dunkel; Hauptseiten, Verwaltung, Dialoge, Mehr-Seiten): Es ändern sich nur die gewollten Stellen: Vereinsansicht des Vereinsadmins (ein Pfeil weniger, Liste statt Zeile), die drei Erklärtexte und der Text „Mitglieder und Rollen“. Superadmin-Ansichten behalten ihre Zurück-Pfeile. Dialoge unverändert. Die übrigen Abweichungen in den Hauptseiten sind die bekannte, zufällige Reihenfolge der Spielerliste im Messaufbau.
- Hinweis zum Bild: Das Vereinswappen links neben „Testverein“ lädt im Messaufbau nicht. In der App steht dort das Wappen (oder das Schild-Symbol).
- Bilder: `bilder/E-31d_verein.png`, `bilder/E-31d_texte.png`. Details in `ENTSCHEIDUNGEN.md` E-31.

### Etappe C5-7 · Anmeldeseite und Name „KADAssist“ (12.12.2026, freigegeben laut Deiner Rückmeldung „Ja“, ✅ auf DEV geprüft laut Deiner Rückmeldung „Passt“)

Anlass laut Deiner Rückmeldung (Bild der Anmeldeseite): Die App heißt nicht mehr „Jugendmannschaft“, sondern KADAssist.

- Titel „KADAssist“ statt „Jugendmannschaft“, in der Größe aus dem Design System (24 statt 32).
- Untertitel „Melde dich mit deiner E-Mail an.“ statt „Anmeldung für Trainer“ (auch Admins melden sich hier an).
- Beispiel im E-Mail-Feld „name@beispiel.de“ statt „trainer@example.de“.
- Einladung: Überschrift „Deine Einladung“ statt „Einladung als Trainer“ (Einladungen gibt es auch für Admins), Text „Lege jetzt dein Passwort fest. Danach kannst du KADAssist direkt nutzen.“
- Die 7 Formatierungen im Seitencode entfallen. Stattdessen gelten Klassen und Regeln mit Tokens (`formLead`, `isBlock formField`, Trennlinie mit `--line`).
- Name auf dem Startbildschirm des Handys (App-Datei `manifest.json`): „KADAssist“ statt „Jugendmannschaft“. Hinweis: Wer die App schon auf dem Startbildschirm hat, sieht den neuen Namen erst, wenn das Handy die App-Datei neu lädt oder die App neu hinzugefügt wird.
- Fehlt der Name einer Mannschaft, steht intern „Mannschaft“ statt „Jugendmannschaft“.
- Messung (Kopie, hell und dunkel, alle Verwaltungsansichten, Dialoge, Mehr-Seiten): Es ändert sich nur die Anmeldeseite (und die Pfeile aus E-32).
- Bild (heute | neu, hell und dunkel, Anmelden und Einladung): `bilder/C5-7_anmeldung.png`.

### Etappe E-32 · Ein Zurück-Pfeil je Seite (12.12.2026, freigegeben laut Deiner Rückmeldung „Ja“, ✅ auf DEV geprüft laut Deiner Rückmeldung „Passt“)

- In der Vereins- und Mannschaftsverwaltung gibt es nur noch den Pfeil im Seitenkopf. Er geht immer eine Ebene zurück. Details in `ENTSCHEIDUNGEN.md` E-32.
- Bild: `bilder/E-32_ein_zurueck_pfeil.png`.

### Etappe C5-8 · Mannschafts-Info (12.12.2026, freigegeben laut Deiner Rückmeldung „Ja“, ✅ auf DEV geprüft laut Deiner Rückmeldung „Passt“)

Betrifft: Mehr → Verein / Mannschaft für Trainer und Mannschaftsadmins (Vereinsadmins sehen die Vereinsansicht aus E-31d).

- Heute: eine große Karte mit eigenem Innenabstand, Wappen-Zeile, Trennlinien und Zwischentiteln, Kadergröße als große Zahl, Saison und Rolle als graue Sätze. 12 Formatierungen stehen direkt im Seitencode.
- Neu, wie die Vereinsansicht (E-31d):
  - Kopf mit Wappen, Mannschaftsname und darunter der Verein.
  - Abschnitt „Mannschaft“ als Liste (E-22): Kadergröße, Saison, Deine Rolle. Ohne aktive Saison steht „Keine aktive Saison hinterlegt“.
  - Abschnitt „Verein“ als Liste: Kurzname (falls vorhanden), Heimspielstätte („Nicht hinterlegt“, falls leer), Trainingsort („Wie Heimspielstätte“, falls nicht abweichend). Ohne Verein entfällt der Abschnitt, im Kopf steht „Kein Verein zugeordnet“.
- Keine Formatierung mehr im Seitencode (12 → 0). Nicht mehr genutzte Regeln (`teamInfo…`, `clubCrestBox`, `clubCrestPlaceholder`) entfallen. Keine neuen Regeln, Farben oder Größen.
- Messung (Kopie): Es ändert sich nur diese Seite. Verwaltung, Dialoge und die übrigen Mehr-Seiten bleiben gleich.
- Hinweis zum Bild: Das Wappen lädt im Messaufbau nicht (dort steht nur der Ersatztext). In der App steht dort das Wappen oder das Schild-Symbol.
- Bild (heute | neu, hell und dunkel): `bilder/C5-8_mannschafts_info.png`. Umbau-Skript: `mockup/C5-8_umbau.py`.

### Nebenbefund · Kopfbereich scrollt weg (aus E22, 12.12.2026, freigegeben laut Deiner Rückmeldung „Ja“, ✅ auf DEV auf dem iPhone geprüft laut Deiner Rückmeldung „Ja“)

Anlass: Befund aus E22 (Benachrichtigungen), Kriterium AK-19 in `docs/E22_BENACHRICHTIGUNGEN_SPEZIFIKATION.md`. Der Kopfbereich „KADAssist“ scrollt beim Scrollen weg (laut Deiner Rückmeldung auf dem iPhone bestätigt). Für die Glocke muss er stehen bleiben.

**Ursache (geprüft, nicht geraten):**
- `header` hat `position:sticky; top:0`. „Sticky“ klebt immer am nächsten Element, das selbst scrollen kann.
- `html` und `body` haben `overflow-x:hidden`. Laut CSS-Regel wird dann `overflow-y` automatisch zu `auto`. `html` gibt seinen Wert an das Browserfenster weiter, `body` aber nicht: Dadurch wird `body` selbst zu einem scrollfähigen Element.
- `body` ist aber so hoch wie sein Inhalt und scrollt nie selbst, es scrollt immer das Fenster. Der Kopf klebt also an `body` und wandert mit ihm weg.
- Messung (Chromium, 390 px, 800 px gescrollt): heute steht der Kopf bei −800 px (weg). `body`: `overflow-x:hidden`, `overflow-y:auto`.

**Vorschlag:** `overflow-x:clip` statt `hidden` an `html` und `body`. `clip` schneidet seitlich genauso ab, macht das Element aber nicht scrollfähig. `hidden` bleibt davor als Rückfall für sehr alte Browser (Safari vor Version 16, dort bleibt es wie heute).

**Geprüft (Kopie, Chromium):**
- Kopf bleibt bei 360 px und 390 px stehen: Dashboard, Spieler, Training, Spieltag, Mehr sowie Training-Details, Spieltag, Spieltags-Kader und Mehr → Verwaltung (überall Kopf bei 0 px und oben sichtbar).
- Klebende Tableisten (`.tabs`) und Tabellenköpfe: In keiner der Ansichten klebt unter dem Kopf ein weiteres Element (`.tabs` hat kein `top`, es gibt keine Tabellen außerhalb eines eigenen Rahmens). Nichts rutscht unter den Kopf.
- Seitliches Überlaufen: Ein absichtlich 900 px breites Element lässt die Seite nicht seitlich scrollen (wie heute).
- Dialoge liegen weiter über dem Kopf (Dialog-Ebene 30, Kopf 10).
- Abstand oben (Notch/Statusleiste): Der Kopf wird nicht verändert. Die App nutzt die Statusleiste „default“, der Inhalt beginnt also unter der Statusleiste, daran ändert sich nichts.
- Sonst keine Verschiebung: Hauptseiten, Verwaltung und Dialoge sind vorher und nachher gleich (nur die bekannte zufällige Reihenfolge der Spielerliste).
- Nicht prüfbar in meiner Umgebung: echtes iPhone (Safari und Home-Bildschirm-App). Das prüfst Du bitte auf DEV, hell und dunkel.
- iPhone auf DEV: Kopf bleibt stehen laut Deiner Rückmeldung „Ja“ (12.12.2026). Damit ist die Voraussetzung für E22 AK-19 erfüllt; die Glocke selbst kommt mit E22.

Umbau-Skript: `mockup/Kopfbereich_sticky_umbau.py`.

### Nebenbefund · Aufblitzen beim Öffnen einer Mannschaft (12.12.2026, freigegeben laut Deiner Rückmeldung „Ja“, ✅ auf DEV geprüft laut Deiner Rückmeldung „Sieht gut aus“)

Anlass: Deine Bildschirmaufnahme (12.12.2026, iPhone, dunkel). Als Superadmin unter Verein → „Mannschaften im Verein“ eine Mannschaft antippen (gut sichtbar bei „G-Junioren“).

**Beobachtet (Einzelbilder aus dem Video):**
1. Unter der Mannschaftsliste blitzt kurz die Karte „Kadergröße“ aus der Verwaltung auf („So viele Spieler schlägt die Kaderempfehlung vor … Kadergröße (1–60)“).
2. Danach steht kurz der Name der vorher geöffneten Mannschaft („DEV Mannschaft“) im Kopf, bevor „G-Junioren“ erscheint.

**Ursache (im Test nachgestellt):**
1. Beim Öffnen wird die App für die gewählte Mannschaft neu aufgebaut. Dabei wird der Verwaltungsbereich (Kadergröße, Positionen, Mitglieder) für Superadmins eingeblendet und erst am Ende wieder ausgeblendet. Die Vereinsansicht ist in dieser Zeit noch sichtbar.
2. Die Mannschaftsansicht wird eingeblendet, bevor ihr Kopf mit der neuen Mannschaft gefüllt ist. Bis die Daten geladen sind, steht dort noch die vorherige Mannschaft.

**Vorschlag:**
1. Solange eine Mannschaft geöffnet wird, bleibt der Verwaltungsbereich verborgen. Geöffnet wird er wie bisher erst über die Mannschafts-Einstellungen.
2. Der Kopf zeigt sofort den Namen der gewählten Mannschaft. Saison und Infos stehen kurz als „Mannschaftsinformationen werden geladen …“, bis sie da sind.

**Geprüft (Kopie, Testumgebung):** Alle sichtbaren Zustände beim Öffnen aufgezeichnet. Heute: „Kaderkarte sichtbar“ → „alte Mannschaft“ → „G-Junioren“. Neu: nur „G-Junioren“. Mannschafts-Einstellung „Kadergröße“ öffnet danach weiter richtig, Zurück-Wege (E-32) unverändert, sonst keine Veränderung in Hauptseiten, Verwaltung und Dialogen. Keine Änderung an Farben, Größen oder Texten außer dem Ladehinweis.

Umbau-Skript: `mockup/Mannschaft_oeffnen_blitzer_umbau.py`.

### Etappe C6 · Plan: Gestaltungsblöcke zusammenführen (12.12.2026, Plan freigegeben laut Deiner Rückmeldung „Ja“)

**Bestand (gemessen):** 42 `<style>`-Blöcke. Davon ist 1 der Token-Block (bleibt unverändert und getrennt, er muss gleich `tokens/tokens.css` sein). Die anderen 41 Blöcke haben zusammen rund 150 KB, darunter 32 Bildschirmbreiten-Regeln (`@media`). 14 Blöcke stehen mitten im `<body>`, 28 im `<head>`. Viele sind kleine Einzelkorrekturen („DEV-Korrektur“, „E05: …“), die frühere Regeln wieder überschreiben. Einziges `!important`: `.hidden` (erlaubt). Kein `@import`.

**Ziel:** ein Gestaltungsblock nach dem Token-Block, ohne tote und doppelte Regeln. **Sichtbar ändert sich nichts.**

**Vorgehen in Schritten** (jeder Schritt einzeln: Kopie, Messung, Freigabe, DEV, Deine Prüfung):

| Schritt | Inhalt | Warum sicher |
|---|---|---|
| **C6-1** Zusammenlegen | Die 41 Blöcke werden in **genau derselben Reihenfolge** zu einem Block im `<head>` zusammengelegt. Die alten Namen bleiben als Kommentar-Überschriften stehen. | Bei gleicher Reihenfolge rechnet der Browser genau gleich. Kein Block wird von JavaScript angesprochen (geprüft). |
| **C6-2** Tote Regeln | Regeln für Klassen, die in der App nirgends mehr vorkommen. Heute ca. 75 Kandidaten (z. B. alte Tabellen-Ansicht `tablewrap`, `sortHeaderBtn`, alte Spielerkarten-Statistik `playerCardStat…`). Jeder Kandidat wird einzeln geprüft, auch auf zusammengesetzte Klassennamen im JavaScript. | Was nirgends vorkommt, kann nichts anzeigen. |
| **C6-3** Doppelte Regeln | Wird eine Eigenschaft später für denselben Selektor im selben Bildschirmbereich wieder gesetzt, fällt der frühere Wert weg. | Der frühere Wert wirkt heute schon nicht mehr. |
| **C6-4** Ordnen (optional, ⏭ übersprungen am 13.12.2026 laut Deiner Rückmeldung „Überspringen. Wenn es nicht wichtig ist“) | Abschnitte in der Reihenfolge Grundlagen → Komponenten → Seiten → Dunkel, mit Überschriften. Nur dort, wo sich Regeln nicht gegenseitig beeinflussen. | Wird nur gemacht, wenn die Messung keinen Unterschied zeigt; sonst bleibt die Reihenfolge. |

**Messung bei jedem Schritt:** alle Messansichten (Hauptseiten, Spielerkarte, Training, Spieltag, Mehr-Seiten, Verwaltung, Superadmin, Dialoge, Anmeldung), hell und dunkel, 360 px. Verglichen werden für jedes sichtbare Element Position, Größe und rund 35 Gestaltungswerte (Farben, Abstände, Schrift, Rahmen). Ziel: **0 Unterschiede**. Dazu die Prüfliste aus §10. Vorher/Nachher-Bilder gibt es nur, falls doch ein Unterschied auftaucht.

**Für Dich:** Pro Schritt nur ein kurzer Rundgang auf DEV (ein paar Seiten in Hell und Dunkel ansehen), weil sich nichts ändern soll.

**Danach (eigene Etappe, nicht Teil von C6):** 75 feste Farbwerte (Hex) außerhalb des Token-Blocks prüfen. Ein Teil ist erlaubt (Spielerkarten-Kacheln, Karten Gelb/Rot, Kreisdiagramme, Dialog-Abdunklung, §1), der Rest wird auf Tokens umgestellt.

### Etappe C6-1 · Zusammenlegen (12.12.2026, freigegeben laut Deiner Rückmeldung „Ja“, ✅ auf DEV geprüft laut Deiner Rückmeldung „Ja“)

- Die 41 Gestaltungsblöcke (ohne Token-Block) werden in unveränderter Reihenfolge zu einem Block `appStyles` direkt nach dem Token-Block zusammengelegt. Jeder frühere Block beginnt mit einer Kommentar-Überschrift „Abschnitt (früher eigener Block …)“.
- Danach hat die Datei 2 Gestaltungsblöcke: Tokens und App. Keiner steht mehr mitten im Seitencode.
- Kontrolle: Der neue Block enthält Zeichen für Zeichen dieselben Regeln in derselben Reihenfolge; der übrige Seitencode ist unverändert; kein Block wird von JavaScript angesprochen; kein Block lag in einem Skript.
- Messung (Kopie, hell und dunkel): 97 Messansichten (Hauptseiten, Spielerkarte, Training, Spieltag, Mehr-Seiten, Verwaltung, Superadmin, Dialoge, Anmeldung). **0 Unterschiede** bei Position, Größe und Gestaltungswerten. In 6 Ansichten mit Spielerliste steht die Liste in anderer Reihenfolge (bekannte Zufallsreihenfolge im Messaufbau); dieselben Elemente mit denselben Werten.
- Prüfliste §10: keine neuen Werte, Farben oder `!important`; Token-Block unverändert.
- Umbau-Skript: `mockup/C6/C6-1_zusammenlegen.py`.

### Etappe C6-2 · Tote Regeln (12.12.2026, freigegeben laut Deiner Rückmeldung „Ja“ am 13.12.2026, ✅ auf DEV geprüft laut Deiner Rückmeldung „sieht auf den schnellen Blick alles normal aus“)

- Geprüft: alle 526 Klassen, die im App-Gestaltungsblock als Pflichtbestandteil eines Selektors vorkommen (nicht nur innerhalb von `:not()`, `:is()` o. Ä.).
- Als „tot“ gilt eine Klasse, die außerhalb der Gestaltungsblöcke nirgends vorkommt: weder im Markup noch im JavaScript, auch nicht zusammengesetzt (z. B. `'matchday'+name` oder `${…}Badge`). Eine Klasse mit möglichem zusammengesetzten Fund bleibt vorsichtshalber (`matchdayPlayerName`).
- Ergebnis: **72 tote Klassen**. Betroffen sind 123 Regeln: 111 fallen ganz weg, bei 12 fällt nur der tote Teil der Selektorliste weg. Insgesamt 131 Selektoren, rund 9,5 KB. Leere `@media`-Blöcke entfallen.
- Tote Klassen: .
- Kontrolle: Seitencode außerhalb des Gestaltungsblocks unverändert; danach findet die Prüfung keine tote Klasse mehr.
- Messung (Kopie, hell und dunkel, 194 Messansichten): **0 Unterschiede** bei Position, Größe und Gestaltungswerten (nur die bekannte Zufallsreihenfolge der Spielerliste).
- Umbau-Skript: `mockup/C6/C6-2_tote_regeln.py` (mit `mockup/C6/css.py`).

### Nebenbefund · Spielerkarte: Kacheln „Training“ und „Spieltage“ uneinheitlich (13.12.2026, freigegeben laut Deiner Rückmeldung „Ja“, ✅ auf DEV geprüft laut Deiner Rückmeldung „Passt“)

Anlass: Dein Bildschirmfoto (iPhone, dunkel, 13.12.2026). Die Überschrift „Training“ steht tiefer als „Spieltage“, die Inhalte der beiden Kacheln sind nicht auf einer Linie.

- **Nicht durch C6:** Die Spielerkarte ist vor C6 und nach C6-2 in der Messung identisch. Der Fehler bestand schon vorher.
- **Ursache:** Beide Kacheln sind Knöpfe (`button`). Ein Knopf zentriert seinen Inhalt automatisch senkrecht. „Spieltage“ hat vier Zeilen und ist höher; „Training“ wird auf dieselbe Höhe gestreckt, und sein Inhalt rutscht in die Mitte (Messung 390 px: Überschrift 11 px tiefer, Kreis ebenfalls verschoben).
- **Vorschlag:** Inhalt beider Kacheln oben ausrichten. Überschriften und Kreise stehen dann auf einer Linie. „56 % Teilnahme“ bleibt mittig neben dem Kreis, die vier Werte bei „Spieltage“ beginnen oben neben dem Kreis. Unten in „Training“ bleibt etwas Luft, weil die Kachel gleich hoch ist wie „Spieltage“.
- Drei Regeln mit vorhandenen Werten, keine neuen Farben oder Größen. Kachel „Ereignisse“ unverändert.
- Messung (Kopie): Es ändern sich nur die beiden Kacheln in der Spielerkarte, alle anderen Ansichten gleich.
- Bild (heute | neu, hell und dunkel): `bilder/Spielerkarte_kacheln.png`. Umbau-Skript: `mockup/Spielerkarte_kacheln_umbau.py`.

### Etappe C6-3 · Überschriebene Angaben (13.12.2026, ✅ auf DEV geprüft laut Deiner Rückmeldung „Passt jetzt, C6-3 auch“)

- Regel für das Entfernen: Eine Angabe fällt nur weg, wenn **weiter hinten** im Gestaltungsblock für **genau denselben Selektor** (Zeichen für Zeichen, also gleiche Stärke) im **selben Bildschirmbereich** (gleiche `@media`-Bedingung) dieselbe Eigenschaft wieder gesetzt wird, auch über eine Sammelangabe (z. B. `margin` statt `margin-top`). Bei einer Selektorliste muss das für jeden Selektor der Liste gelten.
- Nicht angefasst: Variablen (`--…`), Angaben innerhalb derselben Regel (bewusste Rückfälle für ältere Browser) und frühere Angaben, deren späterer Wert neuere Technik nutzt (`color-mix`, `clip`, `dvh`, `env()` usw.), damit ältere Browser ihren Rückfall behalten. Eine `!important`-Angabe wird nur durch eine ebensolche ersetzt.
- Ergebnis: **41 Angaben** fallen weg, dadurch werden 18 Regeln ganz leer und entfallen. Beispiele: `.modal { z-index:30 }`, `.playerCardHero .playerPhoto { width:88px; height:88px }`, `.iconAddButton { display:inline-flex … }`, `.trainingSummary small { position:absolute; right:10px; top:10px }`.
- Weil die spätere Angabe heute schon gewinnt, ändert sich auch bei Antippen, Fokus oder anderen Zuständen nichts.
- Messung (Kopie, hell und dunkel, 194 Messansichten): **0 Unterschiede** bei Position, Größe und Gestaltungswerten (nur die bekannte Zufallsreihenfolge der Spielerliste).
- Umbau-Skript: `mockup/C6/C6-3_ueberschriebene_angaben.py`.

### Level-Zeile in Trainings- und Spieltagslisten (13.12.2026, ✅ auf DEV geprüft laut Deiner Rückmeldung „Passt jetzt, C6-3 auch“)

- Befund (iPhone, Deine Rückmeldung zu C6-3): In den Listen bei Training und Spieltag stehen Positionen und Level in einer Zeile, sollen aber untereinander stehen. Die Sterne sitzen höher als der Level-Text daneben.
- Ursache, nicht durch C6-3: Unter den 41 entfernten Angaben betrifft keine diese Stellen. Positionen und Level liegen im Code in einem gemeinsamen Zeilen-Behälter (`.trainingPlayerTags`), der umbricht nur, wenn der Platz nicht reicht. Das ist seit der ersten Fassung so. Nur der Spieltag-Kader (`.playerListIdentity`) zeigt sie schon untereinander. Die Sterne werden mit `vertical-align:-0.18em` an der Textgrundlinie ausgerichtet; dadurch liegt ihre Mitte rund 3 Bildpunkte über der Textmitte (gemessen an den Bildpunkten der Sterne und des Textes).
- Änderung (3 Regeln am Ende von `appStyles`, nur Tokens):
  - `.trainingPlayerTags > .trainingLevel` nimmt die ganze Breite ein, also immer eine eigene Zeile unter den Positionen.
  - Level-Zeile (`.trainingLevel`, `.playerListLevel`, `.playerCardLevel`) als Reihe, Sterne und Text mittig zueinander, Abstand `--space-1`.
  - Sterne in diesen Zeilen ohne Grundlinien-Versatz.
- Messung: Versatz Sternmitte zu Textmitte vorher 2,7–3,7 Punkte, nachher 0–1 Punkt (bei Wörtern mit Unterlänge wie „Fortgeschritten“ etwas mehr, weil das „g“ mitgezählt wird). 194 Messansichten hell und dunkel: Änderungen nur in Ansichten mit Level-Anzeige (Spielerliste, Spielerkarte, Training Rückmeldung/Anwesenheit/Ereignisse, Spieltag Kader).
- Bild: `bilder/Level_Zeile.png` (Training, dunkel, 390 px).
- Umbau-Skript: `mockup/Level_Zeile_umbau.py`.

### Etappe C6-4 · Ordnen (13.12.2026, ⏭ übersprungen)

- Übersprungen laut Deiner Rückmeldung „Überspringen. Wenn es nicht wichtig ist“. Das Ordnen hätte nichts Sichtbares verbessert und birgt ein Restrisiko, weil in den Gestaltungsregeln die Reihenfolge zählt. Die Abschnitte bleiben in der heutigen Reihenfolge mit ihren Überschriften aus C6-1.

## Etappe C7 · Feste Farbwerte (13.12.2026)

### C7-1 · Farben aus dem Design System (13.12.2026, ✅ auf DEV geprüft laut Deiner Rückmeldung „Ja passt.“)

Bestand in `appStyles`: **80 feste Farbangaben** (75 Hex-Werte, 5 `rgba`). Dazu **13 Hex-Werte im Programmcode**.

**Bleiben, weil erlaubte Ausnahmen nach DESIGN_SYSTEM.md §1 (43):**
- Spielerkarten-Kacheln `--tile-*` (24, hell und dunkel).
- Karten-Symbole Gelb (6: `#facc15` 5×, `#eab308` 1× in der Ereignis-Auswahl).
- Kreisdiagramme der Spielerliste (2).
- Schatten und Abdunklung hinter Dialogen (11).

**Werden ersetzt oder entfallen (36):**

| Stelle | Vorher | Nachher | Sichtbar? |
|---|---|---|---|
| Dunkle Kachelfarben `--tile-*` (Training, Spieltage, Ereignisse) | 12 Werte doppelt, später identisch noch einmal gesetzt | frühere Fassung entfällt | nein |
| Pfeil in den Kacheln `.playerCardTileArrow` | `#64748b` | entfällt (wird immer von `--chev` überstimmt) | nein |
| Rote Karte (Chip und Verlauf), hell / dunkel | `#b91c1c` / `#f87171` | `--tone-danger-fg` / `--no` (gleiche Werte) | nein |
| Rote Karte in der Ereignis-Auswahl | `#dc2626` | `--danger-fill` (gleicher Wert) | nein |
| Fokusrahmen der Kacheln | `#93c5fd` (hellblau) | `--focus-color` (wie überall sonst) | nur bei Tastatur-Fokus, kräftiger blau |
| Ereignis-Auswahl Gelb / Rot (Kästchen hinter der Karte) | `#fff7df` / `#ffeded`, dunkel `#450a0a` | `--tone-warning-bg` / `--tone-danger-bg` | kaum, Gelb etwas kräftiger |
| Ereignis-Chips Gelb / Rot | `#fff4bf` + Text `#a16207` / `#fee2e2`, dunkel Text `#facc15`, Fläche `#450a0a` | Töne Warnung / Gefahr | kaum |
| Ereignis-Knöpfe Gelb / Rot (Fläche, Rand) | `#fffbeb`, `#fcd34d`, `#fca5a5`, dunkel `#450a0a`, `#991b1b` | Töne Warnung / Gefahr | kaum |
| Gesperrter Spieler, der zugleich nominiert ist (Spieltag-Kader) | Fläche `#63343a`, Rand `#d97777`, Text `#fff1f2` | `--tone-danger-bg`, Rand `--no`, Text `--text` | **ja, hell**: bisher dunkelrote Kachel mit dunkler Schrift (kaum lesbar), jetzt hellrot wie ein gesperrter Spieler. Dunkel unverändert, dort gilt eine andere Regel. |

**War offen, entschieden (siehe unten):** Der feine Rand der Positions-Chips in der Spielerliste (`#0000000a`, 4 % Schwarz) liegt auf der Positionsfarbe aus den Daten. Deine Frage: Kann der Rand nach einer Regel aus der Positionsfarbe entstehen („x % dunkler“)? Ja, mit `border-color:color-mix(in srgb, var(--pos-bg, var(--card)), var(--text) x%)`. Davor steht `border-color:var(--line)` als Rückfall für ältere Browser. Gilt nur hell; dunkel haben die Chips schon `--line`. Stufen zur Wahl, Bild `bilder/C7-1_rand_positionen.png`:
- A · 10 % dunkler (Empfehlung: etwas deutlicher als heute, bleibt ruhig)
- B · 20 % dunkler
- C · 30 % dunkler
- Nebenbefund: Bei dunklen Positionsfarben (z. B. `#6b7280`, die Standardfarbe beim Wiederherstellen) ist die dunkle Schrift schlecht lesbar. Das ist unabhängig vom Rand und wird hier nicht geändert.

**Programmcode (13), bleiben:** 8 Vorschlagsfarben für Positionen, 3× die Standardfarbe einer neuen Position (`#e2e8f0`), 1× Standardfarbe beim Wiederherstellen (`#6b7280`) – das sind Daten, keine Gestaltung (§1, C4). Dazu 1× `theme-color` im Seitenkopf (`#0f172a` = `--header-bg`), dort kann der Browser keine Variablen lesen.

**Entscheidung Rand der Positions-Chips:** 15 % dunkler als die Positionsfarbe, laut Deiner Rückmeldung „Ja“ auf diesen Vorschlag. Begründung: so deutlich wie der Rand normaler Karten (Kontrast etwa 1,3:1). Signal-Ränder (nominiert, empfohlen, gesperrt) bleiben bewusst deutlicher (volle Signalfarbe, 2 px, etwa 4,5:1). Regel: `border:1px solid var(--line);border-color:color-mix(in srgb,var(--pos-bg,var(--card)),var(--text) 15%)`.

**Ergebnis:** In `appStyles` sinken die festen Farbangaben von 80 auf 43, alle sind erlaubte Ausnahmen.

**Messung (Kopie, hell und dunkel):**
- 194 Messansichten: Unterschiede nur bei den Kästchen der Ereignis-Auswahl (hell Gelb `#fff7df`→`#fef3c7`, Rot `#ffeded`→`#fef2f2`; dunkel Rot `#450a0a`→`#451a1a`). Sonst nur die bekannte Zufallsreihenfolge der Spielerliste.
- Chips, Knöpfe, Verlauf und gesperrter Spieler kommen in den Messansichten nicht vor. Deshalb habe ich sie zusätzlich auf einer Musterfläche mit den echten Klassen und als Kader-Kachel mit Sperre aufgenommen.
- Bild: `bilder/C7-1_farben.png`.
- Umbau-Skript: `mockup/C7/C7-1_farben_tokens.py`.

### Auswahlfeld Zusage/Absage: „g“ abgeschnitten (13.12.2026, ✅ auf DEV geprüft laut Deiner Rückmeldung „Passt“)

- Befund (iPhone, Training → Rückmeldungen): Beim „g“ in „Zusage“ und „Absage“ ist die Unterlänge unten abgeschnitten.
- Ursache: Das Auswahlfeld (`select.trainingStatusSelect`, auch `.trainingTeamMoveSelect`) hat `line-height:1`. Die Textzeile ist damit genau 16 px hoch, und Safari schneidet alles ab, was darunter hinausragt, also die Unterlänge. Chrome zeichnet sie trotzdem, deshalb fiel es in den Messungen nicht auf (WebKit steht hier nicht zur Verfügung).
- Schrift kleiner machen ist keine Lösung: Unter 16 px vergrößert iOS die Seite beim Antippen eines Feldes (Regel `--field-fs`, „nie kleiner – sonst iOS-Zoom“).
- Änderung: `line-height:1` → `var(--lh-ui)` (1,2). Die Zeile wird 19,2 px hoch und passt weiter in das 36 px hohe Feld. Größe und Lage des Feldes bleiben gleich.
- Messung (194 Ansichten, hell und dunkel): Unterschied nur in der Zeilenhöhe der Auswahlfelder, keine Änderung an Größe oder Position.
- Umbau-Skript: `mockup/Auswahlfeld_Unterlaenge_umbau.py`.

### Positions-Chips: Schrift auf dunkler Positionsfarbe (13.12.2026, ✅ auf DEV geprüft laut Deiner Rückmeldung „Passt“)

- Befund (Nebenbefund aus C7-1): In der Spielerliste (hell) liegt die Positionsfarbe aus den Daten als Fläche unter dem Chip. Die Schrift ist immer dunkel (`--text`). Auf dunklen Farben ist sie schlecht lesbar, z. B. auf `#6b7280`, der Standardfarbe beim Wiederherstellen: Kontrast 3,4:1, auf Dunkelblau `#1e3a8a` nur 1,6:1. Verlangt sind 4,5:1 (§1 Barrierefreiheit).
- Regel: Die Schrift nimmt die Farbe mit dem besseren Kontrast, `--text` oder `--header-fg`. Beide sind gleich gut bei einer relativen Leuchtdichte der Fläche von etwa 0,205. Darunter wird die Schrift hell. Beispiele: `#6b7280` hell 4,6:1, `#15803d` hell 4,8:1, `#b91c1c` hell 6,2:1, `#1e3a8a` hell 9,9:1. Die Vorschlagsfarben (alle sehr hell) und `#9ca3af` (dunkel 6,4:1) bleiben dunkel beschriftet.
- Umsetzung: Eine kleine Funktion `isDarkPositionColor()` setzt beim Zeichnen der Liste die Klasse `isOnDark`. CSS: `html[data-theme="light"] .playerListPosition.isOnDark{color:var(--header-fg)}`. Im Dunkelmodus ändert sich nichts, dort haben die Chips eine neutrale Fläche.
- Messung: 194 Ansichten hell und dunkel ohne Unterschied (in den Messansichten gibt es keine dunklen Positionsfarben). Zusätzlich in der Spielerliste mit dunklen Positionsfarben geprüft: hell Klasse gesetzt und Schrift hell, dunkel unverändert.
- Bild: `bilder/Positionsfarbe_Schrift.png`.
- Umbau-Skript: `mockup/Positionsfarbe_Schrift_umbau.py`.
