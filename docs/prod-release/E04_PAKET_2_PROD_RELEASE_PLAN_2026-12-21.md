# E04 Paket 2 – PROD-Release-Plan (Termine nach Datum)

- **Stand:** 21.12.2026
- **Status:** **Abgeschlossen 21.12.2026: R0–R6 erledigt, Paket 2 vollständig in PROD** (2a Ledger `20261221210045`, DB-MIG-2026-E04-2A-PROD; 2b Deploy PROD Lauf 50898656463, `main` = `3d0d27c`). Ohne Wirkung für Nutzer bis zur ersten Überführung (Paket 3).
- **PROD-Projekt:** `qdugtpzgefpswnnqbusd`. DEV: `pzazqvvoruqnqhcorbwx`.
- **Grundlage:** `docs/E04_TECHNIKKONZEPT_PAKET_2_TERMINE_NACH_DATUM.md` (T-06 bis T-12), `docs/e04-paket-2a/README.md`, `docs/e04-paket-2b/README.md`.

## 1. Umfang

| Teil | Inhalt | Wirkung für Nutzer |
|---|---|---|
| Datenbank 2a | Kennzeichen-Tabelle `public.club_season_migration` (leer), Trigger `e04_trainings_season_guard`, `e04_matchdays_season_guard`, `e04_seasons_migrated_guard`, Funktionen `e04_ensure_team_season`, `e04_club_is_migrated`, `e04_club_calendar_data`, `e04_team_season_calendar`, `e04_club_season_calendar`; Anpassung `admin_create_team` und `admin_update_team_details` (Saisonteil entfällt nur in überführten Vereinen) | **keine**, bis Paket 3 den ersten Verein überführt |
| App 2b | Saisonzeile unter dem Datum, Sperre mit Hinweis, Serienmeldung, Saison im Mannschaftsformular nur zur Ansicht, verständliche Fehlertexte; alles nur in überführten Vereinen (Commit `63651cc`) | **keine**, bis Paket 3 den ersten Verein überführt |
| Edge Functions | – | keine |

## 2. DEV-Nachweise

| Nachweis | Ergebnis |
|---|---|
| Isolierte Tests 2a | lokal PostgreSQL 16 in beiden Varianten von `is_team_member` (60 Prüfungen); CI PostgreSQL 17.6 grün (Lauf 50727256686) |
| DEV-Datenbank 2a | DB-MIG-2026-E04-2A, Ledger `20261221045658`; Nachkontrolle bestanden |
| App 2b | `docs/e04-paket-2b/test/app.cjs`: 19 Prüfungen bestanden (360/390px, Hell und Dunkel) |
| DEV-Praxistest | **bestanden 21.12.2026** mit Testverein IR (DB-DATA-2026-E04-2B-DEV, DB-READ-2026-12-21-E04-08 bis -10) |

## 3. Ablauf

| Schritt | Inhalt | Wer | Stand |
|---|---|---|---|
| R0 | DEV fertig: alle Nachweise aus Abschnitt 2 | – | **erledigt 21.12.2026** |
| R1 | Lesend in PROD: 1a vorhanden, 2a nicht vorhanden; Prüfsummen `admin_create_team` = `b213fdd024fbc93cf7f238a6e0559c23`, `admin_update_team_details` = `925cd80c52416d5600d8c68cfb28994c`; deren Texte lesen; Zählstände Saisons, Trainings, Spieltage; letzter Ledger-Eintrag | Claude | **erledigt 21.12.2026** (DB-READ-2026-12-21-E04-11): alles wie erwartet; Saisons 1, Trainings 29, Spieltage 8, Vereinssaisons 0; letzter Ledger `20261221175223` |
| R1b | PROD-Dateien anlegen und pushen: `supabase/migrations/20261221150000_e04_paket_2a_events_by_date_prod.sql` (Rumpf = DEV-Datei; der Preflight kennt die PROD-Prüfsummen bereits) und PROD-Rückweg mit den in R1 gelesenen PROD-Texten (Postflight prüft die PROD-Prüfsummen) | Claude | **Dateien angelegt 21.12.2026**: Migration md5 `e9dd0551ac6178f8e9a4953dad78bad0` (Rumpf ab Zeile 3 = `7ede44cce8c0855f1a60abcc9a587fb4`), Rückweg md5 `a83cdf2e34d1a638d98fbf68dc802dd7`; Prüfung `docs/e04-paket-2a/test/run_prod_files.sh` lokal grün (PostgreSQL 16, 60 Prüfungen plus Ablauf), CI-Variante „prodfiles“ grün (Lauf 50892131226, alle drei Varianten) |
| R2 | Sicherung von PROD | Product Owner | **erledigt 21.12.2026** |
| R3 | 2a in PROD einspielen (`apply_migration`, Name `e04_paket_2a_events_by_date_prod`) | Claude | **erledigt 21.12.2026**: `success`, Ledger `20261221210045` |
| R4 | Lesende Nachkontrolle: 0 überführte Vereine, 3 neue Trigger, 14 E04-Funktionen, Zählstände wie R1, Kalender für `authenticated` ja / `anon` nein, interne Funktion und Kennzeichen setzen für `authenticated` nein | Claude | **erledigt 21.12.2026**: alles wie erwartet (DB-MIG-2026-E04-2A-PROD) |
| R5 | `main..develop` unmittelbar vorher erneut prüfen (nur freigegebene App-Commits), dann „Deploy PROD“ (`workflow_dispatch`) auf dem geprüften `develop`-Stand; `main` wird per Fast-Forward nachgestellt. Rückweg „Rollback PROD“ auf den dann aktuellen `main` festhalten | Claude | **erledigt 21.12.2026**: Deploy PROD Lauf 50898656463 erfolgreich, `main` = `3d0d27c`. Rückweg: „Rollback PROD“ auf `ada86e3`. Direkt vorher geprüft: einziger App-Commit `63651cc`. Mit dem `develop`-Stand kamen auch Dateien aus E21 L6a (in PROD abgeschlossen) und E21 L7 (erst in DEV: Doku, Quellcode der Edge Function `e21-retention-accounts`, Abläufe „E21 L7 CI“ und „E21 Kontolauf“) auf `main`; keine App-Änderung, die Edge Function ist nicht in PROD bereitgestellt, der Kontolauf ist nur von Hand startbar. Freigabe Product Owner: „Gemäß deiner Empfehlung, Deploy PROD jetzt starten“ |
| R6 | Sichtprüfung in PROD: Training und Spieltag anlegen und bearbeiten sowie Mannschaftsformular sehen aus **wie bisher** (keine Saisonzeile, kein gesperrter Knopf) | Product Owner | **bestanden 21.12.2026**: Training, Serie, Bearbeiten, Spieltag und Mannschaftsformular sehen in PROD aus wie bisher |

Stand 21.12.2026 vor R1: `main` = `ada86e3`; `main..develop` enthält genau einen App-Commit (`63651cc`, E04 2b), alle übrigen betreffen Dokumentation, Tests oder Supabase-Dateien.

## 4. Rückwege

- **2a:** PROD-Rückweg-Datei aus R1b (nicht ausführen ohne Freigabe). Sie verweigert, sobald ein Verein überführt ist, entfernt alle Objekte aus 2a und stellt die beiden Funktionen wörtlich im PROD-Text wieder her. Paket 1a bleibt.
- **2b:** „Rollback PROD“ auf den in R5 festgehaltenen `main`-Stand.
- Reihenfolge unkritisch: Die App behandelt jeden Verein als „nicht überführt“, wenn die Kalender-Funktion fehlt.

## 5. Risiken

- Zwischen der Prüfung in R5 und dem Start kommt auf `develop` ein weiterer App-Commit aus einem anderen Chat dazu. Deshalb unmittelbar davor erneut prüfen; ein neuer App-Commit wird vorher bewertet.
- Die Wiederherstellung (Paket 7) muss vor der ersten Überführung eines Vereins in PROD (Paket 3) angepasst sein. Paket 2 allein ist davon nicht betroffen, weil kein Verein überführt ist.
