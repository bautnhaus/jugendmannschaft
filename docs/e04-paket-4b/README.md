# E04 Paket 4b – App: Saison abschließen und laufende Saison nach Datum

- **Status (26.12.2026):** Bilder und Bedienweg vom Product Owner freigegeben (`docs/design-system/bilder/E04_P4b_*`). Umsetzung in `index.html` lokal geprüft und in DEV (Commit `67aae19`). **DEV-Praxistest bestanden am 26.12.2026** (Testverein IR, DB-DATA-2026-E04-4B-DEV). **In PROD seit 26.12.2026** (Deploy PROD Lauf 52014406220, `main` = `b8ac9eb`), Sichtprüfung bestanden.
- **Voraussetzung:** Datenbank aus Paket 4a. In PROD darf 4b erst nach 4a live gehen.
- **Wirkung:** nur in überführten Vereinen; alle anderen bleiben wie bisher.

## Entscheidungen

- Der Abschluss startet über den Hinweis im Bereich „Saisons“ und zusätzlich in „Saison bearbeiten“.
- Die Karten-Übersicht zeigt ab dem ersten Tag der neuen Saison nur die neue Saison, auch wenn die alte noch nicht abgeschlossen ist.

## Umsetzung

| Stelle | Änderung |
|---|---|
| Bereich „Saisons“ | Hinweis „Die Saison … ist beendet.“ mit Knopf; Badge „beendet“ |
| Dialog „Saison abschließen“ | Vorschau je Mannschaft, Folgen, Häkchen, Ergebnis; Zustände „geändert seit Vorschau“ (EA412), „zu früh“, abgelehnt, „Keine Antwort erhalten“ |
| Abgeschlossene Saison | Text nennt, was gesperrt ist und was weiter nachgetragen werden kann |
| Laufende Saison (`e04RunningSeason`) | Kopf, Startseite, Mannschaftsübersicht, Mannschaftsinfo, Karten-Übersicht und Spielerkarte richten sich nach dem Datum |
| Vor dem ersten Termin der neuen Saison | Die Mannschaft hat noch keine eigene Saisonzeile: Name aus der Vereinssaison, Karten bei null; die Zeile wird später nachgeladen (`e04EnsureSeasonId`). Schlägt das fehl, wird keine Kaderempfehlung gespeichert. |

Nur vorhandene Bausteine (E-05, E-12, E-14, E-15, E-18, E-20, E-22), kein neues `E-xx`.

## Prüfung

`REPO=<Repo> OUT=<Ordner> node docs/e04-paket-4b/test/app.cjs`: 105 Prüfungen bestanden, 360/390px, Hell und Dunkel, erfundene Daten, kein Netz. Bilder: `umsetzung/` (Datumsfelder im Test-Browser im US-Format; „SV <b>Muster</b>“ ist Absicht und zeigt, dass eingegebener Text nicht als Code ausgeführt wird).

Die 19 Prüfungen aus Paket 2b liefern vorher und nachher dasselbe Ergebnis (Stub dafür an die selbst ausgelieferte Supabase-Bibliothek angepasst, nur lokal).
