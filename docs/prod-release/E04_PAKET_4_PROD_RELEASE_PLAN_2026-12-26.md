# E04 Paket 4a und 4b – PROD-Release-Plan (Saisonabschluss, laufende Saison nach Datum)

- **Stand:** 26.12.2026
- **Status:** **Abgeschlossen 26.12.2026: P1–P7 erledigt, 4a und 4b vollständig in PROD** (4a Ledger `20261226213914`, DB-MIG-2026-E04-4A-PROD; App über Deploy PROD Lauf 52014406220, `main` = `b8ac9eb`).
- **Frist:** vor dem 01.07.2027. 4a und 4b gehen zusammen nach PROD (T-23), zuerst 4a.
- **PROD-Projekt:** `qdugtpzgefpswnnqbusd`. DEV: `pzazqvvoruqnqhcorbwx`.
- **Grundlage:** `docs/E04_TECHNIKKONZEPT_PAKET_4_ABSCHLUSS.md`, `docs/e04-paket-4a/README.md`, `docs/e04-paket-4b/README.md`.
- **Nicht Teil dieses Plans:** der erste echte Abschluss in PROD (frühestens 01.07.2027, durch den Vereinsadmin in der App).

## 1. Umfang

| Teil | Inhalt | Wirkung für Nutzer |
|---|---|---|
| Datenbank 4a | Vorschau und Abschluss einer Vereinssaison, Abschlussprotokoll, 11 vorhandene Funktionen angepasst, neue Vereine sofort überführt (T-24) | Zunächst nichts Sichtbares für die vorhandenen Vereine. Neue Vereine brauchen zuerst eine Saison, sonst sind keine Termine möglich (EA401) |
| App 4b | Hinweis, Vorschau und Abschluss im Bereich „Saisons“; laufende Saison nach Datum (Commit `67aae19`) | bis zum 30.06.2027 kaum sichtbar; ab dem 01.07.2027 Hinweis zum Abschluss und Wechsel auf die neue Saison |
| Edge Functions | – | keine |

## 2. DEV-Nachweise

| Nachweis | Ergebnis |
|---|---|
| Tests 4a | lokal PostgreSQL 16 in DEV- und PROD-Fassung (80 Prüfungen, E05-Bestandstests 01–11); CI PostgreSQL 17.6 grün (Lauf 51844781337) |
| DEV-Datenbank 4a | DB-MIG-2026-E04-4A, Ledger `20261226091837`; Nachkontrolle bestanden |
| Tests 4b | 105 Prüfungen (360/390px, Hell und Dunkel), Paket-2b-Prüfungen unverändert bestanden |
| DEV-Praxistest | bestanden 26.12.2026 mit Testverein IR (DB-DATA-2026-E04-4B-DEV) |
| Nicht in DEV mit echter Datenbank geprüft | Saisonwechsel am 01.07.2027 (nur lokal mit gestelltem Datum); Abschluss mit verfallenden Sperren und Sperrausgleichen (nur in den Datenbanktests) |

## 3. Ablauf (je Schritt eigene Freigabe)

| Schritt | Inhalt | Wer | Stand |
|---|---|---|---|
| P1 | Lesende Vorprüfung in PROD mit `docs/e04-paket-4a/vorpruefung.sql` (md5 `8374829a887292e396f7c54e8e79638c`). Erwartet: Voraussetzungen `true`, 4a nicht vorhanden, 11 Funktionen geprüft, 0 Abweichungen. Bei Abweichung Abbruch | Claude | **erledigt 26.12.2026** (DB-READ-2026-12-26-E04-21): wie erwartet; Vereine 2, überführt 2, Vereinssaisons 2 (abgeschlossen 0), Mannschaftssaisons 2, offene Sperren 0, offene Sperrausgleiche 0 |
| P2 | PROD-Dateien anlegen (Migration und Rückweg, Inhalt = DEV-Dateien) und Testablauf damit in der PROD-Fassung wiederholen | Claude | **erledigt 26.12.2026**: `supabase/migrations/20261226230000_e04_paket_4a_season_closure_prod.sql` (md5 `84e5c49f9af689b506257441044bfaa7`) und `supabase/rollback/20261226230000_e04_paket_4a_season_closure_prod_rollback.sql` (md5 `00388a0a56076f8c2bf62b6316c06955`); Rumpf ab Zeile 3 = DEV-Dateien; vollständiger Testablauf lokal mit diesen Dateien bestanden (PostgreSQL 16, PROD-Fassung, 80 Prüfungen, E05-Bestandstests) |
| P3 | Sicherung von PROD unmittelbar vor P4 | Product Owner | **erledigt 26.12.2026** |
| P4 | 4a in PROD einspielen (`apply_migration`, Name `e04_paket_4a_season_closure_prod`) | Claude | **erledigt 26.12.2026**: `success`, Ledger `20261226213914` |
| P5 | Lesende Nachkontrolle wie in DEV: 8 neue und 11 angepasste Funktionen, 5 Trigger, Rechte, Protokoll leer, Zahlen wie in P1 | Claude | **erledigt 26.12.2026**: alles wie erwartet |
| P6 | `main..develop` unmittelbar vorher erneut prüfen, dann „Deploy PROD“; Rückweg auf den dann aktuellen `main` festhalten | Claude | **erledigt 26.12.2026**: direkt vorher geprüft, App-Commits nur `67aae19` (E04 4b) und `e0d32df` (E21 Fotos, freigegeben); Lauf 52014406220 erfolgreich, `main` = `b8ac9eb`. Rückweg: „Rollback PROD“ auf `132fad3` |
| P7 | Sichtprüfung in PROD: Mannschaft, Kopfzeile, Spielerkarte, Kaderempfehlung und Bereich „Saisons“ wie gewohnt; kein Hinweis zum Abschluss | Product Owner | **bestanden 26.12.2026** („alle sechs Punkte stimmen“) |

Stand 26.12.2026: `main` = `132fad3`. `main..develop` enthält zwei App-Commits: `67aae19` (E04 4b) und `e0d32df` (E21, Spielerfotos beim Entfernen und Ersetzen sofort löschen, aus einem anderen Chat).

## 4. Entscheidung vor P6

„Deploy PROD“ nimmt immer den ganzen `develop`-Stand mit, also auch `e0d32df`. P6 erst, wenn der Product Owner oder der E21-Chat diese Änderung für PROD freigegeben hat. Laut `docs/e21-loeschfristen/l6a/README.md` ist ihr DEV-Praxistest noch offen. P1 bis P5 hängen davon nicht ab. **Entschieden am 26.12.2026:** Der Product Owner hat im E21-Chat `e0d32df` für PROD zusammen mit E04 Paket 4b freigegeben („Ja“); der DEV-Praxistest ist als bestanden gemeldet. Der Start von „Deploy PROD“ (P6) braucht weiterhin eine eigene Freigabe.

## 5. Rückwege

- **4a:** Rückweg-Datei aus P2, nur mit Freigabe. Sie verweigert, sobald ein Abschluss protokolliert ist.
- **4b:** „Rollback PROD“ auf den in P6 festgehaltenen `main`. Das nähme auch andere Änderungen desselben Deploys zurück.
- Reihenfolge, falls beides zurück muss: zuerst 4b, dann 4a.

## 6. Risiken

- Zwischen P6-Prüfung und Start kommt ein weiterer App-Commit dazu: unmittelbar davor erneut prüfen.
- Abschluss ist endgültig: Vorschau, Häkchen und Sperre bis zum Tag nach Saisonende schützen vor Versehen.
- Fehlt die Saison 2027/2028 am 01.07.2027, sind keine Termine möglich. Die App weist vor Saisonende darauf hin; die Vereinsadmins legen sie rechtzeitig an.
