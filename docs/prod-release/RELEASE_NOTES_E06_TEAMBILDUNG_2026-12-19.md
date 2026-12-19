# KADAssist – Release Notes E06: Teams „Gleich stark“ oder „Nach Stärke“

**Release-Status:** veröffentlicht – in PROD seit 19.12.2026 (Deploy-Commit `0c3dd02`)
**Ziel:** PROD
**Feature:** E06 Mannschaftsbildung – Teambildung „Gleich stark“ oder „Nach Stärke“

## Neu in KADAssist

Beim Bilden der Teams wählst Du jetzt, wie eingeteilt wird – im Training und am Spieltag.

- **Gleich stark** (wie bisher, immer vorausgewählt): Alle Teams sind etwa gleich stark.
- **Nach Stärke** (neu): Team 1 ist am stärksten, dann absteigend. Gut für Leistungsgruppen im Training oder Turniere mit unterschiedlich starken Gruppen.
- Die Stärke wird wie bisher berechnet: Level im Spielerprofil und Trainingsbeteiligung. Sterne aus Ereignissen zählen nicht.
- Die Teams bleiben gleich groß und heißen weiter „Team 1“, „Team 2“ usw.
- Über den Teams steht „Nach Stärke eingeteilt.“ Der Hinweis bleibt nach dem Schließen der App und ist für alle Trainer der Mannschaft sichtbar.
- Spieler kannst Du wie bisher von Hand in ein anderes Team verschieben. Die App ordnet danach nichts neu.

## Hinweise

- Die App empfiehlt, Du entscheidest: Die Einteilung ist ein Vorschlag.
- Torwarte werden bei der Einteilung weiterhin nicht gesondert berücksichtigt.
- Die Einteilungsart ist noch nicht Teil von Backup und Wiederherstellung. Nach einer Wiederherstellung sind die Teams da, der Hinweis „Nach Stärke eingeteilt“ fehlt dann.

## Veröffentlichung

- **Datenbank PROD:** am 19.12.2026 ausgeführt (eine Migration, Ledger `20261219150025`), Nachkontrolle bestanden.
- **Frontend PROD:** Deploy am 19.12.2026 (GitHub „Deploy PROD“ #35, Run `50504669561`, Commit `0c3dd02`).
- **PROD-Sichtprüfung:** 19.12.2026 bestanden (Testverein, iPhone).

## Tour für Trainer

Eine kurze Bildertour in sieben Bildern (Hervorhebung und Sprechblase im Bild, zum Durchwischen) liegt unter `neu/teambildung.html` (in der App-Adresse: kadassist.de/neu/teambildung.html, hell und dunkel). Die App weist auf der Startseite einmalig darauf hin (Design-Entscheidung E-34). Die Bilder erzeugt `docs/prod-release/e06-tour/coach.cjs` aus der echten App mit erfundenen Testspielern (Texte in `steps.json`), die Seite baut `docs/prod-release/e06-tour/build_tour.py`.

Diese Release Notes sind final (Stand 19.12.2026).
