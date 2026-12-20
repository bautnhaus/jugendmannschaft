# E21 Löschfristen Paket L3 – PROD-Release-Plan

- **Stand:** 20.12.2026
- **Status:** **Abgeschlossen 20.12.2026: R1–R7 erledigt, L3 vollständig in PROD.** Jeder Schritt braucht eine eigene Freigabe des Product Owners.
- **PROD-Projekt:** `qdugtpzgefpswnnqbusd`. DEV: `pzazqvvoruqnqhcorbwx`.
- **Grundlage:** `docs/e21-loeschfristen/l3/README.md` und `KONZEPT.md`, Entscheidung T05 („Überspringen“). Voraussetzung: L2 in PROD (DB-MIG-2026-E21-L2-PROD, Ledger `20261220053918`).

## 1. Umfang

| Teil | Inhalt | Wirkung für Nutzer |
|---|---|---|
| Datenbank L3 | `public.e21_restore_deleted_ids(uuid[])` (nur `service_role`), Sicherheitsnetz `e21_private.guard_not_deleted()` mit Trigger `e21_guard_not_deleted` (BEFORE INSERT) auf 18 Tabellen, Index auf `deleted_records(record_id)` | keine; die Löschliste ist in PROD leer, also wird nichts abgelehnt |
| Vorschau-Funktion `ap-br02-restore-preview` | 10 Dateien: `index.ts` geändert, `restore-retention-filter.js` neu, 8 unverändert | keine, solange die Löschliste leer ist; sonst werden gelöschte Einträge in der Vorschau weggelassen |
| App (`index.html`, `src/backup/restore-review-model.js`) | Kasten „N Einträge werden nicht ergänzt …“ in der Vorschau | erscheint nur, wenn die Anzahl größer als 0 ist; in PROD vorerst nie |

Die Ausführungsfunktion der Wiederherstellung (`ap_br02_private.apply_restore_preview_receipt_v1`) bleibt **unverändert** (md5 `2fe31766b7fc8e3e3a047485f06d2a9e`).

## 2. DEV-Nachweise

| Nachweis | Ergebnis |
|---|---|
| Isolierte Tests | lokal PostgreSQL 16 und Deno; CI PostgreSQL 17.6 (Lauf 50624277009) und Deno (Lauf 50624276912) grün |
| DEV-Datenbank | DB-MIG-2026-E21-L3, Ledger `20261220122447`; Nachkontrolle: 18 Trigger, nur `service_role` darf abfragen, Liste leer |
| DEV-Vorschau-Funktion | SUPA-2026-027, Version 25, alle 10 Dateien byte-gleich mit `develop` |
| DEV-Praxistest | **bestanden 20.12.2026** (DB-DEV-2026-12-20-02): gelöschtes Test-Training als `praxistest` gelistet; Vorschau der Sicherung zeigte „1 Eintrag wird nicht ergänzt“, Trainings ohne „neu“. Test-Eintrag danach entfernt, Liste leer |

## 3. Quellen für PROD

| Datei | md5 |
|---|---|
| `supabase/migrations/20261220013500_e21_l3_restore_skip_deleted_prod.sql` | Datei `32f01d9a963aea1b2d6f625aa8974972`; Rumpf ab Zeile 3 `f5985656cee1a73bed367e26ef50ea4c` = DEV-Datei |
| `supabase/rollback/20261220013500_e21_l3_restore_skip_deleted_prod_rollback.sql` | Datei `b9c878b1bb8d85a08598368161cdbca3`; Rumpf ab Zeile 2 `fa3e62e4bfdeb12c63ae237ae84c7663` = DEV-Rückweg |
| `supabase/functions/ap-br02-restore-preview/` (10 Dateien, Stand `d32a5f4`, bis heute unverändert) | `index.ts` `ccd7fa5f91eae0e27232d513609956ec`, `restore-retention-filter.js` `085dd59eda291b3c6c469c66e7e94c3d`; übrige 8 wie PROD Version 3 (SUPA-2026-024) |

Die PROD-Migrationsdatei unterscheidet sich von der DEV-Datei nur durch zwei Kopfzeilen (Kommentar). Sie bricht selbst ab, wenn L2 fehlt, L3 schon da ist oder eine der 18 Tabellen fehlt bzw. keine uuid-Kennung hat.

## 4. Schritte

| Schritt | Inhalt | Art | Freigabe |
|---|---|---|---|
| R1 | Vorprüfung Datenbank (Abschnitt 5) | nur lesen | eigene |
| R2 | Sicherung: Product Owner erstellt in der PROD-App eine Sicherung und bestätigt sie | App | – |
| R3 | `apply_migration` mit der PROD-Datei, Name `e21_l3_restore_skip_deleted_prod` | Schreiben | eigene |
| R4 | Nachkontrolle (Abschnitt 6) | nur lesen | eigene |
| R5 | Vorschau-Funktion PROD: vorher zurücklesen (erwartet Version 3, 9 Dateien byte-gleich mit `86482bd`), 10 Dateien deployen, zurücklesen und byte-vergleichen | Deploy | eigene |
| R6 | App in PROD veröffentlichen (Abschnitt 7) | Deploy | eigene |
| R7 | Sichtprüfung in PROD (Abschnitt 8) | App | – |

**Reihenfolge ist zwingend:** erst R3 (Datenbank), dann R5 (Vorschau). Andersherum schlägt jede Vorschau fehl, weil die Abfrage-Funktion fehlt. R6 ist unabhängig, weil der Kasten nur bei einer Anzahl über 0 erscheint.

**Kein Praxistest mit Löschliste in PROD:** Ein Test-Eintrag in der PROD-Löschliste würde echte Daten berühren können. Der Nachweis der Wirkung kommt aus DEV. In PROD wird nur geprüft, dass die Vorschau unverändert funktioniert.

## 5. R1 – Vorprüfung (nur lesen)

Erwartung: L2 da (3), L3 nicht da (0), 18 von 18 Tabellen mit uuid-Kennung, Löschliste leer, Ausführungsfunktion auf dem Stand 4b-2, letzte Ledger-Version `20261220053918` (= L2 PROD).

```sql
select 'L2 vorhanden (3 erwartet)' as pruefung,
       ((to_regclass('e21_private.retention_runs') is not null)::int + (to_regclass('e21_private.legal_holds') is not null)::int
      + (to_regclass('e21_private.deleted_records') is not null)::int)::text as wert
union all select 'L3 schon vorhanden (0 erwartet)',
       ((to_regprocedure('public.e21_restore_deleted_ids(uuid[])') is not null)::int
      + (to_regprocedure('e21_private.guard_not_deleted()') is not null)::int
      + (select count(*) from pg_trigger where tgname = 'e21_guard_not_deleted')::int)::text
union all select 'Tabellen mit uuid-Kennung (18 erwartet)', count(*)::text
   from information_schema.columns
   where table_schema = 'public' and column_name = 'id' and data_type = 'uuid'
     and table_name in ('positions','players','seasons','training_series','trainings','matchdays',
       'training_behavior_events','training_suspensions','training_suspension_exceptions',
       'matchday_early_suspension_resets','matchday_nomination_reminders',
       'training_behavior_event_audit','training_suspension_audit','matchday_early_suspension_reset_audit',
       'matchday_nomination_reminder_audit','team_season_closure_audit',
       'player_team_memberships','player_team_transfers')
union all select 'Einträge in der Löschliste (0 erwartet)', count(*)::text from e21_private.deleted_records
union all select 'Ausführungsfunktion md5 (2fe31766b7fc8e3e3a047485f06d2a9e erwartet)',
       md5(pg_get_functiondef('ap_br02_private.apply_restore_preview_receipt_v1(uuid,uuid,uuid,text,text,text,jsonb)'::regprocedure))
union all select 'letzte Ledger-Version (20261220053918 erwartet)', coalesce(max(version), '-') from supabase_migrations.schema_migrations;
```

## 6. R4 – Nachkontrolle (nur lesen)

Erwartung: 18 aktive Trigger, `service_role` true, `authenticated` false, Liste 0, Ausführungsfunktion unverändert, Ledger-Eintrag vorhanden.

```sql
select (select count(*) from pg_trigger where tgname = 'e21_guard_not_deleted' and tgenabled = 'O') as trigger_aktiv,
       has_function_privilege('service_role', 'public.e21_restore_deleted_ids(uuid[])', 'execute') as vorschau_darf,
       has_function_privilege('authenticated', 'public.e21_restore_deleted_ids(uuid[])', 'execute') as app_darf,
       (select count(*) from e21_private.deleted_records) as geloeschte_kennungen,
       md5(pg_get_functiondef('ap_br02_private.apply_restore_preview_receipt_v1(uuid,uuid,uuid,text,text,text,jsonb)'::regprocedure)) as ausfuehrung_md5,
       (select max(version) from supabase_migrations.schema_migrations) as letzte_ledger_version;
```

## 7. R6 – App in PROD veröffentlichen

- „Deploy PROD“ veröffentlicht immer den ganzen `develop`-Stand. Heute (`main` = `d18ac28`) gibt es auf `develop` genau **einen** App-Commit: `d32a5f4` (L3, Kasten in der Vorschau). Alle übrigen Commits seit `main` betreffen nur Dokumentation, Tests oder Supabase-Dateien.
- Unmittelbar davor `main..develop` erneut prüfen. Kommt ein weiterer App-Commit dazu, wird er vorher bewertet.
- Ablauf „Deploy PROD“ (`workflow_dispatch`) auf dem geprüften `develop`-Stand; `main` wird per Fast-Forward nachgestellt.
- Rückweg: „Rollback PROD“ mit Vorgabe `d18ac28`.

## 8. R7 – Sichtprüfung in PROD (iPhone, Testverein)

1. Im Testverein eine Sicherung öffnen und die Wiederherstellung bis zur Vorschau durchgehen, **nicht ausführen**.
2. Erwartet: Die Vorschau erscheint wie bisher, **ohne** Kasten „… wird nicht ergänzt“ und ohne Fehlermeldung.

## 9. Rückweg (nur mit Freigabe)

1. Vorschau-Funktion PROD auf Version 3 zurücksetzen: die 9 Dateien aus Commit `86482bd` erneut deployen.
2. Danach die Rollback-Datei aus Abschnitt 3 ausführen. Sie entfernt Trigger, beide Funktionen und den Index; die Löschliste (L2) bleibt.
3. App: „Rollback PROD“ auf `d18ac28` (nicht zwingend, der Kasten ist ohne Anzahl unsichtbar).

## 10. Ergebnisse

| Schritt | Ergebnis |
|---|---|
| R1 | **bestanden 20.12.2026** (DB-READ-2026-12-20-03): L2 da (3), L3 fehlt (0), 18/18 Tabellen, Löschliste 0, Ausführungsfunktion `2fe31766…`, letzte Ledger-Version `20261220053918` |
| R2 | **erledigt 20.12.2026**: Product Owner hat in der PROD-App eine Sicherung erstellt („Sicherung erstellt“) |
| R3 | **ausgeführt 20.12.2026** (DB-MIG-2026-E21-L3-PROD), Ledger `20261220175144` |
| R4 | **bestanden 20.12.2026**: 18 Trigger aktiv, nur `service_role` darf abfragen, Löschliste 0, Ausführungsfunktion `2fe31766…` unverändert |
| R5 | **erledigt 20.12.2026** (SUPA-2026-028): vorher Version 3, 9 Dateien gleich `86482bd`; jetzt Version 4, alle 10 Dateien byte-gleich |
| R6 | **erledigt 20.12.2026**: „Deploy PROD“ Lauf 50661099052 erfolgreich, `main` = `507b592` (Rückweg: „Rollback PROD“ auf `d18ac28`). Hinweis: Zwischen Prüfung und Start kam auf `develop` der Commit `507b592` (E04 Paket 1a, aus einer anderen Sitzung) dazu. Er enthält nur Dokumentation, einen SQL-Entwurf (nicht ausgeführt) und einen Prüfablauf, **keine App-Änderung**; wie alle Dokumente liegt er damit auch auf der PROD-Seite. Freigabe Product Owner: „Ja“ |
| R7 | **bestanden 20.12.2026**: Product Owner hat im Testverein (Mannschaft F-Jugend 2, Mannschafts-Backup 19:23 Uhr) die Vorschau geöffnet, nicht ausgeführt. Vorschau ohne Fehler, 0 ergänzt / 0 aktualisiert / 0 gelöscht, 896 Einträge aktuell, kein Kasten „… wird nicht ergänzt“ (Löschliste leer). Erster Versuch mit einem Backup, das nicht zur ausgewählten Mannschaft passte: Vergleichsknopf erwartungsgemäß nicht angeboten (bestehende Regel, nicht durch L3 verursacht) |
