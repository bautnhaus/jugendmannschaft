# E04 Paket 3a und 3b – PROD-Release-Plan (Saisonverwaltung im Verein)

- **Stand:** 24.12.2026
- **Status:** **Abgeschlossen 24.12.2026: P0–P6 erledigt, Paket 3a und 3b vollständig in PROD** (3a Ledger `20261224213236`, DB-MIG-2026-E04-3A-PROD; App über Deploy PROD Lauf 51671136750, `main` = `132fad3`). Noch kein Verein überführt; 3c folgt mit eigenem Plan.
- **PROD-Projekt:** `qdugtpzgefpswnnqbusd`. DEV: `pzazqvvoruqnqhcorbwx`.
- **Grundlage:** `docs/E04_TECHNIKKONZEPT_PAKET_3_UEBERFUEHRUNG.md` (Abschnitte 3 bis 8, T-13 bis T-17), `docs/e04-paket-3a/README.md`.
- **Nicht Teil dieses Plans:** 3c, die erste echte Überführung eines Vereins in PROD. Sie bekommt einen eigenen Plan mit Sicherung vorher (T-15).

## 1. Umfang

| Teil | Inhalt | Wirkung für Nutzer |
|---|---|---|
| Datenbank 3a | Protokolltabelle `e04_club_migration_log`; Funktionen zum Anlegen, Ändern und Löschen von Vereinssaisons, Hinweise, Vorschau und Überführung; Löschschutz-Trigger; Rücknahme ohne Ausführungsrecht für Nutzer; Fehlercodes EA407–EA414 | **keine**, solange die App den Bereich nicht zeigt |
| App 3b | Bereich „Saisons“ im Vereinsbereich mit Assistent „Saisons einrichten“, Anlegen, Bearbeiten und Löschen (Commit `ff018ef`) | **sichtbar** für Vereinsadmins und Superadmins im Vereinskontext (Entscheidung E1 = B) |
| Edge Functions | – | keine |

Reihenfolge: zuerst 3a, dann 3b. Ohne 3a blendet die App den Bereich aus.

## 2. DEV-Nachweise

| Nachweis | Ergebnis |
|---|---|
| Isolierte Tests 3a | lokal PostgreSQL 16 in beiden Varianten von `is_team_member` (49 Prüfungen); CI PostgreSQL 17.6 grün (Lauf 51353979258) |
| DEV-Datenbank 3a | DB-MIG-2026-E04-3A, Ledger `20261223153513`; Nachkontrolle bestanden |
| App 3b | Vorschaubilder freigegeben (`docs/design-system/bilder/E04_P3b_*`); Ablauf lokal gegen die Test-Datenbank durchgespielt (Hell und Dunkel, ohne Fehler) |
| DEV-Praxistest | **bestanden 24.12.2026** mit TuS Hoberge (DB-DATA-2026-E04-3B-DEV, DB-READ-2026-12-24-E04-15) |

## 3. Entscheidung vor dem Start

**E1 – Wer sieht den Bereich in PROD bis zur ersten echten Überführung (3c)?**
Mit 3b sieht jeder Vereinsadmin in PROD „Saisons einrichten“ und könnte seinen Verein selbst überführen, bevor wir 3c mit Sicherung gemacht haben.
- A: In PROD zunächst nur für Superadmins sichtbar (Schalter in `index.html`), nach 3c für alle geöffnet.
- B: Gleich für alle Vereinsadmins sichtbar.

**Entschieden 24.12.2026: B** (Product Owner). Bedingung: P1 zählt die Vereinsadmins in PROD. Gibt es außer dem Product Owner weitere, wird vor P5 angehalten und E1 neu vorgelegt.

## 4. Ablauf

| Schritt | Inhalt | Wer | Stand |
|---|---|---|---|
| P0 | DEV fertig: alle Nachweise aus Abschnitt 2; Entscheidung E1 = B | – | **erledigt 24.12.2026** |
| P1 | Lesend in PROD: 1a/2a vorhanden, 3a nicht vorhanden, E05-Spalten 11, überführte Vereine 0, Zählstände (Vereinssaisons, Saisons, Trainings, Spieltage), Anzahl Vereine und Vereinsadmins (Bedingung zu E1), letzter Ledger-Eintrag. SQL wie „Schritt 1“ in `docs/e04-paket-3a/README.md`, ergänzt um Vereine, Vereinsadmins und Ledger | Claude | **erledigt 24.12.2026** (DB-READ-2026-12-24-E04-16): alles wie erwartet; Vereinssaisons 0, Saisons 1, Trainings 29, Spieltage 8; Vereine 2 mit je 1 Vereinsadmin, beide der Product Owner (Bedingung E1 erfüllt); letzter Ledger `20261224191254` |
| P1b | PROD-Dateien anlegen: `supabase/migrations/<Zeit>_e04_paket_3a_club_season_admin_prod.sql` und Rückweg; Inhalt = DEV-Datei (in der CI bereits in der PROD-Variante geprüft) | Claude | **erledigt 24.12.2026**: `supabase/migrations/20261224220000_e04_paket_3a_club_season_admin_prod.sql` (md5 `45276240f80e5835a26f55103e0fd720`) und `supabase/rollback/20261224220000_e04_paket_3a_club_season_admin_prod_rollback.sql` (md5 `903f7a5820807d5dcc7eca870bad82c3`); Rumpf ab Zeile 3 = DEV-Dateien (`cdabc9b9bd387276ba5975a1987dd3e6` bzw. `db55288fefa2bda97a7d1436ee851d28`); vollständiger Testablauf lokal mit diesen Dateien in der PROD-Variante bestanden (PostgreSQL 16) |
| P2 | Sicherung von PROD | Product Owner | **erledigt 24.12.2026** (Sicherung durch den Product Owner) |
| P3 | 3a in PROD einspielen (`apply_migration`, Name `e04_paket_3a_club_season_admin_prod`) | Claude | **erledigt 24.12.2026**: `success`, Ledger `20261224213236` |
| P4 | Lesende Nachkontrolle wie in DEV: 13 Funktionen, Trigger, Protokoll leer, Rechte (`authenticated` ja, `anon` nein), interne Funktionen gesperrt, Zählstände wie P1, 0 überführte Vereine | Claude | **erledigt 24.12.2026**: alles wie erwartet (DB-MIG-2026-E04-3A-PROD) |
| P5 | `main..develop` unmittelbar vorher erneut prüfen (nur freigegebene App-Commits), dann „Deploy PROD“ (`workflow_dispatch`); `main` per Fast-Forward nachgestellt. Rückweg „Rollback PROD“ auf den dann aktuellen `main` festhalten | Claude | **erledigt 24.12.2026**: direkt vorher geprüft, App-Commits nur `ff018ef` (E04 3b) und `2396449` (E21 B1, laut `docs/e21-rechtstexte/b1-lokale-ressourcen/ANFORDERUNG.md` Abschnitt 8 gemeinsam mit E04 Paket 3 vorgesehen). Erster Versuch im Schritt „Deploy to GitHub Pages“ gescheitert (Artefakt nicht gefunden; `main` war bereits auf `132fad3` nachgezogen); `develop` unverändert geprüft, Lauf 51671136750 neu gestartet, Versuch 2 erfolgreich. Rückweg: „Rollback PROD“ auf `2b9a0a0` |
| P6 | Sichtprüfung in PROD: Bereich „Saisons“ im Verein mit „Saisons noch nicht eingerichtet“; **nicht** auf „Saisons einrichten“ tippen. Trainings und Spieltage sehen aus wie bisher | Product Owner | **bestanden 24.12.2026**: Anmeldung und Symbole wie gewohnt; Bereich „Saisons“ mit „noch nicht eingerichtet“; Training und Spieltag wie bisher |

Stand 24.12.2026: `main` = `2b9a0a0`. `main..develop` enthält zwei App-Commits: `ff018ef` (E04 3b) und `2396449` (E21 B1, Symbolschrift und Supabase-Bibliothek selbst ausliefern, aus einem anderen Chat).

## 5. Rückwege

- **3a:** PROD-Rückweg-Datei aus P1b (nicht ausführen ohne Freigabe). Sie verweigert, sobald ein Verein mit Protokoll überführt ist, und entfernt nur die Objekte aus 3a. 1a und 2a bleiben.
- **3b:** „Rollback PROD“ auf den in P5 festgehaltenen `main`-Stand.
- Unabhängig voneinander möglich: Ohne 3a bleibt der Bereich verborgen.

## 6. Risiken

- **E21 B1 auf `develop`:** „Deploy PROD“ nimmt den ganzen `develop`-Stand mit, also auch E21 B1. P5 erst, wenn der E21-Chat B1 für PROD freigegeben hat oder selbst ausgeliefert hat. Sonst warten.
- Zwischen P5-Prüfung und Start kommt ein weiterer App-Commit aus einem anderen Chat dazu. Deshalb unmittelbar davor erneut prüfen; ein neuer App-Commit wird vorher bewertet.
- Ein Vereinsadmin überführt in PROD vor 3c. Gegenmaßnahme: Bedingung zu E1 in P1; die Überführung ist „alles oder nichts“ und protokolliert, eine Rücknahme ist mit eigener Freigabe möglich.
- Die Sicherung aus P2 ersetzt nicht die Sicherung direkt vor 3c.
