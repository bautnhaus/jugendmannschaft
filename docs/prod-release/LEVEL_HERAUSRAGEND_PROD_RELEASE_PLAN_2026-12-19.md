# Level-Stufe „Herausragend“ (5 Sterne) – PROD-Release-Plan

- **Stand:** 19.12.2026
- **Status:** abgeschlossen 19.12.2026. R0 bis R5 erledigt, in PROD (zusammen mit E-34). Jeder Schritt braucht eine eigene Freigabe des Product Owners.
- **PROD-Projekt:** `qdugtpzgefpswnnqbusd`. DEV: `pzazqvvoruqnqhcorbwx`.
- **Grundlage:** DB-MIG-2026-LVL5 und DB-MIG-2026-LVL5B in `DB_MIGRATION_LOG.md`. Aufbau wie `E06_TEAMBILDUNG_PROD_RELEASE_PLAN_2026-12-19.md`.

## 1. Umfang

| Teil | Inhalt | Wirkung für Nutzer |
|---|---|---|
| Datenbank 1 | Prüfregel `players_level_check` erlaubt zusätzlich `'Herausragend'` | keine |
| Datenbank 2 | Funktion `save_player_with_positions`: nur die Level-Liste um `'Herausragend'` ergänzt, sonst unverändert. **Die PROD-Funktion weicht von DEV ab** (strengere Prüfung für Superadmins); die Migration nimmt deshalb den PROD-Text aus der Datenbank und ersetzt nur die Liste | keine |
| App | `index.html` (Commit `23c8176`): fünfte Stufe „Herausragend“, Sterne-Anzeige mit 5 Sternen, Gewicht 5 in Teambildung und Sortierung | Neue Auswahl im Spielerformular; alle Spieler sehen 5 Sterne statt 4 (ein Profi hat 4 von 5 gefüllt) |

**Benennung:** Die erlaubten Level stehen an drei Stellen und lauten überall gleich: Prüfregel, Funktion, App (`LEVELS`).

**Reihenfolge:** erst beide Datenbank-Teile, dann die App. Die App ohne Datenbank meldet beim Speichern von „Herausragend“ „Ungültiges Level“ (so in DEV passiert). Die Datenbank ohne App ist unschädlich.

## 2. DEV-Nachweise

| Nachweis | Ergebnis |
|---|---|
| Datenbank 1 DEV | DB-MIG-2026-LVL5, Ledger `20261219195216`, Nachkontrolle bestanden, Daten unverändert |
| Datenbank 2 DEV | DB-MIG-2026-LVL5B, Ledger `20261219195954`, Nachkontrolle bestanden |
| Lokale SQL-Tests | PostgreSQL 16, Wegwerf-Datenbank: beide Migrationen und beide Rückwege geprüft |
| Frontend-Prüfung | `tools/e06-frontend-check/check.cjs` mit 5 Stufen: alle OK; Ansicht 360 px hell/dunkel ohne Abschneiden |
| DEV-Praxistest iPhone | bestanden 19.12.2026 (Product Owner: „Klappt jetzt“) |

## 3. Schritt R0 – Quellen für PROD

Datei 1 ist eine Kopie der in DEV ausgeführten Datei (Rumpf ab `begin;` byte-gleich). **Datei 2 nicht:** Nach R1 neu geschrieben (siehe §4a), weil die PROD-Funktion von DEV abweicht.

| Datei | md5 Datei | md5 Rumpf (= DEV) |
|---|---|---|
| `supabase/migrations/20261219230000_players_level_herausragend_prod.sql` | `9db798d40c9245fb095412b5285bc9a8` | `0cb415104f6be859664f44569513330c` |
| `supabase/migrations/20261219230100_save_player_level_herausragend_prod.sql` | `249c35b6354a4eeb395f0f36bf6feb50` | eigene PROD-Fassung (§4a) |
| `supabase/rollback/20261219230000_players_level_herausragend_prod_rollback.sql` | `a858e0e28f64a9976165d0d93bba6b52` | `960eb9f6bedf039246773eee8f661542` |
| `supabase/rollback/20261219230100_save_player_level_herausragend_prod_rollback.sql` | `8e1ec55b5738304d0870c3b26f30428f` | eigene PROD-Fassung (§4a) |

## 4. Schritt R1 – Vorprüfung (nur lesend, PROD und DEV)

Zweck: bestätigen, dass die Funktion in PROD **genau** der Fassung entspricht, die in DEV vor der Änderung lief. Sonst würde die PROD-Datei Unterschiede überschreiben. Nur Systemkatalog, keine Personendaten. Abweichung = Haltepunkt.

Die Abfrage läuft in **beiden** Projekten. Der Prüfwert `fn_md5` ist der md5 des Funktionstexts:
- PROD erwartet `1da9ffc003b209b73da61f8f8c9a5c5b` (alte Fassung, aus der Rückweg-Datei berechnet),
- DEV erwartet `b32fc600a6b637e9350382223162a523` (neue Fassung, aus der Migration berechnet). Stimmt DEV, ist die Berechnung bestätigt.

```sql
-- LVL5 R1 · NUR LESEN · PROD (qdugtpzgefpswnnqbusd) und DEV (pzazqvvoruqnqhcorbwx)
select
  (select pg_get_constraintdef(oid) from pg_constraint
    where conrelid='public.players'::regclass and conname='players_level_check')       as regel,        -- PROD: 4 Stufen
  (select count(*) from pg_proc p join pg_namespace n on n.oid=p.pronamespace
    where n.nspname='public' and p.proname='save_player_with_positions')              as fassungen,    -- 1
  (select md5(pg_get_functiondef(p.oid)) from pg_proc p join pg_namespace n on n.oid=p.pronamespace
    where n.nspname='public' and p.proname='save_player_with_positions')              as fn_md5,       -- siehe oben
  (select string_agg(n.nspname||'.'||p.proname, ', ' order by 1) from pg_proc p join pg_namespace n on n.oid=p.pronamespace
    where n.nspname in ('public','private') and p.prokind='f'
      and pg_get_functiondef(p.oid) ilike '%''Profi''%')                               as funktionen_mit_level_liste, -- nur save_player_with_positions
  has_function_privilege('authenticated','public.save_player_with_positions(uuid,uuid,text,text,text,integer,text,text,text,text,uuid[])','execute') as authenticated_darf, -- true
  has_function_privilege('anon','public.save_player_with_positions(uuid,uuid,text,text,text,integer,text,text,text,text,uuid[])','execute')          as anon_darf,          -- false
  (select count(*) from public.players where level='Herausragend')                     as herausragend_spieler, -- PROD: 0
  (select max(version) from supabase_migrations.schema_migrations)                     as letzte_ledger_version;
```

## 4a. Ergebnis R1 und neue PROD-Datei 2

- **Unterschied PROD zu DEV** (Funktionstext in PROD lesend abgefragt, Freigabe „Ja“): Die PROD-Fassung von `save_player_with_positions` prüft bei Superadmins zusätzlich den gewählten Mannschaftskontext (`has_selected_team_context`, beim Anlegen und beim Bearbeiten) und meldet „Mannschaft fehlt“, wenn keine Mannschaft übergeben wird. Außerdem andere Formatierung, Kommentare und Windows-Zeilenenden. Die DEV-Fassung hätte diese Prüfung in PROD entfernt.
- **Neue PROD-Datei 2:** liest den Funktionstext aus PROD, prüft ihn per md5 (`83284476248d5678df152d2d690ec713`), ersetzt nur die Level-Liste (muss genau einmal vorkommen), legt die Funktion damit neu an und prüft das Ergebnis per md5 (`477e7773ce95a7428b728ea3fb0d3614`). Jede Abweichung bricht ab, ohne etwas zu ändern. Kein abgeschriebener Funktionstext.
- **Rückweg 2:** dasselbe Verfahren rückwärts, Ergebnis wieder `83284476…`.
- **Lokal getestet** (PostgreSQL 16, PROD-Text exakt nachgebaut, md5 `83284476…` bestätigt): Migration ergibt `477e7773…`, „Herausragend“ wird gespeichert, „Weltklasse“ abgelehnt, Kontextprüfung bleibt, Rechte unverändert; zweiter Lauf bricht ab; Rückweg ergibt wieder `83284476…`, zweiter Lauf bricht ab.
- **Nebenbefund DEV:** In DEV fehlt die Kontextprüfung für Superadmins in dieser Funktion (DEV ist weniger streng als PROD). Nicht Teil dieses Releases; eigener Punkt.

## 5. Schritt R2 – Sicherung

Vor R3 ein frisches Backup der PROD-Mannschaften über die App („Daten & Sicherung“ → „Backup erstellen“). Die Änderung lässt alle Daten unverändert; die Sicherung ist reine Vorsicht.

## 6. Schritt R3 – Datenbank in PROD

1. `apply_migration`, Name `players_level_herausragend_prod`, Inhalt = PROD-Datei 1 unverändert.
2. `apply_migration`, Name `save_player_level_herausragend_prod`, Inhalt = PROD-Datei 2 unverändert.
3. Nachkontrolle (lesend): R1-Abfrage erneut. Erwartet: Regel mit 5 Stufen, `fn_md5` = `477e7773ce95a7428b728ea3fb0d3614` (PROD-Text mit neuer Liste, nicht DEV), Rechte unverändert, 2 neue Ledger-Einträge.
4. Dokumentation: `DB_MIGRATION_LOG.md` (DB-MIG-2026-LVL5-PROD, DB-MIG-2026-LVL5B-PROD).

## 7. Schritt R4 – App in PROD veröffentlichen

**Entscheidung vorher nötig (E-34):** „Deploy PROD“ veröffentlicht immer den ganzen `develop`-Stand. Seit dem letzten PROD-Stand (`main` = `0c3dd02`) gibt es auf `develop` **zwei** App-Commits:

| Commit | Inhalt | Stand |
|---|---|---|
| `736f461` (+ Tour-Dateien in `c84eaec`) | E-34 Hinweis „Neu in KADAssist“ auf der Startseite mit Tour Teambildung (anderer Chat) | in DEV, Prüfung auf dem iPhone laut `ENTSCHEIDUNGEN.md` noch offen |
| `23c8176` | Level „Herausragend“ | in DEV geprüft |

Möglichkeiten:
- **A (empfohlen):** E-34 vorher in DEV auf dem iPhone prüfen und beide zusammen veröffentlichen. Die Tour zur Teambildung passt ohnehin zur gerade veröffentlichten E06.
- **B:** E-34 bewusst ungeprüft mitnehmen.
- **C:** Nur „Herausragend“ veröffentlichen. Das geht mit dem heutigen Ablauf nicht ohne Weiteres (eigener Release-Stand nötig) und ist mehr Aufwand und Risiko.

Ablauf danach:
- Unmittelbar davor `main..develop` prüfen. Kommt ein weiterer App-Commit dazu, wird er vorher bewertet.
- Ablauf „Deploy PROD“ (`workflow_dispatch`) auf dem geprüften `develop`-Stand; `main` wird per Fast-Forward nachgestellt.
- Rückweg vorher festhalten: „Rollback PROD“ mit Vorgabe `0c3dd02` (heutiger Stand von `main`).

## 8. Schritt R5 – Sichtprüfung in PROD (iPhone, Testverein)

Nur im Testverein bzw. in der Testmannschaft, nicht im Produktivverein.
1. Spieler öffnen → Bearbeiten: fünf Stufen, „Herausragend“ mit 5 Sternen.
2. „Herausragend“ speichern: kein Fehler, Spielerliste und Spielerkarte zeigen 5 Sterne.
3. Training → „Teams bilden“ → „Nach Stärke“: der Spieler landet in Team 1.
4. Danach den Testspieler wieder auf sein altes Level setzen.
5. Hell und dunkel ansehen.

## 9. Rückweg

In umgekehrter Reihenfolge, jeweils nur nach Freigabe:
1. App: „Rollback PROD“ auf `0c3dd02`. Danach zeigt die App wieder 4 Sterne; ein Spieler mit „Herausragend“ würde ohne Sterne und Level-Farbe angezeigt. Deshalb vorher solche Spieler auf eine andere Stufe setzen.
2. Funktion: Rückweg-Datei 2 (alte Level-Liste, keine Datenänderung).
3. Prüfregel: Rückweg-Datei 1 (bricht ab, solange Spieler „Herausragend“ haben; ändert keine Daten).

## 10. Freigaben

| Schritt | Freigabe |
|---|---|
| Plan | freigegeben 19.12.2026 („A und ja“) |
| R0 PROD-Dateien erstellen und pushen | erstellt und gepusht 19.12.2026 |
| R1 Vorprüfung (lesend, PROD und DEV) | ausgeführt 19.12.2026 (DB-READ-2026-12-19-LVL5-R1). **Haltepunkt:** PROD-Funktion weicht ab (`fn_md5` `83284476248d5678df152d2d690ec713` statt `1da9ffc003b209b73da61f8f8c9a5c5b`). DEV-Gegenprobe `b32fc600a6b637e9350382223162a523` = erwartet (Berechnung bestätigt). Sonst wie erwartet: PROD-Regel 4 Stufen, 1 Fassung, einzige Funktion mit Level-Liste ist `save_player_with_positions`, `authenticated` darf, `anon` nicht, 0 Spieler „Herausragend“, letzte Ledger-Version `20261219150025`. Unterschied geklärt (§4a), PROD-Datei 2 neu geschrieben und lokal getestet |
| R2 Sicherung erstellt | erledigt 19.12.2026 (Product Owner: „Backup ist erstellt“) |
| R3 Datenbank in PROD | **ausgeführt 19.12.2026** ohne Abweichung (DB-MIG-2026-LVL5-PROD Ledger `20261219201158`, DB-MIG-2026-LVL5B-PROD Ledger `20261219201235`); Nachkontrolle bestanden, `fn_md5` `477e7773…`, Kontextprüfung erhalten |
| E-34 Entscheidung (A/B/C) | **A** (19.12.2026): E-34 vorher in DEV auf dem iPhone prüfen, dann beides zusammen veröffentlichen |
| Tour-Bilder mit 5 Sternen | neu erzeugt 19.12.2026 (`coach.cjs` + `build_tour.py`): Bilder 4–7 geändert, 1–3 und Tour-Seite unverändert; `tools/e34-check` 56/56 OK, E06-Prüfung OK |
| R4 Deploy PROD | **erledigt 19.12.2026 21:18** (Lauf „Deploy PROD“ #36, grün, Stand `e49eb97`; `main` = `e49eb97`). Vorher geprüft: App-/Tour-Commits seit `0c3dd02` nur `736f461`, `c84eaec` (E-34), `23c8176` (Herausragend), `e49eb97` (Tour-Bilder). Rückweg: „Rollback PROD“ auf `0c3dd02` |
| R5 Sichtprüfung | **bestanden 19.12.2026** (Product Owner: „R5 bestanden“), im Testverein auf dem iPhone, einschließlich E-34 Hinweis und Tour. **Level „Herausragend“ ist damit in PROD abgeschlossen.** |

## 11. Offen für später

- **DEV angleichen:** In DEV fehlt in `save_player_with_positions` die Prüfung des Mannschaftskontexts für Superadmins, die PROD hat (§4a). Eigener Punkt, mit eigener Freigabe.
- **Weitere Stufe:** an drei Stellen mit demselben Wort ergänzen: Prüfregel `players_level_check`, Funktion `save_player_with_positions`, App (`LEVELS`). Vorher in DEV **und** PROD den Funktionstext lesen, weil beide abweichen können.
