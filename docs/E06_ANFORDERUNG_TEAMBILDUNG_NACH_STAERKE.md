# E06 – Anforderung: Teambildung „Gleich stark“ oder „Nach Stärke“

- **Epic:** E06 Mannschaftsbildung und Spielformen (Anforderung innerhalb von E06, keine eigene Epic-ID)
- **Status:** fachlich geklärt (19.12.2026). Userflow/Wireframe, UI, Umsetzung und Tests stehen aus.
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
1. Userflow/Wireframe des erweiterten Dialogs und des Hinweises (nach `docs/design-system/`).
2. High-Fidelity-UI, Freigabe.
3. Datenbankänderung für T-08 vorlegen (vollständiges SQL, Zweck, Zielumgebung DEV) und nach Freigabe ausführen.
4. Umsetzung in DEV, DEV-Praxistest auf dem iPhone, danach PROD-Release-Plan.
