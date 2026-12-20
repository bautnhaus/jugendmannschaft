# E21 Löschfristen Pakete L4a + L4 – PROD-Release-Plan

- **Stand:** 20.12.2026
- **Status:** **Abgeschlossen 20.12.2026.** L4a und L4 in PROD; Trockenlauf R6 zeigt 0 fällige Einträge, kein echter Lauf nötig. Jeder Schritt braucht eine eigene Freigabe des Product Owners.
- **PROD-Projekt:** `qdugtpzgefpswnnqbusd`. DEV: `pzazqvvoruqnqhcorbwx`.
- **Grundlage:** `docs/e21-loeschfristen/l4/KONZEPT.md` (L4-F1 bis L4-F5), `docs/e21-loeschfristen/l4/README.md`, `docs/e21-loeschfristen/l4a/README.md`. Voraussetzung: L1 und L2 in PROD (L3 ist für L4 nicht nötig, aber vorhanden).
- **Wichtig:** L4 ist das erste Paket, das **wirklich löscht**. Das Einspielen selbst löscht nichts. Gelöscht wird nur bei einem echten Lauf, und der braucht vorher Trockenlauf, Deine Freigabe der Zahlen und eine eigene Freigabe.

## 1. Umfang

| Teil | Inhalt | Wirkung für Nutzer |
|---|---|---|
| Datenbank L4a | Schreibschutz der drei Protokolle `team_season_closure_audit`, `matchday_early_suspension_reset_audit`, `matchday_nomination_reminder_audit` je Zeile (Ändern/Löschen) plus je Anweisung (Leeren); Schutzfunktionen unverändert | keine; Protokolle bleiben unveränderbar. Konten lassen sich danach wieder löschen (vorher bricht jede Kontolöschung ab) |
| Datenbank L4 | `e21_private.l4_account_has_traces(uuid)`, `e21_private.retention_run_l4(boolean, jsonb)`; nur für das System aufrufbar, kein Zeitplan | keine, solange kein Lauf aufgerufen wird |
| App | keine Änderung | – |

## 2. DEV-Nachweise

| Nachweis | Ergebnis |
|---|---|
| Isolierte Tests | lokal PostgreSQL 16; CI PostgreSQL 17.6 grün (Lauf 50676217060): L4 + L4a, Abbruch ohne L4a, Rückwege |
| DEV L4 | DB-MIG-2026-E21-L4, Ledger `20261220201538` |
| DEV L4a | DB-MIG-2026-E21-L4a, Ledger `20261220203204`; Kontrolle: 6 Trigger wie erwartet |
| DEV-Praxistest | **bestanden 20.12.2026**: Trockenlauf 1 Einladung fällig (DB-DEV-2026-12-20-05); erster echter Lauf ohne L4a abgebrochen, nichts gelöscht (DB-DEV-2026-12-20-06); nach L4a echter Lauf erfolgreich (DB-DEV-2026-12-20-07): Konten/Profile/Zuordnungen je −1, Rollenprotokoll +1 („Rolle entfernt“), übrige Zahlen gleich, keine Reste; Product Owner hat in der DEV-App bestätigt: „Test-Person ist weg“ |

## 3. Quellen für PROD

| Datei | md5 |
|---|---|
| `supabase/migrations/20261220210500_e21_l4a_audit_row_triggers_prod.sql` | Datei `3c1b9a1ac79e06def0d0a51d8293b456`; Rumpf ab Zeile 3 `63a53478670925d4eb8bd709979ecfbd` = DEV-Datei |
| `supabase/migrations/20261220211000_e21_l4_retention_run_prod.sql` | Datei `639db2acf8df7b8edf092ce2f54f54a6`; Rumpf ab Zeile 3 `f22a7090a98abaa05461e6476e436843` = DEV-Datei |
| `supabase/rollback/20261220210500_e21_l4a_audit_row_triggers_prod_rollback.sql` | Datei `d2f36f83c9ed15ed545f3cb5fc08ecf9`; Rumpf ab Zeile 2 `dd3d2e804e103c12179df66a1a7fae79` = DEV-Rückweg |
| `supabase/rollback/20261220211000_e21_l4_retention_run_prod_rollback.sql` | Datei `03f4d8c41c23530f7fabac22ee809a7c`; Rumpf ab Zeile 2 `c8819b37a5015f7e475e1cfeb25be6a4` = DEV-Rückweg |

Die PROD-Dateien unterscheiden sich von den DEV-Dateien nur durch Kopfzeilen (Kommentar). Beide brechen selbst ab, wenn der Ausgangszustand nicht stimmt (L4a: Trigger nicht in der alten Form; L4: L1/L2 fehlt, L4 schon da, Tabelle oder Spalte fehlt).

## 4. Schritte

| Schritt | Inhalt | Art | Freigabe |
|---|---|---|---|
| R1 | Vorprüfung Datenbank (Abschnitt 5) | nur lesen | eigene |
| R2 | Sicherung: Product Owner erstellt in der PROD-App eine Sicherung und bestätigt sie | App | – |
| R3 | `apply_migration` L4a, Name `e21_l4a_audit_row_triggers_prod` | Schreiben | eigene |
| R4 | `apply_migration` L4, Name `e21_l4_retention_run_prod` | Schreiben | eigene (gemeinsam mit R3 möglich) |
| R5 | Nachkontrolle (Abschnitt 6) | nur lesen | eigene |
| R6 | Trockenlauf PROD: `select e21_private.retention_run_l4();` – zählt nur, schreibt eine Protokollzeile | zählen | eigene |
| R7 | Entscheidung über die Zahlen (L4-F4): Liegen Einladungen des PROD-Testvereins dabei, die bleiben sollen, wird vorher eine Sperre gesetzt (eigener Schritt mit Freigabe) | Entscheidung | Product Owner |
| R8 | Nur wenn R6 etwas Fälliges zeigt und R7 es freigibt: echter Lauf mit genau den Zahlen aus R6, vorher/nachher zählen | **Löschen** | eigene |

**Reihenfolge:** R3 vor R8 ist zwingend (ohne L4a bricht jeder echte Lauf ab, ohne etwas zu löschen). R3 vor R4 ist empfohlen, aber nicht zwingend.

**Kein Praxistest mit erfundenen Daten in PROD:** Den Nachweis, dass die Löschung richtig arbeitet, liefert DEV. In PROD werden nur echte fällige Einträge gelöscht, und nur nach Deiner Freigabe der Zahlen.

## 5. R1 – Vorprüfung (nur lesen)

Erwartung: L1/L2 da (4), L4 nicht da (0), alte Schutzform bei den drei Protokollen (3) mit denselben Schutzfunktionen wie DEV (md5 `5686a956…`, `475a72df…`, `377dafdb…`), keine weiteren Tabellen mit diesem Problem (0), Konto-Verweise wie DEV (11/21/2/0), keine Verweise aus dem Dateispeicher (0), `postgres` darf Konten löschen (true), letzte Ledger-Version = L3 PROD (`20261220175144`) oder eine bekannte spätere Migration.

```sql
with fk as (
  select con.conrelid, n.nspname, con.confdeltype
    from pg_constraint con join pg_class c on c.oid = con.conrelid join pg_namespace n on n.oid = c.relnamespace
   where con.contype = 'f' and con.confrelid = 'auth.users'::regclass and n.nspname <> 'auth')
select 'L1/L2 vorhanden (4 erwartet)' as pruefung,
       ((to_regclass('e21_private.retention_runs') is not null)::int + (to_regclass('e21_private.legal_holds') is not null)::int
      + (to_regprocedure('e21_private.is_held(text,uuid)') is not null)::int + (to_regclass('e21_private.account_access_end') is not null)::int)::text as wert
union all select 'L4 schon vorhanden (0 erwartet)',
       ((to_regprocedure('e21_private.retention_run_l4(boolean,jsonb)') is not null)::int
      + (to_regprocedure('e21_private.l4_account_has_traces(uuid)') is not null)::int)::text
union all select 'Schutz je Anweisung, alte Form (3 erwartet)', count(*)::text
   from pg_trigger t
  where not t.tgisinternal and t.tgtype & 1 = 0 and t.tgtype & 2 = 2 and t.tgtype & (8|16|32) = (8|16|32)
    and (t.tgrelid::regclass::text, t.tgname) in (
      ('team_season_closure_audit', 'team_season_closure_audit_no_mutation'),
      ('matchday_early_suspension_reset_audit', 'matchday_early_suspension_reset_audit_no_mutation'),
      ('matchday_nomination_reminder_audit', 'matchday_nomination_reminder_audit_no_mutation'))
union all select 'Schutzfunktion ' || p.proname || ' md5', md5(pg_get_functiondef(p.oid))
   from pg_proc p join pg_namespace n on n.oid = p.pronamespace
  where n.nspname = 'public' and p.proname in ('e05_reject_season_closure_audit_mutation',
        'e05_reject_early_reset_audit_mutation', 'epic23_reject_nomination_reminder_audit_mutation')
union all select 'weitere Tabellen mit Konto-Verweis und Schutz je Anweisung für Ändern/Löschen (0 erwartet)', count(*)::text
   from pg_trigger t
  where not t.tgisinternal and t.tgtype & 1 = 0 and t.tgtype & (8|16) <> 0
    and t.tgrelid in (select conrelid from fk)
    and t.tgname not in ('team_season_closure_audit_no_mutation', 'matchday_early_suspension_reset_audit_no_mutation',
                         'matchday_nomination_reminder_audit_no_mutation')
union all select 'Konto-Verweise: mitlöschen/leeren/verweigern/sonst (DEV: 11/21/2/0)',
       concat_ws('/', count(*) filter (where confdeltype = 'c'), count(*) filter (where confdeltype = 'n'),
                      count(*) filter (where confdeltype = 'r'), count(*) filter (where confdeltype not in ('c','n','r')))
   from fk
union all select 'Konto-Verweise aus dem Dateispeicher (0 erwartet)', count(*)::text from fk where nspname = 'storage'
union all select 'postgres darf Konten löschen (true erwartet)', has_table_privilege('postgres', 'auth.users', 'DELETE')::text
union all select 'Superadmin-Sicherungstabelle vorhanden', (to_regclass('ap02_release_private.superadmin_membership_backup') is not null)::text
union all select 'letzte Ledger-Version', coalesce(max(version), '-') from supabase_migrations.schema_migrations;
```

Die Abfrage ist lokal gegen die L4-Testumgebung geprüft (läuft fehlerfrei; die Schutzfunktionen dort haben dieselben md5 wie DEV).

## 6. R5 – Nachkontrolle (nur lesen)

Erwartung: je Tabelle `…_no_update_delete` (je Zeile, delete/update) und `…_no_truncate` (je Anweisung, truncate), kein `…_no_mutation`; 2 L4-Funktionen; weder Nutzer noch `service_role` dürfen sie aufrufen; Löschliste 0; zwei neue Ledger-Einträge.

```sql
select t.tgrelid::regclass::text as pruefung, t.tgname as wert,
       case when t.tgtype & 1 = 1 then 'je Zeile' else 'je Anweisung' end as ebene,
       concat_ws(',', case when t.tgtype & 8 = 8 then 'delete' end, case when t.tgtype & 16 = 16 then 'update' end,
                      case when t.tgtype & 32 = 32 then 'truncate' end) as ereignisse
  from pg_trigger t
 where not t.tgisinternal
   and t.tgrelid::regclass::text in ('team_season_closure_audit', 'matchday_early_suspension_reset_audit', 'matchday_nomination_reminder_audit')
   and t.tgname like '%audit_no_%'
union all select 'L4-Funktionen', count(*)::text, null, null from pg_proc p join pg_namespace n on n.oid = p.pronamespace
 where n.nspname = 'e21_private' and p.proname in ('retention_run_l4', 'l4_account_has_traces')
union all select 'Nutzer/service_role dürfen aufrufen',
       concat_ws('/', has_function_privilege('authenticated', 'e21_private.retention_run_l4(boolean,jsonb)', 'execute'),
                      has_function_privilege('service_role', 'e21_private.retention_run_l4(boolean,jsonb)', 'execute')), null, null
union all select 'Löschliste', count(*)::text, null, null from e21_private.deleted_records
union all select 'Ledger', name, version, null from supabase_migrations.schema_migrations where version > '20261220175144'
 order by 1, 2;
```

## 7. Rückweg (nur mit Freigabe)

1. L4 entfernen: Rollback-Datei L4 (entfernt nur die beiden Funktionen).
2. L4a zurück: Rollback-Datei L4a (stellt den Schutz je Anweisung wieder her; danach lässt sich wieder kein Konto löschen).
3. **Bereits gelöschte Konten und Protokolle kommen nicht zurück.** Notweg wäre nur eine Supabase-Datenbanksicherung (setzt die ganze Datenbank zurück).

## 8. Ergebnisse

| Schritt | Ergebnis |
|---|---|
| R1 | **bestanden 20.12.2026** (DB-READ-2026-12-20-10): alles wie erwartet; Konto-Verweise 11/23/2/0 – zwei Spalten mehr als im DEV-Lesen vom Vormittag, nämlich `club_seasons.created_by`/`closed_by` aus E04 Paket 1a (zählen in L4 automatisch als Spur); letzte Ledger-Version `20261220195300` = E04 Paket 1a PROD |
| R2 | **erledigt 20.12.2026**: Product Owner hat in der PROD-App eine Sicherung erstellt („Sicherung erstellt“) |
| R3 | **ausgeführt 20.12.2026** (DB-MIG-2026-E21-L4-L4a-PROD), Ledger `20261220210806` |
| R4 | **ausgeführt 20.12.2026** (DB-MIG-2026-E21-L4-L4a-PROD), Ledger `20261220210846` |
| R5 | **bestanden 20.12.2026**: 6 Schutzregeln wie DEV, kein `…_no_mutation`; 2 L4-Funktionen; Nutzer/`service_role` dürfen nicht aufrufen; Löschliste 0; zwei neue Ledger-Einträge |
| R6 | **ausgeführt 20.12.2026** (DB-PROD-2026-12-20-01): alle Kategorien 0, nichts fällig |
| R7 | **entfällt**: keine fälligen Einladungen, also auch keine des Testvereins |
| R8 | **nicht nötig**: nichts zu löschen. Spätere Läufe nur einzeln auf Freigabe (L4-F2) |
