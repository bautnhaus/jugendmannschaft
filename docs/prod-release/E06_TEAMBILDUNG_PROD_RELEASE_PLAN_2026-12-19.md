# E06 Teambildung „Gleich stark“ / „Nach Stärke“ – PROD-Release-Plan

- **Stand:** 19.12.2026
- **Status:** freigegeben 19.12.2026. abgeschlossen 19.12.2026. R1 bis R5 erledigt, in PROD. Jeder Schritt braucht eine eigene Freigabe des Product Owners.
- **PROD-Projekt:** `qdugtpzgefpswnnqbusd`. DEV: `pzazqvvoruqnqhcorbwx`.
- **Grundlage:** `docs/E06_ANFORDERUNG_TEAMBILDUNG_NACH_STAERKE.md` (§7 UI, §8 Umsetzung, §9 DEV-Praxistest), `docs/SUPABASE_CHANGE_CONTROL.md`. Aufbau wie `E22_BENACHRICHTIGUNGEN_PROD_RELEASE_PLAN_2026-12-17.md`.

## 1. Umfang

| Teil | Inhalt | Wirkung für Nutzer |
|---|---|---|
| Datenbank | Neue Tabelle `public.team_formation_modes` mit RLS (8 Policies wie bei den Teamzuordnungen). Keine Änderung an bestehenden Tabellen, Daten, Funktionen oder Triggern | keine |
| App | `index.html` (Commit `c9d4a9f`): Auswahl „Einteilung“ im Dialog „Wie viele Teams?“, Einteilung „Nach Stärke“, Speichern der Einteilungsart, Hinweise über den Teams | Neue Auswahl im Training und am Spieltag; „Gleich stark“ bleibt Standard und unverändert |

**Reihenfolge:** erst die Datenbank, dann die App. Die App ohne Tabelle lädt zwar (Lesefehler wird abgefangen, es gilt „Gleich stark“), meldet aber beim Teams bilden einen Fehler. Die Tabelle ohne App ist unschädlich.

**Nicht Teil:** Backup und Wiederherstellung (T-10, bekannte Lücke für AP-BR02), „ein Torwart je Team“ (eigener E06-Punkt).

## 2. DEV-Nachweise

| Nachweis | Ergebnis |
|---|---|
| Datenbank DEV | DB-MIG-2026-E06-TF1, Ledger `20261219124200`, Nachkontrolle bestanden |
| Lokaler SQL-Test | `tools/e06-local-sql/`, 12/12 OK, Rückweg geprüft |
| Frontend-Prüfung ohne Datenbank | `tools/e06-frontend-check/check.cjs`, 21/21 OK |
| DEV-Praxistest iPhone | bestanden 19.12.2026 (Product Owner: „alles OK“), AK-01 bis AK-11 |

## 3. Schritt R0 – Quellen für PROD

PROD-Dateien als Kopie der in DEV ausgeführten Dateien. Nur der Kopf nennt PROD; der Rumpf ab `begin;` ist byte-gleich (md5 Rumpf DEV = PROD).

| Datei | md5 Datei | md5 Rumpf (= DEV) |
|---|---|---|
| `supabase/migrations/20261219200000_e06_team_formation_modes_prod.sql` | `f548a4f5de5eab90bdcf6f2feb93db07` | `ce3d37de744314922a8b6ff7b63e8f26` |
| `supabase/rollback/20261219200000_e06_team_formation_modes_prod_rollback.sql` | `dbe1b0392aac545fd42ccda20297a25f` | `9e46a2bb218163f637aa8343c33761bd` |

## 4. Schritt R1 – PROD-Vorprüfung (nur lesend)

Zweck: bestätigen, dass PROD dieselben Voraussetzungen hat wie DEV. Nur Systemkatalog, keine Personendaten. Abweichung = Haltepunkt.

```sql
-- E06 R1 · NUR LESEN · PROD (qdugtpzgefpswnnqbusd)
select
  to_regclass('public.team_formation_modes')                                   as tabelle_vorhanden,      -- erwartet null
  (select string_agg(table_name||'.id:'||data_type, ', ' order by table_name) from information_schema.columns
     where table_schema='public' and column_name='id' and table_name in ('trainings','matchdays')) as id_typen, -- erwartet uuid
  (select count(*) from information_schema.tables where table_schema='public' and table_name='global_user_roles') as global_user_roles, -- erwartet 1
  (select string_agg(p.proname||'('||pg_get_function_identity_arguments(p.oid)||')', ', ' order by 1)
     from pg_proc p join pg_namespace n on n.oid=p.pronamespace
    where n.nspname='public' and p.proname in ('is_team_member','has_selected_team_context')) as hilfsfunktionen, -- erwartet beide mit (p_team_id uuid)
  (select count(*) from pg_policy where polrelid in ('public.training_players'::regclass,'public.matchday_players'::regclass)) as policies_teamzuordnungen, -- DEV: 16
  (select count(*) from pg_available_extensions where name='pgcrypto' and installed_version is not null)
    + (select count(*) from pg_proc where proname='gen_random_uuid') as gen_random_uuid,  -- erwartet > 0
  (select max(version) from supabase_migrations.schema_migrations)               as letzte_ledger_version;
```

## 5. Schritt R2 – Sicherung

Vor R3 ein frisches Backup der PROD-Mannschaften über die App („Daten & Sicherung“ → „Backup erstellen“). E06 ändert keine bestehenden Daten; die Sicherung ist reine Vorsicht.

## 6. Schritt R3 – Datenbank in PROD

- `apply_migration`, Name `e06_team_formation_modes_prod`, Inhalt = PROD-Datei unverändert.
- Nachkontrolle (lesend): Tabelle vorhanden, RLS an, 8 Policies, 0 Zeilen, `anon` ohne Rechte, Ledger-Eintrag; dieselbe Abfrage wie in DEV.
- Dokumentation: `DB_MIGRATION_LOG.md` (DB-MIG-2026-E06-TF1-PROD) und `DB_CHANGELOG.md`.

## 7. Schritt R4 – App in PROD veröffentlichen

- Unmittelbar davor `main..develop` prüfen. Erwartet (Stand 19.12.2026): einziger App-Commit an `index.html` ist `c9d4a9f`; alle übrigen Commits sind Dokumentation, Werkzeuge und die E06-Migrationsdateien. Kommt ein weiterer App-Commit dazu (z. B. aus dem E21-Chat), wird er vorher bewertet.
- Ablauf „Deploy PROD“ (`workflow_dispatch`) auf dem geprüften `develop`-Stand; `main` wird per Fast-Forward nachgestellt.
- Rückweg vorher festhalten: „Rollback PROD“ mit Vorgabe `e0db215` (heutiger Stand von `main`).

## 8. Schritt R5 – Sichtprüfung in PROD (iPhone, Testverein)

Nur im Testverein bzw. in der Testmannschaft, nicht im Produktivverein.
1. Training → Teams → „Teams bilden“: Auswahl „Einteilung“, „Gleich stark“ vorausgewählt.
2. „Nach Stärke“, 2 Teams: Hinweis „Nach Stärke eingeteilt.“, Team 1 am stärksten.
3. App schließen und neu öffnen: Hinweis bleibt.
4. Spieltag: dasselbe mit „Nach Stärke“; Hinweis sichtbar.
5. Hell und dunkel ansehen.

## 9. Rückweg

In umgekehrter Reihenfolge, jeweils nur nach Freigabe:
1. App: „Rollback PROD“ auf `e0db215` (früherer App-Stand; `main`, `develop` und Datenbank bleiben unverändert). Danach gibt es die Auswahl nicht mehr; gebildete Teams bleiben.
2. Datenbank: Rückweg-Datei (entfernt nur `team_formation_modes`; die gespeicherten Einteilungsarten gehen verloren, die Teams bleiben).

## 10. Nach dem Release

- ~~Spezifikation und Release Notes auf „in PROD“ setzen~~ – erledigt 19.12.2026.
- Offen für später: Einteilungsart in Backup/Wiederherstellung (AP-BR02), „ein Torwart je Team“ (E06).

## 11. Freigaben

| Schritt | Freigabe |
|---|---|
| Plan | freigegeben 19.12.2026 („Ja“) |
| R0 PROD-Dateien erstellen und pushen | erstellt 19.12.2026 |
| R1 PROD-Vorprüfung (lesend) | **bestanden 19.12.2026** (DB-READ-2026-12-19-03): Tabelle fehlt, Voraussetzungen wie DEV, letzte Ledger-Version `20261218203749` |
| R2 Sicherung erstellt | erledigt 19.12.2026 (Product Owner: „Backup ist erstellt“) |
| R3 Datenbank in PROD | **ausgeführt 19.12.2026** ohne Abweichung (DB-MIG-2026-E06-TF1-PROD, Ledger `20261219150025`) |
| R4 Deploy PROD | **erledigt 19.12.2026 16:25** (Lauf „Deploy PROD“ #35, grün, Stand `0c3dd02`; `main` = `develop` = `0c3dd02`). Vorher geprüft: einziger App-Commit seit `e0db215` ist `c9d4a9f`. Rückweg: „Rollback PROD“ auf `e0db215` |
| R5 Sichtprüfung | **bestanden 19.12.2026** (Product Owner: „R5 bestanden“), im Testverein auf dem iPhone. **E06 Teambildung ist damit in PROD abgeschlossen.** |
