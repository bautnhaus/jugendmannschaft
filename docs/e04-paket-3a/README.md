# E04 Paket 3a – SQL-Entwurf „Saisonverwaltung im Verein und Überführung“

- **Status:** Entwurf. Lokal (PostgreSQL 16) grün am 22.12.2026 in beiden Varianten (`is_team_member` wie DEV und wie PROD): alle Ablaufschritte und 49 Einzelprüfungen. CI (PostgreSQL 17.6) grün am 23.12.2026 in beiden Varianten (Lauf 51353979258). **In DEV ausgeführt am 23.12.2026 (Ledger `20261223153513`, DB-MIG-2026-E04-3A). PROD nicht ausgeführt.**
- **Grundlage:** `docs/E04_TECHNIKKONZEPT_PAKET_3_UEBERFUEHRUNG.md` (Abschnitte 3, 5, 6; Entscheidungen T-14 bis T-17). Setzt Paket 1a und 2a voraus.
- **Ohne Wirkung für Nutzer**, solange niemand die neuen Funktionen aufruft (die App folgt mit 3b). Verändert keine bestehende Zeile (Prüfsummen im Postflight). Einzige sofort wirksame Regel: Löschschutz 3.6 (siehe unten).

## Dateien

| Datei | md5 | Zweck |
|---|---|---|
| `migration_draft.sql` | `cdabc9b9bd387276ba5975a1987dd3e6` | Funktionen, Protokoll, Löschschutz, Pre-/Postflight |
| `rollback_draft.sql` | `db55288fefa2bda97a7d1436ee851d28` | Rückweg des Pakets; verweigert, sobald eine Überführung protokolliert ist |
| `test/fixture_3a.sql` | `ed1e98672fd6f0826e027b06b4965170` | Ergänzung der Fixtures aus 1a/2a: E05-Tabellen, Vereine C, D, E |
| `test/assertions.sql` | `2d74bede4da4fa1a946a42b476253b93` | 49 Prüfungen |
| `test/run.sh` | `afd89ac89d14b7602f2258ab4ad27810` | Ablauf inkl. Rückweg, gleichzeitiger Überführung, Löschschutz |
| `.github/workflows/e04-paket-3a-ci.yml` | – | CI auf PostgreSQL 17.6, beide Varianten |

## Was die Migration anlegt

| Funktion | Für wen | Inhalt |
|---|---|---|
| `e04_create_club_season(club, name, start, end)` | Vereinsadmin, Superadmin im Vereinskontext | Anlegen; EA413 Name doppelt, EA407 Überschneidung |
| `e04_update_club_season(id, name, start, end)` | ebenso | nur offene Saison (EA409); alle Termine bleiben darin (EA408, R-07); Name und Zeitraum gehen an die Mannschaftssaisons (T-17); Namenskonflikt EA405 |
| `e04_delete_club_season(id)` | ebenso | nur offene, nie benutzte Saison (EA409, EA410) |
| `e04_club_season_hints(club)` | ebenso | Codes `not_migrated`, `season_ending` (≤ 30 Tage, keine Folgesaison), `no_current_season`; Texte in der App (3b) |
| `e04_migration_preview(club)` | ebenso | nur lesend: Vereinssaisons, Mannschaftssaisons mit Zahlen und Ziel, neue Mannschaftssaisons, Termine ohne Saison, E05-Konflikte, Vorschlag aus dem Altbestand, Prüfwert |
| `e04_migrate_club(club, prüfwert)` | ebenso | ganz oder gar nicht; EA412 bei Änderung seit der Vorschau, EA411 Termine ohne Saison (T-14), EA414 E05-Konflikt; Protokoll in `e04_club_migration_log` |
| `e04_revert_club_migration(club)` | **niemand** (nur wir per freigegebenem SQL) | stellt den protokollierten Stand wieder her (T-16); verweigert bei neuen Terminen, Karten, Sperren oder Abschlüssen an neu entstandenen Saisons |
| Trigger `e04_seasons_linked_delete_guard` | alle Vereine | zugeordnete Mannschaftssaison nicht direkt löschbar (3.6, EA406); Löschen der Mannschaft bleibt möglich |

Interne Hilfen ohne Recht für Nutzer: `e04_require_club_manager`, `e04_today`, `e04_check_club_season`, `e04_migration_plan`, `e04_active_after`.

Zuordnung bei der Überführung: je Mannschaftssaison zuerst gleicher Name, dann gleicher Name ohne Groß-/Kleinschreibung, sonst die Vereinssaison mit den meisten ihrer Termine; je Mannschaft und Vereinssaison höchstens eine. „Aktiv“ nach Konzept 3.5.

## Plan für DEV (je Schritt eigene Freigabe) – erledigt 23.12.2026, Schritte 1–3 ✅ (DB-READ-2026-12-23-E04-13, DB-MIG-2026-E04-3A)

Zielumgebung: Supabase DEV `pzazqvvoruqnqhcorbwx`. PROD bleibt unberührt.

1. **Lesende Vorprüfung** (SQL unten): 1a und 2a vollständig, 3a noch nicht vorhanden, E05-Spalten wie erwartet; Bestand an zugeordneten Mannschaftssaisons (wen der Löschschutz 3.6 sofort betrifft); überführte Vereine (erwartet: nur IR). Abbruch, wenn etwas abweicht.
2. **Migration in DEV** mit `apply_migration`, Name `e04_paket_3a_club_season_admin_dev`, Inhalt = `migration_draft.sql` unverändert (md5 oben). Danach Ablage unter `supabase/migrations/<Ledger>_e04_paket_3a_club_season_admin_dev.sql` und `supabase/rollback/…_rollback.sql`, Eintrag `DB-MIG-2026-E04-3A` in `DB_MIGRATION_LOG.md`.
3. **Lesende Nachkontrolle:** neue Funktionen und Trigger vorhanden; Rechte (`authenticated` ja, `anon` nein, Rücknahme und interner Plan niemand, Protokoll nicht lesbar); Protokoll leer; Saisons, Vereinssaisons, Trainings, Spieltage und Kennzeichen unverändert (Zahlen wie in Schritt 1).
4. **Dokumentation:** Status hier, im Technikkonzept und im Backlog.

Nicht Teil dieses Schritts: eine Überführung in DEV. IR ist seit 2b ohne Protokoll überführt; für IR gibt es daher keine Rücknahme über 3a (bleibt wie in DB-DATA-2026-E04-2B-DEV beschrieben). Die erste Überführung mit der App folgt in 3b (DEV-Testverein) und 3c (PROD).

### SQL Schritt 1 (nur lesend)

```sql
select jsonb_build_object(
  'paket_1a_2a_vollstaendig',
     to_regclass('public.club_seasons') is not null
     and to_regclass('public.club_season_migration') is not null
     and to_regclass('public.e04_season_tx') is not null
     and to_regprocedure('public.e04_ensure_team_season(uuid,uuid)') is not null
     and to_regprocedure('public.e04_club_is_migrated(uuid)') is not null
     and to_regprocedure('public.e04_internal_in_progress()') is not null
     and to_regprocedure('public.can_manage_club_context(uuid)') is not null
     and exists (select 1 from pg_trigger where tgname = 'e04_seasons_migrated_guard'),
  'paket_3a_vorhanden',
     to_regclass('public.e04_club_migration_log') is not null
     or exists (select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace
                 where n.nspname = 'public' and p.proname in
                   ('e04_create_club_season','e04_update_club_season','e04_delete_club_season',
                    'e04_club_season_hints','e04_migration_preview','e04_migrate_club',
                    'e04_revert_club_migration','e04_migration_plan','e04_active_after',
                    'e04_require_club_manager','e04_today','e04_check_club_season',
                    'e04_seasons_linked_delete_guard'))
     or exists (select 1 from pg_trigger where tgname = 'e04_seasons_linked_delete_guard'),
  'e05_spalten_gefunden',
     (select count(*) from information_schema.columns where table_schema = 'public' and (table_name, column_name) in (
        ('training_behavior_events','season_id'), ('training_behavior_events','training_id'), ('training_behavior_events','team_id'),
        ('training_suspensions','season_id'), ('training_suspensions','intended_matchday_id'),
        ('training_suspensions','served_matchday_id'), ('training_suspensions','team_id'),
        ('matchday_early_suspension_resets','season_id'), ('matchday_early_suspension_resets','matchday_id'),
        ('matchday_early_suspension_resets','team_id'), ('team_season_closure_audit','season_id'))),
  'ueberfuehrte_vereine',
     (select coalesce(jsonb_agg(coalesce(c.short_name, c.name) order by coalesce(c.short_name, c.name)), '[]'::jsonb)
        from public.club_season_migration m join public.clubs c on c.id = m.club_id),
  'zugeordnete_mannschaftssaisons_je_verein',
     (select coalesce(jsonb_object_agg(x.verein, x.n), '{}'::jsonb) from (
        select coalesce(c.short_name, c.name) as verein, count(*) as n from public.seasons s
          join public.teams t on t.id = s.team_id join public.clubs c on c.id = t.club_id
         where s.club_season_id is not null group by 1) x),
  'anzahl', jsonb_build_object(
     'club_seasons', (select count(*) from public.club_seasons),
     'seasons', (select count(*) from public.seasons),
     'trainings', (select count(*) from public.trainings),
     'matchdays', (select count(*) from public.matchdays),
     'club_season_migration', (select count(*) from public.club_season_migration))
) as ergebnis;
```

Erwartet: `paket_1a_2a_vollstaendig` = true, `paket_3a_vorhanden` = false, `e05_spalten_gefunden` = 11, `ueberfuehrte_vereine` = `["IR"]`, zugeordnete Mannschaftssaisons nur bei IR.

## Rückweg

`rollback_draft.sql` verweigert, sobald im Protokoll eine Überführung steht (dann zuerst `e04_revert_club_migration` je Verein, ebenfalls nur mit Freigabe). Sonst entfernt er alle Objekte aus 3a; Paket 1a/2a und angelegte Vereinssaisons bleiben.
