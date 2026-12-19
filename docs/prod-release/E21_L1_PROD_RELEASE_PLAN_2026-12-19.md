# E21 Löschfristen Paket L1 – PROD-Release-Plan

- **Stand:** 19.12.2026
- **Status:** **L1 in PROD abgeschlossen** (R1–R5 am 19.12.2026). Jeder Schritt braucht eine eigene Freigabe des Product Owners.
- **PROD-Projekt:** `qdugtpzgefpswnnqbusd`. DEV: `pzazqvvoruqnqhcorbwx`.
- **Grundlage:** `docs/e21-loeschfristen/l1/README.md`, Entscheidung T03 (`docs/legal/KADASSIST_DATENSCHUTZ_ENTSCHEIDUNGEN.md`), D07.

## 1. Umfang

| Teil | Inhalt | Wirkung für Nutzer |
|---|---|---|
| Datenbank L1 | Schema `e21_private` mit `player_retention` (inaktiv seit, Notiz geändert) und `account_access_end` (ohne Berechtigung seit); 3 Funktionen; 6 Trigger; Startwerte = Einführungsdatum | keine; nichts wird gelöscht |
| App | keine Änderung | – |

## 2. DEV-Nachweise

| Nachweis | Ergebnis |
|---|---|
| Isolierte Tests | lokal PostgreSQL 16 und CI PostgreSQL 17.6 (Lauf 50542324913), 44 Prüfschritte grün |
| DEV-Ausführung | DB-MIG-2026-E21-L1, Ledger `20261219214221`, Nachkontrolle bestanden |
| DEV-Praxistest | DB-READ-2026-12-19-06 (Notiz ändern, deaktivieren, reaktivieren) bestanden |

## 3. Quellen für PROD

| Datei | md5 |
|---|---|
| `supabase/migrations/20261219235500_e21_l1_retention_timestamps_prod.sql` | Datei `4fa553754a16748ac39e96a3f8651b18`; Rumpf ab Zeile 3 `c8f5bc1baeb1c99b6821a0be0d5817bf` = DEV-Datei |
| `supabase/rollback/20261219235500_e21_l1_retention_timestamps_prod_rollback.sql` | `b64e28478bea02977ed9eba80ee5831a` |

Die PROD-Datei unterscheidet sich von der DEV-Datei nur durch zwei Kopfzeilen (Kommentar). Die Migration bricht selbst ab, wenn eine erwartete Tabelle oder Funktion fehlt oder `e21_private` schon existiert.

## 4. Schritte

| Schritt | Inhalt | Art | Freigabe |
|---|---|---|---|
| R1 | Vorprüfung (Abschnitt 5) | nur lesen | eigene |
| R2 | Sicherung: Product Owner erstellt in der PROD-App eine Sicherung (Backup) und bestätigt sie | App | – |
| R3 | `apply_migration` mit der PROD-Datei, Name `e21_l1_retention_timestamps_prod` | Schreiben | eigene |
| R4 | Nachkontrolle (wie DEV): Schema, 2 Tabellen, 6 aktive Trigger, Startwerte gegen R1, kein Nutzerzugriff, Ledger | nur lesen | eigene |
| R5 | Sichtprüfung im PROD-Testverein: Notiz eines Testspielers ändern, deaktivieren, reaktivieren; danach lesende Prüfung wie DB-READ-2026-12-19-06 | App + nur lesen | eigene |

**Rückweg:** Rollback-Datei aus Abschnitt 3 (nur mit Freigabe). App-Daten bleiben unverändert; verloren gehen nur die seit L1 gesammelten Fristdaten.

## 5. R1 – Vorprüfung (nur lesen)

Erwartung: `e21_private` fehlt, keine `e21_*`-Trigger, alle Tabellen und `e24_transfer_in_progress()` vorhanden, `user_id` in allen fünf Berechtigungstabellen. Die drei Zahlen „erwartete Startwerte“ müssen nach R3 in der Nachkontrolle wieder erscheinen.

```sql
select 'e21_private vorhanden' as pruefung, (to_regnamespace('e21_private') is not null)::text as wert
union all select 'e21-Trigger vorhanden', count(*)::text from pg_trigger where tgname like 'e21\_%' and not tgisinternal
union all select 'Tabellen vorhanden (8 erwartet)', ((to_regclass('public.players') is not null)::int + (to_regclass('public.player_team_memberships') is not null)::int
   + (to_regclass('public.club_members') is not null)::int + (to_regclass('public.club_member_roles') is not null)::int
   + (to_regclass('public.team_members') is not null)::int + (to_regclass('public.team_member_roles') is not null)::int
   + (to_regclass('public.global_user_roles') is not null)::int + (to_regclass('auth.users') is not null)::int)::text
union all select 'e24_transfer_in_progress vorhanden', (to_regprocedure('public.e24_transfer_in_progress()') is not null)::text
union all select 'user_id in Berechtigungstabellen (5 erwartet)', count(*)::text from information_schema.columns
   where table_schema = 'public' and column_name = 'user_id'
     and table_name in ('club_members','club_member_roles','team_members','team_member_roles','global_user_roles')
union all select 'erwartete Startwerte: inaktiv seit', count(*)::text from public.players p
   where p.active is false
     and not (exists (select 1 from public.player_team_memberships m where m.player_id = p.id and m.end_reason = 'transfer_out')
              and not exists (select 1 from public.player_team_memberships m where m.player_id = p.id and m.valid_to is null))
union all select 'erwartete Startwerte: Notiz geändert', count(*)::text from public.players where coalesce(btrim(notes), '') <> ''
union all select 'erwartete Startwerte: Konten ohne Berechtigung', count(*)::text from auth.users u
   where not exists (select 1 from public.club_members where user_id = u.id)
     and not exists (select 1 from public.club_member_roles where user_id = u.id)
     and not exists (select 1 from public.team_members where user_id = u.id)
     and not exists (select 1 from public.team_member_roles where user_id = u.id)
     and not exists (select 1 from public.global_user_roles where user_id = u.id)
union all select 'letzte Ledger-Version', coalesce(max(version), '-') from supabase_migrations.schema_migrations;
```

## 6. Ergebnisse

| Schritt | Ergebnis |
|---|---|
| R1 | **bestanden 19.12.2026** (DB-READ-2026-12-19-07): Ausgangsstand wie erwartet; erwartete Startwerte 11 / 1 / 1; letzte Ledger-Version `20261219201235` |
| R2 | **erledigt 19.12.2026**: Product Owner hat in der PROD-App eine Sicherung erstellt („Sicherung erstellt“) |
| R3 | **ausgeführt 19.12.2026** (DB-MIG-2026-E21-L1-PROD), Ledger `20261219215932` |
| R4 | **bestanden 19.12.2026**: Schema, 2 Tabellen, 6 aktive Trigger; Startwerte 11 / 1 / 1 = R1; kein Nutzerzugriff |
| R5 | **bestanden 19.12.2026** (DB-READ-2026-12-19-08): Testspieler im Testverein – Notizdatum gesetzt, „inaktiv seit“ nach Reaktivierung leer |
