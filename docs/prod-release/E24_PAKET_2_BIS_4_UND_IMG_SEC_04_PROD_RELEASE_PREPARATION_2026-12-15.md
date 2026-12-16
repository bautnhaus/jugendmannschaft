# E24 Pakete 2–4 und IMG-SEC-04 – PROD-Release-Vorbereitung (Mannschaftswechsel)

- **Stand:** 15.12.2026
- **Status:** R4–R8 in PROD ausgeführt (15./16.12.2026): Datenbank, Server-Dienste, App (`main` = `68d3463`). Mannschaftswechsel in PROD eingeschaltet. **Release abgeschlossen.** Offen nur: erster echter Wechsel in PROD gemeinsam beobachten.
- **PROD-Projekt:** `qdugtpzgefpswnnqbusd`. DEV: `pzazqvvoruqnqhcorbwx`.
- **Grundlage:** `docs/SUPABASE_CHANGE_CONTROL.md` Abschnitt 7; Ablauf wie `E24_PAKET_1_PROD_RELEASE_PREPARATION_2026-12-13.md`. Entscheidung T-07: Wechsel gehen in PROD erst gemeinsam mit Paket 3 und 4 live.
- **Regel für jeden Schritt:** Vorher zeigen, auf ausdrückliche Freigabe warten, danach zurücklesen und dokumentieren. Auch lesende PROD-Abfragen nur nach Freigabe.

## 1. Umfang

| Teil | Art | DEV-Nachweis | Wirkung für Nutzer |
|---|---|---|---|
| 2a Wechselvorgang | Datenbank | DB-MIG-2026-E24-2A | keine, solange die Oberfläche aus ist |
| 3a Vereinsliste ohne doppelte Personen | Datenbank | DB-MIG-2026-E24-3A | keine (vor dem ersten Wechsel gibt es keine Doppelten) |
| IMG-SEC-04 Spielerfotos für Vereinsadmins im Mannschaftskontext | Datenbank | DB-MIG-2026-IMG-SEC-04 | Vereinsadmins sehen Fotos im gewählten Mannschaftskontext |
| 4b-1 Wiederherstellung nach Wechsel | Datenbank | DB-MIG-2026-E24-4B1 | keine sichtbare |
| 4b-2 Wechselprotokoll und Zeiträume bei der Wiederherstellung | Datenbank | DB-MIG-2026-E24-4B2 | keine sichtbare |
| 3b Foto geht beim Wechsel mit | Edge Function `e24-move-player-photo` (neu) | SUPA-2026-018 | keine, solange die Oberfläche aus ist |
| 4a/4b Vorschau der Wiederherstellung | Edge Function `ap-br02-restore-preview` (PROD Version 1 → Stand DEV Version 24) | SUPA-2026-019, -020, -022 | neue Hinweise in der Vorschau |
| 4a Backup Format 2 | Edge Function `create-backup-package` (PROD Version 1 → Stand DEV Version 9) | SUPA-2026-021, -023 | Backups enthalten Zeiträume und Wechsel |
| App | `index.html`, `src/` (10 App-Commits seit PROD, siehe 4.6) | Deploy DEV, iPhone-Tests | 3c-Oberfläche (noch aus), 4c, Scrollverhalten, kleine UI-Korrekturen |
| Schalter | `TRANSFER_ENABLED` in `index.html` | – | **Wechsel in PROD sichtbar** |

## 2. Grundidee der Reihenfolge

1. Erst alles einspielen, was Nutzer nicht sehen: Datenbank, dann Edge Functions.
2. Dann die neue App mit **ausgeschaltetem** Wechsel. Die App prüft heute schon: in PROD ist `TRANSFER_ENABLED` aus.
3. Erst wenn das läuft und geprüft ist, den Wechsel mit einer kleinen App-Änderung einschalten.

So gibt es zu jedem Zeitpunkt einen geprüften Stand und einen kurzen Rückweg.

## 3. Wichtige Unterschiede DEV ↔ PROD (vor dem Release zu klären)

- Die DEV-Migrationen prüfen vorher, ob bestimmte Funktionen **wortgleich** dem DEV-Stand entsprechen (md5). Weicht PROD ab, bricht die Migration ab und ändert nichts. Das ist gewollt.
- **Bekannt:** `protect_player_active_status` ist in PROD anders als in DEV (ohne Superadmin-Zweig). Hinweis in `docs/e24-paket-2a/README.md`. 2a braucht deshalb eine **eigene PROD-Fassung**.
- **Ungeprüft:** Funktionen und Speicherregeln für IMG-SEC-04 (laut IMG-SEC-Audit mögliche Abweichungen). Funktionen der Wiederherstellung: Laut B4 vom 10.12.2026 waren sie in PROD gleich DEV. Seitdem wurden sie in DEV nur durch 4b-1 und 4b-2 geändert.
- Daraus folgt Schritt R1 (lesend) und Schritt R2 (PROD-Fassungen erstellen).

## 4. Schritte

### R0 – Vorbereitung (ohne PROD-Zugriff)
- `develop` einfrieren: Während des Releases keine weiteren App-Änderungen.
- Alle GitHub-Prüfungen auf dem Stand von `develop` grün.
- Rückweg-Stände festhalten: App `main` = `d221a3e`. Edge Functions in PROD: `create-backup-package` Version 1 (Quelle `3d533cd`), `ap-br02-restore-preview` Version 1 (Quelle `f61d5ae`).

### R1 – PROD-Vorprüfung (nur lesend, eigene Freigabe)
Zweck: feststellen, welche Funktionen in PROD dem DEV-Ausgangsstand entsprechen. Nur Systemkatalog und Anzahlen, keine Personendaten.

```sql
select
 (select max(version) from supabase_migrations.schema_migrations) as last_ledger,              -- erwartet: 20261213144456
 (select json_agg(name order by version) from supabase_migrations.schema_migrations
   where name like 'e24_%' or name like 'img_sec_04%') as e24_ledger,                          -- erwartet: nur e24_paket_1a_..._prod
 to_regclass('public.player_team_transfers') as transfers_table,                               -- erwartet: null
 exists (select 1 from pg_constraint where conname='ptm_paket1_initial_open') as ptm_paket1_rule, -- erwartet: true
 (select count(*) from public.players) as players,
 (select count(*) from public.player_team_memberships) as memberships,                         -- erwartet: = players
 (select count(*) from public.player_team_memberships where start_reason<>'initial' or valid_to is not null) as memberships_not_initial, -- erwartet: 0
 (select json_object_agg(s, case when to_regprocedure(s) is null then null else md5(pg_get_functiondef(to_regprocedure(s))) end)
    from unnest(array[
      'public.protect_player_active_status()',
      'public.e05_assign_player_suspensions(uuid,uuid,uuid)',
      'public.can_manage_club_context(uuid)',
      'public.get_club_players(uuid)',
      'private.can_manage_player_photo(uuid,uuid)',
      'public.has_selected_team_context(uuid)',
      'public.is_team_member(uuid)',
      'public.e24_create_initial_membership()',
      'ap_br02_private.apply_restore_preview_receipt_v1(uuid,uuid,uuid,text,text,text,jsonb)',
      'ap_br02_private.apply_restore_discipline_rows_v1(jsonb,uuid,jsonb,timestamptz)',
      'ap_br02_private.issue_restore_preview_receipt_v2(uuid,uuid,uuid,text,text,text,jsonb,text,integer,integer,jsonb)'
    ]) s) as fn_md5,
 (select count(*) from pg_policies where schemaname='storage' and tablename='objects' and policyname like 'player_photos%'
    and coalesce(qual,'')||coalesce(with_check,'') like '%private.can_manage_player_photo%') as photo_policies, -- erwartet: 4
 (select pg_get_constraintdef(c.oid) from pg_constraint c where c.conrelid=to_regclass('ap_br02_private.restore_receipts')
    and pg_get_constraintdef(c.oid) like '%package_version%') as receipt_check;                -- erwartet: package_version = 1
```

**Vergleichswerte (DEV vor dem jeweiligen Paket):**

| Funktion | DEV-Ausgangsstand | geprüft von |
|---|---|---|
| `protect_player_active_status()` | `3b060256…` (in PROD bekannt abweichend) | 2a |
| `e05_assign_player_suspensions(…)` | `33a6bf56…` | 2a |
| `get_club_players(uuid)` | `ab105209…` | 3a |
| `private.can_manage_player_photo(…)` | `73ee8985…` | IMG-SEC-04 |
| `has_selected_team_context(uuid)` | `9670d25a…` | IMG-SEC-04 |
| `is_team_member(uuid)` | `001e9061…` | IMG-SEC-04 |
| `e24_create_initial_membership()` | `7f145034…` | 4b-2 |
| `apply_restore_preview_receipt_v1(…)` | `51f9ba26…` | 4b-1 |
| `apply_restore_discipline_rows_v1(…)` | `92b8cb6a…` | 4b-1, 4b-2 |
| `issue_restore_preview_receipt_v2(…)` | `02b60b70…` | 4b-2 |

Eine Abweichung ist kein automatischer Abbruch, aber ein Haltepunkt. Sie wird bewertet und führt zu einer eigenen PROD-Fassung (R2).

**Ergebnis R1 (15.12.2026): ausgeführt**, siehe `DB_MIGRATION_LOG.md` DB-READ-2026-12-15-01. Ausgangsstand wie erwartet (Ledger `20261213144456`, 42 Spieler = 42 Zeiträume, keine Wechseltabelle, 4 Foto-Regeln, Beleg-Format 1).
- Gleich DEV: alle Funktionen der Wiederherstellung, `e24_create_initial_membership`, `e05_assign_player_suspensions`. → **4b-1 und 4b-2 unverändert übernehmbar.**
- Abweichend: `protect_player_active_status` (`f6ae30d5…`) → **2a braucht PROD-Fassung**; `get_club_players` (`ac888430…`) → **3a braucht PROD-Fassung**; `can_manage_player_photo` (`467da31d…`), `has_selected_team_context` (`e57fcd33…`), `is_team_member` (`6cd77c23…`) → **IMG-SEC-04 braucht PROD-Fassung**.

### R2 – PROD-Fassungen der Migrationen erstellen (nur Repository)
- Für jede Migration eine Datei `…_prod.sql` und einen Rückweg `…_prod_rollback.sql`.
- Wo PROD gleich DEV ist: Inhalt unverändert, nur Statuszeilen.
- Wo PROD abweicht (sicher bei 2a): Die geänderte Funktion wird aus dem **PROD-Stand** abgeleitet, mit derselben Ergänzung wie in DEV. Die Vorprüfung erhält den PROD-md5. Dafür ist eine zweite lesende Abfrage nötig: der Programmtext der abweichenden Funktion (eigene Freigabe).
- Isolierte CI mit PROD-Ausgangsstand für jede angepasste Fassung. Rückweg wortgleich zum PROD-Vorzustand.
- Dir zeigen, dann auf `develop` hochladen (eigene Freigabe).

**Ergebnis R2 (15.12.2026): PROD-Fassungen erstellt, lokal geprüft.** Programmtext gelesen (DB-READ-2026-12-15-02), abgelegt in `e24-2-4-prod-baseline/`.

| Paket | PROD-Datei | Unterschied zu DEV |
|---|---|---|
| 2a | `20261215100000_e24_paket_2a_player_team_transfers_prod.sql` | Aktiv-Schutz behält PROD-Logik (nur Team-Admin), Ausnahme für den Wechselweg wie DEV |
| 3a | `20261215100100_e24_paket_3a_club_players_without_duplicates_prod.sql` | nur Vorprüfung (PROD-md5); neue Funktion wie DEV |
| IMG-SEC-04 | `20261215100200_img_sec_04_player_photos_club_admin_context_prod.sql` | nur Vorprüfung (PROD-md5); neue Funktion wie DEV |
| 4b-1 | `20261215100300_e24_paket_4b1_restore_skip_after_transfer_prod.sql` | keiner (2 Kopfzeilen) |
| 4b-2 | `20261215100400_e24_paket_4b2_restore_transfer_history_prod.sql` | keiner (2 Kopfzeilen) |

- Rückwege stellen den PROD-Stand **wortgleich** wieder her, auch die CRLF-Zeilenenden (ausdrücklich gesetzt, unabhängig vom Übertragungsweg).
- Prüfung: `e24-2-4-prod-test/run.sh` (je Stufe eigene Datenbank, PROD-Ausgangsstand per md5 bestätigt): alle Stufen bestanden, lokal PostgreSQL 16. CI-Ablauf `.github/workflows/e24-prod-fassungen-ci.yml` (PostgreSQL 17.6).
- **Grenze geschlossen (DB-READ-2026-12-15-03):** Die Testgerüste bilden `can_manage_club_context`, `is_super_admin`, `is_club_admin` und `is_team_admin` nach. Der PROD-Programmtext dieser vier Funktionen entspricht in seiner Logik genau diesen Nachbildungen. Wechseln dürfen in PROD Vereinsadmins und Superadmins im geöffneten Verein.

### R3 – Sicherung
- Du erstellst in der PROD-App ein frisches Backup jeder Mannschaft, wie bei Paket 1 und AP-BR02. Die Datenbank-Schritte ändern keine bestehenden Daten. Die Sicherung ist reine Vorsicht.

### R4 – Datenbank in PROD (je Migration eigene Freigabe)
Reihenfolge, jeweils `apply_migration`, danach lesend zurückprüfen (Ledger, md5, Rechte, Trigger):
1. **2a** Wechselvorgang (Tabelle `player_team_transfers`, Wechsel-Funktion, Schutz gegen Ändern und Löschen)
2. **3a** Vereinsliste ohne doppelte Personen
3. **IMG-SEC-04** Spielerfotos im Mannschaftskontext
4. **4b-1** Wiederherstellung überspringt Einträge nach einem Wechsel
5. **4b-2** Wechselprotokoll und Zeiträume bei der Wiederherstellung (setzt 2a voraus)

Die heutige PROD-App läuft mit dem neuen Datenbankstand weiter: Die Wechsel-Oberfläche ist aus, und alte Pläne der Wiederherstellung laufen wie bisher. Trotzdem sollen R4 bis R6 am selben Tag stattfinden.

**Ergebnis R4.1 (2a, 15.12.2026):** ausgeführt, Ledger `20261215172930`. Nachkontrolle bestanden: 14 von 14 Funktionen md5-gleich mit dem lokalen Test, Wechselprotokoll leer, 42/42 Zeiträume unverändert, RLS, Rechte, Policies und Trigger wie erwartet. Nachweis DB-MIG-2026-E24-2A-PROD.

**Ergebnis R4.2 (3a, 15.12.2026):** ausgeführt, Ledger `20261215180013`. Nachkontrolle bestanden: `get_club_players` md5 `ba3efda7…` wie im lokalen Test, Rechte unverändert (`authenticated` ja, `anon` nein). Nachweis DB-MIG-2026-E24-3A-PROD.

**Ergebnis R4.3 (IMG-SEC-04, 15.12.2026):** ausgeführt, Ledger `20261215190600`. Nachkontrolle bestanden: `can_manage_player_photo` md5 `24e04bee…` wie im lokalen Test, Rechte unverändert (`authenticated` ja, `anon` nein), 4 Speicherregeln. Nachweis DB-MIG-2026-IMG-SEC-04-PROD.

**Ergebnis R4.4 (4b-1, 15.12.2026):** ausgeführt, Ledger `20261215191118`. Nachkontrolle bestanden: Apply md5 `909eb505…` (= DEV), Disziplin-Hilfsfunktion unverändert, Rechte weiter gesperrt. Nachweis DB-MIG-2026-E24-4B1-PROD.

**Ergebnis R4.5 (4b-2, 15.12.2026):** ausgeführt, Ledger `20261215191802`. Nachkontrolle bestanden: drei Funktionen md5-gleich mit DEV, Beleg-Regel Format 1 oder 2, Kopie-Spalten und drei aktive Trigger am Wechselprotokoll, Rechte wie erwartet. Nachweis DB-MIG-2026-E24-4B2-PROD. **R4 damit abgeschlossen.**

### R5 – Edge Functions in PROD (je Funktion eigene Freigabe)
Vorher zurücklesen (byte-gleich mit dem dokumentierten PROD-Stand), danach zurücklesen (byte-gleich mit `develop`):
1. `ap-br02-restore-preview` Version 1 → neuer Stand (liest die Spalten aus 4b-2, deshalb erst nach R4)
2. `create-backup-package` Version 1 → neuer Stand (liest die Spalten aus 4b-2)
3. `e24-move-player-photo` neu anlegen (`verify_jwt=true`)

**Ergebnis R5.1 (Vorschau, 15.12.2026):** ausgeführt. Vorher PROD Version 1 byte-gleich mit `f61d5ae`. Erster Deploy (Version 2) hatte einen Abschreibfehler in einer Datei (ohne Verhaltensänderung) und wurde mit Freigabe durch Version 3 ersetzt. Version 3: alle 9 Dateien byte-gleich mit `develop`, `verify_jwt=true`, ezbr `3b8c9dd3…`. Nachweis SUPA-2026-024.

**Ergebnis R5.2 (Backup, 15.12.2026):** ausgeführt. Vorher PROD Version 1 byte-gleich mit `3d533cd`. Neu Version 2: alle 3 Dateien byte-gleich mit `develop`, `verify_jwt=true`, ezbr `9bd73b4f…`. Neue Backups haben Format 2. Nachweis SUPA-2026-025.

**Ergebnis R5.3 (Spielerfoto, 15.12.2026):** ausgeführt. Vorher in PROD nicht vorhanden. Neu Version 1: beide Dateien byte-gleich mit `develop` (Stand `4c1ab36`), `verify_jwt=true`, ezbr `f1e6e568…`. Bis R8 ohne Wirkung für Nutzer. Nachweis SUPA-2026-026.

### R6 – App in PROD (Wechsel noch aus)
- Unmittelbar davor `main..develop` prüfen. Erwartete App-Commits: `0d4a094` ist bereits in PROD. Neu sind `67b9b2a`, `08bc409`, `58bbdf6`, `033d504`, `cb8eaf4`, `9fe7be6`, `c92e06c`, `86482bd`, `845f4d5`, `5a17015`. Keine fremden Commits.
- Ablauf „Deploy PROD“ starten. Er stellt `main` per Fast-Forward nach und veröffentlicht.
- Rückweg: „Rollback PROD“ auf `d221a3e`.

**Ergebnis R6 (15.12.2026):** Freigabe „Ja“. Unmittelbar davor geprüft: App-Änderungen `main..develop` (`index.html`, `src/`) genau die 10 erwarteten Commits, keine fremden; übrige Commits nur Doku, Prüfabläufe sowie Quellen der in R4/R5 bereits ausgeführten Änderungen. Fast-Forward möglich. Lauf 49638736780 `success`; `main` per Fast-Forward von `d221a3e` auf `c7e2643`. Mannschaftswechsel in PROD weiter ausgeblendet (`TRANSFER_ENABLED`). Abruf von kadassist.de aus der Arbeitsumgebung nicht möglich (Netzsperre); Prüfung der ausgelieferten Seite erfolgt in R7. Rückweg: „Rollback PROD“ auf `d221a3e`.

### R7 – Sichtprüfung in PROD (iPhone), Wechsel noch aus
1. Spielerliste, Training, Spieltag: wie vorher; neue Seiten beginnen oben.
2. „Backup erstellen“: funktioniert.
3. „Wiederherstellung prüfen“ mit dem neuen Backup: Vorschau erscheint, keine Änderungen geplant. **Nicht ausführen.**
4. Als Vereinsadmin im Mannschaftskontext: Spielerfotos sichtbar (IMG-SEC-04).
5. Kein Eintrag „Spieler wechseln“ sichtbar.

**Befund R7 (15.12.2026, Bildschirmaufnahme des Product Owners):** Beim Öffnen einer Mannschaft aus der Vereinsseite erscheint für einige Sekunden der alte Bereich „Verein verwalten“ unter der Vereinsseite. Ursache: Ist der Vereinsadmin zugleich Mitglied der Mannschaft (hier Trainer und Mannschaftsadmin), wird die Mannschaft nicht „nur zur Ansicht“ geöffnet; beim Laden wird der alte Bereich deshalb eingeblendet. Die Korrektur vom 12.12.2026 (`a717fe3`, seit 13.12.2026 in PROD) verbarg während des Ladens nur die Mannschaftsbereiche. Korrektur: der alte Vereinsbereich bleibt während des Öffnens einer Mannschaft ebenfalls verborgen (`index.html`, 3 Stellen). Ablauf: zuerst DEV-Test, dann zusammen mit R8 nach PROD. Keine Datenwirkung. Korrektur in `20e1f77`; DEV-Test vom Product Owner am 16.12.2026 bestätigt („Passt“).

**Ergebnis R7 (16.12.2026):** Product Owner bestätigt die übrigen Punkte 1–5 in PROD („Ja“). Einziger Befund (siehe oben) in DEV behoben und mit R8 nach PROD gebracht.

### R8 – Wechsel in PROD einschalten (eigene Freigabe)
- App-Änderung: `TRANSFER_ENABLED` auch für PROD einschalten (1 Zeile, wird Dir vorher gezeigt), Deploy DEV, Deploy PROD.
- **Sichtprüfung:** Ein echter Wechsel ist nicht rückgängig zu machen, das Protokoll ist unveränderlich. Empfehlung: Nur dann einen Testwechsel machen, wenn es einen Testspieler und eine Testmannschaft in PROD gibt. Sonst den ersten echten Wechsel gemeinsam beobachten.

**Ergebnis R8 (16.12.2026):** Freigabe „Ja“. App-Änderung `68d3463` (`TRANSFER_ENABLED=true`, alte Zeile als Abschalt-Hinweis im Code), Deploy DEV erfolgreich. Unmittelbar vor Deploy PROD geprüft: `main..develop` = `20e1f77` (Korrektur Befund R7), `68d3463` (Schalter), `5a8209f` (Doku); Fast-Forward möglich. Lauf 49713971722 `success`; `main` per Fast-Forward von `c7e2643` auf `68d3463`. Kein Testwechsel in PROD; der erste echte Wechsel wird gemeinsam beobachtet. Rückweg: „Rollback PROD“ auf `c7e2643` (Wechsel wieder aus, Korrektur R7 wieder weg) oder Schalter per Code-Zeile nur für PROD abschalten; bereits erfolgte Wechsel bleiben bestehen.

## 5. Rückweg

In umgekehrter Reihenfolge, jeweils nur nach Freigabe:
1. R8: Schalter wieder aus (1 Zeile) oder „Rollback PROD“ auf den Stand von R6.
2. R6: „Rollback PROD“ auf `d221a3e`.
3. R5: Edge Functions auf PROD Version 1 zurück (Quellen `f61d5ae` bzw. `3d533cd`). `e24-move-player-photo` löschen.
4. R4: Rückwege der PROD-Migrationen in umgekehrter Reihenfolge (4b-2 → 4b-1 → IMG-SEC-04 → 3a → 2a). **Wichtig:** Nach dem ersten echten Wechsel ist der Rückweg von 2a nicht mehr verlustfrei. Er bricht dann ab, statt Daten zu löschen. Ab R8 ist der Rückweg darum: Schalter aus, nicht Datenbank zurück.

## 6. Dokumentation
- Jede Datenbank-Änderung: `DB_MIGRATION_LOG.md` (PROD-Einträge getrennt von DEV) und `DB_CHANGELOG.md`.
- Jede Edge Function: `SUPABASE_CHANGELOG.md`.
- Ergebnisse je Schritt in diesem Dokument.

## 7. Freigaben

| Schritt | Freigabe |
|---|---|
| R1 PROD-Vorprüfung (lesend) | erteilt und ausgeführt (15.12.2026) |
| R2 PROD-Fassungen hochladen | erteilt und ausgeführt (15.12.2026, `a2d51a0`) |
| R2 Programmtext abweichender Funktionen lesen (lesend) | erteilt und ausgeführt (15.12.2026) |
| R3 Sicherung erstellt | erledigt (15.12.2026) |
| R4.1 Datenbank PROD 2a | erteilt und ausgeführt (15.12.2026) |
| R4.2 Datenbank PROD 3a | erteilt und ausgeführt (15.12.2026) |
| R4.3 Datenbank PROD IMG-SEC-04 | erteilt und ausgeführt (15.12.2026) |
| R4.4 Datenbank PROD 4b-1 | erteilt und ausgeführt (15.12.2026) |
| R4.5 Datenbank PROD 4b-2 | erteilt und ausgeführt (15.12.2026) |
| R5.1 Edge Function PROD Vorschau | erteilt und ausgeführt (15.12.2026, Version 3) |
| R5.2 Edge Function PROD Backup | erteilt und ausgeführt (15.12.2026, Version 2) |
| R5.3 Edge Function PROD Spielerfoto verschieben | erteilt und ausgeführt (15.12.2026, Version 1) |
| R6 Deploy PROD | erteilt und ausgeführt (15.12.2026, Lauf 49638736780) |
| R7 Sichtprüfung | bestätigt (16.12.2026), Befund behoben |
| R8 Wechsel einschalten | erteilt und ausgeführt (16.12.2026, Lauf 49713971722) |
