# E21 Löschfristen Paket L2 – PROD-Release-Plan

- **Stand:** 20.12.2026
- **Status:** **L2 in PROD abgeschlossen** (R1–R5 am 20.12.2026). Jeder Schritt braucht eine eigene Freigabe des Product Owners.
- **PROD-Projekt:** `qdugtpzgefpswnnqbusd`. DEV: `pzazqvvoruqnqhcorbwx`.
- **Grundlage:** `docs/e21-loeschfristen/l2/README.md`, D07 (Zusatzregel 5), Entscheidungen T03–T05 (`docs/legal/KADASSIST_DATENSCHUTZ_ENTSCHEIDUNGEN.md`). Voraussetzung: L1 in PROD (DB-MIG-2026-E21-L1-PROD).

## 1. Umfang

| Teil | Inhalt | Wirkung für Nutzer |
|---|---|---|
| Datenbank L2 | In `e21_private`: `retention_runs` (Protokoll, nur Anzahlen), `legal_holds` (Sperren), `deleted_records` (gelöschte Kennungen, leer); Funktionen `is_held`, `is_deleted`, `player_held`, `full_years_due`, `retention_dry_run` | keine; nichts wird gelöscht, kein Zeitplan |
| App | keine Änderung | – |

## 2. DEV-Nachweise

| Nachweis | Ergebnis |
|---|---|
| Isolierte Tests | lokal PostgreSQL 16 und CI PostgreSQL 17.6 (Lauf 50546163992) grün |
| DEV-Ausführung | DB-MIG-2026-E21-L2, Ledger `20261220042137`, Nachkontrolle bestanden (3 Tabellen, 5 Funktionen, kein App-Zugriff) |
| Erster Trockenlauf DEV | nichts fällig; 4 Spieltage ohne Saison (= L0) |
| DEV-Praxistest in der App | entfällt: L2 ändert nichts Sichtbares; der Trockenlauf ersetzt ihn |

## 3. Quellen für PROD

| Datei | md5 |
|---|---|
| `supabase/migrations/20261220001500_e21_l2_dry_run_prod.sql` | Datei `ee4890c865bf2dd510231fbce9a0683d`; Rumpf ab Zeile 3 `e247f09eea95f86137ed7874027f22ee` = DEV-Datei |
| `supabase/rollback/20261220001500_e21_l2_dry_run_prod_rollback.sql` | Datei `9d3cb8297b32e458db4ac19f7c39d50f`; Rumpf ab Zeile 2 `158a131ae9f676fe71ba94d1090240ab` = DEV-Rückweg |

Die PROD-Datei unterscheidet sich von der DEV-Datei nur durch zwei Kopfzeilen (Kommentar). Die Migration bricht selbst ab, wenn L1 oder eine erwartete Tabelle fehlt oder L2 schon existiert.

## 4. Schritte

| Schritt | Inhalt | Art | Freigabe |
|---|---|---|---|
| R1 | Vorprüfung (Abschnitt 5) | nur lesen | eigene |
| R2 | Sicherung: Product Owner erstellt in der PROD-App eine Sicherung (Backup) und bestätigt sie | App | – |
| R3 | `apply_migration` mit der PROD-Datei, Name `e21_l2_dry_run_prod` | Schreiben | eigene |
| R4 | Nachkontrolle (wie DEV): 3 Tabellen, 5 Funktionen, kein App-Zugriff, Ledger | nur lesen | eigene |
| R5 | Erster Trockenlauf `select e21_private.retention_dry_run();` – zählt nur, schreibt eine Protokollzeile; Ergebnis gegen R1 | zählt + 1 Protokollzeile | eigene |

**Rückweg:** Rollback-Datei aus Abschnitt 3 (nur mit Freigabe). Entfernt nur L2; L1 und App-Daten bleiben. Verloren gehen nur Protokoll und Sperren.

## 5. R1 – Vorprüfung (nur lesen)

Erwartung: L1 vorhanden, L2 fehlt, 16 von 16 Tabellen vorhanden. Die Zeilen „erwartet im Trockenlauf“ müssen in R5 wieder erscheinen (Stand L0 PROD: 5 Trainings und 1 Spieltag ohne Saison; sonst nichts fällig, weil die einzige Saison jung ist und die Fristen erst seit 19.12.2026 laufen).

```sql
select 'L1 vorhanden (2 erwartet)' as pruefung,
       ((to_regclass('e21_private.player_retention') is not null)::int + (to_regclass('e21_private.account_access_end') is not null)::int)::text as wert
union all select 'L2 schon vorhanden (0 erwartet)',
       ((to_regclass('e21_private.retention_runs') is not null)::int + (to_regclass('e21_private.legal_holds') is not null)::int
      + (to_regclass('e21_private.deleted_records') is not null)::int)::text
union all select 'Tabellen vorhanden (16 erwartet)',
       ((to_regclass('public.seasons') is not null)::int + (to_regclass('public.trainings') is not null)::int + (to_regclass('public.matchdays') is not null)::int
      + (to_regclass('public.attendance') is not null)::int + (to_regclass('public.training_responses') is not null)::int
      + (to_regclass('public.training_players') is not null)::int + (to_regclass('public.training_trainers') is not null)::int
      + (to_regclass('public.matchday_players') is not null)::int + (to_regclass('public.matchday_attendance') is not null)::int
      + (to_regclass('public.matchday_trainers') is not null)::int
      + (to_regclass('public.training_behavior_events') is not null)::int + (to_regclass('public.training_suspensions') is not null)::int
      + (to_regclass('public.team_season_closure_audit') is not null)::int
      + (to_regclass('ap_br02_private.restore_receipts') is not null)::int + (to_regclass('ap_br02_private.restore_attempts') is not null)::int
      + (to_regclass('e22_private.purge_runs') is not null)::int)::text
union all select 'erwartet im Trockenlauf: Saisons mit Ende vor mehr als 2 Jahren', count(*)::text from public.seasons
   where end_date is not null and end_date < (now() at time zone 'Europe/Berlin')::date - interval '2 years'
union all select 'erwartet im Trockenlauf: Trainings ohne Saison', count(*)::text from public.trainings where season_id is null
union all select 'erwartet im Trockenlauf: Spieltage ohne Saison', count(*)::text from public.matchdays where season_id is null
union all select 'erwartet im Trockenlauf: Ereignisse ohne Saison', count(*)::text from public.training_behavior_events where season_id is null
union all select 'erwartet im Trockenlauf: Fristdaten älter als 30 Tage', count(*)::text from e21_private.player_retention
   where deactivated_at < now() - interval '30 days' or notes_updated_at < now() - interval '30 days'
union all select 'erwartet im Trockenlauf: Konten ohne Berechtigung > 30 Tage', count(*)::text from e21_private.account_access_end
   where access_ended_at < now() - interval '30 days'
union all select 'erwartet im Trockenlauf: Einladungen > 90 Tage', count(*)::text from auth.users
   where invited_at is not null and email_confirmed_at is null and invited_at < now() - interval '90 days'
union all select 'erwartet im Trockenlauf: Protokolle > 12 Monate',
       ((select count(*) from ap_br02_private.restore_receipts where created_at < now() - interval '12 months')
      + (select count(*) from ap_br02_private.restore_attempts where committed_at < now() - interval '12 months')
      + (select count(*) from e22_private.purge_runs where ran_at < now() - interval '12 months'))::text
union all select 'letzte Ledger-Version', coalesce(max(version), '-') from supabase_migrations.schema_migrations;
```

## 6. Ergebnisse

| Schritt | Ergebnis |
|---|---|
| R1 | **bestanden 20.12.2026** (DB-READ-2026-12-20-01): L1 da, L2 fehlt, 16/16 Tabellen; erwartet im Trockenlauf 5 Trainings und 1 Spieltag ohne Saison, sonst 0; letzte Ledger-Version `20261219215932` |
| R2 | **erledigt 20.12.2026**: Product Owner hat in der PROD-App eine Sicherung erstellt („Sicherung erstellt“) |
| R3 | **ausgeführt 20.12.2026** (DB-MIG-2026-E21-L2-PROD), Ledger `20261220053918` |
| R4 | **bestanden 20.12.2026**: 3 Tabellen, 5 Funktionen, kein App-Zugriff |
| R5 | **bestanden 20.12.2026**: erster Trockenlauf – 5 Trainings und 1 Spieltag ohne Saison (= R1), sonst überall 0; eine Protokollzeile |
