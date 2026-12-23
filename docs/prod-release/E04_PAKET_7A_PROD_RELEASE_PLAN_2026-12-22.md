# E04 Paket 7a – PROD-Release-Plan (Wiederherstellung in überführten Vereinen)

- **Stand:** 22.12.2026
- **Status:** **Abgeschlossen 22.12.2026: P0–P4 erledigt, Paket 7a vollständig in PROD** (Edge Function Version 6, SUPA-2026-035; App über Deploy PROD Lauf 51166052621, `main` = `d284709`). Ohne Wirkung für Nutzer bis zur ersten Überführung.
- **PROD-Projekt:** `qdugtpzgefpswnnqbusd`. DEV: `pzazqvvoruqnqhcorbwx`.
- **Grundlage:** `docs/E04_TECHNIKKONZEPT_PAKET_3_UEBERFUEHRUNG.md` (Abschnitt 2, T-13), `docs/e04-paket-7a/README.md`.
- **Warum jetzt:** T-13 – 7a muss in PROD sein, bevor dort der erste Verein überführt wird (Paket 3).

## 1. Umfang

| Teil | Inhalt | Wirkung für Nutzer |
|---|---|---|
| Edge Function | `ap-br02-restore-preview`: neuer Schritt `e04_season_filter` (R-22) mit Datei `restore-e04-season-filter.js`; Stand Commit `4099a60` (11 Dateien, wie DEV Version 28) | **keine**, solange in PROD kein Verein überführt ist (Filter greift nur bei überführten Vereinen) |
| App | zwei Hinweise in der Wiederherstellungs-Vorschau („… Termine werden nicht übernommen“, „Saisons bleiben, wie sie sind“), Commit `4099a60` (`index.html`, `src/backup/restore-review-model.js`) | **keine**, die Hinweise erscheinen nur, wenn die Vorschau den Filter angewendet meldet |
| Datenbank | – | keine SQL-Änderung |

Reihenfolge unkritisch: Die alte App ignoriert das neue Feld, die neue App zeigt ohne das Feld nichts an. Empfohlen: zuerst Edge Function, dann App.

## 2. DEV-Nachweise

| Nachweis | Ergebnis |
|---|---|
| Automatische Tests | Vorschau 199/199 (davon 5 neu), Apply 28/28, `deno check` ok; CI „AP-BR02 Preview Handler Check“ grün nach `4099a60` |
| Vorschaubilder App | 360 und 390 px, Hell und Dunkel, ohne Fehler und Überlauf (`docs/e04-paket-7a/vorschau/E04_7a_mockup.cjs`) |
| DEV-Bereitstellung | SUPA-2026-034: Version 28, alle 11 Dateien byte-gleich mit `4099a60` |
| DEV-Praxistest | **bestanden 22.12.2026** mit Testverein IR (DB-DATA-2026-E04-7A-DEV): Teil A Normalfall, Teil B „Termine werden nicht übernommen“ |

## 3. Ausgangslage PROD (nur gelesen, 22.12.2026)

- Edge Function `ap-br02-restore-preview` (ID `4514374d-a95a-4f01-a955-038088c463d6`): **Version 5**, ACTIVE, `verify_jwt=true`, ezbr_sha256 `d4500df3579dd263c73b1fd9b147be004363e98b12a988992c9da5a0e69e377e`; alle 10 Dateien byte-gleich mit Commit `444c4ba` (= Inhalt Version 4, SUPA-2026-028). **Version 5 ist nicht dokumentiert** (wie DEV 26/27, ohne inhaltliche Änderung).
- `main` = `3d0d27c`. `main..develop` enthält genau einen App-Commit (`4099a60`, E04 7a). Alle übrigen Commits betreffen Dokumentation (E04, E21 L7). Änderungen außerhalb von `docs/` und den Protokollen: nur die Dateien aus Abschnitt 1 plus Testdatei und CI-Schritt.

## 4. Ablauf

| Schritt | Inhalt | Wer | Stand |
|---|---|---|---|
| P0 | DEV fertig: alle Nachweise aus Abschnitt 2 | – | **erledigt 22.12.2026** |
| P1 | Lesend: PROD-Edge-Function zurücklesen (Abschnitt 3) | Claude | **erledigt 22.12.2026** |
| P2 | Edge Function in PROD einspielen (`deploy_edge_function`, 11 Dateien aus `4099a60`, `verify_jwt=true`), zurücklesen und byte-genau vergleichen; Eintrag SUPA-2026-035 | Claude | **erledigt 22.12.2026**: direkt vorher unverändert (Version 5 = `444c4ba`); danach Version 6, ACTIVE, `verify_jwt=true`, alle 11 Dateien byte-gleich mit `4099a60` (SUPA-2026-035) |
| P3 | `main..develop` unmittelbar vorher erneut prüfen (nur freigegebene App-Commits), dann „Deploy PROD“ (`workflow_dispatch`) auf dem geprüften `develop`-Stand; `main` per Fast-Forward nachgestellt. Rückweg „Rollback PROD“ auf `3d0d27c` festhalten | Claude | **erledigt 22.12.2026**: direkt vorher geprüft, einziger App-Commit `4099a60`; mit dem `develop`-Stand kamen auch Dokumente aus E21 L7 sowie deren PROD-Migrationsdatei und Rückweg (`20261222100000_e21_l7_accounts_prod*.sql`) auf `main` – nur abgelegt, nicht ausgeführt. Lauf 51166052621 erfolgreich, `main` = `d284709`. Rückweg: „Rollback PROD“ auf `3d0d27c`. Freigabe Product Owner: „Ja“ |
| P4 | Sichtprüfung in PROD: Wiederherstellungs-Vorschau einer Mannschaft öffnen (nicht ausführen); sie sieht aus **wie bisher** (keine neuen Hinweise) | Product Owner | **bestanden 22.12.2026**: Wiederherstellungs-Vorschau in PROD sieht aus wie bisher (keine neuen Hinweise) |

Keine PROD-Sicherung nötig: keine Datenänderung, kein SQL. Die Sicherung vor der ersten Überführung (T-15) bleibt davon unberührt.

## 5. Rückwege

- **Edge Function:** die 10 Dateien aus Commit `444c4ba` erneut bereitstellen (Stand Version 5); separat freizugeben.
- **App:** „Rollback PROD“ auf `3d0d27c`.
- Beide unabhängig voneinander möglich (siehe Abschnitt 1).

## 6. Risiken

- Zwischen der Prüfung in P3 und dem Start kommt auf `develop` ein weiterer App-Commit aus einem anderen Chat dazu. Deshalb unmittelbar davor erneut prüfen; ein neuer App-Commit wird vorher bewertet.
- Undokumentierte Versionen der Edge Function (DEV 26/27, PROD 5) deuten auf Bereitstellungen aus einem anderen Chat hin. Vor P2 wird erneut zurückgelesen; weicht der Inhalt von `444c4ba` ab, wird abgebrochen und nachgefragt.
