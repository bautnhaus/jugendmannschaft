# E22 Benachrichtigungen – PROD-Release-Plan

- **Stand:** 17.12.2026
- **Status:** Entwurf. **Nichts ausgeführt.** Jeder Schritt braucht eine eigene Freigabe des Product Owners.
- **PROD-Projekt:** `qdugtpzgefpswnnqbusd`. DEV: `pzazqvvoruqnqhcorbwx`.
- **Grundlage:** `docs/E22_BENACHRICHTIGUNGEN_SPEZIFIKATION.md`, `docs/E22_TECHNISCHES_KONZEPT.md`, `docs/e22/E22_P7_PRUEFLISTE.md`, `docs/SUPABASE_CHANGE_CONTROL.md` Abschnitt 7. Aufbau wie `E24_PAKET_1_PROD_RELEASE_PREPARATION_2026-12-13.md`.

## 1. Umfang

| Teil | Inhalt | Wirkung für Nutzer |
|---|---|---|
| Datenbank P1 | Tabelle `user_notifications`, Leserechte (RLS), RPCs für Zähler und Gelesen, zentrale Funktion `e22_private.notify` | keine |
| Datenbank P2–P4b | Trigger für Ereignisse 1–10, 12, 14–16 (Training, Spieltag, Kader, Sperre, Vormerkung, Ereignisse, Spieler, Mitglieder, Rollen, Wechsel) | ab jetzt entstehen Meldungen (noch unsichtbar bis zum App-Teil) |
| Datenbank P5 | Löschfunktion (30/90 Tage, Rollenverlust), sofortiges Löschen bei Rollenverlust, Protokoll | keine sichtbare |
| Datenbank P5b | Supabase-Erweiterung `pg_cron` einschalten, täglicher Löschlauf 02:17 UTC | keine sichtbare |
| Datenbank Verein anlegen (außerhalb E22, seit 18.12.) | `admin_create_club` erlaubt Verein zunächst ohne Vereinsadmin | keine, bis die App live ist |
| App | `index.html`: Glocke mit Zähler, Seite „Benachrichtigungen“, Rücksprung, Variante A (andere Mannschaft), Spieltag löschen ohne Kader-Meldung; dazu E-33-Symbol `undo` im Sperrausgleich und E-07 Hover nur mit Maus; außerhalb E22: Korrektur Superadmin-Einladung/Verwaltungsseiten (`6841ed4`) und Formular „Neuen Verein anlegen“ mit „Neu einladen“ (`c3c4a27`) | Glocke und Liste sichtbar; neuer Verein mit eingeladenem Vereinsadmin möglich |

**Reihenfolge:** erst die Datenbank, dann am selben Tag die App. Die App ohne Datenbank würde beim Zählen Fehler erzeugen. Die Datenbank ohne App ist unschädlich: Meldungen entstehen und werden sichtbar, sobald die App live ist.

## 2. DEV-Nachweise

| Paket | DEV-Nachweis | Ledger DEV |
|---|---|---|
| P1 | DB-MIG-2026-E22-P1 | `20261216051105` |
| P2 | DB-MIG-2026-E22-P2 | `20261216055739` |
| P3 | DB-MIG-2026-E22-P3 | `20261216150454` |
| P4 | DB-MIG-2026-E22-P4 | `20261216164913` |
| P4b | DB-MIG-2026-E22-P4B | `20261216203655` |
| P5 | DB-MIG-2026-E22-P5 | `20261216171234` |
| P5b | DB-MIG-2026-E22-P5B, erster Lauf 17.12.2026 erfolgreich | `20261216171606` |
| Verein anlegen | DB-MIG-2026-CLUB-CREATE-NO-ADMIN, Praxistest 18.12.2026 bestanden (Testverein angelegt, Einladung angenommen) | `20261218175121` |
| App | Commits `b7ca300`, `b4a07d9`, `69b7ad0`, `34111e1`, `f1b246e`, `6841ed4`, `c3c4a27` (+ Design-System `55c2bdd`) | – |

Praxistest auf dem iPhone in DEV: `docs/e22/E22_P7_PRUEFLISTE.md`. Bestanden: AK-01–03, 05–09, 11–14, 17–23 und der erste Löschlauf. **Stand 18.12.2026:** AK-15 bestanden, AK-04 nicht nachstellbar (akzeptiert). **Noch offen:** AK-10 und AK-16 mit Testdaten; beide dürfen nachlaufen (Erinnerungen für 18.01. und 17.03.2027 sind angelegt).

## 3. Quellen für PROD (Schritt R0)

Für jedes Paket entsteht eine PROD-Datei als Kopie der in DEV ausgeführten Datei. Nur die Kopfzeilen ändern sich (Ziel PROD); der Rumpf bleibt identisch und wird per Vergleich belegt (md5 des Rumpfs DEV = PROD).

| Reihenfolge | DEV-Datei | PROD-Datei (neu) |
|---|---|---|
| 1 | `20261213160000_e22_p1_notifications_foundation_dev.sql` | `…_e22_p1_notifications_foundation_prod.sql` |
| 2 | `20261216100000_e22_p2_training_matchday_triggers_dev.sql` | `…_e22_p2_training_matchday_triggers_prod.sql` |
| 3 | `20261216120000_e22_p3_squad_suspension_reminder_events_dev.sql` | `…_e22_p3_…_prod.sql` |
| 4 | `20261216140000_e22_p4_players_members_roles_transfers_dev.sql` | `…_e22_p4_…_prod.sql` |
| 5 | `20261216180000_e22_p4b_role_notifications_per_change_dev.sql` | `…_e22_p4b_…_prod.sql` |
| 6 | `20261216160000_e22_p5_notifications_retention_dev.sql` | `…_e22_p5_…_prod.sql` |
| 7 | `20261216161000_e22_p5b_notifications_purge_schedule_dev.sql` | `…_e22_p5b_…_prod.sql` |
| 8 | `20261218120000_club_create_without_admin_dev.sql` (außerhalb E22) | `…_club_create_without_admin_prod.sql` |

Dazu je eine Rollback-Datei für PROD.

**Erstellt am 18.12.2026 (R0):** Rumpf je Datei byte-gleich mit DEV (md5 Rumpf PROD = DEV), nur der Kopf nennt PROD. Noch nichts ausgeführt.

| Paket | PROD-Migration (`supabase/migrations/`) | md5 Datei | Rollback (`supabase/rollback/`) | md5 Datei |
|---|---|---|---|---|
| P1 | `20261218200000_e22_p1_notifications_foundation_prod.sql` | `557ad43d7b1bbbb6059d4fa5218465f1` | `…200000_…_prod_rollback.sql` | `6df67a0324728744d312ccce28a3f580` |
| P2 | `20261218200100_e22_p2_training_matchday_triggers_prod.sql` | `05574e0c16b3f72f88faf39de0c62c59` | `…200100_…_prod_rollback.sql` | `94be8130e432cba5e7283b70f582a0e5` |
| P3 | `20261218200200_e22_p3_squad_suspension_reminder_events_prod.sql` | `3918d15c4f991da27f97792cf93760f1` | `…200200_…_prod_rollback.sql` | `d82518c9861aa9147a9f68a12b6da137` |
| P4 | `20261218200300_e22_p4_players_members_roles_transfers_prod.sql` | `64c72d8ee51d089c0ab50db3160b24ee` | `…200300_…_prod_rollback.sql` | `94a96476be8aeecbcf502d06a308d1d6` |
| P4b | `20261218200400_e22_p4b_role_notifications_per_change_prod.sql` | `3cc3487066770766c5be3b182b7927cd` | `…200400_…_prod_rollback.sql` | `f941da66ef86384fe6c6c530c4b47f62` |
| P5 | `20261218200500_e22_p5_notifications_retention_prod.sql` | `d3b50e643eab63717e7540554d618ea8` | `…200500_…_prod_rollback.sql` | `01d76da04b94cd951c8f96ebca377307` |
| P5b | `20261218200600_e22_p5b_notifications_purge_schedule_prod.sql` | `841b66b93b7a11938ced736313df523d` | `…200600_…_prod_rollback.sql` | `0435813a9c8130cf220afa226e6cd7fb` |
| 8 | `20261218200700_club_create_without_admin_prod.sql` | `3e7f9618809008448aa30932c45d3704` | `…200700_…_prod_rollback.sql` | `ce93b91b27d65c4c8bb25ef55bbb51b6` | Die Pakete laufen einzeln in der DEV-Reihenfolge, damit PROD genau so entsteht wie DEV (P2 ersetzt `notify` aus P1, P4b ersetzt zwei Funktionen aus P4).

## 4. Schritt R1 – PROD-Vorprüfung (nur lesend)

Zweck: bestätigen, dass PROD dieselben Voraussetzungen hat wie DEV. Nur Systemkatalog und Anzahlen, keine Personendaten. Dieselbe Abfrage läuft zum Vergleich auch in DEV (eigene Freigabe).

Geprüft wird:
- E22-Objekte fehlen in PROD (Schema `e22_private`, Tabelle `user_notifications`, RPCs).
- Alle Basistabellen aus den Preflights sind da: `teams`, `clubs`, `team_members`, `team_member_roles`, `club_members`, `club_member_roles`, `profiles`, `players`, `trainings`, `training_series`, `attendance`, `matchdays`, `matchday_players`, `training_suspensions`, `matchday_nomination_reminders`, `training_behavior_events`, `player_team_transfers`.
- **Spalten** dieser Tabellen gleich wie DEV (Prüfsumme über Spaltenname und Typ je Tabelle). Die Trigger lesen z. B. `trainings.series_id`, `matchdays.status`, Snapshot-Spalten bei Sperren, Vormerkungen und Ereignissen.
- Bestehende Trigger auf diesen Tabellen gleich wie DEV (Namen).
- Fremdschlüssel `matchday_players` → `matchdays` mit `on delete cascade` (wichtig für die App-Korrektur beim Spieltag-Löschen).
- `public.e24_transfer_in_progress()` vorhanden (Wechsel bleiben stumm, R6).
- `pg_cron` in PROD verfügbar (`pg_available_extensions`), aber noch nicht eingeschaltet.
- Letzte Ledger-Version in PROD.
- `public.admin_create_club` in PROD gleich der DEV-Fassung **vor** der Änderung (md5 der Funktionsdefinition gegen den Rumpf der Rückweg-Datei); sonst Haltepunkt, weil Paket 8 die Funktion ersetzt.

Das vollständige SQL lege ich vor der Ausführung zur Freigabe vor. Abweichungen sind ein Haltepunkt: erst bewerten, dann weiter.

**Ergebnis 18.12.2026 (DB-READ-2026-12-18-03 PROD / -04 DEV): bestanden.** E22 fehlt in PROD; Spalten aller 19 Tabellen gleich DEV; Trigger gleich DEV ohne `e22_*`; Kaskade beim Spieltag vorhanden; `pg_cron` verfügbar und aus; letzte Ledger-Version PROD `20261215191802`. `admin_create_club` in PROD inhaltlich gleich der alten DEV-Fassung, nur anders geschrieben – kein Hindernis für Paket 8 (Rückweg stellt die Logik wieder her, nicht den genauen Wortlaut).

## 5. Schritt R2 – Sicherung

Wie bei E24: vor R3 ein frisches Backup der PROD-Mannschaften über die App-Sicherung („Daten & Sicherung“ → „Backup erstellen“). E22 ändert keine bestehenden Daten; die Sicherung ist reine Vorsicht.

## 6. Schritt R3 – Datenbank P1 bis P5 in PROD

- Jedes Paket einzeln über `apply_migration`, Inhalt = PROD-Datei unverändert, in der Reihenfolge aus Abschnitt 3 (P1, P2, P3, P4, P4b, P5), danach Paket 8 (Verein anlegen ohne Vereinsadmin).
- Jede Datei prüft sich selbst (Preflight); bei Abweichung wird nichts übernommen.
- Nach jedem Paket eine kurze lesende Nachkontrolle (Objekte und Trigger vorhanden, Ledger-Eintrag). Vorschlag: eine Freigabe für die Kette P1–P5 mit Halt bei der ersten Abweichung; auf Wunsch auch je Paket einzeln.
- Dokumentation je Paket: `DB_MIGRATION_LOG.md` (DB-MIG-2026-E22-Px-PROD) und `DB_CHANGELOG.md`.

## 7. Schritt R4 – Löschlauf in PROD (P5b, eigene Freigabe)

- Schaltet die Erweiterung `pg_cron` in PROD ein und legt den Zeitplan `e22-purge-notifications` an (täglich 02:17 UTC).
- Eigene Freigabe, weil eine Erweiterung eingeschaltet wird.
- Nachkontrolle: Zeitplan aktiv; am Folgetag erster Lauf in `cron.job_run_details` und `e22_private.purge_runs` (lesend, mit Freigabe).
- Rückfallebene, falls `pg_cron` in PROD nicht verfügbar ist: Löschfunktion zunächst manuell aufrufen, D07 entsprechend beschreiben (Konzept §7).

## 8. Schritt R5 – App in PROD veröffentlichen

- Unmittelbar davor: `main..develop` prüfen. Erwartete App-Änderungen an `index.html` (Stand 17.12.2026): `55c2bdd` (Design-System, E-33 `undo`), `b7ca300`, `b4a07d9`, `69b7ad0`, `34111e1`, `f1b246e`, `6841ed4` (Korrektur 18.12., siehe unten), `c3c4a27` (Formular „Neuen Verein anlegen“, braucht Paket 8). Alle übrigen Commits seitdem sind Dokumentation. Kommt ein weiterer App-Commit dazu, wird er vorher bewertet.
- Design-System-Chat vorab informieren, weil `55c2bdd` und die E-07-Änderung mitgehen.
- Ablauf „Deploy PROD“ (`workflow_dispatch`) auf dem geprüften `develop`-Stand; `main` wird per Fast-Forward nachgestellt.
- **Mitgenommene Korrektur `6841ed4` (18.12.2026, kein Teil von E22, Fehler auch in PROD):** (1) Superadmin geht im Mannschaftskontext zurück bis zur Vereinsliste – die App vergaß dabei den Verein, „Mitglied einladen“ meldete „Mannschafts-/Vereinskontext unvollständig“. (2) Seit E24 Paket 4c (15.12.) lief „Verwaltung → Mitglieder und Rollen / Kadergröße / Positionen“ auf einen Skriptfehler (Verweis auf entfernte Karte `backupDiagnosticCard`). Beides in DEV vom Product Owner geprüft („Passt“, 18.12.2026). In R6 zusätzlich prüfen: Einladung als Superadmin auf diesem Weg und Öffnen von Kadergröße/Positionen.
- Rückweg vorher festhalten: „Rollback PROD“ mit Vorgabe `68d3463` (heutiger Stand von `main`).

## 9. Schritt R6 – Sichtprüfung in PROD (iPhone)

1. Glocke ist im Kopfbereich auf allen Seiten sichtbar, Liste öffnet sich (leer oder mit ersten Meldungen).
2. Eine Aktion mit Konto A, die Meldung bei Konto B prüfen (z. B. Training absagen und wieder planen, Kader ändern).
3. Antippen öffnet das Ziel, „Zurück“ führt zur Liste; „Alle als gelesen“ setzt den Zähler auf 0.
4. Hell und dunkel, kein grauer Kreis nach dem Antippen.

**Testumgebung in PROD (vereinbart 17.12.2026):** eine Testmannschaft „Test (nicht nutzen)“ im bestehenden PROD-Verein, angelegt vom Product Owner in der App (Vereinsadmin). Zwei neue Test-Konten werden in diese Mannschaft eingeladen (Ein-Mannschaft-Regel), dazu einige Testspieler. Meldungen gehen nur an Mitglieder der Mannschaft, in der etwas passiert; echte Trainer bekommen nichts. Lese-Regeln geprüft (DB-READ-2026-12-17-01): Andere Mannschaften sehen nur Vereinsadmins bzw. Superadmins im gewählten Verein. Hinweis: Die Testmannschaft erscheint für Vereinsadmins in der Vereinsübersicht und als mögliches Ziel beim Mannschaftswechsel; der Name muss das klar machen. Die Testmannschaft bleibt für spätere Releases bestehen.

Ein zweiter Testverein ist derzeit nicht möglich: Ein Superadmin kann einen neuen Verein nur mit einem bestehenden Konto ohne Vereinszugehörigkeit als Vereinsadmin anlegen (siehe Abschnitt 11, offener Punkt).

**Änderung 18.12.2026:** Der Product Owner möchte keine Testmannschaft im Produktivverein, sondern einen eigenen Testverein daneben, damit der Produktivverein ungestört bleibt. **Gelöst** mit Paket 8 und `c3c4a27` (in DEV bestanden am 18.12.2026). Ablauf in PROD: nach R5 legt der Product Owner als Superadmin den Testverein mit „Neu einladen“ an (Name klar als Test erkennbar), der Vereinsadmin legt eine Testmannschaft an und lädt zwei Test-Konten ein, dazu einige Testspieler. Erst danach R6. Der Testverein bleibt für spätere Releases bestehen. Zusätzlich in R6 prüfen: Verein anlegen mit „Neu einladen“ hat geklappt.

## 10. Rückweg

In umgekehrter Reihenfolge, jeweils nur nach Freigabe:
1. App: „Rollback PROD“ auf `68d3463` (früherer App-Stand; `main`, `develop` und Datenbank bleiben unverändert).
2. P5b: Zeitplan entfernen, `pg_cron` nur ausschalten, wenn kein anderer Zeitplan existiert.
3. P5, P4b, P4, P3, P2: Trigger und Funktionen entfernen (Meldungen bleiben erhalten).
4. P1: Tabelle und Funktionen entfernen (**löscht alle Meldungen**).

Für die meisten Probleme reicht Schritt 1 oder das Entfernen einzelner Trigger; P1 zurückzubauen ist nur der letzte Ausweg.

## 11. Nach dem Release

- ~~E-33 und E22-Doku auf „in PROD“ setzen (`ENTSCHEIDUNGEN.md`, Spezifikation §11, Konzept §10).~~ – erledigt am 19.12.2026.
- Erinnerungen für die Löschfristen (18.01.2027 und 17.03.2027) prüfen dann auch PROD (mit eigener Freigabe).
- Offene Punkte: AK-10, AK-16 (Testdaten), Verbesserungen für später (Meldung beim Löschen eines Spieltags; D07-Ergänzung).
- ~~Offener Punkt außerhalb E22: Neuen Verein mit neuem Vereinsadmin per Einladung anlegen~~ – gelöst am 18.12.2026 (Paket 8, `c3c4a27`), geht mit diesem Release nach PROD.

## 12. Freigaben

| Schritt | Freigabe |
|---|---|
| Plan | offen |
| R0 PROD-Dateien erstellen und pushen | erstellt 18.12.2026, Push nach Freigabe |
| R1 PROD-Vorprüfung (lesend, DEV-Vergleich) | bestanden 18.12.2026 |
| R2 Sicherung erstellt | erledigt 18.12.2026 (Product Owner: „Backup ist erstellt“) |
| R3 P1–P5 und Paket 8 in PROD | ausgeführt 18.12.2026, ohne Abweichung (DB-MIG-2026-E22-R3-PROD) |
| R4 P5b `pg_cron` in PROD | ausgeführt 18.12.2026; PROD-Funktionen und -Trigger identisch mit DEV (DB-READ-2026-12-18-05) |
| R5 Deploy PROD | erledigt 18.12.2026 21:41 (Lauf „Deploy PROD“ #33, grün, Stand `b01b40e`; `main` = `develop` = `b01b40e`; Glocke in PROD sichtbar). Hinweis im Lauf nur zur Node-Version der Actions, ohne Wirkung. Rückweg: „Rollback PROD“ auf `68d3463` |
| Nachtrag-Deploy „Mannschaft anlegen“ | erledigt 18.12.2026 (Lauf „Deploy PROD“, grün; `main` = `develop` = `e0db215`). App-Commit `2c8bd71`: Plus-Knopf neben „Mannschaften im Verein“ für Vereinsadmin und Superadmin; vorher war das Anlegen von Mannschaften in der App für niemanden erreichbar. Keine Datenbankänderung; PROD-Funktionen inhaltlich gleich DEV (DB-READ-2026-12-18-07 bis -09). In DEV vom Product Owner geprüft („Ja funktioniert“). |
| Testverein in PROD anlegen (nach R5, „Neu einladen“), Testmannschaft und zwei Test-Konten | Testverein angelegt, Einladung angenommen; Testmannschaft vom Vereinsadmin angelegt (18.12.2026). Zwei Test-Konten und Testspieler angelegt (19.12.2026). Erledigt |
| R6 Sichtprüfung | **bestanden 19.12.2026** (Product Owner: „Alles ok, R6 bestanden“). Geprüft in PROD auf dem iPhone: Glocke auf allen Seiten, Meldung von Konto A kommt bei Konto B an (Training absagen/planen, Kader), Antippen öffnet das Ziel und „Zurück“ führt zur Liste, „Alle als gelesen“ setzt den Zähler auf 0, hell und dunkel ohne hängenden grauen Kreis, keine Meldungen im Produktivverein; dazu Superadmin-Einladung nach Rückweg zur Vereinsliste (`6841ed4`) und Öffnen von Kadergröße/Positionen. Der erste nächtliche Löschlauf in PROD lief erfolgreich (DB-READ-2026-12-19-01). **E22 ist damit in PROD abgeschlossen.** |
