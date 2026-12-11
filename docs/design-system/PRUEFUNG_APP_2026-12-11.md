# Prüfung der ganzen App gegen das Design System (11.12.2026)

> **Status: 🟡 Analyse, nichts geändert.** Stand `develop` nach E-29.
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
| A9 | Suchfelder (Spieler, Training, Spieltag) | 40px hoch | Feldhöhen 44 oder 36 (`--field-h`, `--field-h-sm`) | auf 44 (gleich hoch wie der Sortier-Knopf daneben) oder 36, Entscheidung mit Bild |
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

## C · Aufräumen im Code (unsichtbar)

- 622 feste Farbwerte und 463 `!important` stehen noch im CSS, meist in alten Regeln, die von neueren überdeckt werden.
- 304 Regeln für `html:not([data-theme…])` und 25 Blöcke `prefers-color-scheme`. Seit E-01 ist `data-theme` immer gesetzt, diese Regeln greifen nie.
- 162 Inline-Styles (meist Abstände), 7 Stellen setzen Farben oder Abstände per JavaScript.
- 42 einzelne `<style>`-Blöcke.

Vorschlag: in Etappen je Bereich aufräumen, jeweils mit Vorher/Nachher-Messung, dass sich nichts Sichtbares ändert.

## D · Geprüft und in Ordnung

- Gelb/Rot der Karten-Symbole bei Ereignissen: erlaubte Ausnahme (§1).
- Icon-Knöpfe 40px, Segment-Tabs 38px, Status-Auswahl 36px, Knöpfe md 40px: entsprechen der Skala.
- Alle Icon-Knöpfe haben eine Beschriftung für Screenreader.
