# E06 – Anforderung: Teambildung „Gleich stark“ oder „Nach Stärke“

- **Epic:** E06 Mannschaftsbildung und Spielformen (Anforderung innerhalb von E06, keine eigene Epic-ID)
- **Status:** fachlich geklärt (19.12.2026). Wireframe freigegeben (19.12.2026). High-Fidelity-UI freigegeben (19.12.2026). Datenbankänderung in DEV ausgeführt (19.12.2026, DB-MIG-2026-E06-TF1). Frontend in DEV umgesetzt (19.12.2026). DEV-Praxistest auf dem iPhone bestanden (19.12.2026, §9). PROD-Release-Plan als Entwurf: `docs/prod-release/E06_TEAMBILDUNG_PROD_RELEASE_PLAN_2026-12-19.md`.
- **Grenzen:** nur Fachspezifikation. Kein Code, keine Datenbankänderung ohne gesonderte Freigabe.

## 1. Ziel
Beim Bilden der Teams kann der Trainer wählen, ob die Teams **gleich stark** eingeteilt werden (wie heute) oder **nach Stärke**, z. B. ein stärkeres und ein schwächeres Team. Anlass: Training in Leistungsgruppen, Turniere mit Teams in unterschiedlich starken Gruppen.

## 2. Heutiger Stand (geprüft im Code, `develop` 19.12.2026)
- Training und Spieltag nutzen denselben Dialog „Wie viele Teams?“ (1–4 Teams) und dieselbe Einteilung `makeBalancedTeams` / `distributeByLevel` in `index.html`.
- Stärke eines Spielers heute: 80 % Level im Spielerprofil (Einsteiger, Fortgeschritten, Stark, Profi; in der App als 1–4 Sterne angezeigt) + 20 % Trainingsbeteiligung (`playerSortScore`). Positive Sterne aus Ereignissen (E05) fließen nicht ein. Spieler ohne Level werden zum Schluss nach Trainingsbeteiligung verteilt.
- Jeder Spieler kommt in das gerade schwächste Team, mit gleichen Teamgrößen (`teamSizes`). Danach kann der Trainer Spieler von Hand verschieben.
- Torwarte werden bei der Einteilung nicht berücksichtigt (`hasGK` ist definiert, aber ungenutzt); der Torwart wird danach je Team ausgewählt.
- Gespeichert wird nur die Teamzuordnung je Spieler (z. B. `training_players`), nicht die Art der Einteilung.

## 3. Entscheidungen (19.12.2026)

| # | Thema | Entscheidung |
|---|---|---|
| T-01 | Wo | Im Training und am Spieltag, im Dialog „Wie viele Teams?“. |
| T-02 | 3–4 Teams | Abgestuft: Team 1 am stärksten, dann absteigend. Teamgrößen wie heute (gleich groß). |
| T-03 | Sichtbarkeit | Teams heißen weiter neutral „Team 1/2/…“ (Team 1 am stärksten). Über den Teams ein kleiner Hinweis „Nach Stärke eingeteilt“. Keine wertenden Namen oder Abzeichen. |
| T-04 | Maßstab | Beide Varianten nutzen dieselbe Stärke-Rechnung wie heute: 80 % Level im Spielerprofil + 20 % Trainingsbeteiligung. Positive Sterne aus Ereignissen (E05) werden nicht berücksichtigt. (Geändert 19.12.2026: zuerst „nur Level“ entschieden, dann auf 80/20 festgelegt.) |
| T-05 | Spieler ohne Level | Werden bei „Nach Stärke“ reihum gleichmäßig auf die Teams verteilt. Hinweis: „X Spieler ohne Level, bitte prüfen“. |
| T-06 | Torwart | Keine Sonderbehandlung (wie heute). „Möglichst ein Torwart je Team“ wird als eigener E06-Punkt für beide Varianten vorgemerkt. |
| T-07 | Vorauswahl | Im Dialog ist immer „Gleich stark“ vorausgewählt. |
| T-08 | Speichern | Die gewählte Variante wird je Training bzw. Spieltag gespeichert, damit der Hinweis dauerhaft und für alle Trainer sichtbar ist. Dafür ist eine kleine Datenbankänderung nötig (gesonderte Freigabe, DEV zuerst, später PROD-Release). |
| T-09 | Unverändert | Manuelles Verschieben einzelner Spieler wie heute; danach keine automatische Neuoptimierung. Produktprinzip: Die App empfiehlt, der Trainer entscheidet. |
| T-10 | Speicherort (19.12.2026) | Eigene kleine Tabelle mit einer Zeile je Training bzw. Spieltag (Weg B). Keine neue Spalte an `trainings`/`matchdays`, weil die Wiederherstellung (AP-BR02) diese Zeilen vollständig vergleicht und sonst abbrechen würde. Die Einteilungsart ist vorerst **nicht** im Backup; nach einer Wiederherstellung sind die Teams da, der Hinweis fehlt (bekannte Lücke, später in AP-BR02 nachziehen). |
| T-11 | 1 Team (19.12.2026) | Die Auswahl bleibt sichtbar. Bei 1 Team erscheint kein Hinweis „Nach Stärke eingeteilt“. |
| T-12 | Spieler ohne Level (19.12.2026) | Level ist beim Anlegen und Bearbeiten Pflicht. Ohne Level gibt es Spieler nur noch aus Altdaten oder einer Wiederherstellung. Die reihum-Verteilung (T-05) bleibt als stille Absicherung; der gelbe Hinweis erscheint nur, wenn der Fall eintritt. |
| T-13 | Teams neu bilden (19.12.2026) | Der Dialog startet wieder mit „Gleich stark“. Die neue Wahl ersetzt die gespeicherte Einteilungsart. |

## 4. Akzeptanzkriterien

| # | Kriterium |
|---|---|
| AK-01 | Im Dialog „Wie viele Teams?“ (Training und Spieltag) gibt es die Auswahl „Gleich stark“ / „Nach Stärke“; „Gleich stark“ ist vorausgewählt. |
| AK-02 | „Gleich stark“ liefert dieselbe Einteilung wie vor der Änderung. |
| AK-03 | Bei „Nach Stärke“ und 2 Teams werden die Spieler nach ihrer Stärke (80 % Level + 20 % Trainingsbeteiligung) sortiert; kein Spieler in Team 2 hat eine höhere Stärke als ein Spieler in Team 1 (Spieler ohne Level ausgenommen). |
| AK-04 | Bei 3 oder 4 Teams gilt AK-03 abgestuft (Team 1 ≥ Team 2 ≥ Team 3 …). |
| AK-05 | Bei gleichem Level kommt der Spieler mit höherer Trainingsbeteiligung in das stärkere Team (Folge der 80/20-Rechnung). Positive Sterne aus Ereignissen ändern die Einteilung nicht. |
| AK-06 | Die Teamgrößen entsprechen der heutigen Aufteilung (Unterschied höchstens 1). |
| AK-07 | Spieler ohne Level sind gleichmäßig auf die Teams verteilt; der Hinweis nennt ihre Anzahl. |
| AK-08 | Über den Teams steht „Nach Stärke eingeteilt“; die Teams heißen „Team 1/2/…“. |
| AK-09 | Nach Schließen und erneutem Öffnen sowie auf einem anderen Gerät ist der Hinweis weiterhin sichtbar. |
| AK-10 | Nach manuellem Verschieben bleibt die Einteilung wie vom Trainer geändert; der Hinweis bleibt. |
| AK-11 | Darstellung nach Design System, hell und dunkel, auf dem iPhone geprüft. |

## 5. Vorgemerkt für E06 (nicht Teil dieser Anforderung)
- „Möglichst ein Torwart je Team“ bei der Teambildung, für „Gleich stark“ und „Nach Stärke“ gemeinsam.

## 6. Nächste Schritte
1. ~~Userflow/Wireframe des erweiterten Dialogs und des Hinweises~~ – freigegeben 19.12.2026.
2. ~~High-Fidelity-UI (§7)~~ – freigegeben 19.12.2026.
3. ~~Datenbankänderung für T-08~~ – in DEV ausgeführt 19.12.2026: Tabelle `team_formation_modes`, DB-MIG-2026-E06-TF1, Ledger `20261219124200`.
4. ~~Umsetzung in DEV~~ – 19.12.2026 (§8). ~~DEV-Praxistest~~ – bestanden 19.12.2026 (§9).
5. PROD-Release nach Plan `docs/prod-release/E06_TEAMBILDUNG_PROD_RELEASE_PLAN_2026-12-19.md`, Release Notes `docs/prod-release/RELEASE_NOTES_E06_TEAMBILDUNG_2026-12-19.md`.

## 7. UI-Festlegung (High-Fidelity, freigegeben 19.12.2026)

Bilder (390px und 360px, hell und dunkel, echte App mit eingesetztem Vorschlag):
- Wireframe (freigegeben): `docs/design-system/bilder/E06_Teambildung_1_dialog_*.png`, `…_2_teams_*.png`
- High-Fidelity: `docs/design-system/bilder/E06_Teambildung_3_hifi_training_*.png`, `…_4_hifi_spieltag_*.png`, `…_5_hifi_360px_*.png`
- Werkzeug: `docs/design-system/mockup/E06_teambildung_mockup.cjs`, `E06_teambildung_hifi.cjs` und die zugehörigen `*_compose.py`

Nur vorhandene Bausteine, keine neue Komponente, kein neues Symbol, keine neue Farbe (kein `E-xx` nötig).

### 7.1 Dialog „Wie viele Teams?“ (Training und Spieltag)
| Element | Festlegung |
|---|---|
| Reihenfolge | Titel · Satz „N Spieler sind für dieses Training/diesen Spieltag ausgewählt.“ · **Feld „Einteilung“** · Teamzahlen (unverändert) · Hinweis zur Empfehlung (unverändert) |
| Beschriftung | „Einteilung“, 14/600 (`--fs-body-s`, `--fw-semibold`), Abstand nach oben `--space-5`, nach unten `--space-2` |
| Umschalter | Segmented Control E-03 (`.trainingSegmented`), zwei gleich breite Hälften (Raster 1fr 1fr), Höhe `--seg-h` (38px), Texte „Gleich stark“ · „Nach Stärke“. Aktiv: `--seg-active-bg`, 600 |
| Erklärsatz | `muted small` direkt darunter (`--space-2`). „Alle Teams sind etwa gleich stark.“ bzw. „Team 1 ist am stärksten, dann absteigend.“ Wechselt sofort mit der Auswahl |
| Vorauswahl | immer „Gleich stark“ (T-07, T-13) |
| Bedienung | Umschalter ändert nur die Auswahl. Erst der Tipp auf eine Teamzahl bildet und speichert die Teams (wie heute) |
| Barrierefreiheit | `role="radiogroup"` mit `aria-labelledby` auf „Einteilung“, Knöpfe `role="radio"` + `aria-checked`. Erklärsatz `aria-live="polite"`. Der Zustand ist zusätzlich an der Schriftstärke erkennbar |

### 7.2 Hinweis über den Teams (Training und Spieltag)
| Element | Festlegung |
|---|---|
| Wann | Nur wenn die gespeicherte Einteilung „Nach Stärke“ ist **und** mehr als 1 Team besteht |
| Ort | Zwischen „Teams neu bilden“ und den Team-Tabs, Abstand oben `--space-5` |
| Aussehen | Hinweis E-12, Ton `neutral` (`.notice.neutral.small`), ohne Symbol |
| Text | „**Nach Stärke eingeteilt.** Team 1 ist am stärksten, dann absteigend.“ |
| Sonderfall | Nur wenn mindestens ein Spieler in den Teams kein Level hat: zweiter Hinweis Ton `warning` darunter. „**1 Spieler ohne Level, bitte prüfen.** Spieler ohne Level werden reihum auf die Teams verteilt.“ bzw. „**N Spieler ohne Level, bitte prüfen.** …“. Zahl aus den aktuellen Spielerprofilen |
| Verschieben | Nach manuellem Verschieben bleiben beide Hinweise (T-09, AK-10) |
| Teamnamen | Unverändert „Team 1/2/…“ (Spieltag mit Anzahl „Team 1 (4)“) |

### 7.3 Prüfliste §10 (Entwurf)
- Nur Tokens: neue Regeln nutzen nur `--space-*`, `--fs-*`, `--fw-*` und die E-03/E-12-Klassen. Keine Hex-Werte, kein `!important`, keine Inline-Größen.
- Hell und dunkel bei 360 und 390px gerendert: kein Umbruch und nichts abgeschnitten im Umschalter (gemessen), 4 Team-Tabs am Spieltag passen bei 360px.
- Antippflächen: Umschalter 38px nach E-03 (festgelegte Segmenthöhe), Teamzahl-Knöpfe ≥ 44px wie heute.
- Dialogtyp „Auswahl“ nach §5: ✕ oben, kein Fuß (unverändert).
- Texte nach §9: Du-Form, keine Technikbegriffe, Singular/Plural beim Hinweis ohne Level.

## 8. Umsetzung in DEV (19.12.2026)

Geändert nur `index.html`:
- **Laden:** Die Einteilungsart wird je Training und Spieltag aus `team_formation_modes` gelesen. Fehlt sie oder gibt es einen Lesefehler, gilt „Gleich stark“; die App lädt trotzdem.
- **Dialog „Wie viele Teams?“:** Feld „Einteilung“ (Segmented Control) nach §7.1, beim Öffnen immer „Gleich stark“.
- **Einteilung:** „Gleich stark“ unverändert (`makeBalancedTeams`). „Nach Stärke“ neu (`makeStrengthTeams`): Spieler ohne Level reihum, danach die übrigen nach Stärke (80 % Level + 20 % Trainingsbeteiligung) ab Team 1; Teamgrößen wie bisher.
- **Speichern:** Erst die Teams, danach die Einteilungsart (Upsert je Training/Spieltag). Klappt nur der zweite Schritt nicht, meldet die App: „Die Teams sind gespeichert, die Einteilungsart aber nicht … Bilde die Teams bitte neu.“
- **Hinweise:** nach §7.2 im Training und am Spieltag. Verschieben von Hand ändert die Einteilungsart nicht.
- Backup, Wiederherstellung und Service Worker unverändert.

Prüfung ohne Datenbank (`node tools/e06-frontend-check/check.cjs`, echte `index.html` mit Stub): 21 von 21 OK, u. a. AK-01 bis AK-08, AK-10, T-11, T-13, Sonderfall ohne Level. AK-09 und AK-11 sowie das Zusammenspiel mit der echten Datenbank prüft der DEV-Praxistest.

## 9. DEV-Praxistest (iPhone, `https://dev.kadassist.de`, 19.12.2026)

**Ergebnis: bestanden** (Product Owner: „alles OK“). Geprüft nach Checkliste mit 14 Schritten:
- Training: Auswahl mit „Gleich stark“ vorausgewählt (AK-01), „Nach Stärke“ mit 2 und 3 Teams abgestuft (AK-03, AK-04), gleich große Teams (AK-06), Hinweis und Teamnamen (AK-08), Verschieben von Hand mit bleibendem Hinweis (AK-10), Hinweis nach Neustart und auf anderem Konto/Gerät (AK-09), „Gleich stark“ ohne Hinweis (AK-02), 1 Team ohne Hinweis (T-11).
- Spieltag: Auswahl, „Nach Stärke“ mit Hinweis, Hinweis nach erneutem Öffnen (AK-01, AK-08, AK-09).
- Darstellung hell und dunkel auf dem iPhone (AK-11).
- AK-05 und AK-07 automatisch geprüft (`tools/e06-frontend-check/check.cjs`), da in DEV ohne Level-lose Spieler bzw. auf dem Handy schwer sichtbar.
