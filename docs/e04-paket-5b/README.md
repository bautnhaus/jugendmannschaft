# E04 Paket 5b – App: Saisonplanung und gesammelter Wechsel

- **Status (27.12.2026):** Bilder vom Product Owner freigegeben (`docs/design-system/bilder/E04_P5b_*`). In `index.html` umgesetzt, in DEV ausgeliefert (Commit `6f49f80`, Deploy DEV Lauf 52121975180). DEV-Praxistest am 29.12.2026 bestanden (DB-DATA-2026-E04-5B-DEV). **In PROD seit 29.12.2026** (Deploy PROD Lauf 52525666240, `main` = `4fd5744`), Sichtprüfung durch den Product Owner bestanden. Der Satz zur Vertraulichkeit (T-40) kam mit Commit `7c1f817` dazu.
- **Voraussetzung:** Datenbank aus Paket 5a. In PROD ging 5b nach 5a und 5c live.
- **Wirkung:** nur in überführten Vereinen.
- **Entscheidungen:** T-36, T-37, T-38 (alle A), siehe Technikkonzept Paket 5.

## Umsetzung

| Stelle | Änderung |
|---|---|
| Bereich „Saisons“ | Knopf „Wechsel für … planen“ für die nächste Saison; ab Saisonbeginn Hinweis „… geplante Wechsel stehen aus“ |
| „Saison bearbeiten“ | Abschnitt „Wechsel planen“ bei laufender und nächster Saison (T-28). Kam nach den Bildern dazu |
| Dialog „Wechsel planen“ (`e04OpenSeasonPlan`) | Planen, umplanen, entfernen; nicht mögliche Wechsel oben mit Grund; Vorschau, Häkchen, Ergebnis; „geändert seit Vorschau“ (EA412, EA423), „Keine Antwort erhalten“ |
| Fotos | Nach der Ausführung über den vorhandenen Dienst `e24-move-player-photo`, bei Fehlern „Fotos erneut übernehmen“ |
| „Spieler“ der Mannschaft (`e04LoadTeamPlan`) | Karte „Geplante Wechsel – vorläufig“, nur lesen. Stand beim Öffnen oder Neuladen der Mannschaft |
| „Saison abschließen“ | Geplante Wechsel je Mannschaft; Hinweis, wenn Planung der abgeschlossenen Saison entfällt |
| „Mannschaft deaktivieren“ | Zeigt aktive Spieler und geplante Wechsel in die Mannschaft. Der Server prüft dasselbe (EA425) |
| Etiketten „beendet“, „abgeschlossen“ | Text sitzt jetzt mittig |

Nur vorhandene Bausteine (E-05, E-12, E-14, E-15, E-18, E-20, E-21, E-22), kein neues `E-xx`.

## Prüfung

`REPO=<Repo> OUT=<Ordner> node docs/e04-paket-5b/test/app.cjs`: 248 Prüfungen bestanden, 360/390px, Hell und Dunkel, erfundene Daten, kein Netz. Die 105 Prüfungen aus Paket 4b bestehen weiter. Der Test ahmt den Server nach; das Zusammenspiel mit der echten Datenbank prüfte der Product Owner im DEV-Praxistest. Texte wie „Tim <b>Muster</b>“ sind Absicht und zeigen, dass eingegebener Text nicht als Code ausgeführt wird.
