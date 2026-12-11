# Abgleich: Icon-Entscheidungen (11.12.2026) ↔ Design System ↔ App

> **Status: 🟡 Analyse, nichts geändert.** Quelle: Dein Dokument „KADAssist – Zusammenfassung der Icon-Entscheidungen“ (Stand 11.12.2026), verglichen mit `DESIGN_SYSTEM.md` (§3 Komponenten, §7 Icons) und dem heutigen Code in `index.html` auf `develop`.

## 1 · Kurzfassung

- **Das passt schon:** Positionen, Füße, Avatar, Foto, Ort, Suche, Sortierung, Notizen, Menü ⋮, Häkchen, Anwesenheit, Nominierung `apparel`, Person und Einstellungen. Der Code nutzt genau die Symbole aus Deinem Dokument.
- **Die größte Lücke:** Das Design System regelt in §7 nur, *wie* Icons aussehen (Größe, Farbe, nur Material Symbols). Es sagt nicht, *welches* Symbol wofür steht. Dein Dokument ist genau diese fehlende Liste. Mein Vorschlag: Sie kommt als **Icon-Katalog** in §7.
- **Zwei Widersprüche** zu bereits umgesetzten Entscheidungen müssen geklärt werden: der Zurück-Pfeil und der Vorwärts-Pfeil (Abschnitt 2).
- **Drei Kandidaten sind durch das Design System schon entschieden:** `close`, `add` und `check`. Sie können bestätigt werden.
- **Fünf neue Punkte**, die Dein Dokument nicht abdeckt, sind mir in der App aufgefallen (Abschnitt 4).

## 2 · Widersprüche (Entscheidung nötig)

| # | Dein Dokument | Design System / App heute | Einschätzung |
|---|---|---|---|
| W1 | Zurück: **`arrow_back_ios`** (statt `arrow_back_ios_new`) | `arrow_back` in 17 Zurück-Knöpfen, auf DEV geprüft (E-07) | `arrow_back_ios` ist in Material Symbols leicht nach links versetzt gezeichnet. Genau deshalb gibt es `arrow_back_ios_new`. In einem runden 40px-Knopf sieht man das. **Vorschlag:** Ich zeige Dir alle drei nebeneinander im echten Knopf, in Hell und Dunkel. Danach entscheidest Du. |
| W2 | Vorwärts-Chevron: **`arrow_forward_ios`** | `chevron_right` in 26 Karten, entschieden in E-09 und auf DEV geprüft | Wenn Zurück ein „iOS-Pfeil“ wird, passt `arrow_forward_ios` als Paar. Bleibt es bei `arrow_back`, passt `chevron_right`. **Vorschlag:** zusammen mit W1 in einem Bild entscheiden. |

## 3 · Kandidaten aus Deinem Abschnitt 2

| Kandidat | Stand im Design System / in der App | Vorschlag |
|---|---|---|
| Foto-Dialog schließen `close` | E-08: jeder Dialog hat oben rechts ✕ = `close` | **bestätigen** (ist schon Regel) |
| Hinzufügen `add` | E-07: Icon-Button „filled“ mit `add` | **bestätigen** als globale Regel |
| Zusätzliche Bestätigung `check` | Häkchen in Auswahl (E-18) | **bestätigen** für „ausgewählt/erledigt“; `check_circle` bleibt für Anwesenheit/Erfolg |
| Spieler löschen `delete` | App nutzt `delete` (Foto, Spieler, Termine) | **bestätigen**: ein Symbol für „löschen“ überall |
| Spieler bearbeiten `edit_square` | App nutzt überall `edit` (Profil, Mannschaft, Spieler) | **offen:** `edit` (Stift) ist leichter und schon überall. Ich würde bei `edit` bleiben. |
| Diagnose zurücksetzen `restart_alt` | App: `refresh` | **offen**, unwichtig (nur Superadmin) |
| Stern gefüllt `star` / ungefüllt offen | Die Icon-Schrift wird heute **nur ungefüllt** geladen (`FILL 0`). Ein gefüllter Stern geht damit gar nicht. | **Vorschlag:** gefüllt = `star` mit FILL 1, leer = `star` mit FILL 0 (gleiches Symbol, Zustand über Füllung). Dafür muss die Schrift mit der Füllung geladen werden (kleine Änderung, eigener Schritt). |

## 4 · Neue Punkte aus der App (nicht in Deinem Dokument)

| # | Befund | Vorschlag |
|---|---|---|
| N1 | Spieltag hat **zwei Symbole**: `emoji_events` (Navigation, Spielart) und `trophy` (Spielerkarte, Startseite „Nächster Termin“). | Eins festlegen, vermutlich `emoji_events`, weil es in der Navigation steht. |
| N2 | `groups` steht für **Mittelfeld** und für den Bereich **Spieler/Kader** in der Navigation. | Bewusst so lassen oder für Mittelfeld ein anderes Symbol wählen. Ich würde es lassen; die Position steht immer mit Text daneben. |
| N3 | Kaderempfehlung `recommend`, Trainerverwaltung `manage_accounts`, Export `download`, Import `upload` sind entschieden, werden aber **nirgends genutzt**. | Mit E-25 sinnvoll: „Backup erstellen“ bekommt `download`, „Backup prüfen“ bzw. Wiederherstellen `upload`. „Mitglieder und Rollen“ bekommt `manage_accounts`. Wo `recommend` hin soll (Überschrift Kaderempfehlung?), bitte festlegen. |
| N4 | Torwart-Kreis in der Teamaufstellung: Farbe als fester Wert `#2563eb` und Größe 28/26px, nicht aus den Tokens. Dein Dokument sagt „blauer Kreis, kein TW-Text“. Das stimmt inhaltlich. | Farbe auf das Akzent-Token umstellen (sieht gleich aus, passt dann auch im Dunkelmodus). Größe auf eine Stufe der Skala. |
| N5 | Fuß-Symbole sind 26px groß. Die Skala in §7 kennt nur 24/20/18. | Auf 24px angleichen. |

## 5 · Vorschlag für das Design System

1. **§7 Icons** bekommt einen **Icon-Katalog** (Tabelle Bedeutung → Symbol), aufgebaut aus Deinem Abschnitt 1. Die Einträge aus Abschnitt 3 kommen dazu, wenn Du sie bestätigst. Regel dazu: *Ein Symbol hat eine Bedeutung. Ein neues Symbol braucht einen Eintrag im Katalog.*
2. **§7** bekommt außerdem: *Zustand über Füllung, nicht über ein anderes Symbol* (Stern, aktive Navigation), und die Ladeeinstellung der Schrift.
3. **Torwart-Regel** (blauer Kreis mit `front_hand`, kein „TW“, keine Sonderfarbe) wird als Komponente „Torwart-Kennzeichen“ in §3 aufgenommen.
4. W1/W2 werden mit Bildern entschieden und dann als **E-27 (Icons)** in `ENTSCHEIDUNGEN.md` eingetragen.

## 6 · W1/W2 im Bild (11.12.2026)

Bilder: `bilder/E-27_pfeile_vergleich_hell.png` und `bilder/E-27_pfeile_vergleich_dunkel.png` (echtes App-CSS, 390px, Trainings-Kopf, Zoom auf den Zurück-Knopf mit roter Mittellinie, Spielerliste).

| Variante | Zurück | Vorwärts in Karten | Befund |
|---|---|---|---|
| **A** heute | `arrow_back` | `chevron_right` | Zurück mittig. Vorwärts-Pfeil klein und zart. |
| **B** Dokument | `arrow_back_ios` | `arrow_forward_ios` | Zurück **sichtbar nach links verschoben**, nicht mittig im Knopf. |
| **C** Alternative | `arrow_back_ios_new` | `arrow_forward_ios` | Zurück mittig. Beide Pfeile sind Spitzen und wirken als Paar. Vorwärts-Pfeil etwas kräftiger als heute. |

**Vorschlag:** C. Es hat den Stil aus Deinem Dokument (Spitze statt Pfeil mit Strich), aber ohne die Verschiebung von B.

**Entschieden (11.12.2026, laut Deiner Rückmeldung):** Stil B mit `arrow_back_ios_new` für Zurück und `arrow_forward_ios` für Vorwärts. Damit ist der Eintrag „Zurück-Navigation `arrow_back_ios`“ aus Deinem Dokument durch `arrow_back_ios_new` ersetzt. Eingetragen als E-27, umgesetzt in DEV.
