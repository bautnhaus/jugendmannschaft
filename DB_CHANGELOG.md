# Jugendmannschaft – Datenbankänderungs- und Verifikationsprotokoll

**Stand:** 04.11.2026  
**Geltungsbereich:** Dokumentierte Änderungen und Prüfungen in Supabase DEV und PROD; die jeweilige Umgebung und Nachweisgrenze sind pro Eintrag maßgeblich.  
**Führende Fassung:** Branch `develop`. Dieses Dokument beschreibt Datenbankobjekte, historische Änderungen und Verifikationsbefunde; es ist kein vollständiges Ausführungsjournal. Jede tatsächlich ausgeführte schreibende SQL-Anweisung – auch manuell im Supabase SQL Editor und unabhängig davon, ob eine Migrationsdatei existiert – muss zusätzlich mit eigenem Ausführungsnachweis in `DB_MIGRATION_LOG.md` erfasst werden. DEV und PROD sind getrennt zu dokumentieren. Dieses Protokoll ist kein Live-Schema-Dump und ersetzt weder Originalmigrationen noch aktuelle Abfragen der Zielumgebung.

**Historischer Ausgangsstand:** 09.10.2026  
**Umgebung:** Supabase DEV  
**Zweck:** Dokumentation des nachweislich abgeglichenen DEV-Bestands als Grundlage für einen späteren kontrollierten PROD-Rollout. Dieses Protokoll dokumentiert die bekannten DEV-Änderungen bis 09.10.2026; es ist kein vollständiger Schema-, RLS- oder Policy-Abgleich.

## DB-DEV-001 – Schutz des letzten Administrators (E16.2)

- **Status:** In DEV implementiert und funktional getestet.
- **Tabelle:** `public.team_members`
- **Funktion:** `public.prevent_last_team_admin_removal()`
- **Trigger:** `prevent_last_team_admin_removal`
- **Ereignisse:** `AFTER DELETE OR UPDATE`, je Zeile
- **Triggertyp:** Constraint-Trigger, `DEFERRABLE INITIALLY DEFERRED`
- **Aktivierung:** aktiv (`tgenabled = 'O'`, immer aktiviert)
- **Funktion:** `SECURITY DEFINER`, `search_path` = `pg_catalog, public`
- **Rechte:** EXECUTE für `PUBLIC`, `anon` und `authenticated` nicht gewährt. ACL bestätigt EXECUTE für `postgres` und `service_role`.

### Zweck und Funktionsweise

Die Datenbank verhindert, dass die letzte Admin-Mitgliedschaft eines bestehenden Teams gelöscht oder herabgestuft wird. Die Regel ist unabhängig von Frontend-Prüfungen. Nicht-Admin-Mitgliedschaften werden nicht geprüft. Bei einem UPDATE, bei dem dieselbe Mitgliedschaft im selben Team Admin bleibt, wird die Prüfung übersprungen. Die Funktion sperrt die Teamzeile mit `FOR UPDATE`, prüft, ob das Team noch existiert, und lässt eine vollständige Teamlöschung zu. Andernfalls prüft sie, ob am Transaktionsende noch mindestens ein Admin vorhanden ist. Falls nicht, löst sie eine Exception mit SQLSTATE `23514` und folgender Meldung aus:

> Die letzte Admin-Mitgliedschaft einer Mannschaft kann nicht entfernt oder herabgestuft werden.

### In DEV ausgelesene Triggerdefinition

```sql
CREATE CONSTRAINT TRIGGER prevent_last_team_admin_removal
AFTER DELETE OR UPDATE ON public.team_members
DEFERRABLE INITIALLY DEFERRED
FOR EACH ROW
EXECUTE FUNCTION prevent_last_team_admin_removal();
```

### In DEV ausgelesene Funktionsdefinition

```sql
CREATE OR REPLACE FUNCTION public.prevent_last_team_admin_removal()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public'
AS $function$
DECLARE
    v_team_exists boolean;
    v_admin_exists boolean;
BEGIN
    IF OLD.role IS DISTINCT FROM 'admin' THEN
        RETURN NULL;
    END IF;

    IF TG_OP = 'UPDATE'
       AND NEW.role = 'admin'
       AND NEW.team_id = OLD.team_id THEN
        RETURN NULL;
    END IF;

    PERFORM 1
    FROM public.teams
    WHERE id = OLD.team_id
    FOR UPDATE;
    v_team_exists := FOUND;

    IF NOT v_team_exists THEN
        RETURN NULL;
    END IF;

    SELECT EXISTS (
        SELECT 1
        FROM public.team_members
        WHERE team_id = OLD.team_id
          AND role = 'admin'
    )
    INTO v_admin_exists;

    IF NOT v_admin_exists THEN
        RAISE EXCEPTION
            'Die letzte Admin-Mitgliedschaft einer Mannschaft kann nicht entfernt oder herabgestuft werden.'
            USING ERRCODE = '23514';
    END IF;
    RETURN NULL;
END;
$function$;
```

### Verifikation und Testumfang

1. `pg_get_functiondef()` bestätigte die Funktionsdefinition.
2. Die Triggerabfrage bestätigte `AFTER DELETE OR UPDATE`, Constraint-Trigger, `DEFERRABLE`, `INITIALLY DEFERRED` und Aktivierung `O`.
3. Die Rechteabfrage bestätigte `SECURITY DEFINER`, keine EXECUTE-Rechte für `PUBLIC`, `anon` und `authenticated`; die ACL zeigte `postgres=X/postgres` und `service_role=X/postgres`.
4. Ein realer Löschversuch des einzigen Admin-Kontos über die DEV-App wurde mit der erwarteten Meldung abgewiesen.
5. Die anschließende Kontrolle bestätigte, dass alle drei Teammitgliedschaften erhalten blieben; Testrollen wurden wieder auf zwei Admins und einen Trainer gesetzt.
6. Ein gesonderter Parallelitätstest mit gleichzeitig laufenden Transaktionen wurde **nicht** durchgeführt. Die `FOR UPDATE`-Sperre ist vorhanden, ihre Wirkung unter tatsächlicher Konkurrenz ist aber nicht separat nachgewiesen.

**PROD:** Nicht übertragen. Vor einem Rollout sind Funktions-, Trigger-, Rechte- und Schema-Bestand in PROD separat zu prüfen. Diese Dokumentation ist ein Bestandsnachweis, keine freigegebene ausführbare Migration. Eine spätere Migration benötigt Review, DEV-Abgleich und ausdrückliche Freigabe.

## DB-DEV-002 – Erweiterung der Spielerstammdaten (E03)

- **Umgebung:** DEV
- **Status:** Spalten und Constraints direkt in DEV abgefragt
- **Tabelle:** `public.players`
- **Felder:** `birth_year` (Geburtsjahr, kein vollständiges Geburtsdatum) und `preferred_foot` (bevorzugter Fuß)
- **PROD:** Separat zu prüfen; keine PROD-Migration bestätigt.

### Tatsächliche Spaltenstruktur aus DEV

| Spalte | Datentyp | NULL erlaubt | Standardwert |
|---|---|---|---|
| `id` | `uuid` | Nein | `gen_random_uuid()` |
| `team_id` | `uuid` | Nein | keiner |
| `name` | `text` | Nein | keiner |
| `level` | `text` | Ja | keiner |
| `active` | `boolean` | Nein | `true` |
| `created_at` | `timestamp with time zone` | Nein | `now()` |
| `updated_at` | `timestamp with time zone` | Nein | `now()` |
| `photo_data` | `text` | Ja | keiner |
| `first_name` | `text` | Ja | keiner |
| `last_name` | `text` | Ja | keiner |
| `notes` | `text` | Ja | `''::text` |
| `birth_year` | `integer` | Ja | keiner |
| `preferred_foot` | `text` | Ja | keiner |

### Tatsächliche Constraints aus DEV

| Constraint | Typ | Regel |
|---|---|---|
| `players_birth_year_check` | CHECK | `birth_year IS NULL OR (birth_year >= 1900 AND birth_year <= EXTRACT(year FROM CURRENT_DATE)::integer)` |
| `players_level_check` | CHECK | `level IS NULL OR level = ANY (ARRAY['Einsteiger', 'Fortgeschritten', 'Stark', 'Profi'])` |
| `players_preferred_foot_check` | CHECK | `preferred_foot IS NULL OR preferred_foot = ANY (ARRAY['links', 'rechts', 'beidfüßig'])` |
| `players_team_id_fkey` | FOREIGN KEY | `team_id` → `teams(id) ON DELETE CASCADE` |
| `players_pkey` | PRIMARY KEY | `PRIMARY KEY (id)` |

Die verbindliche Level-Reihenfolge ist **Einsteiger → Fortgeschritten → Stark → Profi**. Diese Begriffe entsprechen der vom Nutzer bestätigten Frontend-Terminologie und dem in DEV ausgelesenen CHECK-Constraint. Eine Datenbankänderung der Level-Bezeichnungen ist daher nicht erforderlich. Die vollständige Prüfung aller Frontend-Verwendungen wurde in diesem Schritt nicht wiederholt.

### Nachweisgrenze

Spalten und Constraints sind als aktueller DEV-Bestand ausgelesen. Die historische Reihenfolge und der exakte DDL-Text der ursprünglichen E03-Migrationen sind damit nicht rekonstruiert. Dieser Abschnitt ist daher ein Bestandsnachweis, kein ausführbares SQL-Migrationsskript. Vor einer PROD-Übernahme sind historische Änderungen soweit verfügbar zu rekonstruieren und DEV und PROD separat abzugleichen.

## Änderungsregister

| ID | Änderung | Umgebung | Status | PROD |
|---|---|---|---|---|
| DB-DEV-001 | Letzten Team-Admin gegen Entfernen/Herabstufen absichern (E16.2) | DEV | Implementiert und funktional getestet; Parallelitätstest offen | Nicht übertragen |
| DB-DEV-002 | Spielerprofil um Geburtsjahr und bevorzugten Fuß erweitert (E03); Spalten und Constraints abgeglichen | DEV | Bestandsdefinitionen abgefragt; historische Migration nicht vollständig rekonstruiert | Separat zu prüfen |

## Pflegekonvention

Jede Datenbankänderung erhält eine eindeutige ID, Datum, Umgebung, betroffene Objekte, Zweck, versioniertes SQL, Ausführungsergebnis, Tests und Rolloutstatus. DEV und PROD sind getrennt zu dokumentieren. Eine DEV-Änderung gilt nie automatisch als in PROD angewendet. Keine Zugangsdaten, Tokens oder Service-Role-Keys dokumentieren.


## DB-DEV-003 – E07 Trainingsverwaltung / Trainingsserien und Rückmeldungen

- **Umgebung:** DEV
- **Status:** Migration ausgeführt; Kernfunktionalität im DEV getestet
- **PROD:** Nicht übertragen

### Zweck

Erweiterung der Trainingsverwaltung um Trainingsserien, zusätzliche Termindaten und die persistente Erfassung geplanter Spieler-Rückmeldungen.

### Betroffene Objekte

- `public.training_series`
- `public.trainings`
- `public.training_responses`

### Ausgeführte Datenbankänderungen

`public.training_series` wurde als eigene Tabelle angelegt. Dokumentiert sind insbesondere:

- `id` als UUID-Primärschlüssel
- `team_id` mit Bezug zu `teams`
- `start_date`, `end_date`
- `start_time`
- `duration_minutes`
- `weekdays`
- `location`
- `created_at`, `updated_at`
- Prüfungen für Datumsbereich, Dauer und Wochentage

`public.trainings` wurde um folgende Felder erweitert:

- `start_time`
- `duration_minutes`
- `location`
- `status` mit Standard `planned`
- `note`
- `series_id` mit Bezug zu `training_series` und `ON DELETE SET NULL`

Für `training_series` wurden RLS sowie Select/Insert/Update/Delete-Policies auf Basis der Teammitgliedschaft eingerichtet und verifiziert.

Zusätzlich wurde `public.training_responses` angelegt mit:

- `training_id`
- `player_id`
- `status` mit `open`, `yes`, `no`
- `created_at`

Der Primärschlüssel besteht aus `training_id` und `player_id`. Für die Tabelle wurden Select/Insert/Update/Delete-Policies eingerichtet.

### Ausführung / Verifikation

Die E07-Migration wurde in DEV erfolgreich ausgeführt. Als sichtbarer Policy-Nachweis wurden die vier Policies von `training_series` für Delete, Insert, Select und Update bestätigt.

Die Spalten und Policies von `training_responses` wurden anschließend kontrolliert.

### Funktionaler DEV-Test

Über die DEV-App wurden Spieler-Rückmeldungen geändert. Anschließend wurde der aktuelle Frontendstand erneut geladen bzw. aktualisiert. Die gespeicherten Zu-/Absagen blieben erhalten.

Der zuletzt dokumentierte Testbestand enthielt 9 gespeicherte Rückmeldungen:

- 5 × `yes`
- 4 × `open`
- 0 × `no`

Dieser Bestand blieb beim anschließenden Frontend-Test unverändert.

Das Suchfeld der Trainings-Spielerliste wurde anschließend hinsichtlich der Darstellung auf iPhone Portrait und Landscape korrigiert und erneut geprüft.

### Offener technischer Punkt

Für `training_series.updated_at` ist weiterhin nicht abschließend verifiziert, ob ein `set_updated_at`-Trigger besteht.

Die Migration ist erfolgreich ausgeführt. Die Constraint-Erstellung ist nicht als beliebig wiederholbare Migration zu behandeln; vor einer erneuten Ausführung muss der tatsächliche DEV-Stand berücksichtigt werden.

- Nachtrag 29.10.2026: Das Vereinswappen wird nun nach erfolgreichem Upload sowohl in der Vereinsliste als auch im Vereinsdetail angezeigt. Die Darstellung verwendet `object-fit: contain` und einen transparenten Hintergrund, damit transparente PNGs nicht zugeschnitten oder mit einer deckenden Fläche überlagert werden. Commit: `0e1ca64e89ff4f56973ff6755b3e3ec01b847ecf` (Anzeige), danach wurden die Formular-Handler im selben Frontend wiederhergestellt und die Inline-JavaScript-Syntax erneut geprüft; Commit `158072225c9aecd071c515fb55eab95b943dc3b6`.

### PROD-Rollout

Keine Änderung an PROD. Vor einer PROD-Übernahme sind die exakten ausgeführten SQL-Anweisungen, der DEV-Teststatus und der PROD-Bestand getrennt abzugleichen.

## Änderungsregister – Ergänzung

| ID | Änderung | Umgebung | Status | PROD |
|---|---|---|---|---|
| DB-DEV-003 | E07: Trainingsserien, zusätzliche Trainingsfelder und persistente Trainings-Rückmeldungen | DEV | Migration ausgeführt; Kernfunktionalität und Persistenz im DEV getestet | Nicht übertragen |


## DB-DEV-004 – E07 Serienname und individuelle Termin-Overrides

- **Datum:** 09.10.2026 (Dokumentationsdatum; SQL-Ausführung zuvor in DEV bestätigt)
- **Umgebung:** Supabase DEV
- **Status:** SQL erfolgreich ausgeführt (`Success. No rows returned` laut Nutzer)
- **PROD:** Nicht übertragen

### Zweck

Seriennamen ermöglichen und individuell abweichende Werte eines Einzeltermins explizit kennzeichnen, damit spätere Serienänderungen individuelle Anpassungen respektieren können.

### Betroffene Objekte

- `public.training_series.name`
- `public.trainings.overrides`
- Constraint `trainings_overrides_object_chk`

### Ausgeführtes SQL

```sql
ALTER TABLE public.training_series
  ADD COLUMN name text;

ALTER TABLE public.trainings
  ADD COLUMN overrides jsonb NOT NULL DEFAULT '{}'::jsonb;

ALTER TABLE public.trainings
  ADD CONSTRAINT trainings_overrides_object_chk
  CHECK (jsonb_typeof(overrides) = 'object');
```

### Verifikation und fachliche Verwendung

- Die Ausführung in DEV wurde mit `Success. No rows returned` bestätigt.
- `overrides` ist ein JSONB-Objekt mit Standardwert `{}`; ein Beispiel für einen individuellen Ortswert ist `{"location": true}`.
- Wird ein Feld auf den Serienstandard zurückgesetzt, muss der zugehörige Override entfernt werden.
- Der Name der Serie kann als Standardname der zugehörigen Termine angezeigt werden; ein individuell abweichender Terminname soll bei Serienänderungen erhalten bleiben.
- Die Frontendlogik für Serienänderungen und die Anzeige des Trainingsnamens wurde anschließend mit der DEV-App getestet.

### PROD-Rollout

Nicht übertragen. Vor PROD sind die vorhandenen Spalten/Constraints separat zu prüfen und die Änderungen kontrolliert als Release-Migration zu übernehmen. Nicht blind erneut ausführen, da das `ADD CONSTRAINT` nicht mit `IF NOT EXISTS` abgesichert ist.

## Änderungsregister – Ergänzung

| ID | Änderung | Umgebung | Status | PROD |
|---|---|---|---|---|
| DB-DEV-004 | E07: Serienname und JSONB-Overrides für individuelle Terminwerte | DEV | SQL-Ausführung und anschließender fachlicher DEV-Test bestätigt | Nicht übertragen |


## DB-DEV-005 – Vereins- und Mannschaftsanlage (2026-10-29)

**Umgebung:** Supabase DEV, Projekt `pzazqvvoruqnqhcorbwx`  
**Status:** Migration ausgeführt; Schema-/Rechteprüfung bestätigt.  
**PROD:** Nicht übertragen.

### Ausgeführte Migrationen

- `20261029045927_club_team_creation_and_club_context_20261029`
- `20261029050011_club_team_creation_20261029`

Beide Einträge wurden in `supabase_migrations.schema_migrations` nachgewiesen. Die zweite Ausführung war idempotent ausgelegt und bestätigte denselben Zielzustand.

### Schemaänderungen

**`public.clubs`**
- `short_name`, `crest_path`
- Heimspielstätte: `home_venue_name`, `home_venue_street`, `home_venue_postal_code`, `home_venue_city`, `home_venue_country`
- `training_location_differs`
- Abweichender Trainingsort: `training_venue_name`, `training_venue_street`, `training_venue_postal_code`, `training_venue_city`, `training_venue_country`
- Check-Constraint: bei abweichendem Trainingsort müssen alle Adressfelder vollständig sein.

**`public.teams`**
- `birth_cohorts`
- `abbreviation`

**Kontext und RPCs**
- Neue Tabelle `public.user_club_context`, RLS aktiviert, kein direkter Zugriff für `anon` oder `authenticated`.
- Neue Funktionen: `can_manage_club_context`, `select_club_context`, `get_selected_club_context`, `clear_club_context`, `admin_create_club`, `admin_update_club_crest`.
- `admin_create_team` erweitert um Jahrgänge, Kürzel und optionale Saison. Ein Super Admin wird dabei nicht automatisch als Vereins- oder Mannschaftsmitglied eingetragen; die Erstellung ist auf den ausdrücklich ausgewählten Vereinskontext begrenzt.
- Bei einer angegebenen Saison wird diese als aktive Saison der neuen Mannschaft angelegt.

**Storage**
- Bucket `club-assets`, öffentliches Lesen der Wappen, Dateigrößenlimit 2 MiB, erlaubte MIME-Typen PNG/JPEG/WebP.
- Upload, Lesen durch authentifizierte Nutzer, Aktualisierung und Löschen sind über Policies auf berechtigte Vereinsadmins bzw. den ausgewählten Super-Admin-Vereinskontext begrenzt.

### Nachprüfung

- Spalten in `clubs` und `teams` vorhanden.
- `user_club_context` vorhanden und RLS aktiviert.
- Neue administrative RPCs: EXECUTE für `authenticated`, nicht für `anon` oder `PUBLIC`; Berechtigungsprüfungen sind in den Funktionen enthalten.
- Storage-Bucket und vier Policies für SELECT/INSERT/UPDATE/DELETE vorhanden.
- Keine Vereins- oder Mannschaftsdatensätze wurden durch die Migration angelegt.
- Security Advisor meldet unter anderem den erwarteten Hinweis, dass `user_club_context` RLS ohne direkte Policies hat (Zugriff erfolgt absichtlich nur über SECURITY DEFINER-RPCs). Außerdem gibt es bereits bestehende Hinweise zu SECURITY DEFINER-Funktionen und mehrfach permissiven Policies; diese sind separat zu bewerten und wurden nicht pauschal geändert.

### Frontend

- DEV-Branch `develop`: Vereinsanlage und Mannschaftsanlage ergänzt.
- Syntaxprüfung der beiden Inline-Skripte: bestanden (das externe ES-Modul wurde für die lokale Parserprüfung ausgeklammert).
- Browser-/Praxistest noch ausstehend; insbesondere Formularablauf, Wappen-Upload, Saisonverknüpfung und Rollenverhalten müssen in DEV getestet werden.

### PROD-Rollout

Nicht übertragen. Für PROD ist eine separate, geprüfte Release-Migration erforderlich. Die zwei DEV-Migrationseinträge sind vor einem PROD-Cutover nicht blind auszuführen; das Ziel-Schema und Funktionssignaturen müssen zuerst geprüft werden.


## DB-DEV-006 – Admin-Auswahl bei Vereins- und Mannschaftsanlage (2026-10-29)

**Umgebung:** Supabase DEV, Projekt `pzazqvvoruqnqhcorbwx`  
**Migration:** `20261029051752_add_admin_selection_to_club_and_team_creation`  
**Status:** Migration ausgeführt; RPC-Signaturen und Frontend-Syntax geprüft. Praxistest im Browser steht noch aus.  
**PROD:** Unverändert.

### Datenbankänderungen

- `admin_list_club_admin_candidates()`: Nur für angemeldete Super Admins; liefert bestehende Konten, die noch keinem Verein zugeordnet sind und keine Super-Admin-Rolle haben.
- `admin_list_team_admin_candidates(p_club_id)`: Liefert nur Mitglieder des angegebenen Vereins; der Zugriff ist auf Super Admins mit ausgewähltem Vereinskontext oder echte Vereinsadmins dieses Vereins begrenzt.
- `admin_create_club(..., p_club_admin_user_id)`: verlangt einen gültigen, noch keinem Verein zugeordneten Benutzer und legt Verein, Vereinsmitgliedschaft sowie Rolle `club_admin` atomar an.
- `admin_create_team(..., p_team_admin_user_id)`: verlangt ein Mitglied des ausgewählten Vereins und legt Mannschaft sowie `admin`-Rollen in `team_members` und `team_member_roles` atomar an.
- Super Admins bleiben neutral und können nicht als Vereins- oder Mannschaftsadmin zugewiesen werden.
- Ausführungsrechte der neuen/angepassten RPCs: `authenticated`; `anon` und `PUBLIC` sind explizit ausgeschlossen.

### Frontend

- Vereinsformular: Pflichtauswahl „Vereinsadmin“, dynamisch aus der geschützten RPC geladen.
- Mannschaftsformular: Pflichtauswahl „Mannschaftsadmin“, dynamisch aus Mitgliedern des ausgewählten Vereins geladen.
- Beide Anlagefunktionen senden die ausgewählte Benutzer-ID mit; die Datenbank validiert sie erneut unabhängig vom Frontend.
- Syntaxprüfung der Inline-Skripte: bestanden.
- Security Advisor erneut ausgeführt. Bestehende Hinweise zu SECURITY DEFINER-Funktionen und den bewusst ohne direkte Policies betriebenen Kontexttabellen bleiben bestehen; keine pauschalen Sicherheitsänderungen vorgenommen.

### Noch offen

- DEV-Praxistest: gültige Vereinsadmin-Zuweisung, gültige Mannschaftsadmin-Zuweisung, Ablehnung eines Kontos aus einem anderen Verein, Ablehnung fehlender Admin-Auswahl und Neutralität des Super Admins.
- Keine Änderung an PROD.



---

## Release 1.5.2 – konsolidierter Datenbank- und Berechtigungsnachweis (02.11.2026)

**Deployment-Kontext:** Release 1.5.2 wurde laut Nutzerbestätigung am 02.11.2026 nach PROD deployed. Ein unabhängiger Post-Deploy-Smoke-Test ist nicht dokumentiert. Die folgenden Angaben geben dokumentierte frühere Ausführungen/Prüfungen wieder und sind keine erneute Live-Abfrage am 03.11.2026.

### DB-DEV/PROD-015 – Soft-Deaktivierung von Mannschaften
Laut Projektverlauf in DEV und PROD ausgeführt und verifiziert.

Dokumentierter SQL-Auszug:
```sql
ALTER TABLE public.teams
  ADD COLUMN IF NOT EXISTS active boolean NOT NULL DEFAULT true;
```

Zusätzlich wurde `public.remove_team(p_team_id uuid)` zur Soft-Deaktivierung von Mannschaften eingeführt/verwendet. **Die vollständige Originaldefinition ist in diesem Protokoll nicht enthalten.** Vor einer künftigen Änderung muss sie direkt aus der jeweiligen Zielumgebung, beispielsweise über `pg_get_functiondef()`, ausgelesen werden. Dieser Eintrag ersetzt nicht die Originalmigration.

Frontend-Verhalten laut Release-Dokumentation: aktive Mannschaften werden über `active = true` gefiltert; der Bestätigungs-/Hinweistext zur Deaktivierung wurde angepasst.

### DB-ACL-2026-11-02 – interne Funktionen in PROD
Laut Projektverlauf wurde folgende Berechtigungsbereinigung in PROD ausgeführt:

```sql
REVOKE EXECUTE ON FUNCTION public.handle_new_user() FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.log_team_role_change() FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.prevent_last_team_admin_removal() FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.rls_auto_enable() FROM PUBLIC, anon, authenticated;
```

Laut damaliger Prüfung war EXECUTE für `PUBLIC`, `anon` und `authenticated` entzogen. Ein vollständiger Laufzeittest aller zugehörigen Trigger ist nicht als abgeschlossen dokumentiert. Bei einer künftigen Prüfung Triggerfunktion, Triggerdefinition und tatsächliche Triggerausführung getrennt bewerten; interne Triggerfunktionen sind nicht als App-RPC aufzurufen.

### Weitere im Verlauf geprüfte Berechtigungen und Objekte
- `public.admin_update_club_member_profile(uuid,uuid,text,text)`: laut früherer Prüfung in DEV und PROD kein EXECUTE für `anon`, EXECUTE für `authenticated`.
- `save_player_with_positions`: PROD-Definition laut früherer Prüfung ausgelesen und als passend beurteilt.
- 25 vom Frontend verwendete RPCs: laut früherem Abgleich in beiden Umgebungen vorhanden; Signaturen und SECURITY-DEFINER-Merkmale wurden verglichen.
- Relevante RLS-Policies sowie Storage-Buckets `club-assets` und `profile-avatars`: laut früherem Abgleich zwischen DEV und PROD geprüft.
- Diese Angaben sind historische Prüfvermerke. Sie stellen keine erneute Live-Verifikation zum 03.11.2026 dar.

### Historische Migrationspakete 1–14
Laut Projektverlauf wurden Pakete 1–9 sowie 10–14 manuell in PROD angewendet; Migration 14 wurde als ausgeführt/verifiziert gemeldet. Die vollständigen Original-SQL-Dateien und exakten Migrationsnamen sind in diesem Protokoll nicht enthalten. Sie müssen anhand der tatsächlichen Supabase-Migrationshistorie und der Originalquellen ergänzt bzw. belegt werden. Keine SQL-Definition aus dem Gedächtnis rekonstruieren.

### Pflicht vor der nächsten Datenbankänderung
1. Migrationseinträge in DEV und PROD read-only abfragen.
2. Tabellen/Spalten, Constraints, Indizes, Funktionen, Trigger, Grants, RLS-Policies und Storage-Policies in beiden Umgebungen vergleichen.
3. Originaldefinition und Abhängigkeiten jeder betroffenen Funktion sichern.
4. Fehlende Original-SQL-Quellen ausdrücklich als fehlend dokumentieren.
5. Erst nach ausdrücklicher Freigabe SQL ändern; aus diesem Protokoll folgt keine implizite Freigabe.


## Historischer PROD-SQL-Bestand – Migrationen 1–43 (03.11.2026)

Die 43 vom Nutzer bereitgestellten SQL-Originale wurden vollständig inventarisiert und bytegenau gegen die Quelldateien aus Sql.zip verglichen. Die einzelnen SHA-256-Prüfsummen und Kurzbeschreibungen stehen im Inventar docs/database/archive/PROD_Migrationen_01-43/MIGRATIONEN_01-43_Inventar.md; die Originaldateien und die technische Matrix befinden sich im Archivpaket docs/database/archive/PROD_Migrationen_01-43/PROD_Migrationen_01-43_Arbeitsstand.tar.xz.

Der Nutzer bestätigt, dass alle 43 Anfragen in PROD erfolgreich ausgeführt und im damaligen Chat geprüft wurden. Die Einzelabfragen und Resultate der Prüfungen sind im Archiv nicht enthalten und wurden nicht erneut eingesehen. Diese Dokumentation ist daher ein historischer Ausführungs- und Nutzerbestätigungsnachweis, kein aktueller Live-Schema- oder RLS/ACL-Abgleich. Siehe die 43 getrennten PROD-Datensätze in DB_MIGRATION_LOG.md.

## DB-DEV-007 – Gemeinsamer Abschluss der Mitglieder-/Trainer-Einladung

- **Umgebung:** Supabase DEV
- **Migrationsversion:** `20261103203047` (`r16_member_invitation_transaction_dev`)
- **Status:** Migration erfolgreich ausgeführt und Struktur-/Rechteverifikation abgeschlossen.
- **Funktion:** `public.admin_complete_member_invitation(p_user_id uuid, p_display_name text, p_club_id uuid, p_invited_role text, p_team_id uuid DEFAULT NULL)`
- **Rückgabe:** `jsonb`
- **Sicherheit:** `SECURITY DEFINER`, fester `search_path = pg_catalog, public, auth`; EXECUTE für `authenticated`, kein EXECUTE für `anon` oder `PUBLIC`.
- **Zweck:** Gemeinsamer transaktionaler Abschluss für die vier Zielrollen `member`, `club_admin`, `team_admin` und `trainer`. Die Funktion validiert Auth-Benutzer, Verein, optionale Mannschaft und Einladungsrolle; prüft die Berechtigung des einladenden Super Admins/Vereinsadmins/Mannschaftsadmins; verhindert abweichende Vereins- und zusätzliche Mannschaftszuordnungen; ergänzt die Vereinsmitgliedschaft automatisch; ergänzt gegebenenfalls Vereins- oder Mannschaftsrollen.
- **Profilname:** `profiles.display_name` wird nur gesetzt, wenn das Profil noch keinen persönlichen Namen enthält oder derzeit die E-Mail-Adresse als Fallback enthält. Ein bereits vorhandener persönlicher Name bleibt erhalten. `team_members.admin_label` wird durch diese Funktion nicht geschrieben.
- **Transaktions-/Parallelitätsverhalten:** Die Zielzeile in `auth.users` wird mit `FOR UPDATE` gesperrt. Ein vorhandenes Profil wird ebenfalls für die Dauer der Transaktion gesperrt. Die Datenbankänderungen der Funktion werden transaktional ausgeführt.
- **Verifikation:** Live-Definition über `pg_get_functiondef()` gelesen; `to_regprocedure()` bestätigt Existenz; `prosecdef = true`; EXECUTE-Prüfung ergab `authenticated=true`, `anon=false`, `PUBLIC=false`; Migration in Supabase-Historie vorhanden.
- **Nicht verifiziert:** Noch kein echter Funktionsaufruf für einen Benutzer aus einem der drei Kontexte; keine End-to-End-Einladung, keine E-Mail, keine parallele Konkurrenzprüfung. Die Funktion ist zunächst Backend-Grundlage und noch nicht an die App angebunden.
- **PROD:** Nicht ausgeführt. Keine PROD-Änderung.

**Wichtige Abgrenzung:** Diese Funktion legt keine Auth-Benutzer an und versendet keine Einladungs-E-Mails. Beides verbleibt in der nachfolgenden Edge-Function-Verarbeitung. Bei einem späteren Rollback ist vor dem Löschen zu prüfen, dass keine aufrufenden Edge Functions oder anderen Datenbankobjekte mehr davon abhängen.



## DB-DEV-008 – Vereinsmitglieder inklusive Profilnamen und Profilbilder auslesen

- **Umgebung:** Supabase DEV
- **Status:** In Supabase DEV ausgeführt; Funktions- und Rechteverifikation erfolgreich. Funktionaler Frontendtest noch offen.
- **Anlass:** `get_club_members_v2(uuid)` gibt derzeit nur Benutzer-ID, E-Mail, Vereinsadmin-Status und Mannschaftsrollen zurück. Die Superadmin-Kartenansicht fragt Profilnamen nicht ab. Der bestehende direkte Profil-Lesezugriff im Bearbeitungsdialog wird durch die aktuelle `profiles_select`-Policy im ausgewählten Vereinskontext nicht freigegeben; der Frontend-Abfragefehler wird bisher nicht sichtbar behandelt.
- **Objekt:** Neue Funktion `public.get_club_members_v3(p_club_id uuid)`. Migration `20261104113632` (`club_member_profiles_read_v3_dev`).
- **Rückgabe:** `user_id`, `email`, `display_name`, `avatar_url`, `is_club_admin`, `teams`.
- **Sicherheitsmodell:** `SECURITY DEFINER`, fester `search_path = pg_catalog, public, auth`; vor jeder Rückgabe muss `auth.uid()` vorhanden sein und `public.can_manage_club_context(p_club_id)` erfolgreich sein. Profilfelder werden ausschließlich für Mitglieder des angegebenen Vereins zurückgegeben. EXECUTE wird explizit nur an `authenticated` vergeben; `PUBLIC` und `anon` werden entzogen.
- **Abgrenzung:** `get_club_members_v2` bleibt unverändert. Keine Tabellen-/Datenänderung, keine Erweiterung der `profiles`-RLS-Policies und keine Änderung bestehender Profile.
- **Frontend nach SQL-Freigabe:** Superadmin-Mitgliederliste zeigt `display_name` als Hauptzeile und E-Mail darunter; Avatar aus `avatar_url`; Bearbeitungsdialog nutzt die bereits geladene Profilinformation der Vereinsmitglied-RPC statt einer separaten, durch RLS blockierten Abfrage.
- **Ausführungsnachweis:** `DB_MIGRATION_LOG.md`, ID DB-MIG-2026-002. Supabase bestätigte die erfolgreiche Migration; versionierte Quelle: `supabase/migrations/20261104113632_club_member_profiles_read_v3_dev.sql`.
- **PROD:** Am 05.11.2026 nach separater Prüfung und Freigabe ebenfalls ausgeführt; Details siehe DB-MIG-2026-005 in `DB_MIGRATION_LOG.md`.
- **Verifikation:** Funktion vorhanden; Owner `postgres`; `SECURITY DEFINER`; `STABLE`; fester `search_path`; EXECUTE für `authenticated` (zusätzlich postgres/service_role), nicht für anon/PUBLIC. Bestehende `profiles`-Policies unverändert. Authentifizierte Positiv-/Negativtests und Frontend-Praxistest bleiben offen.



**Bereits versionierte Anwendungsschicht:** `index.html` ist in `develop` committed und wurde in den DEV-Spiegel `jugendmannschaft-dev/main` synchronisiert (Blob-SHA `ebf7363aa2df1f5b3fc465934e2fab8cea3ef0c1`); manueller UI-Test offen. `supabase/functions/invite-member/index.ts` und `supabase/functions/invite-trainer/index.ts` sind in `develop` versioniert, aber in Supabase DEV noch nicht deployed. Diese Anwendungsschicht ändert den Datenbankstatus nicht. `index.html` begrenzt den Vereinsmitglieder-Dialog auf eine tatsächliche Mannschaft und bewahrt bestehende Zuordnungen; `supabase/functions/invite-member/index.ts` lässt bestehende Superadmins als Zielpersonen zu; `supabase/functions/invite-trainer/index.ts` antwortet als Legacy-Endpunkt mit HTTP 410. Die Quellen liegen in `develop`. Diese Änderungen sind noch nicht in Supabase DEV aktiviert; daher gibt es dafür noch keinen Deployment-Nachweis in `SUPABASE_CHANGELOG.md`.
## DB-DEV-009 – Ein-Mannschaft-Regel und zusätzliche Verwaltungsrollen

**DEV-Ausführung:** in Supabase DEV erfolgreich ausgeführt am 04.11.2026. Supabase-Migrationsversion `20261104143331`, Name `db_dev_009_single_team_membership_guard`. **PROD-Ausführung:** separat am 05.11.2026 nach eigener Prüfung und Freigabe; Supabase-Migrationsversion `20261105093559`, Name `db_dev_009_single_team_membership_guard_prod`. Ausführungsnachweise: `DB_MIGRATION_LOG.md`, DB-MIG-2026-003 (DEV) und DB-MIG-2026-006 (PROD).

Das freigegebene Rollenmodell trennt tatsächliche Mannschaftszuordnung und zusätzliche Verwaltungsrechte:

- Ein Benutzer darf höchstens einer Mannschaft tatsächlich zugeordnet sein.
- Ein bereits bestehendes Mannschaftsmitglied kann nachträglich Superadmin, Vereinsadmin oder beides werden.
- Vorhandene Zuordnungen und Mannschaftsrollen bleiben bei Vergabe oder Entfernung dieser Zusatzrollen unverändert.
- Superadmins und Vereinsadmins dürfen in Mannschaftskontexten ihres Berechtigungsbereichs administrieren, ohne dort selbst Mitglied zu sein.
- Die Ein-Team-Regel beschränkt die Zuordnung der Zielperson, nicht den Handlungskontext des aufrufenden Administrators.

**Umgesetzte Datenbankänderungen:**
- Neue SECURITY-DEFINER-Triggerfunktion `public.enforce_single_team_membership()` mit festem `search_path = pg_catalog, public, auth`.
- Trigger `team_members_single_team_guard` und `team_member_roles_single_team_guard`, jeweils BEFORE INSERT OR UPDATE OF `user_id, team_id`.
- Neuer Index `idx_team_member_roles_user` auf `public.team_member_roles(user_id)`.
- Überarbeitete RPCs `admin_add_team_role`, `admin_create_team`, `admin_list_team_admin_candidates` und `admin_complete_member_invitation`.
- Der Schutz prüft beide Mannschaftszuordnungstabellen gemeinsam und sperrt die Auth-Benutzerzeile, um konkurrierende Zuordnungsversuche desselben Benutzers zu serialisieren.
- Bestehende RLS-Policies wurden nicht geändert. Es gibt keinen Trigger auf `global_user_roles`; die Vergabe von `super_admin` wird nicht durch den Teamzuordnungsschutz blockiert.
- Ein bestehendes Mannschaftsmitglied kann zusätzlich Vereinsadmin werden; bestehende Teamzuordnungen werden durch die Vereinsrollenfunktion nicht verändert. Eine UI/RPC zur Vergabe der globalen Superadmin-Rolle ist eine separate Aufgabe und nicht Bestandteil dieser Migration.

**Führende Spezifikation und Entwürfe in develop:**
- `docs/proposals/single-team-membership-guard/README.md`
- `docs/proposals/single-team-membership-guard/migration.sql`
- `docs/proposals/single-team-membership-guard/after_apply_verification.sql`

**Versionierte SQL-Quelle:** `supabase/migrations/20261104143331_db_dev_009_single_team_membership_guard.sql` (GitHub-Blob-SHA `b73af4ef0e45ce0d475f0498eb4bf8db31d0a09a`). Der separate Konzeptentwurf bleibt unter `docs/proposals/single-team-membership-guard/migration.sql`.

**Read-only Verifikation in DEV:**
- Beide neuen Trigger vorhanden und aktiviert; bestehende Audit- und Letzter-Admin-Trigger unverändert vorhanden.
- Index vorhanden.
- Mehrfachzuordnungen über beide Teamtabellen: 0 Benutzer.
- Angepasste RPCs besitzen `SECURITY DEFINER`, festen Suchpfad, EXECUTE für `authenticated`, kein EXECUTE für `anon`; die bestehenden Service-Role-Rechte bleiben erhalten.
- Triggerfunktion: EXECUTE für `anon` und `authenticated` entzogen; `service_role` besitzt weiterhin EXECUTE. Der Anwendungsclient ruft die Funktion nicht direkt auf; sie wird von den beiden Triggern verwendet.
- Keine RLS-Policy-Definition wurde durch die Migration geändert.
- Die aktuellen Tabellenbestände nach Ausführung sind in DB-MIG-2026-003 dokumentiert; die Migration selbst enthält keine Datenbereinigung oder Änderung bestehender Mitgliedschaftszeilen.

**Advisor-Nachprüfung:** Security Advisor meldet weiterhin allgemeine SECURITY-DEFINER-Warnungen, Hinweise auf die absichtlich ohne direkte Policies betriebenen Kontexttabellen und den Auth-Passwortschutz. Performance Advisor meldet allgemeine RLS-Initplan-/Mehrfach-Policy-Hinweise; der frisch angelegte Index ist unmittelbar nach Erstellung noch ungenutzt. Diese Themen sind getrennt zu bewerten und wurden nicht pauschal durch DB-DEV-009 verändert.

**Noch offen:** funktionale Positiv-/Negativtests über die App und manuelle Browserprüfung. Die beiden korrigierten Einladungs-Endpunkte wurden am 04.11.2026 separat in Supabase DEV auf Version 4 deployed; beide sind ACTIVE, verify_jwt=true, und die Live-Quelltexte stimmen bytegenau mit develop überein. Deployment-Nachweis: SUPABASE_CHANGELOG.md, SUPA-2026-001. PROD bleibt unverändert.


## DB-TEST-2026-004 – Serverseitiger Negativtest der Ein-Mannschaft-Regel (04.11.2026)

**Umgebung:** Supabase DEV, Projekt `pzazqvvoruqnqhcorbwx`. Kein PROD-Zugriff.

**Anlass/Freigabe:** Der Nutzer hat den serverseitigen Negativtest S4 ausdrücklich freigegeben und verlangt die Dokumentation von SQL-Eingriffen.

**Vorprüfung (read-only):**
- Die Trigger `team_members_single_team_guard` und `team_member_roles_single_team_guard` sind aktiv und greifen jeweils bei INSERT/UPDATE.
- Beide rufen `public.enforce_single_team_membership()` auf.
- Das vorhandene DEV-Testkonto ist jeweils genau der Mannschaft „DEV Mannschaft“ zugeordnet.
- „G-Junioren“ ist eine zweite Mannschaft desselben Vereins.

**Testausführung:** Ein einzelner anonymer PL/pgSQL-Testblock führte je einen INSERT-Versuch in `public.team_members` und `public.team_member_roles` für dasselbe Testkonto und die zweite Mannschaft aus. Die erwartete Check-Violation wurde in je einem separaten Exception-Block abgefangen. Ein unerwartet erfolgreicher INSERT hätte den gesamten Test mit Fehler beendet. Die beiden INSERT-Versuche wurden durch den Trigger mit SQLSTATE `23514` und der Meldung „Benutzer gehört bereits einer anderen Mannschaft an. Eine zweite Mannschaftszuordnung ist nicht möglich.“ abgewiesen.

**Nachprüfung (read-only):** In beiden Tabellen besteht weiterhin genau eine Zuordnung zur „DEV Mannschaft“; es besteht keine Zuordnung des Testkontos zu „G-Junioren“.

**Ergebnis:** Serverseitige Ein-Mannschaft-Sperre in beiden Tabellen bestanden.

**Änderungs-/Datenbilanz:** Keine Schemaänderung, keine Migration, keine dauerhafte Datenänderung, keine Rollenentfernung und keine Änderung bestehender Mitgliedschaftsdaten. Die SQL-Ausführung diente ausschließlich dem kontrollierten Negativtest. PROD und GitHub `main` blieben unangetastet.

## DB-MIG-2026-004 – Gemeinsamer Abschluss der Mitglieder-/Trainer-Einladung (PROD)

**Status: in Supabase PROD erfolgreich ausgeführt am 05.11.2026.** Supabase-Migrationsversion `20261105091350`, Name `r16_member_invitation_transaction_prod`. Ausführungsnachweis: `DB_MIGRATION_LOG.md`, DB-MIG-2026-004.

- Neue Funktion: `public.admin_complete_member_invitation(uuid,text,uuid,text,uuid)`.
- `SECURITY DEFINER`, fester `search_path = pg_catalog, public, auth`.
- EXECUTE für `authenticated` erteilt; EXECUTE für `PUBLIC` und `anon` entzogen.
- Read-only Verifikation bestätigt Funktion, Funktionssicherheit, Suchpfad und Rechte.
- Keine bestehenden Mitgliedschafts-/Rollendaten und keine RLS-Policies verändert.
- Die Funktion ist zunächst nur die Datenbankgrundlage. Die Einladung über die Edge Functions ist noch nicht freigegeben/deployed.
- **Historischer Stand zum Zeitpunkt dieser Migration:** DB-DEV-008 und DB-DEV-009 waren noch nicht in PROD ausgeführt. Beide wurden am 05.11.2026 nach separater Prüfung und Freigabe nachgezogen (DB-MIG-2026-005 und DB-MIG-2026-006 in `DB_MIGRATION_LOG.md`). Der neue Einladungsablauf bleibt dennoch bis zum Edge-Function-Deployment und den Praxistests deaktiviert.
- Versionierte SQL-Quelle: `supabase/migrations/20261105091350_r16_member_invitation_transaction_prod.sql`.


## PROD-Nachtrag 05.11.2026 – DB-DEV-008 und DB-DEV-009

Die PROD-Datenbankgrundlage für die Mitglieder-/Trainer-Einladung wurde am 05.11.2026 vervollständigt:

- **DB-DEV-008 / DB-MIG-2026-005:** `public.get_club_members_v3(uuid)` wurde in PROD angelegt und read-only auf Existenz, Rückgabetyp, SECURITY DEFINER, festen Suchpfad und ACL geprüft. `get_club_members_v2` und die bestehenden Profile-RLS-Policies blieben erhalten. Die Supabase-Migrationsversion wurde vom Werkzeug nicht zuverlässig zurückgegeben und wird deshalb nicht behauptet.
- **DB-DEV-009 / DB-MIG-2026-006:** Ein-Mannschaft-Trigger für `team_members` und `team_member_roles`, Index sowie vier angepasste Rollen-/Einladungs-RPCs wurden in PROD ausgeführt. Supabase-Migrationsversion `20261105093559`. Die Legacy-Rollenpriorität in `team_members.role` blieb erhalten. `admin_remove_team_role`, `prevent_last_team_admin_removal`, Audit-Trigger und bestehende RLS-Policies wurden nicht ersetzt.
- **Read-only Kontrolle:** beide Trigger und alle fünf Funktionen vorhanden; Rechte wie vorgesehen; Index vorhanden; bestehender Schutz des letzten Mannschaftsadmins weiterhin vorhanden; fünf bestehende RLS-Policies; keine Mehrfachzuordnungen; Tabellenbestand nach Migration: 5 Zeilen in `team_members` und 5 in `team_member_roles`.
- **Noch offen:** Deployment der Edge Functions in PROD und End-to-End-/UI-Praxistests. Bis dahin bleibt die neue Einladungsstrecke deaktiviert.

Die vollständigen Ausführungsdetails, Freigaben, SQL-Backup-Prüfsummen, Verifikationen und Nachweisgrenzen stehen in `DB_MIGRATION_LOG.md` unter DB-MIG-2026-005 und DB-MIG-2026-006.


## DB-PLAN-E05-001 – Technisches Zielschema für Trainingsereignisse und Sperren

- **Stand:** 08.11.2026, Revision 3 nach fachlicher und dokumentarischer Konsolidierung
- **Umgebung:** Ziel DEV; nicht ausgeführt
- **Status:** Entwurf / technisch noch nicht freigegeben
- **Geplante Objekte:** zehn neue Tabellen: `training_behavior_events`, `training_behavior_event_audit`, `training_suspensions`, `training_suspension_exceptions`, `training_suspension_audit`, `club_suspension_settings`, `team_suspension_game_type_settings`, `team_suspension_game_types`, `matchday_early_suspension_resets`, `matchday_early_suspension_reset_audit`.
- **SQL-Entwurf:** `docs/E05_SCHEMA_MIGRATION_DRAFT_2026-11-08.sql` (Review-Artefakt, nicht ausführbar als Migration / nicht freigegeben)
- **Zieldatenmodell:** `docs/E05_TECHNISCHES_ZIELDATENMODELL_2026-11-08.md` (Revision 3)
- **Reviewbericht:** `docs/E05_TECHNISCHER_REVIEW_SCHEMAFUNDAMENT_2026-11-08.md`
- **Sicherheitskonzept:** RLS auf allen neuen Tabellen, minimale SELECT-Grants, keine direkten Client-Schreibrechte. Schreibpfade nur über getrennte, auditierte RPCs.
- **Datenwirkung:** keine. Es wurden keine E05-Tabellen, Funktionen, Trigger, Policies, Grants oder Daten angelegt/geändert.
- **Testautomatisierung:** `.github/workflows/e05-schema-draft-test.yml` mit Fixture/Assertions unter `docs/e05-test/`; Ergebnis noch ausstehend.
- **Technischer Stand:** Die erste Prüfung identifizierte Fehler bei Spieler-/Actor-Snapshots, Team-Override, Sperrenursprung, Statusfluss und Team-/Saison-/Termin-Konsistenz. Modell und SQL-Entwurf wurden daraufhin überarbeitet. Das Zieldatenmodell liegt in Revision 3 vor. Statische Strukturprüfungen sind dokumentiert; ein isolierter PostgreSQL-17.6-GitHub-Actions-Test ist vorbereitet, sein erfolgreicher Lauf aber noch nicht verifiziert.
- **PROD:** nicht übertragen; keine Freigabe.
- **Dokumentationszuordnung:** Dieser Eintrag in `DB_CHANGELOG.md` ist das E05-Planungs-/Änderungsregister. `DB_MIGRATION_LOG.md` bleibt ausschließlich das Ausführungsjournal und erhält erst nach einem tatsächlichen SQL-Ausführungsversuch einen DEV-Datensatz. `SUPABASE_CHANGELOG.md` ist für diesen SQL-Vorschlag nicht einschlägig. Es wird kein separates E05-Ausführungsprotokoll parallel zu diesen führenden Dokumenten geführt.
- **Ausführungsjournal:** erst nach einem tatsächlichen Ausführungsversuch in `DB_MIGRATION_LOG.md` erfassen. Dieser Planungsdatensatz ist kein Ausführungsnachweis.

Dies ist ein Planungsdatensatz und kein Nachweis entstandener Datenbankobjekte.

### Ergänzende Prüfnotiz E05 (08.11.2026)

Der technische Review des vorbereiteten E05-Schemafundaments ist in `docs/E05_TECHNISCHER_REVIEW_SCHEMAFUNDAMENT_2026-11-08.md` dokumentiert. Die dort referenzierte SQL-Datei ist weiterhin nur ein Review-Entwurf. **Es wurden keine E05-Datenbankobjekte angelegt oder geändert.** Dieser Hinweis ist kein neuer Eintrag im Register tatsächlich entstandener Datenbankobjekte.



## DB-MIG-2026-008 – E05 Package 10: Trainingsdatumsbasierte Kartenchronologie und Sperrenzuordnung (DEV)

- **Datum:** 11.11.2026
- **Status:** Erfolgreich in DEV ausgeführt; Migrationsversion 20261111161403.
- **Migration:** `supabase/migrations/20261111161403_e05_package_10_training_date_suspensions.sql`
- **Rollback:** `supabase/rollback/20261111090000_e05_package_10_training_date_suspensions_rollback.sql`
- **Prüfabfragen:** `docs/E05_PACKAGE_10_TEST_QUERIES.sql`
- **Freigabedokumentation:** `docs/E05_PACKAGE_10_GELBSPERREN_FREIGABE_2026-11-11.md`
- **Umfang:** Vier bestehende Funktionen ersetzt; keine Tabellen, Spalten, Trigger, RLS-Policies, Grants oder Spielarten-Einstellungen verändert.
- **Verifikation:** Migration registriert; Funktionen SECURITY DEFINER mit festem search_path; API-Grants unverändert; bestehende Vereins-/Mannschaftskonfiguration read-only geprüft.
- **Konfiguration:** Beide DEV-Mannschaften haben aktuell keine befüllte relevante Spielartenkonfiguration. Daher bleiben offene Sperren ohne automatische Zielzuordnung, bis die bereits vorhandene Einstellung gepflegt ist. Package 10 hat die Konfiguration nicht geändert.
- **Tests:** Statische und read-only Nachkontrollen abgeschlossen. Synthetische Funktionstests und Frontend-E2E stehen noch aus.
- **PROD:** Nicht ausgeführt, nicht freigegeben.



## DB-MIG-2026-009 – E05: Read-RPCs für sperrenrelevante Spielarten (DEV)

- Nach ausdrücklicher Freigabe wurden zwei eng begrenzte Lese-RPCs ergänzt: `get_club_suspension_game_types(uuid)` und `get_team_suspension_game_type_settings(uuid)`.
- Beide Funktionen sind `STABLE SECURITY DEFINER` mit festem Suchpfad und prüfen den Vereins- bzw. Mannschaftskontext serverseitig. EXECUTE ist ausschließlich `authenticated` erlaubt; `anon` und `PUBLIC` sind ausgeschlossen.
- Die Frontend-Verwaltung liest die Einstellungen jetzt über diese RPCs statt über direkte SELECTs. Damit wird der zuvor sichtbare Fehler `permission denied for table user_club_context` adressiert, ohne pauschale Tabellenrechte oder neue RLS-Policies einzuführen.
- Keine Tabellen, Daten, RLS-Policies, vorhandenen Funktionen oder bestehenden Grants geändert.
- Migration `20261111180619`, SQL-Quelle `supabase/migrations/20261111180619_e05_suspension_game_type_settings_read_rpcs.sql`; Rollback `supabase/rollback/20261111180619_e05_suspension_game_type_settings_read_rpcs_rollback.sql`.
- Frontend-Commit: `c64a4e2a90be1e48551346d9cf71b523a73c639a`. PROD und `main` unverändert.
- **Noch offen:** Browser-/Rollen-Praxistests und Negativtests; die Metadaten-/Grant-Prüfung ist bestanden.


## DB-MIG-2026-010 – E05: Alle Spieltage als Sperrziele (DEV, 12.11.2026)

- **Status:** Erfolgreich in Supabase DEV ausgeführt; Migration `20261112055415`, Name `e05_all_matchdays_suspension_targets`; Supabase meldete `success: true`.
- **Fachliche Regel:** Jeder geplante Spieltag ist unabhängig von `game_type` als Sperrziel zulässig, einschließlich `game_type IS NULL`. Die Sperrenableistung erfolgt weiterhin nur über tatsächlich abgeschlossene und zugeordnete Spieltage.
- **Betroffene Funktionen:** `e05_assign_player_suspensions`, `correct_suspension`, `serve_matchday_suspensions`.
- **Verifikation:** Signaturen, Eigentümer `postgres`, SECURITY DEFINER, Suchpfad `pg_catalog, public, auth` und bestehende EXECUTE-ACLs read-only geprüft. Keine Spielarten-Konfigurationsreferenzen/Filter mehr in den drei Funktionen. `anon` hat kein EXECUTE.
- **Chronologie:** Unverändert; Reconciliation nutzt weiterhin `training_date_snapshot ASC, id ASC`.
- **Datenumfang:** Keine Tabellen, Spalten, Daten, Trigger, RLS-Policies oder Grants geändert. Vereins-/Mannschaftseinstellungen bleiben gespeichert, werden von diesen Sperrenfunktionen aber nicht mehr ausgewertet.
- **Migration:** `supabase/migrations/20261112055415_e05_all_matchdays_suspension_targets.sql`.
- **Rollback:** `supabase/rollback/20261112055415_e05_all_matchdays_suspension_targets_rollback.sql`; vorbereitet, nicht ausgeführt oder live getestet.
- **Technische Spezifikation:** `docs/E05_DB_MIG_2026_010_SPIELARTENKONFIGURATION_ENTKOPPELN.md`.
- **Testumfang:** Read-only Funktions-/Metadatenprüfung abgeschlossen; synthetische fachliche Funktionstests und Frontend-E2E stehen noch aus.
- **DEV / PROD:** DEV umgesetzt. PROD und `main` unverändert. Frontend folgt als separater Schritt.


## 12.11.2026 – E05 Saisonzuordnung DEV korrigiert

- 8 saisonlose Spieltage und 12 saisonlose Trainings der DEV Mannschaft wurden nach ausdrücklicher Freigabe der aktiven Saison 2026/2027 zugeordnet.
- Vorher: 8/10 Spieltage und 12/15 Trainings ohne Saison; nachher: 0 ohne Saison. G-Junioren unverändert und vollständig zugeordnet.
- Ursache: Die Saison wurde nach den Terminen angelegt; Frontend übergab bei fehlender aktiver Saison `NULL`. Keine automatische DB-Zuordnung vorhanden.
- Reine Datenkorrektur (DML), keine Schemaänderung/Migration. PROD und `main` unverändert.
- Details und SQL-Nachweis: `docs/E05_DATA_REPAIR_SEASON_ASSIGNMENT_DEV_2026-11-12.md`.


## 12.11.2026 – E05 bestehende Sperrenzuordnungen in DEV korrigiert

- Tom Achtzehn Jahre: offene gelbe Sperre auf chronologisch fünfte aktive gelbe Karte (Trainingsdatum 09.11.2026) korrigiert und auf Spieltag 14.11.2026 (Flensburg) zugeordnet.
- Spieler Dreißig: offene rote Sperre ebenfalls auf 14.11.2026 (Flensburg) zugeordnet.
- Vorherige NULL-Zielzuordnungen durch Aufruf der bestehenden Reconciliation-/Assignment-Funktionen korrigiert; Audit-Einträge erzeugt.
- Keine direkte Tabellenänderung, keine Schemaänderung/Migration. PROD und `main` unverändert.
- Details: `docs/E05_SUSPENSION_REPAIR_DEV_2026-11-12.md`.


## 12.11.2026 – DB-MIG-2026-011 vorbereitet: Sperrprüfung Kaderempfehlung/Nominierung

- Freigabepaket auf `develop` vorbereitet: neue Sperren-Guard-Funktion, Trigger auf Empfehlungs- und Nominierungszeilen sowie Erweiterung der bestehenden Empfehlungs-RPC.
- Eine aktive Ausnahme für exakt den betroffenen Spieltag erlaubt weiterhin Empfehlung/Nominierung; Sperren-Lifecycle und bestehende Ausnahme-RPCs bleiben unverändert.
- Keine RLS-, Tabellen-, Daten- oder Frontendänderungen vorgesehen.
- **Nicht ausgeführt.** Supabase DEV wartet auf gesonderte Freigabe; PROD und `main` unverändert.
- Details: `docs/E05_DB_MIG_2026_011_SPERRPRUEFUNG_KADERNOMINIERUNG.md`.


## 12.11.2026 – DB-MIG-2026-011 vorbereitet (nicht ausgeführt)

- E05: Serverseitige Sperrenprüfung bei Kaderempfehlung und Nominierung vorbereitet.
- Regulär gesperrte Spieler werden für den konkret zugeordneten Spieltag abgewiesen; eine aktive, genau diesem Spieltag zugeordnete Ausnahme erlaubt die Teilnahme.
- Bestehende Ausnahme-RPCs, Tabellen, Daten, RLS-Policies und vorhandene Trigger bleiben unverändert.
- Dateien: `supabase/migrations/20261112191000_e05_suspension_nomination_guard.sql`, `supabase/rollback/20261112191000_e05_suspension_nomination_guard_rollback.sql`, `docs/E05_DB_MIG_2026_011_SPERRPRUEFUNG_KADERNOMINIERUNG.md`.
- Status: ausschließlich Entwurf zur gesonderten Freigabe. Supabase DEV nicht verändert; PROD und `main` unverändert.


## 12.11.2026 – DB-MIG-2026-011 in DEV ausgeführt

- E05: Serverseitige Sperrenprüfung bei Kaderempfehlung und Nominierung installiert.
- Regulär gesperrte Spieler werden für den konkret zugeordneten Spieltag abgewiesen; aktive Ausnahme für exakt diesen Spieltag erlaubt die Teilnahme.
- Technische Nachprüfung bestanden: Migration registriert, neuer Trigger vorhanden, vorhandene Trigger/RLS-Policies erhalten, Empfehlungs-RPC-Berechtigungen unverändert.
- Funktionale Praxistests stehen noch aus.
- PROD und GitHub `main` unverändert.
- Details: `docs/E05_DB_MIG_2026_011_SPERRPRUEFUNG_KADERNOMINIERUNG.md`.


## 12.11.2026 – E05 Sperrenprüfung: DB-Tests und Frontend-Anbindung

- Gesperrter direkter Nominierungs-INSERT wird serverseitig abgewiesen; ungesperrter INSERT-Positivtest innerhalb Transaktion zurückgerollt.
- Frontend auf `develop` bindet Sperrstatus, Ausschluss aus Empfehlung und begründungspflichtige Spieltagsausnahme an. Commit `32afa447a7b6e9baf46d1c55412fd03023c39339`.
- Browser-Praxistest und Widerruf-UI noch offen. PROD und `main` unverändert.


## E05 PROD Paket 3 – Freigabekandidat vorbereitet (14.11.2026)

- **Status:** vorbereitet auf GitHub `develop`; nicht in Supabase PROD ausgeführt und nicht als PROD-Migration registriert.
- **Ziel:** Sperrenfundament und automatische Sperrenauslösung nach den bereits in PROD ausgeführten Paketen 1 und 2.
- **DEV-Quelle:** `docs/E05_PAKET_03_SUSPENSION_TRIGGER_2026-11-08.sql` (Blob-SHA `74c77a6c3b1f346e404d88254533bf908a469662`) und DEV-Ausführungsprotokoll `docs/E05_PAKET_03_FREIGABE_UND_AUSFUEHRUNG_2026-11-08.md`.
- **PROD-Migration:** `supabase/migrations/20261114180000_e05_prod_paket_03_suspension_foundation.sql`.
- **Rollback:** `supabase/rollback/20261114180000_e05_prod_paket_03_suspension_foundation_rollback.sql`; guarded, ohne CASCADE, Abbruch bei Datenbestand oder installierten Folgepaketen; stellt die Paket-2-RPC wieder her.
- **Prüf-SQL:** `docs/prod-release/E05_PROD_PAKET_03_SPERRFUNDAMENT_2026-11-14_TESTQUERIES.sql`.
- **Isolierte Tests:** `docs/prod-release/test-package-03/` und `.github/workflows/e05-prod-package-03-test.yml`; PostgreSQL 17.6, keine Verbindung zu DEV/PROD.
- **Read-only PROD-Vorprüfung:** Paket 1/2 vorhanden; Sperrentabellen, Sperren-Audit, Sperren-Audit-Guard und Folgepaketobjekte fehlen; Rollen-/Kontext-Helfer und erforderliche Basistabellen/Felder vorhanden.
- **Betriebsgrenze:** Paket 3 aktiviert automatische Sperrenerzeugung, enthält aber noch keine Spieltagszuordnung, Ausnahmen, Widerruf, Korrektur oder spätere Trainingsdatum-Chronologie. Es ist kein vollständiger Trainerworkflow. Folgepakete bleiben separat vorzubereiten und freizugeben.
- **Freigabegrenze:** Nutzerfreigabe zur Vorbereitung liegt vor; PROD-Ausführungsfreigabe liegt nicht vor. Keine SQL-Ausführung in PROD oder DEV. GitHub `main` unverändert.
- **Nächste Gates:** CI-Ergebnis prüfen; SQL/rollback final reviewen; danach vollständiges Freigabepaket vorlegen. Erst nach separater ausdrücklicher Zustimmung unmittelbar vor Ausführung PROD-Preflight/Hash-Abgleich und Migration ausführen.


### E05 PROD Paket 3 – isolierter CI-Lauf erfolgreich (14.11.2026)

- **Workflow:** [Run 43620391604](https://github.com/bautnhaus/jugendmannschaft/actions/runs/43620391604), Commit `4b36272b781c3afa648abdd3dce7327728ebbdfb`, PostgreSQL 17.6, Ergebnis `success`.
- **Prüfumfang:** Baseline Paket 1/2, Paket-3-Migration, Struktur/RLS/Policies/ACL/Trigger, gelbe Karte 5 und rote Karte, Audit-Fehler mit atomarem Rollback, guarded Paket-3-Rollback und Wiederherstellung der Paket-2-RPC.
- **Vorherige Fehlversuche:** Drei Läufe scheiterten im Fixture-Bootstrap an doppelter Rollenerstellung (`anon` bereits vorhanden). Ursache korrigiert; der erfolgreiche Lauf wurde auf dem bereinigten Fixture vollständig ausgeführt.
- **Grenze:** isolierte PostgreSQL-17.6-Validierung, keine Verbindung zu Supabase PROD und kein Backup-/PITR-Nachweis.
- **Status:** CI-Gate bestanden. Paket 3 bleibt bis zur abschließenden SQL-/Rollback-Review und separaten Nutzerfreigabe nicht zur PROD-Ausführung freigegeben.


### E05 PROD Paket 3 – Sperrenfundament (Freigabe ausstehend)

- **Status:** technischer Freigabekandidat auf `develop`; nicht in PROD ausgeführt.
- **Migration:** `supabase/migrations/20261114180000_e05_prod_paket_03_suspension_foundation.sql`; SHA `7f519980342bcde70379d884144a231a864a9de2`.
- **Rollback:** `supabase/rollback/20261114180000_e05_prod_paket_03_suspension_foundation_rollback.sql`; SHA `f50eec5491a741138e3a23f7934b36fb05caeeb5`; guarded, ohne CASCADE, Abbruch bei vorhandenem Datenbestand oder installierten E05-Folgeabhängigkeiten.
- **Nachkontrolle:** `docs/prod-release/E05_PROD_PAKET_03_SPERRFUNDAMENT_2026-11-14_TESTQUERIES.sql`; SHA `21f6800801e53c2765a8a46e1ea0b9b55e39ff1e`.
- **Finale CI:** [Run 43620906226](https://github.com/bautnhaus/jugendmannschaft/actions/runs/43620906226), PostgreSQL 17.6, `success`, Commit `b75e1789aafd3d3c68702ff40633e41bae5944fb`.
- **Finale SQL-Prüfung:** Paket-2-Funktionskörper live in PROD mit Paket-2-Release und Rollback-Funktionskörper abgeglichen; Funktionskörper stimmen nach Normalisierung überein. PROD-ACL: EXECUTE nur `authenticated`, nicht `anon`/`service_role`. Paket-3-Objekte/Policies fehlen in PROD wie erwartet.
- **Rollback-Gate:** erweitert um Folgepaket-4-bis-10-Objekte und spätere Nominierungsabhängigkeiten. Isolierter Rollback-Test erfolgreich.
- **Fachliche Grenze:** Paket 3 aktiviert automatische Sperrenauslösung, ist jedoch kein vollständiger Trainerworkflow. Spieltagszuordnung, Ausnahmen, Korrektur und finale Trainingsdatum-Chronologie liegen in späteren separat freizugebenden Paketen.
- **Freigabe:** technische Prüfung abgeschlossen; ausdrückliche Nutzerfreigabe zur PROD-Ausführung steht aus. Unmittelbarer Preflight/Hash-Abgleich erfolgt erst nach Freigabe.
- **Backup/PITR:** Status wurde nicht unabhängig geprüft; vor Ausführung muss ein geeigneter Wiederherstellungspunkt gemäß Betriebsprozess bestätigt werden.


## PROD-Ausführung – 14.11.2026

- **Status:** erfolgreich in Supabase PROD ausgeführt und nachkontrolliert.
- **Projekt:** `qdugtpzgefpswnnqbusd` (Jugendmannschaft, PostgreSQL 17.6).
- **Registrierte Migration:** Version `20261114174854`, Name `e05_prod_paket_03_suspension_foundation_20261114`. Die von Supabase vergebene Versionsnummer weicht vom lokalen Dateipräfix ab; dies ist der tatsächliche Eintrag in der PROD-Migrationshistorie.
- **Freigegebene SQL-Datei:** `supabase/migrations/20261114180000_e05_prod_paket_03_suspension_foundation.sql`, Git-Blob-SHA `7f519980342bcde70379d884144a231a864a9de2`.
- **Tabellen:** `training_suspensions` und `training_suspension_audit` vorhanden.
- **RLS:** auf beiden Tabellen aktiviert; jeweils eine Policy vorhanden.
- **Indizes:** 4 auf Sperren, 2 auf Sperren-Audit.
- **Audit:** Guard-Funktion vorhanden; 2 nicht-interne Audit-Trigger vorhanden.
- **Rechte:** authenticated darf Sperren lesen, nicht direkt einfügen; anon darf nicht lesen. Paket-2-RPC bleibt EXECUTE für authenticated; kein EXECUTE für anon/service_role.
- **RPC:** Live-Definition von `award_training_behavior_event(...)` enthält die Sperrenlogik.
- **Datenbestand:** unmittelbar nach Migration 0 Sperren und 0 Sperren-Audit-Einträge; keine bestehenden Ereignisdaten wurden verändert.
- **Backup/PITR:** kein unabhängiger Backup-/PITR-Nachweis. Gemäß dokumentierter Einschränkung des Supabase-Free-Plans wurde dies nicht als Release-Blocker behandelt.
- **Rollback:** nicht ausgeführt; nur für einen nötigen, gesondert geprüften Wiederherstellungsfall vorgesehen.


### DB-MIG-2026-015 – E05 PROD Paket 4: Spieltagszuordnung und Ableistung

- **Ausgeführt:** 14.11.2026 in Supabase PROD nach ausdrücklicher Nutzerfreigabe.
- **Supabase-Migration:** Version `20261114184029`, Name `e05_prod_paket_04_matchday_lifecycle_20261114`. Supabase-generierte Version weicht vom lokalen Dateipräfix ab; dies ist der tatsächliche PROD-Ledger-Eintrag.
- **SQL-Datei:** `supabase/migrations/20261114190000_e05_prod_paket_04_matchday_lifecycle.sql`; Git-Blob-SHA `9618e5a3431d88b88eeee5efba6efa94813cbfae`.
- **Rollback-Datei:** `supabase/rollback/20261114190000_e05_prod_paket_04_matchday_lifecycle_rollback.sql`; Git-Blob-SHA `859eb68407373b4a6c8940ed3c8f9c9b640efe0c`. Nicht ausgeführt.
- **Nachkontrolle:** `docs/prod-release/E05_PROD_PAKET_04_SPIELTAGSZUORDNUNG_2026-11-14_TESTQUERIES.sql`; Git-Blob-SHA `bf6707f8b556fb64f5e3938baed5994bb883ac19`.
- **CI:** [Run 43624723426](https://github.com/bautnhaus/jugendmannschaft/actions/runs/43624723426), PostgreSQL 17.6, vollständig erfolgreich.
- **PROD-Struktur:** drei Konfigurationstabellen vorhanden, RLS auf allen aktiv, drei SELECT-Policies, keine direkten Schreibrechte für authenticated, kein SELECT für anon.
- **RPCs:** vier vorgesehene RPCs SECURITY DEFINER mit festem search_path; EXECUTE nur für authenticated (nicht anon). Interner Zuordnungs-Helper nicht für authenticated ausführbar.
- **Audit:** zwei append-only Trigger auf `training_suspension_audit` vorhanden.
- **Datenbestand nach Ausführung:** 1 Club, 1 Team, 0 Sperren, 0 Sperren-Audit-Einträge; keine bestehenden Sperr-/Spieltagdaten verändert.
- **Advisor:** Health ohne Findings. Security-/Performance-Warnungen umfassen überwiegend projektweite bzw. bereits vorhandene Themen; Paket-4-bezogene Details sind im Ausführungsdossier festgehalten. Keine pauschalen Änderungen an anderen Funktionen/Policies.
- **Testgrenze:** isolierter CI-Test prüft Migration, Struktur, ACL/RPC-Verhalten, Konfigurationshierarchie und Rollback. Vollständige Abläufe mit echten offenen Sperren und realen Spieltagen wurden nicht in PROD ausgelöst; diese bleiben durch DEV-Abnahme dokumentiert.
- **Ausführungsdokumentation:** `docs/prod-release/E05_PROD_PAKET_04_SPIELTAGSZUORDNUNG_2026-11-14.md`.
- **Ergebnis:** erfolgreich ausgeführt und read-only nachkontrolliert.


## E05 PROD Paket 5 – Spieltagsausnahmen bei Sperren (14.11.2026)

- **Status:** Freigabekandidat in `develop` vorbereitet; nicht ausgeführt.
- **DEV-Referenz:** Supabase-Migrationen `20261108160747 e05_package_05_matchday_suspension_exception` und `20261108161109 e05_package_05_fix_exception_team_snapshot`.
- **PROD-Migration:** `supabase/migrations/20261114193000_e05_prod_paket_05_matchday_suspension_exception.sql`.
- **Rollback:** `supabase/rollback/20261114193000_e05_prod_paket_05_matchday_suspension_exception_rollback.sql`.
- **Nachkontrolle:** `docs/prod-release/E05_PROD_PAKET_05_SPIELTAGSAUSNAHMEN_TESTQUERIES_2026-11-14.sql`.
- **Freigabedokument:** `docs/prod-release/E05_PROD_PAKET_05_SPIELTAGSAUSNAHMEN_2026-11-14.md`.
- **Quelle:** finale DEV-Live-Definition der RPC `grant_suspension_exception(uuid,uuid,text)`, Tabellenspalten, Constraints, Indizes, SELECT-RLS-Policy und ACL read-only am 14.11.2026 ausgelesen. PROD-Preflight bestätigt: Pakete 1–4 vorhanden; Ausnahmetabelle und Grant-RPC fehlen; Sperren- und Auditbestand derzeit 0.
- **Umfang:** Ausnahmetabelle, Snapshot-Felder, Indizes/Constraints, SELECT-RLS, SECURITY DEFINER Grant-RPC mit Pflichtbegründung, Team-/Saison-/Spieltagvalidierung, Audit und Neuzuordnung über Paket-4-Funktion. Zusätzlich Audit-Linkage: `training_suspension_audit.suspension_id` nullable, `exception_id`/`changed_by_snapshot`, Ein-Subjekt-Constraint und erweiterte Audit-SELECT-Policy.
- **Zusätzlicher PROD-Befund:** Die Audit-Tabelle in PROD hatte noch `suspension_id NOT NULL` und keine `exception_id`-Spalte. Ohne Audit-Linkage-Erweiterung würde die Grant-RPC scheitern; die Abweichung ist im Paket einschließlich guarded Rollback behoben.
- **Wichtige Transparenz:** Die ursprünglichen DEV-Migrationsdateien wurden über die registrierten Versionsnummern identifiziert; die PROD-Migration ist keine byte-identische Kopie, sondern konsolidiert den finalen live ausgelesenen DEV-Stand beider Migrationen.
- **Freigabegrenze:** Keine SQL-Ausführung in DEV/PROD; keine PROD-Migrationsregistrierung; `main` unverändert. Rollback und Ausführung benötigen jeweils die vorgesehenen gesonderten Freigaben.

- **CI-Nachtrag Paket 5:** Isolierter PostgreSQL-17.6-Workflow `.github/workflows/e05-prod-package-05-ci.yml` sowie Struktur-/ACL-/Audit-Assertions und Rollback-Assertions unter `docs/prod-release/test-package-05/` ergänzt. Finaler Lauf [43635963976](https://github.com/bautnhaus/jugendmannschaft/actions/runs/43635963976), Commit `c899805befdcd5e6e5d4affc68f052ba47bdf969`: success. Migration, Struktur-/ACL-/Audit-Assertions und guarded Rollback samt Nachassertions vollständig bestanden. Erste Fehlversuche waren Testhüllenfehler und sind korrigiert. Paket 5 ist technisch zur separaten PROD-Ausführungsfreigabe vorbereitet; noch nicht ausgeführt.


### E05 PROD Paket 5 – Ausführung abgeschlossen (14.11.2026)

- Supabase-Migration `20261114202342 e05_prod_paket_05_matchday_suspension_exception_20261114` erfolgreich registriert.
- CI PostgreSQL 17.6: [Run 43635963976](https://github.com/bautnhaus/jugendmannschaft/actions/runs/43635963976) erfolgreich, inklusive Rollback-Test.
- Read-only PROD-Nachkontrolle: Tabelle, RLS/Policy, Indizes, Grant-RPC/ACL/search_path und Audit-Linkage korrekt; beide Audit-Trigger erhalten.
- Keine fachlichen Datensätze verändert oder angelegt (0 Ausnahmen, 0 Sperren, 0 Audit-Einträge).
- Ausführungsdossier: `docs/prod-release/E05_PROD_PAKET_05_SPIELTAGSAUSNAHMEN_2026-11-14.md`.
- Funktionaler End-to-End-Praxistest der Ausnahmeerteilung steht noch aus.

### E05 PROD Paket 6 – Atomarer Ausnahme-Widerruf vorbereitet

- Status: Freigabekandidat in `develop`; noch nicht ausgeführt.
- DEV-Quelle: `docs/E05_SQL_ENTWURF_WIDERRUF_AUSNAHME_MIT_NOMINIERUNGSENTFERNUNG_2026-11-12.sql`, DEV-Ausführung 13.11.2026.
- PROD-Abweichung: Der Sperr-Nominierungsschutz-Trigger fehlt in PROD nach Paket 5 und wird im Paket 6 ergänzt.
- Migration/Rollback/Assertions/Workflow liegen unter `supabase/migrations/`, `supabase/rollback/`, `docs/prod-release/test-package-06/` und `.github/workflows/e05-prod-package-06-ci.yml`.
- Isolierter PostgreSQL-17.6-CI-Lauf [43638965684](https://github.com/bautnhaus/jugendmannschaft/actions/runs/43638965684) erfolgreich, einschließlich guarded Rollback.
- Keine DEV-/PROD-Ausführung; GitHub `main` unverändert.

### E05 PROD Paket 6 – ausgeführt am 14.11.2026

- Supabase PROD Migration `20261114211343 e05_prod_paket_06_atomic_exception_revocation_20261114` erfolgreich.
- Widerrufs-RPC und synchronisierter Sperr-Nominierungsschutz-Trigger strukturell/ACL-seitig nachkontrolliert.
- Keine Produktivdaten verändert; keine Testdaten erzeugt.
- End-to-End- und Parallelitätstests bleiben vor Frontend-Rollout in DEV/isolierter Testumgebung offen.
- GitHub `main` und Frontend-Index weiterhin unverändert.
- Details: `docs/prod-release/E05_PROD_PAKET_06_ATOMARER_AUSNAHMEWIDERRUF_2026-11-14.md`.

### E05 PROD Paket 7 – kontrollierter Saisonabschluss vorbereitet

- Saisonabschluss-RPC, append-only Saisonabschluss-Audit und RLS-Lesepolicy mit ausgewähltem Super-Admin-Teamkontext als PROD-Paket vorbereitet.
- DEV-Quellen und zwei erfolgreiche DEV-Migrationen vom 08.11.2026 dokumentiert.
- Isolierter PostgreSQL-17.6-CI-Lauf [43642743485](https://github.com/bautnhaus/jugendmannschaft/actions/runs/43642743485) erfolgreich, einschließlich guarded Rollback.
- Paket 7 noch nicht in PROD ausgeführt; kein Frontend-/main-Deploy.
- Details: `docs/prod-release/E05_PROD_PAKET_07_KONTROLLIERTER_SAISONABSCHLUSS_2026-11-14.md`.

### E05 PROD Paket 7 – Saisonabschluss vorbereitet

- DEV-Quellen und finale Super-Admin-Audit-RLS-Korrektur nachvollzogen.
- PROD-Migration und guarded Rollback angelegt.
- Isolierter PostgreSQL-17.6-CI-Lauf [43642771857](https://github.com/bautnhaus/jugendmannschaft/actions/runs/43642771857) erfolgreich, inklusive Saisonabschluss-Funktionstest, Rollen-Negativtests und Rollback.
- Keine PROD- oder DEV-Ausführung; GitHub `main` und Frontend unverändert.
- Details: `docs/prod-release/E05_PROD_PAKET_07_KONTROLLIERTER_SAISONABSCHLUSS_2026-11-14.md`.

### E05 PROD Paket 7 – kontrollierter Saisonabschluss erfolgreich ausgeführt (14.11.2026)

- Supabase PROD Migration `20261114213745 e05_prod_paket_07_controlled_season_closure` erfolgreich registriert.
- Audit-Tabelle `team_season_closure_audit`, append-only Trigger, finale Super-Admin-Teamkontext-RLS-Policy und RPC `close_team_season(uuid,text)` strukturell und ACL-seitig read-only nachkontrolliert.
- Audit-SELECT ausschließlich für `authenticated` via Teammitgliedschaft oder explizit ausgewähltem Teamkontext; keine direkten Schreibrechte für `authenticated`/`anon`.
- Datenbestand unverändert: 1 aktive Saison (`2026/2027`), 0 offene Sperren, 0 Sperren-Auditzeilen, 0 Saisonabschluss-Auditzeilen. Die Saisonabschluss-RPC wurde nicht aufgerufen.
- Security Advisor: 50 SECURITY DEFINER-Warnungen (eine zusätzliche, erwartete Warnung für die neue autorisierte RPC); bestehende globale Hinweise nicht Teil dieses Pakets. Health Advisor ohne Findings.
- CI PostgreSQL 17.6: [Run 43642771857](https://github.com/bautnhaus/jugendmannschaft/actions/runs/43642771857) erfolgreich einschließlich guarded Rollback.
- Rollback nicht ausgeführt; nach erstmaliger Saisonabschluss-Auditierung ist er absichtlich gesperrt.
- Vollständiger Ausführungsnachweis: `docs/prod-release/E05_PROD_PAKET_07_KONTROLLIERTER_SAISONABSCHLUSS_2026-11-14.md` und `DB_MIGRATION_LOG.md`.

### E05 PROD Paket 8 – Vorzeitiger Sperrausgleich vorbereitet (14.11.2026)

- Status: in Supabase PROD erfolgreich ausgeführt und nachkontrolliert (Ledger `20261114222833`).
- PROD-Baseline: Pakete 1–7 in der PROD-Migrationshistorie bestätigt; Paket-8-Objekte fehlen.
- DEV-Quelle und DEV-Abnahme vom 08.11.2026 geprüft; Positiv-, Negativ-, Berechtigungs- und Regressionstests dokumentiert.
- PROD-spezifische Abgrenzung: Die bestehende PROD-Paket-2-`award_training_behavior_event`-RPC wird nur um den zusätzlichen `applied_at`-Zeitanker ergänzt. Spätere DEV-Paket-9/10- und DB-MIG-2026-010/011-Logik wird nicht vorgezogen.
- Migration: `supabase/migrations/20261114230000_e05_prod_paket_08_early_suspension_reset.sql`; Blob-SHA `0a302bf476aea108e44e9c7287f9a45944f296cc`.
- Guarded Rollback: `supabase/rollback/20261114230000_e05_prod_paket_08_early_suspension_reset_rollback.sql`; Blob-SHA `7c8f358ded8e1f077addfa1d96b6bee3f7f98337`.
- Read-only Nachkontrolle: `docs/prod-release/E05_PROD_PAKET_08_VORZEITIGER_SPERRAUSGLEICH_TESTQUERIES_2026-11-14.sql`.
- Isolierter PostgreSQL-17.6-CI-Lauf [43645581297](https://github.com/bautnhaus/jugendmannschaft/actions/runs/43645581297), Commit `8b45a76aa23f77f452ec38c70ea1219d0468209a`: success. Migration, Tabellen/RLS/ACL, Statusübergänge, automatische Stornierungen, Audit, Source-Rückführung und guarded Rollback erfolgreich.
- Testgrenze: CI nutzt eine synthetische Minimal-Baseline und ersetzt keine authentifizierten Supabase-End-to-End-Tests oder den Live-PROD-Preflight.
- PROD-Ausführung am 14.11.2026 erfolgreich; DEV, GitHub `main` und Frontend unverändert.
- Vollständiges Freigabedossier: `docs/prod-release/E05_PROD_PAKET_08_VORZEITIGER_SPERRAUSGLEICH_2026-11-14.md`.

**Hinweis:** `DB_MIGRATION_LOG.md` wird gemäß seiner verbindlichen Regel erst nach einer tatsächlich begonnenen schreibenden SQL-Ausführung ergänzt; die Vorbereitung allein ist dort kein Ausführungsdatensatz.

### E05 PROD Paket 8 – Vorheriger Live-Preflight-Hinweis (14.11.2026, durch spätere Entscheidung abgelöst)

- Benutzerfreigabe zur PROD-Ausführung liegt vor.
- Live-Projekt verifiziert: `qdugtpzgefpswnnqbusd`, ACTIVE_HEALTHY, PostgreSQL 17.6; DEV-Projekt nicht verwendet.
- PROD-Migrationshistorie enthält E05 Pakete 1–7; Paket-8-Objekte fehlen. Exakter Paket-2-Quelltextanker vorhanden. Read-only-Datenbefund: 1 aktive Saison, 0 offene Sperren.
- Organisation läuft auf Free Plan. Ein wiederherstellbarer Backup-/PITR-Punkt konnte nicht bestätigt werden; Supabase dokumentiert Backup-Download-Beschränkungen im Free Plan und PITR als kostenpflichtiges Add-on.
- Der Backup-/PITR-Hinweis wurde anschließend mit dem Projektverantwortlichen geklärt: Der bisherige PROD-Release-Prozess ohne kostenpflichtiges Backup/PITR soll fortgeführt werden. Die Zusatzbedingung wurde daher nicht als Release-Gate angewendet.
- Paket 8 wurde danach am 14.11.2026 erfolgreich in PROD ausgeführt und nachkontrolliert. Maßgeblich ist der Ausführungsnachweis in `DB_MIGRATION_LOG.md` und Abschnitt 10 des Paket-8-Dossiers.



### E05 PROD Paket 8 – Ausführung abgeschlossen (14.11.2026)

- Supabase PROD Migration `20261114222833 e05_prod_paket_08_early_suspension_reset`: `success: true`.
- Nachkontrolle erfolgreich: Tabellen/RLS/Policies, Indizes, Constraints, Trigger, Funktionen und RPC-ACL geprüft.
- Datenbestand: 0 Reset-Zeilen, 0 Audit-Zeilen; 1 aktive Saison, 0 offene Sperren. Keine fachlichen Daten verändert.
- Keine DEV-, `main)- oder Frontend-Änderung.
- Vollständiger Nachweis: `DB_MIGRATION_LOG.md` (DB-MIG-2026-019) und Paket-8-Dossier Abschnitt 10.


### E05 PROD Paket 9 – erfolgreich in PROD ausgeführt (15.11.2026)

- Zweck: manuelle Umordnung offener Sperren sowie Stornierung/Wiederherstellung fehlerhafter gelber und roter Kartenereignisse.
- DEV-Quelle und Korrekturen: drei erfolgreich ausgeführte DEV-Migrationen 20261108212745, 20261108213035, 20261108213211; DEV-Abnahmedokumentation vorhanden.
- PROD-Live-Preflight: Paket 1–8 vorhanden; Paket-9-Funktionen und manual_target_locked fehlen; Event-Audit-Snapshot-Spalte fehlt; Suspension-Audit-Snapshot-Spalte bereits vorhanden; 0 Events, 0 Event-Audits, 0 Sperren, 0 Sperren-Audits.
- Paket-9-Migration supabase/migrations/20261114235000_e05_prod_paket_09_manual_suspension_card_correction.sql auf develop vorbereitet. DEV-Korrekturen 9.1 (PERFORM-Spielerlock) und 9.2 (authenticated EXECUTE grant) integriert.
- Paket 10 / DB-MIG-2026-010 wird nicht vorgezogen: Spielartenfilterung bleibt in Paket 9 bestehen; Paket-10-Trainingstagchronologie bleibt getrennt.
- Isolierte PostgreSQL-17.6-CI: Run 43648820383, success. Ein vorheriger Testlauf scheiterte nur an einer Groß-/Kleinschreibung in einer Assertion; Test korrigiert, finaler Lauf vollständig erfolgreich.
- Kein automatischer Rollback vorbereitet, entsprechend der DEV-Abnahme; Rückbau nur nach gesonderter datenbewusster Prüfung.
- PROD-Ausführung erfolgreich: Supabase-Migrationsversion 20261115051236, Name e05_prod_paket_09_manual_suspension_card_correction. Read-only Nachkontrolle vollständig erfolgreich; Details und Ausführungsnachweis stehen in DB_MIGRATION_LOG.md (DB-MIG-2026-020) sowie im Paket-9-Dossier Abschnitt 10.
- Vollständiges Dossier: docs/prod-release/E05_PROD_PAKET_09_MANUELLE_SPERREN_UND_KARTENKORREKTUR_2026-11-14.md.


### E05 PROD Paket 10 – vorbereitet, PROD-Freigabe ausstehend (15.11.2026)

- **Vorgesehene Katalognummer:** DB-MIG-2026-021.
- **Scope:** finale DEV-Funktionsstände aus DB-MIG-2026-008 (Trainingsdatum-Chronologie) und DB-MIG-2026-010 (alle geplanten Spieltage, unabhängig von game_type) werden als eine atomare PROD-Migration zusammengeführt.
- **Nicht enthalten:** DB-MIG-2026-009 read-only Spielarten-RPCs (im aktuellen Frontend nicht verwendet und für die finale All-Matchday-Regel nicht erforderlich); DB-MIG-2026-011 Nominierungsprüfung bleibt separates Paket.
- **Migration:** supabase/migrations/20261115090000_e05_prod_paket_10_training_date_suspension_chronology.sql; Blob-SHA bc61c1a380001e2952babd99117b17114a6d5459.
- **Rollback:** supabase/rollback/20261115090000_e05_prod_paket_10_training_date_suspension_chronology_rollback.sql; Blob-SHA c61f2a46b8e148638ba71dca8b1fade25594472a. Stellt die vor Paket 10 live aus PROD ausgelesenen fünf Funktionsdefinitionen wieder her; keine Daten-/Schemaänderung.
- **PROD-Preflight:** Pakete 1–9 vorhanden; die fünf Funktionen stehen noch auf Paket-8-/Paket-9-Verhalten; 0 Events, 0 Sperren und 0 offene Sperren. Keine PROD-Änderung während der Vorbereitung.
- **DEV-Diagnose:** 23 Ereignisse, 7 offene Sperren, 3 manuell geschützte Zuordnungen; 0 offene Sperren ohne Ziel; 0 Ziel-/Chronologieabweichungen.
- **CI:** GitHub Actions Run 43681502047, PostgreSQL 17.6, success. Exakte Paket-8-, Paket-9- und Paket-10-Migrationen angewendet; Assertions erfolgreich; guarded Rollback und Rollback-Assertions ebenfalls erfolgreich. Frühere CI-Fehler waren Testhüllenfehler und wurden korrigiert.
- **Änderungsumfang:** fünf vorhandene Funktionsdefinitionen; keine Tabellen, Spalten, Daten, Trigger, RLS-Policies oder Grants werden geändert.
- **Frontend:** manuelle Korrekturauswahlliste muss später noch nach dem Auslöser-Trainingsdatum filtern. Frontend bleibt in diesem DB-Paket unverändert.
- **PROD:** noch nicht ausgeführt; gesonderte ausdrückliche Freigabe erforderlich. DB_MIGRATION_LOG.md wird erst nach tatsächlicher PROD-Ausführung ergänzt.
- **Dossier:** docs/prod-release/E05_PROD_PAKET_10_TRAININGSDATUM_CHRONOLOGIE_2026-11-15.md.


## AP03 – Superadmin-Kontext und RLS-Härtung (DEV, 15.11.2026)

- DEV-Migration `20261115114440 ap03_superadmin_context_rls_hardening_dev` erfolgreich ausgeführt.
- `public.is_club_admin(uuid)` bindet Superadmin-Zugriff jetzt an den explizit ausgewählten Verein.
- SELECT-Policies auf `club_members`, `club_member_roles` und `teams` entfernen den pauschalen Superadmin-Bypass.
- `user_club_context` und `user_team_context` besitzen nun jeweils eine SELECT-Policy ausschließlich für den eigenen Benutzer.
- RLS bleibt auf allen fünf Tabellen aktiviert; Funktionseigenschaften und EXECUTE-ACL blieben unverändert.
- Keine fachlichen Daten oder Tabellenstrukturen verändert.
- Authentifizierte Positiv-/Negativ-Praxistests stehen noch aus. PROD unverändert; separate Freigabe erforderlich.
- Ausführungsnachweis: `DB_MIGRATION_LOG.md` (DB-MIG-2026-022); Dossier: `docs/AP03_SUPERADMIN_CONTEXT_RLS_HARDENING_DEV_2026-11-15.md`.


## AP03 – PROD-Härtung set_updated_at und Team-Kontext (15.11.2026)

- PROD-Migration `20261115134422 ap03_prod_set_updated_at_and_team_context_hardening` erfolgreich ausgeführt.
- `set_updated_at()` besitzt nun `search_path=pg_catalog, public`; SECURITY INVOKER, Owner, ACL und alle sechs Trigger blieben erhalten.
- `teams_select_context_admin` bindet Superadmin-Zugriff an `can_manage_club_context(teams.club_id)` statt an einen pauschalen Superadmin-Bypass.
- Vereinsmitglieds- und Self-only-Kontext-Policies blieben unverändert.
- Keine fachlichen Daten, Tabellenstrukturen, Grants oder Storage-Objekte geändert.
- Health Advisor ohne Findings; 54 bestehende SECURITY-DEFINER-Hinweise und ein Auth-Passwortschutz-Hinweis verbleiben projektweit.
- Ausführungsnachweis: `DB_MIGRATION_LOG.md` (DB-MIG-2026-023); Dossier: `docs/prod-release/AP03_PROD_SET_UPDATED_AT_TEAM_CONTEXT_HARDENING_2026-11-15.md`.


## DEV – Sichere Superadmin-Vereinsauswahl (15.11.2026)

- Neue RPC `get_super_admin_clubs()` gibt ausschließlich Vereins-ID, Name, Kurzname und Wappenpfad an authentifizierte Superadmins zurück.
- Direkte SELECT-Policy auf `clubs` ist jetzt kontextgebunden: `is_club_member(id) OR is_club_admin(id)`; neutraler Superadmin erhält keine direkten Vereinszeilen.
- Frontend `loadSuperAdminClubs()` in `develop` auf die neue RPC umgestellt.
- DEV-Tests bestanden: neutraler Superadmin – direkter SELECT 0, Picker-RPC 1; nach Kontextauswahl direkter SELECT 1; normaler Nutzer – Picker-RPC 0; anonymer RPC-Aufruf verweigert.
- Migrationen: DB-MIG-2026-024 (Ledger `20261115135639`) und DB-MIG-2026-025 (Ledger `20261115135825`).
- Ausführungs- und Testdetails: `docs/DEV_SUPERADMIN_CLUB_PICKER_RLS_2026-11-15.md`.
- PROD nicht verändert.


## 15.11.2026 – DB-MIG-2026-026 (PROD) – ausgeführt

Die letzte noch erforderliche DB-Ergänzung für den Superadmin-Start ist vorbereitet: `public.get_super_admin_clubs()`. Der Live-PROD-Abgleich bestätigte, dass die `clubs`-SELECT-Policy und `is_club_admin()` bereits kontextgebunden sind; AP03 PROD-Härtung ist abgeschlossen. Es wird daher keine bestehende RLS-Regel erneut geändert.

- Migration: `supabase/migrations/20261115170000_superadmin_club_picker_rpc_prod.sql`
- Rollback: `supabase/rollback/20261115170000_superadmin_club_picker_rpc_prod_rollback.sql`
- Dossier: `docs/prod-release/DB_MIG_2026_026_SUPERADMIN_CLUB_PICKER_PROD_2026-11-15.md`
- Status: erfolgreich in PROD ausgeführt am 15.11.2026; Ledger-Version `20261115151239`.
- Frontend/`index.html` und `main` unverändert.

### DB-MIG-2026-026 – PROD-Ausführung abgeschlossen (15.11.2026)

- Supabase meldete `success: true`; Live-Migrationshistorie bestätigt `20261115151239 – superadmin_club_picker_rpc_prod`.
- Read-only Postflight: RPC vorhanden; Rückgabe `id, name, short_name, crest_path`; SECURITY DEFINER, Owner postgres, fester search_path.
- EXECUTE-Rechte: authenticated ja, anon nein, PUBLIC nein.
- Die vorhandene kontextgebundene clubs-SELECT-Policy ist unverändert geblieben.
- Ausschließlich die neue RPC wurde ergänzt; keine Tabellen-/Daten-/RLS-/Trigger-/Storage-Änderung.
- Die Frontend-UI-Prüfung ist nach Deploy PROD noch durchzuführen. `main` und `index.html` wurden nicht manuell geändert.


## 17.11.2026 – Epic 23 / Paket 1 – SQL vorbereitet, nicht ausgeführt

- **Umgebung:** ausschließlich Supabase DEV vorgesehen (Projekt pzazqvvoruqnqhcorbwx); PROD unverändert.
- **Objekte (geplant):** `matchday_nomination_reminders`, `matchday_nomination_reminder_audit`, Create-/Cancel-RPCs, Erfüllungstrigger und Audit-Schutztrigger.
- **Migration:** `supabase/migrations/20261117120000_epic23_nomination_reminder_foundation_dev.sql`.
- **Rollback:** `supabase/rollback/20261117120000_epic23_nomination_reminder_foundation_rollback.sql`.
- **Postflight:** `docs/E23_PAKET_01_VERIFICATION_2026-11-17.sql`.
- **Testplan/Dossier:** `docs/E23_PAKET_01_DEV_TESTPLAN_2026-11-17.md`, `docs/E23_PAKET_01_DB_GRUNDLAGE_2026-11-17.md`.
- **Status:** ausschließlich vorbereitet und auf develop dokumentiert. Nicht in DEV oder PROD ausgeführt; keine DB-Objekte geändert. Die Ausführung und Verifikation sind offen.


### DB-MIG-2026-027 – Epic 23 Paket 1: Nominierungsvormerkung (DEV) – ausgeführt

- **Umgebung:** Supabase DEV – Projekt pzazqvvoruqnqhcorbwx.
- **Tatsächliche Ledger-Version:** 20261117123114; **Migrationsname:** epic23_nomination_reminder_foundation_dev.
- **Status:** erfolgreich ausgeführt am 17.11.2026; keine Fehler von Supabase gemeldet.
- **Migration:** `supabase/migrations/20261117120000_epic23_nomination_reminder_foundation_dev.sql`.
- **Ausgeführte Fassung:** Commit vor Ausführung mit Verfügbarkeitsprüfung bei vorhandener matchday_players-Zeile.
- **Postflight:** Tabellen vorhanden, RLS aktiv; SELECT-Policies für Teammitglieder/ausgewählten Superadmin-Kontext vorhanden; beide Trigger aktiv; Create-/Cancel-RPCs SECURITY DEFINER, Owner postgres, fester search_path; EXECUTE authenticated ja, anon/PUBLIC nein; Triggerfunktionen nicht direkt ausführbar.
- **Tabellenrechte:** authenticated SELECT; keine direkten Client-Schreibrechte. Service role administrative Rechte.
- **Datenbestand direkt nach Migration:** 0 Reminder-Datensätze, 0 Audit-Datensätze.
- **Funktionstests:** noch offen; Paket 1 ist strukturell installiert, aber noch nicht fachlich abgenommen.
- **Rollback:** vorhanden, nicht ausgeführt.
- **PROD:** nicht ausgeführt und unverändert.


## 17.11.2026 – Epic 23 Paket 1 Hotfix 1 und DEV-Tests

- Hotfix zur Fulfillment-Zeitprüfung erfolgreich in DEV ausgeführt.
- 14/14 ausgeführte Funktions- und RLS-Assertions nach Hotfix bestanden.
- Testdaten ausschließlich transaktional angelegt und vollständig zurückgerollt.
- Noch offene Konkurrenz-/Sonderrollen-Tests siehe `docs/E23_PAKET_01_DEV_TESTPLAN_2026-11-17.md`.


## 17.11.2026 – Epic 23 Hotfix 2 und ergänzende DEV-Tests

- Hotfix 2 serialisiert den Fulfillment-Trigger mit der Create-RPC über denselben spielerbezogenen Advisory-Lock.
- Parallele Create-Aufrufe und paralleles Create/Nominierung erfolgreich getestet.
- Audit DELETE/TRUNCATE sowie Cross-Team-RPC-Schutz erfolgreich getestet.
- Gezielter Zwischenfehler-/Rollbacktest und Superadmin-Kontexttest bleiben offen.


## 17.11.2026 – Abschluss Paket 1 Epic 23

- Fehler-/Rollbacktest der Create-RPC bestanden: keine Teiländerungen nach absichtlich fehlschlagendem Audit-INSERT.
- Superadmin-Zugriff mit explizitem Teamkontext erlaubt; ohne Teamkontext abgelehnt.
- Paket 1 Datenbanktests vollständig abgeschlossen. Keine Frontend- oder PROD-Änderung.


## 17.11.2026 – Epic 23 Paket 2 (DEV)

- Neue Read-API public.get_matchday_nomination_reminders(uuid) installiert.
- Liefert offene Vormerkungen und Begründung für einen späteren Spieltag; blendet Spieler aus, die für den Zielspieltag bereits nominiert sind.
- Berechtigungs- und API-Tests bestanden.
- Keine Frontend- oder PROD-Änderung.


## 17.11.2026 – Epic 23 Paket 3 (DEV)

- Read-API zeigt offene Nominierungsvormerkungen bereits am Ausgangsspieltag an, sofern der Spieler dort nicht nominiert ist.
- Wird die Nominierung, die eine Vormerkung erfüllt hat, wieder entfernt, wird die Vormerkung automatisch wieder geöffnet, sofern keine andere spätere Nominierung besteht.
- Wiederöffnung wird revisionssicher im append-only Audit protokolliert.
- DEV-Migration: `20261117180000_epic23_nomination_reminder_reopen_dev`; Dossier: `docs/E23_PAKET_03_DB_REOPEN_2026-11-17.md`.
- Frontend-/Empfehlungsanpassungen sind separat; PROD unverändert.

## Epic 23 – PROD-Releasevorbereitung (18.11.2026)

- E23 wurde in DEV fachlich und technisch abgenommen; die manuelle Theme-, Dialog-, Vormerkungs-, Erfüllungs-, Wiederöffnungs- und Spieltagwechselprüfung ist dokumentiert.
- Die sechs in DEV ausgeführten Datenbankmigrationen wurden als sechs separate PROD-Migrationen vorbereitet. Es wird bewusst kein monolithisches SQL-Paket verwendet.
- PROD-Basisabgleich (read-only): erforderliche Tabellen/Spalten und Kontext-Hilfsfunktionen vorhanden; E23-Zieltabellen und -RPCs fehlen.
- PROD-Migrationen:
  1. `20261118100000_epic23_nomination_reminder_foundation_prod`
  2. `20261118101000_epic23_nomination_reminder_fulfillment_hotfix_prod`
  3. `20261118102000_epic23_nomination_reminder_concurrency_hotfix_prod`
  4. `20261118103000_epic23_nomination_reminder_read_api_prod`
  5. `20261118104000_epic23_nomination_reminder_reopen_prod`
  6. `20261118105000_epic23_reopened_audit_action_hotfix_prod`
- **Status:** Paket 1 am 18.11.2026 erfolgreich in PROD ausgeführt (Ledger `20261118070757`) und nachkontrolliert; Pakete 2–6 vorbereitet, nicht ausgeführt.
- **Frontend:** nach Abschluss und Postflight aller sechs DB-Schritte erfolgt der reguläre PROD-Deploy von `develop` nach `main`; keine separate Frontend-Isolation. Bis dahin bleiben `main` und PROD-Frontend unverändert.
- Dossier: `docs/prod-release/E23_PROD_RELEASE_PREPARATION_2026-11-18.md`.


## 18.11.2026 – IMG-SEC-01 Paket 1A: Fundament private Bildspeicherung (DEV)

- Neue Spalte players.photo_path und privater Bucket player-photos angelegt.
- Storage-RLS für Spielerfotos: Lesen, Hochladen, Ersetzen und Löschen durch alle Mitglieder der betreffenden Mannschaft; die Player-ID wird gegen players.team_id geprüft.
- Profilbild-Lesezugriff als Storage-Policy ergänzt; profiles_select blieb unverändert.
- Vereinsasset-SELECT auf Vereinsmitgliedschaft bzw. Vereinsadmin-Kontext erweitert; vorhandene Schreibrechte blieben unverändert.
- Policy-Helper nach Ausführung in das nicht öffentlich exponierte private-Schema verschoben.
- Postflight strukturell bestanden; player-photos ist leer. Keine bestehenden Bilddaten migriert.
- profile-avatars und club-assets bleiben bis zum Frontend-Cutover öffentlich; Frontend und PROD unverändert.
- Dossier: docs/IMG_SEC_01_PAKET_1A_PRIVATE_IMAGE_STORAGE_2026-11-18.md.


## 19.11.2026 – IMG-SEC-02 Profilbild-Härtung (DEV-Migration vorbereitet)

- Versionierte Migration `20261119161952_img_sec_02_profile_avatar_hardening_v1_0_0_dev` in `supabase/migrations/` angelegt.
- Enthält zentrale Pfadvalidierung, Profil-Trigger, Härtung der Profil-RPCs sowie Storage-Policies für INSERT/UPDATE/DELETE.
- Bestehende Profilbild-SELECT-Regel bleibt unverändert; öffentliche Buckets werden in diesem Schritt nicht umgestellt.
- **Wichtig:** Datei ist nur vorbereitet und dokumentiert. Nicht auf Supabase DEV oder PROD ausgeführt. Die Nutzerfreigabe umfasst die Erstellung der Datei, nicht die Ausführung.
- Ausführungsfreigabe, Postflight und Praxistests stehen noch aus.


- Ergänzung IMG-SEC-02 Migration: Admin-Profil-RPCs erhalten kontrollierte Legacy-Kompatibilität. Unveränderte bereits gespeicherte Avatarwerte blockieren reine Profil-/Namensänderungen nicht; neue/geänderte Pfade müssen das definierte Format erfüllen. Migration weiterhin nur vorbereitet, nicht ausgeführt.


## 19.11.2026 – IMG-SEC-02 DEV-Migrationspaket vollständig vorbereitet

- Migration DB-MIG-2026-038 um exakte Preflight-Prüfung der Rollen-/Kontext-Funktionen ergänzt.
- Rollback-Skript erstellt: `supabase/rollback/20261119161952_img_sec_02_profile_avatar_hardening_rollback_dev.sql`.
- Testplan erstellt: `docs/IMG_SEC_02_DEV_TESTPLAN_2026-11-19.md`.
- Read-only Postflight-SQL erstellt: `docs/IMG_SEC_02_POSTFLIGHT_READONLY.sql`.
- Keine Ausführung auf Supabase DEV, keine Änderung an Daten oder Storage und keine PROD-Änderung.


- **DEV-Ausführung IMG-SEC-02:** Supabase-Ledger-Version `20261119161952`; Migration erfolgreich registriert. Read-only Postflight bestanden. Keine Datenzeilen oder Storage-Objekte verändert. Öffentliche Bucket-Einstellungen bleiben für den separaten IMG-SEC-03-Cutover unverändert.


- Nach erfolgreicher DEV-Migration wurden die Rollenprüfungen (Teamadmin, Trainer, Vereinsadmin, Superadmin im ausgewählten Kontext) und synthetischen Pfadtests erfolgreich ausgeführt. Die manuellen App-/iPhone-Tests bleiben offen.


- **19.11.2026 – IMG-SEC-03 in DEV:** Buckets `profile-avatars` und `club-assets` auf privat gesetzt. Ledger-Version `20261119163443`. Keine Storage-Objekte oder Policies verändert. Automatisierter Postflight bestanden; manuelle App-/Rollen-/Direkt-URL-Tests offen. PROD unverändert.


- **IMG-SEC-03 manueller DEV-Test:** Profilbild und Vereinslogo werden korrekt angezeigt; Profilbild hochladen, ändern und entfernen funktioniert; Anzeige nach erneutem Login bestätigt. Öffentliche URL-Negativtests noch nicht separat bestätigt.


- **19.11.2026 – IMG-SEC Security/PROD-Vorbereitung:** DEV-RLS-Simulationen bestanden; direkter HTTP-Negativtest noch offen. PROD ausschließlich read-only geprüft. Vier PROD-Migrationen und drei Rollbacks vorbereitet; isolierter Frontend-Release-Branch erstellt. Keine PROD-Änderung.


## 04.12.2026 – AP-BR02 Receipt-/Attempt-Grundlage in DEV ausgeführt

- Supabase DEV-Projekt: `pzazqvvoruqnqhcorbwx` (Jugendmannschaft DEV).
- Migration `20261204063000_ap_br02_restore_receipt_attempt_foundation_dev` erfolgreich ausgeführt und im Supabase-Ledger unter Version **`20261204145315`** registriert.
- Angelegt: privates Schema `ap_br02_private` mit `restore_receipts` und `restore_attempts`.
- Beide Tabellen: RLS und FORCE RLS aktiv; keine Policies; kein Schema-USAGE und keine Tabellenrechte für `anon`, `authenticated` oder `service_role`.
- Postflight: beide Tabellen vorhanden und leer; Constraints, PK/FK-Struktur und Kommentare sichtbar. Keine Receipt-/Attempt-Datensätze angelegt.
- Keine Fachdaten, Spieler-/Trainings-/Spieltagsdaten oder Storage-Objekte verändert. Keine RPC und kein Edge-Function-Deploy angelegt.
- PROD-Projekt `qdugtpzgefpswnnqbusd` unverändert.
- Release-Quelle: `supabase/migrations/20261204063000_ap_br02_restore_receipt_attempt_foundation_dev.sql`; Rollback: `supabase/rollback/20261204063000_ap_br02_restore_receipt_attempt_foundation_dev_rollback.sql`.
- Vollständiger Ausführungs-/Postflight-Nachweis: `docs/AP_BR02_RECEIPT_ATTEMPT_FOUNDATION_DEV_2026-12-04.md`.


## 04.12.2026 – AP-BR02 Receipt-Erstellungs-RPC V1 vorbereitet (RS05.32)

- Versionierte SQL-Migration: `supabase/migrations/20261204160000_ap_br02_restore_receipt_issue_rpc_v1.sql`.
- Versioniertes Rollback: `supabase/rollback/20261204160000_ap_br02_restore_receipt_issue_rpc_v1_rollback.sql`.
- Private SECURITY DEFINER-Implementierung plus schmaler authentifizierter PostgREST-Wrapper; Actor aus `auth.uid()`; Team-/Clubkontext wird serverseitig geprüft.
- 15-Minuten-Receipt-TTL aus einem Transaktionszeitpunkt; identische aktive Receipts werden wiederverwendet.
- Fail-closed: keine Skip-Konflikt-IDs zulässig, bis die Preview stabile IDs bereitstellt.
- Statischer Deno-Vertragstest ergänzt und CI-Workflow erweitert; Lauf noch nicht bestätigt.
- **Nur auf develop vorbereitet; nicht in DEV/PROD ausgeführt.** Kein RPC-Live-Test und kein Edge-Function-Deploy.
- Fingerprints müssen vor produktiver Nutzung in Preview und Apply serverseitig kanonisch berechnet und erneut geprüft werden.
- Detaillierter Status: `docs/AP_BR02_RESTORE_STATUS_HANDOFF_2026-11-28.md`, Abschnitt RS05.32.


## AP-BR02 RS05.32 – Receipt-Ausgabe-RPC V1: Korrektur der Club-Bindung (04.12.2026)

- Read-only Constraint-Prüfung in DEV: der bestehende eindeutige Receipt-Schlüssel bindet Preview-ID, Actor, Team, Paket-/Preview-/Ziel-Fingerprint und Contract-Version; `selected_club_id` ist nicht Teil dieses Schlüssels.
- Die versionierte Receipt-RPC speichert deshalb einen kanonischen Club-Anker: `selected_club_id = teams.club_id` für jeden Team-Receipt, sowohl bei Teamadmins als auch bei Vereinsadmins. Lookup, Insert und Rückgabewert verwenden denselben aufgelösten Wert.
- Der vom Aufrufer gelieferte Clubkontext bleibt Bestandteil der Berechtigungsprüfung für Vereinsadmins; ein abweichender Kontext wird abgewiesen. Keine Tabellen-Constraint- oder Schemaänderung.
- Statischer Migrationstest ergänzt. CI Run #113 erfolgreich; DEV-Web-Deploy Run #2084 erfolgreich (nur Web-App, keine Edge Function).
- **SQL nicht ausgeführt.** Keine DEV-/PROD-DB-Änderung, keine RPC-Live-Prüfung, keine Receipt-Daten.
- Quelle: `supabase/migrations/20261204160000_ap_br02_restore_receipt_issue_rpc_v1.sql`; Rollback: `supabase/rollback/20261204160000_ap_br02_restore_receipt_issue_rpc_v1_rollback.sql`.
- Ausführungsjournal: `DB_MIGRATION_LOG.md`, Eintrag `DB-MIG-2026-APBR02-RS0532`.


## AP-BR02 – selected_club_id Spaltenkommentar angeglichen (05.12.2026)

- Die Receipt-RPC-Migration aktualisiert den Kommentar der Spalte restore_receipts.selected_club_id: kanonischer Club-Anker aus teams.club_id für jeden Team-Receipt; vom Aufrufer ausgewählter Vereinskontext wird separat bei der Vereinsadmin-Berechtigung geprüft.
- Keine Daten- oder Constraint-Änderung.
- CI Run #117 erfolgreich; DEV-Web-Deploy Run #2095 erfolgreich.
- SQL-Migration nicht ausgeführt; DEV-Datenbank und PROD unverändert.


## AP-BR02 – Receipt-Issue-RPC V1 in DEV ausgeführt (05.12.2026)

- Migration 20261205045216_ap_br02_restore_receipt_issue_rpc_v1 erfolgreich in Supabase DEV ausgeführt und im Migrationsledger registriert.
- Private Implementierung und öffentlicher authenticated-Wrapper angelegt.
- Postflight bestätigt SECURITY DEFINER, Owner postgres, festen search_path; private Funktion nur postgres ausführbar, Wrapper durch postgres und authenticated ausführbar. Kein EXECUTE für PUBLIC, anon oder service_role.
- RLS + FORCE RLS auf Receipt-/Attempt-Tabellen aktiv; beide Tabellen enthalten weiterhin 0 Datensätze.
- Keine Fachdatenänderung; kein Receipt ausgestellt; kein Apply/Restore. PROD unverändert.
- Authentifizierte End-to-End-Positiv-/Negativtests stehen noch aus.
- Rollback-Quelle: supabase/rollback/20261204160000_ap_br02_restore_receipt_issue_rpc_v1_rollback.sql (nicht ausgeführt).


## 13.12.2026 – E24 Paket 1a: Zugehörigkeitszeiträume in DEV ausgeführt

- Migration `20261213131307_e24_paket_1a_player_team_memberships_dev` (Datei `20261213140000_…`) in Supabase DEV ausgeführt; Nachweis DB-MIG-2026-E24-1A in `DB_MIGRATION_LOG.md`.
- Neue Tabelle `public.player_team_memberships`: `id`, `player_id` (FK `players`, CASCADE), `team_id` (FK `teams`, CASCADE), `valid_from`, `valid_to`, `start_reason` (Paket 1: nur `initial`), `end_reason`, `created_at`, `created_by` (FK `auth.users`, SET NULL). Paket-1-Regel `ptm_paket1_initial_open`: nur offene `initial`-Zeiträume. Höchstens ein offener Zeitraum je Spieler (partieller Unique-Index).
- Befüllt mit 46 Zeiträumen (je Spieler einer ab `players.created_at`).
- Trigger auf `players`: `e24_players_create_initial_membership` (AFTER INSERT) und `e24_players_sync_initial_membership_start` (AFTER UPDATE OF created_at); Funktionen SECURITY DEFINER mit festem `search_path`, nicht für `anon`/`authenticated` ausführbar.
- RLS aktiv; Lesen über `is_team_member(team_id)` oder `has_selected_team_context(team_id)`; `authenticated` nur SELECT, keine Client-Schreibrechte.
- Unverändert: `players` (Spalten, Policies, `prevent_player_team_change`), E05/E23, Backup. PROD unverändert.
- Rollback-Quelle: `supabase/rollback/20261213140000_e24_paket_1a_player_team_memberships_dev_rollback.sql` (nicht ausgeführt).


## 13.12.2026 – E24 Paket 1a: Zugehörigkeitszeiträume in PROD ausgeführt

- Migration `20261213144456_e24_paket_1a_player_team_memberships_prod` (Datei `20261213160000_…_prod.sql`) in Supabase PROD ausgeführt; Nachweis DB-MIG-2026-E24-1A-PROD in `DB_MIGRATION_LOG.md`.
- Inhalt identisch mit DEV (siehe Eintrag oben): neue Tabelle `public.player_team_memberships`, 2 Trigger auf `players`, Leserechte wie `players`, keine Client-Schreibrechte.
- Befüllt mit 42 Zeiträumen (je Spieler einer ab `players.created_at`).
- Unverändert: `players` (Spalten, Policies, bestehende Trigger), E05/E23, Backup.
- Rollback-Quelle: `supabase/rollback/20261213160000_e24_paket_1a_player_team_memberships_prod_rollback.sql` (nicht ausgeführt).


## 13.12.2026 – E24 Paket 2a: Wechselvorgang am Server in DEV ausgeführt

- Migration `20261213172520_e24_paket_2a_player_team_transfers_dev` (Datei `20261213190000_…_dev.sql`) in Supabase DEV ausgeführt; Nachweis DB-MIG-2026-E24-2A in `DB_MIGRATION_LOG.md`.
- Neu: Wechselprotokoll `player_team_transfers` (unveränderbar), Kennzeichen `e24_transfer_tx`, Funktionen für Vorschau (`e24_preview_transfer`), Wechsel (`e24_transfer_players`, einzeln/gesammelt, alles oder nichts) und Sperrhinweis (`e24_previous_team_open_suspension`); Schutzregeln gegen „Wieder aufnehmen“ gewechselter Einträge und gegen Einträge zu Terminen nach dem Wechsel.
- Geändert: Zeitraum-Regeln (`transfer_in`, `return`, `transfer_out` erlaubt); `protect_player_active_status` (Ausnahme nur für den Wechselweg); `e05_assign_player_suspensions` (kein Spieltag ohne offenen Zeitraum).
- Unverändert: Leserechte bestehender Tabellen, `prevent_player_team_change`, E23-Regeln, Backup. PROD unverändert.
- Rollback-Quelle: `supabase/rollback/20261213190000_e24_paket_2a_player_team_transfers_dev_rollback.sql` (nicht ausgeführt).

## 13.12.2026 – E24 Paket 3a: Vereinsliste ohne doppelte Personen in DEV ausgeführt

- Migration `20261213201243_e24_paket_3a_club_players_without_duplicates_dev` (Datei `20261213200000_…_dev.sql`) in Supabase DEV ausgeführt; Nachweis DB-MIG-2026-E24-3A in `DB_MIGRATION_LOG.md`.
- Geändert: `get_club_players` zeigt durch Wechsel abgelöste Einträge nicht mehr; jede Person erscheint einmal, in ihrer aktuellen Mannschaft. Sonst wortgleich.
- Unverändert: Rückgabe, Rechte, alle Tabellen. PROD unverändert.
- Rollback-Quelle: `supabase/rollback/20261213200000_e24_paket_3a_club_players_without_duplicates_dev_rollback.sql` (nicht ausgeführt).
- **Wirkung für Nutzer:** keine sichtbare Änderung, solange es keine Wechsel gibt.

## 13.12.2026 – IMG-SEC-04: Spielerfotos für Vereinsadmins im Mannschaftskontext in DEV ausgeführt

- Migration `20261213210658_img_sec_04_player_photos_club_admin_context_dev` (Datei `20261213210000_…_dev.sql`) in Supabase DEV ausgeführt; Nachweis DB-MIG-2026-IMG-SEC-04 in `DB_MIGRATION_LOG.md`.
- Geändert: `private.can_manage_player_photo` erlaubt zusätzlich Vereinsadmins (und Superadmins) mit geöffneter Mannschaft (`has_selected_team_context`).
- Unverändert: Storage-Policies, Buckets, Dateien, `is_team_member`, `has_selected_team_context`, Rechte. PROD unverändert.
- Rollback-Quelle: `supabase/rollback/20261213210000_img_sec_04_player_photos_club_admin_context_dev_rollback.sql` (nicht ausgeführt).
- **Wirkung für Nutzer:** Vereinsadmins sehen und bearbeiten Spielerfotos in geöffneten Mannschaften ihres Vereins.

## 14.12.2026 – E24 Paket 4b-1: Wiederherstellung bricht nach einem Mannschaftswechsel nicht mehr ab (DEV)

- Migration `20261214052413_e24_paket_4b1_restore_skip_after_transfer_dev` (Datei `20261214050000_…_dev.sql`) in Supabase DEV ausgeführt; Nachweis DB-MIG-2026-E24-4B1 in `DB_MIGRATION_LOG.md`.
- Geändert: `ap_br02_private.apply_restore_preview_receipt_v1` akzeptiert für Anwesenheit und Zu-/Absagen „weglassen“ (`skip`) mit Grund `PLAYER_TRANSFERRED_OUT` und prüft dabei, ob der Grund noch besteht. Sonst wortgleich.
- Dazu Edge Function `ap-br02-restore-preview` Version 22 (SUPA-2026-019).
- Unverändert: Rechte, Tabellen, RLS, Hilfsfunktionen. PROD unverändert.
- Rollback-Quelle: `supabase/rollback/20261214050000_e24_paket_4b1_restore_skip_after_transfer_dev_rollback.sql` (nicht ausgeführt).
- **Wirkung für Nutzer:** Wiederherstellung eines älteren Backups läuft auch nach einem Mannschaftswechsel durch; betroffene Einträge werden weggelassen und angezeigt.

## 15.12.2026 – E24 Paket 2a: Wechselvorgang am Server in PROD ausgeführt

- Migration `20261215172930_e24_paket_2a_player_team_transfers_prod` (Datei `20261215100000_…_prod.sql`) in Supabase PROD ausgeführt; Nachweis DB-MIG-2026-E24-2A-PROD in `DB_MIGRATION_LOG.md`.
- Inhalt wie DEV (Eintrag vom 13.12.2026). Einziger Unterschied: `protect_player_active_status` behält die PROD-Logik (ohne Superadmin-Zweig) und bekommt nur die Ausnahme für den Wechselweg.
- Wechselprotokoll leer, Zeiträume unverändert (42 von 42, alle `initial`).
- Rollback-Quelle: `supabase/rollback/20261215100000_e24_paket_2a_player_team_transfers_prod_rollback.sql` (nicht ausgeführt).

## 15.12.2026 – E24 Paket 3a: Vereinsliste ohne doppelte Personen in PROD ausgeführt

- Migration `20261215180013_e24_paket_3a_club_players_without_duplicates_prod` (Datei `20261215100100_…_prod.sql`) in Supabase PROD ausgeführt; Nachweis DB-MIG-2026-E24-3A-PROD in `DB_MIGRATION_LOG.md`.
- Geändert: nur `get_club_players` (neue Fassung identisch mit DEV). Rechte unverändert, keine Daten geändert.
- Rollback-Quelle: `supabase/rollback/20261215100100_e24_paket_3a_club_players_without_duplicates_prod_rollback.sql` (nicht ausgeführt).

## 15.12.2026 – IMG-SEC-04: Spielerfotos für Vereinsadmins im Mannschaftskontext in PROD ausgeführt

- Migration `20261215190600_img_sec_04_player_photos_club_admin_context_prod` (Datei `20261215100200_…_prod.sql`) in Supabase PROD ausgeführt; Nachweis DB-MIG-2026-IMG-SEC-04-PROD in `DB_MIGRATION_LOG.md`.
- Geändert: nur `private.can_manage_player_photo` (neue Fassung identisch mit DEV). Speicherregeln, Rechte und Daten unverändert.
- Rollback-Quelle: `supabase/rollback/20261215100200_img_sec_04_player_photos_club_admin_context_prod_rollback.sql` (nicht ausgeführt).

## 15.12.2026 – E24 Paket 4b-1: Wiederherstellung bricht nach einem Mannschaftswechsel nicht mehr ab (PROD)

- Migration `20261215191118_e24_paket_4b1_restore_skip_after_transfer_prod` (Datei `20261215100300_…_prod.sql`) in Supabase PROD ausgeführt; Nachweis DB-MIG-2026-E24-4B1-PROD in `DB_MIGRATION_LOG.md`.
- Geändert: nur `ap_br02_private.apply_restore_preview_receipt_v1` (identisch mit DEV). Rechte, Tabellen und Daten unverändert.
- Rollback-Quelle: `supabase/rollback/20261215100300_e24_paket_4b1_restore_skip_after_transfer_prod_rollback.sql` (nicht ausgeführt).

## 15.12.2026 – E24 Paket 4b-2: Wechselprotokoll und Zeiträume bei der Wiederherstellung (PROD)

- Migration `20261215191802_e24_paket_4b2_restore_transfer_history_prod` (Datei `20261215100400_…_prod.sql`) in Supabase PROD ausgeführt; Nachweis DB-MIG-2026-E24-4B2-PROD in `DB_MIGRATION_LOG.md`.
- Inhalt identisch mit DEV: Kopie der Spieler-ID im Wechselprotokoll, Belege für Backup-Format 1 oder 2, Beleg- und Apply-Funktion übernehmen Zeiträume und fehlende Wechsel. Keine bestehenden Daten geändert.
- Rollback-Quelle: `supabase/rollback/20261215100400_e24_paket_4b2_restore_transfer_history_prod_rollback.sql` (nicht ausgeführt).

## 16.12.2026 – E22 Paket P1: Grundgerüst für Benachrichtigungen (DEV)

- Migration `20261216051105_e22_p1_notifications_foundation_dev` (Datei `20261213160000_…_dev.sql`) in Supabase DEV über die Migrationsfunktion angelegt (zuvor einmal ohne Ledger ausgeführt, entfernt und neu angelegt); Nachweis DB-MIG-2026-E22-P1 in `DB_MIGRATION_LOG.md`.
- Neu: Tabelle `user_notifications` (nur eigene Meldungen sichtbar, Schreiben nur über interne Funktionen), Funktionen zum Zählen und Als-gelesen-Markieren, interne Erzeugungsfunktion mit den Regeln R1, R3, R6 (inkl. E24-Wechsel) und R7.
- Noch keine Auslöser: Es entstehen keine Benachrichtigungen. Keine bestehenden Daten oder Objekte geändert.
- Rollback-Quelle: `supabase/rollback/20261213160000_e22_p1_notifications_foundation_dev_rollback.sql` (einmalig für die Neuanlage ausgeführt).

## 16.12.2026 – E22 Paket P2: Benachrichtigungen für Trainings und Spieltage (DEV)

- Migration `20261216055739_e22_p2_training_matchday_triggers_dev` (Datei `20261216100000_…_dev.sql`) in Supabase DEV über die Migrationsfunktion angelegt; Nachweis DB-MIG-2026-E22-P2 in `DB_MIGRATION_LOG.md`.
- Neu: Auslöser für Training abgesagt/verschoben/durchgeführt und Spieltag angelegt/abgesagt/verschoben/durchgeführt. Vergangene Termine: keine Meldung bei Absage/Verschiebung (R5). Serien: eine Sammelmeldung (R4).
- Keine bestehenden Daten geändert. Rollback-Quelle: `supabase/rollback/20261216100000_e22_p2_training_matchday_triggers_dev_rollback.sql` (nicht ausgeführt).

## 16.12.2026 – E22 Paket P3: Benachrichtigungen für Kader, Sperren, Vormerkungen und Ereignisse (DEV)

- Migration `20261216150454_e22_p3_squad_suspension_reminder_events_dev` (Datei `20261216120000_…_dev.sql`) in Supabase DEV über die Migrationsfunktion angelegt; Nachweis DB-MIG-2026-E22-P3 in `DB_MIGRATION_LOG.md`.
- Neu: Auslöser für Kader geändert (eine Meldung je Spieltag), Spieler gesperrt (mit Ziel-Spieltag), Vormerkung angelegt/zurückgenommen, Karten und Sterne erfasst (Sammelmeldung je Training). Automatische Folgeschritte, Wiederherstellung und Mannschaftswechsel erzeugen nichts.
- Keine bestehenden Daten geändert. Rollback-Quelle: `supabase/rollback/20261216120000_e22_p3_squad_suspension_reminder_events_dev_rollback.sql` (nicht ausgeführt).

## 16.12.2026 – E22 Paket P4: Benachrichtigungen für Spieler, Mitglieder, Rollen und Mannschaftswechsel (DEV)

- Migration `20261216164913_e22_p4_players_members_roles_transfers_dev` (Datei `20261216140000_…_dev.sql`) in Supabase DEV über die Migrationsfunktion angelegt; Nachweis DB-MIG-2026-E22-P4 in `DB_MIGRATION_LOG.md`.
- Neu: Auslöser für Spieler aufgenommen/ausgeschieden, neues Mitglied, eigene Rolle geändert (nur an die betroffene Person, bleibt nach Rollenentzug sichtbar) und Mannschaftswechsel (eine Sammelmeldung je Vorgang und Mannschaft). Wechselfolgen und Wiederherstellung erzeugen nichts.
- Keine bestehenden Daten geändert; E24-Wechselfunktion unverändert. Rollback-Quelle: `supabase/rollback/20261216140000_e22_p4_players_members_roles_transfers_dev_rollback.sql` (nicht ausgeführt).

## 16.12.2026 – E22 Pakete P5 und P5b: Aufbewahrung und täglicher Löschlauf (DEV)

- Migrationen `20261216171234_e22_p5_notifications_retention_dev` und `20261216171606_e22_p5b_notifications_purge_schedule_dev` in Supabase DEV über die Migrationsfunktion angelegt; Nachweis DB-MIG-2026-E22-P5 und DB-MIG-2026-E22-P5B in `DB_MIGRATION_LOG.md`.
- Neu: Löschfunktion (gelesen nach 30 Tagen, spätestens nach 90 Tagen, bei Rollenverlust), sofortiges Löschen beim Verlust der letzten Rolle in einer Mannschaft, Protokoll nur mit Anzahlen.
- **Supabase-Erweiterung `pg_cron` in DEV eingeschaltet** (1.6.4); einziger Zeitplan: `e22-purge-notifications` täglich 02:17 UTC.
- Rollback-Quellen: `supabase/rollback/20261216161000_…_rollback.sql` (zuerst), dann `supabase/rollback/20261216160000_…_rollback.sql` (beide nicht ausgeführt).

## 16.12.2026 – E22 Paket P4b: Rollen-Meldungen je Änderung (DEV)

- Migration `e22_p4b_role_notifications_per_change_dev` (Datei `20261216180000_…_dev.sql`) in Supabase DEV über die Migrationsfunktion angelegt; Nachweis DB-MIG-2026-E22-P4B in `DB_MIGRATION_LOG.md`.
- Geändert: Rollen-Meldungen (Ereignis 9) werden nicht mehr über mehrere Vorgänge zusammengefasst; Änderungen im selben Vorgang bleiben eine Meldung.
- Keine bestehenden Daten geändert. Rollback-Quelle: `supabase/rollback/20261216180000_e22_p4b_role_notifications_per_change_dev_rollback.sql` (nicht ausgeführt).

## 18.12.2026 – Verein anlegen ohne Vereinsadmin (DEV)

- Migration `club_create_without_admin_dev` (Datei `20261218120000_club_create_without_admin_dev.sql`) in Supabase DEV über die Migrationsfunktion angelegt; Nachweis DB-MIG-2026-CLUB-CREATE-NO-ADMIN in `DB_MIGRATION_LOG.md`.
- Geändert: `public.admin_create_club` erlaubt einen leeren Vereinsadmin; der Vereinsadmin wird danach über die Einladung (Rolle Vereinsadmin) ergänzt. Mit gewähltem Konto unverändert.
- Keine bestehenden Daten geändert. Rollback-Quelle: `supabase/rollback/20261218120000_club_create_without_admin_dev_rollback.sql` (nicht ausgeführt).

## 18.12.2026 – E22 Benachrichtigungen P1–P5 und Verein anlegen ohne Vereinsadmin (PROD)

- In Supabase PROD über die Migrationsfunktion angelegt: E22 P1, P2, P3, P4, P4b, P5 und Paket 8 (`admin_create_club` ohne Pflicht-Vereinsadmin); Nachweis DB-MIG-2026-E22-R3-PROD in `DB_MIGRATION_LOG.md`.
- Neu in PROD: Tabelle `user_notifications` (RLS), Schema `e22_private`, 3 RPCs für die App, 13 Trigger, Löschfunktion und Protokoll. Nächtlicher Löschlauf (P5b) danach am selben Tag eingeschaltet: Supabase-Erweiterung `pg_cron` in PROD an, Zeitplan `e22-purge-notifications` täglich 02:17 UTC (DB-MIG-2026-E22-P5B-PROD).
- Keine bestehenden Daten geändert. Rollback-Quellen: `supabase/rollback/20261218200[0-7]00_*_prod_rollback.sql` (nicht ausgeführt).

## 19.12.2026 – E06 Teambildung: Einteilungsart je Training/Spieltag (DEV)

- Migration `e06_team_formation_modes_dev` (Datei `20261219120000_e06_team_formation_modes_dev.sql`) in Supabase DEV über die Migrationsfunktion angelegt; Nachweis DB-MIG-2026-E06-TF1 in `DB_MIGRATION_LOG.md`.
- Neu: Tabelle `public.team_formation_modes` mit RLS (8 Policies wie bei den Teamzuordnungen). Eine Zeile je Training oder Spieltag, `mode` = `balanced` (Gleich stark) oder `by_strength` (Nach Stärke); fehlt die Zeile, gilt Gleich stark.
- Bewusst nicht im Backup und nicht in der Wiederherstellung (T-10, bekannte Lücke für AP-BR02).
- Keine bestehenden Daten geändert. Rollback-Quelle: `supabase/rollback/20261219120000_e06_team_formation_modes_dev_rollback.sql` (nicht ausgeführt).

## 19.12.2026 – E06 Teambildung: Einteilungsart je Training/Spieltag (PROD)

- Migration `e06_team_formation_modes_prod` (Datei `20261219200000_e06_team_formation_modes_prod.sql`) in Supabase PROD über die Migrationsfunktion angelegt; Nachweis DB-MIG-2026-E06-TF1-PROD in `DB_MIGRATION_LOG.md`, Ledger `20261219150025`.
- Neu in PROD: Tabelle `public.team_formation_modes` mit RLS (8 Policies), gleich wie DEV.
- Keine bestehenden Daten geändert. Rollback-Quelle: `supabase/rollback/20261219200000_e06_team_formation_modes_prod_rollback.sql` (nicht ausgeführt).

## 19.12.2026 – E21 Löschfristen Paket L1: Zeitstempel (DEV)

- Migration `e21_l1_retention_timestamps_dev` (Datei `20261219235000_e21_l1_retention_timestamps_dev.sql`) in Supabase DEV über die Migrationsfunktion angelegt; Nachweis DB-MIG-2026-E21-L1 in `DB_MIGRATION_LOG.md`.
- Neu: Schema `e21_private` (kein Zugriff für Nutzer) mit `player_retention` und `account_access_end`; Trigger auf `players` und den fünf Berechtigungstabellen halten fest, seit wann ein Spieler inaktiv ist (nicht bei Mannschaftswechsel), wann seine Notiz zuletzt geändert wurde und seit wann ein Konto keine Berechtigung mehr hat (D07, Entscheidung T03).
- Startwerte = Einführungsdatum. Keine bestehenden App-Daten geändert, nichts gelöscht; Sicherung/Wiederherstellung unverändert.
- Rollback-Quelle: `supabase/rollback/20261219235000_e21_l1_retention_timestamps_dev_rollback.sql` (nicht ausgeführt).

## 19.12.2026 – E21 Löschfristen Paket L1: Zeitstempel (PROD)

- Migration `e21_l1_retention_timestamps_prod` (Datei `20261219235500_e21_l1_retention_timestamps_prod.sql`) in Supabase PROD über die Migrationsfunktion angelegt; Nachweis DB-MIG-2026-E21-L1-PROD in `DB_MIGRATION_LOG.md`.
- Neu in PROD: Schema `e21_private` mit `player_retention` und `account_access_end`, gleich wie DEV. Startwerte 11 / 1 / 1. Keine App-Daten geändert, nichts gelöscht.
- Rollback-Quelle: `supabase/rollback/20261219235500_e21_l1_retention_timestamps_prod_rollback.sql` (nicht ausgeführt).

## 20.12.2026 – E21 Löschfristen Paket L2: Trockenlauf und Protokoll (DEV)

- Migration `e21_l2_dry_run_dev` (Datei `20261220001000_e21_l2_dry_run_dev.sql`) in Supabase DEV über die Migrationsfunktion angelegt; Nachweis DB-MIG-2026-E21-L2 in `DB_MIGRATION_LOG.md`, Ledger `20261220042137`.
- Neu in `e21_private`: Protokoll der Löschläufe (nur Anzahlen), Sperren/Ausnahmen (D07 Zusatzregel 5), Liste gelöschter Kennungen (T05, leer) und die Funktion `retention_dry_run()`, die je D07-Kategorie zählt, was fällig wäre.
- Nichts gelöscht, keine App-Daten geändert, kein Zeitplan. Erster Trockenlauf: nichts fällig, 4 Spieltage ohne Saison.
- Rollback-Quelle: `supabase/rollback/20261220001000_e21_l2_dry_run_dev_rollback.sql` (nicht ausgeführt).

## 20.12.2026 – E21 Löschfristen Paket L2: Trockenlauf und Protokoll (PROD)

- Migration `e21_l2_dry_run_prod` (Datei `20261220001500_e21_l2_dry_run_prod.sql`) in Supabase PROD über die Migrationsfunktion angelegt; Nachweis DB-MIG-2026-E21-L2-PROD in `DB_MIGRATION_LOG.md`, Ledger `20261220053918`.
- Neu in PROD: Protokoll der Löschläufe, Sperren/Ausnahmen, Liste gelöschter Kennungen (leer) und `retention_dry_run()`, gleich wie DEV. Nichts gelöscht, keine App-Daten geändert, kein Zeitplan.
- Rollback-Quelle: `supabase/rollback/20261220001500_e21_l2_dry_run_prod_rollback.sql` (nicht ausgeführt).

## 20.12.2026 – E21 Löschfristen Paket L3: Wiederherstellung bringt Gelöschtes nicht zurück (DEV, Datenbankteil)

- Migration `e21_l3_restore_skip_deleted_dev` (Datei `20261220013000_e21_l3_restore_skip_deleted_dev.sql`) in Supabase DEV angelegt; Nachweis DB-MIG-2026-E21-L3 in `DB_MIGRATION_LOG.md`, Ledger `20261220122447`.
- Neu: Abfrage `public.e21_restore_deleted_ids` für die Vorschau (nur Server), Sicherheitsnetz-Trigger auf 18 Tabellen gegen das Wiedereinfügen nach Frist gelöschter Kennungen, Index. Die Ausführungsfunktion der Wiederherstellung bleibt unverändert.
- Nichts gelöscht, keine App-Daten geändert. Rollback-Quelle: `supabase/rollback/20261220013000_e21_l3_restore_skip_deleted_dev_rollback.sql` (nicht ausgeführt).

## 20.12.2026 – E21 Löschfristen Paket L3: Wiederherstellung bringt Gelöschtes nicht zurück (PROD, Datenbankteil)

- Migration `e21_l3_restore_skip_deleted_prod` (Datei `20261220013500_e21_l3_restore_skip_deleted_prod.sql`) in Supabase PROD über die Migrationsfunktion angelegt; Nachweis DB-MIG-2026-E21-L3-PROD in `DB_MIGRATION_LOG.md`, Ledger `20261220175144`.
- Neu in PROD, gleich wie DEV: Abfrage `public.e21_restore_deleted_ids` (nur Server), Sicherheitsnetz-Trigger auf 18 Tabellen, Index. Ausführungsfunktion der Wiederherstellung unverändert. Löschliste leer, daher keine Wirkung für Nutzer.
- Nichts gelöscht, keine App-Daten geändert. Rollback-Quelle: `supabase/rollback/20261220013500_e21_l3_restore_skip_deleted_prod_rollback.sql` (nicht ausgeführt; vorher Vorschau-Funktion zurücksetzen, falls schon aktualisiert).

## 20.12.2026 – E04 Paket 1a: Vereinssaison als Grundlage (DEV)

- Migration `e04_paket_1a_club_seasons_dev` (Datei `20261220184306_e04_paket_1a_club_seasons_dev.sql`) in Supabase DEV angelegt; Nachweis DB-MIG-2026-E04-1A in `DB_MIGRATION_LOG.md`, Ledger `20261220184306`.
- Neu: Tabelle für Vereinssaisons (noch leer), Verweis der Mannschaftssaison darauf, Schutz gegen Überschneidungen, Funktion „Saison zu Datum“. In der App noch nicht sichtbar.
- Nichts gelöscht, keine App-Daten geändert. Rollback-Quelle: `supabase/rollback/20261220184306_e04_paket_1a_club_seasons_dev_rollback.sql` (nicht ausgeführt).

## 20.12.2026 – E04 Paket 1a: Vereinssaison als Grundlage (PROD)

- Migration `e04_paket_1a_club_seasons_prod` (Datei `20261220190000_e04_paket_1a_club_seasons_prod.sql`) in Supabase PROD angelegt; Nachweis DB-MIG-2026-E04-1A-PROD in `DB_MIGRATION_LOG.md`, Ledger `20261220195300`.
- Neu in PROD, gleich wie DEV: Tabelle für Vereinssaisons (noch leer), Verweis der Mannschaftssaison darauf, Schutz gegen Überschneidungen, Funktion „Saison zu Datum“. In der App noch nicht sichtbar.
- Nichts gelöscht, keine App-Daten geändert. Rollback-Quelle: `supabase/rollback/20261220190000_e04_paket_1a_club_seasons_prod_rollback.sql` (nicht ausgeführt).

## 21.12.2026 – E04 Paket 2a: Termine nach Datum (DEV)

- Migration `e04_paket_2a_events_by_date_dev` (Datei `20261221045658_e04_paket_2a_events_by_date_dev.sql`) in Supabase DEV angelegt; Nachweis DB-MIG-2026-E04-2A in `DB_MIGRATION_LOG.md`, Ledger `20261221045658`.
- Neu: Regel „Training und Spieltag gehören zur Saison ihres Datums“, Schutz der Mannschaftssaisons, Kalender-Lesefunktionen. Greift nur in Vereinen, die als überführt markiert sind; derzeit keiner. In der App noch nicht sichtbar.
- Nichts gelöscht, keine App-Daten geändert. Rollback-Quelle: `supabase/rollback/20261221045658_e04_paket_2a_events_by_date_dev_rollback.sql` (nicht ausgeführt).

## 21.12.2026 – E04 Paket 2b: DEV-Testdaten (Testverein IR)

- Testverein „Internaçionale Rheine“ (IR) in DEV: zwei Vereinssaisons („2025/2026“ abgeschlossen, „2026/2027“ offen) und als überführt markiert; Nachweis DB-DATA-2026-E04-2B-DEV in `DB_MIGRATION_LOG.md`.
- Nur DEV, nur dieser Verein. Praxistest der neuen Terminregeln bestanden. Rückweg: Markierung löschen (nicht ausgeführt).

## 21.12.2026 – E04 Paket 2a: Termine nach Datum (PROD)

- Migration `e04_paket_2a_events_by_date_prod` (Datei `20261221150000_e04_paket_2a_events_by_date_prod.sql`) in Supabase PROD angelegt; Nachweis DB-MIG-2026-E04-2A-PROD in `DB_MIGRATION_LOG.md`, Ledger `20261221210045`.
- Neu in PROD, gleich wie DEV: Regel „Termin gehört zur Saison seines Datums“, Schutz der Mannschaftssaisons, Kalender-Lesefunktionen. Greift nur in überführten Vereinen; derzeit keiner. Keine Wirkung für Nutzer.
- Nichts gelöscht, keine App-Daten geändert. Rollback-Quelle: `supabase/rollback/20261221150000_e04_paket_2a_events_by_date_prod_rollback.sql` (nicht ausgeführt).
