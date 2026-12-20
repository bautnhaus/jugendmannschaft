# E04 Paket 1a – PROD-Release-Plan (Vereinssaison als Grundlage)

- **Stand:** 20.12.2026
- **Status:** **Abgeschlossen 20.12.2026: R0–R5 erledigt, Paket 1a vollständig in PROD.** Jeder Schritt braucht eine eigene Freigabe des Product Owners.
- **PROD-Projekt:** `qdugtpzgefpswnnqbusd`. DEV: `pzazqvvoruqnqhcorbwx`.
- **Grundlage:** `docs/E04_TECHNIKKONZEPT_PAKET_1_VEREINSSAISON.md` (T-01 bis T-05), `docs/e04-paket-1a/README.md`. DEV-Nachweis: DB-MIG-2026-E04-1A, Ledger `20261220184306`.

## 1. Umfang

| Teil | Inhalt | Wirkung für Nutzer |
|---|---|---|
| Datenbank 1a | Tabelle `public.club_seasons` (leer, RLS, nur Lesen für angemeldete Nutzer mit Bezug zum Verein), Kennzeichen-Tabelle `public.e04_season_tx`, Spalte `seasons.club_season_id` (leer), Trigger `e04_club_seasons_guard`, `e04_seasons_guard`, `e04_club_seasons_propagate_dates`, Funktionen `e04_internal_in_progress`, `e04_can_read_club_seasons`, `e04_season_for_date`, `e04_current_season` | **keine.** Es wird keine Vereinssaison angelegt und keine bestehende Zeile verändert (T-02) |
| App | – | keine App-Änderung (T-05); kein Deploy, `main` bleibt unverändert |
| Edge Functions | – | keine |

Heutige Wege bleiben gleich: Saison beim Anlegen oder Bearbeiten der Mannschaft, Trainings und Spieltage mit oder ohne Saison, Saisonabschluss (E05), Sicherung und Wiederherstellung. Die neue Spalte ist leer und optional; der neue Trigger auf `seasons` greift nur, wenn eine Verknüpfung gesetzt werden soll (erst ab Paket 2/3).

## 2. DEV-Nachweise

| Nachweis | Ergebnis |
|---|---|
| Isolierte Tests | lokal PostgreSQL 16 (69 Einzelprüfungen, Parallel-Test, Rückweg); CI PostgreSQL 17.6 grün (Läufe 50661023726 und 50661542083) |
| Prüfung vor DEV | W1–W3 (DB-READ-2026-12-20-E04-03), Fixture an DEV angeglichen |
| DEV-Datenbank | DB-MIG-2026-E04-1A, Ledger `20261220184306`; Nachkontrolle: 0 Vereinssaisons, 0 Verknüpfungen, 5 Saisons unverändert, 3 Trigger, 7 Funktionen, RLS aktiv, nur Lesen für `authenticated`, nichts für `anon` |
| DEV-Praxistest | **bestanden 20.12.2026** (R0) |

## 3. Quellen für PROD

| Datei | md5 Datei | md5 Rumpf (= DEV) |
|---|---|---|
| `supabase/migrations/20261220190000_e04_paket_1a_club_seasons_prod.sql` | `e4d10a0183c420404b0f699bc76bf34c` | ab Zeile 3: `f5872494535abe00b491241e79b444f8` |
| `supabase/rollback/20261220190000_e04_paket_1a_club_seasons_prod_rollback.sql` | `4bdbeccb4514046631a44d274d00aec8` | ab Zeile 2: `8bed6b0dc1f33b0447e6ae9f544623de` |

Die PROD-Dateien unterscheiden sich von den DEV-Dateien nur durch Kommentar-Kopfzeilen. Die Migration bricht selbst ab, wenn Basistabellen oder Rechte-Helfer fehlen oder 1a schon ganz oder teilweise vorhanden ist; der Postflight bricht ab, wenn eine bestehende Saison verändert würde. Alles läuft in einer Transaktion: Bei einem Abbruch bleibt PROD unverändert.

## 4. Schritte

| Schritt | Inhalt | Art | Freigabe |
|---|---|---|---|
| R0 | Praxistest in der DEV-App (Abschnitt 5) | App (Product Owner) | – |
| R1 | Vorprüfung PROD und Abgleich der Rechte-Helfer mit DEV (Abschnitt 6) | nur lesen | eigene |
| R2 | Sicherung: Product Owner erstellt in der PROD-App eine Sicherung und bestätigt sie | App | – |
| R3 | `apply_migration` mit der PROD-Datei, Name `e04_paket_1a_club_seasons_prod` | Schreiben | eigene |
| R4 | Nachkontrolle (Abschnitt 7) | nur lesen | eigene |
| R5 | Sichtprüfung in der PROD-App (Abschnitt 8) | App (Product Owner) | – |

Kein App-Deploy, kein Edge-Function-Deploy, keine Änderung an `main`.

## 5. R0 – Praxistest in der DEV-App (iPhone)

Ziel: zeigen, dass die heutigen Wege mit 1a unverändert funktionieren.

1. Mannschaft bearbeiten, im Feld „Saison“ den Namen leicht ändern, speichern, wieder zurückändern. Erwartet: speichert ohne Fehler.
2. Ein Training und einen Spieltag anlegen und wieder löschen. Erwartet: ohne Fehler.
3. Sicherung öffnen und die Wiederherstellung bis zur Vorschau durchgehen, **nicht ausführen**. Erwartet: Vorschau ohne Fehler.

## 6. R1 – Vorprüfung (nur lesen)

**PROD.** Erwartung: Basistabellen 4, Rechte-Helfer 4, 1a-Objekte 0, Version 17.x, letzte Ledger-Version zuletzt bekannt `20261220175144` (E21 L3 PROD; neuere E21-Einträge werden vor R3 bewertet). Anzahl Saisons und Trigger auf `seasons` nur zur Information.

```sql
select 'PostgreSQL-Version' as pruefung, current_setting('server_version') as wert
union all select 'Basistabellen (4 erwartet)',
       ((to_regclass('public.clubs') is not null)::int + (to_regclass('public.teams') is not null)::int
      + (to_regclass('public.seasons') is not null)::int + (to_regclass('auth.users') is not null)::int)::text
union all select 'Rechte-Helfer (4 erwartet)',
       ((to_regprocedure('public.is_club_admin(uuid)') is not null)::int + (to_regprocedure('public.is_club_member(uuid)') is not null)::int
      + (to_regprocedure('public.is_team_member(uuid)') is not null)::int + (to_regprocedure('public.has_selected_team_context(uuid)') is not null)::int)::text
union all select '1a-Objekte schon vorhanden (0 erwartet)',
       ((to_regclass('public.club_seasons') is not null)::int + (to_regclass('public.e04_season_tx') is not null)::int
      + (select count(*) from information_schema.columns where table_schema = 'public' and table_name = 'seasons' and column_name = 'club_season_id')::int
      + (select count(*) from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname like 'e04\_%')::int)::text
union all select 'Saisons gesamt (Info)', count(*)::text from public.seasons
union all select 'Trigger auf seasons (Info)', string_agg(tgname, ', ' order by tgname)
   from pg_trigger where tgrelid = 'public.seasons'::regclass and not tgisinternal
union all select 'letzte Ledger-Version', coalesce(max(version), '-') from supabase_migrations.schema_migrations;
```

**Abgleich der Rechte-Helfer, gleiche Abfrage in PROD und DEV.** Die Lesefunktionen von 1a bauen auf diesen vier Helfern auf; getestet wurde mit dem DEV-Text. Erwartung: gleiche md5 in beiden Umgebungen. Weicht eine ab, wird R3 angehalten und der Unterschied erst bewertet (wie bei Level „Herausragend“).

```sql
select p.proname, pg_get_function_identity_arguments(p.oid) as argumente, md5(pg_get_functiondef(p.oid)) as md5
  from pg_proc p join pg_namespace n on n.oid = p.pronamespace
 where n.nspname = 'public'
   and p.proname in ('is_club_admin', 'is_club_member', 'is_team_member', 'has_selected_team_context')
 order by 1, 2;
```

## 7. R4 – Nachkontrolle (nur lesen)

Erwartung: 0 Vereinssaisons, 0 Verknüpfungen, Saisons gesamt = Wert aus R1, 3 Trigger, 7 Funktionen, RLS `true`, `authenticated` lesen `true` / anlegen `false`, `anon` lesen `false`, `anon` Funktion `false`; neue Ledger-Version mit Name `e04_paket_1a_club_seasons_prod`.

```sql
select
  (select count(*) from public.club_seasons) as vereinssaisons,
  (select count(*) from public.seasons where club_season_id is not null) as verknuepft,
  (select count(*) from public.seasons) as saisons_gesamt,
  (select count(*) from pg_trigger where tgname like 'e04\_%') as e04_trigger,
  (select count(*) from pg_proc p join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'public' and p.proname like 'e04\_%') as e04_funktionen,
  (select relrowsecurity from pg_class where oid = 'public.club_seasons'::regclass) as rls_aktiv,
  has_table_privilege('authenticated', 'public.club_seasons', 'select') as lesen,
  has_table_privilege('authenticated', 'public.club_seasons', 'insert') as anlegen,
  has_table_privilege('anon', 'public.club_seasons', 'select') as anon_lesen,
  has_function_privilege('anon', 'public.e04_season_for_date(uuid,date)', 'execute') as anon_funktion;
select version, name from supabase_migrations.schema_migrations order by version desc limit 2;
```

## 8. R5 – Sichtprüfung in PROD (iPhone, Testverein)

1. Mannschaft im Testverein öffnen und bearbeiten, ohne etwas zu ändern speichern. Erwartet: ohne Fehler.
2. Sicherung öffnen und die Wiederherstellung bis zur Vorschau durchgehen, **nicht ausführen**. Erwartet: Vorschau wie bisher, ohne Fehler.

## 9. Rückweg (nur mit Freigabe)

Die Rollback-Datei aus Abschnitt 3 ausführen. Sie entfernt nur die Objekte aus 1a und verweigert, sobald eine Vereinssaison existiert oder eine Mannschaftssaison verknüpft ist. Nach 1a allein ist beides leer; es gehen keine Daten verloren. App und `main` sind nicht betroffen.

## 10. Ergebnisse

| Schritt | Ergebnis |
|---|---|
| R0 | **bestanden 20.12.2026**: Product Owner hat in der DEV-App das Saisonfeld geändert und zurückgeändert, ein Training und einen Spieltag angelegt und gelöscht und die Vorschau einer Wiederherstellung geöffnet (Mannschaft G-Junioren, Backup 18:35 Uhr, nicht ausgeführt); alles ohne Fehlermeldung. Das in der Vorschau ergänzte Training „Löschfrist test“ stammt nicht aus 1a |
| R1 | **bestanden mit bewerteter Abweichung 20.12.2026** (DB-READ-2026-12-20-E04-04 und -05): PostgreSQL 17.11, Basistabellen 4, Rechte-Helfer 4, 1a-Objekte 0, Saisons 1, Trigger auf `seasons` `e21_guard_not_deleted`, `seasons_updated_at`, letzte Ledger-Version `20261220175144`. Rechte-Helfer: Prüfsummen abweichend; inhaltlich gleich bis auf `is_team_member(uuid)` (PROD für Superadmins strenger: nur mit ausgewählter Mannschaft). 1a erbt die PROD-Regel, PROD-Datei unverändert; Tests mit der PROD-Fassung lokal bestanden (69 Prüfungen) |
| R2 | **erledigt 20.12.2026**: Product Owner hat in der PROD-App eine Sicherung erstellt („Sicherung erstellt“) |
| R3 | **ausgeführt 20.12.2026** (DB-MIG-2026-E04-1A-PROD): Datei-md5 `e4d10a0183c420404b0f699bc76bf34c` vorab bestätigt, `apply_migration` `success`, Ledger `20261220195300`. Freigabe Product Owner: „Ja“ |
| R4 | **bestanden 20.12.2026**: Vereinssaisons 0, Verknüpfungen 0, Saisons 1 (wie R1), Trigger 3, Funktionen 7, RLS `true`, `authenticated` lesen `true` / anlegen `false`, `anon` lesen `false`, `anon` Funktion `false`; Ledger `20261220195300 e04_paket_1a_club_seasons_prod` nach `20261220175144` |
| R5 | **bestanden 20.12.2026**: Product Owner hat in der PROD-App eine Mannschaft bearbeitet und gespeichert und die Vorschau einer Wiederherstellung geöffnet (nicht ausgeführt); beides ohne Fehler |
