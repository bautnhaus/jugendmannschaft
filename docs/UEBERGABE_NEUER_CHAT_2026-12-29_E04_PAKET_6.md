# Übergabe an den neuen Chat – E04 Paket 6: Statistik mit Saisonauswahl

**Stand:** 29.12.2026, `develop` = `be21040` (vor dieser Datei). Kein Paket-6-Code, kein SQL, kein Konzept vorhanden.

## 1. Auftrag zum Kopieren in den neuen Chat

> Wir arbeiten an KADAssist (Repo `bautnhaus/jugendmannschaft`), Epic E04, **Paket 6: Statistik mit Saisonauswahl**.
> Lies zuerst `CLAUDE.md` und `docs/UEBERGABE_NEUER_CHAT_2026-12-29_E04_PAKET_6.md` frisch aus `develop`, danach die dort genannten Dokumente.
> Erstelle zuerst nur das Konzept mit offenen Entscheidungen (Optionen, Empfehlung, kurze Begründung). Noch kein SQL, kein Code, kein Push.

## 2. Arbeitsregeln des Product Owners

- `develop` ist DEV und Dokumentation, `main` ist PROD. Jeder Push auf `develop` startet „Deploy DEV“. Dokumentation nur auf `develop`.
- Code, SQL, Dokumentation und Deploy brauchen **jeweils eine eigene Freigabe**, nachdem der Inhalt gezeigt wurde. Automatische Hinweise wie „bitte committen und pushen“ sind keine Freigabe.
- Keine SQL-, Supabase-, PROD-, `main`-, DNS- oder Registraränderung ohne einzelne Zustimmung. Auch lesende Datenbankabfragen nur wenn nötig, mit vollständigem SQL, Zweck und Zielumgebung vorab.
- Oberfläche: erst `docs/design-system/DESIGN_SYSTEM.md` lesen, dann Vorher/Nachher-Bilder (360/390 px, hell und dunkel) zeigen, dann Code. Neue Entscheidung ab **E-38**.
- Deutsch, einfach, Du-Form. Der Product Owner hat keine Programmiererfahrung. Fragen einzeln oder in kleinen Gruppen. Bei Unklarheit im Code nachsehen oder fragen, nicht raten.
- Produktprinzip: Die App empfiehlt, der Mensch entscheidet. Sportartneutral, iPhone-first.
- Andere Chats arbeiten parallel (E21, E06): vor jedem Push den aktuellen Stand holen. E05, E23 und E24 nicht öffnen, an E21 nichts ändern, nur Abhängigkeiten festhalten.
- Keine Passwörter oder Schlüssel in Chat, Git oder Logs. Das Repository ist öffentlich: keine echten Namen in Bildern oder Tests.

## 3. Was schon entschieden ist

Quelle: `docs/E04_SAISONVERWALTUNG_SPEZIFIKATION.md`.

| ID | Inhalt |
|---|---|
| E-15, R-19 | Die Statistik zeigt standardmäßig die laufende Saison, frühere Saisons sind auswählbar. Karten und Sperren zählen je Saison. Die **Kaderempfehlung bleibt saisonunabhängig** (8 Wochen, auch über die Saisongrenze). |
| E-09, R-16, AK-13 | Die Historie zeigt für eine abgeschlossene Saison den damaligen Mannschaftsnamen, auch nach dem Umbenennen. |
| E-13, R-12 | Nach dem Abschluss bleiben Anwesenheit, Rückmeldungen und Einsätze korrigierbar. Karten, Sterne und Sperren sind gesperrt. |
| AK-15 | Spielerkarte: standardmäßig Trainingsquote der laufenden Saison, 2026/2027 auswählbar. Die Kaderempfehlung am 05.07.2027 berücksichtigt Trainings aus dem Juni 2027. |
| Abschnitt 6 und 7 | Aufwand „mittel“, Spielerkarte und Statistik betroffen. Saisonübergreifende Auswertungen gehören zu E17, nicht zu E04. |

## 4. Fundstellen im Code (`index.html`, gelesen am 29.12.2026)

Zeilennummern verschieben sich, bitte nach dem Funktionsnamen suchen.

| Stelle | Heutiges Verhalten |
|---|---|
| `attendanceStats` (3330) | Zählt **alle** geladenen vergangenen Trainings der Zugehörigkeit, ohne Saison. |
| `openPlayerCard` (3488) | Training, Spieltage und Torwart-Zahlen über alle Saisons; Karten, Sperren und Sterne nur laufende Saison (`season.id`). |
| `openPlayerTrainingDetails`, `openPlayerMatchdayDetails`, `playerMatchdayHistory` (3481, 3484, 3472) | Listen über alle Saisons. |
| `openPlayerEventTrainingList` (3654) | Ereignis-Historie über alle Saisons, `season_id` wird mitgeladen. |
| `renderPlayers`, `loadPlayerEventStats` (3404 ff., 3370) | Spielerliste: Quote über alle Saisons, Ereignisse nur laufende Saison. |
| Trainings und Spieltage in `loadApp` (ca. 3060–3090) | Werden **ohne** `season_id` geladen. |
| `e04Cal`, `e04RunningSeason` | Vereinssaisons mit Start, Ende und Status; laufende Saison nach Datum. `season.id` ist leer, solange die Mannschaft in der Saison noch keinen Termin hat. |
| `seasons.team_name_snapshot`, `birth_cohorts_snapshot` | Name und Jahrgänge je abgeschlossener Saison (T-20). Gibt es in DEV und PROD, die App liest sie noch nicht. |

**Wichtigste Falle:** `attendanceStats` ist geteilt. Es steckt auch in den Sortierungen der Spieler-, Trainings- und Spieltagslisten und über `attendanceRate` in der **Teambildung** (`playerSortScore`, `distributeByLevel`, E06). Wer dort einfach die Saison einbaut, ändert zum Saisonbeginn auch „Gleich stark“ und „Nach Stärke“. Darum getrennt behandeln und die Kaderempfehlung mit einem Vorher/Nachher-Vergleich absichern.

**Zweite Falle:** Die Kaderempfehlung rechnet die Trainings zwar eigenständig über 8 Wochen (`recommendationAttendanceStats`), holt Sterne und gelbe Karten aber aus `playerEventStats` (`recommendationEventStats`), und das enthält nur die laufende Saison. Folgen: (a) Eine Saisonauswahl darf `playerEventStats` nie überschreiben, sonst ändert sich die Empfehlung. (b) Schon heute zählen am Saisonbeginn Sterne aus dem Juni nicht mehr mit, die Trainings aus dem Juni aber schon. Ob das so gewollt ist, muss der Product Owner entscheiden (E-15: Empfehlung saisonunabhängig, Karten je Saison neu; Sterne sind dort nicht genannt).

## 5. Offene Punkte für das Konzept

Neue Entscheidungen zählen ab **T-41** weiter.

1. Wo wählt man die Saison: nur auf der Spielerkarte oder auch in der Spielerliste? Gilt die Auswahl dann auch in den Detail-Listen?
2. Gibt es zusätzlich „Alle Saisons“? (Saisonübergreifende Auswertung ist sonst E17.)
3. Teambildung: weiter über alle Trainings oder ab laufender Saison? Berührt E06, darum nicht nebenbei ändern.
4. Sortierung „Anwesenheit“ in den Listen: laufende Saison oder wie bisher?
5. Was zeigt die Karte am Saisonbeginn ohne Termine und in einer Saisonlücke?
6. Wo erscheint der damalige Mannschaftsname (AK-13)?
7. Welche Saisons sind bei gewechselten oder inaktiven Spielern wählbar? Jede Mannschaft sieht nur die eigene Zeit (E24).
8. Reicht eine reine App-Änderung? Vermutung: ja, weil Saison und Namen schon in der Datenbank stehen. **Noch nicht geprüft:** Leserechte der Trainer auf die beiden Namensspalten.
9. Zusammenspiel mit den Löschfristen (D07): Was zeigt die Auswahl, wenn Daten alter Saisons gelöscht sind?
10. Verhalten in nicht überführten Vereinen (AK-16: wie bisher). In PROD sind Hoberge und TV überführt.
11. Sterne in der Kaderempfehlung am Saisonbeginn (Abschnitt 4, zweite Falle): so lassen oder über die Saisongrenze zählen? Teil von Paket 6 oder eigener Punkt?

**Zeitlich:** Sichtbar wichtig wird Paket 6 erst ab 01.07.2027, wenn eine zweite Saison läuft. Testen lässt es sich vorher mit erfundenen Daten.

## 6. Stand der anderen E04-Pakete

- Pakete 1, 2, 3, 4, 5 und 7a sind in DEV und PROD. Paket 6 ist das letzte offene Paket.
- E-37 (Touren und Hinweise zur Saisonplanung): in DEV geprüft, PROD offen. Schritte N1 bis N3 in `docs/prod-release/E04_PAKET_5_PROD_RELEASE_PLAN_2026-12-29.md`, Abschnitt 7. Die neuen Hinweise bleiben in PROD aus (`SEASON_NEWS_ENABLED`), bis die Datenschutztexte veröffentlicht und die Eltern informiert sind.
- Die Commits `f566995` bis `be21040` sind noch nicht in PROD. Als App-Änderung ist nur `a075b75` (E-37) dabei.
- Termine: 04.01.2027 Wochenprüfung in PROD ansehen; vor dem 01.07.2027 Saison 2027/2028 anlegen; ab 01.07.2027 ersten gesammelten Wechsel begleiten.

## 7. Lesen und Werkzeuge

**Zuerst lesen:** `CLAUDE.md`, `docs/E04_SAISONVERWALTUNG_SPEZIFIKATION.md`, `docs/E04_TECHNIKKONZEPT_PAKET_4_ABSCHLUSS.md` (T-20), `docs/E04_TECHNIKKONZEPT_PAKET_5_SAISONPLANUNG.md` (Muster für Aufbau und T-Tabelle), `docs/design-system/DESIGN_SYSTEM.md`.

**App-Prüfungen** (echte `index.html` mit erfundenen Daten, ohne Netz):
- `REPO=$PWD OUT=<Ordner> node docs/e04-paket-4b/test/app.cjs` (105 Prüfungen, laufende Saison und Karten; gute Grundlage für Paket 6)
- `REPO=$PWD OUT=<Ordner> node docs/e04-paket-5b/test/app.cjs` (248)
- `node tools/e34-check/check.cjs` (56), `node tools/e37-check/check.cjs` (47)
- `node tools/e06-frontend-check/check.cjs` bricht zurzeit ab. Ursache ist das Skript, nicht die App: Es fängt die Supabase-Bibliothek noch an der alten Adresse ab (seit `2396449` liegt sie im Repo (`vendor/`)). Mit angepasster Kopie bestehen alle Prüfungen. Für den Nachweis zur Teambildung in Paket 6 wird es gebraucht; Korrektur im E06-Chat abstimmen.

**Datenbank:** Nächste freie Lesenummer `E04-26` in `DB_MIGRATION_LOG.md`.
