# Jugendmannschaft – SQL-Migrations- und Ausführungsprotokoll

**Stand:** 05.11.2026  
**Führende Fassung:** Branch `develop`  
**Geltungsbereich:** Supabase DEV und PROD – alle tatsächlich ausgeführten schreibenden SQL-Anweisungen und SQL-Eingriffe, unabhängig vom Ausführungsweg.

## 1. Verbindliche Regel

Jede tatsächlich ausgeführte schreibende SQL-Anweisung bzw. jeder schreibende SQL-Eingriff muss hier dokumentiert werden. Das gilt ausnahmslos für:

- SQL aus versionierten Migrationsdateien,
- direkte Ausführung im Supabase SQL Editor,
- administrative SQL-Werkzeuge und sonstige Ausführungswege,
- DDL, DML, Änderungen an Funktionen/RPCs, Triggern, Policies, Grants und Berechtigungen,
- Datenkorrekturen und einmalige manuelle Eingriffe.

Reine Leseabfragen (z. B. `SELECT` ohne schreibende Seiteneffekte) werden nicht als Migration protokolliert. Bei gemischten Skripten mit Lese- und Schreibteilen wird der tatsächlich ausgeführte Schreibumfang erfasst.

**Wichtig:** Dieses Protokoll dokumentiert Ausführungen, nicht nur geplante oder vorhandene SQL-Dateien. Ein SQL-Skript in GitHub ist kein Beleg dafür, dass es in DEV oder PROD ausgeführt wurde. Eine erfolgreiche Ausführung in DEV ist kein Beleg für eine Ausführung in PROD.

## 2. Ablauf vor, während und nach einer Änderung

1. Zielumgebung eindeutig festlegen (DEV oder PROD).
2. Zweck, betroffene Objekte und vollständiges SQL vorlegen.
3. Ausdrückliche Freigabe des Projektverantwortlichen einholen. Ohne Freigabe keine schreibende Ausführung.
4. SQL ausschließlich in der freigegebenen Umgebung ausführen.
5. Unmittelbar danach den tatsächlichen Ausführungsstatus und das Ergebnis protokollieren.
6. Verifikation durchführen und verwendete Prüfungen sowie deren Ergebnis ergänzen.
7. Wenn dieselbe logische Änderung auch in der anderen Umgebung ausgeführt wird, dort einen eigenen Ausführungsnachweis ergänzen. Gleiche Migrations-ID, aber getrennte Umgebungsdatensätze verwenden.
8. Vor jedem PROD-Release dieses Protokoll mit den tatsächlichen DEV- und PROD-Datenbankständen abgleichen. Offene oder nicht belegte Ausführungen dürfen nicht als erledigt gelten.

Fehlgeschlagene, abgebrochene oder teilweise ausgeführte Schreibversuche werden ebenfalls erfasst, sofern eine Ausführung begonnen wurde oder ein möglicher Seiteneffekt nicht sicher ausgeschlossen ist. Sie sind eindeutig als fehlgeschlagen/teilweise/offen zu kennzeichnen und dürfen nicht als erfolgreiche Migration gezählt werden.

## 3. Pflichtangaben je Ausführung

Jeder Eintrag enthält mindestens:

- **Migrations-ID:** dauerhaft eindeutige Kennung der logischen Änderung (z. B. `DB-MIG-2026-001`).
- **Ausführungsdatensatz:** eindeutige Kennung je Umgebung (z. B. `DEV` oder `PROD`).
- **Datum und Uhrzeit:** tatsächlicher Ausführungszeitpunkt einschließlich Zeitzone, soweit verfügbar.
- **Umgebung:** Supabase DEV oder Supabase PROD.
- **Ausführungsweg:** GitHub-Migration, Supabase SQL Editor oder anderes konkret benanntes Werkzeug.
- **Anlass/Zweck:** warum die Änderung vorgenommen wurde.
- **SQL:** vollständiger tatsächlich ausgeführter Schreib-SQL-Text oder eindeutiger Verweis auf eine unveränderliche, versionierte SQL-Datei samt Commit-SHA. Bei manueller Ausführung den tatsächlich verwendeten SQL-Text hier oder in einer sicher referenzierten Datei ablegen.
- **Betroffene Objekte:** Tabellen, Spalten, Daten, Funktionen, RPCs, Trigger, Policies, Grants usw.
- **Ausführender/Freigabe:** wer ausgeführt hat und auf welche ausdrückliche Freigabe sich die Ausführung stützt.
- **Ergebnis:** erfolgreich, fehlgeschlagen, abgebrochen oder teilweise; Fehlermeldung bzw. Ergebnisnotiz.
- **Verifikation:** konkrete read-only Prüfung und Ergebnis; nicht verifiziert ausdrücklich als offen markieren.
- **Rollback/Wiederherstellung:** Rücknahme-SQL oder nachvollziehbare Wiederherstellungsstrategie; wenn nicht vorhanden, ausdrücklich vermerken.
- **Gegenstück/Abgleich:** zugehöriger Ausführungsdatensatz der anderen Umgebung oder Status „noch nicht ausgeführt/nicht zutreffend“.

Keine Secrets, Passwörter, API-Keys oder sonstige Zugangsdaten in dieses Protokoll kopieren. Falls der vollständige SQL-Text sensible Werte enthält, diese sicher auslagern und einen geschützten Verweis sowie eine redigierte Darstellung dokumentieren, ohne die Nachvollziehbarkeit zu verlieren.

## 4. Kennzeichnung des Ausführungsstatus

| Status | Bedeutung |
|---|---|
| Geplant | Noch nicht ausgeführt; kein Ausführungsnachweis |
| Erfolgreich | Ausführung bestätigt; Verifikation separat ausweisen |
| Fehlgeschlagen | Ausführung mit Fehler beendet |
| Teilweise | Teilwirkung möglich oder Skript nur teilweise ausgeführt |
| Verifikation offen | Ausführung erfolgreich gemeldet, Wirkung aber noch nicht ausreichend geprüft |
| Nicht ausgeführt | In dieser Umgebung nicht ausgeführt |

## 5. Historische Datenbankänderungen vor Einführung dieses Protokolls

Dieses Protokoll wird ab seiner Einführung als verbindliches Ausführungsjournal geführt. Es wird **nicht** behauptet, dass die nachfolgenden historischen Änderungen bereits vollständig in dieses Format überführt oder anhand beider Live-Datenbanken nachverifiziert wurden.

Bekannte historische Hinweise bleiben zunächst in `DB_CHANGELOG.md`. Dazu gehören unter anderem frühere DEV-Änderungen, die dokumentierten Migrationspakete 1–14, Migration 15 bzw. die Mannschaftsdeaktivierung sowie ACL-Prüfungen vom 02.11.2026. Für diese Vorgänge fehlen teilweise vollständige Original-SQL-Dateien, exakte Ausführungszeitpunkte oder getrennte Ausführungsnachweise je Umgebung. Sie werden erst dann als vollständige Einträge in dieses Protokoll übernommen, wenn die jeweiligen Belege aus GitHub, Supabase-Migrationshistorie oder den tatsächlichen Datenbankquellen geprüft wurden.

**Keine rückwirkende Rekonstruktion:** Fehlende SQL-Definitionen, Ausführungszeitpunkte, Freigaben oder Prüfergebnisse dürfen nicht erfunden oder aus bloßen Statusformulierungen abgeleitet werden. Fehlende Belege sind ausdrücklich als fehlend zu kennzeichnen.

## 6. Neue Einträge

Für jede neue logische Änderung den folgenden Block kopieren. DEV und PROD erhalten jeweils einen eigenen Ausführungsdatensatz.

### DB-MIG-YYYY-NNN – Kurzbeschreibung

- **Ausführungsdatensatz:** DEV / PROD
- **Datum/Uhrzeit (mit Zeitzone):** 
- **Umgebung:** Supabase DEV / Supabase PROD
- **Ausführungsweg:** 
- **Anlass/Zweck:** 
- **Betroffene Objekte:** 
- **Freigabe:** 
- **Ausführender:** 
- **Status:** Geplant / Erfolgreich / Fehlgeschlagen / Teilweise / Verifikation offen / Nicht ausgeführt
- **Tatsächlich ausgeführtes SQL bzw. unveränderlicher Verweis:** 
- **Ergebnis / Fehlermeldung:** 
- **Verifikation (read-only Abfrage und Ergebnis):** 
- **Rollback/Wiederherstellung:** 
- **Gegenstück in der anderen Umgebung:** 
- **GitHub-Datei und Commit-SHA (falls vorhanden):** 
- **Zusätzliche Hinweise / Nachweisgrenzen:** 

------------------------------------------------------------------------

**Release-Gate:** Vor jeder PROD-Datenbankänderung und vor jedem PROD-Release müssen die offenen DEV-/PROD-Ausführungsdatensätze, fehlenden Originaldefinitionen und nicht abgeschlossenen Verifikationen ausdrücklich geprüft werden. Dieses Dokument allein ist kein Beleg für den aktuellen Live-Datenbankzustand.


## 7. Historische PROD-Ausführungen – Migrationen 1–43 (rekonstruiert am 03.11.2026)

Ausführungsblock: DB-PROD-LEGACY-001 bis DB-PROD-LEGACY-043. Die 43 Datensätze sind einzeln im Inventar docs/database/archive/PROD_Migrationen_01-43/MIGRATIONEN_01-43_Inventar.md aufgeführt. Die vollständigen Original-SQL-Texte liegen im verlinkten Archivpaket.

Gemeinsame historische Angaben:
- Umgebung: Supabase PROD – vom Nutzer ausdrücklich für alle 43 Migrationen bestätigt.
- Ausführungsweg: Supabase SQL Editor; die SQL-Anfragen wurden im damaligen Chat zur direkten Ausführung bereitgestellt. Eine separate Werkzeugbestätigung je Migration liegt nicht vor.
- Ausführungszeitpunkt: je Migration nicht einzeln belegt; nicht aus Dateizeitstempeln abgeleitet.
- Ausführender: Nutzer laut damaligem Gesprächsablauf; kein zusätzlicher unabhängiger Ausführungsbeleg.
- Freigabe: SQL wurde im damaligen Chat zur Ausführung bereitgestellt. Einzelne Freigabezeitpunkte werden mangels hier erneut vorliegender Chatbelege nicht ergänzt.
- Status: Für alle 43 Migrationen vom Nutzer als erfolgreich ausgeführt bestätigt.
- Verifikation: Für alle 43 Migrationen vom Nutzer als im damaligen Chat geprüft bestätigt. Die konkreten read-only Prüf-SQLs und Resultate sind nicht Bestandteil der bereitgestellten ZIP und wurden hier nicht unabhängig erneut eingesehen.
- Rollback/Wiederherstellung: Für die einzelnen historischen Ausführungen liegt hier kein dokumentierter Rollback-Nachweis vor.
- DEV-Gegenstück: Mit den vorliegenden Unterlagen nicht je Migration nachgewiesen; keine DEV-Ausführung aus dieser PROD-Bestätigung abgeleitet.
- SQL-Integrität: Alle 43 Originaldateien wurden bytegenau mit den Quelldateien aus der Nutzer-ZIP verglichen. SHA-256 je Datei steht im Inventar.

| Ausführungs-ID | Migration | Kurzbeschreibung | PROD-Ausführung | Verifikation |
|---|---:|---|---|---|
| DB-PROD-LEGACY-001 | 1 | Additive Vereins- und Rollenstruktur | Erfolgreich – Nutzerbestätigung | Im damaligen Chat geprüft – Nutzerbestätigung; Einzelbeleg nicht im Archiv |
| DB-PROD-LEGACY-002 | 2 | Rollen- und Kontext-Hilfsfunktionen | Erfolgreich – Nutzerbestätigung | Im damaligen Chat geprüft – Nutzerbestätigung; Einzelbeleg nicht im Archiv |
| DB-PROD-LEGACY-003 | 3 | RLS-Leseregeln und Schutz des Superadmin-Kontexts | Erfolgreich – Nutzerbestätigung | Im damaligen Chat geprüft – Nutzerbestätigung; Einzelbeleg nicht im Archiv |
| DB-PROD-LEGACY-004 | 4 | Rollenhistorie und Schutz des letzten Admins | Erfolgreich – Nutzerbestätigung | Im damaligen Chat geprüft – Nutzerbestätigung; Einzelbeleg nicht im Archiv |
| DB-PROD-LEGACY-005 | 5 | Mannschaftsrollen verwalten | Erfolgreich – Nutzerbestätigung | Im damaligen Chat geprüft – Nutzerbestätigung; Einzelbeleg nicht im Archiv |
| DB-PROD-LEGACY-006 | 6 | Kontext auswählen, abrufen und zurücksetzen | Erfolgreich – Nutzerbestätigung | Im damaligen Chat geprüft – Nutzerbestätigung; Einzelbeleg nicht im Archiv |
| DB-PROD-LEGACY-007 | 7 | Vereinsmitgliedschaften und Profilbearbeitung | Erfolgreich – Nutzerbestätigung | Im damaligen Chat geprüft – Nutzerbestätigung; Einzelbeleg nicht im Archiv |
| DB-PROD-LEGACY-008 | 8 | Storage-Bucket anlegen/konfigurieren | Erfolgreich – Nutzerbestätigung | Im damaligen Chat geprüft – Nutzerbestätigung; Einzelbeleg nicht im Archiv |
| DB-PROD-LEGACY-009 | 9 | Storage-Policies für Vereinsassets und Profilbilder | Erfolgreich – Nutzerbestätigung | Im damaligen Chat geprüft – Nutzerbestätigung; Einzelbeleg nicht im Archiv |
| DB-PROD-LEGACY-010 | 10 | Vereinsadmin-Kandidaten und Vereinsanlage | Erfolgreich – Nutzerbestätigung | Im damaligen Chat geprüft – Nutzerbestätigung; Einzelbeleg nicht im Archiv |
| DB-PROD-LEGACY-011 | 11 | Mannschaftsadmin-Kandidaten und Mannschaftsanlage | Erfolgreich – Nutzerbestätigung | Im damaligen Chat geprüft – Nutzerbestätigung; Einzelbeleg nicht im Archiv |
| DB-PROD-LEGACY-012 | 12 | Vereinsdetails und Vereinswappen bearbeiten | Erfolgreich – Nutzerbestätigung | Im damaligen Chat geprüft – Nutzerbestätigung; Einzelbeleg nicht im Archiv |
| DB-PROD-LEGACY-013 | 13 | Mannschaftsdetails und Mitgliederprofil bearbeiten | Erfolgreich – Nutzerbestätigung | Im damaligen Chat geprüft – Nutzerbestätigung; Einzelbeleg nicht im Archiv |
| DB-PROD-LEGACY-014 | 14 | Fehlende DEV-Funktionen nach PROD übernehmen | Erfolgreich – Nutzerbestätigung | Im damaligen Chat geprüft – Nutzerbestätigung; Einzelbeleg nicht im Archiv |
| DB-PROD-LEGACY-015 | 15 | Mannschaftsdeaktivierung | Erfolgreich – Nutzerbestätigung | Im damaligen Chat geprüft – Nutzerbestätigung; Einzelbeleg nicht im Archiv |
| DB-PROD-LEGACY-016 | 16 | Vereinskontext-Berechtigung angleichen | Erfolgreich – Nutzerbestätigung | Im damaligen Chat geprüft – Nutzerbestätigung; Einzelbeleg nicht im Archiv |
| DB-PROD-LEGACY-017 | 17 | Leserechte im ausgewählten Mannschaftskontext | Erfolgreich – Nutzerbestätigung | Im damaligen Chat geprüft – Nutzerbestätigung; Einzelbeleg nicht im Archiv |
| DB-PROD-LEGACY-018 | 18 | Super-Admin-Schreibrechte für Spieler | Erfolgreich – Nutzerbestätigung | Im damaligen Chat geprüft – Nutzerbestätigung; Einzelbeleg nicht im Archiv |
| DB-PROD-LEGACY-019 | 19 | Super-Admin-Rechte für Spielerpositionen | Erfolgreich – Nutzerbestätigung | Im damaligen Chat geprüft – Nutzerbestätigung; Einzelbeleg nicht im Archiv |
| DB-PROD-LEGACY-020 | 20 | Super-Admin-Rechte für Positionen | Erfolgreich – Nutzerbestätigung | Im damaligen Chat geprüft – Nutzerbestätigung; Einzelbeleg nicht im Archiv |
| DB-PROD-LEGACY-021 | 21 | Vereinsmitgliedschaften an den Kontext koppeln | Erfolgreich – Nutzerbestätigung | Im damaligen Chat geprüft – Nutzerbestätigung; Einzelbeleg nicht im Archiv |
| DB-PROD-LEGACY-022 | 22 | Super-Admin-Schreibrechte für Trainingsanwesenheit | Erfolgreich – Nutzerbestätigung | Im damaligen Chat geprüft – Nutzerbestätigung; Einzelbeleg nicht im Archiv |
| DB-PROD-LEGACY-023 | 23 | Super-Admin-Rechte für Spieltagsanwesenheit | Erfolgreich – Nutzerbestätigung | Im damaligen Chat geprüft – Nutzerbestätigung; Einzelbeleg nicht im Archiv |
| DB-PROD-LEGACY-024 | 24 | Super-Admin-Rechte für Spieltagskader | Erfolgreich – Nutzerbestätigung | Im damaligen Chat geprüft – Nutzerbestätigung; Einzelbeleg nicht im Archiv |
| DB-PROD-LEGACY-025 | 25 | Super-Admin-Rechte für Empfehlungsläufe | Erfolgreich – Nutzerbestätigung | Im damaligen Chat geprüft – Nutzerbestätigung; Einzelbeleg nicht im Archiv |
| DB-PROD-LEGACY-026 | 26 | Super-Admin-Rechte für empfohlene Spieler | Erfolgreich – Nutzerbestätigung | Im damaligen Chat geprüft – Nutzerbestätigung; Einzelbeleg nicht im Archiv |
| DB-PROD-LEGACY-027 | 27 | Super-Admin-Rechte für Traineranwesenheit am Spieltag | Erfolgreich – Nutzerbestätigung | Im damaligen Chat geprüft – Nutzerbestätigung; Einzelbeleg nicht im Archiv |
| DB-PROD-LEGACY-028 | 28 | Überzähligen Admin-Schutz-Trigger entfernen | Erfolgreich – Nutzerbestätigung | Im damaligen Chat geprüft – Nutzerbestätigung; Einzelbeleg nicht im Archiv |
| DB-PROD-LEGACY-029 | 29 | Super Admin muss den passenden Teamkontext wählen | Erfolgreich – Nutzerbestätigung | Im damaligen Chat geprüft – Nutzerbestätigung; Einzelbeleg nicht im Archiv |
| DB-PROD-LEGACY-030 | 30 | Trigger an den geprüften DEV-Stand angleichen | Erfolgreich – Nutzerbestätigung | Im damaligen Chat geprüft – Nutzerbestätigung; Einzelbeleg nicht im Archiv |
| DB-PROD-LEGACY-031 | 31 | Fehlende Super-Admin-Regeln für Spieltage | Erfolgreich – Nutzerbestätigung | Im damaligen Chat geprüft – Nutzerbestätigung; Einzelbeleg nicht im Archiv |
| DB-PROD-LEGACY-032 | 32 | Fehlende Super-Admin-Regeln für Saisons | Erfolgreich – Nutzerbestätigung | Im damaligen Chat geprüft – Nutzerbestätigung; Einzelbeleg nicht im Archiv |
| DB-PROD-LEGACY-033 | 33 | Super-Admin-Regeln für training_players | Erfolgreich – Nutzerbestätigung | Im damaligen Chat geprüft – Nutzerbestätigung; Einzelbeleg nicht im Archiv |
| DB-PROD-LEGACY-034 | 34 | Super-Admin-Regeln für training_responses | Erfolgreich – Nutzerbestätigung | Im damaligen Chat geprüft – Nutzerbestätigung; Einzelbeleg nicht im Archiv |
| DB-PROD-LEGACY-035 | 35 | Fehlende Super-Admin-Regeln für training_series | Erfolgreich – Nutzerbestätigung | Im damaligen Chat geprüft – Nutzerbestätigung; Einzelbeleg nicht im Archiv |
| DB-PROD-LEGACY-036 | 36 | Fehlende Super-Admin-Regeln für training_trainers | Erfolgreich – Nutzerbestätigung | Im damaligen Chat geprüft – Nutzerbestätigung; Einzelbeleg nicht im Archiv |
| DB-PROD-LEGACY-037 | 37 | Super-Admin-Regeln für trainings | Erfolgreich – Nutzerbestätigung | Im damaligen Chat geprüft – Nutzerbestätigung; Einzelbeleg nicht im Archiv |
| DB-PROD-LEGACY-038 | 38 | Fehlende Leseregel für Vereins-/Super-Admins | Erfolgreich – Nutzerbestätigung | Im damaligen Chat geprüft – Nutzerbestätigung; Einzelbeleg nicht im Archiv |
| DB-PROD-LEGACY-039 | 39 | Spieler-Anlage und -Bearbeitung | Erfolgreich – Nutzerbestätigung | Im damaligen Chat geprüft – Nutzerbestätigung; Einzelbeleg nicht im Archiv |
| DB-PROD-LEGACY-040 | 40 | player_positions an DEV angleichen | Erfolgreich – Nutzerbestätigung | Im damaligen Chat geprüft – Nutzerbestätigung; Einzelbeleg nicht im Archiv |
| DB-PROD-LEGACY-041 | 41 | Spieler-Mannschaft-Zuordnung beim Löschen prüfen | Erfolgreich – Nutzerbestätigung | Im damaligen Chat geprüft – Nutzerbestätigung; Einzelbeleg nicht im Archiv |
| DB-PROD-LEGACY-042 | 42 | Super Admin im passenden ausgewählten Kontext | Erfolgreich – Nutzerbestätigung | Im damaligen Chat geprüft – Nutzerbestätigung; Einzelbeleg nicht im Archiv |
| DB-PROD-LEGACY-043 | 43 | REVOKE EXECUTE – Funktionsrechte einschränken | Erfolgreich – Nutzerbestätigung | Im damaligen Chat geprüft – Nutzerbestätigung; Einzelbeleg nicht im Archiv |

Archivdatei: docs/database/archive/PROD_Migrationen_01-43/PROD_Migrationen_01-43_Arbeitsstand.tar.xz  
Archiv-SHA-256: 1fa0aa346d925f130d03c51970e78f3b125003d13511580292f53b5604584138  
Inventar: docs/database/archive/PROD_Migrationen_01-43/MIGRATIONEN_01-43_Inventar.md

Nachweisgrenze: Diese historische Rekonstruktion dokumentiert die ausdrückliche Nutzerbestätigung und die Original-SQL-Texte. Sie ersetzt keine erneute Live-Prüfung der PROD-Datenbank und belegt keine aktuellen Objektdefinitionen. Die 43 SQL-Dateien dürfen nicht ohne gesonderte Prüfung und ausdrückliche Freigabe erneut ausgeführt werden.

### DB-DEV-007 – Gemeinsamer Abschluss der Mitglieder-/Trainer-Einladung

- **Supabase-Migrationsversion:** `20261103203047`
- **Migrationsname:** `r16_member_invitation_transaction_dev`
- **Ausführungsdatensatz:** DEV
- **Datum:** 03.11.2026
- **Uhrzeit:** Vom Ausführungswerkzeug nicht separat mit Zeitzone zurückgegeben. Die Migrationsversion enthält die Zeitkomponente `203047`; sie wird hier nicht als lokale Uhrzeit ausgegeben.
- **Umgebung:** Supabase DEV – Projekt `pzazqvvoruqnqhcorbwx`
- **Ausführungsweg:** Verbundenes Supabase-Migrationswerkzeug (`apply_migration`)
- **Anlass/Zweck:** Transaktionaler Abschluss der Profil- und Mitgliedschaftszuordnung als Backend-Grundlage für die drei Einladungskontexte.
- **Betroffene Objekte:** Neue Funktion `public.admin_complete_member_invitation(uuid,text,uuid,text,uuid)`; Ausführungsrechte für `authenticated`; EXECUTE-Rechte für `PUBLIC` und `anon` entzogen.
- **Freigabe:** Ausdrückliche Nutzerfreigabe der korrigierten vollständigen SQL-Fassung am 03.11.2026.
- **Ausführender:** ChatGPT über das verbundene Supabase-Migrationswerkzeug, auf ausdrückliche Nutzerfreigabe.
- **Status:** Erfolgreich ausgeführt; Struktur- und Rechteverifikation erfolgreich. Funktionaler Praxistest noch offen.
- **Ergebnis:** Supabase-Migrationswerkzeug meldete `success: true`. Die DEV-Migrationshistorie enthält Version `20261103203047` mit dem Namen `r16_member_invitation_transaction_dev`.
- **Verifikation (read-only):**
  - `to_regprocedure(...)` bestätigt die Existenz der Funktion.
  - `pg_get_functiondef(...)` bestätigt die gespeicherte Funktionsdefinition.
  - `prosecdef = true` bestätigt `SECURITY DEFINER`.
  - `has_function_privilege`: EXECUTE für `authenticated = true`, `anon = false`, `PUBLIC = false`.
  - Die Migrationshistorie bestätigt die registrierte Migration.
  - Noch nicht getestet: reale Einladungsabläufe für Super Admin, Vereinsadmin und Mannschaftsadmin; Rollen- und Profiländerungen durch tatsächliche RPC-Aufrufe; Parallelitätstest. Diese Prüfungen erfolgen nach Anbindung der Edge Function.
- **Rollback/Wiederherstellung:** Neue Funktion; bei Bedarf nach Prüfung abhängiger Aufrufer: `DROP FUNCTION IF EXISTS public.admin_complete_member_invitation(uuid,text,uuid,text,uuid);`. Es wurden keine bestehenden Tabellen, Daten, Trigger oder Policies verändert.
- **Gegenstück in PROD:** Nicht ausgeführt; PROD unverändert.
- **GitHub-Datei:** `DB_MIGRATION_LOG.md` auf `develop`; Dokumentations-Commit: `cdda7a90e99eb8984e6d16c5a660d080390694f1`.
- **Nachweisgrenze:** Die Funktion legt keine Auth-Benutzer an und versendet keine Einladungs-E-Mails. Sie wird erst durch die nachfolgende Edge-Function-Anbindung verwendet. Bestehende `team_members.admin_label`-Werte wurden nicht verändert.

**Vollständiges SQL der ausgeführten Migration (Funktionsdefinition aus der live gespeicherten Definition sowie die ausgeführten Rechteanweisungen):**

```sql
CREATE OR REPLACE FUNCTION public.admin_complete_member_invitation(p_user_id uuid, p_display_name text, p_club_id uuid, p_invited_role text, p_team_id uuid DEFAULT NULL::uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public', 'auth'
AS $function$
DECLARE
    v_email text;
    v_existing_club_id uuid;
    v_team_club_id uuid;
    v_actor_can_manage_club boolean;
    v_actor_can_manage_team boolean := false;
    v_profile_name_before text;
    v_profile_name_after text;
    v_profile_name_updated boolean;
BEGIN
    IF auth.uid() IS NULL THEN
        RAISE EXCEPTION 'Anmeldung erforderlich'
            USING errcode = '42501';
    END IF;

    IF p_user_id IS NULL OR p_club_id IS NULL THEN
        RAISE EXCEPTION 'Benutzer und Verein müssen angegeben werden'
            USING errcode = '22023';
    END IF;

    IF p_user_id = auth.uid() THEN
        RAISE EXCEPTION 'Du kannst dich nicht selbst einladen'
            USING errcode = '42501';
    END IF;

    IF nullif(btrim(p_display_name), '') IS NULL
       OR length(btrim(p_display_name)) > 120 THEN
        RAISE EXCEPTION 'Der persönliche Name fehlt oder ist zu lang'
            USING errcode = '22023';
    END IF;

    IF p_invited_role IS NULL
       OR p_invited_role NOT IN (
           'member', 'club_admin', 'team_admin', 'trainer'
       ) THEN
        RAISE EXCEPTION 'Ungültige Einladungsrolle'
            USING errcode = '22023';
    END IF;

    -- Zielbenutzer sperren: verhindert parallele Zuordnungsprüfungen.
    SELECT u.email
    INTO v_email
    FROM auth.users u
    WHERE u.id = p_user_id
    FOR UPDATE;

    IF NOT FOUND OR nullif(btrim(v_email), '') IS NULL THEN
        RAISE EXCEPTION 'Auth-Benutzer nicht gefunden'
            USING errcode = '22023';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM public.global_user_roles gur
        WHERE gur.user_id = p_user_id
          AND gur.role = 'super_admin'
    ) THEN
        RAISE EXCEPTION 'Super Admins können nicht als Vereins- oder Mannschaftsmitglieder zugeordnet werden'
            USING errcode = '23514';
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM public.clubs c
        WHERE c.id = p_club_id
    ) THEN
        RAISE EXCEPTION 'Verein nicht gefunden'
            USING errcode = '22023';
    END IF;

    IF p_invited_role IN ('team_admin', 'trainer') THEN
        IF p_team_id IS NULL THEN
            RAISE EXCEPTION 'Für eine Mannschaftsrolle muss eine Mannschaft ausgewählt werden'
                USING errcode = '22023';
        END IF;

        SELECT t.club_id
        INTO v_team_club_id
        FROM public.teams t
        WHERE t.id = p_team_id
          AND t.active = true;

        IF NOT FOUND OR v_team_club_id IS DISTINCT FROM p_club_id THEN
            RAISE EXCEPTION 'Die ausgewählte Mannschaft gehört nicht zum Verein oder ist nicht aktiv'
                USING errcode = '23514';
        END IF;
    ELSE
        IF p_team_id IS NOT NULL THEN
            RAISE EXCEPTION 'Für eine reine Vereinsrolle darf keine Mannschaft angegeben werden'
                USING errcode = '22023';
        END IF;
    END IF;

    -- Berechtigungen des Einladenden.
    v_actor_can_manage_club :=
        public.can_manage_club_context(p_club_id);

    IF p_team_id IS NOT NULL THEN
        v_actor_can_manage_team :=
            public.is_team_admin(p_team_id);
    END IF;

    IF NOT v_actor_can_manage_club
       AND NOT (
           v_actor_can_manage_team
           AND p_invited_role IN ('team_admin', 'trainer')
       ) THEN
        RAISE EXCEPTION 'Keine Berechtigung für diese Einladung oder kein passender Vereins-/Mannschaftskontext'
            USING errcode = '42501';
    END IF;

    -- Bestehende Vereinsmitgliedschaft prüfen.
    SELECT cm.club_id
    INTO v_existing_club_id
    FROM public.club_members cm
    WHERE cm.user_id = p_user_id;

    IF FOUND AND v_existing_club_id IS DISTINCT FROM p_club_id THEN
        RAISE EXCEPTION 'Benutzer ist bereits einem anderen Verein zugeordnet'
            USING errcode = '23514';
    END IF;

    -- Mehrfachzuordnungen verhindern.
    IF p_team_id IS NOT NULL AND (
        EXISTS (
            SELECT 1 FROM public.team_members tm
            WHERE tm.user_id = p_user_id
              AND tm.team_id <> p_team_id
        )
        OR EXISTS (
            SELECT 1 FROM public.team_member_roles r
            WHERE r.user_id = p_user_id
              AND r.team_id <> p_team_id
        )
    ) THEN
        RAISE EXCEPTION 'Benutzer gehört bereits einer anderen Mannschaft an'
            USING errcode = '23514';
    END IF;

    -- Vorhandenes Profil ebenfalls sperren.
    SELECT p.display_name
    INTO v_profile_name_before
    FROM public.profiles p
    WHERE p.id = p_user_id
    FOR UPDATE;

    -- Persönlichen Namen nur bei leerem Profil oder E-Mail-Fallback setzen.
    INSERT INTO public.profiles AS existing_profile (
        id, display_name
    )
    VALUES (
        p_user_id, btrim(p_display_name)
    )
    ON CONFLICT (id) DO UPDATE
    SET display_name = CASE
        WHEN nullif(btrim(existing_profile.display_name), '') IS NULL
          OR lower(btrim(existing_profile.display_name)) = lower(btrim(v_email))
        THEN EXCLUDED.display_name
        ELSE existing_profile.display_name
    END
    RETURNING display_name INTO v_profile_name_after;

    v_profile_name_updated :=
        v_profile_name_before IS DISTINCT FROM v_profile_name_after;

    -- Vereinsmitgliedschaft sicherstellen.
    INSERT INTO public.club_members (user_id, club_id)
    VALUES (p_user_id, p_club_id)
    ON CONFLICT (user_id) DO NOTHING;

    -- Vereinsadmin-Rolle ergänzen.
    IF p_invited_role = 'club_admin' THEN
        INSERT INTO public.club_member_roles (user_id, role)
        VALUES (p_user_id, 'club_admin')
        ON CONFLICT (user_id, role) DO NOTHING;
    END IF;

    -- Mannschaftsrolle ergänzen.
    IF p_invited_role IN ('team_admin', 'trainer') THEN

        INSERT INTO public.team_members AS existing_member (
            team_id, user_id, role
        )
        VALUES (
            p_team_id,
            p_user_id,
            CASE WHEN p_invited_role = 'team_admin'
                THEN 'admin' ELSE 'trainer' END
        )
        ON CONFLICT (team_id, user_id)
        DO UPDATE SET role = CASE
            WHEN existing_member.role = 'admin'
              OR EXCLUDED.role = 'admin'
            THEN 'admin'
            ELSE 'trainer'
        END;

        INSERT INTO public.team_member_roles (
            team_id, user_id, role
        )
        VALUES (
            p_team_id,
            p_user_id,
            CASE WHEN p_invited_role = 'team_admin'
                THEN 'admin' ELSE 'trainer' END
        )
        ON CONFLICT (team_id, user_id, role) DO NOTHING;
    END IF;

    RETURN jsonb_build_object(
        'success', true,
        'role', p_invited_role,
        'club_id', p_club_id,
        'team_id', p_team_id,
        'profile_name_updated', v_profile_name_updated
    );
END;
$function$
;

REVOKE ALL ON FUNCTION
    public.admin_complete_member_invitation(uuid, text, uuid, text, uuid)
FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION
    public.admin_complete_member_invitation(uuid, text, uuid, text, uuid)
TO authenticated;
```



------------------------------------------------------------------------

### DB-MIG-2026-002 – Vereinsmitglieder inklusive Profilfeldern auslesen

- **Migrations-ID:** DB-MIG-2026-002
- **Ausführungsdatensatz:** DEV (ausgeführt)
- **Datum:** 04.11.2026. **Supabase-Migrationsversion/Zeitstempel:** `20261104113632` (das Ausführungsergebnis lieferte keinen gesonderten Zeitzonen-Zeitstempel).
- **Umgebung:** Supabase DEV `pzazqvvoruqnqhcorbwx`
- **Ausführungsweg:** Supabase-Migrationswerkzeug über die verbundene Supabase-Aktion.
- **Anlass/Zweck:** Die aktuelle `get_club_members_v2(uuid)` liefert keine Profilfelder. Der Superadmin-Mitgliederbereich zeigt deshalb E-Mail-Adressen statt persönlicher Namen. Der Bearbeitungsdialog liest `profiles` direkt; die bestehende SELECT-Policy erlaubt diesen Zugriff im ausgewählten Vereinskontext nicht. Die Frontend-Abfrage ignoriert den Lesefehler und das Namensfeld bleibt leer.
- **Betroffene Objekte:** Neue read-only RPC `public.get_club_members_v3(uuid)`; lesender Zugriff auf `public.club_members`, `auth.users`, `public.profiles`, `public.club_member_roles`, `public.teams`, `public.team_member_roles` und `public.team_members`.
- **Freigabe:** Ausdrückliche Nutzerfreigabe im Chat am 04.11.2026: „SQL in Supabase DEV ausführen“.
- **Ausführender:** Supabase-Migrationswerkzeug, ausgelöst durch den Assistenten nach ausdrücklicher Nutzerfreigabe.
- **Status:** Erfolgreich ausgeführt; strukturelle und Berechtigungsverifikation erfolgreich. Superadmin-UI-Praxistest für Mitgliederliste und Bearbeitungsdialog am 04.11.2026 bestanden; Vereinsadmin- und Kontext-Negativtests noch offen.
- **Tatsächlich ausgeführtes SQL (identisch mit der versionierten Quelldatei):**

```sql
CREATE FUNCTION public.get_club_members_v3(p_club_id uuid)
RETURNS TABLE (
    user_id uuid,
    email text,
    display_name text,
    avatar_url text,
    is_club_admin boolean,
    teams jsonb
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path TO 'pg_catalog', 'public', 'auth'
AS $function$
BEGIN
    IF auth.uid() IS NULL
       OR NOT public.can_manage_club_context(p_club_id) THEN
        RAISE EXCEPTION 'Nicht berechtigt oder kein ausgewählter Vereinskontext'
            USING ERRCODE = '42501';
    END IF;

    RETURN QUERY
    SELECT
        cm.user_id,
        au.email::text,
        pr.display_name,
        pr.avatar_url,
        EXISTS (
            SELECT 1
            FROM public.club_member_roles AS cmr
            WHERE cmr.user_id = cm.user_id
              AND cmr.role = 'club_admin'
        ) AS is_club_admin,
        COALESCE(
            (
                SELECT jsonb_agg(
                    jsonb_build_object(
                        'team_id', team_rows.team_id,
                        'team_name', team_rows.team_name,
                        'roles', team_rows.roles
                    )
                    ORDER BY lower(team_rows.team_name)
                )
                FROM (
                    SELECT
                        t.id AS team_id,
                        t.name AS team_name,
                        COALESCE(
                            (
                                SELECT array_agg(
                                    DISTINCT role_union.role
                                    ORDER BY role_union.role
                                )
                                FROM (
                                    SELECT tmr.role
                                    FROM public.team_member_roles AS tmr
                                    WHERE tmr.team_id = t.id
                                      AND tmr.user_id = cm.user_id

                                    UNION

                                    SELECT tm.role
                                    FROM public.team_members AS tm
                                    WHERE tm.team_id = t.id
                                      AND tm.user_id = cm.user_id
                                ) AS role_union
                            ),
                            ARRAY[]::text[]
                        ) AS roles
                    FROM public.teams AS t
                    WHERE t.club_id = p_club_id
                      AND (
                          EXISTS (
                              SELECT 1
                              FROM public.team_member_roles AS tmr
                              WHERE tmr.team_id = t.id
                                AND tmr.user_id = cm.user_id
                          )
                          OR EXISTS (
                              SELECT 1
                              FROM public.team_members AS tm
                              WHERE tm.team_id = t.id
                                AND tm.user_id = cm.user_id
                          )
                      )
                ) AS team_rows
            ),
            '[]'::jsonb
        ) AS teams
    FROM public.club_members AS cm
    JOIN auth.users AS au
      ON au.id = cm.user_id
    LEFT JOIN public.profiles AS pr
      ON pr.id = cm.user_id
    WHERE cm.club_id = p_club_id
    ORDER BY
        lower(COALESCE(NULLIF(btrim(pr.display_name), ''), au.email, '')),
        cm.user_id;
END;
$function$;

REVOKE ALL ON FUNCTION public.get_club_members_v3(uuid)
    FROM PUBLIC, anon;

GRANT EXECUTE ON FUNCTION public.get_club_members_v3(uuid)
    TO authenticated;
```

- **Ergebnis / Fehlermeldung:** Supabase-Migrationswerkzeug meldete `success: true`. Die DEV-Migrationshistorie enthält Version `20261104113632` mit dem Namen `club_member_profiles_read_v3_dev`.
- **Verifikation (read-only, nach Ausführung):**
  1. `to_regprocedure('public.get_club_members_v3(uuid)')` bestätigt die Existenz.
  2. `pg_get_functiondef(...)` bestätigt den gespeicherten Funktionskörper.
  3. Metadaten: Owner `postgres`, `SECURITY DEFINER = true`, Volatilität `STABLE`, fester `search_path = pg_catalog, public, auth`.
  4. EXECUTE-Prüfung: `authenticated = true`, `anon = false`, `PUBLIC = false`; ACL zeigt EXECUTE für `authenticated`, `postgres` und `service_role`.
  5. Supabase-Migrationshistorie: Version `20261104113632`, Name `club_member_profiles_read_v3_dev`.
  6. Die beiden bestehenden Policies `profiles_select` und `profiles_update` sind unverändert.
  7. Security Advisor: generische Warnung „Signed-In Users Can Execute SECURITY DEFINER Function“, Anzahl stieg von 37 auf 38. Die Warnung ist dokumentiert und gegen die explizite Kontextprüfung der RPC zu bewerten.
  8. **Manueller DEV-Praxistest mit Superadmin erfolgreich (04.11.2026):** Der persönliche Name wird in der Mitgliederliste statt der E-Mail angezeigt; beim Öffnen von „Bearbeiten“ wird derselbe gespeicherte Name korrekt in das Namensfeld übernommen. Nutzerbestätigung im Chat.
  9. Noch offen: Vereinsadmin-Test im eigenen Verein; negative Tests ohne Anmeldung, ohne Kontext und mit fremdem Verein; Profilbildanzeige; Speichern/erneutes Laden von Namens-/Profiländerungen und Regression der Rollenanzeige.
- **Rollback/Wiederherstellung:** Nach Rücknahme aller Frontend-Aufrufe und Prüfung sämtlicher Abhängigkeiten: `DROP FUNCTION IF EXISTS public.get_club_members_v3(uuid);`. Die Migration hat keine Tabellen, Datensätze oder bestehenden Policies verändert.
- **Gegenstück in PROD:** Nicht ausgeführt; keine PROD-Änderung vorgesehen.
- **GitHub-Datei:** `supabase/migrations/20261104113632_club_member_profiles_read_v3_dev.sql` (identischer SQL-Text); zusammen mit diesem Ausführungsnachtrag committed. Der Commit ist in der Repository-Historie nachvollziehbar.
- **Zusätzliche Hinweise / Nachweisgrenzen:** `get_club_members_v2` bleibt unverändert. Die bestehende RLS-Policy auf `profiles` wird nicht erweitert. Die neue RPC ist `SECURITY DEFINER`, prüft aber vor jeder Rückgabe `auth.uid()` und `can_manage_club_context(p_club_id)`; EXECUTE wird nur an `authenticated` vergeben. Die generische Security-Advisor-Warnung wird bewusst nicht pauschal entfernt; Kontextprüfung, fester Suchpfad und ACL sind Teil der Sicherheitsbegründung. Es wurden keine Nutzerdaten verändert. Frontend-Anbindung in Commit `cb0a5b943e3bb367a9f7c5bfafd693803ec39ea0`; Deploy DEV #41822962197 erfolgreich. Statische Syntaxprüfung der drei geänderten Blöcke bestanden; manuelle UI- und Kontexttests offen.


## DB-MIG-2026-003 – Ein-Mannschaft-Regel mit zusätzlichen Verwaltungsrollen

- **Migrations-ID:** DB-MIG-2026-003 (fachlicher Vorgang DB-DEV-009)
- **Supabase-Migrationsversion:** `20261104143331`
- **Migrationsname:** `db_dev_009_single_team_membership_guard`
- **Ausführungsdatensatz:** DEV
- **Datum:** 04.11.2026
- **Uhrzeit:** Das Supabase-Ausführungswerkzeug gab keinen separaten lokalen Zeitstempel zurück. Die von Supabase registrierte Versions-ID lautet `20261104143331`; deren Zeitkomponente wird hier nicht als lokale Uhrzeit interpretiert.
- **Umgebung:** Supabase DEV – Projekt `pzazqvvoruqnqhcorbwx`
- **Ausführungsweg:** Verbundenes Supabase-Migrationswerkzeug (`apply_migration`)
- **Anlass/Zweck:** Zentrale Datenbankabsicherung der fachlich freigegebenen Ein-Mannschaft-Regel; Superadmin und Vereinsadmin bleiben zusätzliche, von der tatsächlichen Mannschaftszuordnung getrennte Rollen.
- **Freigabe:** Ausdrückliche Nutzerfreigabe zur Ausführung von DB-DEV-009 ausschließlich in Supabase DEV am 04.11.2026. Keine Freigabe für PROD.
- **Ausführender:** ChatGPT über das verbundene Supabase-Migrationswerkzeug, auf ausdrückliche Nutzerfreigabe.
- **Status:** Erfolgreich ausgeführt; Struktur-, Rechte- und Read-only-Bestandsprüfung erfolgreich. Funktionale Positiv-/Negativtests über die App stehen noch aus.
- **Tatsächlich ausgeführtes SQL bzw. unveränderlicher Verweis:** `supabase/migrations/20261104143331_db_dev_009_single_team_membership_guard.sql`; GitHub-Blob-SHA `b73af4ef0e45ce0d475f0498eb4bf8db31d0a09a`. Die Datei enthält den vollständigen an Supabase übergebenen SQL-Text.
- **Betroffene Objekte:**
  - Neue Triggerfunktion `public.enforce_single_team_membership()`.
  - Neue BEFORE-Trigger `team_members_single_team_guard` auf `public.team_members` und `team_member_roles_single_team_guard` auf `public.team_member_roles`.
  - Neuer Index `idx_team_member_roles_user` auf `public.team_member_roles(user_id)`.
  - Angepasste Funktionen `admin_add_team_role(uuid,uuid,text)`, `admin_create_team(uuid,text,integer,text,text,text,uuid)`, `admin_list_team_admin_candidates(uuid)` und `admin_complete_member_invitation(uuid,text,uuid,text,uuid)`.
- **Ergebnis:** Supabase meldete `success: true`. Die Migrationshistorie enthält Version `20261104143331` mit dem Namen `db_dev_009_single_team_membership_guard`.
- **Verifikation (read-only):**
  1. Beide neuen Trigger sind vorhanden und aktiviert; ihre Definition lautet BEFORE INSERT OR UPDATE OF `user_id, team_id`. Die bestehenden Audit-Trigger und der Schutz der letzten Mannschaftsadmin-Rolle sind weiterhin vorhanden.
  2. Kein Trigger auf `global_user_roles` wurde angelegt. Es existiert kein Gegentrigger, der eine spätere Superadmin-Hochstufung eines Mannschaftsmitglieds verhindert.
  3. `enforce_single_team_membership()` gehört `postgres`, ist SECURITY DEFINER und hat den festen Suchpfad `pg_catalog, public, auth`. EXECUTE für `anon` und `authenticated` ist false. `service_role` besitzt weiterhin EXECUTE; die Funktion ist triggerorientiert und die Anwendung ruft sie nicht als RPC auf.
  4. Die vier angepassten RPCs gehören `postgres`, sind SECURITY DEFINER, verwenden den festen Suchpfad und sind für `authenticated` ausführbar, nicht für `anon`. Die bestehenden EXECUTE-Rechte von `service_role` bleiben erhalten.
  5. Index `idx_team_member_roles_user` ist vorhanden.
  6. Benutzer mit Mehrfachzuordnung über die Vereinigungsmenge von `team_members` und `team_member_roles`: **0**.
  7. Die Einladungs-RPC enthält keine Sperre mehr gegen Superadmins als Zielpersonen. `admin_create_team` lässt einen Superadmin als Mannschaftsadmin-Ziel zu, sofern er Vereinsmitglied und noch keiner Mannschaft zugeordnet ist. Die Kandidatenliste schließt Superadmins nicht allein wegen ihrer globalen Rolle aus, sondern filtert tatsächliche Mannschaftszuordnungen.
  8. Die Migration enthält keine INSERT-/UPDATE-/DELETE-Anweisungen für bestehende Mitgliedschafts- oder Rollendaten und keine Änderungen an RLS-Policies. Die bestehenden Policies wurden read-only nach der Migration ausgelesen.
  9. Read-only Tabellenbestand nach Migration: `team_members` 3 Zeilen, `team_member_roles` 4, `club_members` 4, `club_member_roles` 1, `global_user_roles` 1. Diese Werte sind eine Momentaufnahme nach Ausführung, kein separater Vorher-/Nachher-Datenvergleich.
- **Security-/Performance-Advisor nach Ausführung:** Security: 3 Lint-Gruppen (INFO 1, WARN 2), darunter 38 SECURITY DEFINER-Hinweise, ein RLS-ohne-Policy-Hinweis für die absichtlich RPC-geschützten Kontexttabellen und ein Hinweis zur Passwort-Leak-Protection. Performance: 4 Lint-Gruppen (INFO 2, WARN 2), darunter 65 Mehrfach-Policies und 67 Auth-RLS-Initplan-Hinweise; der neu angelegte Index wird unmittelbar nach Erstellung noch als ungenutzt gemeldet. Diese Advisor-Hinweise sind nicht automatisch durch DB-DEV-009 verursacht und müssen als gesonderte Sicherheits-/Performance-Aufgaben bewertet werden.
- **Rollback/Wiederherstellung:** Ein Zurückbau müsste die beiden neuen Trigger entfernen, die ursprünglichen vier Funktionsdefinitionen aus dem dokumentierten Vorher-Stand wiederherstellen und den neuen Index sowie die Triggerfunktion erst nach Abhängigkeitsprüfung entfernen. Die vorherigen Live-Funktionsdefinitionen sind im Arbeitsverlauf read-only ausgelesen worden; ein automatischer Rollback wurde nicht ausgeführt. Vor einem Rollback ist eine neue, geprüfte Rücknahmemigration erforderlich.
- **Gegenstück in PROD:** Nicht ausgeführt, nicht freigegeben. PROD bleibt unverändert.
- **Zusätzliche Hinweise / Nachweisgrenzen:** Die Migration wurde ausschließlich in DEV ausgeführt. Ein echter App-Aufruf zum Hinzufügen/Entfernen von Rollen und ein Negativtest für eine zweite Mannschaftszuordnung wurden noch nicht ausgeführt. Ebenso sind die aktualisierten Edge Functions noch nicht deployed.


### DB-MIG-2026-004 – Gemeinsamer Abschluss der Mitglieder-/Trainer-Einladung (PROD)

- **Ausführungsdatensatz:** PROD
- **Supabase-Migrationsversion:** `20261105091350`
- **Migrationsname:** `r16_member_invitation_transaction_prod`
- **Datum/Uhrzeit (Europe/Berlin):** 05.11.2026, 10:13:50 (aus Supabase-Migrationsversion 09:13:50 UTC; Berlin = UTC+1).
- **Umgebung:** Supabase PROD – Projekt `qdugtpzgefpswnnqbusd`
- **Ausführungsweg:** Verbundenes Supabase-Migrationswerkzeug (`apply_migration`)
- **Anlass/Zweck:** Transaktionaler Abschluss der Profil- und Mitgliedschaftszuordnung als Backend-Grundlage für die Einladung in Vereins- und Mannschaftskontexten.
- **Betroffene Objekte:** Funktion `public.admin_complete_member_invitation(uuid,text,uuid,text,uuid)`; EXECUTE-Rechte für `authenticated`; EXECUTE für `PUBLIC` und `anon` entzogen.
- **Freigabe:** Ausdrückliche Nutzerfreigabe am 05.11.2026 für DB-DEV-007 auf PROD.
- **Ausführender:** ChatGPT über das verbundene Supabase-Migrationswerkzeug, auf ausdrückliche Nutzerfreigabe.
- **Status:** Erfolgreich ausgeführt; Struktur- und Rechteverifikation erfolgreich. Funktionaler End-to-End-Test noch offen.
- **Tatsächlich ausgeführtes SQL:** `supabase/migrations/20261105091350_r16_member_invitation_transaction_prod.sql` (vollständiger SQL-Text, identisch mit dem lokal bereitgestellten Skript DB-DEV-007).
- **Ergebnis:** Supabase meldete `success: true`. Die PROD-Migrationshistorie enthält Version `20261105091350` mit dem Namen `r16_member_invitation_transaction_prod`.
- **Verifikation (read-only):**
  - Funktion `admin_complete_member_invitation(uuid,text,uuid,text,uuid)` ist vorhanden.
  - `prosecdef = true`; fester `search_path = pg_catalog, public, auth`.
  - ACL: `postgres`, `service_role` und `authenticated` besitzen EXECUTE; `anon` besitzt kein EXECUTE. Kein PUBLIC-EXECUTE-Eintrag vorhanden.
  - `has_function_privilege`: `authenticated = true`, `anon = false`.
  - Die erwartete Prüfung auf eine abweichende Mannschaftszuordnung ist in der gespeicherten Funktionsdefinition vorhanden.
  - Migrationshistorie bestätigt den Eintrag.
- **Rollback/Wiederherstellung:** Neue Funktion. Nach Prüfung abhängiger Aufrufer wäre ein Rückbau über `DROP FUNCTION IF EXISTS public.admin_complete_member_invitation(uuid,text,uuid,text,uuid);` möglich. Vor einem Rollback ist sicherzustellen, dass keine Edge Function oder sonstiger Aufrufer davon abhängt. Kein Rollback ausgeführt.
- **Gegenstück in DEV:** DEV-Migration `20261103203047` / `r16_member_invitation_transaction_dev` ist vorhanden; separate DEV-Funktion und Praxistest bleiben zu beachten.
- **GitHub-Datei und Commit-SHA:** `supabase/migrations/20261105091350_r16_member_invitation_transaction_prod.sql` – Commit `4a4f456246525db0bbaf1489511fc95e503d803e`.
- **Zusätzliche Hinweise / Nachweisgrenzen:** Die Migration verändert keine bestehenden Mitgliedschafts- oder Rollendatensätze und keine RLS-Policies. Sie stellt die Backend-Funktion bereit, versendet aber selbst keine Einladungs-E-Mails und legt keine Auth-Benutzer an. Die spätere Einbindung der Edge Functions und der Ende-zu-Ende-Einladungstest sind nicht Bestandteil dieses Ausführungsschritts. **Historischer Stand zum Zeitpunkt dieser Migration:** DB-DEV-008 und DB-DEV-009 waren noch nicht in PROD ausgeführt. Beide wurden am 05.11.2026 nach separater Prüfung und Freigabe nachgezogen; siehe die folgenden Ausführungsdatensätze DB-MIG-2026-005 und DB-MIG-2026-006.


## DB-MIG-2026-005 – Vereinsmitglieder-RPC mit Profilnamen und Profilbildern (PROD)

- **Migrations-ID:** DB-MIG-2026-005 (fachlicher Vorgang DB-DEV-008)
- **Ausführungsdatensatz:** PROD
- **Datum:** 05.11.2026
- **Uhrzeit:** Vom Ausführungswerkzeug nicht separat und verlässlich zurückgegeben; keine Uhrzeit aus Dateinamen oder Chat-Zeitstempeln abgeleitet.
- **Umgebung:** Supabase PROD – Projekt `qdugtpzgefpswnnqbusd`
- **Ausführungsweg:** Verbundenes Supabase-Migrationswerkzeug (`apply_migration`)
- **Anlass/Zweck:** Vereinsmitgliederliste um Profilnamen und Profilbilder ergänzen, ohne die bestehende RPC `get_club_members_v2` oder die Profile-RLS-Policies zu verändern.
- **Betroffene Objekte:** Neue Funktion `public.get_club_members_v3(uuid)`; Rückgabe `user_id, email, display_name, avatar_url, is_club_admin, teams`.
- **Freigabe:** Ausdrückliche Nutzerfreigabe am 05.11.2026 für DB-DEV-008 auf PROD.
- **Ausführender:** ChatGPT über das verbundene Supabase-Migrationswerkzeug, auf ausdrückliche Nutzerfreigabe.
- **Status:** Erfolgreich ausgeführt; Struktur-, Funktionsmetadaten- und Rechteverifikation erfolgreich. Authentifizierte Positiv-/Negativtests und Frontend-Praxistest bleiben offen.
- **Supabase-Migrationsversion:** Vom Ausführungswerkzeug nicht zuverlässig zurückgegeben; deshalb hier bewusst nicht angegeben.
- **Tatsächlich ausgeführtes SQL bzw. Backup:** Vollständiges SQL-Backup lokal bereitgestellt als `DB-DEV-008_get_club_members_v3.sql`; SHA-256 `e0be1e9b0b04bb064ba921cc43efb6a45541d4b4c6ea5c135ea20eaf6a2a6b00`. Ein GitHub-Migrationsdateipfad wird erst eingetragen, wenn der tatsächlich ausgeführte PROD-SQL-Text bytegenau in `develop` versioniert wurde.
- **Ergebnis:** Supabase-Migrationswerkzeug meldete `success: true`.
- **Verifikation (read-only):**
  1. `to_regprocedure('public.get_club_members_v3(uuid)')` bestätigt die Existenz.
  2. Rückgabetyp enthält die sechs vereinbarten Felder.
  3. Funktion ist `SECURITY DEFINER`, `STABLE`, Owner `postgres`, fester `search_path = pg_catalog, public, auth`.
  4. EXECUTE für `authenticated` vorhanden; `anon` und `PUBLIC` nicht berechtigt; ACL enthält außerdem `postgres` und `service_role`.
  5. Bestehende Funktion `get_club_members_v2` bleibt erhalten.
  6. Keine Tabellen-, Mitgliedschafts- oder Profildatenänderung und keine RLS-Policy-Änderung Bestandteil der Migration.
- **Rollback/Wiederherstellung:** Nach Prüfung aller Aufrufer und Abhängigkeiten könnte die neue Funktion mit `DROP FUNCTION IF EXISTS public.get_club_members_v3(uuid);` entfernt werden. Kein Rollback ausgeführt.
- **Gegenstück in DEV:** DEV-Funktion `get_club_members_v3(uuid)` aus DB-DEV-008 ist vorhanden; der Superadmin-Frontendtest in DEV war bereits erfolgreich. Weitere Vereinsadmin-/Negativ-/Profilbildtests bleiben offen.
- **Zusätzliche Hinweise / Nachweisgrenzen:** Die Funktionsdefinition wurde read-only geprüft. Ein tatsächlicher Aufruf mit authentifizierten Benutzern unterschiedlicher Berechtigungen sowie ein vollständiger UI-Test sind noch nicht erfolgt.

## DB-MIG-2026-006 – Ein-Mannschaft-Absicherung und Rollen-RPCs (PROD)

- **Migrations-ID:** DB-MIG-2026-006 (fachlicher Vorgang DB-DEV-009)
- **Ausführungsdatensatz:** PROD
- **Supabase-Migrationsversion:** `20261105093559`
- **Migrationsname:** `db_dev_009_single_team_membership_guard_prod`
- **Datum/Uhrzeit (Europe/Berlin):** 05.11.2026, 10:35:59 (Migrationsversion 09:35:59 UTC; Berlin = UTC+1).
- **Umgebung:** Supabase PROD – Projekt `qdugtpzgefpswnnqbusd`
- **Ausführungsweg:** Verbundenes Supabase-Migrationswerkzeug (`apply_migration`)
- **Anlass/Zweck:** Serverseitige Durchsetzung der Ein-Mannschaft-Regel in beiden Zuordnungstabellen und Angleichung der Rollen-RPCs an das freigegebene Rollenmodell. Superadmins dürfen zusätzlich Vereins- oder Mannschaftsrollen besitzen; die globale Superadmin-Rolle bleibt erhalten.
- **Freigabe:** Ausdrückliche Nutzerfreigabe am 05.11.2026 nach Vorlage der vollständigen PROD-Release-SQL und der geprüften Bestands-/Definitionsunterschiede.
- **Ausführender:** ChatGPT über das verbundene Supabase-Migrationswerkzeug, auf ausdrückliche Nutzerfreigabe.
- **Status:** Erfolgreich ausgeführt; Struktur-, Funktions-, Rechte-, Index-, Trigger- und Bestandsverifikation erfolgreich. Funktionale Positivtests der Rollen-RPCs und vollständiger Einladungstest stehen noch aus.
- **Tatsächlich ausgeführtes SQL bzw. unveränderlicher Verweis:** PROD-Release-Backup `DB-DEV-009_PROD_final_single_team_membership_guard.sql`, 605 Zeilen / 22.897 Bytes, SHA-256 `6bcba806a3c37aff54a67ff59b5337ea8117d9e86ee90eeaee2e3e87e8602fbd`. Das an Supabase übergebene SQL wurde aus dieser geprüften Datei rekonstruiert; die SQL-Anweisungen und ihre Semantik entsprechen dem Backup, Kommentare wurden beim Aufruf nicht vollständig mitübergeben. Die Datei enthält im Kopf noch einen historischen Vorbereitungsvermerk („NICHT ausgeführt“); dieser Vermerk ist kein Statusnachweis und muss vor einer späteren GitHub-Versionierung korrigiert werden. Eine bytegenaue GitHub-Migrationsdatei wird erst nach dieser Korrektur angelegt.
- **Betroffene Objekte:**
  - Neue Triggerfunktion `public.enforce_single_team_membership()`.
  - Neue BEFORE-Trigger `team_members_single_team_guard` und `team_member_roles_single_team_guard` auf `public.team_members` bzw. `public.team_member_roles`.
  - Neuer Index `idx_team_member_roles_user` auf `public.team_member_roles(user_id)`.
  - Überarbeitete RPCs `admin_add_team_role`, `admin_create_team`, `admin_list_team_admin_candidates` und `admin_complete_member_invitation`.
- **Ergebnis:** Supabase meldete `success: true`; Migrationshistorie bestätigt Version `20261105093559`.
- **Verifikation (read-only):**
  1. Beide neuen Trigger sind vorhanden und aktiv; Definition jeweils BEFORE INSERT OR UPDATE OF `user_id, team_id`.
  2. Alle fünf Funktionen (Triggerfunktion plus vier RPCs) sind vorhanden, `SECURITY DEFINER` und besitzen den festen Suchpfad `pg_catalog, public, auth`.
  3. Die vier RPCs sind für `authenticated` ausführbar, nicht für `anon` oder `PUBLIC`; die Triggerfunktion ist nicht für `anon` oder `authenticated` ausführbar und bleibt triggerorientiert.
  4. Index `idx_team_member_roles_user` ist vorhanden.
  5. Bestehender Trigger `prevent_last_team_admin_removal` und Funktion `admin_remove_team_role` sind weiterhin vorhanden.
  6. Die bestehenden RLS-Policies auf `team_members` und `team_member_roles` blieben unangetastet; die geprüfte Policy-Anzahl beträgt zusammen fünf.
  7. Mehrfachzuordnungen über beide Mannschaftstabellen: **0 Benutzer**.
  8. Tabellenbestand nach Migration: `team_members` 5 Zeilen, `team_member_roles` 5 Zeilen.
- **Datenbilanz:** Die Migration führte keine Bereinigung oder Löschung bestehender Mitgliedschaftszeilen aus. Die geprüften Tabellenbestände nach Ausführung sind 5 bzw. 5 Zeilen. Ein eigenständiger Vorher-/Nachher-Datenexport wurde nicht erstellt.
- **Rollback/Wiederherstellung:** Kein automatischer Rollback. Ein Rückbau erfordert eine neue, geprüfte Rücknahmemigration, die die vorherigen vier PROD-Funktionsdefinitionen wiederherstellt und die beiden Trigger sowie den Index und die Triggerfunktion nach Abhängigkeitsprüfung entfernt. Bestehende Admin-Schutz- und Auditmechanismen müssen erhalten bleiben.
- **Gegenstück in DEV:** DEV-Migration `20261104143331` / `db_dev_009_single_team_membership_guard` vorhanden. PROD-Fassung enthält notwendige PROD-Legacy-Synchronisierung und wurde nicht blind aus DEV wiederholt.
- **Zusätzliche Hinweise / Nachweisgrenzen:** Die Migration ersetzt vier Funktionsdefinitionen und ergänzt Trigger/Index; sie ändert keine RLS-Policies. Die tatsächliche Einladung über die Edge Functions sowie positive Rollen- und UI-Tests sind noch offen. Die Einladungsstrecke bleibt bis zum Edge-Function-Deployment und den Praxistests deaktiviert.


## DB-MIG-2026-007 – E05 Paket 9: Manuelle Sperren- und Kartenkorrektur (DEV)

- **Migrations-ID:** DB-MIG-2026-007 (E05 Paket 9)
- **Ausführungsdatensatz:** DEV
- **Umgebung:** Supabase DEV – Projekt `pzazqvvoruqnqhcorbwx`
- **Datum:** 08.11.2026
- **Supabase-Migrationsversionen / Namen:**
  - `20261108212745` – `e05_package_09_manual_suspension_and_card_correction_v6`
  - `20261108213035` – `e05_package_09_fix_card_correction_player_lock`
  - `20261108213211` – `e05_package_09_fix_card_correction_authenticated_grant`
- **Ausführungsweg:** Verbundenes Supabase-Migrationswerkzeug (`apply_migration`), nach ausdrücklicher Nutzerfreigabe für Paket 9 in DEV.
- **Anlass/Zweck:** Manuelle Korrektur offener Sperren, Stornierung/Wiederherstellung gelber und roter Kartenereignisse, Erhalt gültiger manueller Zielzuordnungen und revisionssichere Audit-Snapshots.
- **Betroffene Objekte:** Spalten `training_behavior_event_audit.changed_by_snapshot`, `training_suspension_audit.changed_by_snapshot`, `training_suspensions.manual_target_locked`; Funktionen `e05_assert_suspension_correction_permission`, `e05_reconcile_suspensions_after_event_correction`, erweiterte `e05_assign_player_suspensions`, RPCs `correct_suspension` und `correct_training_behavior_event`; EXECUTE-Grants.
- **Freigabe:** Ausdrückliche Nutzerfreigabe am 08.11.2026 zur Umsetzung und Dokumentation ausschließlich in DEV.
- **Ausführender:** ChatGPT über das verbundene Supabase-Migrationswerkzeug, auf ausdrückliche Nutzerfreigabe.
- **Status:** Erfolgreich ausgeführt; DEV-Funktionstests und abschließende Read-only-Verifikation bestanden.
- **Tatsächlich ausgeführtes SQL / versionierte Dateien:**
  - `docs/E05_PAKET_09_MANUELLE_SPERREN_UND_KARTENKORREKTUR_2026-11-08.sql`
  - `docs/E05_PAKET_09_FIX_KARTENKORREKTUR_SPIELERLOCK_2026-11-08.sql`
  - `docs/E05_PAKET_09_FIX_KARTENKORREKTUR_EXECUTE_GRANT_2026-11-08.sql`
- **Ergebnis:** Alle drei Migrationen sind in `supabase_migrations.schema_migrations` registriert. Ein erster Ausführungsversuch der v6-Übermittlung schlug mit SQL-Syntaxfehler fehl, wurde nicht registriert und hinterließ keine Paket-9-Änderungen. Die vollständige erneute Übermittlung war erfolgreich. Während der DEV-Funktionstests wurden zwei Korrekturen erforderlich (Spielerzeilensperre: SELECT → PERFORM; Wiederherstellung des EXECUTE-Grants für authenticated). Beide Korrekturen wurden als eigene Migrationen erfolgreich eingespielt.
- **Verifikation (read-only):**
  1. Alle drei Migrationsversionen vorhanden.
  2. Die drei neuen Spalten sind vorhanden; `manual_target_locked` ist NOT NULL mit Default false.
  3. Beide Paket-9-RPCs sind SECURITY DEFINER mit festem `search_path = pg_catalog, public, auth`.
  4. EXECUTE: beide RPCs `authenticated = true`, `anon = false`, `service_role = false`, `PUBLIC = false`; interne Helfer sind für API-Rollen nicht ausführbar.
  5. RLS bleibt auf `training_behavior_events`, `training_behavior_event_audit`, `training_suspensions` und `training_suspension_audit` aktiviert.
  6. Bestehende append-only Audit-Trigger (UPDATE/DELETE/TRUNCATE-Schutz) sind weiterhin vorhanden.
  7. Korrigierte Spielerzeilensperre mittels `PERFORM p.id ... FOR UPDATE OF p` ist in der gespeicherten Funktionsdefinition vorhanden.
  8. Funktionstests: gelbe Karte stornieren/wiederherstellen und Sperrenstatus neu berechnen; rote Karte stornieren/wiederherstellen/erneut stornieren; manuelle Sperrenzuordnung; Schutz gültiger manueller Zuordnung bei automatischer Neuberechnung; Freigabe und Neuzuordnung nach Absage des Zielspieltags; unzulässiger Spieltyp; fremder Teamkontext; fehlende Authentifizierung; Schutz bereits abgeleisteter Sperren; Audit-Snapshots. Alle aufgeführten Tests bestanden.
  9. Alle Testfälle wurden in Transaktionen mit synthetischen Daten ausgeführt und zurückgerollt. Nachkontrolle: keine Test-Trainings, Test-Kartenereignisse, Test-Spieltagseinträge, Test-Sperren oder Test-Vereinseinstellungen verblieben.
- **Rollback/Wiederherstellung:** Paket-9-Schemaänderungen wurden nicht zurückgerollt. Sie sind Bestandteil des DEV-Entwicklungsstands. Die synthetischen Testdaten wurden zurückgerollt. Für ein Schema-Rollback wäre eine gesonderte, abhängigkeitssichere Rücknahmemigration erforderlich.
- **Gegenstück in PROD:** Nicht ausgeführt, nicht freigegeben. PROD bleibt unverändert.
- **Zusätzliche Hinweise / Nachweisgrenzen:** Keine vollständigen parallelen Last-/Race-Condition-Tests und kein Frontend-End-to-End-Test Bestandteil dieser Abnahme. Die ausführliche Testdokumentation liegt in `docs/E05_PAKET_09_ABNAHME_UND_AUSFUEHRUNG_2026-11-08.md`. Die DEV-first-Teststrategie ist in `docs/E05_TESTSTRATEGIE_UND_DEV_VORGEHEN_2026-11-08.md` festgehalten.



## DB-MIG-2026-008 – E05 Package 10: Trainingsdatumsbasierte Kartenchronologie und Sperrenzuordnung (DEV)

- **Migrations-ID:** DB-MIG-2026-008 (E05 Package 10)
- **Umgebung:** Supabase DEV – Projekt `pzazqvvoruqnqhcorbwx`
- **Datum:** 11.11.2026
- **Supabase-Migrationsversion / Name:** `20261111161403` – `e05_package_10_training_date_suspensions`
- **Ausführungsweg:** Verbundenes Supabase-Migrationswerkzeug (`apply_migration`), nach ausdrücklicher Nutzerfreigabe am 11.11.2026 ausschließlich für DEV.
- **Anlass/Zweck:** Fünfte aktive gelbe Karte chronologisch nach Trainingstag bestimmen; gelbe Sperre dem ersten zulässigen, nachfolgenden Spieltag zuordnen; manuelle Korrektur auf Zielspieltag nach Auslösertraining begrenzen; Neuanlage und Kartenkorrektur über denselben Reconciliation-Pfad führen.
- **Betroffene Objekte:** Ersetzt ausschließlich die vier Funktionen `public.award_training_behavior_event(uuid,uuid,text,text)`, `public.e05_assign_player_suspensions(uuid,uuid,uuid)`, `public.e05_reconcile_suspensions_after_event_correction(uuid,uuid,text)` und `public.correct_suspension(uuid,uuid,text)`. Keine Tabellen, Spalten, Trigger, RLS-Policies, Spielarten-Einstellungen oder Grants wurden geändert.
- **Freigabe:** Ausdrückliche Nutzerfreigabe zur Ausführung in DEV und anschließenden Dokumentation am 11.11.2026.
- **Ausführender:** ChatGPT über das verbundene Supabase-Migrationswerkzeug.
- **Status:** Erfolgreich ausgeführt; Supabase meldete `success: true`; die Migrationshistorie bestätigt Version `20261111161403`.
- **Tatsächlich ausgeführtes SQL / versionierte Datei:** `supabase/migrations/20261111161403_e05_package_10_training_date_suspensions.sql`. Der identische Review-Stand verbleibt zusätzlich unter `docs/sql-drafts/E05_PACKAGE_10_MIGRATION_DRAFT.sql`.
- **Ergebnis und Verifikation (read-only):**
  1. Migrationsversion `20261111161403` ist in der Supabase-Migrationshistorie vorhanden.
  2. Alle vier Funktionen sind vorhanden, `SECURITY DEFINER`, mit festem `search_path = pg_catalog, public, auth`.
  3. EXECUTE: `award_training_behavior_event` und `correct_suspension` sind für `authenticated` ausführbar, nicht für `anon`; die internen Funktionen `e05_assign_player_suspensions` und `e05_reconcile_suspensions_after_event_correction` sind für API-Rollen nicht ausführbar.
  4. Die bestehenden Spielarten-Einstellungen wurden nicht verändert. Read-only-Prüfung ergab für beide DEV-Mannschaften keinen Mannschafts-Override und keine befüllte Vereinskonfiguration.
  5. Eine bestehende offene gelbe Sperre ist weiterhin vorhanden und hat wegen der leeren Spielartenkonfiguration keine Zielzuordnung. Dies entspricht der unveränderten Konfiguration; es wurde keine Einstellung automatisch ergänzt.
  6. Eine read-only-Abfrage fand zwei offene Sperren ohne Zielspieltag. Diese sind wegen fehlender konfigurierter relevanter Spielarten nicht automatisch zuordenbar; die zugehörigen Auslöserdaten wurden geprüft.
  7. Supabase Security Advisor meldet weiterhin allgemeine SECURITY DEFINER-Hinweise für mehrere bestehende RPCs, darunter die bereits für `authenticated` freigegebenen öffentlichen RPCs `award_training_behavior_event` und `correct_suspension`. Die Paket-10-Migration hat diese Berechtigungen unverändert übernommen und keine neuen API-Grants vergeben.
- **Fehlgeschlagener Erstversuch:** Ein erster Aufruf der Migration scheiterte mit Syntaxfehler an der fehlenden Statement-Terminierung nach den PL/pgSQL-Funktionsdefinitionen. Die Migration wurde dabei nicht registriert. Die vier Funktionsdefinitionen in Migrations- und Rollbackdatei wurden korrigiert; anschließend war die erneute Ausführung erfolgreich. Die Migrationshistorie enthält nur den erfolgreichen Lauf.
- **Rollback/Wiederherstellung:** Vollständige vor Package 10 gesicherte Originaldefinitionen aller vier Funktionen liegen in `supabase/rollback/20261111090000_e05_package_10_training_date_suspensions_rollback.sql`. Ein Rollback wurde nicht ausgeführt.
- **Gegenstück in PROD:** Nicht ausgeführt, nicht freigegeben. PROD und GitHub `main` bleiben unverändert.
- **Testumfang / Nachweisgrenzen:** Nach der Migration wurden Funktionsdefinitionen, Suchpfade, Grants, Migrationshistorie und Konfiguration read-only verifiziert. Es wurden keine Testkarten, Test-Sperren oder Test-Spieltagzuordnungen erzeugt. Ein vollständiger fachlicher Funktionstest mit synthetischen Daten und ein Frontend-End-to-End-Test stehen noch aus und sind Bestandteil der anschließenden DEV-Praxistests.


## DB-MIG-2026-009 – E05: Berechtigungsgeprüfte Lese-RPCs für sperrenrelevante Spielarten (DEV)

- **Datum:** 11.11.2026
- **Umgebung:** Supabase DEV – Projekt `pzazqvvoruqnqhcorbwx`
- **Migrationsversion / Name:** `20261111180619` – `e05_suspension_game_type_settings_read_rpcs`
- **Freigabe:** Ausdrückliche Nutzerfreigabe am 11.11.2026 nach reproduziertem Frontend-Fehler `permission denied for table user_club_context`; DEV ausschließlich.
- **Anlass/Zweck:** Die Verwaltungsoberfläche konnte die bereits vorhandenen Vereins-/Mannschaftseinstellungen für sperrenrelevante Spielarten nicht laden. Statt direkter Tabellenlesezugriffe, deren RLS-/Kontextprüfung auf `user_club_context` scheiterte, werden zwei eng begrenzte, serverseitig berechtigungsgeprüfte Lese-RPCs verwendet.
- **Betroffene Objekte:** Neu: `public.get_club_suspension_game_types(uuid)` und `public.get_team_suspension_game_type_settings(uuid)`. Beide sind `STABLE SECURITY DEFINER`, fester Suchpfad `pg_catalog, public, auth`, Eigentümer `postgres`. Keine Tabellen, Spalten, Daten, Trigger, RLS-Policies oder vorhandenen Funktionen geändert.
- **Berechtigungslogik:** Vereinslesefunktion verlangt Authentifizierung und `can_manage_club_context(p_club_id)`. Mannschaftslesefunktion verlangt Authentifizierung und entweder Mannschaftsrolle `trainer`/`admin` oder den bereits ausgewählten, berechtigten Mannschaftskontext über `has_selected_team_context(p_team_id)`. Beide Funktionen geben ausschließlich die angefragte Konfiguration zurück.
- **Grants:** EXECUTE nur für `authenticated`; EXECUTE für `anon` und `PUBLIC` entzogen. Keine Tabellenrechte erweitert.
- **Ausführungsweg:** Supabase-Migrationswerkzeug (`apply_migration`) nach ausdrücklicher Freigabe. Supabase meldete `success: true`; Migrationshistorie bestätigt Version `20261111180619`.
- **Versionierte SQL-Quelle:** `supabase/migrations/20261111180619_e05_suspension_game_type_settings_read_rpcs.sql`.
- **Rollback:** `supabase/rollback/20261111180619_e05_suspension_game_type_settings_read_rpcs_rollback.sql`. Rückbau erst nach Rücknahme der Frontend-Aufrufe; entfernt ausschließlich die beiden neuen RPCs.
- **Read-only-Verifikation:** Beide Funktionen vorhanden; Eigentümer `postgres`; SECURITY DEFINER; Suchpfad fest; `authenticated` EXECUTE = true; `anon` EXECUTE = false; `PUBLIC` EXECUTE = false. Migration in Supabase-Historie vorhanden.
- **Frontend-Anpassung:** `renderSuspensionGameTypeSettings` ruft nun die beiden RPCs statt direkter SELECTs auf den Einstellungstabellen auf. Commit auf `develop`: `c64a4e2a90be1e48551346d9cf71b523a73c639a`.
- **Dokumentations-Commits:** Migration `b8e83f1f6fb35f01015bc42dfc585c5d3e63b1cb`; Rollback `97fd20d56319372afa39ab8feb46ba0400f94de4`.
- **Testumfang / Nachweisgrenzen:** Bisher statische Prüfung und Metadaten-/Grant-Verifikation. Noch offen sind echte Browser-Ladetests mit Vereinsadmin, Mannschaftsadmin und Trainer sowie Negativtests für unberechtigte Vereins-/Mannschaftskontexte. Speichern über die bestehenden RPCs wurde nicht verändert und muss im Frontend-Praxistest erneut geprüft werden.
- **PROD / GitHub main:** Nicht ausgeführt, nicht freigegeben; unverändert.


## DB-MIG-2026-010 – E05: Alle Spieltage als Sperrziele (DEV – erfolgreich ausgeführt)

- **Freigabe:** Ausdrückliche Nutzerfreigabe am 12.11.2026 zur Umsetzung ausschließlich in Supabase DEV.
- **Ausführungsdatum:** 12.11.2026
- **Umgebung:** Supabase DEV – Projekt `pzazqvvoruqnqhcorbwx`
- **Migrationsversion / Name:** `20261112055415` – `e05_all_matchdays_suspension_targets`
- **Ausführungsweg:** Supabase `apply_migration`; Rückmeldung `success: true`.
- **Anlass/Zweck:** Vereins-/Mannschaftskonfiguration sperrenrelevanter Spielarten aus automatischer Zuordnung, manueller Korrektur und Sperrenableistung entfernen. Jeder geplante Spieltag ist unabhängig von `game_type`, einschließlich NULL, zulässig.
- **Betroffene Objekte:** `e05_assign_player_suspensions(uuid,uuid,uuid)`, `correct_suspension(uuid,uuid,text)`, `serve_matchday_suspensions(uuid)`.
- **Tatsächlich ausgeführtes SQL bzw. unveränderlicher Verweis:** `supabase/migrations/20261112055415_e05_all_matchdays_suspension_targets.sql` in `develop`. Der Migrationsdienst registrierte die Version `20261112055415`; der Dateiname wurde danach an die registrierte Version angeglichen. Der ausgeführte SQL-Inhalt ist im GitHub-Migrationsfile abgelegt.
- **Rollback/Wiederherstellung:** `supabase/rollback/20261112055415_e05_all_matchdays_suspension_targets_rollback.sql`. Nur vorbereitet; nicht ausgeführt und nicht live getestet.
- **Read-only-Verifikation:** Alle drei Zielfunktionen vorhanden; Signaturen unverändert; Eigentümer `postgres`; `SECURITY DEFINER = true`; Suchpfad `pg_catalog, public, auth`. EXECUTE-ACLs unverändert: `correct_suspension` und `serve_matchday_suspensions` für `authenticated` und Eigentümer; `e05_assign_player_suspensions` nur für Eigentümer. `anon` besitzt für keine der drei Funktionen EXECUTE.
- **Funktionsdefinitionen:** Keine Spielarten-Konfigurationsreferenzen, kein `v_types`, keine Spielartfilter in der automatischen Zuordnung; manuelle Korrektur enthält keine Spielart-Zielprüfung; Sperrenableistung enthält keine Spielartvariable oder -prüfung.
- **Chronologie:** `e05_reconcile_suspensions_after_event_correction` weiterhin mit `training_date_snapshot` und `ORDER BY e.training_date_snapshot, e.id` nachgewiesen. Diese Funktion wurde nicht verändert.
- **Datenumfang:** Keine Tabellen, Spalten, Daten, Trigger, RLS-Policies oder Grants geändert.
- **Tests / Nachweisgrenzen:** Read-only Prüfung der Funktionsdefinitionen, Signaturen, SECURITY DEFINER, Suchpfade und ACLs abgeschlossen. Keine synthetischen Testdaten und keine echten Sperren-/Spieltag-Aktionen ausgeführt; fachliche Funktions-/E2E-Tests bleiben offen.
- **Gegenstück in PROD:** Nicht ausgeführt, nicht freigegeben. PROD und GitHub `main` unverändert.
- **Frontend:** Noch nicht angepasst. Separater Folgeschritt nach DB-Umsetzung.


## E05 – Datenkorrektur Saisonzuordnung DEV (12.11.2026)

- **Freigabe:** Nutzerbestätigung am 12.11.2026, sämtliche bislang saisonlosen Termine der DEV Mannschaft der aktiven Saison 2026/2027 zuzuordnen, auch wenn die Termine vor Anlage der Saison stattfanden.
- **Umgebung:** Supabase DEV, Projekt `pzazqvvoruqnqhcorbwx`. PROD und GitHub `main` nicht berührt.
- **Ziel:** Aktive Saison `2026/2027`, ID `c63eccff-6f0b-4d2f-add2-554e85ae07ef`, Team `DEV Mannschaft`, ID `4a8830e3-8852-4bb6-be22-279296d0a727`.
- **Vorheriger Befund:** 8 von 10 Spieltagen und 12 von 15 Trainings der DEV Mannschaft hatten `season_id IS NULL`. Alle 20 Datensätze gehörten fachlich zur Saison 2026/2027. Ursache: Saison wurde erst am 30.10.2026 angelegt; Frontend-Schreibpfade setzten bei fehlender aktiver Saison `season_id: season?.id || null`. Die Spalten erlauben NULL; auf `trainings` und `matchdays` existiert kein Trigger zur automatischen Saisonzuordnung.
- **Ausgeführte Datenkorrektur:** Ausschließlich Datensätze der DEV Mannschaft mit `season_id IS NULL` wurden auf die oben genannte aktive Saison gesetzt. Ergebnis der UPDATE-CTEs: 8 Spieltage und 12 Trainings aktualisiert.
- **SQL:**
  ```sql
  with target as (
    select '4a8830e3-8852-4bb6-be22-279296d0a727'::uuid as team_id,
           'c63eccff-6f0b-4d2f-add2-554e85ae07ef'::uuid as season_id
  ),
  updated_matchdays as (
    update public.matchdays m set season_id = target.season_id
    from target
    where m.team_id = target.team_id and m.season_id is null
    returning m.id
  ),
  updated_trainings as (
    update public.trainings tr set season_id = target.season_id
    from target
    where tr.team_id = target.team_id and tr.season_id is null
    returning tr.id
  )
  select (select count(*) from updated_matchdays) as matchdays_updated,
         (select count(*) from updated_trainings) as trainings_updated;
  ```
- **Nachprüfung:** 0 Spieltage und 0 Trainings ohne Saisonzuordnung; danach 10/10 Spieltage und 15/15 Trainings der DEV Mannschaft der Saison 2026/2027 zugeordnet. Andere Mannschaft G-Junioren unverändert und bereits vollständig zugeordnet.
- **Art der Änderung:** Datenkorrektur (DML), keine Schemaänderung und keine Migration. Keine Tabellen, Spalten, Funktionen, Trigger, RLS-Policies oder Grants geändert.
- **Offen:** Frontend-Erstellungspfad absichern, damit Spieltage/Trainings nicht mehr stillschweigend ohne aktive Saison angelegt werden können. Einzel-Training, Trainingsserie und Spieltag müssen berücksichtigt werden. Optional serverseitige Absicherung gesondert prüfen und vor Umsetzung freigeben lassen.


## E05 – Reparatur bestehender Sperrenzuordnungen DEV (12.11.2026)

- **Freigabe / Anlass:** Fortsetzung der ausdrücklich beauftragten DEV-Korrektur der Sperrenproblematik.
- **Umgebung:** Supabase DEV Projekt `pzazqvvoruqnqhcorbwx`; Team DEV Mannschaft `4a8830e3-8852-4bb6-be22-279296d0a727`; Saison 2026/2027 `c63eccff-6f0b-4d2f-add2-554e85ae07ef`.
- **Diagnose:** Nach der Saison-Datenkorrektur waren alle Spieltage/Trainings korrekt zugeordnet, aber bestehende offene Sperren hatten weiterhin NULL als intended_matchday_id. Die Datenbankfunktionen für Kartenerfassung/-korrektur und Sperrenzuordnung sind getrennt: `e05_reconcile_suspensions_after_event_correction` korrigiert den fünften Karteneintrag und ruft anschließend `e05_assign_player_suspensions` auf; `e05_assign_player_suspensions` allein ändert keine fünfte-Karte-Quelle.
- **Tom Achtzehn Jahre:** Fünf aktive gelbe Karten mit Trainingsdaten 15.10., 20.10., 05.11., 07.11. und 09.11.2026. Die offene gelbe Sperre verwies zuvor fälschlich auf die Karte vom 20.10. Nach Aufruf von `e05_reconcile_suspensions_after_event_correction` für die aktive Karte vom 09.11. wurde die Quelle auf Ereignis `22486ebf-d39a-4bd9-b8c7-bb6a2c1cc522` (09.11.) korrigiert und die Sperre auf den nächsten geplanten Spieltag 14.11.2026 / Flensburg zugeordnet.
- **Spieler Dreißig:** Die offene rote Sperre vom 15.10.2026 hatte ebenfalls keine Zielzuordnung. Aufruf von `e05_assign_player_suspensions` hat sie auf den 14.11.2026 / Flensburg gesetzt.
- **Ausgeführte DB-Funktionen:**
  ```sql
  select public.e05_reconcile_suspensions_after_event_correction(
    '22486ebf-d39a-4bd9-b8c7-bb6a2c1cc522'::uuid,
    '1c84aee5-0569-4c92-a53b-9237382f2b43'::uuid,
    'DEV-Korrektur: chronologisch fünfte aktive Gelbe Karte und Neuzuordnung nach Saison-Datenkorrektur'
  );
  select public.e05_assign_player_suspensions(
    '4a8830e3-8852-4bb6-be22-279296d0a727'::uuid,
    '90387b6d-8da0-4f11-98bf-0175670d39ec'::uuid,
    '1c84aee5-0569-4c92-a53b-9237382f2b43'::uuid
  );
  ```
- **Nachprüfung:** Beide offenen Sperren zeigen Status `open`, Zielspieltag 14.11.2026, Gegner Flensburg, Spielart Freundschaftsspiel, Status des Spieltags `planned`. Tom-Quelle ist die gelbe Karte vom 09.11.2026. Audit-Einträge dokumentieren die Korrektur der Kartenquelle sowie beide Zielzuordnungen.
- **Art der Änderung:** Aufruf vorhandener, abgesicherter Datenbankfunktionen; keine direkte Tabellenänderung, keine Schemaänderung, keine Migration, keine RLS-/Grant-/Trigger-Änderung.
- **PROD / main:** unverändert.
- **Offen:** Browser-Praxistest in DEV; prüfen, ob Historie die Sperre jetzt beim 09.11.-Ereignis zeigt und ob Tom sowie Spieler Dreißig für den Spieltag 14.11. als gesperrt erscheinen. Der Spieltag wurde nicht abgeschlossen; keine Sperre wurde als abgeleistet markiert.


## DB-MIG-2026-011 – E05 Sperrprüfung Kaderempfehlung und Nominierung (12.11.2026)

- **Status:** Freigabepaket erstellt; NICHT ausgeführt.
- **Umgebung:** ausschließlich Supabase DEV vorgesehen. PROD und GitHub `main` unverändert.
- **Ausgangsbasis:** Read-only-Prüfung der DEV-RPC `save_matchday_recommendation(uuid,uuid[])`, Ausnahme-RPCs `grant_suspension_exception(uuid,uuid,text)` und `revoke_suspension_exception(uuid,text)`, Tabellen/Spalten, RLS-Policies und vorhandener Trigger auf `matchday_players`.
- **Änderungsumfang:** Neue dedizierte SECURITY DEFINER-Triggerfunktion `e05_assert_matchday_player_not_suspended()` mit festem search_path und rein lesender Sperrenprüfung; zwei BEFORE-Trigger auf `matchday_players` und `matchday_recommendation_players`; guarded Erweiterung der bestehenden Empfehlungs-RPC um dieselbe Sperrenprüfung.
- **Fachregel:** Offene Sperre mit `intended_matchday_id` gleich Zielspieltag blockiert Empfehlung und Nominierung. Eine aktive Ausnahme für exakt diesen Spieltag (`revoked_at IS NULL`) erlaubt sie. Ausnahme bleibt dokumentiert; Sperre wird durch bestehende Ausnahme-RPC verschoben. Widerruf macht die Sperre nach erneuter Zuordnung wieder wirksam.
- **Unverändert:** Ausnahme-RPCs, bestehende Trigger, RLS-Policies, Tabellen/Spalten, vorhandene Daten, bestehende Empfehlungen/Nominierungen, übrige E05-Funktionen. Keine automatische Entfernung bestehender Nominierungen. Keine Frontendänderung.
- **Migration:** `supabase/migrations/20261112120000_e05_suspension_nomination_guard.sql`.
- **Rollback:** `supabase/rollback/20261112120000_e05_suspension_nomination_guard_rollback.sql` (stellt die vorab geprüfte ursprüngliche Empfehlungs-RPC wieder her und entfernt ausschließlich die neuen Trigger/Funktion).
- **Spezifikation:** `docs/E05_DB_MIG_2026_011_SPERRPRUEFUNG_KADERNOMINIERUNG.md`.
- **Wichtiger Status:** Dateien liegen auf `develop`; Migration wurde weder ausgeführt noch in Supabase-Migrationshistorie registriert. Rollback nicht ausgeführt. Umsetzung erst nach gesonderter ausdrücklicher Freigabe.


## DB-MIG-2026-011 – E05 Sperrenprüfung für Kaderempfehlung und Nominierung (12.11.2026)

- **Status:** Vollständiges Freigabepaket in `develop` vorbereitet; ausdrücklich NICHT in Supabase ausgeführt.
- **Ziel:** Regulär gesperrte Spieler werden bei der Speicherung der Kaderempfehlung und bei direkter Nominierung in `matchday_players` serverseitig abgewiesen. Eine nicht widerrufene Ausnahme für genau den ursprünglichen Spieltag erlaubt die Teilnahme; die bestehende Ausnahme bleibt begründungspflichtig, auditiert und verschiebt die offene Sperre über die vorhandene RPC auf den nächsten Spieltag.
- **Read-only-Basis:** `save_matchday_recommendation(uuid,uuid[])` war SECURITY INVOKER, Owner postgres, search_path `pg_catalog, public`, EXECUTE für postgres/authenticated/service_role. Bestehende Ausnahme-RPCs `grant_suspension_exception(uuid,uuid,text)` und `revoke_suspension_exception(uuid,text)` bleiben unverändert. Bestehende Trigger und RLS-Policies auf `matchday_players` bleiben erhalten.
- **Migration:** `supabase/migrations/20261112191000_e05_suspension_nomination_guard.sql`.
- **Rollback:** `supabase/rollback/20261112191000_e05_suspension_nomination_guard_rollback.sql` (stellt die vorab gelesene RPC-Definition wieder her und entfernt nur den neuen Trigger/dessen Funktion).
- **Spezifikation:** `docs/E05_DB_MIG_2026_011_SPERRPRUEFUNG_KADERNOMINIERUNG.md`.
- **Änderungsumfang:** CREATE OR REPLACE der Empfehlungs-RPC mit zusätzlicher Sperrenprüfung; neue SECURITY INVOKER Triggerfunktion und BEFORE INSERT/UPDATE-Trigger auf `matchday_players`; keine Tabellen-/Spalten-/Daten-/RLS-Policy-Änderung. Bestehende Nominierungen werden nicht automatisch gelöscht.
- **Wichtige Ausnahmebehandlung:** Die Prüfung akzeptiert ausschließlich einen nicht widerrufenen Ausnahme-Datensatz für genau die betreffende Sperre und den betreffenden Spieltag. Die bestehende Grant-Funktion verschiebt das offene Sperrziel; der Ausnahme-Datensatz bleibt als Nachweis des ursprünglichen Spieltags erhalten.
- **Freigabegrenze:** Nur Entwurf. Keine SQL-Ausführung, keine Migration registriert, keine Frontendänderung. PROD und GitHub `main` unverändert.
- **Nach Freigabe zu testen:** gesperrte Empfehlung abweisen; ungesperrte Empfehlung zulassen; direkte Nominierung ohne Ausnahme abweisen; Nominierung mit Ausnahme zulassen; nach Widerruf erneut abweisen; Team-/Saisonkontext, RLS, ACLs, bestehende Trigger und Audit prüfen.


## DB-MIG-2026-011 – E05 Sperrenprüfung bei Kaderempfehlung und Nominierung (12.11.2026)

- **Status:** Nach ausdrücklicher Freigabe erfolgreich in Supabase DEV ausgeführt; technische Nachprüfung bestanden, Praxistests noch offen.
- **Migration:** `20261112191000_e05_suspension_nomination_guard`; registrierte Supabase-Version `20261112181910`.
- **Änderungen:** `save_matchday_recommendation(uuid,uuid[])` um Sperrenprüfung ergänzt; neue SECURITY INVOKER Triggerfunktion `prevent_suspended_matchday_nomination()`; neuer BEFORE INSERT/UPDATE-Trigger `matchday_players_prevent_suspended_nomination`.
- **Nachprüfung:** Migration registriert; neuer Trigger vorhanden; alle drei bisherigen Trigger auf `matchday_players` erhalten; Empfehlungs-RPC bleibt SECURITY INVOKER mit unveränderter ACL; acht RLS-Policies unverändert vorhanden.
- **Ausnahmeverhalten:** Nur eine nicht widerrufene Ausnahme für exakt die betreffende Sperre und den betreffenden Spieltag erlaubt Empfehlung/Nominierung. Bestehende Grant-/Revoke-RPCs unverändert.
- **Keine Datenkorrektur:** Keine bestehenden Sperren, Ausnahmen oder Nominierungen verändert; keine Tabellen-/Spalten-/RLS-Änderung.
- **Offen:** Kontrollierte DEV-Positiv-/Negativtests und Rollen-/Ausnahmepraxistest.
- **PROD / main:** unverändert.
- **Rollback:** `supabase/rollback/20261112191000_e05_suspension_nomination_guard_rollback.sql`.
- **Details:** `docs/E05_DB_MIG_2026_011_SPERRPRUEFUNG_KADERNOMINIERUNG.md`.


## DB-MIG-2026-011 – Nachtrag Frontend-/DB-Tests (12.11.2026)

- DB-Direktinsert eines regulär gesperrten Spielers für den zugeordneten Spieltag wurde mit SQLSTATE 23514 abgewiesen. Keine Zeile angelegt.
- Positivkontrolle für ungesperrten Spieler innerhalb einer Transaktion erfolgreich; Transaktion zurückgerollt.
- Frontend-Commit `32afa447a7b6e9baf46d1c55412fd03023c39339`: Sperrstatus im Spieltagskader sichtbar, Ausschluss aus Empfehlung, begründungspflichtiger Ausnahmeaufruf und erneute Prüfung gespeicherter Empfehlung.
- JS-Syntaxprüfung erfolgreich. Browser-/Rollen-/Widerrufstest ausstehend.


## E05 DEV-Konsolidierungsnachtrag – DB-MIG-2026-011 und atomare Ausnahme-Rücknahme (14.11.2026)

Dieser Nachtrag korrigiert ältere Zwischenstände in diesem Protokoll. Die Einträge vom 12.11.2026 mit Status „nicht ausgeführt“, „Praxistests ausstehend“ oder „Widerruf nicht atomar“ sind historische Momentaufnahmen und nicht der aktuelle DEV-Stand.

### DB-MIG-2026-011 – Sperrprüfung Kaderempfehlung und Nominierung

- **Status:** In Supabase DEV registriert und live vorhanden.
- **Supabase-Version/Name:** `20261112181910` / `20261112191000_e05_suspension_nomination_guard`.
- **Tatsächlich registrierte Datei:** `supabase/migrations/20261112191000_e05_suspension_nomination_guard.sql`. Die ältere Datei `20261112120000_e05_suspension_nomination_guard.sql` ist ein früher Entwurfsstand, nicht die registrierte Version.
- **Live-Nachweis:** `save_matchday_recommendation(uuid,uuid[])` enthält die Sperrenprüfung und bleibt SECURITY INVOKER. `prevent_suspended_matchday_nomination()` ist SECURITY INVOKER; Trigger `matchday_players_prevent_suspended_nomination` ist auf `matchday_players` aktiv. Die drei zuvor vorhandenen Trigger sind ebenfalls vorhanden.
- **Funktionale Tests:** Direkter gesperrter Nominierungs-INSERT wurde mit SQLSTATE 23514 abgewiesen; ungesperrter Positivtest wurde transaktional zurückgerollt. Die Nutzerabnahme der sechs Sperren-/Spieltagfälle sowie der Rollenfälle A1–A6 und T1–T8 ist in den E05-Testdokumenten festgehalten.
- **PROD:** Nicht ausgeführt; keine Freigabe.

### Nachfolgende DEV-Migration – atomare Ausnahme-Rücknahme

- **Supabase-Version/Name:** `20261113035705` / `e05_atomic_exception_revocation_20261113`.
- **Live-Nachweis:** `revoke_suspension_exception(uuid,text)` sperrt den Spieler über einen Advisory Lock und die Spielerzeile, widerruft die Ausnahme, berechnet die Sperrenzuordnung neu und entfernt eine bestehende Nominierung nur dann, wenn die Sperre danach wieder genau dem ursprünglichen Spieltag zugeordnet ist. Bei bereits dokumentiertem Einsatz (`played=true`) wird der Widerruf abgebrochen. Das Audit enthält den Status `nomination_removed` sowie den Snapshot der entfernten Nominierung.
- **Synchronisierung:** `prevent_suspended_matchday_nomination()` verwendet denselben spielerbezogenen Advisory Lock.
- **Original-SQL-Nachweis:** Die Migrationsversion ist in Supabase DEV registriert, aber die zugehörige Migrationsdatei und ein Rollback konnten im aktuellen GitHub-Baum nicht gefunden werden. Der exakte tatsächlich ausgeführte SQL-Text ist damit derzeit nicht revisionssicher über GitHub referenziert. Nicht rekonstruieren oder als vorhandene Datei ausgeben; als Release-Gate offen halten, bis der Originaltext/Export wiedergefunden oder eine dokumentierte Ausnahmeentscheidung getroffen wurde.
- **PROD:** Nicht ausgeführt; keine Freigabe.

### Release-Gate

Vor einem PROD-Rollout sind mindestens erforderlich:
1. Original-SQL und Rollback für Version `20261113035705` wiederfinden bzw. den fehlenden Nachweis explizit behandeln.
2. DEV- und PROD-Livebestand getrennt read-only vergleichen.
3. Eine konsolidierte, ausführbare PROD-Migrationsreihenfolge mit Vorbedingungen, Prüfabfragen und Rollback-/Wiederherstellungsplan erstellen.
4. Ausdrückliche separate Freigabe einholen.

Keine SQL-Ausführung, keine Supabase-Schreiboperation und keine Änderung an `main` oder PROD im Rahmen dieses Nachtrags.


### Korrektur zum Original-SQL-Nachweis – Migration 20261113035705 (14.11.2026)

Der vorherige Nachtrag in Abschnitt 7 erklärte die Originaldatei irrtümlich für nicht auffindbar. Die vollständige SQL-Fassung war bereits im Repository vorhanden, allerdings unter `docs/` statt unter `supabase/migrations/`.

- **Original-SQL:** `docs/E05_SQL_ENTWURF_WIDERRUF_AUSNAHME_MIT_NOMINIERUNGSENTFERNUNG_2026-11-12.sql`
- **Datei-SHA (Git blob):** `5b5ac4fd8c14be5bc00ff8d4774ad1d1ac9800b0`
- **Inhaltlicher Status im Datei-Header:** „AM 13.11.2026 als Supabase-DEV-Migration ausgeführt“; Migration `e05_atomic_exception_revocation_20261113`.
- **Rollback-Entwurf:** `docs/E05_SQL_ROLLBACK_ENTWURF_WIDERRUF_AUSNAHME_2026-11-12.sql`
- **Rollback-Datei-SHA (Git blob):** `630c6949faa6e45daf9c758364cb11eb86b09a65`
- **Rollback-Status:** Review-Entwurf, ausdrücklich nicht ausgeführt. Er stellt die vorherigen Funktionsdefinitionen wieder her; er rekonstruiert gelöschte Nominierungen nicht automatisch.
- **Ausführungs- und Testnachweis:** `docs/E05_UMSETZUNGSVORSCHLAG_SPERRMASSNAHMEN_OPTIONSMENUE_2026-11-12.md`, Abschnitte 10.7–10.10: Migration erfolgreich registriert unter Version `20261113035705`; read-only Funktions-/ACL-/Triggerprüfung; Positiv-/Negativtests; echter Zwei-Session-Konkurrenztest mit bestandenem Ergebnis.
- **Live-Abgleich:** Die DEV-Definitionen von `revoke_suspension_exception(uuid,text)` und `prevent_suspended_matchday_nomination()` wurden erneut ausgelesen. Die im Original-SQL dokumentierten Änderungen sind im Live-Stand vorhanden.

**Korrektur des Release-Gates:** Der Original-SQL-Text ist in GitHub vorhanden. Das frühere Gate „Original-SQL wiederfinden“ ist damit geschlossen. Die Datei liegt als ausgeführter SQL-Nachweis unter `docs/`, nicht im standardisierten Migrationsordner `supabase/migrations/`. Für das PROD-Paket muss daraus eine sauber versionierte, geprüfte Migration samt Wiederherstellungsplan abgeleitet werden; die vorhandene Rollback-Datei bleibt ein nicht ausgeführter Entwurf und ist vor PROD-Einsatz gesondert zu reviewen.

Keine Supabase-Schreiboperation und keine PROD-Änderung im Rahmen dieser Korrektur.


### DB-MIG-2026-012 – E05 PROD Paket 1: Trainingsereignisse und Ereignis-Audit

- **Ausführungsdatensatz:** PROD
- **Datum/Uhrzeit (mit Zeitzone):** 14.11.2026, 17:26:46 CET (aus Supabase-Migrationsversion abgeleitet)
- **Umgebung:** Supabase PROD `qdugtpzgefpswnnqbusd` – PostgreSQL 17.6
- **Ausführungsweg:** Supabase `apply_migration`
- **Anlass/Zweck:** Chronologischer PROD-Rollout von E05; Datenbankfundament für Trainingsereignisse und append-only Ereignis-Audit.
- **Betroffene Objekte:** `public.training_behavior_events`, `public.training_behavior_event_audit`, zugehörige Indizes/Constraints, Funktion `e05_reject_event_audit_mutation()`, zwei Audit-Trigger, RLS, zwei SELECT-Policies und Tabellen-Grants.
- **Freigabe:** Ausdrückliche Nutzerfreigabe am 14.11.2026 unmittelbar vor Ausführung.
- **Ausführender:** ChatGPT über Supabase-Migrationswerkzeug.
- **Status:** Erfolgreich; read-only Verifikation bestanden.
- **Migrations-ID / Supabase-Version:** `20261114162646` – `e05_prod_paket_01_trainingsereignisse_20261114`.
- **Tatsächlich ausgeführtes SQL bzw. unveränderlicher Verweis:** `docs/prod-release/E05_PROD_PAKET_01_TRAININGSEREIGNISSE_2026-11-14.sql`; freigegebener SQL-Inhalt vor Ausführung; historischer Git-Blob-SHA des vor PROD-Ausführung übergebenen, unveränderten SQL-Inhalts `6f39812500ac8ce427d3330a8281af941b259b90`.
- **Ergebnis:** Supabase meldete `success: true`; Migration in PROD-Historie registriert. Neue Tabellen sind leer.
- **Verifikation (read-only):** Beide Tabellen und Audit-Guard vorhanden; RLS auf beiden aktiv; 2 Policies; 5 Ereignisindizes; 2 Audit-Indizes; 2 Audit-Trigger; `authenticated` SELECT ja/INSERT nein; `anon` SELECT nein; `service_role` SELECT ja; 0 Ereignis- und 0 Auditzeilen.
- **Rollback/Wiederherstellung:** Guarded Rollback unter `docs/prod-release/E05_PROD_PAKET_01_TRAININGSEREIGNISSE_2026-11-14_ROLLBACK.sql`; isolierter PostgreSQL-17.6-Test erfolgreich, einschließlich Daten- und Abhängigkeits-Gates. Kein Rollback in PROD ausgeführt. Backup-/PITR-Status konnte mit den verfügbaren Werkzeugen nicht unabhängig ausgelesen werden.
- **Gegenstück in der anderen Umgebung:** DEV-Paket 1 wurde bereits am 08.11.2026 ausgeführt; DEV wurde bei diesem PROD-Lauf nicht verändert.
- **GitHub-Dateien und Commit-SHAs:** Release-SQL `docs/prod-release/E05_PROD_PAKET_01_TRAININGSEREIGNISSE_2026-11-14.sql` – `52d4f13bb5c91d91efc30474eb9e47897331bbdc`; Rollback `..._ROLLBACK.sql` – `98b9341b6bdda96d60c6a57a547ed2e096347339`; Ausführungsdokumentation `...2026-11-14.md` – `39bcb03d3a39820692e1b660b1e7c40b8c749200`; zentrale Projektdokumentation – `b7e48ff52121007b3513dcd7c93a17fd7b722c3c`.
- **Zusätzliche Hinweise:** Keine Änderung an GitHub `main`, Frontend oder bestehenden fachlichen Datensätzen. Nachfolgende E05-Pakete bleiben einzeln freigabepflichtig.


### Ergänzender Nachweis – E05 PROD Paket 1: CI und unveränderlicher SQL-Blob

- **Isolierter PostgreSQL-Test:** GitHub Actions Run `43615149537`, erfolgreich. Getestet wurden Paket-SQL, RLS, Policies, Indizes, Audit-Trigger, Tabellen-/Funktionsrechte, Append-only-Schutz und guarded Rollback einschließlich Daten-/Abhängigkeits-Gates.
- **Exakter SQL-Inhalt, der vor der PROD-Ausführung vorlag:** Git-Blob `6f39812500ac8ce427d3330a8281af941b259b90`. Dieser historische Blob wurde erneut über die GitHub-Git-Blob-API abgerufen und geprüft. Der heute sichtbare Release-Dateikopf wurde nach Ausführung um den Erfolgsstatus ergänzt; daher ist der aktuelle Datei-Blob nicht mit dem historischen ausgeführten Blob gleichzusetzen.
- **Dokumentationsstatus:** Die Freigabe-/Ausführungsdokumentation wurde am 14.11.2026 um diesen unveränderlichen Verweis, den CI-Run und die Nachweisgrenze Backup/PITR ergänzt. Der PROD-Backup-/PITR-Status konnte nicht unabhängig verifiziert werden.

### DB-MIG-2026-013 – E05 PROD Paket 2: Trainingsereignis-Vergabe-RPC

- **Ausführungsdatensatz:** PROD
- **Datum/Uhrzeit:** 14.11.2026, 17:52:13 CET (aus Supabase-Migrationsversion abgeleitet)
- **Umgebung:** Supabase PROD `qdugtpzgefpswnnqbusd` – PostgreSQL 17.6
- **Ausführungsweg:** Supabase `apply_migration`
- **Anlass/Zweck:** Chronologischer E05-Rollout; Bereitstellung der serverseitigen RPC zur Vergabe von gelber Karte, roter Karte und positivem Stern mit atomarem Ereignis-/Audit-Insert.
- **Betroffenes Objekt:** `public.award_training_behavior_event(uuid,uuid,text,text)`.
- **Freigabe:** Ausdrückliche Nutzerfreigabe am 14.11.2026 unmittelbar vor Ausführung.
- **Unmittelbare Vorprüfung:** Paket-1-Tabellen vorhanden; Paket-2-RPC nicht vorhanden; Paket-3-Sperrentabellen nicht vorhanden; erforderliche Bestandsobjekte, Felder, `auth.uid()` und `has_selected_team_context(uuid)` vorhanden.
- **Migrations-ID / Supabase-Version:** `20261114165213` – `e05_prod_paket_02_trainingsevent_rpc_20261114`.
- **Tatsächlich ausgeführtes SQL:** `docs/prod-release/E05_PROD_PAKET_02_TRAININGSEVENT_RPC_2026-11-14.sql`; Git-Blob vor Ausführung `bea5a140587a1e9cee4f49504e7bf983283bdda9`.
- **Ergebnis:** Supabase meldete `success: true`; Migration ist in der PROD-Migrationshistorie registriert.
- **Read-only-Verifikation:** RPC genau einmal vorhanden; Owner `postgres`; SECURITY DEFINER; fester `search_path=pg_catalog, public, auth`; EXECUTE für `authenticated` ja, für `anon`, `service_role` und `PUBLIC` nein; Paket-3-Sperrenlogik nicht enthalten; 0 neue Ereignis- und 0 neue Auditdatensätze im Ausführungszeitraum.
- **Isolierter Test:** GitHub Actions Run `43616072353`, erfolgreich. PostgreSQL 17.6, exaktes SQL, RPC-Sicherheits-/ACL-Assertions, Positiv-/Negativpfade und guarded Rollback vor Paket 3 bestanden.
- **Rollback/Wiederherstellung:** `docs/prod-release/E05_PROD_PAKET_02_TRAININGSEVENT_RPC_2026-11-14_ROLLBACK.sql`; isoliert erfolgreich getestet, kein Rollback in PROD ausgeführt. Nach Paket 3 darf Paket 2 nicht isoliert zurückgebaut werden. Backup-/PITR-Status nicht unabhängig verifiziert.
- **GitHub-Dateien / Commits:** PROD-SQL Commit `5f5135a2eda714710be86a4cf84e2708c792f3e8`; Rollback Commit `8fb7c24d2a35f891135f537bfb7d684185347282`; Test-Fixture `7a32c1ce67dbef2613340df1949585511cec92ad`; Assertions letzte Fassung `36847bc6f8777728c4b8406cb7243b5c6b65fe2e`; Workflow `55ce57043b5cde66a186845ad0ea00f4b2143015`; Ausführungsdokumentation `f2e0f9e5613bfb0db825a9bc25ea8a68086daa8a`.
- **Änderungsgrenzen:** DEV und GitHub `main` unverändert. Keine bestehenden Tabellen, Rollen oder Policies geändert. Paket 3 bleibt separat freigabepflichtig.

- **Zusätzliche Ausführungssicherung:** Ein nachfolgender identischer Ausführungsaufruf wurde durch das SQL-Vorbedingungs-Gate vor DDL abgebrochen, da die Paket-2-RPC bereits existierte. Keine zweite Funktionsänderung; in der PROD-Migrationshistorie steht genau ein Paket-2-Eintrag.


### DB-MIG-2026-014 – E05 PROD Paket 3: Sperrenfundament und automatische Sperrenauslösung (Freigabekandidat)

- **Status:** Technische Abschlussprüfung bestanden; zur ausdrücklichen PROD-Freigabe vorgelegt. **Noch nicht in PROD ausgeführt.**
- **Zielumgebung:** Supabase PROD `qdugtpzgefpswnnqbusd`, PostgreSQL 17.6.
- **Abhängigkeiten:** DB-MIG-2026-012 (Paket 1) und DB-MIG-2026-013 (Paket 2) sind in PROD vorhanden.
- **DEV-Quelle:** `docs/E05_PAKET_03_SUSPENSION_TRIGGER_2026-11-08.sql`, Blob-SHA `74c77a6c3b1f346e404d88254533bf908a469662`; zugehöriges DEV-Ausführungsprotokoll `docs/E05_PAKET_03_FREIGABE_UND_AUSFUEHRUNG_2026-11-08.md`.
- **PROD-Migration:** `supabase/migrations/20261114180000_e05_prod_paket_03_suspension_foundation.sql`, Blob-SHA `7f519980342bcde70379d884144a231a864a9de2`.
- **Rollback:** `supabase/rollback/20261114180000_e05_prod_paket_03_suspension_foundation_rollback.sql`, Blob-SHA `2bef2818bce64fac90ca17c1d27794baeac69255`.
- **CI-Nachweis:** GitHub Actions Run `43620391604`, erfolgreich auf PostgreSQL 17.6. Migration, Rollback, Assertions und Fixture stimmen bytegenau mit den im erfolgreichen CI-Commit `4b36272b781c3afa648abdd3dce7327728ebbdfb` getesteten Dateien überein.
- **Abschlussreview:** PROD-Migrationsfunktion ist identisch mit dem DEV-Paket-3-Funktionsblock; Rollback stellt die Paket-2-PROD-RPC exakt wieder her; keine `CASCADE`-Operation. Aktuelle PROD-Vorbedingungen und benötigte Bestandsfelder read-only bestätigt. Paket-1-Event- und Audit-Tabellen enthalten derzeit 0 Zeilen.
- **Fachlicher Umfang:** rote Karte erzeugt sofort eine rote Sperre; fünfte aktive gelbe Karte erzeugt eine gelbe Sperre. Die spätere Trainingsdatum-Chronologie und Spieltagszuordnung/Ausnahmen sind nicht Teil dieses Pakets, sondern folgen in späteren Paketen.
- **Rollback-Grenze:** Bei vorhandenen Ereignis-/Auditdaten oder installierten Folgepaketen bricht das Rollback ab. Es entfernt nicht selbst einen Eintrag aus Supabase-Migrationshistorie; eine eventuelle Ledger-Abstimmung ist separat über den vorgesehenen Supabase-Migrationsprozess vorzunehmen. Backup-/PITR-Status konnte nicht unabhängig ausgelesen werden und ist vor Ausführung zu prüfen.
- **Freigabe:** Die Freigabe zur Vorbereitung ist erteilt; eine ausdrückliche Freigabe zur PROD-Ausführung steht noch aus.
- **Ausführung:** Nicht ausgeführt. Kein Supabase-DEV-/PROD-Schreibzugriff, keine Änderung an GitHub `main`. Vor tatsächlicher Ausführung erneuter Preflight, Hash-Abgleich und Backup-/PITR-Kontrolle.
- **Vollständiges Freigabedossier:** `docs/prod-release/E05_PROD_PAKET_03_SPERRFUNDAMENT_2026-11-14.md`.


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


### DB-MIG-2026-014 – E05 PROD Paket 3: Sperrenfundament

- **Ausgeführt:** 14.11.2026 in Supabase PROD.
- **Supabase-Migration:** Version `20261114174854`, Name `e05_prod_paket_03_suspension_foundation_20261114`.
- **SQL-Datei:** `supabase/migrations/20261114180000_e05_prod_paket_03_suspension_foundation.sql`, Blob-SHA `7f519980342bcde70379d884144a231a864a9de2`.
- **Ergebnis:** erfolgreich; Sperren- und Audit-Tabellen vorhanden, RLS aktiv, je eine Policy, 4/2 Indizes, Audit-Guard und zwei Audit-Trigger vorhanden.
- **Rechte:** authenticated SELECT auf Sperren, kein direkter INSERT; anon kein SELECT; Paket-2-RPC EXECUTE nur für authenticated, nicht anon/service_role.
- **Datenbestand nach Ausführung:** 0 Sperren, 0 Sperren-Audit-Einträge.
- **Backup/PITR:** unter Supabase Free nicht unabhängig bestätigt; als dokumentierte Plan-Einschränkung behandelt, kein Release-Blocker.
- **Rollback:** nicht ausgeführt.
- **Vollständige Ausführungsdokumentation:** `docs/prod-release/E05_PROD_PAKET_03_SPERRFUNDAMENT_2026-11-14.md`.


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


### DB-MIG-2026-016 – E05 PROD Paket 5: Spieltagsausnahmen bei Sperren

- **Ausgeführt:** 14.11.2026 in Supabase PROD nach ausdrücklicher Nutzerfreigabe.
- **Supabase-Migration:** Version `20261114202342`, Name `e05_prod_paket_05_matchday_suspension_exception_20261114`.
- **SQL-Datei:** `supabase/migrations/20261114193000_e05_prod_paket_05_matchday_suspension_exception.sql`; Git-Blob-SHA `5bf9e040b5fb5ba3faf2f1acec9400b3efeb7df3`.
- **CI:** [Run 43635963976](https://github.com/bautnhaus/jugendmannschaft/actions/runs/43635963976), PostgreSQL 17.6; Migration, Struktur-/ACL-/Audit-Assertions und guarded Rollback erfolgreich.
- **PROD-Nachkontrolle:** Ausnahmetabelle, RLS, eine SELECT-Policy, drei Indizes, Audit-Spalten/Constraints/Policy, SECURITY DEFINER-RPC mit festem search_path und EXECUTE-ACL wie vorgesehen.
- **Audit-Trigger:** beide bestehenden append-only Trigger erhalten.
- **Datenbestand:** 0 Ausnahmen, 0 Sperren, 0 Audit-Einträge; keine bestehenden fachlichen Daten verändert.
- **Ausführungsdokumentation:** `docs/prod-release/E05_PROD_PAKET_05_SPIELTAGSAUSNAHMEN_2026-11-14.md`.
- **Ergebnis:** erfolgreich ausgeführt und read-only nachkontrolliert. Funktionaler End-to-End-Praxistest mit echten Sperren/Spieltagdaten steht noch aus.

### DB-MIG-2026-017 – E05 PROD Paket 6: Atomarer Widerruf einer Spieltagsausnahme

- **Status:** Freigabekandidat vorbereitet; nicht ausgeführt.
- **DEV-Quelle:** `docs/E05_SQL_ENTWURF_WIDERRUF_AUSNAHME_MIT_NOMINIERUNGSENTFERNUNG_2026-11-12.sql`; DEV-Ausführung 13.11.2026; SHA `5b5ac4fd8c14be5bc00ff8d4774ad1d1ac9800b0`.
- **PROD-Abweichung:** Nach Paket 5 existiert in PROD weder die Widerrufs-RPC noch der Nominierungsschutz-Trigger. Paket 6 legt daher die synchronisierte Triggerfunktion und den Trigger zusätzlich an.
- **Migration:** `supabase/migrations/20261114210000_e05_prod_paket_06_atomic_exception_revocation.sql`.
- **Rollback:** `supabase/rollback/20261114210000_e05_prod_paket_06_atomic_exception_revocation_rollback.sql`; guarded, entfernt ausschließlich Paket-6-Objekte und bricht ab, sobald Widerrufs-/Nominierungsentfernungs-Auditdaten existieren.
- **CI:** [Run 43638965684](https://github.com/bautnhaus/jugendmannschaft/actions/runs/43638965684), PostgreSQL 17.6; Migration, RPC-/Trigger-/ACL-Assertions und Rollback erfolgreich.
- **Freigabedossier:** `docs/prod-release/E05_PROD_PAKET_06_ATOMARER_AUSNAHMEWIDERRUF_2026-11-14.md`.
- **Testgrenze:** Kein authentifizierter End-to-End-Widerruf und kein echter Paralleltransaktionstest im CI; fachliche DEV-Praxistests bleiben vor Frontend-Rollout erforderlich.
- **Freigabe:** Separate ausdrückliche Freigabe zur PROD-Ausführung erforderlich.

### DB-MIG-2026-017 – E05 PROD Paket 6: Atomarer Widerruf einer Spieltagsausnahme

- **Status:** in PROD ausgeführt und strukturell nachkontrolliert am 14.11.2026 nach ausdrücklicher Freigabe.
- **PROD-Migrationseintrag:** `20261114211343 e05_prod_paket_06_atomic_exception_revocation_20261114`.
- **Projekt:** `qdugtpzgefpswnnqbusd`, PostgreSQL 17.6.1.166.
- **DEV-Quelle:** `docs/E05_SQL_ENTWURF_WIDERRUF_AUSNAHME_MIT_NOMINIERUNGSENTFERNUNG_2026-11-12.sql`; DEV-Ausführung 13.11.2026.
- **PROD-Migration:** `supabase/migrations/20261114210000_e05_prod_paket_06_atomic_exception_revocation.sql`; Blob-SHA vor Ausführung `1f7eac877c6edbc5873617e4118c4721cb1f2bc6`.
- **Nachkontrolle:** Widerrufs-RPC SECURITY DEFINER mit festem search_path; EXECUTE nur authenticated. Triggerfunktion SECURITY INVOKER mit festem search_path. Sperr-Nominierungsschutz-Trigger vorhanden; bestehende Aktivspieler-Trigger erhalten.
- **Produktivdaten:** 0 Ausnahmen, 0 Sperren, 0 Audit-/Widerrufs-Auditzeilen; keine Testdaten erzeugt.
- **Rollback:** nicht ausgeführt.
- **Offen:** authentifizierte End-to-End- und Konkurrenztests nicht in PROD ausgeführt; vor Frontend-Rollout in DEV/isolierter Umgebung erforderlich.
- **Frontend/main:** keine Änderungen; Index-Deploy weiterhin zurückgestellt.
- **Freigabedossier:** `docs/prod-release/E05_PROD_PAKET_06_ATOMARER_AUSNAHMEWIDERRUF_2026-11-14.md`.

### DB-MIG-2026-018 – E05 PROD Paket 7: Kontrollierter Saisonabschluss

- **Status:** Freigabekandidat vorbereitet; nicht ausgeführt.
- **DEV-Ausführungen:** `20261108180535 e05_package_07_controlled_season_closure` und `20261108180944 e05_package_07_fix_season_audit_context_rls`; beide in DEV erfolgreich, siehe `docs/E05_PAKET_07_ABNAHME_UND_AUSFUEHRUNG_2026-11-08.md`.
- **PROD-Bestand:** Audit-Tabelle und Paket-7-RPC/Triggerfunktion fehlen; erforderliche Basistabellen und Teamkontext-Helper sind vorhanden.
- **PROD-Migration:** `supabase/migrations/20261114220000_e05_prod_paket_07_controlled_season_closure.sql`.
- **Rollback:** `supabase/rollback/20261114220000_e05_prod_paket_07_controlled_season_closure_rollback.sql`; guarded, nur bei leerem Saisonabschluss-Audit. Stellt keine bereits geschlossene Saison oder abgelaufene Sperren wieder her.
- **CI:** [Run 43642743485](https://github.com/bautnhaus/jugendmannschaft/actions/runs/43642743485), PostgreSQL 17.6; Migration, Struktur/ACL/RLS, Positiv-/Negativtests und Rollback erfolgreich.
- **Freigabedossier:** `docs/prod-release/E05_PROD_PAKET_07_KONTROLLIERTER_SAISONABSCHLUSS_2026-11-14.md`.
- **Freigabe:** Separate ausdrückliche Freigabe zur PROD-Ausführung erforderlich.

### DB-MIG-2026-018 – E05 PROD Paket 7: Kontrollierter Saisonabschluss

- **Status:** Freigabekandidat vollständig vorbereitet; noch nicht ausgeführt.
- **DEV-Quelle:** `docs/E05_PAKET_07_SAISONABSCHLUSS_2026-11-08.sql` (SHA `2626c07c212a84481fe532f4b83083bc2aac90f5`) und `docs/E05_PAKET_07_FIX_AUDIT_RLS_SUPERADMIN_2026-11-08.sql` (SHA `0b94492f3c30133107f2b328ef8328e0317f51f0`).
- **PROD-Migration:** `supabase/migrations/20261114220000_e05_prod_paket_07_controlled_season_closure.sql`.
- **Rollback:** `supabase/rollback/20261114220000_e05_prod_paket_07_controlled_season_closure_rollback.sql`; guarded, bricht ab sobald ein Saisonabschluss-Audit existiert.
- **CI:** PostgreSQL 17.6, [Run 43642771857](https://github.com/bautnhaus/jugendmannschaft/actions/runs/43642771857), vollständig erfolgreich inkl. Funktions-/Negativtests und Rollback.
- **PROD-Baseline:** Pakete 1–6 registriert; Basistabellen und Kontextfunktionen vorhanden; Paket-7-Objekte fehlen erwartungsgemäß. Read-only Bestand: 1 aktive Saison, 0 offene Sperren.
- **PROD-Freigabe:** separate ausdrückliche Freigabe erforderlich.
- **GitHub main/Frontend:** unverändert.
- **Dossier:** `docs/prod-release/E05_PROD_PAKET_07_KONTROLLIERTER_SAISONABSCHLUSS_2026-11-14.md`.

### DB-MIG-2026-018 – E05 PROD Paket 7: Kontrollierter Saisonabschluss – PROD-Ausführung

- **Ausführungsdatensatz:** PROD
- **Datum/Uhrzeit (mit Zeitzone):** 14.11.2026, 22:37:45 CET (21:37:45 UTC; Supabase-Ledger-Version `20261114213745`).
- **Umgebung:** Supabase PROD, Projekt `qdugtpzgefpswnnqbusd` (PostgreSQL 17.6.1.166, eu-west-1).
- **Ausführungsweg:** Supabase MCP `apply_migration`; Migration atomar ausgeführt.
- **Anlass/Zweck:** Bereitstellung des kontrollierten Saisonabschlusses gemäß ausdrücklicher Freigabe des Projektverantwortlichen vom 14.11.2026.
- **Betroffene Objekte:** `public.team_season_closure_audit`; `public.close_team_season(uuid,text)`; `public.e05_reject_season_closure_audit_mutation()`; SELECT-RLS-Policy `team_season_closure_audit_select_team`; Append-only-Trigger `team_season_closure_audit_no_mutation`.
- **Freigabe:** Ausdrücklich erteilt: „Freigabe erteilt für E05 PROD Paket 7. Bitte Migration ausführen, nachkontrollieren und lückenlos dokumentieren.“
- **Ausführender:** ChatGPT über die verbundene Supabase-Projektintegration im Auftrag des Projektverantwortlichen.
- **Status:** Erfolgreich; anschließende read-only Verifikation bestanden.
- **Tatsächlich ausgeführtes SQL bzw. unveränderlicher Verweis:** `supabase/migrations/20261114220000_e05_prod_paket_07_controlled_season_closure.sql`; Git-Blob-SHA `1493cff2a67e2478af7aad6d7c419c353a9dd9ad`. Der ausgeführte SQL-Text entspricht der auf `develop` geprüften Fassung.
- **Supabase-Migrationshistorie:** Eintrag `20261114213745 e05_prod_paket_07_controlled_season_closure` vorhanden; Pakete 1–7 sind damit in PROD registriert.
- **Ergebnis:** `apply_migration` meldete `success: true`. Kein Fehler und kein Teilstatus.
- **Read-only-Verifikation:** Audit-Tabelle vorhanden; alle 8 Spalten vorhanden; RLS aktiviert; eine SELECT-Policy für `authenticated` mit `is_team_member(team_id) OR has_selected_team_context(team_id)`; `authenticated` besitzt ausschließlich SELECT, `anon` besitzt keine Tabellenrechte; PK/FKs/UNIQUE/Checks vorhanden; PK- und UNIQUE-Index auf `season_id`; Append-only-Trigger für UPDATE/DELETE/TRUNCATE vorhanden; Triggerfunktion SECURITY DEFINER mit festem search_path und ohne EXECUTE-Rechte für API-Rollen; Saisonabschluss-RPC SECURITY DEFINER mit festem search_path, EXECUTE für `authenticated` ja und für `anon`, `service_role`, PUBLIC nein.
- **Datenbestand:** 1 Saison insgesamt, 1 aktiv, 0 inaktiv; 0 offene Sperren; 0 Sperren-Auditzeilen; 0 Saisonabschluss-Auditzeilen. Die aktive Saison `2026/2027` blieb aktiv. Die RPC `close_team_season` wurde nicht aufgerufen.
- **Advisor:** Health ohne Findings. Security Advisor zeigt 50 authentifizierbare SECURITY DEFINER-Funktionen (vorher 49; die neue autorisierte Saisonabschluss-RPC ist der zusätzliche Eintrag), eine bereits vorhandene mutable-search_path-Warnung sowie deaktivierten Leaked-Password-Schutz. Keine bestehenden Funktionen/Policies geändert.
- **Rollback/Wiederherstellung:** Guarded Rollback `supabase/rollback/20261114220000_e05_prod_paket_07_controlled_season_closure_rollback.sql`, Blob-SHA `340c69fafc800a80033b57b4967ba698618be23e`, nicht ausgeführt. Bricht ab, sobald Saisonabschluss-Auditdaten existieren; stellt weder Saisonstatus noch Sperrenzustände wieder her.
- **Gegenstück in der anderen Umgebung:** DEV-Paket 7 bleibt mit den Migrationen `20261108180535` und `20261108180944` erfolgreich vorhanden; keine DEV-Änderung in diesem Schritt.
- **CI-Nachweis:** [Run 43642771857](https://github.com/bautnhaus/jugendmannschaft/actions/runs/43642771857), Commit `cc545e9a1a055a29e02600e671c94161403c64a9`, PostgreSQL 17.6, `success` einschließlich Migration, Struktur-/ACL-/RLS-Assertions, Positiv-/Negativtests und guarded Rollback.
- **Abweichung im vorbereitenden Dossier:** Ein älterer Snapshot notierte 2 aktive Saisons. Die unmittelbar vor Ausführung live abgefragte PROD-Basis ergab 1 Saison (`2026/2027`), davon 1 aktiv. Maßgeblich ist der aktuelle Live-Befund; keine Saison wurde verändert.
- **Änderungsgrenzen:** Keine fachlichen Daten angelegt oder verändert; keine Saison geschlossen; keine Sperre abgelöst; kein Frontend-Index, GitHub `main` oder DEV-Projekt verändert.


### DB-MIG-2026-019 – E05 PROD Paket 8: Vorzeitiger Sperrausgleich – PROD-Ausführung

- **Ausführungsdatensatz:** PROD
- **Datum/Uhrzeit (mit Zeitzone):** 14.11.2026, 23:28:33 CET (22:28:33 UTC; Supabase-Ledger-Version `20261114222833`).
- **Umgebung:** Supabase PROD, Projekt `qdugtpzgefpswnnqbusd` (Jugendmannschaft, eu-west-1, PostgreSQL 17.6.1.166).
- **Ausführungsweg:** Supabase MCP `apply_migration`; Migration atomar ausgeführt.
- **Anlass/Zweck:** Bereitstellung des vorzeitigen Sperrausgleichs nach ausdrücklicher Benutzerfreigabe. Die zuvor als zusätzliche Vorsichtsmaßnahme vorgeschlagene Backup-/PITR-Bedingung wurde nach Klärung mit dem Projektverantwortlichen nicht als Release-Gate angewendet; der etablierte PROD-Release-Prozess wurde fortgeführt. Das verbleibende Wiederherstellungsrisiko des Free-Plans ist bekannt.
- **Freigabe:** Bereits ausdrücklich erteilt und im aktuellen Gespräch bestätigt: „Freigabe erteilt“.
- **Migration:** `supabase/migrations/20261114230000_e05_prod_paket_08_early_suspension_reset.sql`; Git-Blob-SHA `0a302bf476aea108e44e9c7287f9a45944f296cc`. Der auf `develop` dokumentierte und CI-geprüfte SQL-Stand wurde unverändert ausgeführt.
- **Ergebnis:** `apply_migration` meldete `success: true`; Migration vollständig und atomar angewendet. Supabase-Migrationshistorie enthält `20261114222833 e05_prod_paket_08_early_suspension_reset`.
- **Read-only Nachkontrolle:** Tabellen `matchday_early_suspension_resets` und `matchday_early_suspension_reset_audit` vorhanden; RLS auf beiden aktiviert; erwartete SELECT-Policies vorhanden; Indizes, PK/FK-/CHECK-Constraints vorhanden; alle drei Trigger vorhanden; alle internen Paket-8-Helfer vorhanden.
- **Berechtigungen:** `authenticated` besitzt auf beiden Tabellen SELECT, aber keine INSERT-/UPDATE-/DELETE-Rechte; `anon` besitzt keine Tabellenrechte. `service_role` behält die Supabase-typischen privilegierten Tabellenrechte. Öffentliche Vormerkungs- und Storno-RPCs sind für `authenticated` ausführbar, nicht für `anon` oder `service_role`; interne Übergangs-/Trigger-/Audit-Helfer sind für API-Rollen nicht ausführbar.
- **Award-RPC-Integration:** `award_training_behavior_event(uuid,uuid,text,text)` enthält die Paket-8-Erweiterung. Owner `postgres`, SECURITY DEFINER, search_path `pg_catalog, public, auth`; EXECUTE für `authenticated` ja, für `anon` und `service_role` nein.
- **Datenbestand nach Migration:** 0 Reset-Datensätze, 0 Audit-Datensätze; 1 aktive Saison; 0 offene Sperren. Die Migration hat keine fachlichen Reset-/Audit-Datensätze angelegt, keine Saison geändert und keine Sperre abgelöst.
- **Advisor:** Health Advisor ohne Findings. Security Advisor: 52 SECURITY DEFINER-Warnungen (vorher 50; zwei neue, beabsichtigte und rollenbeschränkte Paket-8-RPCs), eine bestehende mutable-search_path-Warnung für `public.set_updated_at` und deaktivierter Leaked-Password-Schutz. Keine globale Advisor-Korrektur Bestandteil dieses Pakets.
- **Rollback:** Guarded Rollback `supabase/rollback/20261114230000_e05_prod_paket_08_early_suspension_reset_rollback.sql`, Blob-SHA `7c8f358ded8e1f077addfa1d96b6bee3f7f98337`, nicht ausgeführt. Er bleibt vor einer Feature-Nutzung nur bei leerem Reset-/Auditbestand und ohne spätere Abhängigkeiten möglich; nach Feature-Nutzung absichtlich gesperrt.
- **CI:** PostgreSQL 17.6, [GitHub Actions Run 43645581297](https://github.com/bautnhaus/jugendmannschaft/actions/runs/43645581297), Commit `8b45a76aa23f77f452ec38c70ea1219d0468209a`, success.
- **Änderungsgrenzen:** Keine DEV-Änderung; kein GitHub-`main)-Merge; kein Frontend-Index-Deploy; keine fachliche Nutzung des neuen Features im Rahmen der Migration.
- **Dossier:** `docs/prod-release/E05_PROD_PAKET_08_VORZEITIGER_SPERRAUSGLEICH_2026-11-14.md`.


### DB-MIG-2026-020 – E05 PROD Paket 9: Manuelle Sperren- und Kartenkorrektur

- **Ausführungsdatensatz:** PROD
- **Datum:** 15.11.2026
- **Uhrzeit / Zeitzone:** Der Supabase-Migrationsdatensatz weist die Version 20261115051236 aus. Ein separater, verlässlicher Ausführungszeitstempel mit Zeitzone wurde vom Ausführungswerkzeug nicht zurückgegeben; die Versionszeit wird daher nicht als bestätigte lokale Uhrzeit interpretiert.
- **Umgebung:** Supabase PROD – Projekt qdugtpzgefpswnnqbusd, PostgreSQL 17.6.1.166, eu-west-1.
- **Ausführungsweg:** Supabase apply_migration über die verbundene Supabase-Integration; vollständiger SQL-Text aus der versionierten GitHub-Migration.
- **Anlass/Zweck:** Paket 9 von E05 – kontrollierte manuelle Umordnung offener Sperren und Korrektur (Stornierung/Wiederherstellung) fehlerhafter gelber/roter Kartenereignisse.
- **Betroffene Objekte:** training_behavior_event_audit.changed_by_snapshot; training_suspension_audit.changed_by_snapshot (bereits vorhanden, additiv abgesichert); training_suspensions.manual_target_locked; interne Funktionen e05_assert_suspension_correction_permission und e05_reconcile_suspensions_after_event_correction; Erweiterung e05_assign_player_suspensions; öffentliche RPCs correct_suspension und correct_training_behavior_event.
- **Freigabe:** Ausdrückliche PROD-Freigabe des Projektverantwortlichen am 15.11.2026 im Chat.
- **Ausführender:** ChatGPT über die verbundene Supabase-Integration auf ausdrückliche Freigabe.
- **Status:** Erfolgreich; Post-Deployment-Verifikation erfolgreich.
- **Tatsächlich ausgeführtes SQL bzw. unveränderlicher Verweis:** supabase/migrations/20261114235000_e05_prod_paket_09_manual_suspension_card_correction.sql, Branch develop, Blob SHA 4385af6b7789bdcf7fb29167d0339add327ea640; Datei ist im develop-Commit 4ab114a5a98b629109099cbd63290ef8ba248fff enthalten.
- **Supabase-Migrationshistorie:** Version 20261115051236, Name e05_prod_paket_09_manual_suspension_card_correction.
- **Ergebnis / Fehlermeldung:** apply_migration meldete success=true. Keine Fehlermeldung.
- **Verifikation (read-only Abfrage und Ergebnis):**
  - Beide öffentlichen Korrektur-RPCs vorhanden, SECURITY DEFINER, search_path pg_catalog/public/auth.
  - EXECUTE für authenticated: ja; anon, service_role und PUBLIC: nein.
  - Interne Berechtigungs- und Reconciliation-Helfer sowie der interne Allocator nicht direkt für authenticated/anon/service_role ausführbar.
  - manual_target_locked: boolean NOT NULL DEFAULT false.
  - changed_by_snapshot auf beiden Audit-Tabellen vorhanden.
  - RLS auf allen vier Event-/Sperren-Tabellen weiterhin aktiviert.
  - Alle vier bestehenden Append-only-Audit-Trigger unverändert vorhanden.
  - authenticated besitzt weiterhin 0 direkte INSERT/UPDATE/DELETE/TRUNCATE-Rechte auf den vier Event-/Sperren-Tabellen.
  - Allocator enthält manuelle Ziel-Sperre und behält den bestehenden Spielartenfilter; Paket-10-Trainingstaglogik ist nicht enthalten.
  - Korrigierter PERFORM-Spielerzeilenlock vorhanden.
  - Datenbestand nach Migration: 0 Trainingsereignisse, 0 Event-Auditzeilen, 0 Sperren, 0 Sperren-Auditzeilen, 0 offene Sperren, 0 manuelle Zielzuordnungen. Keine vorhandenen fachlichen Datensätze verändert.
- **Rollback/Wiederherstellung:** Kein automatischer DROP-Rollback. Bei Problemen gezielter Forward-Fix; Rückbau nur nach gesonderter datenbewusster Prüfung und Freigabe.
- **Gegenstück in der anderen Umgebung:** DEV-Paket-9-Migrationen 20261108212745, 20261108213035 und 20261108213211 waren bereits erfolgreich vorhanden; keine neue DEV-Ausführung im Rahmen dieses PROD-Releases.
- **GitHub-Datei und Commit-SHA:** supabase/migrations/20261114235000_e05_prod_paket_09_manual_suspension_card_correction.sql; Blob SHA 4385af6b7789bdcf7fb29167d0339add327ea640; develop Commit 4ab114a5a98b629109099cbd63290ef8ba248fff.
- **Zusätzliche Hinweise / Nachweisgrenzen:** Isolierte PostgreSQL-CI erfolgreich (GitHub Actions Run 43648820383). CI ersetzt keine authentifizierten Supabase-End-to-End-Verhaltenstests; DEV-Funktionstests bleiben fachliche Testgrundlage. Der Datenbestand war zum Ausführungszeitpunkt leer, daher konnten keine realen Spieler-/Sperrenkorrekturen in PROD ausgelöst werden.


### DB-MIG-2026-021 – E05 PROD Paket 10: Trainingsdatumsbasierte Kartenchronologie und alle geplanten Sperrziele – PROD-Ausführung

- **Ausführungsdatensatz:** PROD
- **Datum/Uhrzeit (mit Zeitzone):** 15.11.2026, 08:41:17 CET (07:41:17 UTC; Supabase-Ledger-Version `20261115074117`).
- **Umgebung:** Supabase PROD, Projekt `qdugtpzgefpswnnqbusd`.
- **Ausführungsweg:** Supabase `apply_migration` über die verbundene Supabase-Integration; atomare Migration.
- **Anlass/Zweck:** Umsetzung von E05 Paket 10: Trainingsdatumsbasierte Gelbkartenchronologie und Sperrzuordnung auf jeden geplanten Spieltag, unabhängig von `game_type`.
- **Freigabe:** Ausdrücklich erteilt durch den Projektverantwortlichen am 15.11.2026: „Freigabe für Umsetzung erteilt. Bitte Dokumentation aktualisieren.“
- **Ausführender:** ChatGPT über die verbundene Supabase-Projektintegration im Auftrag des Projektverantwortlichen.
- **Status:** Erfolgreich; unmittelbare read-only Postflight-Verifikation erfolgreich.
- **Tatsächlich ausgeführtes SQL / unveränderlicher Verweis:** `supabase/migrations/20261115090000_e05_prod_paket_10_training_date_suspension_chronology.sql`; Branch `develop`; Blob-SHA `bc61c1a380001e2952babd99117b17114a6d5459`. Der vollständige versionierte SQL-Text wurde unverändert an `apply_migration` übergeben.
- **Supabase-Migrationshistorie:** Version `20261115074117`, Name `e05_prod_paket_10_training_date_suspension_chronology`; Paket 10 ist in PROD registriert.
- **Betroffene Objekte:** Ausschließlich die fünf vorhandenen Funktionsdefinitionen `award_training_behavior_event(uuid,uuid,text,text)`, `e05_assign_player_suspensions(uuid,uuid,uuid)`, `e05_reconcile_suspensions_after_event_correction(uuid,uuid,text)`, `correct_suspension(uuid,uuid,text)` und `serve_matchday_suspensions(uuid)`. Keine Tabellen, Spalten, fachlichen Daten, Trigger, Policies, RLS-Einstellungen oder Grants wurden als Paketumfang geändert.
- **Read-only Verifikation der Funktionen:** Alle fünf Funktionsdefinitionen zeigen die erwartete Paket-10-Logik. Definitionlängen: 6.436 / 6.797 / 16.506 / 6.042 / 3.903 Zeichen; identisch mit den zuvor geprüften DEV-Definitionen.
- **Sicherheit und Berechtigungen:** Alle fünf Funktionen bleiben `SECURITY DEFINER`, Owner `postgres`, fester `search_path = pg_catalog, public, auth`. `authenticated` besitzt EXECUTE nur auf den drei vorgesehenen öffentlichen RPCs; `anon` besitzt dort keine EXECUTE-Rechte. Interne Allocator-/Reconciliation-Helfer bleiben für API-Rollen nicht ausführbar.
- **RLS:** RLS ist weiterhin auf allen vier Event-/Sperren-Tabellen aktiviert.
- **Datenbestand nach Migration:** 0 Trainingsereignisse, 0 Sperren, 0 offene Sperren. Keine fachlichen Datensätze durch Paket 10 angelegt oder verändert.
- **Ergebnis / Fehlermeldung:** Supabase `apply_migration` meldete `success: true`. Kein Fehler und kein Teilstatus.
- **Rollback/Wiederherstellung:** `supabase/rollback/20261115090000_e05_prod_paket_10_training_date_suspension_chronology_rollback.sql`, Blob-SHA `c61f2a46b8e148638ba71dca8b1fade25594472a`. Nicht ausgeführt; nur nach gesonderter ausdrücklicher Freigabe und erneuter Prüfung späterer Funktionsänderungen.
- **Gegenstück in der anderen Umgebung:** DEV-Funktionsstand DB-MIG-2026-008 plus DB-MIG-2026-010 war bereits vorhanden und wurde in diesem PROD-Schritt nicht verändert.
- **Änderungsgrenzen:** Kein Frontend-Index, GitHub `main`, PROD-Frontend-Deployment oder DEV-Projekt verändert. Frontend-Filterung der manuellen Sperrenauswahlliste und DB-MIG-2026-011 bleiben separate Arbeitspakete.
- **Dossier:** `docs/prod-release/E05_PROD_PAKET_10_TRAININGSDATUM_CHRONOLOGIE_2026-11-15.md`.


### DB-MIG-2026-022 – E05 PROD Paket 11: Sperrprüfung bei Kaderempfehlung und Nominierung – PROD-Ausführung

- **Ausführungsdatensatz:** PROD
- **Datum:** 15.11.2026
- **Zeit / Zeitzone:** Supabase-Ledger-Version `20261115082224`. Das Ausführungswerkzeug lieferte keinen separaten lokalen Zeitstempel; die Ledger-Version wird nicht als bestätigte lokale Uhrzeit interpretiert.
- **Umgebung:** Supabase PROD, Projekt `qdugtpzgefpswnnqbusd`, PostgreSQL 17.
- **Ausführungsweg:** Supabase `apply_migration` über die verbundene Supabase-Integration; vollständiger SQL-Text aus dem versionierten `develop`-Branch.
- **Freigabe:** Ausdrücklich erteilt am 15.11.2026 im aktuellen Chat: „Freigabe erteilt und Dokumentation ergänzen“.
- **Ausführender:** ChatGPT über die verbundene Supabase-Integration im Auftrag des Projektverantwortlichen.
- **Status:** Erfolgreich; unmittelbare read-only Post-Deployment-Verifikation erfolgreich.
- **Tatsächlich ausgeführtes SQL / unveränderlicher Verweis:** `supabase/migrations/20261115100000_e05_prod_paket_11_suspension_aware_recommendation_nomination.sql`; Branch `develop`; Blob-SHA `f5d9cba62275a090d5138b12505c6bec62f638cc`. Der vollständige, unveränderte Dateiinhalt wurde an `apply_migration` übergeben.
- **Supabase-Migrationshistorie:** Version `20261115082224`, Name `e05_prod_paket_11_suspension_aware_recommendation_nomination`. Der Eintrag ist in der aktuellen PROD-Migrationsliste vorhanden.
- **Betroffene Objekte:** `public.save_matchday_recommendation(uuid,uuid[])` wurde durch die aktuelle live aus DEV ausgelesene Definition ersetzt. Auf `public.prevent_suspended_matchday_nomination()` wurden die direkten EXECUTE-Rechte für PUBLIC, anon und authenticated entzogen; service_role behält EXECUTE. Keine Tabellen, Spalten, fachlichen Datensätze, Trigger, Policies oder RLS-Einstellungen wurden durch Paket 11 verändert.
- **Fachliches Ergebnis:** Eine offene Sperre für genau den Zielspieltag blockiert jetzt auch das Speichern einer Kaderempfehlung. Eine aktive, nicht widerrufene Ausnahme für denselben Spieler und Spieltag erlaubt die Empfehlung. Die direkte Nominierung wird weiterhin durch den vorhandenen Trigger geprüft. Sperren für andere Spieltage blockieren nicht.
- **Read-only Funktionsverifikation:** `save_matchday_recommendation` in PROD: MD5 `4c038919d1c6470633b1229aa2adff06`, Länge 3.586 Zeichen – identisch zur aktuellen DEV-Definition. Die vorhandene Triggerfunktion bleibt SECURITY INVOKER mit festem search_path; EXECUTE: authenticated nein, anon nein, service_role ja, PUBLIC nein. `revoke_suspension_exception` blieb unverändert.
- **Triggerverifikation:** Alle vier bestehenden Trigger auf `matchday_players` sind vorhanden. Insbesondere `matchday_players_prevent_suspended_nomination` ist weiterhin mit `prevent_suspended_matchday_nomination()` verbunden. Kein Trigger wurde neu angelegt oder entfernt.
- **RLS:** RLS weiterhin aktiviert auf `training_suspensions`, `training_suspension_exceptions`, `matchday_players`, `matchday_recommendation_runs` und `matchday_recommendation_players`.
- **Ergebnis / Fehlermeldung:** Supabase `apply_migration` meldete `success: true`. Keine Fehlermeldung.
- **CI:** Isolierte PostgreSQL-17.6-CI erfolgreich: [GitHub Actions Run 43692553123](https://github.com/bautnhaus/jugendmannschaft/actions/runs/43692553123). Migration, Sperr-/Ausnahme-Verhalten, ACLs, Triggererhalt und guarded Rollback wurden erfolgreich geprüft. Die CI ersetzt keinen authentifizierten Supabase-End-to-End-Test.
- **Advisor-Nachkontrolle:** Security Advisor meldet weiterhin projektweite Hinweise, darunter SECURITY-DEFINER-Funktionen und multiple permissive RLS-Policies sowie die mutable-search_path-Warnung für `public.set_updated_at`. Diese projektweiten Hinweise wurden nicht durch Paket 11 eingeführt oder im Rahmen dieses Pakets verändert; keine globale Advisor-Bereinigung Bestandteil der Freigabe.
- **Rollback/Wiederherstellung:** Guarded Rollback `supabase/rollback/20261115100000_e05_prod_paket_11_suspension_aware_recommendation_nomination_rollback.sql`, Blob-SHA `dad4b9c9b3c0fc9664dc719c11be36aa4af299d9`. Nicht in PROD ausgeführt; CI hat ihn ausschließlich in der isolierten Testdatenbank geprüft. Eine PROD-Ausführung erfordert gesonderte Freigabe.
- **Änderungsgrenzen:** Kein DEV-Projekt, GitHub `main`, Frontend-Index oder Frontend-Deployment verändert. Keine fachlichen Daten durch die Migration angelegt oder geändert.
- **Dossier:** `docs/prod-release/E05_PROD_PAKET_11_SPERRPRUEFUNG_KADEREMPFEHLUNG_NOMINIERUNG_2026-11-15.md`.


#### Ergänzende Nachkontrolle Paket 11 – 15.11.2026

- Ein erneuter Ausführungsversuch der Paket-11-Migration wurde vom Preflight vor jeder Änderung abgebrochen, da die Sperrenprüfung in `save_matchday_recommendation` bereits vorhanden war. Der erneute Versuch hat keine Datenbankänderung ausgelöst.
- Die anschließende aktuelle Supabase-Migrationsliste bestätigt weiterhin den vorhandenen Ledger-Eintrag `20261115082224 e05_prod_paket_11_suspension_aware_recommendation_nomination`.
- Live-Postflight: Kaderempfehlungsfunktion MD5 `4c038919d1c6470633b1229aa2adff06`, 3.586 Zeichen – identisch mit DEV. Triggerfunktion mit DEV-identischen EXECUTE-Rechten (nur service_role und postgres); vier bestehende Matchday-Player-Trigger unverändert vorhanden; RLS auf allen fünf relevanten Tabellen aktiviert.
- Die fachlichen Schutzmechanismen in Nominierungstrigger und Ausnahme-Widerruf wurden zusätzlich gegen DEV geprüft. Abweichungen der Funktionsdefinitionen sind textuelle Formatierungs-/Kommentarunterschiede; die geprüften Sperr-, Lock-, Ausnahme-, Einsatzschutz- und Audit-Schritte sind vorhanden.
- Ergebnis: Paket 11 bleibt erfolgreich in PROD registriert. Der abgebrochene Wiederholungsversuch ist ein sicherer Preflight-Abbruch und kein Rollback des bereits registrierten Pakets.


### DB-MIG-2026-022 – AP03 Superadmin-Kontext und RLS-Härtung (DEV)

- **Ausführungsdatensatz:** DEV
- **Datum/Uhrzeit (mit Zeitzone):** 15.11.2026, 12:44:40 MEZ (Supabase-Ledger-Version `20261115114440`)
- **Umgebung:** Supabase DEV – Projekt `pzazqvvoruqnqhcorbwx`
- **Ausführungsweg:** verbundenes Supabase-Migrationswerkzeug (`apply_migration`)
- **Anlass/Zweck:** Superadmin-Zugriffe auf Vereins- und Mannschaftsdaten konsequent an den ausdrücklich ausgewählten Vereinskontext binden; eigene Kontextdatensätze lesbar machen.
- **Betroffene Objekte:** Funktion `public.is_club_admin(uuid)`; Policies `club_members_select_member_or_admin`, `club_member_roles_select_member_or_admin`, `teams_select_context_admin`; neue Policies `user_club_context_select_self` und `user_team_context_select_self`.
- **Freigabe:** ausdrückliche Nutzerfreigabe am 15.11.2026 für die sechs Änderungen in DEV. Keine PROD-Freigabe erteilt.
- **Ausführender:** ChatGPT über das verbundene Supabase-Migrationswerkzeug, auf ausdrückliche Nutzerfreigabe.
- **Status:** Erfolgreich ausgeführt; strukturelle/read-only Postflight-Verifikation erfolgreich. Authentifizierte Praxistests noch offen.
- **Tatsächlich ausgeführtes SQL bzw. unveränderlicher Verweis:** `supabase/migrations/20261115130000_ap03_superadmin_context_rls_hardening_dev.sql`, Blob-SHA `dccd8b43e3b009a75cf960a76566ae7d17176b76`, Git-Commit `c3fcb32509332623e3bac480d22c0606ffc83098`.
- **Ergebnis / Fehlermeldung:** Supabase meldete `success: true`; Migrationsledger enthält `20261115114440 ap03_superadmin_context_rls_hardening_dev`. Keine Fehlermeldung.
- **Verifikation (read-only Abfrage und Ergebnis):** Funktionsdefinition enthält die Superadmin-Kontextprüfung; SECURITY DEFINER, Owner postgres und fester search_path erhalten; EXECUTE-ACL unverändert (authenticated/service_role ja, anon/PUBLIC nein); alle fünf Policies wie vorgesehen vorhanden; RLS auf allen fünf Tabellen aktiv. Health Advisor ohne Findings. Security Advisor: 52 Hinweise zu SECURITY-DEFINER-Ausführbarkeit und 1 Hinweis zu deaktiviertem Schutz vor kompromittierten Passwörtern; gesonderte Bewertung erforderlich.
- **Rollback/Wiederherstellung:** `supabase/rollback/20261115130000_ap03_superadmin_context_rls_hardening_dev_rollback.sql`, Blob-SHA `4df263a7ed9321f19d4ce442c5587dc3d5f784aa`. Nicht ausgeführt. Der Rollback stellt absichtlich den zuvor bestehenden pauschalen Superadmin-Bypass wieder her.
- **Gegenstück in der anderen Umgebung:** PROD nicht ausgeführt; separate Freigabe erforderlich.
- **Zusätzliche Hinweise / Nachweisgrenzen:** Keine fachlichen Daten geändert. Authentifizierte End-to-End-Positiv-/Negativtests mit echten Sitzungen stehen noch aus; bis dahin keine vollständige fachliche Sicherheitsabnahme behaupten.
- **Dossier:** `docs/AP03_SUPERADMIN_CONTEXT_RLS_HARDENING_DEV_2026-11-15.md`.


### DB-MIG-2026-023 – AP03 PROD-Härtung set_updated_at und Team-Kontext

- **Umgebung:** Supabase PROD – Projekt `qdugtpzgefpswnnqbusd`.
- **Supabase-Ledger-Version:** `20261115134422`.
- **Migrationsname:** `ap03_prod_set_updated_at_and_team_context_hardening`.
- **Ausführungsweg:** verbundenes Supabase-Migrationswerkzeug (`apply_migration`).
- **Freigabe:** ausdrückliche PROD-Freigabe des Nutzers unmittelbar vor Ausführung am 15.11.2026.
- **Zweck:** festen search_path für `set_updated_at()` setzen und Team-SELECT-Policy an ausgewählten Vereinskontext binden.
- **Änderungen:** `set_updated_at()` bleibt SECURITY INVOKER, Owner postgres und bestehende ACL unverändert; `search_path=pg_catalog, public` gesetzt. `teams_select_context_admin` verwendet `can_manage_club_context(teams.club_id)`.
- **Ergebnis:** Supabase meldete `success: true`; Migration im Ledger nachgewiesen.
- **Postflight:** Funktion/search_path/ACL geprüft; sechs Trigger weiterhin vorhanden; Team-Policy kontextgebunden; übrige Vereins- und Kontext-Policies unverändert; beide Kontext-Helper unverändert. Keine fachlichen Daten oder Tabellenstruktur geändert.
- **Advisor:** Health ohne Findings. Security Advisor weiterhin 54 projektweite SECURITY-DEFINER-Ausführbarkeitshinweise und 1 Hinweis auf deaktivierten Passwort-Leak-Schutz; nicht Bestandteil dieses Pakets.
- **Rollback:** `supabase/rollback/20261115140000_ap03_prod_set_updated_at_and_team_context_hardening_rollback.sql`, Blob-SHA `04038691bf6ff4c96ca8f0c6d7d6415c2275fd83`. Nicht ausgeführt.
- **Migration:** `supabase/migrations/20261115140000_ap03_prod_set_updated_at_and_team_context_hardening.sql`, Blob-SHA `e70c46db6f7c60f5bc16cc9a490e72e1a1e8b779`.
- **Dossier:** `docs/prod-release/AP03_PROD_SET_UPDATED_AT_TEAM_CONTEXT_HARDENING_2026-11-15.md`.


### DB-MIG-2026-024 – Sichere Superadmin-Vereinsauswahl-RPC (DEV)

- **Umgebung:** Supabase DEV – Projekt `pzazqvvoruqnqhcorbwx`.
- **Supabase-Ledger-Version:** `20261115135639`.
- **Migrationsname:** `superadmin_club_picker_rpc_dev`.
- **Zweck:** Neutralen Superadmins die Vereinsauswahl ermöglichen, ohne direkten pauschalen Tabellenzugriff zu benötigen.
- **Änderung:** Neue Funktion `public.get_super_admin_clubs()`, Rückgabe ausschließlich `id, name, short_name, crest_path`. SECURITY DEFINER mit festem `search_path=pg_catalog, public`; explizite Prüfung `auth.uid() IS NOT NULL AND public.is_super_admin()`. EXECUTE nur für `authenticated`; PUBLIC und `anon` entzogen.
- **Ergebnis:** Supabase meldete `success: true`; Migration im DEV-Ledger nachgewiesen.
- **Tests:** Authentifizierter Superadmin ohne Vereinsmitgliedschaft und ohne ausgewählten Kontext: RPC liefert 1 Verein. Normales authentifiziertes Konto: RPC liefert 0 Vereine. Anonymer Aufruf: durch fehlendes EXECUTE abgewiesen. Tests liefen in Transaktionen; temporäre Testdaten wurden zurückgerollt.
- **Migration:** `supabase/migrations/20261115160000_superadmin_club_picker_rpc_dev.sql`, Blob-SHA `e0ef73939c66bef6d5c0b03118193a541797963e`.
- **Rollback:** `supabase/rollback/20261115160000_superadmin_club_picker_rpc_dev_rollback.sql`, Blob-SHA `7f706a6356614d30926b6c1d8f5989430d042bea`. Nicht ausgeführt.

### DB-MIG-2026-025 – Direkten Vereins-SELECT an Mitgliedschaft/Kontext binden (DEV)

- **Umgebung:** Supabase DEV – Projekt `pzazqvvoruqnqhcorbwx`.
- **Supabase-Ledger-Version:** `20261115135825`.
- **Migrationsname:** `superadmin_club_picker_rls_context_dev`.
- **Zweck:** Pauschalen Superadmin-Bypass aus der direkten SELECT-Policy auf `public.clubs` entfernen. Die neutrale Vereinsauswahl erfolgt ausschließlich über DB-MIG-2026-024.
- **Änderung:** Policy `clubs_select_member_or_superadmin` ersetzt durch `is_club_member(id) OR is_club_admin(id)`. Damit bleibt direkter Zugriff für Vereinsmitglieder und für den ausdrücklich ausgewählten Vereinskontext bestehen.
- **Abhängigkeiten:** Vorherige Definitionen von `is_club_member(uuid)` und `is_club_admin(uuid)` per Hash geprüft; beide Funktionen bleiben SECURITY DEFINER mit festem search_path.
- **Ergebnis:** Supabase meldete `success: true`; Policy in DEV entspricht dem kontextgebundenen PROD-Prinzip.
- **Tests:** Neutral simulierter Superadmin ohne Mitgliedschaft/Kontext: direkter SELECT auf `clubs` liefert 0 Zeilen, Picker-RPC liefert 1 Verein. Nach `select_club_context`: direkter SELECT liefert 1 Zeile. Alle temporären Mitgliedschafts-/Kontextänderungen erfolgten innerhalb einer zurückgerollten Transaktion; keine Testdaten blieben bestehen.
- **Migration:** `supabase/migrations/20261115161000_superadmin_club_picker_rls_context_dev.sql`, Blob-SHA `17d2bc428c8f71d1dc983e1edeaa0827dd4ff1e4`.
- **Rollback:** `supabase/rollback/20261115161000_superadmin_club_picker_rls_context_dev_rollback.sql`, Blob-SHA `c16183bd9421d3cb38779a2382d4931b2a08d210`. Nicht ausgeführt; der Rollback stellt den pauschalen Bypass wieder her und ist nur als DEV-Notfallwiederherstellung gedacht.

- **Frontend:** `index.html` in `develop` verwendet für `loadSuperAdminClubs()` jetzt `rpc('get_super_admin_clubs')` statt eines direkten `clubs`-SELECT. Commit `d4b08a39229967177f7cb5c2eabf25783bb1ab9d`; Blob-SHA `799cb91c77af5e390d8ac10326d22f9a150ae963`.
- **Security Advisor:** 53 Hinweise zu SECURITY-DEFINER-Funktionen für `authenticated`, darunter die neue bewusst eng begrenzte Picker-RPC; ein Hinweis auf deaktivierten Schutz vor kompromittierten Passwörtern. Health Advisor ohne Findings. Die neue RPC ist eine absichtliche, geprüfte Ausnahme: explizite Superadmin-Prüfung, minimale Rückgabefelder, kein EXECUTE für `anon`/PUBLIC.
- **PROD:** Unverändert. Keine PROD-Migration ausgeführt.


### DB-MIG-2026-026 – Sichere Superadmin-Vereinsauswahl-RPC (PROD) – ausgeführt

- **Umgebung:** Supabase PROD – Projekt `qdugtpzgefpswnnqbusd`.
- **Tatsächliche Ledger-Version:** `20261115151239`; **Migrationsname:** `superadmin_club_picker_rpc_prod` (vom Supabase-Migrationsdienst vergeben).
- **Status:** erfolgreich in PROD ausgeführt und read-only verifiziert am 15.11.2026.
- **Zweck:** Die aktuelle develop-Frontendversion lädt die neutrale Superadmin-Vereinsauswahl über `get_super_admin_clubs()`, ohne direkten pauschalen SELECT auf `clubs`.
- **Live-Preflight-Basis:** PROD `is_super_admin()` MD5 `cffa76d7f45b67cb7c7add371df764bd`; kontextgebundene Policy `clubs_select_member_or_superadmin` mit `is_club_member(id) OR is_club_admin(id)`; genau eine clubs-SELECT-Policy. `is_club_admin()` ist bereits kontextgebunden.
- **Änderungsumfang:** ausschließlich neue RPC mit Rückgabe `id, name, short_name, crest_path`; SECURITY DEFINER, STABLE, fester search_path; EXECUTE nur für authenticated. Keine Änderung bestehender Tabellen, Daten, Funktionen, Policies, Trigger oder Storage-Objekte.
- **Migration:** `supabase/migrations/20261115170000_superadmin_club_picker_rpc_prod.sql`.
- **Rollback:** `supabase/rollback/20261115170000_superadmin_club_picker_rpc_prod_rollback.sql`; entfernt ausschließlich die neue RPC.
- **Dossier:** `docs/prod-release/DB_MIG_2026_026_SUPERADMIN_CLUB_PICKER_PROD_2026-11-15.md`.
- **Ausführung:** Supabase meldete `success: true`. Live-Ledger listet `20261115151239 superadmin_club_picker_rpc_prod`.
- **Postflight:** Funktion vorhanden; Ergebnis `TABLE(id uuid, name text, short_name text, crest_path text)`; SECURITY DEFINER true; Owner `postgres`; `search_path=pg_catalog, public`; EXECUTE authenticated ja, anon nein, PUBLIC nein. Bestehende clubs-SELECT-Policy unverändert kontextgebunden (`is_club_member(id) OR is_club_admin(id)`), genau eine SELECT-Policy.
- **Scope:** ausschließlich neue RPC; keine Tabellen-, Daten-, bestehenden Funktions-, RLS-, Trigger- oder Storage-Änderungen. Der UI-End-to-End-Test folgt nach Deploy PROD.


### DB-MIG-2026-027 – Epic 23 Paket 1: Nominierungsvormerkung (DEV) – geplant, nicht ausgeführt

- **Zielumgebung:** Supabase DEV – Projekt pzazqvvoruqnqhcorbwx.
- **Status:** Geplant / SQL vorbereitet. Keine Ausführung begonnen.
- **Zweck:** Tabellen, append-only Audit, kontrollierte Create-/Cancel-RPCs und Erfüllungstrigger für Nominierungsvormerkungen.
- **Migration:** `supabase/migrations/20261117120000_epic23_nomination_reminder_foundation_dev.sql`.
- **Rollback:** `supabase/rollback/20261117120000_epic23_nomination_reminder_foundation_rollback.sql` (guarded; verweigert Rücknahme bei vorhandener Historie).
- **Postflight:** `docs/E23_PAKET_01_VERIFICATION_2026-11-17.sql`.
- **Testplan:** `docs/E23_PAKET_01_DEV_TESTPLAN_2026-11-17.md`.
- **Dossier:** `docs/E23_PAKET_01_DB_GRUNDLAGE_2026-11-17.md`.
- **Betroffene geplante Objekte:** `matchday_nomination_reminders`, `matchday_nomination_reminder_audit`, zwei Nutzer-RPCs, zwei Triggerfunktionen und zwei Trigger.
- **Freigabe/Ausführung:** Noch keine Ausführungsfreigabe verwendet; keine schreibende SQL-Anweisung ausgeführt.
- **Ergebnis/Verifikation:** Nicht ausgeführt; Postflight und DEV-Tests offen.
- **Rollback/Wiederherstellung:** Guarded Rollback liegt bereit; Ausführung nicht erfolgt.
- **PROD:** Nicht ausgeführt und nicht freigegeben.


### DB-MIG-2026-027 – Epic 23 Paket 1: Nominierungsvormerkung (DEV) – Ausführungsnachweis

- **Umgebung:** Supabase DEV – Projekt pzazqvvoruqnqhcorbwx.
- **Tatsächliche Ledger-Version:** `20261117123114`; **Migrationsname:** `epic23_nomination_reminder_foundation_dev`.
- **Status:** erfolgreich ausgeführt am 17.11.2026. Supabase meldete `success: true`.
- **Ausführungsweg:** Supabase-Migrationsdienst / apply migration.
- **Freigabe:** ausdrückliche Freigabe des Projektverantwortlichen im Chat vom 17.11.2026.
- **Ausgeführte Datei:** `supabase/migrations/20261117120000_epic23_nomination_reminder_foundation_dev.sql`.
- **Änderungsumfang:** zwei Tabellen, Indizes, RLS/Policies/Grants, zwei Nutzer-RPCs, zwei Triggerfunktionen und zwei Trigger.
- **Postflight:** RLS auf beiden Tabellen aktiv; SELECT-Policies vorhanden; Trigger aktiv; Create-/Cancel-RPCs SECURITY DEFINER, Owner postgres, fester search_path; EXECUTE nur authenticated, nicht anon/PUBLIC; Triggerfunktionen nicht direkt ausführbar; authenticated besitzt nur SELECT auf beiden Tabellen.
- **Datenbestand:** 0 Vormerkungen, 0 Audit-Zeilen direkt nach Installation.
- **Ergebnis:** Migration strukturell erfolgreich. Funktionale Positiv-/Negativtests und End-to-End-Verifikation stehen noch aus.
- **Rollback/Wiederherstellung:** guarded Rollback vorbereitet, nicht ausgeführt.
- **PROD:** nicht ausgeführt; unverändert.


### Ergänzung DB-MIG-2026-027 – Hotfix und Testresultat

- **Hotfix-Migration:** `20261117140000_epic23_nomination_reminder_fulfillment_hotfix_dev`, erfolgreich in DEV ausgeführt.
- **Datei:** `supabase/migrations/20261117140000_epic23_nomination_reminder_fulfillment_hotfix_dev.sql`.
- **Korrektur:** Fulfillment verwendet `clock_timestamp()` und inklusive Zeitgrenze `created_at <= v_now`, damit eine spätere Nominierung innerhalb derselben Transaktion die Vormerkung korrekt erfüllt.
- **Tests:** 14/14 ausgeführte Funktions-/RLS-Assertions bestanden nach Hotfix. Testtransaktionen wurden zurückgerollt.
- **Offen:** echte parallele Sessions, künstlich erzwungener Zwischenfehler/RPC-Rollback und separate Superadmin-/Nichtberechtigten-RPC-Rollenfälle.
- **Datenbestand:** keine Testdaten persistiert.


### DB-MIG-2026-027 – Ergänzende Konkurrenz- und Berechtigungstests

- Hotfix 2 `epic23_nomination_reminder_concurrency_hotfix_dev` erfolgreich ausgeführt.
- Zwei parallele Create-Aufrufe: genau eine Vormerkung erstellt; zweiter Aufruf abgelehnt.
- Paralleles Create und spätere Nominierung: nach Hotfix 2 Status korrekt fulfilled.
- Audit DELETE und TRUNCATE blockiert.
- Cross-Team-RPC-Aufruf eines nicht berechtigten Benutzers abgelehnt.
- Nicht durchgeführt: gezielter Fehler mitten in RPC-Transaktion und Superadmin-Kontext-Test.
- DEV-Testdaten mit append-only Audit-Historie verbleiben als klar markierte E23-TEMP-Datensätze in DEV; keine PROD-Daten betroffen.


### DB-MIG-2026-027 – Abschluss der offenen Paket-1-Prüfungen

- Gezielter Fehler im Audit-INSERT provoziert: Create-RPC rollte Reminder-INSERT und vorheriges Nominierungs-DELETE vollständig zurück. PASS.
- Superadmin-Zugriff mit explizitem user_team_context: Create-RPC erlaubt. PASS.
- Superadmin ohne expliziten Teamkontext: Zugriff abgelehnt. PASS.
- Temporärer Testtrigger und Testdaten wurden vollständig durch ROLLBACK entfernt.
- **Paket 1 Datenbankprüfungen abgeschlossen.** Frontend und PROD unverändert.


### DB-MIG-2026-028 – Epic 23 Paket 2: Read-API für offene Nominierungsvormerkungen

- **Migration:** 20261117160000_epic23_nomination_reminder_read_api_dev; erfolgreich in Supabase DEV ausgeführt.
- **RPC:** public.get_matchday_nomination_reminders(uuid).
- **Zweck:** offene Vormerkungen für einen Zielspieltag derselben Mannschaft liefern; Begründung enthalten.
- **Filter:** pending, Spieler noch verknüpft, Ausgangsspieltag liegt vor Zielspieltag, Spieler für Zielspieltag noch nicht nominiert.
- **Sicherheit:** SECURITY DEFINER, fester search_path, Owner postgres, EXECUTE nur authenticated; anon/PUBLIC ausgeschlossen; Mannschaftsrolle bzw. expliziter Superadmin-Teamkontext geprüft.
- **Tests:** spätere offene Vormerkung/Begründung, Ausgangsspieltag ausgeschlossen, bereits nominierter Zielspieler ausgeschlossen, Cross-Team-Aufruf abgelehnt – alle PASS.
- **Frontend:** unverändert. **PROD:** unverändert.
- **Dokumentation:** docs/E23_PAKET_02_DB_READ_API_2026-11-17.md und docs/E23_PAKET_02_DEV_TESTPLAN_2026-11-17.md.


### DB-MIG-2026-029 – Epic 23 Paket 3: Sichtbarkeit und Wiederöffnung (DEV)

- **Umgebung:** Supabase DEV – Projekt pzazqvvoruqnqhcorbwx.
- **Migration:** `20261117180000_epic23_nomination_reminder_reopen_dev`; Supabase meldete `success: true`.
- **Datei:** `supabase/migrations/20261117180000_epic23_nomination_reminder_reopen_dev.sql`.
- **Read-API:** offene Vormerkungen werden jetzt auch auf dem Ausgangsspieltag geliefert; bereits nominierte Spieler bleiben ausgeblendet.
- **Neue Triggerfunktion:** `epic23_reopen_nomination_reminder_on_delete()`; nach Löschen der erfüllenden Nominierung wird die Vormerkung wieder pending, sofern keine andere spätere Nominierung besteht.
- **Audit:** Wiederöffnung wird als `reopened` append-only protokolliert.
- **Sicherheit/Postflight:** Trigger aktiv; Funktionen SECURITY DEFINER, Owner postgres, fester search_path; Read-API EXECUTE nur authenticated; Triggerfunktion nicht direkt ausführbar für authenticated/anon.
- **Dossier:** `docs/E23_PAKET_03_DB_REOPEN_2026-11-17.md`.
- **Noch offen:** fachliche End-to-End-Tests für Sichtbarkeit, Erfüllung, Wiederöffnung und parallele spätere Nominierung.
- **PROD:** unverändert.


### DB-MIG-2026-030 – Epic 23 Hotfix: Audit-Aktion reopened zulassen (DEV)

- **Zielumgebung:** Supabase DEV – Projekt `pzazqvvoruqnqhcorbwx`.
- **Status:** erfolgreich in Supabase DEV ausgeführt am 17.11.2026; Supabase meldete `success: true`.
- **Tatsächliche Ledger-Version:** `20261117210545`; **Migrationsname:** `epic23_reopened_audit_action_hotfix_dev`.
- **Freigabe:** ausdrückliche Ausführungsfreigabe des Projektverantwortlichen im Chat am 17.11.2026.
- **Ursache:** Die bestehende CHECK-Constraint `matchday_nomination_reminder_audit_action_check` erlaubt nur `created`, `fulfilled`, `cancelled`. Paket 3 protokolliert zusätzlich `reopened`; der Audit-INSERT scheitert dadurch.
- **Read-only-Preflight:** Constraintdefinition live geprüft. Audit-Bestand vor Hotfix: `created=8`, `fulfilled=5`, `cancelled=2`; keine `reopened`-Zeilen und keine unbekannten Aktionswerte.
- **Änderungsumfang:** ausschließlich CHECK-Constraint auf vier Werte erweitern: `created`, `fulfilled`, `cancelled`, `reopened`. Keine Daten-, Trigger-, Funktions-, RLS- oder Frontendänderung.
- **Migration:** `supabase/migrations/20261117193000_epic23_reopened_audit_action_hotfix_dev.sql`.
- **Guarded Rollback:** `supabase/rollback/20261117193000_epic23_reopened_audit_action_hotfix_rollback.sql`; verweigert Rollback, sobald eine `reopened`-Historienzeile existiert.
- **Postflight:** `docs/E23_HOTFIX_REOPENED_AUDIT_VERIFICATION_2026-11-17.sql`.
- **Dossier:** `docs/E23_HOTFIX_REOPENED_AUDIT_2026-11-17.md`.
- **Postflight:** PASS. Constraint erlaubt exakt `created`, `fulfilled`, `cancelled`, `reopened`. Audit-Bestand unverändert: `created=8`, `fulfilled=5`, `cancelled=2`; noch keine `reopened`-Zeile.
- **Ergebnis:** Constraint korrigiert; keine bestehenden Audit-Zeilen oder sonstigen Daten geändert. iPhone-End-to-End-Wiederholung steht noch aus.
- **PROD / main:** unverändert; keine PROD-Ausführung oder Übernahme.

## 8. Epic 23 – PROD-Release (18.11.2026)

**Zielumgebung:** Supabase PROD, Projekt `qdugtpzgefpswnnqbusd`.  
**DEV-Referenz:** Supabase DEV, Projekt `pzazqvvoruqnqhcorbwx`.  
**Releaseweg:** sechs einzelne Migrationen in festgelegter Reihenfolge. Nach vollständigem Datenbank-Postflight erfolgt der reguläre PROD-Deploy von `develop` nach `main`; keine separate Frontend-Isolation.

### DB-MIG-2026-031 – E23 Paket 1 Foundation (PROD) – ausgeführt

- **Umgebung:** Supabase PROD (`qdugtpzgefpswnnqbusd`).
- **Freigabe:** ausdrückliche Freigabe des Projektverantwortlichen am 18.11.2026.
- **Migration:** `supabase/migrations/20261118100000_epic23_nomination_reminder_foundation_prod.sql`; Blob-SHA `0b88c8be696c4c251e5347e1d41f432a1452466b`.
- **Supabase-Ergebnis:** `success: true`.
- **Tatsächliche Ledger-Version:** `20261118070757`; **Migrationsname:** `epic23_nomination_reminder_foundation_prod`.
- **Änderungsumfang:** Tabellen `matchday_nomination_reminders` und `matchday_nomination_reminder_audit`, Indizes, RLS/SELECT-Policies, Create-/Cancel-RPCs, Audit-Schutztrigger und Fulfillment-Trigger.
- **Postflight:** beide Tabellen und beide Policies vorhanden; RLS auf beiden Tabellen aktiv; Fulfillment- und Audit-Guard-Trigger aktiv.
- **RPC-ACL:** Create-/Cancel-RPCs SECURITY DEFINER, fester search_path `pg_catalog, public, auth`; EXECUTE für `authenticated`, nicht für `anon` oder PUBLIC. Triggerfunktionen nicht direkt für Clientrollen ausführbar.
- **Datenbestand:** 0 Reminder- und 0 Audit-Zeilen. Keine bestehenden Spieler-, Spieltags- oder Nominierungsdaten verändert.
- **Advisor-Hinweis:** Security Advisor meldet projektweit bestehende SECURITY-DEFINER- und Policy-Warnungen; darunter die erwarteten neuen authentifizierten Create-/Cancel-RPCs. Keine pauschale Änderung bestehender Funktionen oder Policies vorgenommen.
- **Rollback:** nicht ausgeführt; keine automatische Rücknahme. Historie ist append-only zu behandeln.
- **PROD-Frontend / main:** unverändert; der reguläre Deploy folgt erst nach Abschluss aller sechs DB-Schritte.
- **Gegenstück DEV:** `20261117123114 epic23_nomination_reminder_foundation_dev` sowie nachfolgende DEV-Hotfixes erfolgreich.


### DB-MIG-2026-032 – E23 Fulfillment-Zeitkorrektur (PROD) – ausgeführt

- **Umgebung:** Supabase PROD (`qdugtpzgefpswnnqbusd`).
- **Freigabe:** Fortsetzung des ausdrücklich freigegebenen E23-PROD-Einzelreleaseprozesses am 18.11.2026.
- **Migration:** `supabase/migrations/20261118101000_epic23_nomination_reminder_fulfillment_hotfix_prod.sql`; Blob-SHA `b13d319be6644889ebcf48466ee365f2a0e80ba3`.
- **Supabase-Ergebnis:** `success: true`.
- **Tatsächliche Ledger-Version:** `20261118071012`; **Migrationsname:** `epic23_nomination_reminder_fulfillment_hotfix_prod`.
- **Änderungsumfang:** ausschließlich Funktionsdefinition `public.epic23_fulfill_nomination_reminder()` ersetzt. Zeitanker auf `clock_timestamp()`; Fulfillment-Bedingung auf `created_at <= v_now` geändert.
- **Postflight:** Funktionsdefinition enthält `clock_timestamp()` und inklusive Zeitbedingung; alte strikte Bedingung `created_at < v_now` nicht mehr vorhanden. Fulfillment-Trigger weiterhin genau einmal aktiv.
- **Sicherheit:** SECURITY DEFINER und fester search_path `pg_catalog, public, auth` erhalten; EXECUTE für `authenticated`, `anon` und PUBLIC nicht gewährt.
- **Datenbestand:** 0 Reminder- und 0 Audit-Zeilen; keine fachlichen Bestandsdaten verändert.
- **Rollback:** nicht ausgeführt; Wiederherstellung der vorherigen Funktionsdefinition nur nach gesonderter Prüfung.
- **PROD-Frontend / main:** unverändert.
- **Gegenstück DEV:** `20261117133211 epic23_nomination_reminder_fulfillment_hotfix_dev` erfolgreich.

### DB-MIG-2026-033 – E23 Konkurrenz-Hotfix (PROD) – ausgeführt

- **Umgebung:** Supabase PROD (`qdugtpzgefpswnnqbusd`).
- **Freigabe:** Fortsetzung des ausdrücklich freigegebenen E23-PROD-Einzelreleaseprozesses am 18.11.2026.
- **Migration:** `supabase/migrations/20261118102000_epic23_nomination_reminder_concurrency_hotfix_prod.sql`; Blob-SHA `c4f90604cd3081af20ec5f8f7838c580587b6397`.
- **Supabase-Ergebnis:** `success: true`.
- **Tatsächliche Ledger-Version:** `20261118102300`; **Migrationsname:** `epic23_nomination_reminder_concurrency_hotfix_prod`.
- **Änderungsumfang:** Funktionsdefinition `public.epic23_fulfill_nomination_reminder()` um denselben spielerbezogenen Advisory Transaction Lock ergänzt, den die Create-RPC bereits verwendet: `pg_advisory_xact_lock(hashtextextended(player_id::text,0))`.
- **Preflight:** Create-RPC verwendete den erwarteten Lock bereits; Fulfillment-Triggerfunktion hatte ihn vor Paket 3 noch nicht.
- **Postflight:** Beide Funktionen verwenden denselben Lock-Key. `clock_timestamp()` und `created_at <= v_now` aus Paket 2 erhalten. Fulfillment-Trigger weiterhin genau einmal vorhanden.
- **Sicherheit:** Fulfillment-Funktion bleibt SECURITY DEFINER mit festem search_path `pg_catalog, public, auth`; EXECUTE für `authenticated`, `anon` und PUBLIC nicht gewährt.
- **Datenbestand:** 0 Reminder- und 0 Audit-Zeilen; keine fachlichen Bestandsdaten verändert.
- **Rollback:** nicht ausgeführt; Wiederherstellung der vorherigen Funktionsdefinition nur nach gesonderter Prüfung.
- **PROD-Frontend / main:** unverändert.
- **Gegenstück DEV:** `20261117144900 epic23_nomination_reminder_concurrency_hotfix_dev` erfolgreich.

### DB-MIG-2026-034 – E23 Read-API (PROD) – ausgeführt

- **Umgebung:** Supabase PROD (`qdugtpzgefpswnnqbusd`).
- **Freigabe:** Fortsetzung des ausdrücklich freigegebenen E23-PROD-Einzelreleaseprozesses am 18.11.2026.
- **Migration:** `supabase/migrations/20261118103000_epic23_nomination_reminder_read_api_prod.sql`; Blob-SHA `dc5e09dfec258fef7f5c6968a36458917ee6bad9`.
- **Supabase-Ergebnis:** `success: true`.
- **Tatsächliche Ledger-Version:** `20261118104708`; **Migrationsname:** `epic23_nomination_reminder_read_api_prod`.
- **Änderungsumfang:** neue RPC `public.get_matchday_nomination_reminders(uuid)`; liefert offene Vormerkungen für einen Zielspieltag, sofern der Zielspieltag nach dem Ausgangsspieltag liegt und der Spieler dort noch nicht nominiert ist.
- **Berechtigung:** Trainer/Admin der Mannschaft oder Superadmin mit explizit ausgewähltem Teamkontext; fehlende Authentifizierung, ungültiger Spieltag und fehlende Berechtigung werden abgewiesen.
- **Postflight:** Funktion vorhanden; STABLE, SECURITY DEFINER, Owner postgres, fester search_path `pg_catalog, public, auth`; EXECUTE für `authenticated`, nicht für `anon` oder PUBLIC.
- **Datenbestand:** 0 Reminder- und 0 Audit-Zeilen; keine fachlichen Bestandsdaten verändert.
- **Fachliche Abgrenzung:** Anzeige bereits am Ausgangsspieltag ist noch nicht Bestandteil dieses Schritts und folgt in Paket 5.
- **Advisor:** Security Advisor meldet projektweit 58 SECURITY-DEFINER-Warnungen sowie bestehende Multiple-Permissive-Policy-Hinweise. Die neue Read-API ist eine bewusst authentifizierten Nutzern freigegebene SECURITY DEFINER RPC mit interner Teamkontextprüfung. Keine bestehenden Policies oder Funktionen außerhalb des Pakets geändert.
- **Rollback:** nicht ausgeführt; Entfernung der API nur nach Prüfung von Frontendabhängigkeiten.
- **PROD-Frontend / main:** unverändert.
- **Gegenstück DEV:** `20261117150608 epic23_nomination_reminder_read_api_dev` erfolgreich.

### DB-MIG-2026-035 – E23 Wiederöffnung (PROD) – ausgeführt

- **Umgebung:** Supabase PROD (`qdugtpzgefpswnnqbusd`).
- **Freigabe:** Fortsetzung des ausdrücklich freigegebenen E23-PROD-Einzelreleaseprozesses am 18.11.2026.
- **Migration:** `supabase/migrations/20261118104000_epic23_nomination_reminder_reopen_prod.sql`; Blob-SHA `582f8981ef09973419a60a280b8187353b08095e`.
- **Supabase-Ergebnis:** `success: true`.
- **Tatsächliche Ledger-Version:** `20261118104831`; **Migrationsname:** `epic23_nomination_reminder_reopen_prod`.
- **Änderungsumfang:** Read-API schließt jetzt den Ausgangsspieltag ein (`match_date >= source_matchday_date_snapshot`). Neuer AFTER DELETE Trigger auf `matchday_players` öffnet eine erfüllte Vormerkung wieder, wenn die erfüllende Nominierung entfernt wird und keine spätere Nominierung des Spielers verbleibt.
- **Parallelität:** Reopen-Trigger verwendet denselben spielerbezogenen Advisory Transaction Lock.
- **Postflight:** Reopen- und Fulfillment-Trigger jeweils genau einmal vorhanden; Read-API enthält Ausgangsspieltag; Reopen-Logik prüft nur erfüllte Vormerkungen, spätere Nominierungen und den Spieler-Lock. Triggerfunktion SECURITY DEFINER mit festem search_path; keine direkte Client-EXECUTE-Berechtigung.
- **Datenbestand:** 0 Reminder- und 0 Audit-Zeilen; keine fachlichen Bestandsdaten verändert.
- **Wichtige Reihenfolgeabhängigkeit:** Die bestehende Audit-Action-CHECK-Constraint erlaubt derzeit nur `created`, `fulfilled`, `cancelled`. Der neue Trigger schreibt `reopened`; daher ist die Wiederöffnungsfunktion bis zur unmittelbar folgenden Ausführung von Paket 6 noch nicht vollständig betriebsbereit. Bis Paket 6 abgeschlossen ist, keine Nominierungsabwahl auslösen, die eine Wiederöffnung erzeugen würde.
- **Rollback:** nicht ausgeführt; Trigger/Funktion nicht isoliert entfernen, ohne fachliche Historie und Folgeschritt zu prüfen.
- **PROD-Frontend / main:** unverändert.
- **Gegenstück DEV:** `20261117202735 epic23_nomination_reminder_reopen_dev` erfolgreich.

### DB-MIG-2026-036 – E23 Audit-Aktion reopened (PROD) – ausgeführt

- **Umgebung:** Supabase PROD (`qdugtpzgefpswnnqbusd`).
- **Freigabe:** Fortsetzung des ausdrücklich freigegebenen E23-PROD-Einzelreleaseprozesses am 18.11.2026.
- **Migration:** `supabase/migrations/20261118105000_epic23_reopened_audit_action_hotfix_prod.sql`; Blob-SHA `c5919cb7261c394f71bfd34aa2c8ac6b89a908e1`.
- **Supabase-Ergebnis:** `success: true`.
- **Tatsächliche Ledger-Version:** `20261118105730`; **Migrationsname:** `epic23_reopened_audit_action_hotfix_prod`.
- **Änderungsumfang:** ausschließlich CHECK-Constraint `matchday_nomination_reminder_audit_action_check` ersetzt. Zulässige Actions sind jetzt `created`, `fulfilled`, `cancelled`, `reopened`.
- **Preflight:** erwartete Constraint vorhanden; 0 Audit-Zeilen und 0 unerwartete Action-Werte; Reopen- und Fulfillment-Trigger jeweils genau einmal vorhanden.
- **Postflight:** Constraint-Definition enthält alle vier Actions einschließlich `reopened`; 0 unerwartete Action-Werte; 0 Audit- und 0 Reminder-Zeilen; beide Trigger weiterhin genau einmal vorhanden.
- **Datenbestand:** keine bestehenden Audit- oder Reminder-Zeilen verändert.
- **Rollback:** nicht ausgeführt; keine automatische Rücknahme.
- **PROD-Frontend / main:** unverändert.
- **Gegenstück DEV:** `20261117210545 epic23_reopened_audit_action_hotfix_dev` erfolgreich.

**Release-Dossier:** `docs/prod-release/E23_PROD_RELEASE_PREPARATION_2026-11-18.md`.


### DB-MIG-2026-037 – IMG-SEC-01 Paket 1A: Private Bildspeicherung (DEV)

- **Ausführungsdatensatz:** DEV – zwei aufeinanderfolgende Migrationen.
- **Datum/Uhrzeit:** 18.11.2026; Supabase-Ledger-Versionen 20261118180946 und 20261118181010. Eine gesonderte lokale Uhrzeit wurde vom Migrationswerkzeug nicht als Feld geliefert; die Ledger-Versionen werden nicht als bestätigte lokale Uhrzeit interpretiert.
- **Umgebung:** Supabase DEV, Projekt pzazqvvoruqnqhcorbwx.
- **Ausführungsweg:** Supabase-Migrationswerkzeug (apply_migration).
- **Freigabe:** ausdrückliche Nutzerfreigabe am 18.11.2026; vor Ausführung wurde die SQL-/Rollback-Fassung geprüft und die profiles_select-Policy bewusst unangetastet gelassen.
- **Zweck:** Fundament für private Spielerfotos und vorbereitete, kontextbezogene Leserechte für Profilbilder und Vereinsassets; bestehende öffentliche Bildanzeige bleibt bis zum Frontend-Cutover erhalten.
- **Betroffene Objekte:** players.photo_path; privater Storage-Bucket player-photos; Storage-Policies profile_avatars_select_authorized, club_assets_select_scoped, player_photos_select_team/insert/update/delete; Schema private; Helper private.can_manage_player_photo(uuid,uuid), private.can_view_club_asset(uuid), private.can_view_profile_avatar(uuid). Temporärer Helper public.can_view_player_photo(uuid) wurde im Härtungsschritt wieder entfernt.
- **Migration 1:** Version 20261118180946, Name img_sec_01_private_player_photo_storage_v1_0_0; SQL-Archiv: supabase/migrations/20261118180946_img_sec_01_private_player_photo_storage_v1_0_0.sql.
- **Migration 2:** Version 20261118181010, Name img_sec_01_harden_private_policy_helpers; SQL-Archiv: supabase/migrations/20261118181010_img_sec_01_harden_private_policy_helpers.sql.
- **Ergebnis:** beide apply_migration-Aufrufe meldeten success=true; beide Ledger-Einträge wurden read-only bestätigt.
- **Postflight:** player-photos.public=false; 0 Objekte; players.photo_path vorhanden; profiles_select vorhanden und unverändert; club_assets_select_scoped vorhanden; vier player_photos-Policies; drei Helper im private-Schema; keine entsprechenden Helper mehr im public-Schema.
- **Sicherheitsgrenze:** Security Advisor meldete nach Härtung 56 projektweite Warnungen zu ausführbaren SECURITY DEFINER-Funktionen (vorher 60). Die verbliebenen Findings betreffen andere Funktionen und wurden nicht global bearbeitet.
- **Bestehende Daten:** keine Dateien oder fachlichen Bilddaten verschoben, gelöscht oder migriert. profile-avatars und club-assets bleiben public=true. Bestehende Write-Policies dieser Buckets blieben unverändert. save_player_with_positions und photo_data blieben unverändert.
- **Rollback:** supabase/rollback/20261118180946_img_sec_01_private_player_photo_storage_rollback.sql. Guarded: bricht ab, wenn photo_path befüllt oder player-photos nicht leer ist; stellt die ursprüngliche club_assets_select_scoped-Policy aus dem DEV-Livebestand wieder her. Nicht ausgeführt.
- **PROD-Gegenstück:** Nicht ausgeführt; PROD unverändert.
- **Frontend/main:** keine Frontendänderung, kein Deploy, GitHub main unverändert.
- **Dokumentation:** docs/IMG_SEC_01_PAKET_1A_PRIVATE_IMAGE_STORAGE_2026-11-18.md; Postflight-SQL docs/IMG_SEC_01_PAKET_1A_POSTFLIGHT_2026-11-18.sql.
- **Nachweisgrenze:** Die auf develop abgelegten SQL-Dateien sind die versionierte Dokumentations-/Wiederherstellungsfassung der ausgeführten Payloads. Vor einer erneuten Ausführung oder einem PROD-Rollout müssen die Dateien bytegenau mit den tatsächlichen Ausführungs-Payloads abgeglichen und gegen das Ziel-Live-Schema geprüft werden. Keine erneute Ausführung aus dem Archiv heraus.


### DB-MIG-2026-038 – IMG-SEC-02 Profilbild-Berechtigungen und Pfadvalidierung (DEV vorbereitet)

- **Status:** Migrationsdatei erstellt und auf `develop` versioniert; ausdrücklich NICHT ausgeführt.
- **Datum:** 19.11.2026.
- **Zielumgebung:** ausschließlich Supabase DEV (`pzazqvvoruqnqhcorbwx`).
- **Migration:** `20261119161952_img_sec_02_profile_avatar_hardening_v1_0_0_dev`.
- **Datei:** `supabase/migrations/20261119161952_img_sec_02_profile_avatar_hardening_v1_0_0_dev.sql`.
- **Zweck:** einheitliche Profilbild-Pfadvalidierung, Schutz direkter Profiländerungen über Trigger, zusätzliche Prüfung der beiden Admin-Profil-RPCs und einheitliche Storage-Schreibberechtigungen für Eigenverwaltung, Mannschaftsadmins, Vereinsadmins und Superadmins im ausgewählten Kontext.
- **Berechtigungsumfang:** Trainer ohne Adminrolle dürfen keine fremden Profilbilder verwalten. Die SELECT-Policy bleibt unverändert.
- **Preflight:** prüft notwendige Tabellen, Funktionen, private-Schema-USAGE und die vorhandene Profilbild-SELECT-Policy; bei fehlenden Voraussetzungen wird abgebrochen.
- **Legacy-Kompatibilität:** Die Admin-RPCs erlauben einen bereits gespeicherten unveränderten Avatarwert auch dann weiter, wenn er einem älteren Pfadformat entspricht. Neue/geänderte Werte müssen das aktuelle Format erfüllen. Trigger und Storage-UPDATE/DELETE erhalten dieselbe kontrollierte Legacy-Kompatibilität.
- **Datenbestand:** read-only-Prüfung in DEV ergab 11 Profile und 0 nichtleere Avatarreferenzen. Es wurden keine Daten oder Storage-Objekte verändert.
- **Rollback:** vorbereitet unter `supabase/rollback/20261119161952_img_sec_02_profile_avatar_hardening_rollback_dev.sql`; stellt die vor IMG-SEC-02 aus DEV ausgelesenen RPC-Definitionen und Storage-Schreibpolicies wieder her. Keine Profil-/Storage-Daten werden gelöscht. Nicht ausgeführt.
- **Ausführungsfreigabe:** Die Nutzerfreigabe vom 19.11.2026 bezog sich ausdrücklich auf das Erstellen der versionierten Migrationsdatei, nicht auf deren Ausführung.
- **PROD:** nicht betroffen; keine PROD-Migration vorbereitet oder ausgeführt.
- **Prüfpaket:** `docs/IMG_SEC_02_DEV_TESTPLAN_2026-11-19.md` (Positiv-/Negativ- und Regressionstests) sowie `docs/IMG_SEC_02_POSTFLIGHT_READONLY.sql` (nur SELECT).


- **Gebündeltes Vorbereitungspaket (19.11.2026):** Rollback-SQL, Testplan und read-only Postflight-SQL wurden ergänzt. Preflight der Migration wurde um die tatsächlich verwendeten Rollen-/Kontext-Funktionssignaturen erweitert. Der letzte Code-Commit für diese Korrektur lautet `6d40675edac61fd7d192b78968d77f192b28a4ed`.
- **Ausführungsstatus:** weiterhin NICHT ausgeführt. Die bisherige Freigabe deckt nur das Erstellen der Dateien ab. Vor Migration bleibt eine separate ausdrückliche Ausführungsfreigabe erforderlich.


- **Tatsächliche Supabase-Registrierung:** Version `20261119161952`, Name `img_sec_02_profile_avatar_hardening_v1_0_0_dev`. Supabase hat bei der Ausführung diese Zeitversion vergeben. Die GitHub-Migrationsdatei wurde nachträglich auf dieselbe Version umbenannt, damit Repository und DEV-Ledger übereinstimmen.
- **Ausgeführt in DEV:** 19.11.2026; Supabase meldete `success: true`. Postflight: Helper, Trigger, Policies und Rechte vorhanden; synthetische Pfadtests wie erwartet; 11 Profile, 0 gespeicherte Avatarreferenzen; keine Profil-/Storage-Daten durch die Migration verändert.
- **Buckets:** `profile-avatars` und `club-assets` bleiben weiterhin öffentlich. Das ist bewusst nicht Teil von IMG-SEC-02, sondern des späteren IMG-SEC-03-Cutovers.


- **Automatisierte Rollen-/Pfadprüfungen:** Teamadmin, Trainer, Vereinsadmin und Superadmin im jeweiligen Kontext über den Berechtigungshelper geprüft; erwartete Ergebnisse true/false. Synthetische Pfadtests bestanden. Keine persistente Testdatenänderung.
- **Manuelle Abnahme:** echte Upload-/Ändern-/Entfernen-Aufrufe über die DEV-App sowie iPhone-/Rollen-Regressionstests stehen noch aus.


- **DB-MIG-2026-039 / IMG-SEC-03:** DEV-Migration `20261119163443_img_sec_03_private_profile_and_club_asset_buckets_dev` erfolgreich ausgeführt. Setzt ausschließlich `storage.buckets.public=false` für `profile-avatars` und `club-assets`. Objekte, Pfade und Policies unverändert. Rollback-Datei: `supabase/rollback/20261119163443_img_sec_03_private_profile_and_club_asset_buckets_rollback_dev.sql`. Praxistests offen. PROD nicht ausgeführt.


- **IMG-SEC-03 DEV-Funktionstest:** Nutzer hat bestätigt, dass Profilbildanzeige, Vereinslogoanzeige, Profilbild-Upload/Ändern/Entfernen sowie Bildanzeige nach erneutem Login funktionieren. Direkte URL-Negativtests und Rollen-Fremdzugriff bleiben separat offen.


- **IMG-SEC-Security-Abschluss (DEV):** RLS-Simulationen für anon, nicht zugehörigen authentifizierten Nutzer, gemeinsames Teammitglied, Vereinsmitglied und Superadmin im ausgewählten Vereinskontext bestanden. Direkter unauthentifizierter HTTP-Aufruf der öffentlichen URL ist noch nicht unabhängig bestätigt.
- **IMG-SEC-PROD-Paket:** vier PROD-Migrationen, drei Rollbacks, read-only Postflight und Abnahmetestplan auf `develop`; Frontend isoliert auf `release/img-sec-2026-11-19`. PROD-Bestand und Abweichungen sind im Security-Audit dokumentiert. Keine PROD-Ausführung.


- **IMG-SEC PROD-Preflight (19.11.2026):** benötigte Tabellen, Rollen-/Kontextfunktionen und Profil-RPCs read-only bestätigt; `private` fehlt wie erwartet und wird durch IMG-SEC-01b angelegt. PROD-Ledger enthält keine der vier vorbereiteten IMG-SEC-PROD-Versionen. Isolierter Release-Branch enthält 12 geänderte Dateien, keine fremden develop-Features. Keine PROD-Änderung.



### AP02 – Superadmin-Kontextkorrektur (Vorbereitung, nicht ausgeführt; 20.11.2026)

- **Status:** SQL-Migrations- und Rollback-Datei auf `develop` vorbereitet; weder DEV noch PROD ausgeführt.
- **Migration:** `supabase/migrations/20261120120000_ap02_superadmin_context_hardening_dev.sql`.
- **Rollback:** `supabase/rollback/20261120120000_ap02_superadmin_context_hardening_rollback_dev.sql`.
- **Dokumentation:** `docs/AP02_SUPERADMIN_CONTEXT_CORRECTION_2026-11-20.md`.
- **Auslöser:** Read-only PROD-Prüfung vom 20.11.2026 bestätigte, dass `can_manage_club_context(uuid)` für Superadmins trotz fehlendem Vereinskontext über eine zusätzliche `club_admin`-Rolle wahr werden konnte. Verwaltungs-RPCs verwendeten teilweise die Zwei-Argument-Rollenabfrage `is_team_admin(auth.uid(), team_id)` für die Berechtigung des Aufrufers; die Rollenhistorie enthielt einen direkten Superadmin-Bypass.
- **Änderungsumfang:** zentrale Vereinskontextfunktion und zentrale Teamadmin-Funktion auf CASE-Priorität umgestellt; sechs Team-Verwaltungs-/Read-RPCs prüfen den handelnden Benutzer über `is_team_admin(team_id)`; `get_team_role_change_log(uuid)` verlangt für Superadmins den ausgewählten Teamkontext. Die Vereinsadmin-Alternative in `admin_add_team_role` und `admin_remove_team_role` ist für Superadmins ausdrücklich ausgeschlossen.
- **Fachliche Entscheidung:** globale Superadmin-Rolle bleibt erhalten. Zusätzliche Mannschaftsadmin-/Trainerrolle und Mannschaftsmitgliedschaft bleiben vollständig erhalten und werden nicht bereinigt. Die direkte Vereinsmitgliedschaft und zugehörige Vereinsrollen werden vor dem Entfernen in einem gesperrten Snapshot-Schema gesichert; der Rollback stellt sie wieder her.
- **Daten-/Rollback-Schutz:** Migration vergleicht im Postflight die vollständigen Teamrollen- und Teammitgliedschaftslisten mit dem Snapshot. Der Backup-Snapshot bleibt bis zum Ablauf des Rollback-Fensters erhalten. Kein Frontend-Deploy.
- **Freigabegrenze:** Nutzerfreigabe vom 20.11.2026 umfasst die Vorbereitung und Versionierung des Pakets, nicht die Ausführung. Vor einer DEV-Ausführung sind statische SQL-Prüfung, Transaktionssimulation, Rollenmatrix und Rollback-Simulation abzuschließen und separat freizugeben. Für PROD ist nach erfolgreichem DEV-Test eine eigene, gegen den aktuellen PROD-Livebestand geprüfte Migration erforderlich.


- **AP02-Prüfvertiefung (20.11.2026):** DEV read-only bestätigt: ein Superadmin, eine direkte Vereinsmitgliedschaft, eine `club_admin`-Rolle, eine Teamrolle (`trainer`) und eine Mannschaftsmitgliedschaft. Der Vereinskontext ist ausgewählt, ein Teamkontext aktuell nicht. In PROD ist die zusätzliche Teamrolle `admin`. `club_member_roles.user_id` referenziert `club_members.user_id` mit `ON DELETE CASCADE`; keine benutzerdefinierten Trigger auf diesen beiden Tabellen.
- **Zentrale Teamkontext-Härtung ergänzt:** `public.is_team_admin(uuid)` prüft Superadmins vorrangig über den ausgewählten Mannschaftskontext; eine zusätzlich gespeicherte Teamrolle (DEV: `trainer`; PROD: `admin`) wird nicht verändert und begründet keinen kontextunabhängigen Zugriff. Die DEV-Ausgangsdefinition wird per MD5-Preflight geschützt. Die Rollback-Datei stellt die vorherige Funktionsdefinition wieder her.
- **Erweiterte Preflight-Gates:** exakte DEV-Ausgangsdefinitionen für `can_manage_club_context(uuid)` und `is_team_admin(uuid)`, erwartete FK-Struktur und Abwesenheit benutzerdefinierter Trigger werden vor jeder Änderung geprüft.


### AP02 – Ausschluss des Vereinskontext-Bypasses bei Teamverwaltungs-RPCs (20.11.2026)

- **Status:** Korrektur in Migration, Rollback und AP02-Dokumentation auf `develop`; nicht ausgeführt.
- **DEV-Live-Befund:** `admin_add_team_role` und `admin_remove_team_role` enthielten neben der Teamadmin-Prüfung eine alternative Berechtigung über `can_manage_club_context(v_club_id)`. Damit hätte ein Superadmin mit ausgewähltem Vereinskontext Teamverwaltungsrechte ohne ausgewählten Mannschaftskontext erhalten können.
- **Korrektur:** Vereinskontext-Alternative bleibt für reguläre Nicht-Superadmin-Vereinsadmins erhalten, wird aber bei Superadmins ausgeschlossen. Superadmins benötigen für diese Funktionen den ausgewählten Mannschaftskontext.
- **Validierungsgates:** Migration prüft die exakten DEV-Ausgangsdefinitionen von `is_team_admin(uuid)` und `can_manage_club_context(uuid)` per MD5 sowie FK-/Trigger-Struktur; Postflight prüft den Ausschluss des Superadmin-Vereinskontext-Bypasses in beiden Teamverwaltungs-RPCs.
- **Umfang:** neun gezielte Ersetzungen/Wiederherstellungen in sieben RPC-Definitionen sowie zentrale Kontextfunktionen. Rollback stellt die ursprünglichen Bedingungen wieder her.
- **Sicherheitsgrenze:** keine SQL-Ausführung, keine Rollen-/Mitgliedschaftsänderung, keine PROD-Änderung. Die separate Freigabe zur DEV-Ausführung bleibt erforderlich.


- **AP02-Prüfvertiefung (20.11.2026):** DEV read-only bestätigt: ein Superadmin, eine direkte Vereinsmitgliedschaft, eine `club_admin`-Rolle, eine zusätzliche `trainer`-Teamrolle und eine Mannschaftsmitgliedschaft. Abweichend davon wurde im PROD-Livebestand eine zusätzliche `admin`-Teamrolle festgestellt. Die Migration erhält die jeweilige vorhandene Teamrolle unverändert; sie setzt keine bestimmte Teamrolle voraus. `club_member_roles.user_id` referenziert `club_members.user_id` mit `ON DELETE CASCADE`; keine benutzerdefinierten Trigger auf diesen beiden Tabellen.
- **Zentrale Teamadmin-Härtung ergänzt:** `public.is_team_admin(uuid)` prüft Superadmins vorrangig über den ausgewählten Mannschaftskontext; die zusätzliche gespeicherte Teamadmin-Rolle ist kein Kontext-Bypass. Die Vereinsadmin-Alternative in `admin_add_team_role` und `admin_remove_team_role` ist für Superadmins ausdrücklich ausgeschlossen. Migration und Rollback enthalten neun gezielte Berechtigungstext-Ersetzungen/-rücksetzungen innerhalb von sieben RPCs.
- **Erweiterte Preflight-Gates:** exakte DEV-Ausgangsdefinitionen für `can_manage_club_context(uuid)` und `is_team_admin(uuid)`, erwartete FK-Struktur und Abwesenheit benutzerdefinierter Trigger werden vor jeder Änderung geprüft.


- **DEV-Kontextstatus (read-only, 20.11.2026):** Superadmin hat aktuell einen ausgewählten Vereinskontext, aber keinen ausgewählten Mannschaftskontext. Die gespeicherte zusätzliche Teamrolle ist in DEV `trainer`; in PROD wurde zuvor `admin` festgestellt. Die Migration erhält beide Umgebungsbestände unverändert. Die teambezogenen Admin-RPCs verlangen für Superadmins ausdrücklich den ausgewählten Mannschaftskontext.


- **Statische Paketprüfung (20.11.2026):** Migration und Rollback haben jeweils genau einen BEGIN-/COMMIT-Rahmen und ausgeglichene Dollar-Quote-Delimiter. Alle neun Berechtigungstext-Ersetzungen und ihre Rücksetzungsregeln wurden gegen die aktuellen DEV-Funktionsdefinitionen abgeglichen. Die Migration enthält keine DELETE-Anweisung für `team_members` oder `team_member_roles`; der Snapshot bleibt nach erfolgreicher Migration erhalten. Eine formale PostgreSQL-/PLpgSQL-Parse- bzw. Transaktionssimulation ist noch offen. Keine Migration ausgeführt.
- **DEV-Migrationsledger:** Die AP02-Korrekturmigration ist nicht eingetragen; der letzte vorhandene Stand bleibt IMG-SEC-03 vom 19.11.2026.


- **Rollback zusätzlich gehärtet:** Vor der Wiederherstellung muss die globale Superadmin-Rolle unverändert bestehen; die zentralen AP02-Kontextfunktionen müssen weiterhin dem erwarteten gehärteten Zustand entsprechen. Nach dem Restore werden alle Vereinsrollen mit dem gesicherten Snapshot verglichen, bevor das Backup-Schema entfernt wird.


### AP02 – vollständige statische Live-Definitionsprüfung (20.11.2026)

- **Status:** read-only Prüfung abgeschlossen; Paket korrigiert und dokumentiert; nicht ausgeführt.
- **Abgleich:** alle neun erwarteten Berechtigungsausdrücke wurden gegen sieben aktuelle DEV-RPC-Definitionen geprüft. Jeder alte Ausdruck kommt exakt einmal vor. Die MD5-Ausgangswerte der beiden zentralen Kontextfunktionen stimmen mit den Migration-Preflight-Gates überein.
- **Funktionssicherheit:** SECURITY DEFINER, Owner, search_path und ACL der sieben betroffenen RPCs wurden read-only erfasst. Die Ersetzungen arbeiten auf `pg_get_functiondef` mit `CREATE OR REPLACE`; keine separaten GRANT-/REVOKE-Änderungen sind vorgesehen.
- **Zusätzliche Härtung:** Migration und Rollback brechen ab, wenn ein erwarteter alter Ausdruck nicht exakt einmal vorkommt oder der Zielausdruck bereits vorhanden ist.
- **Rollback-Korrektur:** falsches Literal `CASE WHEN` im Rollback-Preflight ersetzt durch Prüfungen auf die tatsächliche Funktionsausgabe `WHEN public.is_super_admin() THEN EXISTS` und `ELSE EXISTS`.
- **Datenbestand:** erneute read-only-Prüfung bestätigt unveränderten DEV-Bestand; keine SQL-Ausführung.
- **Offen:** keine echte PL/pgSQL-Parser-/Ausführungssimulation, keine Rollenmatrix-Praxistests, keine Transaktionssimulation, keine Rollback-Simulation. Diese Punkte benötigen kontrollierte Ausführung und bleiben Voraussetzung für die separate DEV-Ausführungsfreigabe.


### AP02 – kontrollierte DEV-Transaktionssimulation bestanden (20.11.2026)

- **Umgebung:** Supabase DEV, PostgreSQL 17.6.
- **Ablauf:** tatsächliche AP02-Migration, Berechtigungs-/Rollenmatrix, tatsächliches Rollback in derselben expliziten Transaktion; abschließendes `ROLLBACK`.
- **Superadmin:** ohne Vereinskontext kein Vereinszugriff; mit Vereinskontext ohne Teamkontext Vereinsverwaltung zulässig, Teamadmin-/Teamverwaltungs-RPCs verweigert; mit passendem Teamkontext Teamverwaltungszugriff zulässig.
- **RPC-Matrix:** `admin_add_team_role`, `admin_remove_team_role`, `admin_update_member_profile`, `admin_set_trainer_label`, `get_team_trainers`, `get_team_trainers_v2`, `get_team_role_change_log) mit erwarteten Denials bzw. positiven Pfaden geprüft.
- **Regulärer Vereinsadmin:** Vereinskontext und bisheriger Vereinsadmin-Fallback für Teamrollen hinzufügen/entfernen blieben funktionsfähig.
- **Nicht-Admin:** Vereins- und Teamrollenverwaltung wurde verweigert.
- **Rollenbestand:** die zusätzliche Superadmin-Teamrolle `trainer` blieb erhalten. Temporäre Teständerungen an einer anderen Teammitgliedschaft wurden innerhalb der Transaktion zurückgerollt.
- **Rollback:** direkte Vereinsmitgliedschaft und `club_admin`-Rolle wiederhergestellt; Backup-Schema entfernt; Teamrolle unverändert.
- **Nachkontrolle:** DEV-Bestand entspricht dem Ausgangsstand; keine temporären Testwerte, kein Backup-Schema; zentrale Funktions-MD5-Werte entsprechen dem geprüften Ausgangsstand.
- **Paketfehler während der Simulation behoben:** Rollback-CASE-Preflight und Teilstring-Erkennung im Rollback-Ersetzungscheck korrigiert; erneute vollständige Simulation erfolgreich.
- **Status:** kontrollierte Simulation bestanden; Migration nicht dauerhaft ausgeführt; PROD unverändert. Separate Freigabe zur tatsächlichen DEV-Migration weiterhin erforderlich.


### AP02 – dauerhafte DEV-Migration erfolgreich (20.11.2026)

- **Freigabe:** separate Nutzerfreigabe erteilt.
- **Projekt:** Jugendmannschaft DEV, PostgreSQL 17.6.
- **Supabase-Version:** `20261120212557`; Name `ap02_superadmin_context_hardening_dev`.
- **Ergebnis:** Migration erfolgreich angewendet und in Supabase-Migrationshistorie registriert.
- **Datenbestand:** Superadmin weiterhin 1; direkte Vereinsmitgliedschaft und Vereinsrollen 0; bestehende Teamrolle `trainer` und Teammitgliedschaft jeweils 1; kein ausgewählter Mannschaftskontext.
- **Backup:** privates Schema vorhanden, genau ein Sicherungsdatensatz. `anon`, `authenticated` und `service_role` besitzen weder Schema-USAGE noch SELECT auf die Backup-Tabelle; RLS aktiviert und keine Policies.
- **Funktionspostflight:** zentrale Kontextfunktionen aktualisiert; Vereinsadmin-Fallback für Nicht-Superadmins in den Teamrollen-RPCs erhalten.
- **Security Advisor:** INFO `rls_enabled_no_policy` auf der absichtlich nicht zugänglichen privaten Backup-Tabelle; außerdem 56 SECURITY-DEFINER-Funktionen mit authenticated EXECUTE und deaktivierte Leaked-Password-Protection als separate, nicht durch AP02 behobene Befunde.
- **Dateiabgleich:** GitHub-Migrationsdatei auf tatsächliche Supabase-Version `20261120212557` umgestellt; vorbereitende Datei mit vorläufiger Versionsnummer entfernt.
- **PROD:** unverändert.
- **Nächster Schritt:** DEV-Frontend-Praxistest mit Superadmin-, Vereins- und Mannschaftskontext; noch keine PROD-Freigabe.


### AP02 DEV-Anwendungstest – positive Rückmeldung (20.11.2026)

- Nutzer hat den Praxistest in der DEV-Anwendung durchgeführt und bestätigt: „Ja scheint zu klappen“.
- Status: **DEV-Praxistest vorläufig bestanden**; die Rückmeldung ist positiv, aber die einzelnen Testschritte wurden nicht separat protokolliert.
- Zusammen mit der erfolgreich angewendeten Migration und dem Datenbank-Postflight ist AP02 auf DEV fachlich und technisch vorläufig abgeschlossen.
- **PROD bleibt unverändert.** Nächster Schritt ist ausschließlich die read-only Bestandsaufnahme in PROD und die Erstellung eines eigenständigen PROD-Migrations-/Rollbackpakets. Separate Freigabe vor jeder PROD-Ausführung erforderlich.


### AP02 – PROD-Liveprüfung und PROD-spezifisches Releasepaket vorbereitet (20.11.2026)

- **Umgebung:** Supabase PROD `qdugtpzgefpswnnqbusd`, aktiv, PostgreSQL 17.6. Nur Read-only-Liveabfragen.
- **Bestand:** ein Superadmin, eine direkte Vereinsmitgliedschaft, eine `club_admin`-Rolle, eine Teamrolle `admin`, eine Teammitgliedschaft `admin`; je ein ausgewählter Vereins- und Mannschaftskontext.
- **Bereits korrekt:** `is_team_admin(uuid)` ist in PROD bereits CASE-/Teamkontext-gebunden (MD5 `f983aaebc7db5fcbb9284ffacc280b2c`) und wird nicht erneut verändert. `get_super_admin_clubs()` ist bereits vorhanden (Migration `20261115151239`).
- **Noch offen:** `can_manage_club_context(uuid)` und neun Berechtigungsausdrücke in sieben Verwaltungs-/Lese-RPCs. Alle neun alten Ausdrücke wurden exakt einmal in den Live-Definitionen gefunden; die PROD-spezifischen MD5-Preflight-Werte stimmen.
- **Struktur:** genau ein FK verweist auf `club_members`; `club_member_roles.user_id` hat `ON DELETE CASCADE`; keine benutzerdefinierten Trigger auf den beiden Vereinsmitgliedschaftstabellen.
- **Paket auf develop:** `supabase/migrations/20261120221618_ap02_superadmin_context_hardening_prod.sql` und `supabase/rollback/20261120221618_ap02_superadmin_context_hardening_rollback_prod.sql`. Das PROD-Rollback schützt zusätzlich vor zwischenzeitlichen Änderungen der Teamrollen/-mitgliedschaften.
- **Status:** vorbereitet und statisch geprüft, nicht ausgeführt. Keine PROD-Daten, Funktionen oder Migrationseinträge verändert. Separate ausdrückliche PROD-Freigabe bleibt erforderlich.


### AP02 PROD – unabhängiger SQL-Review ergänzt (20.11.2026)

- Die PROD-Migration und das Rollback sind vollständig transaktional mit `BEGIN`/`COMMIT` geklammert.
- Der Preflight prüft zusätzlich den konkreten Check-Constraint `club_member_roles_role_check` (nur `club_admin`) sowie die bereits bestätigten PK-/FK-Annahmen.
- Read-only Constraint-Abgleich: `club_members(user_id)` ist Primärschlüssel; `club_member_roles(user_id, role)` ist Primärschlüssel; FK `club_member_roles.user_id -> club_members.user_id ON DELETE CASCADE`.
- Die Migration löscht ausschließlich den direkten Datensatz aus `club_members`; Teamrollen und Teammitgliedschaften werden weder gelöscht noch aktualisiert.
- Die aktuelle PROD-Rollen-/Mitgliedschafts-Stichprobe bleibt unverändert: 1 Superadmin, 1 direkte Vereinsmitgliedschaft, 1 Vereinsadmin-Rolle, 1 Teamrolle `admin`, 1 Teammitgliedschaft `admin`; Backup-Schema existiert nicht.
- **Keine Ausführung:** Der Review und alle Live-Abfragen waren read-only. PROD bleibt unverändert und gesperrt bis zur separaten ausdrücklichen Freigabe.


### AP02 PROD – abschließender SQL-/Rollback-Review (20.11.2026)

- Statischer unabhängiger Review der PROD-Migration und des Rollbacks abgeschlossen; kein weiterer statischer Blocker festgestellt.
- Migration und Rollback vollständig transaktional (`BEGIN`/`COMMIT`).
- Neun PROD-Hash-Gates, neun dynamische Funktionsersetzungen, Teamrollen-Schutz und Rollback-Drift-Guards geprüft.
- Nur `club_members` wird gelöscht; keine Änderung an `team_members` oder `team_member_roles`.
- Primärschlüssel, FK CASCADE, `club_admin`-Check-Constraint, Funktionsowner und EXECUTE-ACLs read-only geprüft.
- PROD-Migrationsledger zuletzt `20261118105730`; AP02-Version `20261120221618` liegt danach und ist nicht registriert.
- Keine Ausführungssimulation oder Datenbankänderung auf PROD. Paket ist bereit zur separaten ausdrücklichen PROD-Freigabe.


### AP02 PROD – Migration ausgeführt und Postflight bestanden (20.11.2026)

- Ausdrückliche Nutzerfreigabe erteilt.
- Supabase PROD (`qdugtpzgefpswnnqbusd`) Migration `ap02_superadmin_context_hardening_prod` erfolgreich angewendet.
- Tatsächliche Supabase-Version: `20261120221618`; Migrationshistorie bestätigt Eintrag.
- Postflight: 1 globaler Superadmin; 0 direkte Vereinsmitgliedschaften; 0 direkte Vereinsrollen; bestehende Teamrolle `admin` und Teammitgliedschaft `admin` erhalten; privates Backup mit genau einem Datensatz und ursprünglicher `club_admin`-Rolle; RLS aktiv; kein Schema-USAGE/SELECT für anon/authenticated/service_role.
- Alle geprüften Kontext-RPCs aktiv gehärtet; `is_team_admin(uuid)`-Hash unverändert.
- GitHub-Migrations- und Rollback-Dateien auf Supabase-Version `20261120221618` umbenannt.
- **PROD-Datenbankmigration erfolgreich.** Frontend-Praxistest noch ausstehend; keine Rollback-Ausführung.


## IMG-SEC PROD – 20.11.2026 – Teilrelease (01a, 01b, 02)

Zielprojekt: Supabase PROD `qdugtpzgefpswnnqbusd`. Ausführung erfolgte mit dem dokumentierten Supabase-Migrationsmechanismus nach Nutzerfreigabe. Die tatsächlichen Ledger-Versionen:
- `20261120224346` – `img_sec_01_private_player_photo_storage_v1_0_0_prod`
- `20261120224359` – `img_sec_01_harden_private_policy_helpers_prod`
- `20261120224402` – `img_sec_02_profile_avatar_hardening_v1_0_0_prod`

Postflight erfolgreich: `photo_path` ergänzt; bestehende Spieler-/Legacy-Daten unverändert (39 Spieler, 0 `photo_path`, 0 `photo_data`); privater `player-photos`-Bucket mit 2 MiB und JPEG/PNG/WebP; Storage-Policies, private Helper und Profilbild-Trigger geprüft. IMG-SEC-03 (Privatstellung von `profile-avatars` und `club-assets`) ist noch offen und erfolgt erst nach Gate-C-Funktionstest. Frontend-Deployment: gezielte Übernahme der getesteten `index.html` nach `main`, Commit `af27aed00d5776e72ab0234b98882bd155449b30`, Blob-SHA `cc2ff9534d3847e9e9c343f3da2b741c865c5b9c`. Kein Branch-Merge. Das bekannte alte Logoobjekt war bei erneuter Prüfung bereits nicht mehr vorhanden; kein Storage-Delete und kein DB-UPDATE vorgenommen. Kein kostenpflichtiges Backup (Free-Tier; Nutzerentscheidung).


### IMG-SEC PROD – letzte Migration IMG-SEC-03 erfolgreich (20.11.2026)

- Zielprojekt: Supabase PROD `qdugtpzgefpswnnqbusd`.
- Ausführung nach ausdrücklicher Nutzerfreigabe mit Supabase-Migrationsmechanismus.
- Ledger-Version `20261120230220`; Name `img_sec_03_private_profile_and_club_asset_buckets_prod`.
- Preflight und transaktionaler Cutover erfolgreich.
- Postflight: `player-photos`, `profile-avatars` und `club-assets` jeweils privat (`public=false`); alle drei mit 2 MiB und JPEG/PNG/WebP.
- Keine Storage-Objekte oder fachlichen Datensätze gelöscht/geändert.
- IMG-SEC SQL-Release 01a/01b/02/03 vollständig in PROD.
- Bild-Praxistest wartet auf den sauberen regulären PROD-Deploy-Workflow. Direkter Frontend-Commit auf `main` war außerhalb des vereinbarten Prozesses; keine weiteren direkten Änderungen an `main`. Workflow-Abgleich und Veröffentlichung aus `develop` werden als nächster Arbeitsschritt vorbereitet.


## IMG-SEC – abschließender PROD-Deploy und Praxistest (21.11.2026)

- Der Nutzer hat bestätigt, dass der reguläre PROD-Deploy-Workflow erfolgreich durchgelaufen ist. Die Veröffentlichung erfolgte damit über den vorgesehenen Workflow; keine weitere direkte Änderung an `main`.
- Nach dem Deploy wurde das Profilbild in PROD geprüft: Anzeige sowie Bearbeiten/Speichern funktionieren laut Nutzer („Klappt“).
- Anschließend wurden Spielerfotos und Vereinslogo geprüft. Der Nutzer bestätigte auch diese abschließende Prüfung mit „Passt“.
- Damit sind die vom Nutzer bestätigten Bild-Funktionstests nach dem PROD-Deploy erfolgreich: Profilbild, Spielerfotos und Vereinslogo.
- Zusammen mit den erfolgreichen IMG-SEC-01a/01b/02/03-Migrationen und dem Postflight (alle drei Buckets privat) ist IMG-SEC PROD fachlich und funktional abgeschlossen.
- Keine weiteren SQL-, Storage- oder Frontend-Änderungen im Rahmen dieser Abschlussprüfung vorgenommen.


## AP-BR02 – Receipt-/Attempt-Grundlage DEV – 04.12.2026

- Ziel: Supabase DEV `pzazqvvoruqnqhcorbwx`.
- Migration-Name: `ap_br02_restore_receipt_attempt_foundation_dev`.
- Supabase-Ledger-Version: **`20261204145315`** (Migration erfolgreich registriert).
- Ergebnis: Schema `ap_br02_private`, Tabellen `restore_receipts` und `restore_attempts` erfolgreich angelegt.
- Postflight: beide Tabellen vorhanden, 0 Zeilen; RLS=true, FORCE RLS=true; 0 Policies; Schema-USAGE und Tabellenzugriff für anon/authenticated/service_role jeweils false.
- Die Tabellen enthalten die Receipt-Bindung (Actor, Team, optionaler Vereinskontext, Paket-/Preview-/Ziel-Fingerprint, bestätigte Skip-Konflikte, Versionen, TTL/Status) und die erfolgreiche Attempt-Bindung (Attempt-ID, Receipt/Preview, Actor/Team/Fingerprints, Ergebnis und Zähler).
- Keine Receipt-/Attempt-Daten erzeugt. Keine fachlichen Daten verändert. Keine RPC oder Edge Function erstellt/deployed.
- Rollback-Skript liegt bereit; nicht ausgeführt.
- PROD unverändert. Separate Freigabe für spätere PROD-Migration erforderlich.
- Detaillierter Nachweis: `docs/AP_BR02_RECEIPT_ATTEMPT_FOUNDATION_DEV_2026-12-04.md`.


## AP-BR02 – Receipt-Erstellungs-RPC V1 vorbereitet – 04.12.2026

- Migration: `supabase/migrations/20261204160000_ap_br02_restore_receipt_issue_rpc_v1.sql`.
- Rollback: `supabase/rollback/20261204160000_ap_br02_restore_receipt_issue_rpc_v1_rollback.sql`.
- DEV-Ziel vorgesehen: `pzazqvvoruqnqhcorbwx`; **nicht ausgeführt**, keine Supabase-Ledger-Version.
- Implementierung: private SECURITY DEFINER-Funktion und öffentlicher PostgREST-Wrapper; Actor aus `auth.uid()`; Berechtigungsprüfung Teamadmin bzw. Vereinsadmin mit bestätigtem Clubkontext.
- Wrapper EXECUTE nur für `authenticated`; private Implementierung ohne API-EXECUTE-Grant.
- TTL 15 Minuten aus einem Transaktionszeitpunkt; identische aktive Receipts werden wiederverwendet.
- Fail-closed: Skip-Konfliktliste muss leer sein, bis stabile serverseitige Conflict-IDs vorhanden sind.
- Statischer Deno-Test und CI-Schritt ergänzt; CI-Ergebnis noch offen.
- Keine SQL-Ausführung, keine Receipt-Daten, keine Edge-Function-Änderung oder Deploy; PROD unverändert.
- Fingerprints sind noch nicht serverseitig durch den Preview-Handler erzeugt; Apply muss sie unabhängig neu berechnen.
- Statusnachweis: `docs/AP_BR02_RESTORE_STATUS_HANDOFF_2026-11-28.md`, RS05.32.


### DB-MIG-2026-APBR02-RS0532 – Receipt-Ausgabe-RPC V1 (Vorbereitung, nicht ausgeführt)

- **Ausführungsdatensatz:** DEV – Vorbereitung / keine SQL-Ausführung
- **Datum:** 04.12.2026
- **Umgebung:** Supabase DEV `pzazqvvoruqnqhcorbwx`
- **Ausführungsweg:** keiner; SQL liegt ausschließlich versioniert auf `develop`
- **Zweck:** Kurzlebigen, authentifizierten Preview-Receipt für den späteren Restore-Apply ausgeben bzw. einen identischen gültigen Receipt wiederverwenden.
- **Betroffene Objekte:** `ap_br02_private.issue_restore_preview_receipt_v1`; öffentlicher Wrapper `public.ap_br02_issue_restore_preview_receipt_v1`; keine Tabellen-/Fachdatenänderung durch die RPC.
- **Freigabe/Ausführender:** Keine Ausführungsfreigabe erteilt oder benötigt; Vorbereitung und statische Prüfung בלבד.
- **Status:** **Geplant / Nicht ausgeführt**.
- **Versionierte SQL-Quelle:** `supabase/migrations/20261204160000_ap_br02_restore_receipt_issue_rpc_v1.sql`
- **GitHub-Commit der SQL-Korrektur:** `ab641698a78ee50bca2a9ab19021c7cbbaa52d06` (kanonischer Club-Anker); zusätzliche Versionshärtung: `710c6fa05a8afee8629443acba38074c600f6f53`.
- **Rollback:** `supabase/rollback/20261204160000_ap_br02_restore_receipt_issue_rpc_v1_rollback.sql` (nicht ausgeführt).
- **Ergebnis:** Keine Datenbankänderung; keine Receipt-Datensätze; keine Fachdaten-Writes.
- **Verifikation:** Statischer Deno-Vertragstest in CI Run #113 erfolgreich; prüft Quelltextmerkmale, keine PostgreSQL-Syntax oder Laufzeit. Read-only Prüfung der bestehenden Constraints zeigte den zusammengesetzten Unique-Key ohne `selected_club_id`.
- **Korrektur:** Die RPC normalisiert den gespeicherten `selected_club_id` auf die serverseitig aufgelöste `teams.club_id` für alle Team-Receipts. Lookup, Insert und Antwort verwenden denselben kanonischen Wert. Eingehender Clubkontext wird weiterhin für die Clubadmin-Autorisierung geprüft.
- **CI:** `AP-BR02 Preview Handler Check` Run #113 erfolgreich; DEV-Web-Deploy Run #2084 erfolgreich (nur Web-App, keine Supabase-Edge-Function).
- **Rollback/Wiederherstellung:** Nicht erforderlich, da nicht ausgeführt. Spätere Ausführung/Rücknahme benötigt eigene Freigabe.
- **PROD-Gegenstück:** Nicht ausgeführt / nicht freigegeben.
- **Nächster Schritt:** SQL-Syntax und RPC-Ausführung in DEV kontrolliert validieren; vor jeder schreibenden Ausführung gesonderte Freigabe einholen.


### DB-MIG-2026-APBR02-RS0532 – Abschließender Preflight-Nachtrag (05.12.2026)

- Status: vorbereitet / nicht ausgeführt; keine Ledger-Version.
- DEV-Preflight: PostgreSQL 17.6; teams.id UUID NOT NULL; teams.club_id UUID NULL mit validiertem FK auf clubs(id). Receipt-/Attempt-Spalten, Constraints und Indexe wurden read-only geprüft.
- Berechtigungsgrundlage: is_team_admin(uuid) und can_manage_club_context(uuid) vorhanden; SECURITY DEFINER, Owner postgres, fester search_path. Teamadmin-Aufruf ist der einparametrige, auth.uid()-gebundene Overload.
- Tabellenschutz: RLS + FORCE RLS, keine Policies und keine API-Tabellenrechte auf beiden privaten Control-Tabellen.
- SQL-Härtung vor Ausführung: private Funktion nun CREATE FUNCTION (kein stilles Ersetzen vorhandener Funktion); EXECUTE-Revoke ausdrücklich von PUBLIC, anon, authenticated und service_role. Öffentlicher Wrapper CREATE FUNCTION, EXECUTE nur authenticated.
- CI: Run #115 erfolgreich, einschließlich statischem Receipt-Migrationstest; DEV-Web-Deploy Run #2091 erfolgreich (nur Web-App).
- Wichtig: Keine PostgreSQL-Ausführung der Receipt-Migration, kein RPC-Live-Test, keine Receipt-Datensätze, keine Fachdatenänderung. CI beweist keine SQL-Laufzeit-/Parser-Ausführbarkeit.
- Quelle: supabase/migrations/20261204160000_ap_br02_restore_receipt_issue_rpc_v1.sql; Rollback supabase/rollback/20261204160000_ap_br02_restore_receipt_issue_rpc_v1_rollback.sql.
- SQL-Härtungs-Commit: 5bd96211522ef2a9c6986dc1448f0fc3e9925085; Test-Commit c8bcf892c5b8eb5c50cfd08197e977cb5d849cc6.
- Nächster Schritt: separate Freigabe zur DEV-Migration; danach Postflight mit pg_get_functiondef, proacl, proconfig, Tabellenrechte und authentifizierten Positiv-/Negativtests. Kein Apply/Restore.


### DB-MIG-2026-APBR02-RS0532 – Spaltenkommentar-Abgleich (05.12.2026)

- Versionierte SQL-Quelle ergänzt um COMMENT ON COLUMN für ap_br02_private.restore_receipts.selected_club_id.
- Neuer Kommentar beschreibt den kanonischen Anker aus teams.club_id für jeden Team-Receipt und die unabhängige Validierung des vom Aufrufer gewählten Clubkontexts bei Vereinsadmin-Autorisierung.
- Keine Tabellen-/Constraint-Änderung; reine Objektbeschreibung innerhalb derselben noch nicht ausgeführten RPC-Migration.
- Statischer Regressionstest ergänzt; CI Run #117 erfolgreich. DEV-Web-Deploy Run #2095 erfolgreich (nur Web-App).
- SQL weiterhin nicht ausgeführt; keine DB-Änderung, keine RPC, keine Receipt-Daten, PROD unverändert.
- SQL-Commit: 2f0c72b40404fc06eb0e4272b2d93df079e8a307; Test-Commit: 3e9e06687e8c31f76ccf76f18bb5ca36a11540ba.


### DB-MIG-2026-APBR02-RS0532 – DEV-Ausführung Receipt-Issue-RPC V1 (05.12.2026)

- Umgebung: Supabase DEV pzazqvvoruqnqhcorbwx; PROD nicht berührt.
- Migration: 20261205045216_ap_br02_restore_receipt_issue_rpc_v1 (Dateiversion auf develop: supabase/migrations/20261204160000_ap_br02_restore_receipt_issue_rpc_v1.sql).
- Ausführung: über Supabase Migration API; Ergebnis success: true.
- DB-Migrationsledger: Version 20261205045216, Name ap_br02_restore_receipt_issue_rpc_v1 ist registriert.
- Angelegte Funktionen: ap_br02_private.issue_restore_preview_receipt_v1(uuid,uuid,text,text,text,jsonb,text,integer,integer) und public.ap_br02_issue_restore_preview_receipt_v1(uuid,uuid,text,text,text,jsonb,text,integer,integer).
- Postflight: beide Funktionen vorhanden; SECURITY DEFINER=true, Owner postgres, search_path=pg_catalog, public, ap_br02_private, auth. ACL private: ausschließlich postgres EXECUTE. ACL Wrapper: postgres und authenticated EXECUTE. Kein EXECUTE für PUBLIC, anon oder service_role.
- Control-Tabellen: RLS + FORCE RLS weiterhin aktiv. restore_receipts = 0 Zeilen; restore_attempts = 0 Zeilen.
- Spaltenkommentar: selected_club_id enthält den kanonischen Team-Club-Anker, Kommentar erfolgreich ausgelesen.
- Keine Fachdatenänderung. Keine Receipt-Datensätze angelegt. Kein Restore/Apply ausgeführt.
- Rollback-Datei: supabase/rollback/20261204160000_ap_br02_restore_receipt_issue_rpc_v1_rollback.sql; nicht ausgeführt. Rücknahme nur nach separater Freigabe und Prüfung, dass kein aufrufender Edge Handler aktiv ist.
- Einschränkung: Authentifizierte Positiv-/Negativ-Aufrufe der RPC wurden in diesem Schritt noch nicht durchgeführt. Der DB-Postflight belegt Existenz, Sicherheitsattribute und ACL, aber noch keinen End-to-End-Aufruf mit echten Benutzer-JWTs.
- Nächster Schritt: authentifizierte Positiv-/Negativtests für Teamadmin und Vereinsadmin, danach Receipt-Reuse/TTL. Kein Apply/Restore.


### DB-MIG-2026-APBR02-RS0532 – Receipt-RPC Funktionsprobe (05.12.2026)

- Testmodus: kontrollierte PostgreSQL-Transaktionen mit SET LOCAL ROLE authenticated und gesetzten request.jwt.claim.sub / request.jwt.claims; kein echter signierter Benutzer-JWT und kein HTTP/PostgREST-End-to-End-Test.
- Positivprobe Teamadmin: Receipt-Ausgabe erfolgreich, Ablaufzeit 15 Minuten, selected_club_id wurde aus teams.club_id aufgelöst.
- Idempotenzprobe: zwei identische RPC-Aufrufe innerhalb derselben Transaktion lieferten dieselbe preview_id; zweiter Aufruf meldete reused=true.
- Negativprobe fremde Mannschaft: RESTORE_RECEIPT_SCOPE_DENIED wie erwartet.
- Negativprobe ohne Auth-Claim: RESTORE_RECEIPT_AUTH_REQUIRED wie erwartet.
- Wiederholungs-/Positivproben wurden jeweils mit ROLLBACK beendet. Postflight danach: restore_receipts=0 und restore_attempts=0.
- Vereinsadmin-Positivprobe nicht möglich: DEV-Abfrage ergab derzeit 0 club_admin-Kandidaten. Daher kein positiver Vereinsadmin-Nachweis.
- Echte JWT-Integration über die Edge Function / PostgREST bleibt offen. Keine persistenten Receipt-Daten, keine Fachdatenänderung, kein Apply/Restore, PROD unverändert.


### DB-MIG-2026-APBR02-RS06 – Atomarer Restore Apply V1 (nur Quelle auf develop)

- **Ausführungsdatensatz:** DEV – geplant, nicht ausgeführt
- **Datum/Uhrzeit (mit Zeitzone):** 06.12.2026, Vorbereitung; keine Datenbankausführung
- **Umgebung:** Supabase DEV – Projekt `pzazqvvoruqnqhcorbwx`
- **Ausführungsweg:** Noch keiner; SQL-Datei ausschließlich in GitHub `develop` angelegt
- **Anlass/Zweck:** Transaktionale Anwendung eines bestätigten, receipt-gebundenen Restore-Plans für die sechs V1-Core-Tabellen
- **Betroffene Objekte (geplant):** `ap_br02_private.restore_receipts.restore_plan`; private/public RPCs `issue_restore_preview_receipt_v2`, `get_restore_attempt_result_v1`, `apply_restore_preview_receipt_v1); öffentliche Wrapper mit Service-Role-Beschränkung
- **Freigabe:** Nutzer hat die Umsetzung auf `develop` beauftragt. Keine Freigabe zur Ausführung der SQL-Migration, zum Deploy der Apply-Edge-Function oder zu einem Restore erteilt.
- **Ausführender:** Nicht zutreffend – keine Ausführung
- **Status:** Geplant / Nicht ausgeführt
- **SQL-Quelle:** `supabase/migrations/20261206190000_ap_br02_restore_apply_v1.sql`
- **Guarded Rollback:** `supabase/rollback/20261206190000_ap_br02_restore_apply_v1_rollback.sql`
- **Edge Function Quelle:** `supabase/functions/ap-br02-restore-apply/index.ts`
- **Statische SQL-Tests:** `supabase/functions/ap-br02-restore-apply/restore-apply-sql-contract_test.ts`
- **Workflow:** `.github/workflows/ap-br02-preview-handler-check.yml` erweitert um Typecheck der Apply-Edge-Function und statischen SQL-Vertragstest.
- **Ergebnis / Verifikation:** Noch keine SQL-Ausführung, kein DDL/DML, keine Fachdatenänderung, kein Storage-Zugriff, kein Apply/Restore. CI-Lauf #182 schlug zunächst beim Typecheck der Preview-Rückgabe fehl (`receipt` als `unknown`); Korrektur committed, CI-Lauf #183 gestartet. Der abschließende Status ist separat zu dokumentieren.
- **Verifikationsgrenze:** Statische Tests und Typecheck prüfen nicht die tatsächliche PL/pgSQL-Ausführbarkeit oder Laufzeitrechte. Vor DEV-Ausführung sind vollständiger SQL-Parser-/Migrationstest, RPC-Integrationstest und Security Advisor erforderlich.
- **Rollback/Wiederherstellung:** Guarded Rollback verweigert Rücknahme bei vorhandenen Apply-Attempts oder gespeicherten Restore-Plänen. Es werden keine fachlichen Tabelleninhalte zurückgesetzt.
- **Gegenstück in PROD:** Nicht ausgeführt; PROD unverändert.
- **GitHub:** Branch `develop`; keine PROD-Übernahme.
- **Zusätzliche Hinweise:** Keine Deletes, keine Storage-Writes, keine abhängigen Tabellen/Audit-Tabellen. V1 beschränkt Writes auf `positions`, `players`, `seasons`, `training_series`, `trainings`, `matchdays`. Jede KEEP- und UPDATE-Zeile wird gegen den vollständigen erwarteten Zielzustand unter Row-Lock verglichen. Receipt-Verbrauch, Writes und erfolgreicher Attempt sind für eine einzelne SQL-Transaktion vorgesehen.


**Nachtrag DB-MIG-2026-APBR02-RS06 (06.12.2026):** AP-BR02 Preview Handler Check #184 auf Commit `663fb61d2e6e7c8cd119420b93406eab31cc4f15` erfolgreich; alle Prüfschritte einschließlich Apply-Typecheck und statischem SQL-Vertragstest PASS. DEV-Webdeploy #2233 erfolgreich, jedoch kein Supabase-Edge-Function-Deploy. Der Datenbankstatus bleibt **Nicht ausgeführt**; keine DDL-/DML-Ausführung und keine Datenänderung. Statische CI ersetzt keine PL/pgSQL-/RPC-Laufzeitprüfung.


### DB-MIG-2026-APBR02-RS06 – final DEV-Ausführungsvorbereitung (07.12.2026)

- Umgebung: Supabase DEV `pzazqvvoruqnqhcorbwx`, PostgreSQL 17.6; Projektstatus ACTIVE_HEALTHY.
- Vorab-Ledgerprüfung: Migration `20261206190000_ap_br02_restore_apply_v1` ist noch nicht registriert.
- Tatsächlicher Schemaabgleich: vorhandene Receipt-/Attempt-Spalten, Unique-/FK-/Check-Constraints und die sechs Core-Tabellen wurden gegen die Migration geprüft.
- Zusätzliche Härtung im finalen SQL-Stand:
  - fehlende oder falsch typisierte `restore_plan.rows` werden fail-closed abgewiesen;
  - JSONB-Objekt-/Array-Operationen verwenden defensive Eingaben;
  - Receipt-TTL startet nach der Advisory-Lock-Wartezeit;
  - dynamische UPDATE-Feldprojektion ist deterministisch sortiert.
- Finaler SQL-Blob vor DEV-Ausführung: `25e0d574c442d1901bcead11752f099c68e6abf2`.
- Statische SQL-Tests wurden um die obigen Regressionen erweitert. CI-Status dieses letzten Test-Commits wird separat nachgeprüft; statische Tests ersetzen keinen PostgreSQL-Laufzeittest.
- Nutzerfreigabe zur Anwendung der Migration auf DEV: ausdrücklich erteilt am 07.12.2026.
- Umfang der Freigabe: ausschließlich DDL/RPC-Migration RS06 auf DEV. Kein Edge-Function-Deploy und kein Restore/Apply durch diese Freigabe.
- Erwartete Änderungen: Spalte `restore_plan` an `ap_br02_private.restore_receipts`, dazugehöriger Check-Constraint sowie private Funktionen und service-role-only öffentliche Wrapper für Receipt V2, Attempt Lookup und Apply V1.
- Keine Fachdaten sollen geschrieben oder verändert werden. Keine Löschungen, keine Storage-Writes, keine Änderungen an PROD.
- Rollback: `supabase/rollback/20261206190000_ap_br02_restore_apply_v1_rollback.sql`; nur nach gesonderter Freigabe und Guard-Prüfung.


### DB-MIG-2026-APBR02-RS06 – Syntaxkorrektur und transaktionaler SQL-Probelauf (07.12.2026)

- Erster freigegebener DEV-Migrationsversuch schlug mit PostgreSQL 42601 in der Apply-Funktion bei `IS DISTINCT FROM CASE ... END` fehl.
- Postflight nach Fehler bestätigte vollständigen Rollback: `restore_plan`-Spalte nicht vorhanden; keine RS06-Funktionen/Wrapper angelegt; RS06-Version nicht im Migrationsledger. Keine Fachdatenänderung.
- Ursache: PostgreSQL erwartete eine Klammerung des CASE-Ausdrucks im Vergleich.
- Korrektur in `supabase/migrations/20261206190000_ap_br02_restore_apply_v1.sql`: CASE-Ausdruck wird nun explizit geklammert. SQL-Blob `9a179ecddb21fe9b7ec733cbd44b2a074c1d2f4a`.
- Isolierter Apply-Funktions-Probelauf mit temporärer Spalte und anschließendem ROLLBACK erfolgreich.
- Vollständige RS06-Migration einschließlich aller Funktionen/Wrapper/Grants innerhalb einer Transaktion als Probelauf ausgeführt und explizit zurückgerollt: erfolgreich, keine persistenten Änderungen.
- Regressionstest ergänzt: `supabase/functions/ap-br02-restore-apply/restore-apply-sql-contract_test.ts`; Commit `f86cc7d92540a370ffbea772fd03296bed4a91af`.
- Vollständige Migration wurde danach noch nicht dauerhaft angewendet. Der Nutzer hat die Anwendung auf DEV freigegeben; vor dauerhafter Anwendung wird der korrigierte Stand erneut aus develop gelesen und die CI geprüft.
- Kein Apply/Restore, kein Edge-Function-Deploy, kein Storage-Schreibvorgang, PROD unverändert.


### DB-MIG-2026-APBR02-RS06 – DEV-Migration erfolgreich angewendet (07.12.2026)

- Umgebung: Supabase DEV `pzazqvvoruqnqhcorbwx`.
- Migration: `20261207065513_ap_br02_restore_apply_v1`; Supabase Migration API meldete `success: true`.
- SQL-Quelle: `supabase/migrations/20261206190000_ap_br02_restore_apply_v1.sql`, Blob `9a179ecddb21fe9b7ec733cbd44b2a074c1d2f4a`.
- Vorheriger Syntaxfehler: Der erste Versuch wurde vollständig zurückgerollt. Korrektur: Klammerung des CASE-Ausdrucks in der Statusvalidierung. Isolierter Apply-Funktions-Probelauf und vollständiger transaktionaler DDL-Probelauf danach erfolgreich.
- Postflight bestätigt:
  - Spalte `ap_br02_private.restore_receipts.restore_plan` vorhanden.
  - Drei private Funktionen und drei öffentliche Wrapper vorhanden; Owner postgres, SECURITY DEFINER.
  - Öffentliche Wrapper: EXECUTE nur für `service_role`; kein EXECUTE für `anon` oder `authenticated`.
  - Private Apply-Funktion nicht direkt für anon/authenticated/service_role ausführbar; wird ausschließlich vom service-role-only SECURITY DEFINER-Wrapper intern aufgerufen.
  - Private Receipt-V2- und Attempt-Lookup-Funktionen: EXECUTE nur für `service_role`.
  - Migrationsledger enthält Version `20261207065513`, Name `ap_br02_restore_apply_v1`.
- Receipt-/Attempt-Postflight: 1 vorhandener Receipt-Datensatz aus dem vorangegangenen Preview-Test vom 06.12.2026; Status `issued`, Ablaufzeit 06.12.2026 16:47:05 UTC, somit inzwischen abgelaufen; `restore_plan IS NULL`. Keine Apply-Attempts (0). Dieser Datensatz wurde nicht durch RS06 erzeugt oder verändert.
- Security Advisor: Keine neuen RS06-Wrapper-Funde mit EXECUTE für authenticated. Ein bestehender Hinweis bleibt für den älteren V1-Receipt-Wrapper `public.ap_br02_issue_restore_preview_receipt_v1`, der bereits vor RS06 existierte und authenticated EXECUTE besitzt; nicht Teil dieser Migration.
- Keine Fachdatenänderung, kein Storage-Schreibvorgang, kein Restore/Apply-Aufruf, keine Edge-Function deployed. PROD unverändert.
- Nächster Schritt: Integration der aktualisierten Preview-/Apply-Edge-Functions in DEV, danach kontrollierte RPC-/HTTP-Negativtests und anschließend echter Restore-Test in isoliertem DEV-Zielbestand.

**Nachtrag DB-MIG-2026-APBR02-RS06 (07.12.2026):** Die im vorigen Abschnitt genannten Edge Functions sind in DEV bereitgestellt: `ap-br02-restore-apply` Version 1 und `ap-br02-restore-preview` Version 14 (Receipt V2). Nachweis in `SUPABASE_CHANGELOG.md`, SUPA-2026-003 und SUPA-2026-004. Keine SQL-Ausführung, keine DDL/DML und keine Datenänderung in diesem Schritt; kein Restore/Apply-Aufruf; PROD unverändert.

### DB-DATA-2026-APBR02-RS07 – Isolierte Testkonten und Testmannschaften für Restore-Tests (07.12.2026)

- **Art:** Datenanlage (DML) in DEV, keine Schema-/DDL-Änderung, kein Eintrag im Migrationsledger.
- **Umgebung:** ausschließlich Supabase DEV `pzazqvvoruqnqhcorbwx`. PROD unverändert.
- **Freigabe:** Nutzerfreigabe am 07.12.2026 („Ja, mach das so, zuerst die Netzwerkfreigabe“) für das Anlegen temporärer Testkonten und einer isolierten Testmannschaft für die AP-BR02-Negativtests und den späteren Restore-Test.
- **Ausführung:** eine einzige Transaktion (`begin … commit`) über die Supabase-MCP-Schnittstelle. Passwörter wurden lokal zufällig erzeugt und nur als bcrypt-Hash übertragen; Klartext-Passwörter liegen ausschließlich in einer zugriffsgeschützten Datei der Arbeitssitzung, nicht im Repo, nicht im Chat.
- **Angelegt (Marker „AP-BR02 Restore-Test“, E-Mail-Muster `apbr02-*@example.com`, `raw_user_meta_data.apbr02_test = true`):**
  - `auth.users` + `auth.identities` (Provider `email`, E-Mail bestätigt) für 4 Konten; `public.profiles` automatisch über `handle_new_user`:
    - `apbr02-admin-a@example.com` – `f2793be5-3ed2-4a08-819e-e5a0b6f3e3ee` – Admin + Trainer Mannschaft A
    - `apbr02-trainer-a@example.com` – `07f2f336-60cd-444a-b878-952bfcc75360` – nur Trainer Mannschaft A
    - `apbr02-admin-b@example.com` – `3efda887-c561-4653-b18a-88bb7ee2ad44` – Admin + Trainer Mannschaft B
    - `apbr02-club-admin@example.com` – `ab1260dd-3549-43c3-92fd-2095299b6f0b` – `club_members` + `club_member_roles(club_admin)` im Testverein, keine Mannschaft
  - `clubs`: `a9b20000-0000-4000-8000-000000000001` „AP-BR02 Restore-Test“.
  - `teams`: A `a9b20000-0000-4000-8000-0000000000a1`, B `a9b20000-0000-4000-8000-0000000000b1`.
  - `team_members` (3), `team_member_roles` (5; Trigger `log_team_role_change` erzeugte 5 Einträge in `team_role_change_log` mit `actor_user_id = NULL`).
  - Mannschaft A: 1 Saison (aktiv), 2 Positionen, 3 Spieler, 1 Spieler-Position, 1 Trainingsserie, 2 Trainings, 1 Spieltag. Mannschaft B: 1 Saison (aktiv). Alle Fach-IDs beginnen mit `a9b20000-0000-4000-8000-`.
- **Nicht berührt:** TuS Hoberge, TEST G1–G5 / „KADAssist E05 TESTDATEN“, bestehende Konten, Storage.
- **Verifikation:**
  - Anmeldung aller 4 Konten über DEV-Auth (Passwort-Login): HTTP 200, Benutzer-ID jeweils korrekt.
  - Als jedes Konto per REST-RPC geprüft: `is_team_admin(A)` nur für Admin A true, `is_team_admin(B)` nur für Admin B true, `can_manage_club_context(Testverein)` nur für den Vereinsadmin true; Trainer A überall false.
- **Rückbau (separat freizugeben):** `auth.users` der 4 Konten löschen (kaskadiert `profiles`, `team_members`, `team_member_roles`, `club_members`, `club_member_roles`), danach Teams A/B (kaskadiert Fachdaten) und den Testverein löschen; Restore-Receipts/Attempts der Testmannschaft und `team_role_change_log`-Einträge vorher gesondert prüfen.

**Nachtrag DB-DATA-2026-APBR02-RS07 (07.12.2026, Negativtests):** Durch die Tests entstanden ausschließlich erwartete Nebenschreibvorgänge: 3 Belege in `ap_br02_private.restore_receipts` für Mannschaft A (durch Vorschau-Aufrufe) und eine `user_club_context`-Zeile für `apbr02-club-admin@example.com` (Gegenprobe zu Befund F-RS07-01, über die App-RPC `select_club_context`). 0 Einträge in `restore_attempts`, keine Fachdatenänderung. Ergebnisse im Handoff, Abschnitt RS07.

**Nachtrag DB-DATA-2026-APBR02-RS07 (07.12.2026, Schritt 5 – echter Restore-Test):** Ausschließlich Testmannschaft A (`a9b20000-0000-4000-8000-0000000000a1`). Admin A löschte per REST `players` `…00e3` und `trainings` `…0102`; ein gezielt unvollständiger Apply wurde vollständig zurückgerollt; der anschließende Apply V1 stellte beide Zeilen wieder her (insert 2, delete 0). Folge-Einträge: 1 `restore_attempts`-Zeile, 1 verbrauchter Beleg, weitere ausgestellte Belege für Mannschaft A. Keine anderen Mannschaften berührt, kein Storage, kein PROD. Details: Handoff RS07, Befund F-RS07-02.

**Nachtrag DB-DATA-2026-APBR02-RS07 (08.12.2026, Passwörter der Testkonten neu gesetzt):**
- **Freigabe:** Nutzer am 08.12.2026 („Passwörter setzen“), für die App-Abnahme der Restore-Ansicht (RS08).
- **Anlass:** Die Klartext-Passwörter vom 07.12.2026 existierten nur in der damaligen Arbeitssitzung.
- **Ausführung (DEV `pzazqvvoruqnqhcorbwx`, Supabase-MCP `execute_sql`, ein einzelnes UPDATE):** `auth.users.encrypted_password` und `updated_at` für genau die 4 Testkonten `apbr02-{admin-a,trainer-a,admin-b,club-admin}@example.com`; Bedingung ID **und** E-Mail **und** `raw_user_meta_data.apbr02_test = 'true'`. Ergebnis: 4 Zeilen. Passwörter lokal zufällig erzeugt (26 Zeichen), nur als bcrypt-Hash (`$2a$10$…`) übertragen; Klartext ausschließlich in einer zugriffsgeschützten Datei (Rechte 600) der Arbeitssitzung, nicht im Repo, nicht im Chat.
- **Preflight (nur lesen):** 4 Konten vorhanden, E-Mail bestätigt, Test-Markierung gesetzt.
- **Verifikation:** Passwort-Login aller 4 Konten HTTP 200 mit korrekter Benutzer-ID; Rollenprüfung per RPC unverändert (`is_team_admin` A nur Admin A, B nur Admin B, `can_manage_club_context` nur Vereinsadmin, Trainer A überall false). Nebeneffekt: neue Anmelde-Sitzungen (Refresh-Tokens) der Testkonten.
- **Nicht berührt:** alle anderen Konten, Fachdaten, Schema, Storage, PROD.

### DB-MIG-2026-APBR02-RS07 – Restore Apply V1: Original-Zeitstempel beim Wiederherstellen (Entwurf, 08.12.2026)

- **Status: In DEV ausgeführt am 08.12.2026, 05:18:13 (Europe/Berlin).** PROD: nicht ausgeführt, nicht freigegeben. Freigabe des Nutzers: „Freigabe erteilt.“
- **Anlass:** Befund F-RS07-02 (Handoff RS07). Wiederhergestellte Zeilen erhielten den Restore-Zeitpunkt als `created_at`/`updated_at`; eine spätere Vorschau mit demselben Backup meldete sie als `blocked`/`PROTECTED_FIELD`, und es war kein weiterer Beleg möglich.
- **Lokale Simulation mit dem echten Testbackup:** nur `created_at` übernehmen → Row-Plan sauber, aber Tabellen-Konfliktzähler 2 (kein Beleg). `created_at` **und** `updated_at` übernehmen → keep 10, blocked 0, Konflikte 0. Daher beide Felder.
- **Quelle:** `supabase/migrations/20261208090000_ap_br02_restore_apply_v1_preserve_timestamps.sql` (Blob `2bdacc203e8c0b5dfb6f4cc2cdf5099604625823`); Rollback `supabase/rollback/20261208090000_ap_br02_restore_apply_v1_preserve_timestamps_rollback.sql` (Blob `618ee6adf2bd8d71e60d2d320767a45530dc17c6`).
- **Basis:** Live-Funktion `ap_br02_private.apply_restore_preview_receipt_v1` in DEV am 08.12.2026 per md5 des Funktionskörpers mit dem Repo-Stand von 20261206190000 verglichen: identisch (`adafe5e8…`).
- **Änderung (nur diese Funktion, `CREATE OR REPLACE`, gleiche Signatur, SECURITY DEFINER und search_path, Rechte erneut entzogen wie bisher):**
  - Insert-Allowlists: `created_at` für alle sechs Kern-Tabellen, `updated_at` für alle außer `positions` (hat keine Spalte). UPDATE-Allowlists unverändert.
  - Neue Prüfung `RESTORE_APPLY_INSERT_TIMESTAMP_INVALID`: Zeitstempel muss gültig sein, darf nicht in der Zukunft liegen, `updated_at` nicht vor `created_at`.
  - Keine Tabellen-, RLS-, Daten- oder Storage-Änderung; kein DELETE; Wrapper und Grants unverändert. In DEV verletzt keine bestehende Zeile der sechs Tabellen die neue Regel (Abfrage am 08.12.2026: 0 Treffer).
- **Abwärtskompatibel:** Pläne ohne Zeitstempel (Preview V14) bleiben gültig. Reihenfolge der Einführung: zuerst Migration, dann Preview-Edge-Function (Row-Plan mit Zeitstempeln) deployen.
- **Zugehörige Code-Änderung:** `restore-row-plan.js` (Edge-Function-Kopie und `src/backup/`) projiziert die Zeitstempel und blockiert ungültige mit `BACKUP_TIMESTAMP_INVALID`; `restore-apply-contract.ts` angeglichen.
- **Tests (lokal, alle CI-Schritte):** 134 bestanden, 0 fehlgeschlagen; neu 4 Row-Plan-Tests (inkl. Regression F-RS07-02) und 4 statische SQL-Vertragstests.
- **Preflight (DEV):** Live-Funktionskörper md5 `adafe5e825dcaf59de7df18ded091fa2` (= Repo-Stand 20261206190000), Rechte nur `postgres:EXECUTE`.
- **Probelauf:** Funktionsdefinition und REVOKE in einer Transaktion ausgeführt, danach per absichtlicher Exception zurückgerollt. Innerhalb der Transaktion: md5 `5499201e79422f1d41efd9cd8ff03f11` (= Funktionskörper der Migrationsdatei), Rechte `postgres:EXECUTE`. Danach geprüft: Live-Stand unverändert `adafe5e8…`.
- **Ausführung:** Supabase-MCP `apply_migration`, Name `ap_br02_restore_apply_v1_preserve_timestamps`, Inhalt = Migrationsdatei ohne `BEGIN;`/`COMMIT;` (das Werkzeug kapselt selbst in einer Transaktion). Ledger-Version `20261208041813` (weicht vom Dateinamen `20261208090000` ab, wie bereits bei 20261206190000 → 20261207065513).
- **Postflight:** md5 `5499201e…`, SECURITY DEFINER, search_path `pg_catalog, public, ap_br02_private, auth`, Signatur unverändert, Rechte nur `postgres:EXECUTE`; Wrapper `public.ap_br02_apply_restore_preview_receipt_v1` unverändert `postgres`, `service_role`.
- **Funktionstest (nach Preview V15, SUPA-2026-006) in Testmannschaft A:** Spieler `…00e3` und Training `…0102` per REST gelöscht (Datenverlust simuliert) → Vorschau insert 2 / keep 8 / blocked 2 (nur `teams`, `player_positions` außerhalb V1) → Teilbestätigung 409 `RESTORE_APPLY_ROW_NOT_CONFIRMED`, vollständig zurückgerollt → Restore 200 `succeeded`, insert 2 → Wiederholung `replayed=true` → neue Vorschau **keep 10, Konflikte 0, Beleg ausgestellt**. `created_at`/`updated_at` der beiden Zeilen = Backup-Wert `2026-12-07 17:03:19.081607+00`. Testmannschaft A danach: 3 Spieler, 2 Trainings, 2 Einträge in `restore_attempts`.


### DB-MIG-2026-APBR02-V2S2 – Restore V2 Schritt 2: Anwesenheit und Zu-/Absagen (DEV, 08.12.2026)

- **Status: In DEV ausgeführt am 08.12.2026, 18:22:55 (Europe/Berlin).** PROD: nicht ausgeführt, nicht freigegeben. Freigabe des Nutzers: „Freigabe erteilt“ (auf den angekündigten Ablauf: Funktion ersetzen, prüfen, Vorschau Version 17, dokumentieren).
- **Anlass:** Restore V2 Schritt 2 (`docs/AP_BR02_KADEREMPFEHLUNG_DATENABDECKUNG_2026-12-08.md`). Anwesenheit (`attendance`) und Zu-/Absagen (`training_responses`) sind die wichtigsten Daten der Kaderempfehlung und wurden von Restore V1 nicht zurückgeschrieben.
- **Quelle:** `supabase/migrations/20261208180000_ap_br02_restore_apply_v1_training_links.sql` (Blob `199e6078ec2dea02e8821e6a4d20ab7385c2755a`); Rollback `supabase/rollback/20261208180000_ap_br02_restore_apply_v1_training_links_rollback.sql` (Blob `1754427ffef8bc606047317a4afccfe85ee94226`, stellt exakt den RS07-Funktionskörper wieder her).
- **Änderung (nur `ap_br02_private.apply_restore_preview_receipt_v1`, `CREATE OR REPLACE`, gleiche Signatur, SECURITY DEFINER, search_path und Rechteentzug wie bisher):**
  - Neue Zuordnungstabellen `attendance` und `training_responses`: nur Einfügen oder Behalten. Schlüssel `(training_id, player_id)`, Bestätigungsschlüssel `tabelle:training_id:player_id`.
  - Vorhandener Eintrag mit anderem Wert bleibt unverändert (`LINK_CURRENT_VALUE_KEPT`), kein UPDATE, kein DELETE.
  - Training und Spieler müssen nach dem Kern-Restore zur Zielmannschaft gehören, sonst `RESTORE_APPLY_LINK_SCOPE_INVALID` (gesamter Restore wird zurückgerollt).
  - Ältere Pläne (diese Tabellen als `TABLE_NOT_IN_CORE_V1_WRITE_SCOPE` blockiert, Identität null) bleiben gültig.
  - Keine Tabellen-, RLS-, Daten- oder Storage-Änderung; Wrapper und Grants unverändert.
- **Tests vorab:** CI lokal 17 Schritte, 157 Tests grün; echter Lauf auf lokalem Wegwerf-Postgres (`tools/ap-br02-local-sql/`), 10/10 Szenarien PASS.
- **Preflight (DEV, read-only):** Live-Funktionskörper md5 `5499201e79422f1d41efd9cd8ff03f11` (= RS07-Stand).
- **Ausführung:** Supabase-MCP `apply_migration`, Name `ap_br02_restore_apply_v1_training_links`, Inhalt = Migrationsdatei ohne `BEGIN;`/`COMMIT;`. Ledger-Version `20261208172255` (weicht vom Dateinamen `20261208180000` ab).
- **Postflight:** md5 `07fe6aa615f96d1f6d36f518494f5181` (= Migrationsdatei, Länge 29331), SECURITY DEFINER, search_path `pg_catalog, public, ap_br02_private, auth`, kein EXECUTE für `anon` und `authenticated`.
- **Folgeschritt:** Vorschau Version 17 (SUPA-2026-008). Reihenfolge eingehalten: zuerst Migration, dann Vorschau.
- **Funktionstest in der App:** steht aus (Nutzer, zuerst Testmannschaft A).
- **Rollback:** Rollback-Datei ausführen (nur nach Freigabe); danach Vorschau auf Version 16 zurücksetzen, sonst enthalten neue Pläne Einfügungen, die die alte Funktion ablehnt.

### DB-MIG-2026-APBR02-V2S4 – Restore V2 Schritt 4: Nominierungen und Einsätze (DEV, 08.12.2026)

- **Status: In DEV ausgeführt am 08.12.2026, ca. 20:18 (Europe/Berlin).** PROD: nicht ausgeführt, nicht freigegeben. Freigabe des Nutzers: „Freigabe erteilt“ (auf den angekündigten Ablauf: Funktion ersetzen, vorher/nachher prüfen, Vorschau Version 18, dokumentieren).
- **Anlass:** Restore V2 Schritt 4 (`docs/AP_BR02_KADEREMPFEHLUNG_DATENABDECKUNG_2026-12-08.md`, Abschnitte 4 und 6). Nominierungen und tatsächliche Einsätze (`matchday_players`, u. a. `played`) bestimmen die Fairness bei Gleichstand und wurden von Restore V1 nicht zurückgeschrieben.
- **Entscheidungen des Nutzers:** heute inaktive Spieler und für den Spieltag gesperrte Spieler werden weggelassen (mit Hinweis); automatische Folgen der Trigger (offene Vormerkung erledigt, offene vorzeitige Sperr-Aufhebung storniert) sind erlaubt und werden in der Vorschau vorher angezeigt.
- **Quelle:** `supabase/migrations/20261208200000_ap_br02_restore_apply_v1_matchday_players.sql` (Blob `fd5ac09103c870e969bde522fea53f0864bd0e2b`); Rollback `supabase/rollback/20261208200000_ap_br02_restore_apply_v1_matchday_players_rollback.sql` (Blob `f92f6757bde9a42385da70a9d0f41e93e1f2fc58`, stellt exakt den Funktionskörper von DB-MIG-2026-APBR02-V2S2 wieder her).
- **Änderung (nur `ap_br02_private.apply_restore_preview_receipt_v1`, `CREATE OR REPLACE`, gleiche Signatur, SECURITY DEFINER, search_path und Rechteentzug wie bisher):**
  - Neue Zuordnungstabelle `matchday_players`: nur Einfügen, Behalten oder bewusst Weglassen (`skip`). Schlüssel `(matchday_id, player_id)`, Bestätigungsschlüssel `matchday_players:matchday_id:player_id`. Kein UPDATE, kein DELETE.
  - `skip` (Gründe `MATCHDAY_PLAYER_INACTIVE`, `MATCHDAY_PLAYER_SUSPENDED`) wird beim Ausführen erneut geprüft; Zähler `counts.skip` muss stimmen.
  - Trigger laufen normal (keine Umgehung). `request.jwt.claim.sub` wird transaktionslokal auf den wiederherstellenden Benutzer gesetzt, damit die Audit-Einträge der Trigger ihn nennen.
  - Spieltag und Spieler müssen nach dem Kern-Restore zur Zielmannschaft gehören, sonst `RESTORE_APPLY_LINK_SCOPE_INVALID`. Ältere Pläne bleiben gültig.
  - Keine Tabellen-, RLS-, Daten- oder Storage-Änderung; Wrapper und Grants unverändert.
- **Tests vorab:** CI lokal 18 Schritte, 169 Tests grün; lokaler Wegwerf-Postgres mit den wörtlich übernommenen DEV-Triggern (`tools/ap-br02-local-sql/`): `run-matchday.ts` 14/14 PASS, `run.ts` 10/10 PASS.
- **Preflight (DEV, read-only):** Live-Funktionskörper md5 `07fe6aa615f96d1f6d36f518494f5181`, Länge 29331 (= Stand V2S2).
- **Ausführung:** Supabase-MCP `apply_migration`, Name `ap_br02_restore_apply_v1_matchday_players`, Inhalt = Migrationsdatei ohne `BEGIN;`/`COMMIT;`. Ledger-Version `20261208191844` (weicht vom Dateinamen `20261208200000` ab).
- **Postflight:** md5 `f7d607a9b7ec5f3168460ba6d13d7779`, Länge 36270 (= Migrationsdatei, lokal nachgerechnet), SECURITY DEFINER, search_path `pg_catalog, public, ap_br02_private, auth`, kein EXECUTE für `anon` und `authenticated`.
- **Folgeschritt:** Vorschau Version 18 (SUPA-2026-009). Reihenfolge eingehalten: zuerst Migration, dann Vorschau.
- **Funktionstest in der App:** steht aus (Nutzer, zuerst Testmannschaft A).
- **Rollback:** Rollback-Datei ausführen (nur nach Freigabe); danach Vorschau auf Version 17 (Commit `5162b16`) zurücksetzen, sonst enthalten neue Pläne Nominierungen, die die alte Funktion ablehnt.

### DB-MIG-2026-APBR02-V2S5 – Restore V2 Schritt 5: Disziplin-Verbund (DEV, 08.12.2026)

- **Status: In DEV ausgeführt am 08.12.2026, abends (Europe/Berlin).** PROD: nicht ausgeführt, nicht freigegeben. Freigabe des Nutzers: „Freigabe erteilt“ (auf: Migration in DEV, Vorschau Version 19, dokumentieren).
- **Anlass:** Restore V2 Schritt 5 (`docs/AP_BR02_KADEREMPFEHLUNG_DATENABDECKUNG_2026-12-08.md`, Punkt 5 und Abschnitt 7). Karten, Sterne und Sperren beeinflussen die Kaderempfehlung und wurden von Restore V1 nicht zurückgeschrieben.
- **Entscheidungen des Nutzers („Vorschlag ok“):** neu verknüpfen + Fehlendes als ganze Kette ergänzen, nichts neu berechnen, nichts Vorhandenes ändern; Benutzer-Verweise bleiben, wenn das Konto existiert, sonst leer; Widersprüche weglassen und anzeigen; offene Sperren/Rücksetzungen mit fehlendem oder vergangenem Spieltag unverändert zurück, mit Hinweis. Spielarten-Einstellungen werden nicht geschrieben.
- **Quelle:** `supabase/migrations/20261208220000_ap_br02_restore_apply_v1_discipline.sql` (Blob `81a7e2f0e7ad84fe88a15784c7a24e0d1a78b1e2`); Rollback `supabase/rollback/20261208220000_ap_br02_restore_apply_v1_discipline_rollback.sql` (Blob `3c0eec6299c81ed8f92a4627046c7e4adbee77d3`, stellt den Funktionskörper von DB-MIG-2026-APBR02-V2S4 wieder her und entfernt die Hilfsfunktion).
- **Änderung:**
  - `ap_br02_private.apply_restore_preview_receipt_v1` (`CREATE OR REPLACE`, gleiche Signatur, SECURITY DEFINER, search_path und Rechteentzug wie bisher): ruft nach den Nominierungen die neue Hilfsfunktion auf; Zähler `counts.relink`.
  - Neu `ap_br02_private.apply_restore_discipline_rows_v1` (SECURITY INVOKER, EXECUTE für alle Rollen entzogen): Disziplin-Tabellen und vier Protokolltabellen. Einfügen nur nach Bestätigung (Prüfung von Mannschaft, Eltern, Zeitstempeln, Benutzer-Verweisen; unbekanntes Konto → leer). Einziges UPDATE: `player_id`, nur wo heute leer. `skip`/`keep` werden erneut geprüft; jede Abweichung seit der Vorschau bricht alles ab (`RESTORE_APPLY_TARGET_CHANGED`).
  - Kein DELETE, keine Tabellen-, RLS-, Daten- oder Storage-Änderung; Wrapper und Grants unverändert. Ältere Pläne bleiben gültig.
- **Tests vorab:** CI lokal 19 Schritte grün; lokaler Wegwerf-Postgres (`tools/ap-br02-local-sql/`): `run-discipline.ts` 16/16 PASS, `run.ts` 10/10 und `run-matchday.ts` 14/14 PASS gegen die neue Funktion; Browser-Tests `tests/backup/` PASS.
- **Preflight (DEV, read-only):** Live-Funktionskörper md5 `f7d607a9b7ec5f3168460ba6d13d7779` (= Stand V2S4).
- **Ausführung:** Supabase-MCP `apply_migration`, Name `ap_br02_restore_apply_v1_discipline`, Inhalt = Migrationsdatei ohne `BEGIN;`/`COMMIT;`. Ledger-Version `20261208200831` (weicht vom Dateinamen `20261208220000` ab).
- **Postflight:** Apply-Funktion md5 `ea08167096697dd3f2215e32da739333`, Länge 38949, SECURITY DEFINER; Hilfsfunktion md5 `04ba8bca158f79329de4ebf98c818bda`, Länge 14864, SECURITY INVOKER; beide search_path `pg_catalog, public, ap_br02_private, auth`, EXECUTE nur `postgres` (kein `anon`, `authenticated`, `service_role` direkt). Beide Werte = lokal nachgerechnet.
- **Folgeschritt:** Vorschau Version 19 (SUPA-2026-010). Reihenfolge eingehalten: zuerst Migration, dann Vorschau.
- **Funktionstest in der App:** steht aus (Nutzer, zuerst Testmannschaft A).
- **Rollback:** Rollback-Datei ausführen (nur nach Freigabe); danach Vorschau auf Version 18 (Commit `13ff65d`) zurücksetzen, sonst enthalten neue Pläne Disziplin-Zeilen, die die alte Funktion ablehnt.

### DB-MIG-2026-IMGSEC03-SA – Superadmin sieht Vereinswappen aller Vereine (DEV, 09.12.2026)

- **Status: In DEV ausgeführt am 09.12.2026, abends (Europe/Berlin).** PROD: nicht ausgeführt, nicht freigegeben. Freigabe des Nutzers: „Wappen Variante a, Freigabe erteilt“.
- **Anlass:** Befund während der App-Tests Restore V2: In der Plattform-Vereinsübersicht fehlten für den Superadmin die Vereinswappen. Ursache: `private.can_view_club_asset(uuid)` (genutzt von der Storage-SELECT-Policy `club_assets_select_scoped`) erlaubte nur Vereinsmitglieder und `is_club_admin`; `is_club_admin` gilt für den Superadmin nur für den gerade geöffneten Verein (`user_club_context`).
- **Quelle:** `supabase/migrations/20261209210000_img_sec_03_superadmin_view_club_assets_dev.sql` (md5 `458c1aa087921458a6d548573d3a51ed`); Rollback `supabase/rollback/20261209210000_img_sec_03_superadmin_view_club_assets_dev_rollback.sql` (stellt den vorherigen Funktionskörper wieder her).
- **Änderung:** `private.can_view_club_asset` (`CREATE OR REPLACE`, gleiche Signatur, SECURITY DEFINER, search_path `pg_catalog, public`) um `or public.is_super_admin()` ergänzt. Nur Lesen; Schreib-Policies (insert/update/delete), Bucket, Tabellen, RLS und Daten unverändert.
- **Preflight (DEV, read-only):** Funktion, `is_super_admin()` und die SELECT-Policy mit privatem Helper vorhanden; Rechte: EXECUTE `authenticated` ja, `anon` nein.
- **Ausführung:** Supabase-MCP `apply_migration`, Name `img_sec_03_superadmin_view_club_assets_dev`. Ledger-Version `20261209202247` (weicht vom Dateinamen ab). Pre-/Postchecks in der Migration erfolgreich.
- **Postflight:** Funktionsdefinition md5 `df9d62f79a00060a03cd22b96f074047`, SECURITY DEFINER, ACL `{postgres=X, authenticated=X, service_role=X}` (unverändert, kein `anon`).
- **Funktionstest in der App:** steht aus (Nutzer: als Superadmin Plattform-Vereinsübersicht öffnen, Wappen sichtbar).
- **Rollback:** Rollback-Datei ausführen (nur nach Freigabe).

### DB-MIG-2026-APBR02-B4 – PROD: Wiederherstellung (8 Migrationen) und Wappenregel eingespielt (10.12.2026)

- **Status: In PROD ausgeführt am 10.12.2026, morgens (Europe/Berlin).** Projekt `qdugtpzgefpswnnqbusd`.
- **Freigabe des Nutzers:** „Backup erstellt, Freigabe erteilt“ (B3 frisches PROD-Backup erstellt, B4 freigegeben); Wappenregel: „Freigabe erteilt. Wappenregel mit nach prod“.
- **Voraussetzungen:** B1 (DEV = 8 Dateien, Fingerabdruck `ef844f0bab1afa81df8213591a136165`, 12 Objekte) und B2 (PROD-Voraussetzungen, read-only) bestanden.
- **Ausführungsweg:** Supabase-MCP `apply_migration`, Dateiinhalte unverändert aus `develop`, in Dateireihenfolge. Nach jeder Migration Ledger bzw. Funktionskörper-md5 geprüft.
- **Ledger PROD (neu, je genau einmal):**

| Ledger-Version | Name | Datei (md5) | Körper-md5 nachher |
|---|---|---|---|
| 20261210060618 | ap_br02_restore_receipt_attempt_foundation_dev | 20261204063000 (`fcc4ce36…`) | – |
| 20261210060711 | ap_br02_restore_receipt_issue_rpc_v1 | 20261204160000 (`8fbd9e79…`) | – |
| 20261210063854 | ap_br02_restore_receipt_snapshot_v17_dev | 20261205182000 (`dca1d1c2…`) | – |
| 20261210065831 | ap_br02_restore_apply_v1 | 20261206190000 (`cfec6d92…`) | – |
| 20261210070118 | ap_br02_restore_apply_v1_preserve_timestamps | 20261208090000 (`d7e406de…`) | `5499201e…` = Datei |
| 20261210070346 | ap_br02_restore_apply_v1_training_links | 20261208180000 (`8376af40…`) | `07fe6aa6…` = Datei |
| 20261210072028 | ap_br02_restore_apply_v1_matchday_players | 20261208200000 (`3abe259f…`) | `f7d607a9…` = Datei |
| 20261210072547 | ap_br02_restore_apply_v1_discipline | 20261208220000 (`a9892f18…`) | `ea081670…` / Hilfsfunktion `04ba8bca…` = Datei = DEV |
| 20261210072722 | img_sec_03_superadmin_view_club_assets_prod | 20261209210000 (`458c1aa0…`) | Definition `df9d62f7…` = DEV |

- **Name der Wappen-Migration:** bewusst `…_prod` statt `…_dev` (Dateiname), damit im PROD-Ledger erkennbar ist, dass es die PROD-Ausführung ist. Inhalt unverändert.
- **Postcheck PROD (read-only, `tools/ap-br02-local-sql/b1-fingerprint.sql`):** Gesamt-md5 `ef844f0bab1afa81df8213591a136165`, 12 Objekte – **identisch mit DEV und lokal**. Wappenregel enthält den Superadmin-Zweig; Pre-/Postchecks der Migration erfolgreich; SECURITY DEFINER; Rechte unverändert (`authenticated` ja, `anon` nein; `service_role` hatte in PROD schon vorher kein eigenes EXECUTE – Abweichung zu DEV bestand vorher, ohne Einfluss).
- **Keine** Daten-, Tabellen- (außer den neuen privaten ap_br02-Tabellen), RLS- oder Storage-Änderung; kein Restore ausgeführt, nichts gelöscht.
- **Rollback (nur nach Freigabe):** Restore-Migrationen über `supabase/rollback/20261204063000…` bis `…20261208220000…_rollback.sql` (in umgekehrter Reihenfolge); Wappenregel über `supabase/rollback/20261209210000_img_sec_03_superadmin_view_club_assets_prod_rollback.sql` (PROD-eigener Vorzustand).
- **Offen:** B5 Edge Functions in PROD, B6 App-Schalter, B7 Vorschau-Test in PROD.

### DB-READ-2026-12-12-01 – DEV: Programmtext `get_team_trainers_v2` gelesen (12.12.2026)

- **Status:** nur gelesen, nichts geändert. Projekt DEV `pzazqvvoruqnqhcorbwx`. PROD nicht berührt.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob der Programmtext von `get_team_trainers_v2` auf DEV gelesen werden darf (ohne Daten, ohne Änderungen).
- **Abfrage:** `select pg_get_functiondef('public.get_team_trainers_v2(uuid)'::regprocedure)` – keine Personen- oder Mitgliederdaten.
- **Anlass:** Superadmin sieht im gewählten Mannschaftskontext unter „Mitglieder und Rollen“ eine leere Liste.
- **Befund:** Die Funktion lässt Superadmins mit gewähltem Mannschaftskontext zu (sonst Fehler „Nicht berechtigt“). Sie liefert nur Personen, die **sowohl** in `team_members` **als auch** in `team_member_roles` der Mannschaft stehen (innerer Join).

### DB-READ-2026-12-12-02 – DEV: Zählung Mannschaftsmitglieder/-rollen (12.12.2026)

- **Status:** nur gelesen, nichts geändert. Projekt DEV `pzazqvvoruqnqhcorbwx`. PROD nicht berührt.
- **Freigabe des Nutzers:** „Ja“ auf die Frage nach einer Zählabfrage pro Mannschaft (nur Anzahlen, keine Namen, keine Änderungen).
- **Abfrage:** pro Mannschaft Anzahl `team_members`, Personen mit `team_member_roles`, Rollen ohne Mitglied-Eintrag, Mitglieder ohne Rolle. Ausgegeben wurden nur Mannschaftsnamen und Zahlen.
- **Befund:** Bei allen echten Mannschaften passen beide Tabellen zusammen (z. B. G-Junioren 4/4, DEV Mannschaft 2/2, keine Lücken). Nur zwei Temp-Testmannschaften (E23 RACE TEMP, E23 RACE2 TEMP) haben je 1 Rolle ohne Mitglied-Eintrag. Die vermutete Ursache (fehlende Einträge) ist damit **widerlegt**.

### DB-READ-2026-12-12-03 – DEV: Mitgliederabfrage als Superadmin nachgespielt (12.12.2026)

- **Status:** nur gelesen, nichts geändert. Projekt DEV `pzazqvvoruqnqhcorbwx`. PROD nicht berührt.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, die Mitgliederabfrage für „DEV Mannschaft“ mit seinem Konto nachzuspielen (nur Zahlen, ohne Änderungen).
- **Vorgehen:** Benutzerkennung nur innerhalb einer Abfrage per `set_config(..., true)` gesetzt (gilt nur für diese eine Abfrage, nichts gespeichert). Ausgegeben wurden nur Wahr/Falsch-Werte, Anzahlen sowie Mannschaftsname und Rollenname.
- **Hinweis:** Der erste Durchlauf lief versehentlich mit einem anderen Konto des Nutzers (kein Superadmin; nur Zahlen ausgegeben: Mannschaftsauswahl ungültig, 2 Einträge über die eigene Adminrolle). Danach Abfrage mit dem einzigen Superadmin-Konto auf DEV.
- **Befund Superadmin:** Superadmin ja, gespeicherte Mannschaft = DEV Mannschaft, Auswahl gültig, Teamadmin-Prüfung bestanden, `get_team_trainers_v2` liefert **2 Einträge**. Das Konto hat selbst **eine Rolle „trainer“ in DEV Mannschaft**.
- **Ursache (App, nicht Datenbank):** `loadApp` setzt die Rolle aus der eigenen Mitgliedschaft auf „trainer“ und lädt die Mitgliederliste nur bei Rolle „admin“. Die Seite zeigt die Liste für Superadmins aber trotzdem an → leer. Reparatur nur in `index.html`, keine Datenbankänderung.


### DB-READ-2026-12-13-01 – DEV: Vorabprüfung E24 Paket 1a (13.12.2026)

- **Status:** nur gelesen, nichts geändert. Projekt DEV `pzazqvvoruqnqhcorbwx`. PROD nicht berührt.
- **Freigabe des Nutzers:** „Musst du nicht [vorlegen], ich kann sie eh nicht prüfen. Hier vertraue ich auf deine Expertise“ (lesende Prüfungen V1–V6 aus `docs/E24_TECHNIKKONZEPT_ZUGEHOERIGKEITSZEITRAEUME.md`, Abschnitt 11).
- **Abfragen:** ausschließlich `SELECT` auf Systemkatalog (Trigger- und Funktionsdefinitionen auf `players`, `pg_policies`, Spaltenrechte, Erweiterungen, Spalten/Constraints von `players`, Rechte/RLS von `matchday_nomination_reminders`, Rolle `postgres`) sowie Anzahlen aus `players`. Keine Namen oder sonstigen Personendaten ausgegeben.
- **Befund:** siehe Technikkonzept Abschnitt 11.1 (V1–V6). Zusätzlich: `players.team_id`/`created_at` NOT NULL, `players_team_id_fkey` ON DELETE CASCADE; E23-Tabelle: RLS aktiv, nicht erzwungen, `authenticated` nur SELECT; `postgres` mit BYPASSRLS.

### DB-MIG-2026-E24-1A – E24 Paket 1a: Zugehörigkeitszeiträume (DEV, 13.12.2026)

- **Status: In DEV ausgeführt am 13.12.2026, nachmittags (Europe/Berlin).** Projekt `pzazqvvoruqnqhcorbwx`. PROD: nicht ausgeführt, nicht freigegeben.
- **Freigabe des Nutzers:** „Freigabe erteilt“ auf die Frage, ob die Migration für Paket 1a in Supabase DEV ausgeführt werden darf.
- **Quelle:** `supabase/migrations/20261213140000_e24_paket_1a_player_team_memberships_dev.sql` (md5 `64f788e2bf69220a6b56f9d7a487f84a`, Commit `6b75762`, vor der Ausführung gepusht). Rumpf identisch mit `docs/e24-paket-1a/migration_draft.sql`; isolierte CI auf PostgreSQL 17.6: Lauf 49113474974, success.
- **Rollback:** `supabase/rollback/20261213140000_e24_paket_1a_player_team_memberships_dev_rollback.sql` (md5 `e839d0d9fa6a05efd5151c408938b0ae`), nicht ausgeführt; nur nach gesonderter Freigabe.
- **Preflight (read-only, unmittelbar davor):** Tabelle nicht vorhanden; 46 Spieler, 0 ohne `team_id`/`created_at`; 4 Trigger auf `players`; letzte Ledger-Version `20261209202247`.
- **Ausführung:** Supabase-MCP `apply_migration`, Name `e24_paket_1a_player_team_memberships_dev`, Ergebnis `success`. **Ledger-Version `20261213131307`** (weicht vom Dateinamen ab). Pre- und Postflight in der Migration erfolgreich.
- **Betroffene Objekte:** neue Tabelle `public.player_team_memberships` (Constraints `ptm_valid_range`, `ptm_end_consistency`, `ptm_paket1_initial_open`, FKs auf `players`/`teams` ON DELETE CASCADE und `auth.users` ON DELETE SET NULL; Indizes `ptm_one_open_per_player` (partiell, unique), `ptm_team_player`); Funktionen `e24_create_initial_membership()`, `e24_sync_initial_membership_start()`; Trigger `e24_players_create_initial_membership` (AFTER INSERT) und `e24_players_sync_initial_membership_start` (AFTER UPDATE OF created_at) auf `players`; RLS-Policies `ptm_select_team_member`, `ptm_select_context_admin`. Keine bestehenden Objekte geändert.
- **Postflight (read-only):** 46 Spieler = 46 Zeiträume, 0 Abweichungen bei Mannschaft/Beginn/offen/initial; inaktiver Spieler hat Zeitraum (T-01). Trigger auf `players`: 6 (die 4 bisherigen unverändert + 2 neue). RLS aktiv, nicht erzwungen. Rechte: `authenticated` nur SELECT; `anon` keine; `service_role` Standardrechte (wie E23). Funktionen SECURITY DEFINER, `search_path=pg_catalog, public`, ACL `{postgres=X, service_role=X}` (kein `anon`/`authenticated`); md5 `7f1450346ce194dfe63a871676ee7f9b` bzw. `119260f1133aa365318687b121f18bd4`. Als `authenticated` ohne Benutzer: 0 sichtbare Zeilen (in zurückgerollter Transaktion geprüft).
- **Wirkung für Nutzer:** keine sichtbare Änderung; die App liest die Tabelle noch nicht (Paket 1b).
- **Praxistest 13.12.2026:** Nutzer hat in DEV einen Spieler in „DEV Mannschaft“ über die App angelegt; Nachkontrolle siehe DB-READ-2026-12-13-02 – bestanden.
- **Offen:** Paket 1b (App-Umstellung); PROD-Ausführung nur nach gesonderter Freigabe.

### DB-READ-2026-12-13-02 – DEV: Nachkontrolle E24 Paket 1a nach Spieleranlage in der App (13.12.2026)

- **Status:** nur gelesen, nichts geändert. Projekt DEV `pzazqvvoruqnqhcorbwx`. PROD nicht berührt.
- **Anlass/Freigabe:** Nutzer: „Ich habe einen Spieler in der DEV Mannschaft angelegt“ – zuvor angekündigte lesende Prüfung der Automatik.
- **Abfrage:** Anzahlen aus `players` und `player_team_memberships`; für Spieler mit Anlage nach der Migration nur Wahr/Falsch-Werte (Mannschaft stimmt, Beginn = `created_at`, offen, Anlass, Auslöser gesetzt). Keine Namen oder Kennungen ausgegeben.
- **Befund:** 47 Spieler = 47 Zeiträume, 0 Abweichungen. Genau 1 Spieler nach der Migration angelegt; sein Zeitraum: Mannschaft stimmt, Beginn = Anlagezeitpunkt, offen, `initial`, `created_by` gesetzt. Automatik über den App-Anlageweg (`save_player_with_positions`) damit in DEV bestätigt.

### DB-READ-2026-12-13-03 – PROD: Vorprüfung E24 Paket 1a (P1, 13.12.2026)

- **Status:** nur gelesen, nichts geändert. Projekt PROD `qdugtpzgefpswnnqbusd`.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob die drei Release-Dateien gepusht und die lesende Vorprüfung P1 in PROD ausgeführt werden darf.
- **Abfrage:** wörtlich wie `docs/prod-release/E24_PAKET_1_PROD_RELEASE_PREPARATION_2026-12-13.md` Abschnitt 4 (nur Systemkatalog, Ledger und Anzahlen; keine Personendaten).
- **Befund:** Tabelle `player_team_memberships` nicht vorhanden; 42 Spieler, 0 ohne `team_id`/`created_at`; dieselben 4 Trigger auf `players` wie DEV; `is_team_member(uuid)`, `has_selected_team_context(uuid)`, `auth.users` vorhanden; Policies auf `players` gleich aufgebaut wie DEV (SELECT über `is_team_member` bzw. `has_selected_team_context`); letzte Ledger-Version `20261210072722`.
- **Funktions-md5 PROD ≠ DEV** bei `prevent_player_team_change` (`0f489e93…`), `has_selected_team_context` (`e57fcd33…`, bereits als PROD-Stand in AP04 Paket 12 festgehalten), `is_team_member` (`344c879b…`, `6cd77c23…`), `protect_player_active_status` (`f6ae30d5…`, Logik-Abweichung bekannt aus AP-BR02 B2), `cleanup_matchday_recommendations_before_player_delete` (`a23c7be9…`); `set_updated_at` gleich. Ältere, bekannte Abweichungen zwischen DEV und PROD.
- **Bewertung: bestanden.** Paket 1a ruft keine dieser Funktionen auf und ändert keine. Die neuen Leserechte nutzen dieselben PROD-Hilfsfunktionen wie die bestehenden Leserechte auf `players`; damit sieht in PROD jeder genau die Zeiträume der Spieler, die er heute schon sieht. Die Migration prüft beim Ausführen erneut selbst.

### DB-MIG-2026-E24-1A-PROD – E24 Paket 1a: Zugehörigkeitszeiträume (PROD, 13.12.2026)

- **Status: In PROD ausgeführt am 13.12.2026** (Europe/Berlin). Projekt `qdugtpzgefpswnnqbusd`.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob Paket 1a nach erstellter Sicherung in der PROD-Datenbank ausgeführt werden darf; danach „Ja, Sicherung ist erstellt“ (P2).
- **Vorprüfung:** DB-READ-2026-12-13-03 (P1), bestanden.
- **Quelle:** `supabase/migrations/20261213160000_e24_paket_1a_player_team_memberships_prod.sql` (md5 `a3dfb88d2b1e6bca64574a567477b695`, vor der Ausführung gepusht mit Commit `5eaccec`); unverändert übergeben. Rumpf identisch mit der DEV-Datei (DB-MIG-2026-E24-1A).
- **Ausführung:** Supabase-MCP `apply_migration`, Name `e24_paket_1a_player_team_memberships_prod`, Ergebnis `success`. **Ledger-Version `20261213144456`** (weicht vom Dateinamen ab). Pre- und Postflight in der Migration erfolgreich.
- **Betroffene Objekte:** wie DEV (Tabelle `public.player_team_memberships`, Indizes, 2 Funktionen, 2 Trigger auf `players`, 2 SELECT-Policies). Keine bestehenden Objekte geändert.
- **Nachkontrolle (read-only):** 42 Spieler = 42 Zeiträume, 0 Abweichungen (Mannschaft, Beginn = `created_at`, offen, `initial`); 11 inaktive Spieler haben ihren Zeitraum (T-01). Trigger auf `players`: 6 (4 bisherige + 2 neue). RLS aktiv, nicht erzwungen. Client-Rechte: nur `authenticated` SELECT. Funktionen SECURITY DEFINER, ACL `{postgres=X, service_role=X}`, md5 `7f1450346ce194dfe63a871676ee7f9b` / `119260f1133aa365318687b121f18bd4` – identisch mit DEV.
- **Rollback:** `supabase/rollback/20261213160000_e24_paket_1a_player_team_memberships_prod_rollback.sql` (md5 `9c4600471139f34ad38749e1cfaa05c5`), nicht ausgeführt; nur nach gesonderter Freigabe.
- **Wirkung für Nutzer:** keine; die PROD-App liest die Tabelle erst nach Paket 1b (P4).

### DB-READ-2026-12-13-04 – DEV: Vorabprüfung E24 Paket 2 (V7–V13, 13.12.2026)

- **Status:** nur gelesen, nichts geändert. Projekt DEV `pzazqvvoruqnqhcorbwx`. PROD nicht berührt.
- **Freigabe des Nutzers:** „Ich folge deiner Empfehlung. Ja darfst du“ (u. a. lesende Prüfungen V7–V13 in DEV).
- **Abfragen:** ausschließlich `SELECT` auf Systemkatalog: Funktionsdefinitionen (`protect_player_active_status`, `can_manage_club_context`, `is_club_admin`, `is_team_admin`, `get_club_players`, `require_active_player_for_new_assignment`, `epic23_reopen_nomination_reminder_on_delete`, `assign_next_suspension_matchday`, `e05_assign_player_suspensions`, `serve_matchday_suspensions`, `award_training_behavior_event`, `e05_reconcile_early_resets_on_matchday_status`, `prevent_suspended_matchday_nomination`, `private.can_manage_player_photo`), Trigger und Constraints der Termin-, Sperr-, Vormerkungs- und Positionstabellen, Spaltenlisten, Storage-Policies des Buckets `player-photos`, Funktions-md5. Keine Personendaten.
- **Befund und Folgen:** `docs/E24_TECHNIKKONZEPT_PAKET_2_WECHSELVORGANG.md` Abschnitt 9.1. Wichtigster Punkt: offene Sperren eines gewechselten Eintrags würden ohne Anpassung durch Spieltage der bisherigen Mannschaft abgeleistet (V9).

### DB-MIG-2026-E24-2A – E24 Paket 2a: Wechselvorgang am Server (DEV, 13.12.2026)

- **Status: In DEV ausgeführt am 13.12.2026** (Europe/Berlin). Projekt `pzazqvvoruqnqhcorbwx`. PROD: nicht ausgeführt, nicht freigegeben (Freischaltung erst mit Paket 3 und 4, T-07).
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob Paket 2a in der DEV-Datenbank ausgeführt werden darf (Dateien anlegen und pushen, lesende Vorprüfung, Ausführung mit Nachkontrolle).
- **Quelle:** `supabase/migrations/20261213190000_e24_paket_2a_player_team_transfers_dev.sql` (md5 `ef4690c3ffcdf3f48a42436550482af6`, Commit `331e69b`, vor der Ausführung gepusht). Rumpf identisch mit `docs/e24-paket-2a/migration_draft.sql`; isolierte CI PostgreSQL 17.6: Lauf 49135536016, success (76 Prüfungen).
- **Rollback:** `supabase/rollback/20261213190000_e24_paket_2a_player_team_transfers_dev_rollback.sql` (md5 `3df558892d09b9766eda1c40ae8b4189`), nicht ausgeführt; nur nach gesonderter Freigabe; verweigert sich, sobald ein Wechsel stattgefunden hat.
- **Vorprüfung (read-only, unmittelbar davor):** 47 Spieler = 47 Zeiträume, alle `initial`/offen; Paket-1-Regel vorhanden; Protokolltabelle nicht vorhanden; `protect_player_active_status` md5 `3b060256…` und `e05_assign_player_suspensions` md5 `33a6bf56…` wie geprüft; letzte Ledger-Version `20261213131307`.
- **Ausführung:** Supabase-MCP `apply_migration`, Name `e24_paket_2a_player_team_transfers_dev`, Ergebnis `success`. **Ledger-Version `20261213172520`** (weicht vom Dateinamen ab). Pre- und Postflight erfolgreich.
- **Betroffene Objekte:** `player_team_memberships` (Regel `ptm_paket1_initial_open` ersetzt durch `ptm_start_reason_check`, `ptm_end_reason_check`); neue Tabellen `player_team_transfers` (RLS, nur SELECT für `authenticated`, unveränderbar per Trigger) und `e24_transfer_tx` (RLS, keine Client-Rechte); neue Funktionen `e24_transfers_reject_mutation`, `e24_transfer_in_progress`, `e24_event_at`, `e24_person_player_ids`, `e24_after_player_activation`, `e24_guard_write_after_transfer`, `e24_transfer_plan`, `e24_preview_transfer`, `e24_transfer_players`, `e24_previous_team_open_suspension`; neue Trigger `e24_players_after_activation` (players), `e24_attendance_guard_after_transfer`, `e24_training_responses_guard_after_transfer`, `e24_matchday_attendance_guard_after_transfer`, `e24_transfers_no_update_delete`, `e24_transfers_no_truncate`. **Geändert:** `protect_player_active_status` (vorangestellte Ausnahme für den Wechselweg) und `e05_assign_player_suspensions` (keine Spieltagszuordnung ohne offenen Zeitraum); sonst wortgleich.
- **Nachkontrolle (read-only):** 47 Spieler = 47 Zeiträume, 0 nicht-initial, 0 Wechsel. Funktionsrümpfe aller 12 neuen bzw. geänderten Funktionen md5-gleich mit der Datei (`protect_player_active_status` `112d9869…`, `e05_assign_player_suspensions` `a9655af5…`, `e24_transfer_players` `3f6bd11c…`, `e24_transfer_plan` `e72a80be…`). Ausführbar für `authenticated` nur `e24_preview_transfer`, `e24_transfer_players`, `e24_previous_team_open_suspension`, `e24_transfer_in_progress`; für `anon` keine. RLS auf `player_team_transfers` aktiv, nicht erzwungen. Rechte-Test in zurückgerollter Transaktion: als `authenticated` ohne Benutzer Vorschau und Wechsel abgelehnt, Lesen des Protokolls ohne Fehler.
- **Wirkung für Nutzer:** keine sichtbare Änderung (keine Oberfläche bis Paket 3). Bestehende Abläufe unverändert.

### DB-MIG-2026-E24-3A – E24 Paket 3a: Vereinsliste ohne doppelte Personen (DEV, 13.12.2026)

- **Status: In DEV ausgeführt am 13.12.2026** (Europe/Berlin). Projekt `pzazqvvoruqnqhcorbwx`. PROD: nicht ausgeführt, nicht freigegeben (Freischaltung mit Paket 2a, 3 und 4, T-07).
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob die Vorabprüfung in DEV laufen und 3a bei erwartetem Ergebnis in DEV eingespielt und nachgeprüft werden darf.
- **Quelle:** `docs/e24-paket-3a/migration_draft.sql` (md5 `f8121154b235ee689f8f85e2c318f8bd`, Commit `00c0d2c`, vor der Ausführung gepusht); byte-gleich abgelegt als `supabase/migrations/20261213200000_e24_paket_3a_club_players_without_duplicates_dev.sql`. Isolierte CI PostgreSQL 17.6: Lauf 49156394819, success (19 Prüfungen, Rückweg vor und nach Wechseln, zweite Ausführung abgebrochen).
- **Rollback:** `supabase/rollback/20261213200000_e24_paket_3a_club_players_without_duplicates_dev_rollback.sql` (md5 `c6c28586c76dff35b5cb2cc4763ceff7`, byte-gleich mit `docs/e24-paket-3a/rollback_draft.sql`), nicht ausgeführt; nur nach gesonderter Freigabe. Stellt `get_club_players` wortgleich wieder her (md5 `ab1052095f5e26d4b9e43d85693b25e0`); keine Daten betroffen.
- **Vorprüfung (read-only, unmittelbar davor):** `get_club_players` md5 `ab1052095f5e26d4b9e43d85693b25e0` (= geprüfter Stand), `player_team_transfers` vorhanden, `is_club_admin(uuid)` vorhanden, 0 Wechsel, `authenticated` darf ausführen.
- **Ausführung:** Supabase-MCP `apply_migration`, Name `e24_paket_3a_club_players_without_duplicates_dev`, Ergebnis `success`. **Ledger-Version `20261213201243`** (weicht vom Dateinamen ab). Pre- und Postflight erfolgreich.
- **Betroffenes Objekt:** nur `get_club_players(uuid)`: zusätzliche Bedingung, die durch Wechsel abgelöste Einträge ausblendet (inaktiv und letzter Wechsel führt zu einem vorhandenen Eintrag). Rückgabe, Rechteprüfung, Sortierung und Ausführungsrechte unverändert.
- **Nachkontrolle (read-only):** md5 `ba3efda7966ff55a2945e14ac1ceb3e3` (= Stand im CI-Test), Rückgabe `TABLE(player_id uuid, team_id uuid, team_name text, player_name text, active boolean, level text)` unverändert, `authenticated` darf ausführen, `anon` nicht, 0 Wechsel.
- **Wirkung für Nutzer:** keine sichtbare Änderung, solange es keine Wechsel gibt (Liste identisch). Oberfläche folgt in 3c.

### DB-MIG-2026-IMG-SEC-04 – Spielerfotos für Vereinsadmins im Mannschaftskontext (DEV, 13.12.2026)

- **Status: In DEV ausgeführt am 13.12.2026** (Europe/Berlin). Projekt `pzazqvvoruqnqhcorbwx`. PROD: nicht ausgeführt, nicht vorbereitet (PROD-Stand vorher lesend prüfen).
- **Anlass:** Ein Vereinsadmin, der eine Mannschaft über **Mehr → Verein / Mannschaft** öffnet, sah keine Spielerfotos (leerer Kreis) und konnte keine Fotos hochladen oder löschen. Lesende DEV-Prüfung mit Freigabe des Nutzers am 13.12.2026.
- **Freigaben des Nutzers:** Entscheidung „Bilder sollte ich im Sinne der Verwaltung sehen dürfen“; „Ja“ zum Entwurf; „Ja“ zum Hochladen des Entwurfs; „Ja“ zur Ausführung in DEV mit Vor- und Nachprüfung.
- **Quelle:** `docs/img-sec-04/migration_draft.sql` (md5 `29a9257e51e5f6b03223effd84e9f01c`, Commit `173a017`, vor der Ausführung gepusht); byte-gleich abgelegt als `supabase/migrations/20261213210000_img_sec_04_player_photos_club_admin_context_dev.sql`. Isolierte CI PostgreSQL 17.6: Lauf 49163617771, success (17 Prüfungen vorher und nachher, Rückweg vor Migration abgelehnt, zweite Ausführung abgebrochen, Rückweg und erneutes Ausführen).
- **Rollback:** `supabase/rollback/20261213210000_img_sec_04_player_photos_club_admin_context_dev_rollback.sql` (md5 `baaa75abedf63cdea61d827148fae5e0`, byte-gleich mit `docs/img-sec-04/rollback_draft.sql`), nicht ausgeführt; nur nach gesonderter Freigabe. Stellt `private.can_manage_player_photo` wortgleich wieder her (md5 `73ee89857aeca1cc0c1b45742d4263b4`); keine Dateien oder Daten betroffen.
- **Vorprüfung (read-only, unmittelbar davor):** `private.can_manage_player_photo` md5 `73ee89857aeca1cc0c1b45742d4263b4`, `has_selected_team_context` `9670d25a485306a8a79dcb1800a020a0`, `is_team_member(uuid)` `001e90618ca78e6ac284d3af65378e6a` (alle = geprüfter Stand), 4 `player_photos`-Policies mit der Funktion, `authenticated` darf ausführen, `anon` nicht.
- **Ausführung:** Supabase-MCP `apply_migration`, Name `img_sec_04_player_photos_club_admin_context_dev`, Ergebnis `success`. **Ledger-Version `20261213210658`** (weicht vom Dateinamen ab). Pre- und Postflight erfolgreich.
- **Betroffenes Objekt:** nur `private.can_manage_player_photo(uuid,uuid)`: `public.is_team_member(p_team_id)` → `(public.is_team_member(p_team_id) or public.has_selected_team_context(p_team_id))`. Policies, Buckets, Dateien, Hilfsfunktionen und Rechte unverändert.
- **Nachkontrolle (read-only):** md5 `24e04bee96ccc7ee79639b073803d463` (= Stand im CI-Test), Hilfsfunktionen unverändert, 4 Policies, `authenticated` ja, `anon` nein.
- **Wirkung für Nutzer:** Vereinsadmins sehen in einer geöffneten Mannschaft ihres Vereins die Spielerfotos und können sie bearbeiten, wie die übrigen Spielerdaten. **Manuell bestätigt am 13.12.2026:** Nutzer meldet als Vereinsadmin im Mannschaftskontext auf dem iPhone „Fotos werden jetzt angezeigt“.
- **Nebenbefund (nicht Teil des Pakets):** `has_selected_team_context` prüft die Rolle `club_admin` ohne Vereinsbezug. Lesend in DEV geprüft am 14.12.2026: nicht ausnutzbar, weil `club_members` nur einen Verein pro Nutzer zulässt und der Kontext nur über `select_team_context` mit Vereinsprüfung entsteht. Kein Handlungsbedarf; Einzelheiten in `docs/img-sec-04/README.md`.

### DB-MIG-2026-E24-4B1 – Wiederherstellung bricht nach einem Mannschaftswechsel nicht mehr ab (DEV, 14.12.2026)

- **Status: In DEV ausgeführt am 14.12.2026** (Europe/Berlin). Projekt `pzazqvvoruqnqhcorbwx`. PROD: nicht ausgeführt, nicht vorbereitet (kommt mit der gemeinsamen PROD-Freigabe von E24).
- **Anlass:** E24 Paket 4, Lücke L3 / Regel W4 / Entscheidung P4-F1 (`docs/E24_TECHNIKKONZEPT_PAKET_4_BACKUP.md`). Enthält ein Backup Anwesenheiten oder Zu-/Absagen eines Spielers für Termine nach seinem Mannschaftswechsel, lehnt die Schutzregel aus Paket 2a sie ab und die ganze Wiederherstellung bricht ab.
- **Freigaben des Nutzers:** „Ja“ zum Start von 4b-1 in der neuen Reihenfolge; „Ja“ zum Hochladen des Entwurfs; „Ja“ zu den Schritten 1–4 in DEV (Vorprüfung, Migration, Nachprüfung, Vorschau-Funktion einrichten und zurücklesen).
- **Quelle:** `docs/e24-paket-4b1/migration_draft.sql` (md5 `517fd6262b19462e63ed556ecf66776b`, Commit `033d504`, vor der Ausführung gepusht); byte-gleich abgelegt als `supabase/migrations/20261214050000_e24_paket_4b1_restore_skip_after_transfer_dev.sql`. Isolierte CI PostgreSQL 17.6: Lauf 49215826953, success.
- **Rollback:** `supabase/rollback/20261214050000_e24_paket_4b1_restore_skip_after_transfer_dev_rollback.sql` (md5 `1ffa5dff7ac9f98159e90bb4e3e64dac`, byte-gleich mit `docs/e24-paket-4b1/rollback_draft.sql`), nicht ausgeführt; nur nach gesonderter Freigabe. Stellt die Apply-Funktion wortgleich wieder her (md5 `51f9ba26e26fa5c47b20355d3b4a28c1`). Danach zuerst die Vorschau-Funktion auf den alten Stand zurücksetzen (sonst lehnt die alte Apply-Funktion neue Pläne mit `skip` ab).
- **Vorprüfung (read-only, unmittelbar davor):** `apply_restore_preview_receipt_v1` md5 `51f9ba26e26fa5c47b20355d3b4a28c1`, `apply_restore_discipline_rows_v1` md5 `92b8cb6a6ceccbd66bd2960a55b26ca6`, `e24_event_at` vorhanden, `player_team_memberships` vorhanden, keine Ausführungsrechte für `anon`, `authenticated`, `service_role`.
- **Ausführung:** Supabase-MCP `apply_migration`, Name `e24_paket_4b1_restore_skip_after_transfer_dev`, Ergebnis `success`. **Ledger-Version `20261214052413`** (weicht vom Dateinamen ab). Pre- und Postflight erfolgreich.
- **Betroffenes Objekt:** nur `ap_br02_private.apply_restore_preview_receipt_v1`: Anwesenheit und Zu-/Absagen dürfen `skip` mit Grund `PLAYER_TRANSFERRED_OUT` enthalten; bei der Ausführung wird geprüft, dass der Grund noch besteht (gleiche Bedingung wie `e24_guard_write_after_transfer`) und kein Eintrag entstanden ist, sonst `RESTORE_APPLY_TARGET_CHANGED`. Signatur, Rechte, Hilfsfunktion, Tabellen, RLS unverändert. Kein DELETE.
- **Nachkontrolle (read-only):** Apply-Funktion md5 `909eb5056d184df4107fb873310bff3d` (= Stand im CI-Test), Disziplin-Hilfsfunktion unverändert `92b8cb6a…`, keine Ausführungsrechte für `anon`, `authenticated`, `service_role`.
- **Zugehörige Edge Function:** `ap-br02-restore-preview` Version 22 (SUPA-2026-019), nach der Migration eingerichtet.
- **Wirkung für Nutzer:** Eine Wiederherstellung mit Einträgen nach einem Wechsel läuft durch. Diese Einträge werden weggelassen und in der Vorschau mit „Spieler hat vor diesem Termin die Mannschaft gewechselt“ angezeigt. Test auf dem iPhone steht aus.

### DB-MIG-2026-E24-4B2 – Wiederherstellung übernimmt Wechselprotokoll und Mannschaftszeiträume (DEV, 14.12.2026)

- **Status: In DEV ausgeführt am 14.12.2026** (Europe/Berlin, abends). Projekt `pzazqvvoruqnqhcorbwx`. PROD: nicht ausgeführt, nicht vorbereitet (kommt mit der gemeinsamen PROD-Freigabe von E24).
- **Anlass:** E24 Paket 4, Regeln W1–W3 und W5 (`docs/E24_TECHNIKKONZEPT_PAKET_4_BACKUP.md`). Ein gelöschter Spieler, der laut Wechselprotokoll die Mannschaft verlassen hat, kam bei der Wiederherstellung als aktiver Spieler zurück. Fehlende Wechsel kamen nicht zurück. Nach dem Löschen eines Spielers war im Protokoll nicht mehr erkennbar, wer gewechselt hat (Fremdschlüssel `ON DELETE SET NULL`).
- **Freigaben des Nutzers:** „Ja, plane die UUID-Kopie ein“; „Ja“ zu den lesenden DEV-Abfragen A–E; „Ja“ zum Hochladen des Entwurfs (Commit `c92e06c`) und der Korrektur (Commit `86482bd`); „Ja“ zum Einspielen in DEV.
- **Quelle:** `docs/e24-paket-4b2/migration_draft.sql` (md5 `319b138644641291712fba8f2ee5c9ce`, Commit `c92e06c`, vor der Ausführung gepusht); byte-gleich abgelegt als `supabase/migrations/20261214205952_e24_paket_4b2_restore_transfer_history_dev.sql`. Isolierte CI PostgreSQL 17.6: Lauf 49384843135, success.
- **Rollback:** `supabase/rollback/20261214205952_e24_paket_4b2_restore_transfer_history_dev_rollback.sql` (byte-gleich mit `docs/e24-paket-4b2/rollback_draft.sql`), nicht ausgeführt; nur nach gesonderter Freigabe. **Vorher** die Edge Functions `ap-br02-restore-preview` und `create-backup-package` auf den Stand vor 4b-2 zurücksetzen (sie lesen die neuen Spalten). Entfernt Spalten, Trigger und Funktion (die Kopien der Spieler-ID gehen verloren), stellt `issue_restore_preview_receipt_v2` (md5 `02b60b70…`) und `apply_restore_preview_receipt_v1` (md5 `909eb505…`) wortgleich wieder her; Prüfregel der Belege wieder `package_version = 1` (bei vorhandenen Belegen mit Format 2 als `NOT VALID`).
- **Vorprüfung (read-only, Abfragen A–E am 14.12.2026, zusätzlich im Preflight der Migration):** Apply md5 `909eb5056d184df4107fb873310bff3d`, Beleg-Funktion `02b60b703c0ae8fda3a00f6d4c64a72a`, Disziplin-Hilfsfunktion `92b8cb6a6ceccbd66bd2960a55b26ca6`, `e24_transfers_reject_mutation` `923d183eca4233282ea7cf44acda281b`, `e24_create_initial_membership` `7f1450346ce194dfe63a871676ee7f9b`; Prüfregel `CHECK ((package_version = 1))`; Änderungssperre aktiv; 5 Wechsel, bei keinem fehlt die Spieler-ID.
- **Ausführung:** Supabase-MCP `apply_migration`, Name `e24_paket_4b2_restore_transfer_history_dev`, Ergebnis `success`. **Ledger-Version `20261214205952`**. Pre- und Postflight erfolgreich.
- **Betroffene Objekte:**
  - `public.player_team_transfers`: neue Spalten `from_player_id_snapshot`, `to_player_id_snapshot` (uuid, ohne Fremdschlüssel); neuer BEFORE-INSERT-Trigger `e24_transfers_keep_player_ids` mit Funktion `public.e24_transfers_keep_player_ids()`; einmaliges Nachtragen der 5 vorhandenen Einträge (Änderungssperre nur dafür in derselben Transaktion aus- und wieder eingeschaltet).
  - `ap_br02_private.restore_receipts`: Prüfregel `package_version IN (1, 2)`.
  - `ap_br02_private.issue_restore_preview_receipt_v2`: nimmt Format 1 oder 2 an.
  - `ap_br02_private.apply_restore_preview_receipt_v1`: Zeiträume neu eingefügter Spieler (`replace_initial`), fehlende Wechsel nur ergänzen (nur Format 2, nur bestätigt, nie überschreiben), Schutz `RESTORE_APPLY_PLAYER_TRANSFERRED_ACTIVE`, Ergebnis mit `membership_count` und `transfer_count`. Signatur, Rechte, RLS unverändert. Einziges DELETE: der gerade vom Trigger angelegte Anfangszeitraum eines im selben Schritt eingefügten Spielers.
- **Nachkontrolle (read-only):** Apply md5 `2fe31766b7fc8e3e3a047485f06d2a9e`, Beleg-Funktion `a5885c5978d433262885644262b06ba8`, Kopie-Funktion `6b8e9b02725a80404f1a9e2959e66305` (alle = Stand im CI-Test); Prüfregel `CHECK ((package_version = ANY (ARRAY[1, 2])))`; Trigger `e24_transfers_keep_player_ids`, `e24_transfers_no_truncate`, `e24_transfers_no_update_delete` aktiv; 5 von 5 Wechseln mit passender Kopie.
- **Zugehörige Edge Functions:** `ap-br02-restore-preview` Version 24 (SUPA-2026-022), nach der Migration deployt. `create-backup-package` Version 9 (SUPA-2026-023), danach deployt.
- **Wirkung für Nutzer bis zum Deploy der Vorschau-Funktion:** Wiederherstellung wie bisher. Neu greift der Schutz: Ein nach einem Wechsel gelöschter Spieler kann nicht mehr aktiv zurückkommen; die Wiederherstellung bricht dann ab.

### DB-READ-2026-12-15-01 – PROD: Vorprüfung E24 Pakete 2–4 und IMG-SEC-04 (R1, 15.12.2026)

- **Status:** nur gelesen, nichts geändert. Projekt PROD `qdugtpzgefpswnnqbusd`.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob die lesende Vorprüfung R1 in PROD ausgeführt werden darf.
- **Abfrage:** wörtlich wie `docs/prod-release/E24_PAKET_2_BIS_4_UND_IMG_SEC_04_PROD_RELEASE_PREPARATION_2026-12-15.md` Abschnitt R1 (nur Systemkatalog, Ledger und Anzahlen; keine Personendaten).
- **Ausgangsstand wie erwartet:** letzte Ledger-Version `20261213144456`; einziger E24-Eintrag `e24_paket_1a_player_team_memberships_prod`; `player_team_transfers` nicht vorhanden; Regel `ptm_paket1_initial_open` vorhanden; 42 Spieler, 42 Zeiträume, 0 nicht-initiale; 4 Speicherregeln `player_photos*` mit `can_manage_player_photo`; Beleg-Prüfregel `CHECK ((package_version = 1))`.
- **Funktions-md5 gleich DEV-Ausgangsstand:** `e05_assign_player_suspensions` (`33a6bf56…`), `e24_create_initial_membership` (`7f145034…`), `apply_restore_preview_receipt_v1` (`51f9ba26…`), `apply_restore_discipline_rows_v1` (`92b8cb6a…`), `issue_restore_preview_receipt_v2` (`02b60b70…`).
- **Funktions-md5 PROD ≠ DEV-Ausgangsstand:** `protect_player_active_status` (`f6ae30d5…`, bekannt), `get_club_players` (`ac888430…`, DEV `ab105209…`), `private.can_manage_player_photo` (`467da31d…`, DEV `73ee8985…`), `has_selected_team_context` (`e57fcd33…`, bekannt), `is_team_member(uuid)` (`6cd77c23…`, bekannt). `can_manage_club_context` (`1f58aea2…`) wird von 2a nur aufgerufen, nicht geändert.
- **Bewertung:** 4b-1 und 4b-2 können unverändert übernommen werden (Vorprüfungen passen). Für **2a, 3a und IMG-SEC-04** sind eigene PROD-Fassungen nötig (R2). Dafür muss der Programmtext der abweichenden PROD-Funktionen gelesen werden (eigene Freigabe).

### DB-READ-2026-12-15-02 – PROD: Programmtext abweichender Funktionen für die PROD-Fassungen (R2, 15.12.2026)

- **Status:** nur gelesen, nichts geändert. Projekt PROD `qdugtpzgefpswnnqbusd`.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob der Programmtext der fünf abweichenden Funktionen in PROD gelesen werden darf.
- **Abfrage:** `pg_get_functiondef`, md5 und `proacl` für `protect_player_active_status()`, `get_club_players(uuid)`, `private.can_manage_player_photo(uuid,uuid)`, `has_selected_team_context(uuid)`, `is_team_member(uuid)` (nur Systemkatalog, keine Tabellendaten).
- **Ablage:** zeichengenau in `docs/prod-release/e24-2-4-prod-baseline/` (md5 der Dateien = md5 in PROD, alle 5 geprüft). Vier Funktionen haben in PROD CRLF-Zeilenenden im Rumpf.
- **Befund:**
  - `protect_player_active_status`: in PROD ohne Superadmin-Zweig (bekannt) → 2a-PROD-Fassung behält die PROD-Logik und ergänzt nur die Ausnahme für den Wechselweg.
  - `get_club_players`, `can_manage_player_photo`, `has_selected_team_context`: logisch gleich DEV, nur anders geschrieben.
  - `is_team_member`: Superadmins zählen in PROD nur über den geöffneten Mannschaftskontext (DEV: zusätzlich über eine eigene Mannschaftsrolle). Für IMG-SEC-04 ohne Folgen, die Ergänzung ist dieselbe.
- **Folge:** PROD-Fassungen `supabase/migrations/20261215100000…20261215100400_*_prod.sql` mit Rückwegen; isolierte Prüfung `docs/prod-release/e24-2-4-prod-test/run.sh` lokal (PostgreSQL 16) bestanden.

### DB-READ-2026-12-15-03 – PROD: Rechte-Funktionen für den Wechsel (R2, 15.12.2026)

- **Status:** nur gelesen, nichts geändert. Projekt PROD `qdugtpzgefpswnnqbusd`.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob der Programmtext der vier Rechte-Funktionen in PROD gelesen werden darf.
- **Abfrage:** `pg_get_functiondef`, md5 und `proacl` für `can_manage_club_context(uuid)` (`1f58aea2…`), `is_super_admin()` (`cffa76d7…`), `is_club_admin(uuid)` (`420f91d5…`), `is_team_admin(uuid)` (`f983aaeb…`). Abgelegt in `docs/prod-release/e24-2-4-prod-baseline/` (md5 geprüft).
- **Befund:** Alle vier entsprechen in ihrer Logik den Nachbildungen im Testgerüst von 2a und 3a: Vereinsadmin des Vereins oder Superadmin mit geöffnetem Verein (`can_manage_club_context`, `is_club_admin`); Team-Admin oder Superadmin mit geöffneter Mannschaft (`is_team_admin`). Damit gilt in PROD: **Wechseln dürfen Vereinsadmins und Superadmins im geöffneten Verein**, wie in DEV getestet.
- **Bewertung:** Grenze aus R2 geschlossen. Keine Änderung an den PROD-Fassungen nötig.


### DB-READ-2026-12-17-01 – PROD: Lese-Regeln der Tabelle `teams` (E22 PROD-Plan, 17.12.2026)

- **Status:** nur gelesen, nichts geändert. Projekt PROD `qdugtpzgefpswnnqbusd`.
- **Freigabe des Nutzers:** „Ok passt“ auf die Frage, ob die lesende Abfrage der RLS-Regeln von `teams` in PROD gestartet werden darf.
- **Abfrage:** `select policyname, cmd, roles, qual from pg_policies where schemaname = 'public' and tablename = 'teams' order by policyname;` (nur Systemkatalog).
- **Befund:** `teams_select` (SELECT, `is_team_member(id)`), `teams_select_context_admin` (SELECT, `can_manage_club_context(club_id)`), `teams_update` (UPDATE, `is_team_admin(id)`).
- **Bewertung:** Andere Mannschaften des Vereins sehen nur Vereinsadmins bzw. Superadmins im gewählten Verein; Trainer und Mannschaftsadmins nur die eigene Mannschaft. Grundlage für die PROD-Testmannschaft im E22-Release-Plan (Schritt R6).

### DB-READ-2026-12-18-01 – DEV: Kontext-Funktionen für die Einladung als Superadmin (18.12.2026)

- **Status:** nur gelesen, nichts geändert. Projekt DEV `pzazqvvoruqnqhcorbwx`.
- **Anlass:** Als Superadmin im gewählten Mannschaftskontext meldet „Mitglied einladen“: „Der ausgewählte Mannschafts-/Vereinskontext ist unvollständig. Bitte Seite neu laden.“ (Prüfung im Browser, noch vor dem Serveraufruf).
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob die lesende Abfrage in DEV ausgeführt werden darf.
- **Abfrage:** `select p.proname, pg_get_function_result(p.oid), pg_get_functiondef(p.oid) from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname in ('get_selected_team_context', 'get_team_trainers_v2');` (nur Systemkatalog).
- **Befund:** `get_selected_team_context()` liefert `TABLE(team_id uuid, team_name text, club_id uuid)` aus `user_team_context` + `teams`, nur für Superadmin oder Vereinsadmin des Vereins. `get_team_trainers_v2(p_team_id)` erlaubt Mannschaftsadmin oder Superadmin mit gewähltem Kontext (`has_selected_team_context`), sonst Fehler 42501.
- **Bewertung:** Beide Funktionen liefern den Verein bzw. erlauben den Superadmin-Kontext. Die Vermutung „Verein fehlt in der Antwort“ ist widerlegt; die Ursache liegt im Zustand der App, nicht in der Datenbank.

### DB-READ-2026-12-18-02 – DEV: Funktionen zum Anlegen eines Vereins (18.12.2026)

- **Status:** nur gelesen, nichts geändert. Projekt DEV `pzazqvvoruqnqhcorbwx`.
- **Anlass:** Ein neuer Verein lässt sich nur mit einem bestehenden Konto ohne Verein als Vereinsadmin anlegen; Product Owner wählt Weg B (Vereinsadmin direkt im Formular einladen).
- **Freigabe des Nutzers:** „Ja, Weg B mit Einladung im Formular, Abfrage freigegeben“.
- **Abfrage:** `select p.proname, pg_get_function_identity_arguments(p.oid), pg_get_functiondef(p.oid) from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname in ('admin_create_club', 'admin_list_club_admin_candidates');` (nur Systemkatalog).
- **Befund:** `admin_create_club(p_name, p_short_name, p_home_venue_*, p_training_location_differs, p_training_venue_*, p_club_admin_user_id uuid default null)` – nur Superadmin; bricht mit „Bitte einen Vereinsadmin auswählen“ ab, wenn `p_club_admin_user_id` leer ist; prüft Konto vorhanden, kein Superadmin, in keinem Verein; legt `clubs`, `club_members`, `club_member_roles` (`club_admin`) an und setzt `user_club_context` des Superadmins auf den neuen Verein. `admin_list_club_admin_candidates()` – nur Superadmin; Konten mit E-Mail, ohne Superadmin-Rolle, ohne Vereinszugehörigkeit.
- **Bewertung:** Für Weg B genügt es, einen leeren `p_club_admin_user_id` zuzulassen (Verein zunächst ohne Admin); die Einladung des Vereinsadmins läuft danach über die bestehende Edge Function `invite-member` (Rolle `club_admin`). Die Funktion liegt nicht als Migration im Repository.

### DB-MIG-2026-E22-P5B-PROD – E22 P5b: täglicher Löschlauf in PROD (18.12.2026)

- **Status: In PROD ausgeführt am 18.12.2026.** Projekt `qdugtpzgefpswnnqbusd`. Release-Schritt R4.
- **Freigabe des Nutzers:** „Ja und ja“ auf die Fragen, ob die R3-Protokolle hochgeladen (Commit `bfaaf57`) und R4 in PROD ausgeführt werden darf (`pg_cron` einschalten, Zeitplan anlegen), danach lesende Vergleichsabfrage in DEV.
- **Ausführung:** `apply_migration`, Name `e22_p5b_notifications_purge_schedule_prod`, PROD-Datei unverändert, Ergebnis `success`. **Ledger-Version `20261218203749`**.
- **Nachkontrolle (read-only):** `pg_cron` 1.6.4 eingeschaltet; einziger Zeitplan `e22-purge-notifications` | `17 2 * * *` | `select e22_private.purge_notifications()` | aktiv. Erster Lauf erwartet am 19.12.2026 02:17 UTC (Prüfung lesend, mit Freigabe).
- **Rollback:** `supabase/rollback/20261218200600_e22_p5b_notifications_purge_schedule_prod_rollback.sql`, nicht ausgeführt.

### DB-DEV-2026-12-21-03 – DEV: E21 L6a Praxistest, echte Läufe – Notiz und Foto des Test-Spielers gelöscht (21.12.2026)

- **Status:** In DEV ausgeführt. **Notiz und Foto (Datei und Verweis) des Test-Spielers `e9cbc53d-5687-4181-9dc5-f86405668d58` („Testspieler Foto“, „DEV Mannschaft“, nicht G-Junioren) endgültig gelöscht.** Projekt `pzazqvvoruqnqhcorbwx`.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob Notiz und Foto des Test-Spielers mit den echten Läufen (a vorher zählen, b Notizen, c Fotos, d nachher kontrollieren) endgültig gelöscht werden dürfen.
- **a) Vorher:** Spieler 54, mit Notiz 9, mit Foto 3, Dateien in `player-photos` 3.
- **b) Echter Lauf Notizen:** `select e21_private.retention_run_l6a(true, '{"notiz_faellig": 1, "foto_altspalte_faellig": 0}'::jsonb);` → wie erwartet.
- **c) Echter Lauf Fotos:** „E21 Fotolauf“ DEV `live`, erwartet `{"foto_datei_faellig":1,"foto_verwaist":0}` (GitHub-Lauf 50838963448) → HTTP 200; Dateien gelöscht 1, Verweise geleert 1, verwaiste 0, Fehler 0.
- **d) Nachher:** Spieler 54, mit Notiz 8, mit Foto 2, Dateien 2; Test-Spieler: Notiz und Foto leer, Änderungsdatum neu (`true`), keine Datei mehr (0). Protokoll: zwei `live`-Zeilen (`L6a`, `L6a-Fotos`) nur mit Anzahlen, ohne Fehler.
- **Bewertung:** Bestanden auf Datenbank- und Speicherebene, genau wie erwartet. Sichtprüfung in der DEV-App durch den Product Owner: „Test gemacht, Foto und Notiz sind weg“ ✅. Vorschau der vorher erstellten Sicherung (Screenshots IMG_3182/IMG_3183, nicht ausgeführt): „Weicht ab – bleibt wie heute (1)“ – Testspieler Foto, Notiz heute „–“, im Backup „Test L6a“; „Dein heutiger Stand wird nicht überschrieben“; Bilder und Dateien nicht Teil der Wiederherstellung ✅. **Praxistest L6a bestanden.** Hinweis: Die Vorschau zeigt den Notiztext aus der Sicherungsdatei an; diese Datei liegt auf dem Gerät und ist von KadAssist nicht steuerbar (D07 Zusatzregel 7, bereits „juristisch zu prüfen“).

### DB-DEV-2026-12-21-02 – DEV: E21 L6a Praxistest, „inaktiv seit“ zurückgestellt und Trockenläufe (21.12.2026)

- **Status:** In DEV ausgeführt. 1 Zeile in `e21_private.player_retention` geändert; zwei Protokollzeilen (`dry_run`, `L6a` und `L6a-Fotos`). **Nichts gelöscht.** Projekt `pzazqvvoruqnqhcorbwx`.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob das „inaktiv seit“ des Test-Spielers um 31 Tage zurückgestellt und danach beide Trockenläufe ausgeführt werden dürfen.
- **a)** `update e21_private.player_retention set deactivated_at = deactivated_at - interval '31 days' where player_id = 'e9cbc53d-5687-4181-9dc5-f86405668d58' and deactivated_at = '2026-12-21 12:59:56.353246+00' returning ...` → 1 Zeile, jetzt `2026-11-20 12:59:56.353246+00`.
- **b)** `select e21_private.retention_run_l6a();` → `{"notiz_faellig": 1, "foto_altspalte_faellig": 0}` ✅
- **c)** „E21 Fotolauf“ DEV `dry_run` (GitHub-Lauf 50838267045) → HTTP 200, `{"foto_datei_faellig": 1, "foto_verwaist": 0}` ✅

### DB-READ-2026-12-21-02 – DEV: E21 L6a Praxistest, Test-Spieler gefunden (21.12.2026)

- **Status:** nur gelesen, nichts geändert. Projekt DEV `pzazqvvoruqnqhcorbwx`. Notiztext nicht gelesen.
- **Vorher in der DEV-App (Product Owner):** Spieler „Testspieler Foto“ in „DEV Mannschaft“ mit Foto und Notiz angelegt, deaktiviert, danach Sicherung der Mannschaft erstellt.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob die Abfrage in DEV ausgeführt werden darf.
- **Befund:** genau 1 Spieler `e9cbc53d-5687-4181-9dc5-f86405668d58`, „DEV Mannschaft“ (Verein „TuS Hoberge“), inaktiv, Foto ja, Notiz ja, Datei vorhanden, nicht gesperrt; inaktiv seit `2026-12-21 12:59:56.353246+00`, Notiz geändert `2026-12-21 12:59:36.521332+00`.

### DB-DEV-2026-12-21-01 – DEV: E21 L6a erster Foto-Trockenlauf über „E21 Fotolauf“ (21.12.2026)

- **Status:** In DEV ausgeführt. Nur gezählt, **nichts gelöscht**. Projekt `pzazqvvoruqnqhcorbwx`. Einzige Änderung: eine Protokollzeile in `e21_private.retention_runs` (`dry_run`, `paket` = `L6a-Fotos`).
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob „E21 Fotolauf“ für DEV als Trockenlauf gestartet werden darf; nach dem ersten Fehlversuch „Mein Fehler. Versuche es nochmal“.
- **Erster Versuch** (GitHub-Lauf 50794279830 war Deploy PROD; Fotolauf-Lauf **50795112767**): abgebrochen vor dem Aufruf, weil das GitHub-Secret `E21_RETENTION_SECRET_DEV` nicht übergeben wurde (falsch angelegt, vom Product Owner korrigiert). Supabase wurde nicht aufgerufen.
- **Zweiter Versuch** (Lauf **50795914141**): HTTP 200, `{"mode": "dry_run", "counts": {"foto_datei_faellig": 0, "foto_verwaist": 0}}`. Schlüssel in GitHub und Supabase stimmen überein; Verbindung Edge Function → Datenbank funktioniert.

### DB-PROD-2026-12-24-01 – PROD: E21 Wochenprüfung, erster Lauf von Hand (R7, 24.12.2026)

- **Status:** In PROD ausgeführt (`qdugtpzgefpswnnqbusd`). Es wurde nur gezählt, **nichts gelöscht**. Einzige Änderung: 6 Protokollzeilen in `e21_private.retention_runs` (ids 7–12, alle `dry_run`).
- **Vorher:**
  - DB-MIG-2026-E21-WOCHE-PROD
  - SUPA-2026-036 (ursprünglich als SUPA-2026-034 eingetragen)
  - R6: Der Product Owner hat die Schlüssel hinterlegt (Supabase `E21_WEEKLY_CHECK_SECRET`, GitHub `E21_WEEKLY_CHECK_SECRET_PROD`).
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob der Ablauf „E21 Wochenprüfung“ einmal von Hand gegen PROD gestartet werden darf und danach die 6 neuen Protokollzeilen lesend angezeigt werden dürfen.
- **Ausführung:** `gh workflow run e21-weekly-check.yml --ref main -f umgebung=prod`, GitHub-Lauf 51652063834. Danach wurde `docs/e21-loeschfristen/zeitplan/PROD_R7_PROTOKOLL.sql` lesend ausgeführt.
- **Ergebnis:** HTTP 200, „fällig: nein“, „unklar: ja“. Der Lauf ist rot (erwartet).
- **Anzahlen:**
  - L2: alles 0, außer `unklar_trainings_ohne_saison` 5 und `unklar_spieltage_ohne_saison` 1.
  - L4: alles 0.
  - L6a: 0/0.
  - L6a-Fotos: 0/0.
  - L7: 0/0/0/0.
  - Zeile `Wochenpruefung`: unklar true, fällig false.
- **Bewertung:** Das Ergebnis passt zu den Anzahlen. ✅ Das „Unklar“ ist seit L0/L2 bekannt (R1/R5 vom 20.12.2026: 5 Trainings und 1 Spieltag ohne Saison).
  - **Korrektur:** Bei Z-F11 war von „4 Spieltagen ohne Saison auch in PROD“ die Rede. Das betrifft DEV. In PROD sind es 5 Trainings und 1 Spieltag.
  - Die Entscheidung Z-F11 A bleibt davon unberührt: PROD ist bis E04 Paket 3 wöchentlich rot.

### DB-MIG-2026-E21-WOCHE-PROD – E21 Wochenprüfung, Datenbankteil in PROD (24.12.2026)

- **Status:** In PROD eingespielt am 24.12.2026. Projekt `qdugtpzgefpswnnqbusd`. **Nichts gelöscht, kein Lauf aufgerufen.** Edge Function noch nicht bereitgestellt.
- **Vorher:** R1 bestanden (DB-READ-2026-12-24-01). R2: Der Product Owner hat in der PROD-App eine Sicherung erstellt („Sicherung erstellt“).
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob in PROD der Datenbankteil der Wochenprüfung mit genau dieser Datei eingespielt und direkt danach die Kontrollabfrage lesend ausgeführt werden darf.
- **Quelle:** `supabase/migrations/20261223200000_e21_weekly_check_prod.sql` (md5 `24770802d8617608bb6e3958aff742d6`; Rumpf ab Zeile 3 = DEV-Datei `ade54ab9…`). Der übergebene Text ist bytegleich mit der Datei (md5 geprüft).
- **Ausführung:** `apply_migration`, Name `e21_weekly_check_prod`, Ergebnis `success`. **Ledger-Version `20261224191254`**.
- **Kontrolle R4 (lesend, freigegeben, `docs/e21-loeschfristen/zeitplan/PROD_R4_NACHKONTROLLE.sql`):** alles wie erwartet. ✅
  - Funktion vorhanden: `true`
  - `authenticated`/`anon` dürfen aufrufen: `false/false`
  - `service_role` darf aufrufen: `true`
  - Ledger: `20261224191254 e21_weekly_check_prod`
- **Rückweg:** `supabase/rollback/20261223200000_e21_weekly_check_prod_rollback.sql`, nicht ausgeführt.

### DB-READ-2026-12-24-01 – PROD: E21 Wochenprüfung R1 Vorprüfung (24.12.2026)

- **Status:** nur gelesen (nur Aufbau, keine Daten), nichts geändert. Projekt PROD `qdugtpzgefpswnnqbusd`.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob die Vorprüfung R1 für die Wochenprüfung in PROD lesend ausgeführt werden darf.
- **Abfrage:** wörtlich im Chat vorgelegt; Datei `docs/e21-loeschfristen/zeitplan/PROD_R1_VORPRUEFUNG.sql` (ausgeführt ohne Kopfkommentar).
- **Befund:** 5 Trockenläufe vorhanden (5); Wochenprüfung nicht vorhanden (`false`); letzte Ledger-Versionen `20261222205322 e21_l7_accounts_prod`, `20261221210045 e04_paket_2a_events_by_date_prod`, `20261221175223 e21_l6a_photos_notes_prod`. ✅ R1 bestanden.

### DB-DEV-2026-12-23-02 – DEV: E21 Wochenprüfung über GitHub (23.12.2026)

- **Status:** In DEV ausgeführt. Nur gezählt, **nichts gelöscht**. Projekt `pzazqvvoruqnqhcorbwx`. Einzige Änderung: 6 Protokollzeilen in `e21_private.retention_runs` (alle `dry_run`).
- **Vorher:** Edge Function SUPA-2026-033. DEV-Schlüssel durch den Product Owner hinterlegt. Ablauf auf `main` (Deploy PROD 51392249895).
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob auf GitHub der Ablauf „E21 Wochenprüfung“ von Hand gegen DEV gestartet werden darf.
- **Ausführung:** `gh workflow run e21-weekly-check.yml --ref main -f umgebung=dev`, GitHub-Lauf 51393126609.
- **Ergebnis:** HTTP 200, „fällig: nein“, „unklar: ja“. Der Lauf ist **rot (wie erwartet)**, weil die 4 Spieltage ohne Saison als unklar gelten (Z-F11 A). Das ist gleich wie DB-DEV-2026-12-23-01. ✅
- **Bewertung:** Der ganze Weg funktioniert: GitHub, Schlüssel, Edge Function und Datenbank. In der öffentlichen Ausgabe stehen nur ja/nein, keine Anzahlen.
- **Benachrichtigung:** Der Product Owner hat die GitHub-Mail „E21 Wochenprüfung: All jobs have failed“ erhalten (Bildschirmfoto IMG_3213, 23.12.2026). ✅ Z-F4 bestätigt.

### DB-DEV-2026-12-23-01 – DEV: E21 Wochenprüfung erster Aufruf per SQL (23.12.2026)

- **Status:** In DEV ausgeführt. Nur gezählt, **nichts gelöscht**. Projekt `pzazqvvoruqnqhcorbwx`. Einzige Änderung: 6 Protokollzeilen in `e21_private.retention_runs` (ids 14–19, alle `dry_run`).
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob in DEV die Wochenprüfung mit `select public.e21_weekly_check();` aufgerufen und danach die 6 neuen Protokollzeilen lesend angezeigt werden dürfen.
- **Ergebnis:** `{"faellig": false, "unklar": true}`.
- **Anzahlen:**
  - L2: alles 0, außer `unklar_spieltage_ohne_saison` 4.
  - L4: alles 0.
  - L6a: 0/0.
  - L6a-Fotos: 0/0.
  - L7: 0/0/0/0.
  - Zeile `Wochenpruefung`: unklar true, fällig false.
- **Bewertung:** Das Ergebnis passt zu den Anzahlen. ✅ „Unklar“ kommt allein von 4 Spieltagen ohne Saison (bekannt aus L2/L5; erst durch E04 Paket 3 behoben).
- **Folge zur Entscheidung:** PROD hatte laut L5-Konzept ebenfalls 4 Spieltage ohne Saison. Dann wäre die Wochenprüfung in PROD bis E04 Paket 3 **jede Woche rot**.

### DB-MIG-2026-E21-WOCHE – E21 Wochenprüfung der Löschfristen, Datenbankteil (DEV, 23.12.2026)

- **Status:** In DEV eingespielt am 23.12.2026. Projekt `pzazqvvoruqnqhcorbwx`. **Nichts gelöscht, kein Lauf aufgerufen.** Edge Function noch nicht bereitgestellt. PROD nicht ausgeführt.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob in DEV der Datenbankteil der Wochenprüfung mit genau dieser Datei eingespielt und direkt danach die Kontrollabfrage lesend ausgeführt werden darf.
- **Quelle:** `supabase/migrations/20261223100000_e21_weekly_check_dev.sql` (md5 `ade54ab9a810c92ef0b144fe544e3bab`, = `docs/e21-loeschfristen/zeitplan/migration_draft.sql`). Die Datei war vor der Ausführung gepusht (Commit `22495eb`, CI grün Lauf 51355484109). Der übergebene Text ist bytegleich mit der Datei (md5 geprüft).
- **Ausführung:** `apply_migration`, Name `e21_weekly_check_dev`, Ergebnis `success`. **Ledger-Version `20261223145646`**.
- **Inhalt:** `public.e21_weekly_check()` (nur `service_role`). Sie startet die Trockenläufe L2, L4, L6a Notizen, L6a Fotos und L7 und gibt nur `{faellig, unklar}` zurück.
- **Kontrolle (lesend, freigegeben):** alles wie erwartet. ✅
  - Funktion vorhanden: `true`
  - `authenticated`/`anon` dürfen aufrufen: `false/false`
  - `service_role` darf aufrufen: `true`
  - Ledger: `20261223145646 e21_weekly_check_dev`
- **Rückweg:** `supabase/rollback/20261223100000_e21_weekly_check_dev_rollback.sql`, nicht ausgeführt.

### DB-PROD-2026-12-22-01 – PROD: E21 L7 erste Trockenläufe (R7) (22.12.2026)

- **Status:** In PROD ausgeführt. Nur gezählt, **nichts gelöscht**. Projekt `qdugtpzgefpswnnqbusd`. Einzige Änderung: zwei Protokollzeilen in `e21_private.retention_runs` (mode `dry_run`, nur Anzahlen, `paket` `L7`).
- **Vorher:** R5 erledigt (SUPA-2026-032). R6: Der Product Owner hat einen neuen Schlüssel als Supabase-Secret `E21_RETENTION_ACCOUNTS_SECRET` (PROD) und als GitHub-Secret `E21_RETENTION_ACCOUNTS_SECRET_PROD` hinterlegt („Schlüssel hinterlegt“; Wert nicht im Chat).
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob in PROD der Trockenlauf mit `select public.e21_l7_plan();` ausgeführt und danach der GitHub-Ablauf „E21 Kontolauf“ für PROD als Trockenlauf gestartet werden darf.
- **a)** `select public.e21_l7_plan();` → `{"konto_faellig": 0, "konto_unklar": 0, "profilbild_konto": 0, "profilbild_verwaist": 0}` ✅
- **b)** „E21 Kontolauf“ `prod` / `dry_run` (GitHub-Lauf 51168676342) → HTTP 200 mit denselben Zahlen 0/0/0/0 ✅. Der Schlüssel stimmt an beiden Stellen.
- **Bewertung:** In PROD ist derzeit nichts fällig. R8 (Entscheidung) entfällt, R9 (echter Lauf) ist nicht nötig. Weitere Läufe nur auf Freigabe (kein Zeitplan).

### DB-MIG-2026-E21-L7-PROD – E21 Löschfristen L7 (Datenbankteil) in PROD (22.12.2026)

- **Status:** In PROD eingespielt am 22.12.2026. Projekt `qdugtpzgefpswnnqbusd`. **Nichts gelöscht, kein Lauf aufgerufen.** Edge Function noch nicht bereitgestellt.
- **Vorher:** R1 bestanden (DB-READ-2026-12-22-02). R2: Der Product Owner hat in der PROD-App eine Sicherung erstellt („Erstellt“).
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob in PROD der Datenbankteil von L7 mit genau dieser Datei eingespielt und direkt danach die Kontrollabfrage lesend ausgeführt werden darf.
- **Quelle:** `supabase/migrations/20261222100000_e21_l7_accounts_prod.sql` (md5 `2d4208d363f7ea5a983e3cd268cd6613`; Rumpf ab Zeile 3 = DEV-Datei `f9e2296a…`). Der übergebene Text ist bytegleich mit der Datei (md5 geprüft).
- **Ausführung:** `apply_migration`, Name `e21_l7_accounts_prod`, Ergebnis `success`. **Ledger-Version `20261222205322`**.
- **Kontrolle R4 (lesend, freigegeben, `docs/e21-loeschfristen/l7/PROD_R4_NACHKONTROLLE.sql`):** alles wie erwartet. ✅
  - Bausteine 5
  - neue Schutzregeln 10, alte Form 0
  - `actor_user_id` darf leer sein: `YES/YES`
  - `authenticated`/`anon` Plan, `authenticated` Abschluss: `false/false/false`
  - `service_role` Plan/Abschluss/Löschliste schreiben: `true/true/false`
  - `authenticated` Schema `e21_private`: `false`
  - Ledger `20261222205322 e21_l7_accounts_prod`
- **Rückweg:** `supabase/rollback/20261222100000_e21_l7_accounts_prod_rollback.sql`, nicht ausgeführt.

### DB-READ-2026-12-22-02 – PROD: E21 L7 R1 Vorprüfung (22.12.2026)

- **Status:** nur gelesen (Aufbau und Anzahlen, keine Namen, E-Mail-Adressen oder Bilder), nichts geändert. Projekt PROD `qdugtpzgefpswnnqbusd`.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob die Vorprüfung R1 in PROD lesend ausgeführt werden darf.
- **Abfrage:** wörtlich im Chat vorgelegt; Datei `docs/e21-loeschfristen/l7/PROD_R1_VORPRUEFUNG.sql` (md5 `efdcce69…`, ausgeführt ab Zeile 2 ohne Kopfkommentar).
- **Befund A (Ausgangszustand):** A1 4, A2 0, A3 4/2/3, A4 true, A5 5, A6 5, A7 2. ✅ Alles wie erwartet.
- **Befund B (Verweise und Trigger):**
  - B1 mitlöschen 11, leeren 24, verweigern 2. Das ist dieselbe Liste wie in DEV (DB-READ-2026-12-21-04). ✅
  - B2: dieselben 6 Tabellen mit Schreibschutz und dieselben als unschädlich bewerteten Trigger wie in DEV. ✅
  - B3: Trigger beim Löschen gibt es auf `club_members`, `global_user_roles`, `team_members` (je L1 `e21_…_track_access`) und `team_member_roles`. Auf `team_member_roles` sind das `audit_team_role_delete`, `e21_team_member_roles_track_access`, `e22_team_roles_notify`, `e22_team_roles_purge` und `prevent_last_team_admin_removal`.
- **Bewertung B3:** Unschädlich für L7. Ein fälliges Konto hat nach `e21_private.has_any_access` keine Zeile in `club_members`, `team_members`, `team_member_roles` und `global_user_roles`. Beim Löschen des Kontos wird in diesen Tabellen also nichts mitgelöscht, und die Trigger laufen nicht an.
- **Befund C (Konten):**
  - Konten 9, mit Fristdatum 1.
  - Fällig 0; davon in Superadmin-Sicherung 0, mit Wiederherstellungs-Protokoll 0.
  - Unklar ohne Fristdatum 0; Superadmins 1; aktive Sperren 0/0/0.
- **Befund D (Profilbilder):** 1 Datei in 1 Ordner, 0 ohne Verweis, 0 Profile ohne Datei, Speicher-Schutz 1.
- **Befund E (Ledger):** Neueste Version `20261221210045 e04_paket_2a_events_by_date_prod`, wie erwartet.
- **Ergebnis:** R1 bestanden. In PROD wäre heute nichts fällig.

### DB-READ-2026-12-22-01 – PROD: E21 L7-F8 Superadmin-Sicherungstabelle (22.12.2026)

- **Status:** nur gelesen (nur Anzahlen und Anlagedatum, keine Namen oder IDs), nichts geändert. Projekt PROD `qdugtpzgefpswnnqbusd`.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob die Leseabfrage in PROD ausgeführt werden darf, um die Superadmin-Sicherungstabelle zu prüfen.
- **Abfrage:** wörtlich im Chat vorgelegt; Kopie `docs/e21-loeschfristen/l7/PROD_LESEN_SUPERADMIN_SICHERUNG_2026-12-22.sql`.
- **Befund:** `ap02_release_private.superadmin_membership_backup` hat 1 Zeile, angelegt 20.11.2026 22:16 UTC (AP02 PROD); Konto vorhanden 1; noch Superadmin 1; wieder Vereinsmitglied 0; Fristdatum 0.
- **Bewertung:** Die Zeile gehört zum aktiven Superadmin; AP02 ist nicht zurückgedreht. Für L7 ohne Wirkung, solange das Konto Superadmin ist (nie fällig). Entscheidung zu L7-F8 beim Product Owner.

### DB-READ-2026-12-21-06 – DEV: E21 L7 Praxistest, Kontrolle nach dem echten Lauf (21.12.2026)

- **Status:** nur gelesen, nichts geändert. Projekt DEV `pzazqvvoruqnqhcorbwx`.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob die Kontrollabfrage in DEV lesend ausgeführt werden darf.
- **Abfrage:** wörtlich im Chat vorgelegt; Kopie `docs/e21-loeschfristen/l7/DEV_KONTROLLE_2026-12-21.sql`.
- **Befund:** Konto 0, Profil 0, Fristdatum 0, Verweise in Wiederherstellungs-Protokollen 0, Löschliste `l7_deleting` 0, Dateien im Ordner des Kontos 0; Profilbild-Dateien gesamt 2, davon ohne Eintrag 0; Profile mit Bild-Eintrag ohne Datei 0; letzte L7-Protokollzeile `live`, Zahlen wie im Lauf, kein Fehler. ✅
- **Auffällig:** Konten gesamt **18**. Erwartet waren 19 (19 laut DB-READ-2026-12-21-04, +1 Test-Konto, −1 durch den Lauf). Der Lauf hat nachweislich genau 1 Konto gelöscht (Zeilenzahl in `e21_l7_finish` geprüft, `konto_geloescht` 1). **Geklärt:** Laut Product Owner existierte das Konto für „Bauhuistest“ heute Mittag schon (es war bei den 19 dabei): 19 − 1 = 18. ✅ Kein anderes Konto betroffen.

### DB-DEV-2026-12-21-08 – DEV: E21 L7 Praxistest, echter Kontolauf (21.12.2026)

- **Status:** In DEV ausgeführt. **Endgültig gelöscht.** Projekt `pzazqvvoruqnqhcorbwx`. PROD nicht berührt.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob auf GitHub der Ablauf „E21 Kontolauf“ für DEV als echter Lauf gestartet werden darf, der das Konto „Bauhuistest“, sein Profilbild und die 2 alten, ersetzten Profilbilder endgültig löscht.
- **Ausführung:** `gh workflow run e21-retention-accounts.yml --ref develop -f umgebung=dev -f modus=live -f erwartet='{"konto_faellig":1,"konto_unklar":0,"profilbild_konto":1,"profilbild_verwaist":2}'`, GitHub-Lauf 50900630837.
- **Ergebnis:** HTTP 200, `{"konto_geloescht": 1, "konto_uebersprungen": 0, "profilbild_konto_geloescht": 1, "profilbild_verwaist_geloescht": 2, "fehler": 0}`. ✅
- **Gelöscht:** Konto `16178868-d9f3-4e6f-8327-754e46744e48` (Test-Konto „Bauhuistest“ des Product Owners) mit seinem Profilbild; 2 ersetzte Profilbilder älter als 30 Tage.
- **Kontrolle:** Datenbank siehe DB-READ-2026-12-21-06 ✅. App (Product Owner, 22.12.2026): „Anmeldung klappt nicht, Profilbild ist da“ ✅. **DEV-Praxistest L7 bestanden.**

### DB-DEV-2026-12-21-07 – DEV: E21 L7 Praxistest, Trockenlauf über „E21 Kontolauf“ (21.12.2026)

- **Status:** In DEV ausgeführt. Nur gezählt, **nichts gelöscht**. Projekt `pzazqvvoruqnqhcorbwx`. Einzige Änderung: eine Protokollzeile in `e21_private.retention_runs` (mode `dry_run`, `paket` `L7`).
- **Vorher:** Der Ablauf „E21 Kontolauf“ ist mit dem E04-Release auf `main` (main `3d0d27c`, Datei bytegleich mit `develop`, md5 `a4caf5d3…`).
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob auf GitHub der Ablauf „E21 Kontolauf“ für DEV als Trockenlauf gestartet werden darf.
- **Ausführung:** `gh workflow run e21-retention-accounts.yml --ref develop -f umgebung=dev -f modus=dry_run`, GitHub-Lauf 50900371762.
- **Ergebnis:** HTTP 200, `{"konto_faellig": 1, "konto_unklar": 0, "profilbild_konto": 1, "profilbild_verwaist": 2}` – gleich wie DB-DEV-2026-12-21-06. ✅ Schlüssel an beiden Stellen richtig.

### DB-DEV-2026-12-21-06 – DEV: E21 L7 Praxistest, Trockenlauf per SQL mit Test-Konto (21.12.2026)

- **Status:** In DEV ausgeführt. Nur gezählt, **nichts gelöscht**. Projekt `pzazqvvoruqnqhcorbwx`. Einzige Änderung: eine Protokollzeile in `e21_private.retention_runs` (mode `dry_run`, `paket` `L7`).
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob in DEV der L7-Trockenlauf mit `select public.e21_l7_plan();` ausgeführt werden darf.
- **Ergebnis:** `{"konto_faellig": 1, "konto_unklar": 0, "profilbild_konto": 1, "profilbild_verwaist": 2}` – genau wie erwartet (Test-Konto „Bauhuistest“ mit 1 Profilbild, dazu die 2 ersetzten Profilbilder). ✅
- **Nächster Schritt:** „E21 Kontolauf“ DEV Trockenlauf und echter Lauf, sobald der Ablauf mit dem E04-Release auf `main` ist.

### DB-DEV-2026-12-21-05 – DEV: E21 L7 Praxistest, Fristdatum Test-Konto zurückgesetzt (21.12.2026)

- **Status:** In DEV ausgeführt. Projekt `pzazqvvoruqnqhcorbwx`. Eine Zeile geändert, **nichts gelöscht**.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob in DEV das Fristdatum des Test-Kontos „Bauhuistest“ auf „vor 31 Tagen“ zurückgesetzt werden darf.
- **SQL:** `update e21_private.account_access_end set access_ended_at = now() - interval '31 days' where user_id = '16178868-d9f3-4e6f-8327-754e46744e48' returning user_id, access_ended_at;`
- **Ergebnis:** 1 Zeile, `access_ended_at` = `2026-11-20 20:52:46 UTC`. ✅ Das Konto ist damit für den Kontolauf fällig.
- **Nächster Schritt:** Trockenlauf mit dem Ablauf „E21 Kontolauf“, sobald er mit dem E04-Release auf `main` ist; erwartet `konto_faellig` 1, `profilbild_konto` 1, `profilbild_verwaist` 2.

### DB-READ-2026-12-21-05 – DEV: E21 L7 Praxistest, Test-Konto prüfen (21.12.2026)

- **Status:** nur gelesen, nichts geändert. Projekt DEV `pzazqvvoruqnqhcorbwx`.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob die Leseabfrage in DEV ausgeführt werden darf, um das Konto „bauhuistest“ zu finden und seinen Zustand zu prüfen.
- **Abfrage:** wörtlich im Chat vorgelegt; Kopie `docs/e21-loeschfristen/l7/DEV_LESEN_TESTKONTO_2026-12-21.sql`.
- **Befund:** genau 1 Treffer, Konto `16178868-d9f3-4e6f-8327-754e46744e48` (Test-Konto des Product Owners). Einladung angenommen, letzte Anmeldung 21.12.2026 20:32 UTC; Berechtigungen Verein 0, Mannschaft 0, global 0; kein Zugang mehr; **Fristdatum automatisch gesetzt 21.12.2026 20:38 UTC** (L1 wirkt); nicht gesperrt; nicht in Superadmin-Sicherung; Profilbild eingetragen, 1 Datei. ✅ Test-Konto richtig vorbereitet.

### DB-DEV-2026-12-21-04 – DEV: E21 L7 erster Trockenlauf per SQL (21.12.2026)

- **Status:** In DEV ausgeführt. Nur gezählt, **nichts gelöscht**. Projekt `pzazqvvoruqnqhcorbwx`. Einzige Änderung: eine Protokollzeile in `e21_private.retention_runs` (mode `dry_run`, nur Anzahlen, `paket` = `L7`).
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob der Trockenlauf von L7 in DEV mit `select public.e21_l7_plan();` ausgeführt werden darf.
- **Ergebnis:** `{"konto_faellig": 0, "konto_unklar": 0, "profilbild_konto": 0, "profilbild_verwaist": 2}` – wie nach DB-READ-2026-12-21-04 erwartet (die 2 ersetzten Profilbilder).
- **Hinweis:** Der GitHub-Ablauf „E21 Kontolauf“ ist noch nicht auf `main` (Entscheidung: kommt mit dem nächsten E04-PROD-Release). Der echte Lauf und der Praxistest folgen danach.

### DB-MIG-2026-E21-L7 – E21 Löschfristen Paket L7: Konten löschen, Datenbankteil (DEV, 21.12.2026)

- **Status:** In DEV eingespielt am 21.12.2026. Projekt `pzazqvvoruqnqhcorbwx`. **Nichts gelöscht, kein Lauf aufgerufen.** Edge Function noch nicht bereitgestellt. PROD nicht ausgeführt.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob der Datenbankteil von L7 in DEV mit genau dieser Datei eingespielt und direkt danach mit der Kontrollabfrage geprüft werden darf.
- **Quelle:** `supabase/migrations/20261221200000_e21_l7_accounts_dev.sql` (md5 `f9e2296aa8f6d72c6b2a0809bc2bbfaa`, = `docs/e21-loeschfristen/l7/migration_draft.sql`), vor der Ausführung gepusht (Commit `05e22fb`, CI grün Lauf 50887684335); übergebener Text bytegleich (md5 geprüft).
- **Ausführung:** `apply_migration`, Name `e21_l7_accounts_dev`, Ergebnis `success`. **Ledger-Version `20261221201312`**.
- **Inhalt:** Ausnahmeweg für 5 schreibgeschützte Protokolle (je Tabelle `…_no_delete` und `…_no_update` mit Bedingung `e21_private.l7_null_allowed`, Schutzfunktionen unverändert); `actor_user_id` der Wiederherstellungs-Protokolle darf leer sein (Verknüpfung bleibt `RESTRICT`); `e21_private.l7_deleting`, `e21_private.l7_account_due`, `public.e21_l7_plan`, `public.e21_l7_finish`.
- **Kontrolle (lesend, freigegeben):** Bausteine 5; neue Schutzregeln 10, alte Form 0; `actor_user_id` leer erlaubt `YES/YES`; `authenticated`/`anon` Plan, `authenticated` Abschluss `false/false/false`; `service_role` Plan/Abschluss/Löschliste schreiben `true/true/false`; `authenticated` Schema `e21_private` `false`; Ledger `20261221201312 e21_l7_accounts_dev`. ✅
- **Rückweg:** `supabase/rollback/20261221200000_e21_l7_accounts_dev_rollback.sql`, nicht ausgeführt.

### DB-READ-2026-12-21-04 – DEV: E21 L7 Konten, Verweise, Profilbilder (21.12.2026)

- **Status:** nur gelesen (Aufbau und Anzahlen, keine Namen, E-Mail-Adressen oder Bilder), nichts geändert. Projekt DEV `pzazqvvoruqnqhcorbwx`.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob die Abfrage in DEV ausgeführt werden darf.
- **Abfrage:** wörtlich im Chat vorgelegt; Kopie `docs/e21-loeschfristen/l7/DEV_LESEN_2026-12-21.sql` (md5 `bceb3a86…`).
- **Befund:**
  - Konto-Verweise: mitlöschen 11 (wie L4); **leeren 24** (L4-Stand 21 + `club_seasons.created_by`/`closed_by` aus E04 1a + `club_season_migration.migrated_by`); verweigern 2 (`restore_attempts`, `restore_receipts`).
  - Trigger je Zeile bei Ändern auf Tabellen mit Verweis „leeren“: Schreibschutz bei **6 Tabellen** (`team_season_closure_audit`, `matchday_early_suspension_reset_audit`, `matchday_nomination_reminder_audit`, `training_behavior_event_audit`, `training_suspension_audit`, `player_team_transfers`); außerdem `club_seasons` (`e04_club_seasons_guard`, `e04_club_seasons_propagate_dates`), `matchday_nomination_reminders` (`e22_reminders_notify`), `training_suspensions` (`e22_suspensions_notify`).
  - Konten 19; mit Fristdatum 0; fällig 0; ohne Fristdatum/ohne Berechtigung/keine offene Einladung 0; Superadmins 1; Zeilen in Superadmin-Sicherung 1; aktive Konto-Sperren 0.
  - Profilbilder: 4 Dateien in 2 Ordnern, kein Ordner ohne Konto; **2 Dateien ohne Verweis, beide älter als 30 Tage** (ersetzte Bilder); 2 Profile mit Bild, keines ohne Datei; Speicher-Schutz `protect_objects_delete` vorhanden.
- **Bewertung (Quellen im Repository gelesen):** `e22_reminders_notify` und `e22_suspensions_notify` greifen nur bei Änderung von `status`, `e04_club_seasons_propagate_dates` nur bei `start_date`/`end_date` → beim Leeren eines Konto-Verweises ohne Wirkung. `e04_club_seasons_guard` setzt `updated_at` und prüft Überschneidungen → unschädlich. **Den Ausnahmeweg (L7-F4) brauchen genau die 6 Tabellen mit Schreibschutz.** L7-F6 bestätigt: ersetzte Profilbilder bleiben heute liegen.

### DB-PROD-2026-12-21-01 – PROD: E21 L6a erste Trockenläufe (R7) (21.12.2026)

- **Status:** In PROD ausgeführt. Nur gezählt, **nichts gelöscht**. Projekt `qdugtpzgefpswnnqbusd`. Einzige Änderung: zwei Protokollzeilen in `e21_private.retention_runs` (mode `dry_run`, nur Anzahlen, `paket` `L6a` bzw. `L6a-Fotos`).
- **Vorher:** R6 erledigt – Product Owner hat einen neuen Schlüssel als Supabase-Secret `E21_RETENTION_SECRET` (PROD) und GitHub-Secret `E21_RETENTION_SECRET_PROD` hinterlegt („Schlüssel hinterlegt“; Wert nicht im Chat).
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob in PROD der Notizen-Trockenlauf ausgeführt und danach der GitHub-Ablauf „E21 Fotolauf“ für PROD als Trockenlauf gestartet werden darf.
- **a)** `select e21_private.retention_run_l6a();` → `{"notiz_faellig": 0, "foto_altspalte_faellig": 0}` ✅
- **b)** „E21 Fotolauf“ `prod` / `dry_run` (GitHub-Lauf 50877934677) → HTTP 200, `{"foto_datei_faellig": 0, "foto_verwaist": 0}` ✅ (Schlüssel an beiden Stellen richtig).
- **Bewertung:** In PROD ist derzeit nichts fällig. R8 (Entscheidung) entfällt, R9 (echter Lauf) nicht nötig. Weitere Läufe nur auf Freigabe (kein Zeitplan).

### DB-MIG-2026-E21-L6a-PROD – E21 Löschfristen L6a (Datenbankteil) in PROD (21.12.2026)

- **Status:** In PROD eingespielt am 21.12.2026. Projekt `qdugtpzgefpswnnqbusd`. Release-Schritte R3 und R4 aus `docs/prod-release/E21_L6A_PROD_RELEASE_PLAN_2026-12-21.md`; vorher R1 (DB-READ-2026-12-21-03) bestanden und R2 (Sicherung durch den Product Owner in der PROD-App: „Sicherung erstellt“) erledigt. **Nichts gelöscht, kein Lauf aufgerufen.** Edge Function in PROD noch nicht bereitgestellt.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob in PROD der Datenbankteil von L6a mit genau dieser Datei eingespielt und direkt danach mit der Kontrollabfrage geprüft werden darf.
- **Quelle:** `supabase/migrations/20261221110000_e21_l6a_photos_notes_prod.sql` (md5 `575f2170fb8d46b125349837f7c78461`, Rumpf ab Zeile 3 = DEV `e1f048f1…`), vor der Ausführung gepusht (Commit `500cd33`); übergebener Text bytegleich mit der Datei (md5 geprüft).
- **Ausführung:** `apply_migration`, Name `e21_l6a_photos_notes_prod`, Ergebnis `success`. **Ledger-Version `20261221175223`**.
- **Nachkontrolle R4 (lesend):** L6a-Funktionen 3; `authenticated` `false/false/false`; `service_role` Notiz-Lauf/Plan/Abschluss `false/true/true`; `anon` Plan `false`; neueste Ledger-Version `20261221175223 e21_l6a_photos_notes_prod`. ✅
- **Rückweg:** `supabase/rollback/20261221110000_e21_l6a_photos_notes_prod_rollback.sql` (md5 `f52f12d2…`), nicht ausgeführt.

### DB-READ-2026-12-21-03 – PROD: E21 L6a Vorprüfung R1 (21.12.2026)

- **Status:** nur gelesen (Aufbau und Anzahlen, keine Namen, Notiztexte oder Bilder), nichts geändert. Projekt PROD `qdugtpzgefpswnnqbusd`.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob die Vorprüfung R1 für L6a in PROD mit der vorgelegten Abfrage ausgeführt werden darf.
- **Abfrage:** wörtlich in `docs/prod-release/E21_L6A_PROD_RELEASE_PLAN_2026-12-21.md` §5 (unverändert übergeben, md5 des Abfragetexts `b0b124e7…`).
- **Befund:** L1/L2 4 ✅; L6a 0 ✅; Spalten `players` 6 ✅, `storage.objects` 3 ✅; Trigger `players_updated_at` 1 ✅, `protect_objects_delete` 1 ✅; Spieler 45, mit Notiz 2, mit Foto-Datei 0, Foto Altspalte 0; Dateien in `player-photos` 0; fällig: Notiz 0, Foto-Datei 0, Foto Altspalte 0; Dateien ohne Verweis 0; aktive Sperren 0; letzte Ledger-Versionen `20261220210846` (L4 PROD), `20261220210806` (L4a PROD), `20261220195300` (E04 1a PROD).
- **Bewertung:** **R1 bestanden.** In PROD wäre derzeit nichts fällig.

### DB-MIG-2026-E21-L6a – E21 Löschfristen Paket L6a: Fotos und Notizen, Funktionen (DEV, 21.12.2026)

- **Status:** In DEV eingespielt am 21.12.2026. Projekt `pzazqvvoruqnqhcorbwx`. **Nichts gelöscht, kein Lauf aufgerufen.** Edge Function noch nicht bereitgestellt. PROD nicht ausgeführt.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob der Datenbankteil von L6a in DEV eingespielt und direkt danach mit der vorgelegten Abfrage kontrolliert werden darf.
- **Quelle:** `supabase/migrations/20261221100000_e21_l6a_photos_notes_dev.sql` (md5 `e1f048f1e169aa167c7fc72f69a18ef0`, = `docs/e21-loeschfristen/l6a/migration_draft.sql`), vor der Ausführung gepusht (Commit `0511726`, CI grün Lauf 50747995405), unverändert übergeben.
- **Ausführung:** `apply_migration`, Name `e21_l6a_photos_notes_dev`, Ergebnis `success`. **Ledger-Version `20261221113229`**.
- **Kontrolle (lesend, freigegeben):** L6a-Funktionen 3; `authenticated` darf Notiz-Lauf/Foto-Plan/Foto-Abschluss `false/false/false`; `service_role` darf Foto-Plan/Foto-Abschluss `true/true`; `anon` darf Foto-Plan `false`; Ledger `20261221113229 = e21_l6a_photos_notes_dev`. ✅ (Die erste Kontrollabfrage kam wegen eines Neustarts der Sitzung nicht zur Ausführung; sie wurde unverändert einmal ausgeführt.)
- **Rückweg:** `supabase/rollback/20261221100000_e21_l6a_photos_notes_dev_rollback.sql`, nicht ausgeführt.

### DB-READ-2026-12-21-01 – DEV: E21 L6a Fotos, Notizen, Dateispeicher (21.12.2026)

- **Status:** nur gelesen (Anzahlen und Datenbankaufbau, keine Namen, Notiztexte oder Bilder), nichts geändert. Projekt DEV `pzazqvvoruqnqhcorbwx`.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob die Abfrage in DEV ausgeführt werden darf.
- **Abfrage:** wörtlich im Chat vorgelegt; Kopie in `docs/e21-loeschfristen/l6a/KONZEPT.md` §7 beschrieben.
- **Befund:** Spieler mit Foto 2 (Altspalte 0); fällig: Fotos 0, Notizen 0; durch Wechsel inaktiv 2, davon mit Foto 0; geteilte Foto-Verweise 0; Dateien in `player-photos` 2, ohne Verweis 0; Verweise ohne Datei 0; `postgres` hat DELETE-Recht auf `storage.objects`, **aber Trigger `protect_objects_delete` → `protect_delete`** (Supabase-Schutz gegen direktes Löschen per SQL); Trigger auf `players` 10, darunter `players_updated_at` → `set_updated_at` und `e22_players_notify` (nur bei Änderung von `active`); `pg_net` nicht installiert, `pg_cron` 1.6.4.
- **Bewertung:** Fotos müssen über die Speicher-Schnittstelle gelöscht werden (L6a-F3 bestätigt). Ohne `pg_net` kann die Datenbank die Edge Function nicht selbst aufrufen; der Aufruf muss von außen kommen (Entscheidung offen). Beim Mannschaftswechsel behält der alte Eintrag kein Foto. Das Leeren einer Notiz löst keine E22-Meldung aus.

### DB-PROD-2026-12-20-01 – PROD: E21 L4 erster Trockenlauf (R6) (20.12.2026)

- **Status:** In PROD ausgeführt. Nur gezählt, **nichts gelöscht**. Projekt `qdugtpzgefpswnnqbusd`. Einzige Änderung: eine Protokollzeile in `e21_private.retention_runs` (mode `dry_run`, nur Anzahlen, `paket` = `L4`).
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob der Trockenlauf R6 in PROD ausgeführt werden darf.
- **Aufruf:** `select e21_private.retention_run_l4();`
- **Ergebnis:** alle Kategorien **0** (`einladung_90t_loeschbar` 0, `einladung_unklar` 0, alle Protokoll-Kategorien 0).
- **Bewertung:** In PROD ist derzeit nichts fällig. R7 (Entscheidung zu Testverein-Einladungen) entfällt, R8 (echter Lauf) nicht nötig. Weitere Läufe nur auf Freigabe (L4-F2, kein Zeitplan).

### DB-MIG-2026-E21-L4-L4a-PROD – E21 Löschfristen L4a + L4 in PROD (20.12.2026)

- **Status:** In PROD eingespielt am 20.12.2026. Projekt `qdugtpzgefpswnnqbusd`. Release-Schritte R3, R4 und R5 aus `docs/prod-release/E21_L4_PROD_RELEASE_PLAN_2026-12-20.md`; vorher R1 (DB-READ-2026-12-20-10) bestanden und R2 (Sicherung durch den Product Owner) erledigt. **Nichts gelöscht, kein Lauf aufgerufen.**
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob in PROD erst L4a und dann L4 eingespielt und direkt danach mit der vorgelegten Abfrage kontrolliert werden darf.
- **Quellen:** `supabase/migrations/20261220210500_e21_l4a_audit_row_triggers_prod.sql` (md5 `3c1b9a1ac79e06def0d0a51d8293b456`, Rumpf = DEV `63a53478…`) und `supabase/migrations/20261220211000_e21_l4_retention_run_prod.sql` (md5 `639db2acf8df7b8edf092ce2f54f54a6`, Rumpf = DEV `f22a7090…`), vor der Ausführung gepusht (Commit `f3b8a2a`), unverändert übergeben.
- **Ausführung:** `apply_migration` `e21_l4a_audit_row_triggers_prod` → `success`, **Ledger `20261220210806`**; danach `apply_migration` `e21_l4_retention_run_prod` → `success`, **Ledger `20261220210846`**.
- **Nachkontrolle R5 (lesend):** je Tabelle (`team_season_closure_audit`, `matchday_early_suspension_reset_audit`, `matchday_nomination_reminder_audit`) genau `…_no_update_delete` (je Zeile, delete/update) und `…_no_truncate` (je Anweisung, truncate), kein `…_no_mutation`; L4-Funktionen 2; `authenticated`/`service_role` dürfen aufrufen `false`/`false`; Löschliste 0; Ledger nach `20261220195300` genau die zwei neuen Einträge. ✅
- **Rollback:** `supabase/rollback/20261220211000_e21_l4_retention_run_prod_rollback.sql` (md5 `03f4d8c4…`) und `supabase/rollback/20261220210500_e21_l4a_audit_row_triggers_prod_rollback.sql` (md5 `d2f36f83…`), nicht ausgeführt.

### DB-READ-2026-12-20-10 – PROD: E21 L4/L4a Vorprüfung R1 (20.12.2026)

- **Status:** nur gelesen (nur Datenbankaufbau, keine Inhalte), nichts geändert. Projekt PROD `qdugtpzgefpswnnqbusd`.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob die Vorprüfung R1 in PROD mit der vorgelegten Abfrage ausgeführt werden darf.
- **Abfrage:** wörtlich in `docs/prod-release/E21_L4_PROD_RELEASE_PLAN_2026-12-20.md` §5.
- **Befund:** L1/L2 4 ✅; L4 0 ✅; alte Schutzform 3 ✅; Schutzfunktionen md5 `5686a956…`, `475a72df…`, `377dafdb…` = DEV ✅; weitere Tabellen mit Schutz je Anweisung 0 ✅; Konto-Verweise mitlöschen/leeren/verweigern/sonst **11/23/2/0**; Dateispeicher 0 ✅; `postgres` darf Konten löschen `true` ✅; Superadmin-Sicherungstabelle vorhanden; letzte Ledger-Version `20261220195300`.
- **Bewertung der zwei Abweichungen vom Plan:** (1) „leeren“ 23 statt 21: Die zwei zusätzlichen Spalten sind `club_seasons.created_by` und `closed_by` aus E04 Paket 1a (in DEV seit `20261220184306`, also nach DB-READ-2026-12-20-04, und schon vor dem DEV-Praxistest von L4 vorhanden). L4 prüft Spuren allgemein über alle Fremdschlüssel, die beiden Spalten zählen automatisch als Spur. Kein Handlungsbedarf. (2) Ledger `20261220195300` = `e04_paket_1a_club_seasons_prod` (DB-MIG-2026-E04-1A-PROD), bekannt. **R1 bestanden.**

### DB-DEV-2026-12-20-07 – DEV: E21 L4 Praxistest, echter Lauf – Test-Einladung gelöscht (20.12.2026)

- **Status:** In DEV ausgeführt. **1 Konto endgültig gelöscht** (Test-Einladung `040273f2-2de0-410d-bb80-2d68631bddc8`, Mannschaft „DEV Mannschaft“, Verein „TuS Hoberge“; nicht G-Junioren). Projekt `pzazqvvoruqnqhcorbwx`. Wiederholung von DB-DEV-2026-12-20-06 nach L4a (DB-MIG-2026-E21-L4a).
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob das Test-Konto in DEV mit dem echten Löschlauf (a vorher zählen, b echter Lauf, c nachher kontrollieren) endgültig gelöscht werden darf.
- **a) Vorher:** Konten 20, Profile 20, Vereinszuordnungen 16, Mannschaftszuordnungen 16, Spieler 53, Trainings 39, Spieltage 27, Anwesenheiten 209, Rollenprotokoll 65.
- **b) Echter Lauf:** `select e21_private.retention_run_l4(true, '{"einladung_90t_loeschbar": 1, "einladung_unklar": 0, "protokoll_12m_wiederherstellung_versuche": 0, "protokoll_12m_wiederherstellung_belege": 0, "protokoll_12m_rollenaenderungen": 0, "protokoll_12m_e22_laeufe": 0, "protokoll_12m_e21_laeufe": 0}'::jsonb);` → Ergebnis wie erwartet (`einladung_90t_loeschbar` 1, Rest 0); eine Protokollzeile `live` in `e21_private.retention_runs`.
- **c) Nachher:** Konten 19, Profile 19, Vereinszuordnungen 15, Mannschaftszuordnungen 15, Spieler 53, Trainings 39, Spieltage 27, Anwesenheiten 209, Rollenprotokoll 66 (+1: Eintrag „Rolle entfernt“ durch `log_team_role_change`, läuft nach 12 Monaten ab). Test-Konto: Konto 0, Profil 0, Zuordnungen und Rollen 0.
- **Bewertung:** Bestanden auf Datenbankebene, genau wie erwartet. Sichtprüfung in der DEV-App durch den Product Owner: „Test-Person ist weg“. **Praxistest bestanden.**

### DB-MIG-2026-E21-L4a – E21 Löschfristen Paket L4a: Schreibschutz dreier Protokolle je Zeile (DEV, 20.12.2026)

- **Status:** In DEV eingespielt am 20.12.2026. Projekt `pzazqvvoruqnqhcorbwx`. **Ändert keine Daten**, nur drei Trigger. PROD nicht ausgeführt.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob L4a in DEV eingespielt und direkt danach mit der vorgelegten Abfrage kontrolliert werden darf.
- **Quelle:** `supabase/migrations/20261220210000_e21_l4a_audit_row_triggers_dev.sql` (md5 `63a53478670925d4eb8bd709979ecfbd`, = `docs/e21-loeschfristen/l4a/migration_draft.sql`), vor der Ausführung gepusht (Commit `0e1cace`, CI grün Lauf 50676217060), unverändert übergeben.
- **Ausführung:** Supabase-MCP `apply_migration`, Name `e21_l4a_audit_row_triggers_dev`, Ergebnis `success`. **Ledger-Version `20261220203204`**.
- **Kontrolle (lesend, freigegeben):** je Tabelle (`team_season_closure_audit`, `matchday_early_suspension_reset_audit`, `matchday_nomination_reminder_audit`) genau `…_no_update_delete` (je Zeile, delete/update) und `…_no_truncate` (je Anweisung, truncate); kein `…_no_mutation` mehr. Ledger nach `20261220201538`: nur `20261220203204` = `e21_l4a_audit_row_triggers_dev`.
- **Rückweg:** `supabase/rollback/20261220210000_e21_l4a_audit_row_triggers_dev_rollback.sql` (stellt die Trigger je Anweisung wieder her), nicht ausgeführt.

### DB-READ-2026-12-20-09 – DEV: E21 L4 Trigger auf Tabellen mit Konto-Verweis (20.12.2026)

- **Status:** nur gelesen (nur Datenbankaufbau), nichts geändert. Projekt DEV `pzazqvvoruqnqhcorbwx`.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob die Abfrage in DEV ausgeführt werden darf.
- **Abfrage:** alle nicht-internen Trigger auf Tabellen mit Fremdschlüssel auf `auth.users`, mit Ebene, Ereignissen und md5 der Funktion; wörtlich im Chat vorgelegt.
- **Befund (41 Trigger):** Schreibschutz **je Anweisung für UPDATE/DELETE** (bricht jede Kontolöschung ab) bei genau drei Tabellen:
  - `team_season_closure_audit` – `team_season_closure_audit_no_mutation` → `e05_reject_season_closure_audit_mutation` (md5 `5686a9568b2cf4d9bc7250ebb3d830fa`), delete/update/truncate;
  - `matchday_early_suspension_reset_audit` – `matchday_early_suspension_reset_audit_no_mutation` → `e05_reject_early_reset_audit_mutation` (md5 `475a72df9d0030b3e489f8e6a4ab4cf2`), delete/update/truncate;
  - `matchday_nomination_reminder_audit` – `matchday_nomination_reminder_audit_no_mutation` → `epic23_reject_nomination_reminder_audit_mutation` (md5 `377dafdbed78bae7bdbc3980134ef871`), delete/update/truncate.
  - Bereits richtig gebaut (je Zeile für UPDATE/DELETE, je Anweisung nur TRUNCATE): `training_behavior_event_audit`, `training_suspension_audit`, `player_team_transfers`.
  - Weitere relevante Trigger je Zeile beim Mitlöschen: `team_member_roles` → `log_team_role_change` (schreibt einen Eintrag ins Rollenprotokoll), `prevent_last_team_admin_removal`, E22-Meldungen (prüfen, ob das Konto noch existiert).
- **Bewertung:** Korrektur als Paket L4a: die drei Trigger auf „je Zeile“ (UPDATE/DELETE) plus „je Anweisung“ (nur TRUNCATE) umbauen, Funktionen unverändert. Siehe `docs/e21-loeschfristen/l4/KONZEPT.md` §9.

### DB-DEV-2026-12-20-06 – DEV: E21 L4 Praxistest, echter Lauf abgebrochen – nichts gelöscht (20.12.2026)

- **Status:** In DEV aufgerufen, **abgebrochen, nichts gelöscht, nichts geändert** (ganze Transaktion zurückgerollt, auch keine Protokollzeile). Projekt `pzazqvvoruqnqhcorbwx`.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob das Test-Konto mit dem echten Löschlauf (a vorher zählen, b echter Lauf, c nachher kontrollieren) endgültig gelöscht werden darf.
- **a) Vorher:** Konten 20, Profile 20, Vereinszuordnungen 16, Mannschaftszuordnungen 16, Spieler 53, Trainings 39, Spieltage 27, Anwesenheiten 209, Rollenprotokoll 65.
- **b) Echter Lauf** (`retention_run_l4(true, <Zahlen aus DB-DEV-2026-12-20-05>)`): Fehler `P0001: Season closure audit is append-only` aus `public.e05_reject_season_closure_audit_mutation()`. Ursache: Beim Löschen eines Kontos setzt die Datenbank `team_season_closure_audit.closed_by` über den Fremdschlüssel (ON DELETE SET NULL) auf leer. Dafür führt sie ein UPDATE aus – auch wenn keine Zeile betroffen ist. Der Schreibschutz-Trigger `team_season_closure_audit_no_mutation` ist **je Anweisung** (`for each statement`) definiert und bricht deshalb immer ab.
- **c) Nachher:** alle Zahlen wie vorher; Test-Konto vorhanden (Konto 1, Profil 1, Zuordnungen und Rollen 3).
- **Bewertung:** Die Sicherung von L4 hat gegriffen (Abbruch ohne Teilergebnis). **Befund mit Tragweite:** Solange diese Schreibschutz-Trigger je Anweisung bestehen, lässt sich **gar kein Konto** löschen (auch nicht über das Supabase-Dashboard). Gleiche Bauart auch bei weiteren Protokolltabellen aus E05/Epic 23 (Repo: Sperr-, Rücksetzungs- und Vormerkungsprotokolle). Betrifft L4 und L7. Die isolierte L4-Testumgebung hatte diese Trigger nicht. Weiteres Vorgehen: Trigger in DEV lesen (eigene Freigabe), Korrektur als eigenes Paket vorschlagen.

### DB-DEV-2026-12-20-05 – DEV: E21 L4 Praxistest, Trockenlauf mit Test-Einladung (20.12.2026)

- **Status:** In DEV ausgeführt. Nur gezählt, **nichts gelöscht**; eine Protokollzeile (`dry_run`, `paket` L4). Projekt `pzazqvvoruqnqhcorbwx`.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob der Trockenlauf in DEV ausgeführt werden darf.
- **Aufruf:** `select e21_private.retention_run_l4();`
- **Ergebnis:** `einladung_90t_loeschbar` **1**, `einladung_unklar` 0, alle Protokoll-Kategorien 0. Wie erwartet: Die Test-Einladung hat keine Spuren.

### DB-DEV-2026-12-20-04 – DEV: E21 L4 Praxistest, Einladungsdatum des Test-Kontos zurückgestellt (20.12.2026)

- **Status:** In DEV ausgeführt, 1 Zeile geändert. Projekt `pzazqvvoruqnqhcorbwx`. Nichts gelöscht.
- **Freigabe des Nutzers:** „Ja, DEV Mannschaft ist nicht G-Junioren“ auf die Frage, ob „DEV Mannschaft“ eine andere Mannschaft als die G-Junioren ist und ob das Einladungsdatum des Test-Kontos um 100 Tage zurückgestellt werden darf.
- **SQL:** `update auth.users set invited_at = invited_at - interval '100 days' where id = '040273f2-2de0-410d-bb80-2d68631bddc8' and invited_at = '2026-12-20 20:22:19.803327+00' and email_confirmed_at is null and last_sign_in_at is null returning id, invited_at;`
- **Ergebnis:** 1 Zeile; `invited_at` jetzt `2026-09-11 20:22:19.803327+00`.
- **Zweck:** Nachstellen einer seit über 90 Tagen unbeantworteten Einladung für den L4-Praxistest.

### DB-READ-2026-12-20-08 – DEV: E21 L4 Praxistest, Test-Einladung gefunden (20.12.2026)

- **Status:** nur gelesen, nichts geändert. Projekt DEV `pzazqvvoruqnqhcorbwx`. E-Mail-Adresse nicht gelesen.
- **Vorher in der DEV-App (Product Owner):** Test-Person eingeladen, Link in der Einladungs-Mail nicht angeklickt.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob die Abfrage in DEV ausgeführt werden darf.
- **Abfrage:** Konten mit `invited_at` in der letzten Stunde und nie bestätigt; Kennung, Einladungszeitpunkt, bestätigt/angemeldet, Mannschafts- und Vereinsnamen; wörtlich im Chat vorgelegt.
- **Befund:** genau 1 Konto, `040273f2-2de0-410d-bb80-2d68631bddc8`, eingeladen 20.12.2026 20:22:19 UTC, nie bestätigt, nie angemeldet, Mannschaft „DEV Mannschaft“, Verein „TuS Hoberge“.

### DB-DEV-2026-12-20-03 – DEV: E21 L4 erster Trockenlauf (20.12.2026)

- **Status:** In DEV ausgeführt. Nur gezählt, **nichts gelöscht**. Projekt `pzazqvvoruqnqhcorbwx`. Einzige Änderung: eine Protokollzeile in `e21_private.retention_runs` (mode `dry_run`, nur Anzahlen, `paket` = `L4`).
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob der Trockenlauf von L4 in DEV ausgeführt werden darf.
- **Aufruf:** `select e21_private.retention_run_l4();`
- **Ergebnis:** alle Kategorien 0 (`einladung_90t_loeschbar` 0, `einladung_unklar` 0, `protokoll_12m_wiederherstellung_versuche` 0, `protokoll_12m_wiederherstellung_belege` 0, `protokoll_12m_rollenaenderungen` 0, `protokoll_12m_e22_laeufe` 0, `protokoll_12m_e21_laeufe` 0).
- **Bewertung:** In DEV ist nach L4 nichts fällig. Ein Praxistest des echten Löschens braucht eine gezielte Test-Einladung (eigene Freigabe).

### DB-MIG-2026-E21-L4 – E21 Löschfristen Paket L4: erste echte Löschung, Funktionen (DEV, 20.12.2026)

- **Status:** In DEV eingespielt am 20.12.2026. Projekt `pzazqvvoruqnqhcorbwx`. **Nichts gelöscht, kein Lauf aufgerufen.** PROD nicht ausgeführt.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob L4 in DEV eingespielt und direkt danach mit der vorgelegten Abfrage kontrolliert werden darf.
- **Quelle:** `supabase/migrations/20261220200000_e21_l4_retention_run_dev.sql` (md5 `f22a7090a98abaa05461e6476e436843`, = `docs/e21-loeschfristen/l4/migration_draft.sql`), vor der Ausführung gepusht (Commit `d38c146`), unverändert übergeben.
- **Ausführung:** Supabase-MCP `apply_migration`, Name `e21_l4_retention_run_dev`. Das Werkzeug meldete nach 230 s eine Zeitüberschreitung (Ergebnis unbekannt); die anschließende Kontrolle zeigt, dass die Migration angekommen ist.
- **Kontrolle (lesend, freigegeben):** L4-Funktionen 2; Nutzer dürfen aufrufen `false`; `service_role` darf aufrufen `false`; Löschliste 0; neueste Ledger-Version **`20261220201538`**. Zuordnung lesend bestätigt (Freigabe „Ja“, Abfrage auf `supabase_migrations.schema_migrations` ab `20261220184306`): `20261220184306` = `e04_paket_1a_club_seasons_dev`, `20261220201538` = `e21_l4_retention_run_dev`; L4 genau einmal eingetragen.
- **Wirkung:** `e21_private.l4_account_has_traces(uuid)`, `e21_private.retention_run_l4(boolean, jsonb)`; nur für das System aufrufbar.
- **Rückweg:** `supabase/rollback/20261220200000_e21_l4_retention_run_dev_rollback.sql` (entfernt nur die beiden Funktionen).

### DB-READ-2026-12-20-07 – DEV: E21 L4 Recht zum Löschen von Konten, Verweise im Dateispeicher (20.12.2026)

- **Status:** nur gelesen (Rechte und Datenbankaufbau), nichts geändert. Projekt DEV `pzazqvvoruqnqhcorbwx`.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob die Abfrage in DEV ausgeführt werden darf.
- **Abfrage:** `has_table_privilege('postgres','auth.users','DELETE')`, Eigentümer von `auth.users`, Fremdschlüssel aus Schema `storage` auf `auth.users`; wörtlich im Chat vorgelegt.
- **Befund:** `postgres` darf in `auth.users` löschen (`true`); Eigentümer `supabase_auth_admin`; keine Verweise aus `storage`.
- **Bewertung:** Der L4-Weg (Löschen per Datenbankfunktion) ist in DEV möglich. Vor PROD dieselbe Prüfung in der PROD-Vorprüfung.

### DB-READ-2026-12-20-06 – DEV: E21 L4 Zählung `team_role_change_log` (20.12.2026)

- **Status:** nur gelesen (nur Anzahlen), nichts geändert. Projekt DEV `pzazqvvoruqnqhcorbwx`.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob die Zählung in DEV ausgeführt werden darf.
- **Abfrage:** `count(*)`, Anzahl mit `changed_at` älter als 12 Monate, ältestes Datum; wörtlich im Chat vorgelegt.
- **Befund:** 64 Einträge, davon 0 älter als 12 Monate, ältester Eintrag 25.10.2026.
- **Bewertung:** In DEV ist nichts fällig. Ein Test des echten Löschens braucht künstlich gealterte Testeinträge (isoliert in der lokalen/CI-Prüfung; in DEV nur nach eigener Freigabe).

### DB-READ-2026-12-20-05 – DEV: E21 L4 Aufbau `team_role_change_log` (20.12.2026)

- **Status:** nur gelesen (nur Datenbankaufbau), nichts geändert. Projekt DEV `pzazqvvoruqnqhcorbwx`.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob die Abfrage in DEV ausgeführt werden darf.
- **Abfrage:** Spalten (`information_schema.columns`), Trigger (`pg_trigger`) und Fremdschlüssel (`pg_constraint`) der Tabelle; wörtlich im Chat vorgelegt.
- **Befund:** Spalten `id` bigint, `team_id` uuid, `affected_user_id` uuid (Pflicht), `actor_user_id` uuid (optional), `role` text, `action` text, `changed_at` timestamptz (Pflicht). Keine Trigger. Ein Fremdschlüssel: `team_id` → `teams(id)` ON DELETE CASCADE. Kein Fremdschlüssel auf Konten.
- **Bewertung:** Fristbeginn `changed_at`; Löschen nicht durch Trigger gesperrt. Siehe `docs/e21-loeschfristen/l4/KONZEPT.md` §7.

### DB-READ-2026-12-20-04 – DEV: E21 L4 Verweise auf Benutzerkonten (20.12.2026)

- **Status:** nur gelesen (nur Datenbankaufbau, keine Inhalte), nichts geändert. Projekt DEV `pzazqvvoruqnqhcorbwx`.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob die Abfrage in DEV ausgeführt werden darf.
- **Abfrage:** Fremdschlüssel auf `auth.users` mit Löschverhalten (`pg_constraint`) und uuid-Spalten mit Kontonamen-Muster ohne Fremdschlüssel (`information_schema.columns`); wörtlich im Chat vorgelegt.
- **Befund (36 Zeilen):**
  - *mitlöschen (11):* `profiles.id`, `club_members`, `team_members`, `team_member_roles`, `global_user_roles`, `user_club_context`, `user_team_context`, `training_trainers`, `matchday_trainers`, `user_notifications.recipient_id`, `e21_private.account_access_end`.
  - *leeren (21):* Urheber-/Änderungsspalten (`created_by`, `closed_by`, `updated_by`, `awarded_by`, `voided_by`, `granted_by`, `revoked_by`, `cancelled_by`, `changed_by`, `transferred_by`, `actor_id`) in Saison-, Disziplin-, Wechsel-, Empfehlungs- und Benachrichtigungstabellen.
  - *verweigern (2):* `ap_br02_private.restore_attempts.actor_user_id`, `restore_receipts.actor_user_id`.
  - *ohne Fremdschlüssel (4):* `public.club_member_roles.user_id`, `public.team_role_change_log.actor_user_id` und `.affected_user_id`, `ap02_release_private.superadmin_membership_backup.user_id`.
- **Bewertung:** Siehe `docs/e21-loeschfristen/l4/KONZEPT.md` §7.

### DB-DATA-2026-E04-3C-PROD-TV – PROD: Überführung Verein TV (25.12.2026)

- **Status:** In PROD ausgeführt am 25.12.2026, 16:04 Uhr, Projekt `qdugtpzgefpswnnqbusd`.
- **Freigabe des Nutzers:** Vorgehen A (kurzer Weg, C1 vom selben Tag gilt weiter); neue Sicherung von PROD unmittelbar vorher durch den Product Owner (bestätigt); Überführung vom Product Owner selbst im Assistenten auf kadassist.de.
- **Ausführung:** Vereinssaison „2026/2027“ (01.07.2026–30.06.2027) über „Saison anlegen“ angelegt, danach `e04_migrate_club` mit Fingerabdruck der Vorschau.
- **Wirkung:** Verein überführt; für die Testmannschaft Mannschaftssaison „2026/2027“ neu angelegt und zugeordnet; 5 Trainings ohne Saison dieser Saison zugeordnet; keine Spieltage, keine Karten oder Sperren betroffen.
- **Protokoll:** 1 Eintrag in `e04_club_migration_log` (events 5, team_seasons_linked 0, team_seasons_created 1, events_moved 5), nicht zurückgenommen.
- **Rücknahme:** nur über `e04_revert_club_migration` mit eigener Freigabe.

### DB-MIG-2026-E04-4A-PROD – E04 Paket 4a: Laufende Saison nach Datum und Saisonabschluss (PROD, 26.12.2026)

- **Status:** In PROD ausgeführt am 26.12.2026, Projekt `qdugtpzgefpswnnqbusd`. **Ledger-Version `20261226213914`**.
- **Freigabe des Nutzers:** „Sicherung fertig, 4a in PROD einspielen“ (Sicherung unmittelbar vorher durch den Product Owner).
- **Quelle:** `supabase/migrations/20261226230000_e04_paket_4a_season_closure_prod.sql` (md5 `84e5c49f9af689b506257441044bfaa7`, Commit `2289bb1`), Rumpf ab Zeile 3 = DEV-Datei.
- **Ausführung:** Supabase-MCP `apply_migration`, Name `e04_paket_4a_season_closure_prod`, Ergebnis `success`.
- **Wirkung:** wie DB-MIG-2026-E04-4A (DEV). Pre- und Postflight bestanden, bestehende Daten unverändert, keine Saison abgeschlossen. Die App in PROD ist noch ohne 4b.
- **Nachkontrolle (nur lesend, SQL wörtlich im Chat vorgelegt; Freigabe „Ja, Nachkontrolle in PROD ausführen und Dokumentation auf develop pushen“):** neue Funktionen 8; angepasste Funktionen 11; Trigger 5; Abschluss für `authenticated` ausführbar `true`, für `anon` `false`; Protokoll für `authenticated` lesbar `false`, Einträge 0; Vereine 2, überführt 2, Vereinssaisons 2, davon abgeschlossen 0, Mannschaftssaisons 2, offene Sperren 0, offene Sperrausgleiche 0 (unverändert gegenüber DB-READ-2026-12-26-E04-21). ✅
- **Rollback:** `supabase/rollback/20261226230000_e04_paket_4a_season_closure_prod_rollback.sql` (md5 `00388a0a56076f8c2bf62b6316c06955`), nicht ausgeführt. Bricht ab, sobald ein Abschluss protokolliert ist.

### DB-MIG-2026-E04-5C-PROD – E04 Paket 5c: Löschfristen der Saisonplanung (PROD, 29.12.2026)

- **Status:** In PROD ausgeführt am 29.12.2026, Projekt `qdugtpzgefpswnnqbusd`.
- **Freigabe des Nutzers:** „Ja, 5c in PROD einspielen“.
- **Quelle:** `supabase/migrations/20261229181000_e04_paket_5c_plan_retention_prod.sql` (md5 `e327a87ca60ee1729ef10b0bf8d8146b`, Commit `d672760`; Rumpf ab Zeile 3 = DEV-Datei).
- **Ausführung:** Supabase-MCP `apply_migration`, Name `e04_paket_5c_plan_retention_prod`, Ergebnis `success`. **Ledger-Version `20261229125635`**.
- **Vorprüfung direkt davor (`docs/e04-paket-5c/vorpruefung.sql`):** Voraussetzungen erfüllt, 5c und E21 L5c nicht vorhanden, beide Textstellen genau einmal, Verweise 0, nur der bekannte Lösch-Trigger, Planungen 0, Ausführungen 0.
- **Wirkung:** wie DB-MIG-2026-E04-5C in DEV. Keine Daten gelöscht oder geändert.
- **Nachkontrolle (nur lesend, `docs/e04-paket-5c/nachkontrolle.sql`):** neue Tabellen 2, neue Funktionen 2, Schutzregeln 3 (davon 1 mit Ausnahme), beide Funktionen angepasst, Zugriff für Nutzer 0, Wochenprüfung nur für den Dienst, Merker 0, Ausnahmeliste 0, Planungen 0, Ausführungen 0. ✅
- **Nicht ausgeführt:** Wochenprüfung in PROD nach der Migration; der nächste Lauf ist der planmäßige am Montag (04.01.2027).
- **Rollback:** `supabase/rollback/20261229181000_e04_paket_5c_plan_retention_prod_rollback.sql` (md5 `11b27b92a009ae76d84df1b9169434fd`), nicht ausgeführt. Vor dem Rückweg von 5a ausführen.

### DB-MIG-2026-E04-5A-PROD – E04 Paket 5a: Saisonplanung und gesammelter Wechsel (PROD, 29.12.2026)

- **Status:** In PROD ausgeführt am 29.12.2026, Projekt `qdugtpzgefpswnnqbusd`.
- **Freigabe des Nutzers:** „Ja und ja“ auf die Fragen, ob die Sicherung von PROD fertig ist und ob 5a mit Nachkontrolle eingespielt werden darf (Sicherung durch den Product Owner).
- **Quelle:** `supabase/migrations/20261229180000_e04_paket_5a_season_plan_prod.sql` (md5 `d5965ef4278a5b0eb4b7be630bda265f`, Commit `d672760`; Rumpf ab Zeile 3 = DEV-Datei).
- **Ausführung:** Supabase-MCP `apply_migration`, Name `e04_paket_5a_season_plan_prod`, Ergebnis `success`. **Ledger-Version `20261229123232`**.
- **Wirkung:** wie DB-MIG-2026-E04-5A in DEV. Keine bestehende Zeile geändert. Mannschaften mit aktiven Spielern lassen sich ab jetzt nicht mehr stilllegen.
- **Nachkontrolle (nur lesend, SQL wörtlich im Chat vorgelegt):** Tabellen 2, Planungsfunktionen 11, Trigger 5, angepasste E04-Funktionen 3; Ausführen nur angemeldet; interner Wechsel und Planung nicht direkt erreichbar; geplante Wechsel 0, Ausführungen 0; Vereinssaisons 2, aktive Spieler 34, Wechselprotokoll 0 (unverändert gegenüber DB-READ-2026-12-29-E04-25). ✅
- **Tests vorab:** mit den PROD-Dateien lokal bestanden (PostgreSQL 16, PROD-Fassung; Bestandstests E04 4a und E24 2a).
- **Rollback:** `supabase/rollback/20261229180000_e04_paket_5a_season_plan_prod_rollback.sql` (md5 `fd36f47baad84a03a40e4e1ecdec105a`), nicht ausgeführt. Bricht ab, sobald Wechsel geplant oder ausgeführt sind.

### DB-READ-2026-12-29-E04-25 – PROD: E04 Paket 5, Vorprüfung (P1, 29.12.2026)

- **Status:** nur gelesen, nichts geändert. Projekt PROD `qdugtpzgefpswnnqbusd`. Freigabe „Ja“ (SQL wörtlich im Chat vorgelegt).
- **Abfragen:** `docs/e04-paket-5a/vorpruefung.sql` und `docs/e04-paket-5c/vorpruefung_vor_5a.sql`. Keine Personendaten.
- **Befund:** Voraussetzungen für 5a und 5c erfüllt; 5a, 5c und E21 L5c nicht vorhanden; 6 Textstellen für 5a geprüft, 0 Abweichungen; Stelle in der Wochenprüfung genau einmal; Vereinssaisons 2, aktive Spieler 34, Wechselprotokoll 0, inaktive Mannschaften mit aktiven Spielern 0.

### DB-MIG-2026-E04-5C – E04 Paket 5c: Löschfristen der Saisonplanung (DEV, 29.12.2026)

- **Status:** In DEV ausgeführt am 29.12.2026, Projekt `pzazqvvoruqnqhcorbwx`. PROD nicht ausgeführt.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob die Migration 5c in DEV eingespielt und direkt danach die gezeigte Nachkontrolle ausgeführt werden darf.
- **Quelle:** `docs/e04-paket-5c/migration_draft.sql` (md5 `be8ea53fd3a38d62945bb301dbe600b8`, Commit `7c1f817`). Nach der Ausführung als `supabase/migrations/20261229113049_e04_paket_5c_plan_retention_dev.sql` abgelegt (identisch, gleiche md5).
- **Ausführung:** Supabase-MCP `apply_migration`, Name `e04_paket_5c_plan_retention_dev`, Ergebnis `success`. **Ledger-Version `20261229113049`**.
- **Wirkung:** neu in `e21_private` die Tabellen `e04_plan_log_deleting` und `e04_executed_seasons` (leer, für Nutzer und `service_role` gesperrt) und die Funktionen `retention_run_e04_plan` (nur System) und `e04_plan_log_delete_allowed`; Trigger `e04_plan_log_no_delete` neu angelegt mit Ausnahme nur für den Löschlauf; je eine Textstelle in `e04_delete_club_season` und `e21_weekly_check` ergänzt. Keine Daten gelöscht oder geändert.
- **Nachkontrolle (nur lesend, `docs/e04-paket-5c/nachkontrolle.sql`):** neue Tabellen 2, neue Funktionen 2, Schutzregeln am Protokoll 3 (davon 1 mit Ausnahme), beide Funktionen angepasst, Zugriff für Nutzer 0, Wochenprüfung nur für den Dienst, Merker 0, Ausnahmeliste 0, Planungen 0, Ausführungen 1 (unverändert gegenüber DB-READ-2026-12-29-E04-24). ✅
- **Tests vorab:** lokal PostgreSQL 16 in beiden Fassungen (21 Einzelprüfungen, alle 5a-Prüfungen, E21-Kette mit Wochenprüfung); CI PostgreSQL 17.6 grün (Lauf 52493963283).
- **Wochenprüfung danach (29.12.2026, Freigabe „Ja und ja“):** GitHub-Ablauf „E21 Wochenprüfung“, Umgebung `dev`, Lauf 52512897891: HTTP 200, fällig nein, unklar ja. Schreibt nur Zählzeilen nach `e21_private.retention_runs`, löscht nichts. „Unklar“ kommt nicht von 5c (der Lauf hat keine solche Zahl) und stand schon am 23.12.2026 so da (Lauf 51393126609); die Ursache wurde nicht erneut abgefragt.
- **Rollback:** `supabase/rollback/20261229113049_e04_paket_5c_plan_retention_dev_rollback.sql` (md5 `307185fef2e297c16e776841d5e6c860`), nicht ausgeführt. Bricht nach einem echten Löschlauf ab.

### DB-READ-2026-12-29-E04-24 – DEV: E04 Paket 5c, Vorprüfung vor dem Einspielen (29.12.2026)

- **Status:** nur gelesen, nichts geändert. Projekt DEV `pzazqvvoruqnqhcorbwx`. Freigabe „Ja“ (SQL wörtlich im Chat vorgelegt).
- **Abfrage:** `docs/e04-paket-5c/vorpruefung.sql`. Keine Personendaten.
- **Befund:** Voraussetzungen erfüllt; 5c und E21 L5c nicht vorhanden; beide Textstellen genau einmal gefunden; Verweise 0; nur der bekannte Lösch-Trigger; Planungen 0, Ausführungen 1 (aus dem Praxistest 5b).

### DB-DATA-2026-E04-5B-DEV – E04 Paket 5b: DEV-Praxistest Saisonplanung und gesammelter Wechsel (29.12.2026)

- **Status:** Vom Product Owner in der DEV-App ausgeführt, Projekt `pzazqvvoruqnqhcorbwx`. Kein SQL, keine Schemaänderung, kein Ledger-Eintrag. PROD nicht betroffen.
- **App-Stand:** Commit `6f49f80`, Deploy DEV Lauf 52121975180.
- **Vorgegebene Checkliste (12 Punkte):** Wechsel planen, umplanen, entfernen; Hinweis im Bereich „Saisons“; Karte für Trainer; Vorschau, Häkchen, Ausführung; Kader und Fotos danach; Sammelmeldung; Deaktivieren mit aktiven Spielern gesperrt; nächste Saison ohne Vorschau; Hell und Dunkel.
- **Ergebnis laut Product Owner:** „Scheint alles wie erwartet zu sein“. ✅ Einzelergebnisse je Punkt, Testverein und Zahl der Wechsel wurden nicht notiert. Keine Datenbankabfrage zur Kontrolle ausgeführt.
- **Folge:** Ausgeführte Wechsel bleiben in DEV bestehen. Ist eine Ausführung protokolliert, lehnt der Rückweg von 5a in DEV ab (so vorgesehen).

### DB-MIG-2026-E04-5A – E04 Paket 5a: Saisonplanung und gesammelter Wechsel (DEV, 27.12.2026)

- **Status:** In DEV ausgeführt am 27.12.2026, Projekt `pzazqvvoruqnqhcorbwx`. PROD nicht ausgeführt.
- **Freigabe des Nutzers:** „Ja, Migration 5a in DEV einspielen und Nachkontrolle ausführen“.
- **Quelle:** `docs/e04-paket-5a/migration_draft.sql` (md5 `75a61ec29135f616f69b73ef4c0f9420`, Commit `fa26808`). Nach der Ausführung als `supabase/migrations/20261227125210_e04_paket_5a_season_plan_dev.sql` abgelegt (identisch, gleiche md5).
- **Ausführung:** Supabase-MCP `apply_migration`, Name `e04_paket_5a_season_plan_dev`, Ergebnis `success`. **Ledger-Version `20261227125210`**.
- **Wirkung:** neu die Tabellen `public.e04_season_plan_entries` und `public.e04_season_plan_log` (leer, für Nutzer und `service_role` gesperrt; Protokoll unveränderbar bis auf das Leeren von `executed_by` durch E21 L7); Funktionen für Nutzer `e04_plan_get`, `e04_plan_set`, `e04_plan_remove`, `e04_plan_preview`, `e04_plan_execute` (nur Vereinsadmin bzw. Superadmin im Vereinskontext) und `e04_plan_team` (nur lesen, Trainer und Mannschaftsadmins der Mannschaft); fünf interne `e04_plan_*`-Funktionen; interne Funktion `e24_transfer_players_in_batch` mit dem bisherigen Ablauf von `e24_transfer_players`, das nur noch dorthin weiterleitet; drei Triggerfunktionen und fünf Trigger. In `e04_close_preview`, `e04_club_season_hints` und `e04_delete_club_season` je eine Textstelle angepasst. Mannschaften lassen sich nur ohne aktive Spieler und nur durch die Vereinsverwaltung stilllegen (T-31, T-35). Neue Fehlercodes EA419–EA426. Pre- und Postflight bestanden.
- **Nachkontrolle (nur lesend, SQL wörtlich im Chat vorgelegt):** Tabellen 2; Planungsfunktionen 11; Trigger 5; angepasste E04-Funktionen 3; Ausführen für `authenticated` `true`, für `anon` `false`; interner Wechsel aufrufbar `false`; Planung direkt lesbar `false`; geplante Wechsel 0, Ausführungen 0; Vereinssaisons 4, aktive Spieler 50, Wechselprotokoll 8 (unverändert gegenüber DB-READ-2026-12-27-E04-23). ✅
- **Tests vorab:** lokal PostgreSQL 16 in beiden Varianten (73 Einzelprüfungen, Bestandstests E04 4a und E24 2a); CI PostgreSQL 17.6 grün (Lauf 52110036371).
- **Rollback:** `supabase/rollback/20261227125210_e04_paket_5a_season_plan_dev_rollback.sql` (md5 `ddd5740b9a1410e268a54f7e337bde12`, = `docs/e04-paket-5a/rollback_draft.sql`), nicht ausgeführt. Bricht ab, sobald Wechsel geplant oder ausgeführt sind.

### DB-READ-2026-12-27-E04-23 – DEV: E04 Paket 5a, Vorprüfung vor dem Einspielen (27.12.2026)

- **Status:** nur gelesen, nichts geändert. Projekt DEV `pzazqvvoruqnqhcorbwx`. Freigabe „Ja“ (SQL wörtlich im Chat vorgelegt).
- **Abfrage:** `docs/e04-paket-5a/vorpruefung.sql`. Keine Personendaten.
- **Befund:** Voraussetzungen erfüllt; 5a nicht vorhanden; 6 Textstellen geprüft, 0 Abweichungen; Vereinssaisons 4, aktive Spieler 50, Wechselprotokoll 8, inaktive Mannschaften mit aktiven Spielern 0.

### DB-READ-2026-12-27-E04-22 – DEV: E04 Paket 5, Vorprüfung V15–V17 (27.12.2026)

- **Status:** nur gelesen, nichts geändert. Projekt DEV `pzazqvvoruqnqhcorbwx`.
- **Freigabe:** „Ja, die drei Abfragen in DEV ausführen“ (SQL wörtlich im Chat vorgelegt).
- **Abfrage:** `remove_team`, Trigger, Regeln und Rechte an `teams` (V15); Prüfsummen und Rechte von sechs E24-/E04-Funktionen, Zeitlimit (V16); Anzahl inaktiver Mannschaften mit aktiven Spielern (V17). Keine Personendaten.
- **Befund:** `remove_team` prüft keine aktiven Spieler; `teams_update` erlaubt Mannschaftsadmins direkte Änderungen; Zeitlimit 8 s; Altfälle 0.
- **Prüfsummen (`md5(pg_get_functiondef)`):** `e24_transfer_players` `4b6a9c9aff375601869122a95432504d`, `e24_transfer_plan` `1f09f61d177e0c83ddc54807d463056c`, `e24_preview_transfer` `c8c5e0ad4147c2911f3e53d3960c7d4d`, `e04_close_preview` `e5ead9c8ceb1c973fc1f801a90517986`, `e04_club_season_hints` `9a438c0d199d9677bf6ed85e487b515e`, `e04_delete_club_season` `e88650794a0ce95ac7c09ce1b064ae98`.

### DB-READ-2026-12-27-E21-01 – PROD: Fotodateien im Speicher gezählt (27.12.2026)

- **Status:** Einmal lesend in PROD ausgeführt (`begin transaction read only … rollback`), Projekt `qdugtpzgefpswnnqbusd`. Nichts geändert.
- **Freigabe des Nutzers:** „Ja“ auf „Darf ich diese lesende Zählung einmal in Supabase PROD ausführen?“; vollständiges SQL im Chat vorgelegt.
- **Zweck:** Nach der Übernahme der sofortigen Fotolöschung (`e0d32df`) zurückgebliebene Dateien in `player-photos` finden, unabhängig vom Alter.
- **SQL:** Anzahl der Objekte in `storage.objects` mit `bucket_id = 'player-photos'` insgesamt, mit und ohne Verweis in `players.photo_path`, davon ohne Verweis und älter als 30 Tage; Anzahl der Spieler mit `photo_path`; davon ohne passende Datei.
- **Ergebnis:** Fotodateien 0, verwendet 0, nicht verwendet 0, älter als 30 Tage 0, Spieler mit Foto 0, Spieler ohne passende Datei 0. ✅ Kein Löschlauf nötig. Die Altspalte `photo_data` wurde nicht mitgezählt.

### DB-READ-2026-12-26-E04-21 – PROD: E04 Paket 4, P1 Vorprüfung (26.12.2026)

- **Status:** Einmal lesend in PROD ausgeführt, Projekt `qdugtpzgefpswnnqbusd`. Nichts geändert.
- **Freigabe des Nutzers:** „Ja, Dokumentation pushen und Vorprüfung in PROD ausführen“.
- **SQL:** `docs/e04-paket-4a/vorpruefung.sql` (md5 `8374829a887292e396f7c54e8e79638c`), unverändert.
- **Ergebnis:** Voraussetzungen `true`; 4a vorhanden `false`; 11 Funktionen geprüft, 0 Abweichungen; Vereine 2, überführt 2, Vereinssaisons 2, davon abgeschlossen 0, Mannschaftssaisons 2, offene Sperren 0, offene Sperrausgleiche 0. ✅

### DB-DATA-2026-E04-4B-DEV – E04 Paket 4b: DEV-Praxistest Saisonabschluss mit Testverein IR (26.12.2026)

- **Status:** Vom Product Owner am 26.12.2026 in der DEV-App ausgeführt, Projekt `pzazqvvoruqnqhcorbwx`. Kein SQL, keine Schemaänderung, kein Ledger-Eintrag. PROD nicht betroffen.
- **App-Stand:** Commit `67aae19`, Deploy DEV Lauf 51995162598.
- **Ablauf:** Vereinssaison „2024/2025“ (01.07.2024–30.06.2025) angelegt; Spieltag am 10.05.2025 angelegt; Vorschau geöffnet; Saison abgeschlossen; weiterer Spieltag am 17.05.2025 abgelehnt; laufende Saison und Spielerkarte geprüft.
- **Ergebnis laut Product Owner:** „Ja, alle sieben Schritte haben geklappt“. ✅ Keine Datenbankabfrage zur Kontrolle ausgeführt.
- **Bleibt bestehen:** Die Saison „2024/2025“ von IR ist dauerhaft abgeschlossen. Der Rückweg von 4a in DEV und die Rücknahme der Überführung von IR sind damit nicht mehr möglich (so vorgesehen).

### DB-MIG-2026-E04-4A – E04 Paket 4a: Laufende Saison nach Datum und Saisonabschluss (DEV, 26.12.2026)

- **Status:** In DEV ausgeführt am 26.12.2026, Projekt `pzazqvvoruqnqhcorbwx`. PROD nicht ausgeführt.
- **Freigabe des Nutzers:** „Ja, Migration in DEV einspielen und danach kontrollieren“.
- **Quelle:** `docs/e04-paket-4a/migration_draft.sql` (md5 `d085e1813c402ef34b512098639e7d5c`, Commit `a7d7224`), unverändert übergeben. Erst nach der Ausführung als `supabase/migrations/20261226091837_e04_paket_4a_season_closure_dev.sql` abgelegt (identisch, gleiche md5).
- **Ausführung:** Supabase-MCP `apply_migration`, Name `e04_paket_4a_season_closure_dev`, Ergebnis `success`. **Ledger-Version `20261226091837`**.
- **Wirkung:** neu Protokolltabelle `public.e04_club_season_closure_log` (leer, für Nutzer und `service_role` gesperrt, unveränderbar bis auf das Leeren von `closed_by` durch E21 L7); Spalten `seasons.team_name_snapshot`, `seasons.birth_cohorts_snapshot` (leer); Funktionen für Nutzer `e04_close_preview`, `e04_close_club_season` (nur Vereinsadmin bzw. Superadmin im Vereinskontext); interne Funktionen `e04_closure_plan`, `e04_team_season_open`, `e04_assert_season_not_closed`; Triggerfunktionen `e04_seasons_closed_guard`, `e04_clubs_mark_migrated`, `e04_reject_closure_log_mutation`; fünf Trigger. In 11 vorhandenen Funktionen (acht aus E05 zu Karten und Sperren, dazu `close_team_season`, `e04_revert_club_migration`, `e04_club_season_hints`) je genau eine Textstelle angepasst. Neue Fehlercodes EA415–EA418. Pre- und Postflight bestanden, Prüfsummen von Saisons, Vereinssaisons, Kennzeichen, Sperren und E05-Abschlussprotokoll unverändert. Keine Saison abgeschlossen.
- **Nachkontrolle (nur lesend, SQL wörtlich im Chat vorgelegt):** neue Funktionen 8; angepasste Funktionen 11; Trigger 5; Abschluss für `authenticated` ausführbar `true`, für `anon` `false`; Protokoll für `authenticated` lesbar `false`, Einträge 0; Vereine 3, überführt 2, Vereinssaisons 3, davon abgeschlossen 1, Mannschaftssaisons 6, offene Sperren 12, offene Sperrausgleiche 4 (unverändert gegenüber DB-READ-2026-12-26-E04-20). ✅
- **Tests vorab:** lokal PostgreSQL 16 in beiden Varianten (80 Einzelprüfungen, E05-Bestandstests 01–11); CI PostgreSQL 17.6 grün (Lauf 51844781337).
- **Rollback:** `supabase/rollback/20261226091837_e04_paket_4a_season_closure_dev_rollback.sql` (md5 `69f474de1ac05644b86b6c09a4c270fa`, = `docs/e04-paket-4a/rollback_draft.sql`), nicht ausgeführt. Bricht ab, sobald ein Abschluss protokolliert ist.

### DB-READ-2026-12-26-E04-20 – DEV: E04 Paket 4a, Vorprüfung vor dem Einspielen (26.12.2026)

- **Status:** nur gelesen, nichts geändert. Projekt DEV `pzazqvvoruqnqhcorbwx`.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob die lesende Abfrage einmal in Supabase DEV ausgeführt werden darf.
- **Abfrage:** wörtlich in `docs/e04-paket-4a/vorpruefung.sql` und im Chat vorgelegt.
- **Befund:** Voraussetzungen `true`; Paket 4a vorhanden `false`; 11 Funktionen geprüft, keine abweichend; Vereine 3, überführt 2, Vereinssaisons 3, davon abgeschlossen 1 (nach Dokumentation „2025/2026“ des Testvereins IR aus DB-DATA-2026-E04-2B-DEV), Mannschaftssaisons 6, offene Sperren 12, offene Sperrausgleiche 4. Wie erwartet. ✅

### DB-READ-2026-12-25-E04-19 – PROD: E04 Paket 3c, Nachkontrolle TV (25.12.2026)

- **Status:** nur gelesen, nichts geändert. Projekt PROD `qdugtpzgefpswnnqbusd`.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob die lesende Nachkontrolle für TV in PROD ausgeführt werden darf.
- **Abfrage:** wie DB-READ-2026-12-25-E04-18, für TV, zusätzlich Trainings je Mannschaftssaison; ohne Karten, weil TV keine hat. Wörtlich im Chat vorgelegt.
- **Befund:** überführt `true`; 1 Vereinssaison 2026/2027 (01.07.2026–30.06.2027, offen); Testmannschaft: 1 Saison 2026/2027, zugeordnet, aktiv, 5 Trainings; 0 Trainings und 0 Spieltage ohne oder außerhalb; Protokoll 1 Eintrag; überführte Vereine gesamt 2. Wie erwartet. ✅ Gegenprobe in der App: „Training anlegen“ in der Testmannschaft zeigt „Saison 2026/2027“.

### DB-DATA-2026-E04-3C-PROD – PROD: erste echte Überführung, Verein Hoberge (25.12.2026)

- **Status:** In PROD ausgeführt am 25.12.2026, 10:30 Uhr, Projekt `qdugtpzgefpswnnqbusd`.
- **Freigabe des Nutzers:** Entscheidung C2 = A (Hoberge zuerst); Sicherung von PROD unmittelbar vorher durch den Product Owner (C3, bestätigt); Überführung vom Product Owner selbst im Assistenten „Saisons einrichten“ auf kadassist.de (C4).
- **Ausführung:** Vereinssaison „2026/2027“ (01.07.2026–30.06.2027) über „Vorschlag übernehmen“ angelegt, danach `e04_migrate_club` mit Fingerabdruck der Vorschau.
- **Wirkung:** Verein überführt; Mannschaftssaison „2026/2027“ der F-Jugend 2 zugeordnet (Name und Zeitraum unverändert); 1 Spieltag ohne Saison der Saison 2026/2027 zugeordnet; keine Saison neu angelegt; Karten unverändert. Mannschaftsadmins des Vereins legen ab jetzt keine eigenen Saisons mehr an.
- **Protokoll:** 1 Eintrag in `e04_club_migration_log` (events 32, team_seasons_linked 1, team_seasons_created 0, events_moved 1), nicht zurückgenommen.
- **Rücknahme:** nur über `e04_revert_club_migration` mit eigener Freigabe.

### DB-READ-2026-12-25-E04-18 – PROD: E04 Paket 3c, C5 Nachkontrolle Hoberge (25.12.2026)

- **Status:** nur gelesen, nichts geändert. Projekt PROD `qdugtpzgefpswnnqbusd`.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob die lesende Nachkontrolle C5 in PROD ausgeführt werden darf.
- **Abfrage:** Kennzeichen, Vereinssaisons, Mannschaftssaisons, Trainings und Spieltage ohne oder außerhalb ihrer Saison, Karten in derselben Saison wie ihr Training, Protokoll, Anzahl überführter Vereine. Wörtlich im Chat vorgelegt.
- **Befund:** überführt `true`; 1 Vereinssaison 2026/2027 (01.07.2026–30.06.2027, offen); F-Jugend 2: 1 Saison zugeordnet, aktiv, gleicher Zeitraum; 0 Trainings und 0 Spieltage ohne oder außerhalb; Karten 2 von 2 in derselben Saison; Protokoll 1 Eintrag; überführte Vereine gesamt 1. Wie erwartet. ✅ Gegenprobe in der App: „Training anlegen“ in der F-Jugend 2 zeigt „Saison 2026/2027“.

### DB-READ-2026-12-25-E04-17 – PROD: E04 Paket 3c, C1 Vorabprüfung V11–V14 (25.12.2026)

- **Status:** nur gelesen, nichts geändert. Projekt PROD `qdugtpzgefpswnnqbusd`.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob die lesende Abfrage C1 in PROD ausgeführt werden darf.
- **Abfrage:** je Verein Kennzeichen, Mannschaften, Mannschaftssaisons (Start, Ende, aktiv, abgeschlossen, Termine), Termine ohne oder außerhalb ihrer Saison, Karten/Sperren/Früh-Abbauten, Vorschau über `e04_migration_plan`. Wörtlich im Chat vorgelegt. Keine Personendaten.
- **Befund Hoberge:** nicht überführt; 1 Mannschaft (F-Jugend 2); Saison „2026/2027“ (01.07.2026–30.06.2027, aktiv, nicht abgeschlossen) mit 24 Trainings und 7 Spieltagen; 1 Spieltag ohne Saison; 0 außerhalb; Karten 2, Sperren 0, Früh-Abbauten 0; Vorschlag „2026/2027“ (01.07.2026–30.06.2027, 32 Termine, keine Überschneidung); Termine 17.09.2026–20.06.2027; Konflikte 0.
- **Befund TV:** nicht überführt; 1 Mannschaft (Testmannschaft) ohne Saison; 5 Trainings ohne Saison (18.12.–29.12.2026); E05 0; kein Vorschlag; Konflikte 0.
- **Entscheidung C2:** A – Hoberge zuerst, mit „Vorschlag übernehmen“ (Vereinssaison „2026/2027“, 01.07.2026–30.06.2027). TV folgt danach mit eigener Freigabe.

### DB-MIG-2026-E04-3A-PROD – E04 Paket 3a: Saisonverwaltung im Verein und Überführung (PROD, 24.12.2026)

- **Status:** In PROD ausgeführt am 24.12.2026, Projekt `qdugtpzgefpswnnqbusd`.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob 3a in PROD eingespielt (P3) und direkt danach lesend nachkontrolliert (P4) werden darf. Sicherung von PROD vorher durch den Product Owner (P2).
- **Quelle:** `supabase/migrations/20261224220000_e04_paket_3a_club_season_admin_prod.sql` (md5 `45276240f80e5835a26f55103e0fd720`; Rumpf ab Zeile 3 = DEV-Datei `cdabc9b9bd387276ba5975a1987dd3e6`), unverändert übergeben. Der Dateiname behält seine Zeitangabe (wie bei 2a PROD), die Ledger-Version weicht ab.
- **Ausführung:** Supabase-MCP `apply_migration`, Name `e04_paket_3a_club_season_admin_prod`, Ergebnis `success`. **Ledger-Version `20261224213236`**.
- **Wirkung:** wie DB-MIG-2026-E04-3A (DEV): Protokolltabelle, Funktionen für Nutzer und interne Funktionen, Rücknahme ohne Ausführungsrecht, Löschschutz-Trigger, Fehlercodes EA407–EA414. Pre- und Postflight bestanden. Kein Verein überführt.
- **Nachkontrolle (nur lesend, P4):** Funktionen 13; Löschschutz-Trigger `true`; Protokoll 0; Rechte für Nutzer `true`; intern gesperrt `true`; Vereinssaisons 0, Saisons 1, Trainings 29, Spieltage 8, überführte Vereine 0 (unverändert gegenüber DB-READ-2026-12-24-E04-16). ✅
- **Rollback:** `supabase/rollback/20261224220000_e04_paket_3a_club_season_admin_prod_rollback.sql` (md5 `903f7a5820807d5dcc7eca870bad82c3`), nicht ausgeführt. Verweigert, sobald im Protokoll eine Überführung steht.

### DB-READ-2026-12-24-E04-16 – PROD: E04 Paket 3a/3b, P1 Ausgangslage vor dem Einspielen (24.12.2026)

- **Status:** nur gelesen, nichts geändert. Projekt PROD `qdugtpzgefpswnnqbusd`.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob die lesende Abfrage P1 in PROD ausgeführt werden darf.
- **Abfrage:** „Schritt 1“ aus `docs/e04-paket-3a/README.md`, ergänzt um Anzahl Vereine, Vereinsadmins je Verein, Superadmins und letzten Ledger-Eintrag. Wörtlich im Chat vorgelegt. Keine Personendaten.
- **Befund:** 1a/2a vollständig `true`; 3a vorhanden `false`; E05-Spalten 11; überführte Vereine `[]`; zugeordnete Mannschaftssaisons 0; Vereine 2 (Vereinsadmins: TV 1, Hoberge 1); Superadmins 1; Vereinssaisons 0, Saisons 1, Trainings 29, Spieltage 8, Kennzeichen 0; letzter Ledger `20261224191254`. Wie erwartet. ✅
- **Bedingung E1:** Der Product Owner hat bestätigt, dass er in beiden Vereinen selbst der Vereinsadmin ist. E1 = B bleibt.

### DB-DATA-2026-E04-3B-DEV – DEV: Überführung TuS Hoberge über die App (Praxistest Paket 3b, 24.12.2026)

- **Status:** In DEV ausgeführt am 24.12.2026, 20:38 Uhr, Projekt `pzazqvvoruqnqhcorbwx`. PROD nicht betroffen.
- **Freigabe des Nutzers:** Entscheidung „A“ (Praxistest mit TuS Hoberge), danach vom Product Owner selbst im Assistenten „Saisons einrichten“ auf dev.kadassist.de ausgeführt.
- **Ausführung:** App, Bereich „Saisons“ (Commit `ff018ef`). Vereinssaison „2026/2027“ (01.07.2026–30.06.2027) angelegt (`e04_create_club_season`), danach `e04_migrate_club` mit Fingerabdruck der Vorschau.
- **Wirkung:** Verein überführt; 3 Mannschaftssaisons zugeordnet und auf Name, Start und Ende der Vereinssaison gesetzt. Dazu gehört die Umbenennung „TEST-Saison Kaderlogik 2026“ → „2026/2027“ bei „[TEST] Kaderempfehlung – Isoliert“. Keine Saison neu angelegt, kein Termin verschoben, 58 Termine erfasst. Mannschaftsadmins des Vereins legen ab jetzt keine eigenen Saisons mehr an (EA406).
- **Protokoll:** 1 Eintrag in `e04_club_migration_log`, nicht zurückgenommen.
- **Rücknahme:** nur über `e04_revert_club_migration` mit eigener Freigabe. Möglich, solange in neu entstandenen Saisons nichts hängt (hier keine neu entstanden).

### DB-READ-2026-12-24-E04-15 – DEV: Nachkontrolle Praxistest TuS Hoberge (24.12.2026)

- **Status:** nur gelesen, nichts geändert. Projekt DEV `pzazqvvoruqnqhcorbwx`.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob die lesende Kontroll-Abfrage in DEV ausgeführt werden darf. Der erste Lauf brach wegen eines falschen Spaltennamens ab (`created_at` statt `migrated_at`), ohne etwas zu lesen. Die korrigierte Fassung wurde erneut vorgelegt und freigegeben.
- **Abfrage:** Kennzeichen überführt, Vereinssaisons, Mannschaftssaisons, Trainings und Spieltage ohne oder außerhalb ihrer Saison, Protokoll. Wörtlich im Chat vorgelegt.
- **Befund:** überführt `true`; 1 Vereinssaison 2026/2027 (01.07.2026–30.06.2027, offen); 3 Mannschaftssaisons zugeordnet mit gleichem Namen und Zeitraum; 0 Trainings und 0 Spieltage ohne oder außerhalb ihrer Saison; Protokoll 1 Eintrag (events 58, team_seasons_linked 3, team_seasons_created 0, events_moved 0). Wie erwartet. ✅

### DB-READ-2026-12-24-E04-14 – DEV: E04 Paket 3b, Ausgangslage Praxistest DEV Mannschaft (24.12.2026)

- **Status:** nur gelesen, nichts geändert. Projekt DEV `pzazqvvoruqnqhcorbwx`.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob die lesende Abfrage in DEV ausgeführt werden darf.
- **Zweck:** Ausgangslage für den Praxistest des Bereichs „Saisons“ (Paket 3b) mit der DEV Mannschaft.
- **Abfrage:** Verein der DEV Mannschaft (`4a8830e3-8852-4bb6-be22-279296d0a727`), Kennzeichen überführt, Mannschaften, Anzahl Vereinsadmins, Mannschaftssaisons, Vorschau über `e04_migration_plan` (stable, ohne Änderung). Wörtlich im Chat vorgelegt.
- **Befund:** Verein TuS Hoberge, nicht überführt, 3 Mannschaften (DEV Mannschaft, G-Junioren, „[TEST] Kaderempfehlung – Isoliert“), 1 Vereinsadmin. Mannschaftssaisons: „2026/2027“ bei DEV Mannschaft und G-Junioren ohne Start/Ende, „TEST-Saison Kaderlogik 2026“ (01.09.–31.12.2026) bei der Testmannschaft. Vorschlag „TEST-Saison Kaderlogik 2026“ (01.09.–31.12.2026, 57 Termine) und „2026/2027“ (07.10.2026–09.01.2027, 52 Termine), überschneidend. 58 Termine ohne Vereinssaison (noch keine Vereinssaison angelegt), frühester am 10.09.2026; 0 Konflikte; `can_migrate` false.
- **Entscheidung des Nutzers:** Praxistest mit TuS Hoberge (Option A), nach Rückfrage beim Chat E06 zur Umbenennung der Test-Saison. Empfohlen: eine Vereinssaison „2026/2027“ vom 01.07.2026 bis 30.06.2027.

### DB-MIG-2026-E04-3A – E04 Paket 3a: Saisonverwaltung im Verein und Überführung (DEV, 23.12.2026)

- **Status:** In DEV ausgeführt am 23.12.2026, Projekt `pzazqvvoruqnqhcorbwx`. PROD nicht ausgeführt.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob Paket 3a in Supabase DEV eingespielt und danach lesend nachkontrolliert werden darf.
- **Quelle:** `docs/e04-paket-3a/migration_draft.sql` (md5 `cdabc9b9bd387276ba5975a1987dd3e6`), unverändert übergeben. Erst nach der Ausführung als `supabase/migrations/20261223153513_e04_paket_3a_club_season_admin_dev.sql` abgelegt (identisch, gleiche md5).
- **Ausführung:** Supabase-MCP `apply_migration`, Name `e04_paket_3a_club_season_admin_dev`, Ergebnis `success`. **Ledger-Version `20261223153513`**.
- **Wirkung:** neu Protokolltabelle `public.e04_club_migration_log` (leer, für Nutzer und `service_role` gesperrt); Funktionen für Nutzer `e04_create_club_season`, `e04_update_club_season`, `e04_delete_club_season`, `e04_club_season_hints`, `e04_migration_preview`, `e04_migrate_club` (nur Vereinsadmin bzw. Superadmin im Vereinskontext); interne Funktionen `e04_require_club_manager`, `e04_today`, `e04_check_club_season`, `e04_migration_plan`, `e04_active_after`; Rücknahme `e04_revert_club_migration` ohne Ausführungsrecht für Nutzer und `service_role`; Trigger `e04_seasons_linked_delete_guard` (zugeordnete Mannschaftssaison nicht direkt löschbar, in DEV betrifft das nur die eine Saison von IR). Neue Fehlercodes EA407–EA414. Pre- und Postflight bestanden, Prüfsummen von Saisons, Vereinssaisons, Trainings, Spieltagen und Kennzeichen unverändert. Kein Verein überführt.
- **Nachkontrolle (nur lesend):** Funktionen 3a 13; Löschschutz-Trigger vorhanden; Protokoll leer; Rechte für Nutzer `true` (`authenticated` ja, `anon` nein); intern gesperrt `true`; Vereinssaisons 2, Saisons 6, Trainings 57, Spieltage 28, überführte Vereine 1 (unverändert gegenüber DB-READ-2026-12-23-E04-13). ✅
- **Tests vorab:** lokal PostgreSQL 16 in beiden Varianten von `is_team_member` (49 Einzelprüfungen); CI PostgreSQL 17.6 grün (Lauf 51353979258).
- **Rollback:** `supabase/rollback/20261223153513_e04_paket_3a_club_season_admin_dev_rollback.sql` (md5 `db55288fefa2bda97a7d1436ee851d28`, = `docs/e04-paket-3a/rollback_draft.sql`), nicht ausgeführt. Bricht ab, sobald im Protokoll eine Überführung steht. Der Testverein IR ist seit DB-DATA-2026-E04-2B-DEV ohne Protokoll überführt; für IR gibt es keine Rücknahme über 3a.

### DB-READ-2026-12-23-E04-13 – DEV: E04 Paket 3a, Vorprüfung vor dem Einspielen (23.12.2026)

- **Status:** nur gelesen, nichts geändert. Projekt DEV `pzazqvvoruqnqhcorbwx`.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob die lesende Abfrage einmal in Supabase DEV ausgeführt werden darf.
- **Abfrage:** wörtlich in `docs/e04-paket-3a/README.md` (Abschnitt „SQL Schritt 1“) und im Chat vorgelegt.
- **Befund:** Paket 1a/2a vollständig `true`; Paket 3a vorhanden `false`; E05-Spalten 11 von 11; überführte Vereine `["IR"]`; zugeordnete Mannschaftssaisons nur IR (1); Vereinssaisons 2, Saisons 6, Trainings 57, Spieltage 28, Kennzeichen 1. Wie erwartet. ✅

### DB-READ-2026-12-21-E04-12 – DEV: E04 Paket 3, Vorabprüfung V11–V14 (21.12.2026)

- **Status:** nur gelesen, nichts geändert. Projekt DEV `pzazqvvoruqnqhcorbwx`.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob die lesende Abfrage V11–V14 in DEV ausgeführt werden darf.
- **Abfrage:** je Verein (und „ohne Verein“): Kennzeichen überführt; Anzahl Mannschaften, Saisons, Saisons ohne Start/Ende, in E05 abgeschlossen, aktiv, zugeordnet; Saisonnamen; Trainings, Spieltage, Termine ohne Saison, Termine außerhalb ihrer Saison, frühester/spätester Termin; Karten, Sperren, Früh-Abbauten, Karten an Terminen ohne Saison oder außerhalb. Wörtlich im Chat vorgelegt. Keine Personendaten.
- **Befund:**
  - IR (`48ae58e8…`, überführt): 1 Mannschaft, 1 Saison „2026/2027“ (aktiv, zugeordnet), 18 Trainings, 1 Spieltag, 0 ohne/außerhalb, keine E05-Daten.
  - `7f0e09be…`: 3 Mannschaften, 3 Saisons (2 ohne Start/Ende, 3 aktiv, 0 abgeschlossen), Namen „2026/2027“ und „TEST-Saison Kaderlogik 2026“, 37 Trainings, 21 Spieltage (10.09.2026–09.01.2027), 0 ohne/außerhalb; Karten 80, Sperren 11, Früh-Abbauten 10, davon an unsicheren Terminen 0.
  - `a9b20000…`: 2 Mannschaften, 2 Saisons „AP-BR02 Test 2026/27“ (aktiv), 2 Trainings, 2 Spieltage, 0 ohne/außerhalb; Karten 2, Sperren 2, Früh-Abbauten 2, an unsicheren Terminen 0.
  - ohne Verein: 3 Mannschaften, 0 Saisons, 4 Spieltage ohne Saison (bekannt aus V10, von der Überführung nicht betroffen).
- **Bewertung:** Keine Blockade für die Überführung in DEV (T-14, Konzept 3.4). Unterschiedliche Saisonnamen im selben Zeitraum führen zu einer Umbenennung bei der Zuordnung; die Vorschau zeigt sie an (Konzept 3.3, 8.1).
- **Verwendung:** `docs/E04_TECHNIKKONZEPT_PAKET_3_UEBERFUEHRUNG.md`, Abschnitt 8.1.

### DB-READ-2026-12-21-E04-11 – PROD: E04 Paket 2, R1 Vorprüfung (21.12.2026)

- **Status:** nur gelesen, nichts geändert. Projekt PROD `qdugtpzgefpswnnqbusd`. Schritt R1 aus `docs/prod-release/E04_PAKET_2_PROD_RELEASE_PLAN_2026-12-21.md`.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob die lesende Prüfung R1 in Supabase PROD ausgeführt werden darf.
- **Abfrage:** Paket 1a vorhanden (`club_seasons`, `seasons.club_season_id`); Paket 2a nicht vorhanden (Kennzeichen-Tabelle, 3 Trigger, `e04_team_season_calendar`); md5 und Text (`pg_get_functiondef`) von `admin_create_team` und `admin_update_team_details`; Anzahl Saisons, Trainings, Spieltage, Vereinssaisons; letzter Ledger-Eintrag. Keine Personendaten.
- **Befund:** 1a vorhanden `true`; 2a fehlt `true`; md5 `b213fdd024fbc93cf7f238a6e0559c23` / `925cd80c52416d5600d8c68cfb28994c` (= DB-READ-2026-12-20-E04-07); Saisons 1, Trainings 29, Spieltage 8, Vereinssaisons 0; letzter Ledger `20261221175223 e21_l6a_photos_notes_prod`. ✅ `admin_update_team_details` hat in PROD CR-LF-Zeilenenden im Rumpf.
- **Verwendung:** PROD-Rückweg `supabase/rollback/20261221150000_e04_paket_2a_events_by_date_prod_rollback.sql` (Texte wörtlich, per `execute` mit E-String, Prüfsummen lokal bestätigt); Zählstände als Vergleich für R4.

### DB-READ-2026-12-21-E04-10 – DEV: E04 2b Praxistest, Zuordnung der Testtermine (21.12.2026)

- **Status:** nur gelesen, nichts geändert. Projekt DEV `pzazqvvoruqnqhcorbwx`.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob die Zuordnung der Testtermine von IR lesend geprüft werden darf.
- **Abfrage:** Mannschaftssaisons von IR mit Vereinssaison; Trainings und Spieltage mit Anzahl, Zeitraum, „ohne Saison“ und „falsche Saison“ (Datum außerhalb der Vereinssaison der zugeordneten Mannschaftssaison); Anzahl überführter Vereine.
- **Befund:** eine Mannschaftssaison „2026/2027“ (aktiv, verknüpft mit Vereinssaison 2026/2027, automatisch beim ersten Termin angelegt); Trainings 18 (21.12.2026–29.06.2027), ohne Saison 0, falsche Saison 0; Spieltage 1, ohne Saison 0, falsche Saison 0; überführte Vereine 1. ✅

### DB-READ-2026-12-21-E04-09 – DEV: E04 2b Praxistest, Nachkontrolle Testverein IR (21.12.2026)

- **Status:** nur gelesen, nichts geändert. Projekt DEV `pzazqvvoruqnqhcorbwx`. Teil der Freigabe von DB-DATA-2026-E04-2B-DEV („danach lesend nachkontrollieren“).
- **Abfrage:** Vereinssaisons von IR, überführte Vereine gesamt, `e04_club_calendar_data` für IR (intern; `e04_team_season_calendar` liefert ohne angemeldeten Nutzer bewusst nichts), Mannschaftssaisons von IR.
- **Befund:** Vereinssaisons 2 („2025/2026“ abgeschlossen, „2026/2027“ offen); überführte Vereine 1; Kalender `migrated = true`, laufende Saison 2026/2027; Mannschaftssaisons 0. ✅

### DB-READ-2026-12-21-E04-08 – DEV: E04 2b Praxistest, Bestand Testverein IR (21.12.2026)

- **Status:** nur gelesen, nichts geändert. Projekt DEV `pzazqvvoruqnqhcorbwx`.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob der Bestand des neuen Testvereins „IR“ lesend abgefragt werden darf.
- **Abfrage:** Verein mit Kurzname `IR`; Anzahl Vereinssaisons, Markierung „überführt“, Mannschaften mit Saisons, Anzahl Trainings und Spieltage.
- **Befund:** ein Verein (`48ae58e8-699f-4e2f-bf45-70dda23cbf95`, angelegt 18.12.2026), eine Mannschaft, keine Saisons, keine Trainings, keine Spieltage, keine Vereinssaisons, nicht überführt. Ausgangslage sauber.

### DB-READ-2026-12-20-E04-07 – DEV und PROD: E04 Paket 2a, Texte der Mannschaftsformular-Funktionen (20.12.2026)

- **Status:** nur gelesen, nichts geändert. Projekte DEV `pzazqvvoruqnqhcorbwx` und PROD `qdugtpzgefpswnnqbusd`.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob für den SQL-Entwurf 2a die Texte von `admin_create_team`, `admin_update_team_details` und `close_team_season` in DEV und PROD gelesen werden dürfen.
- **Abfrage:** `pg_get_functiondef` und md5 der drei Funktionen im Schema `public`. Keine Personendaten.
- **Befund:** md5 DEV / PROD: `admin_create_team` `2b9f9319…` / `b213fdd0…`, `admin_update_team_details` `614a0afc…` / `925cd80c…`, `close_team_season` `b4cdb610…` / `ff489015…`. Inhaltlich gleich, nur Formatierung (PROD teils CRLF, Großschreibung, Zeilenumbrüche).
- **Verwendung:** `docs/e04-paket-2a/` (Text DEV als Grundlage, Preflight prüft beide Prüfsummen; Fixture wörtlich DEV).

### DB-READ-2026-12-20-E04-06 – DEV: E04 Paket 2 Vorabprüfung V7–V10 (20.12.2026)

- **Status:** nur gelesen, nichts geändert. Projekt DEV `pzazqvvoruqnqhcorbwx`.
- **Freigabe des Nutzers:** „Ja“ auf die vier vorgelegten Abfragen V7–V10; „Ja“ auf die Wiederholung von V9 mit korrigiertem Muster.
- **Abfrage:** wie `docs/E04_TECHNIKKONZEPT_PAKET_2_TERMINE_NACH_DATUM.md` Abschnitt 8: Trigger auf `trainings`/`matchdays`/`seasons` (`pg_trigger`), Policies und Tabellenrechte (`pg_policies`, `information_schema.role_table_grants`), Funktionen mit Bezug zu diesen Tabellen (`pg_proc.prosrc`, Mustersuche), Anzahl Termine mit fremder oder fehlender Saison. Keine Personendaten. V9 zuerst mit `\b` (in PostgreSQL keine Wortgrenze), dann mit `\y` wiederholt.
- **Befund:** siehe Technikkonzept Abschnitt 8.1. Kurz: keine Serverfunktion schreibt Termine mit festem SQL (nur App und Wiederherstellung); Saisons schreiben `admin_create_team`, `admin_update_team_details`, `close_team_season`, `e04_club_seasons_propagate_dates`; 39 Trainings alle mit Saison, 27 Spieltage davon 4 ohne Saison, keine fremden Saisons.
- **Verwendung:** `docs/E04_TECHNIKKONZEPT_PAKET_2_TERMINE_NACH_DATUM.md`, Abschnitt 8.1.

### DB-READ-2026-12-20-E04-05 – PROD und DEV: E04 Paket 1a, Texte der Rechte-Helfer (R1, 20.12.2026)

- **Status:** nur gelesen, nichts geändert. Projekte PROD `qdugtpzgefpswnnqbusd` und DEV `pzazqvvoruqnqhcorbwx`.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob die Texte der vier Rechte-Helfer in PROD und DEV gelesen werden dürfen.
- **Abfrage:** `pg_get_functiondef` von `is_club_admin`, `is_club_member`, `is_team_member` (beide Fassungen), `has_selected_team_context` im Schema `public`. Keine Personendaten.
- **Befund:** Inhaltlich gleich bis auf `is_team_member(uuid)`; die übrigen Unterschiede sind nur Formatierung (PROD mit CRLF-Zeilenenden, Großschreibung). `is_team_member(uuid)` in PROD: Superadmin nur mit ausgewählter Mannschaft (`CASE WHEN is_super_admin() THEN has_selected_team_context(...) ELSE Mitgliedschaft`); DEV: Mitgliedschaft **oder** (Superadmin und ausgewählte Mannschaft). PROD ist damit für Superadmins strenger, für alle anderen gleich.
- **Bewertung:** Paket 1a ruft den Helfer nur auf und erbt in PROD die strengere Regel; die PROD-Datei bleibt unverändert. Isolierte Tests lokal (PostgreSQL 16) mit der PROD-Fassung von `is_team_member(uuid)` in der Fixture: alle Ablaufschritte und 69 Einzelprüfungen bestanden. Die Abweichung DEV/PROD selbst bleibt bestehen (nicht Teil von E04).
- **Verwendung:** `docs/prod-release/E04_PAKET_1A_PROD_RELEASE_PLAN_2026-12-20.md`, R1.

### DB-READ-2026-12-20-E04-04 – PROD und DEV: E04 Paket 1a Vorprüfung R1 (20.12.2026)

- **Status:** nur gelesen, nichts geändert. Projekte PROD `qdugtpzgefpswnnqbusd` (Vorprüfung) sowie PROD und DEV (Prüfsummen der Rechte-Helfer).
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob die Vorprüfung nur in PROD und der Vergleich der Rechte-Helfer in PROD und DEV ausgeführt werden dürfen.
- **Abfrage:** wörtlich wie Release-Plan Abschnitt 6. Keine Personendaten.
- **Befund PROD:** PostgreSQL 17.11; Basistabellen 4; Rechte-Helfer 4; 1a-Objekte 0; Saisons 1; Trigger auf `seasons`: `e21_guard_not_deleted`, `seasons_updated_at`; letzte Ledger-Version `20261220175144`. ✅
- **Befund Vergleich:** alle fünf md5 (vier Helfer, `is_team_member` in zwei Fassungen) weichen zwischen PROD und DEV ab → Texte gelesen (DB-READ-2026-12-20-E04-05).
- **Verwendung:** `docs/prod-release/E04_PAKET_1A_PROD_RELEASE_PLAN_2026-12-20.md`, R1.

### DB-READ-2026-12-20-E04-03 – DEV: E04 Paket 1a Prüfung vor Ausführung W1–W3 (20.12.2026)

- **Status:** nur gelesen, nichts geändert. Projekt DEV `pzazqvvoruqnqhcorbwx`.
- **Freigabe des Nutzers:** „Ja“ auf die vorgelegten lesenden Abfragen W1–W3.
- **Abfrage:** Text von `is_super_admin`, `is_team_admin`, `is_club_member`; Tabellenrechte, RLS-Status und Leseregeln von `global_user_roles`, `team_member_roles`, `club_members`, `club_member_roles`, `user_club_context`, `user_team_context`; Vorhandensein der 1a-Objekte, Trigger auf `seasons`/`trainings`/`matchdays`, Serverversion, letzte 5 Einträge `supabase_migrations.schema_migrations`. Keine Personendaten.
- **Befund:** Funktionen wie angenommen. RLS auf allen sechs Tabellen; `authenticated` ohne Tabellenrecht auf `user_club_context`/`user_team_context`. Keine 1a-Objekte; PostgreSQL 17.6; letzte Migration `20261220122447 e21_l3_restore_skip_deleted_dev`; neuer Trigger `e21_guard_not_deleted` auf den drei Tabellen (E21 L3).
- **Verwendung:** Fixture `docs/e04-paket-1a/test/bootstrap.sql` an DEV angeglichen, Tests erneut grün; `docs/e04-paket-1a/README.md`.

### DB-READ-2026-12-20-E04-02 – DEV: E04 Paket 1 Vorabprüfung V1–V6 (20.12.2026)

- **Status:** nur gelesen, nichts geändert. Projekt DEV `pzazqvvoruqnqhcorbwx`.
- **Freigabe des Nutzers:** „Vorabprüfung darfst du ausführen“.
- **Abfrage:** wörtlich wie `docs/E04_TECHNIKKONZEPT_PAKET_1_VEREINSSAISON.md` Abschnitt 11 (V1–V6): RLS und Tabellenrechte `seasons`/`trainings`/`matchdays`, Fremdschlüssel um `seasons`, Helfer- und Leseregeln Verein/Mannschaft, `btree_gist`, Anzahlen, Funktionsnamen mit Bezug zu `seasons`/`is_active`. Keine Personendaten.
- **Befund:** Mannschaftsadmins dürfen `seasons` direkt schreiben; Mannschaftsmitglieder Trainings/Spieltage samt `season_id`. `trainings`/`matchdays` → `seasons` mit `on delete set null`, Abschlussprotokoll mit `on delete restrict`. `btree_gist` nicht installiert. 5 Saisons (je 2 ohne Start/Ende), 0 Mannschaften mit mehreren aktiven Saisons, 3 Mannschaften ohne Verein, 1 Verein mit unterschiedlichen Saisonnamen. 7 Funktionen mit Bezug zu `seasons`/`is_active` (Liste im Technikkonzept, Abschnitt 11.1).
- **Verwendung:** `docs/E04_TECHNIKKONZEPT_PAKET_1_VEREINSSAISON.md`, Abschnitt 11.1.

### DB-READ-2026-12-20-E04-01 – DEV: E04 Abgleich Saisons (20.12.2026)

- **Status:** nur gelesen, nichts geändert. Projekt DEV `pzazqvvoruqnqhcorbwx`. (Kennung mit Zusatz „E04“, weil parallel im E21-Chat fortlaufend nummeriert wird.)
- **Freigabe des Nutzers:** „Ja darfst du“ auf die vorgelegten drei lesenden Abfragen.
- **Abfrage:** Funktionstexte von `admin_update_team_details`, `admin_create_team`, `remove_team` (`pg_get_functiondef`); Indizes und Trigger von `seasons`, `trainings`, `matchdays` (`pg_indexes`, `pg_trigger`). Keine Personendaten.
- **Befund:** „Mannschaft bearbeiten“ benennt bei vorhandener aktiver Saison nur deren Namen um; ein leeres Saisonfeld setzt die Saison auf inaktiv, ohne Saisonabschluss und ohne Protokoll. Beim Anlegen der Mannschaft entsteht die Saison ohne Start-/Enddatum. Mehrere aktive Saisons je Mannschaft sind nicht ausgeschlossen (eindeutig nur `(team_id, name)`). Kein Trigger zur Saisonzuordnung (vorhanden nur E22-Benachrichtigung, E05-Sperrausgleich, `updated_at`).
- **Verwendung:** `docs/E04_SAISONVERWALTUNG_SPEZIFIKATION.md`, Abschnitt 1.

### DB-MIG-2026-E21-L3-PROD – E21 Löschfristen Paket L3: Wiederherstellung bringt Gelöschtes nicht zurück (PROD, 20.12.2026)

- **Status:** In PROD ausgeführt am 20.12.2026. Projekt `qdugtpzgefpswnnqbusd`. Release-Schritte R3 und R4 aus `docs/prod-release/E21_L3_PROD_RELEASE_PLAN_2026-12-20.md`. Vorschau-Funktion PROD am 20.12.2026 aktualisiert (R5, Version 4, SUPA-2026-028).
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob L3 in Supabase PROD eingespielt (R3) und direkt danach lesend nachkontrolliert (R4) werden darf. Vorher R1 bestanden (DB-READ-2026-12-20-03) und Sicherung durch den Product Owner erstellt (R2).
- **Quelle:** `supabase/migrations/20261220013500_e21_l3_restore_skip_deleted_prod.sql` (md5 `32f01d9a963aea1b2d6f625aa8974972`; Rumpf ab Zeile 3 = DEV-Datei `f5985656cee1a73bed367e26ef50ea4c`), vor der Ausführung gepusht (Commit `0bafe86`), unverändert übergeben.
- **Ausführung:** Supabase-MCP `apply_migration`, Name `e21_l3_restore_skip_deleted_prod`, Ergebnis `success`. **Ledger-Version `20261220175144`**.
- **Nachkontrolle R4 (nur lesend):** 18 aktive Trigger; `service_role` darf die Abfrage ausführen (`true`), `authenticated` nicht (`false`); gelöschte Kennungen 0; Ausführungsfunktion md5 `2fe31766b7fc8e3e3a047485f06d2a9e` (unverändert); Ledger-Eintrag vorhanden. **R4 bestanden.**
- **Rollback:** `supabase/rollback/20261220013500_e21_l3_restore_skip_deleted_prod_rollback.sql` (md5 `b9c878b1bb8d85a08598368161cdbca3`), nicht ausgeführt. Nach R5 vorher die Vorschau-Funktion PROD auf Version 3 zurücksetzen.

### DB-READ-2026-12-20-03 – PROD: E21 L3 Vorprüfung R1 (20.12.2026)

- **Status:** nur gelesen, nichts geändert. Projekt PROD `qdugtpzgefpswnnqbusd`.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob die lesende Vorprüfung R1 in Supabase PROD ausgeführt werden darf.
- **Abfrage:** wörtlich wie `docs/prod-release/E21_L3_PROD_RELEASE_PLAN_2026-12-20.md` Abschnitt 5.
- **Befund:** L2 vorhanden 3; L3 vorhanden 0; Tabellen mit uuid-Kennung 18 von 18; Löschliste 0; Ausführungsfunktion md5 `2fe31766b7fc8e3e3a047485f06d2a9e` (unverändert, Stand 4b-2); letzte Ledger-Version `20261220053918` (= L2 PROD).
- **Bewertung:** R1 bestanden; die Vorprüfung der Migration wird nicht abbrechen.

### DB-DEV-2026-12-20-02 – DEV: E21 L3 Praxistest, Test-Eintrag in der Löschliste (20.12.2026)

- **Status:** In DEV ausgeführt, 1 Zeile eingefügt. Projekt DEV `pzazqvvoruqnqhcorbwx`. Wird nach dem Praxistest wieder entfernt (separate Freigabe).
- **Vorher in der DEV-App (Product Owner):** Test-Training „Löschfrist-Test“ angelegt, Sicherung erstellt, Training in der App gelöscht.
- **Schritt 1 – Zugriffsprotokoll gelesen:** Freigabe „Ja“ auf die Frage, ob das Zugriffsprotokoll von DEV gelesen werden darf. Supabase-MCP `query_logs`, Quelle `edge_logs`, Lösch-Anfragen auf `/rest/v1/trainings`. Befund: 1 Treffer, 20.12.2026 17:36:36 UTC, Status 204, Kennung `4b6a3085-4943-4441-921a-170c92d246c5`.
- **Schritt 2 – Eintrag:** Freigabe „Ja“ auf die Frage, ob das gelöschte Training als Test-Eintrag in die Löschliste eingetragen werden darf. `insert into e21_private.deleted_records (table_name, record_id, category)` mit `trainings`, obiger Kennung, Kategorie `praxistest`, nur wenn das Training nicht mehr existiert und noch nicht gelistet ist. Ergebnis: `training_noch_da` 0, `schon_in_liste` 0, `neu_eingetragen` 1.
- **Praxistest-Ergebnis (Product Owner, iPhone, 18:40 Uhr):** Vorschau der Sicherung zeigt den Kasten „1 Eintrag wird nicht ergänzt – Er wurde nach Ablauf der Löschfrist gelöscht …“; Bereich Trainings „3 aktuell“, kein „neu“. **Bestanden.**
- **Rückbau:** `delete from e21_private.deleted_records where category = 'praxistest' and record_id = '4b6a3085-4943-4441-921a-170c92d246c5';` (zusätzlich `table_name = 'trainings'`). Freigabe „Ja“; ausgeführt am 20.12.2026. Ergebnis: `entfernt` 1, `rest_in_liste` 1. Hinweis: Der Zähler `rest_in_liste` lief in derselben Abfrage und sieht laut PostgreSQL den Stand **vor** dem Löschen (Datenänderung in einer WITH-Klausel ist im selben Befehl nicht sichtbar); die Zahl ist daher nicht aussagekräftig. Gesonderte lesende Kontrolle (Freigabe „Ja“): `eintraege_in_liste` 0, `davon_praxistest` 0. **Löschliste wieder leer, Praxistest abgeschlossen.**

### DB-READ-2026-12-20-01 – PROD: E21 L2 Vorprüfung R1 (20.12.2026)

- **Status:** nur gelesen, nichts geändert. Projekt PROD `qdugtpzgefpswnnqbusd`.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob die lesende Vorprüfung R1 in Supabase PROD ausgeführt werden darf.
- **Abfrage:** wörtlich wie `docs/prod-release/E21_L2_PROD_RELEASE_PLAN_2026-12-20.md` Abschnitt 5.
- **Befund:** L1 vorhanden 2; L2 vorhanden 0; Tabellen 16 von 16. Erwartet im Trockenlauf: Saisons mit Ende vor mehr als 2 Jahren 0, Trainings ohne Saison 5, Spieltage ohne Saison 1 (beide = L0), Ereignisse ohne Saison 0, Fristdaten älter als 30 Tage 0, Konten ohne Berechtigung > 30 Tage 0, Einladungen > 90 Tage 0, Protokolle > 12 Monate 0. Letzte Ledger-Version `20261219215932` (= L1 PROD).
- **Bewertung:** R1 bestanden; Vorprüfung der Migration wird nicht abbrechen.

### DB-READ-2026-12-19-08 – PROD: E21 L1 Sichtprüfung R5 (19.12.2026)

- **Status:** nur gelesen, nichts geändert. Projekt PROD `qdugtpzgefpswnnqbusd`.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob die vorgelegte lesende Abfrage in PROD ausgeführt werden darf.
- **Vorher in der PROD-App (Product Owner, Testverein):** Testspieler „Testspieler drei“: Notiz geändert, deaktiviert, wieder aktiviert.
- **Abfrage:** `players` (nur `active`) mit `e21_private.player_retention`, Namenssuche „drei“; ausgegeben nur Status und Zeitstempel.
- **Befund:** 2 Treffer. Testspieler: aktiv, „inaktiv seit“ leer (nach Reaktivierung entfernt), „Notiz geändert“ 19.12.2026 22:01:52 UTC (4 Minuten alt). Zweiter Treffer: ein anderer, inaktiver Spieler mit Startwert „inaktiv seit“ = Einführungszeitpunkt 21:59:32 UTC (erwartet). **R5 bestanden.**

### DB-READ-2026-12-19-07 – PROD: E21 L1 Vorprüfung R1 (19.12.2026)

- **Status:** nur gelesen, nichts geändert. Projekt PROD `qdugtpzgefpswnnqbusd`.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob die lesende Vorprüfung R1 in PROD ausgeführt werden darf.
- **Abfrage:** wörtlich wie `docs/prod-release/E21_L1_PROD_RELEASE_PLAN_2026-12-19.md` Abschnitt 5.
- **Befund:** `e21_private` nicht vorhanden; 0 `e21_*`-Trigger; 8 von 8 Tabellen vorhanden; `e24_transfer_in_progress()` vorhanden; `user_id` in 5 von 5 Berechtigungstabellen. Erwartete Startwerte: inaktiv seit 11, Notiz geändert 1, Konten ohne Berechtigung 1. Letzte Ledger-Version `20261219201235`.
- **Bewertung:** R1 bestanden; Vorprüfung der Migration wird nicht abbrechen.

### DB-READ-2026-12-19-06 – DEV: E21 L1 Praxistest (19.12.2026)

- **Status:** nur gelesen, nichts geändert. Projekt DEV `pzazqvvoruqnqhcorbwx`.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob die vorgelegte lesende Abfrage in DEV ausgeführt werden darf.
- **Vorher in der DEV-App (Product Owner):** Testspieler „Ben“: Notiz geändert, deaktiviert, wieder aktiviert.
- **Abfrage:** `players` (nur `active`) mit `e21_private.player_retention` für Vorname „Ben“; ausgegeben nur Status und Zeitstempel.
- **Befund:** 1 Spieler; aktiv; „inaktiv seit“ leer (nach Reaktivierung entfernt); „Notiz geändert“ 19.12.2026 21:45:54 UTC, 1 Minute alt. **Praxistest L1 bestanden.**
- **Grenze:** Das Zwischendatum beim Deaktivieren ist nach der Reaktivierung nicht mehr sichtbar; dieser Fall ist in den isolierten Tests geprüft.

### DB-READ-2026-12-19-05 – PROD: E21 Löschfristen, Paket L0 Zählung (19.12.2026)

- **Status:** nur gelesen, nichts geändert. Projekt PROD `qdugtpzgefpswnnqbusd`.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob dieselbe lesende Abfrage in Supabase PROD ausgeführt werden darf.
- **Abfrage:** wörtlich wie DB-READ-2026-12-19-04 (`docs/e21-loeschfristen/L0_NUR_LESEN_ZAEHLUNG.sql`, md5 `59f753996be75d8eb7117bc9cd6634d3`). Nur Anzahlen, keine Personendaten.
- **Befund:** Saisons 1 (mit `end_date`; nicht fällig). Trainings 29 (**5 ohne Saison**; 0 außerhalb ihrer Saison; 0 fällig). Spieltage 7 (**1 ohne Saison**; 0 fällig). Spieler 45 (**11 inaktiv**; 1 mit Notiz; 0 mit Foto; **1 inaktiver Spieler mit Notiz**). Zugehörigkeitszeiträume 45 offen, 0 durch Wechsel beendet. Konten 9 (0 offene Einladungen; **1 Konto ohne jede Rolle**). Profile mit Profilbild 1. `restore_attempts` 0, `restore_receipts` 1, `e22_private.purge_runs` 1, `user_notifications` 20. Dateien: `club-assets` 1, `profile-avatars` 1; kein weiterer Bucket, also keine Exportdateien auf dem Server.
- **Bewertung:** In PROD ist nach D07 heute keine saisonbezogene Frist fällig. Fristen mit Fristbeginn „Ausscheiden“ bzw. „Ende der letzten Berechtigung“ sind mangels Datum nicht bestimmbar (11 inaktive Spieler, davon 1 mit Notiz; 1 Konto ohne Rolle). Vor L5: 5 Trainings und 1 Spieltag ohne Saison zuordnen oder Regel festlegen.

### DB-READ-2026-12-19-04 – DEV: E21 Löschfristen, Paket L0 Zählung (19.12.2026)

- **Status:** nur gelesen, nichts geändert. Projekt DEV `pzazqvvoruqnqhcorbwx`.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob die vorgelegte lesende Abfrage in Supabase DEV ausgeführt werden darf.
- **Abfrage:** `docs/e21-loeschfristen/L0_NUR_LESEN_ZAEHLUNG.sql` (md5 `59f753996be75d8eb7117bc9cd6634d3`), ohne Kommentarzeilen wörtlich übergeben. Nur Anzahlen, keine Personendaten.
- **Befund:** Saisons 5 (davon 2 ohne `end_date`; keine mit Saisonende älter als 2 bzw. 3 Jahre). Trainings 39 (0 ohne Saison; 26 in einer Saison ohne `end_date`; 0 außerhalb ihrer Saison; 0 fällig). Spieltage 27 (**4 ohne Saison**; 0 außerhalb ihrer Saison; 0 fällig). Spieler 53 (4 inaktiv; 8 mit Notiz; 2 mit `photo_path`; 0 mit `photo_data`; 0 inaktive mit Foto oder Notiz). Zugehörigkeitszeiträume 51 offen, 8 durch Wechsel beendet. Konten 19 (3 eingeladen und nie bestätigt, davon 0 älter als 90 Tage; 0 ohne jede Rolle). Profile mit Profilbild 2. `restore_attempts` 11, `restore_receipts` 36, `e22_private.purge_runs` 3, `user_notifications` 57. Dateien: `club-assets` 1, `player-photos` 2, **`profile-avatars` 4** (bei nur 2 Profilen mit Profilbild); kein weiterer Bucket, also keine Exportdateien auf dem Server.
- **Bewertung:** In DEV ist keine Frist fällig; echte Tests „Frist erreicht“ brauchen künstliche Altdaten in einer abgeschotteten Umgebung. Vor L5 klären: Saisons ohne Saisonende und Spieltage ohne Saison. Vor L6a/L7 klären: Profilbild-Dateien ohne Verweis im Profil.

### DB-READ-2026-12-19-03 – PROD: Vorprüfung R1 für E06 Teambildung (19.12.2026)

- **Status:** nur gelesen, nichts geändert. Projekt PROD `qdugtpzgefpswnnqbusd`.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob der Plan freigegeben ist und die Vorprüfung R1 in PROD ausgeführt werden darf.
- **Abfrage:** wie in `docs/prod-release/E06_TEAMBILDUNG_PROD_RELEASE_PLAN_2026-12-19.md` §4 (nur Systemkatalog).
- **Befund – bestanden, wie DEV:** `team_formation_modes` fehlt; `trainings.id` und `matchdays.id` sind `uuid`; `global_user_roles` vorhanden; `has_selected_team_context(p_team_id uuid)` und `is_team_member(p_team_id uuid)` vorhanden; 16 Policies auf `training_players`/`matchday_players` (DEV 8 + 8); `gen_random_uuid` verfügbar; letzte Ledger-Version PROD `20261218203749`.

### DB-READ-2026-12-19-02 – DEV: Zugriffsregeln und Trigger der Teamzuordnungen für E06 (19.12.2026)

- **Status:** nur gelesen, nichts geändert. Projekt DEV `pzazqvvoruqnqhcorbwx`.
- **Freigabe des Nutzers:** „Ja“ auf die vorgelegte lesende Abfrage (Schritt 4a der E06-Anforderung).
- **Abfrage:** Policies von `training_players`, `matchday_players`, `trainings`, `matchdays`; Signaturen `is_team_member`/`is_team_admin`/`can_manage_team`; Trigger der Teamzuordnungen; Tabellenrechte `authenticated`/`anon`; `to_regclass('public.team_formation_modes')`.
- **Befund:** Teamzuordnungen je 8 Policies (Teammitglied, Kontext-Admin lesend, Superadmin im Kontext schreibend); `can_manage_team` existiert nicht; an `training_players` nur die Prüfung auf aktive Spieler, an `matchday_players` zusätzlich E05/E22/E23-Trigger; `authenticated` mit vollen Tabellenrechten, `anon` ohne; Name `team_formation_modes` frei. Grundlage für DB-MIG-2026-E06-TF1.

### DB-READ-2026-12-19-01 – PROD: erster nächtlicher Löschlauf E22 (19.12.2026)

- **Status:** nur gelesen, nichts geändert. Projekt PROD `qdugtpzgefpswnnqbusd`.
- **Freigabe des Nutzers:** „Mach die Abfrage“ auf die Frage, ob die vorgelegte Abfrage lesend in PROD ausgeführt werden darf.
- **Abfrage:** `cron.job` mit `cron.job_run_details` für den Job `e22-purge-notifications`, die letzten 3 Läufe.
- **Befund:** Ein Lauf am 19.12.2026 um 02:17:00 UTC (03:17 Uhr Berlin), Status `succeeded`, Meldung „1 row“, Dauer etwa 0,1 Sekunden. Der Löschlauf in PROD arbeitet wie geplant (R4). „1 row“ ist nur die Rückgabe des Aufrufs, nicht die Zahl gelöschter Meldungen. Da Meldungen in PROD erst seit dem 18.12.2026 entstehen, war noch keine älter als die Aufbewahrungsfrist.

### DB-READ-2026-12-18-07 / -08 / -09 – PROD-Vergleich: Mannschaft anlegen durch Vereinsadmin (18.12.2026)

- **Status:** nur gelesen, nichts geändert. -07 = PROD `qdugtpzgefpswnnqbusd`, -08 = DEV `pzazqvvoruqnqhcorbwx` (gleiche Abfrage), -09 = PROD (Definition `admin_list_team_admin_candidates`).
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob die vorgelegte Vergleichsabfrage einmal in PROD und einmal in DEV ausgeführt werden darf; „Ja“ auf die Frage, ob die Definition von `admin_list_team_admin_candidates` in PROD gelesen werden darf.
- **Abfrage -07/-08:** md5 von `pg_get_functiondef` (exakt und ohne Leerraum/kleingeschrieben) für `public.admin_create_team` und `public.admin_list_team_admin_candidates`, dazu die Definition von `admin_create_team`.

| Funktion | md5 exakt PROD | md5 exakt DEV | md5 ohne Leerraum PROD | md5 ohne Leerraum DEV |
|---|---|---|---|---|
| `admin_create_team` | `b213fdd024fbc93cf7f238a6e0559c23` | `2b9f93190f78bf94008c64eabda75eb4` | `795ba40f9fe2bef0ec696c890fb15229` | `03d4e5b8bef61b7f1bceebe3f594cbf2` |
| `admin_list_team_admin_candidates` | `9458aedfd716b7b2f9c7ec9bf27c5c15` | `5506c32f7a84bfb075fd49bbfc422b18` | `0a285e330a7743a07c702b9d145a62d9` | `7846567315ccad70d7857b7a9b34c6a3` |

- **Befund:** Die Prüfsummen weichen nur wegen der Schreibweise ab (PROD ohne `AS` bei Tabellen-Aliassen, andere Zeilenumbrüche). Beide Funktionen wurden Zeile für Zeile verglichen und sind **inhaltlich gleich**: Zugriff für Superadmin mit genau diesem ausgewählten Verein oder für Vereinsadmin dieses Vereins; gleiche Prüfungen, gleiche Kandidatenliste (Vereinsmitglieder ohne Mannschaft), gleiches Anlegen von Mannschaft, Mannschaftsadmin-Rollen und optionaler Saison.
- **Folge:** Der App-Commit `2c8bd71` (Mannschaft anlegen in der Vereinsansicht) braucht in PROD keine Datenbankänderung.

### DB-READ-2026-12-18-06 – DEV: Darf ein Vereinsadmin Mannschaften anlegen? (18.12.2026)

- **Status:** nur gelesen, nichts geändert. Projekt DEV `pzazqvvoruqnqhcorbwx`.
- **Freigabe des Nutzers:** „Ja und ja“ auf die Frage, ob die vorgelegte Abfrage lesend in DEV ausgeführt werden darf.
- **Abfrage:** `pg_get_functiondef` von `public.admin_create_team`, `public.admin_list_team_admin_candidates`, `public.can_manage_club_context` und `public.is_club_admin`.
- **Befund:** Der Server lässt Vereinsadmins bereits zu. `admin_create_team` und `admin_list_team_admin_candidates` erlauben einen Superadmin mit genau diesem ausgewählten Verein **oder** einen Vereinsadmin dieses Vereins (`club_members` + `club_member_roles.role = 'club_admin'`). Die Sperre liegt nur in der App: `createSuperAdminTeam` verlangt `isSuperAdmin`, und der Knopf „+ Mannschaft anlegen“ steht nur in einer Ansicht, die Vereinsadmins nicht sehen.
- **Folge:** Für „Vereinsadmin legt Mannschaft an“ ist keine Datenbankänderung nötig, nur eine App-Änderung. PROD wurde nicht gelesen; vor einem PROD-Release ist die PROD-Definition gegen DEV zu vergleichen (eigene Freigabe).

### DB-READ-2026-12-18-05 – DEV: Vergleich der E22-Funktionen und -Trigger mit PROD (18.12.2026)

- **Status:** nur gelesen. Projekt DEV `pzazqvvoruqnqhcorbwx`. Freigabe wie oben („Ja und ja“).
- **Abfrage:** md5 von `pg_get_functiondef` je Funktion in `e22_private`, `public.e22_*` und `public.admin_create_club`; md5 über alle `e22_*`-Triggerdefinitionen.
- **Befund:** **Alle 20 Funktions-Prüfsummen und die Trigger-Prüfsumme (`50ba3ae232f067aa72ddf6d90b8fc85f`) sind in DEV und PROD identisch.** PROD entspricht damit genau dem in DEV getesteten Stand.

### DB-MIG-2026-E22-R3-PROD – E22 P1–P5 und Paket 8 (Verein anlegen ohne Vereinsadmin) in PROD (18.12.2026)

- **Status: In PROD ausgeführt am 18.12.2026** (Europe/Berlin). Projekt `qdugtpzgefpswnnqbusd`. Release-Schritt R3.
- **Freigabe des Nutzers:** „Ja und ja“ auf die Fragen, ob Protokoll und Plan hochgeladen (Commit `553f7aa`) und danach R3 in PROD ausgeführt werden darf (P1, P2, P3, P4, P4b, P5, Paket 8 nacheinander, mit Nachkontrolle und Halt bei der ersten Abweichung).
- **Voraussetzungen:** R1 bestanden (DB-READ-2026-12-18-03/-04), R2 Sicherung durch den Product Owner erstellt.
- **Quellen:** PROD-Dateien aus R0 (Commit `2d7ebda`), je Datei unverändert über Supabase-MCP `apply_migration` übergeben; md5 siehe Release-Plan Abschnitt 3.

| Paket | Name im Ledger | Ledger-Version PROD | Ergebnis |
|---|---|---|---|
| P1 | `e22_p1_notifications_foundation_prod` | `20261218202906` | success; Schema, Tabelle mit RLS, 1 Policy, 3 RPCs, 2 interne Funktionen |
| P2 | `e22_p2_training_matchday_triggers_prod` | `20261218203209` | success; 5 interne Funktionen, Trigger Trainings/Spieltage |
| P3 | `e22_p3_squad_suspension_reminder_events_prod` | `20261218203336` | success; 9 interne Funktionen, 7 E22-Trigger |
| P4 | `e22_p4_players_members_roles_transfers_prod` | `20261218203439` | success; 14 interne Funktionen, 12 E22-Trigger |
| P4b | `e22_p4b_role_notifications_per_change_prod` | `20261218203458` | success; beide Rollen-Funktionen mit Vorgangsnummer |
| P5 | `e22_p5_notifications_retention_prod` | `20261218203523` | success; Protokolltabelle, 16 interne Funktionen, 13 E22-Trigger |
| 8 | `club_create_without_admin_prod` | `20261218203605` | success; Postflight bestätigt neue Fassung |

- **Abschluss-Nachkontrolle PROD (read-only):** md5 aller E22-Funktionen und von `admin_create_club` erhoben; `admin_create_club` = `b3a24b951112185359743837ae16f0d3` (**gleich DEV** nach DB-MIG-2026-CLUB-CREATE-NO-ADMIN); md5 der 13 E22-Triggerdefinitionen `50ba3ae232f067aa72ddf6d90b8fc85f`; `anon` darf `admin_create_club` nicht ausführen; 0 Benachrichtigungen vorhanden; Ledger enthält genau die 7 neuen Einträge. Vergleich mit DEV: alle identisch (DB-READ-2026-12-18-05).
- **Nicht ausgeführt:** P5b (R4, `pg_cron`, eigene Freigabe); App-Deploy (R5).
- **Rollback:** PROD-Rückweg-Dateien `supabase/rollback/20261218200[0-7]00_*_prod_rollback.sql`, nicht ausgeführt; Reihenfolge rückwärts (8, P5, P4b, P4, P3, P2, P1). Paket-8-Rückweg stellt die alte Logik in DEV-Schreibweise her (siehe R1, Punkt g).
- **Wirkung für Nutzer:** Ab jetzt entstehen in PROD Benachrichtigungen im Hintergrund; sichtbar erst mit dem App-Deploy (R5). Bestehende Daten unverändert.

### DB-READ-2026-12-18-03 / -04 – E22-Release R1: PROD-Vorprüfung mit DEV-Vergleich (18.12.2026)

- **Status:** nur gelesen, nichts geändert. -03 = PROD `qdugtpzgefpswnnqbusd`, -04 = DEV `pzazqvvoruqnqhcorbwx` (gleiche Abfrage zum Vergleich).
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob die lesende Abfrage einmal in PROD und einmal in DEV ausgeführt werden darf (SQL vorher vollständig vorgelegt; md5 der Abfrage `0d4274bdd8c3d599be1eb705db531431`, Kopie im Release-Plan Abschnitt 4 beschrieben).
- **Abfrage:** nur Systemkatalog: E22-Objekte, 19 Basistabellen (md5 über Spaltenname:Typ, Triggernamen), Fremdschlüssel `matchday_players` → `matchdays`, drei Funktionen, `pg_cron`, letzte Ledger-Version, Definition `admin_create_club`.
- **Befund PROD:**
  - a) E22 nicht vorhanden (kein `e22_private`, keine `user_notifications`, 0 E22-Funktionen, 0 E22-Trigger). ✅
  - b) alle 19 Tabellen vorhanden; **Spalten-Prüfsummen bei allen 19 Tabellen gleich DEV**; Trigger in PROD = Trigger in DEV ohne die 13 `e22_*`-Trigger (keine weitere Abweichung). ✅
  - c) `matchday_players_matchday_id_fkey` mit `on delete cascade`. ✅
  - d) `e24_transfer_in_progress`, `is_super_admin`, `admin_create_club` vorhanden. ✅
  - e) `pg_cron` verfügbar, nicht eingeschaltet. ✅
  - f) letzte Ledger-Version PROD `20261215191802` (DEV `20261218175121`).
  - g) `admin_create_club` in PROD: **inhaltlich gleich** der alten DEV-Fassung (gleiche Prüfungen, Meldungen, Einfügungen, Kontext-Setzung), aber **anders geschrieben** (Großschreibung, Windows-Zeilenenden, Umbrüche). Bewertung: kein Hindernis. Paket 8 ersetzt die Funktion durch die DEV-Schreibweise mit der Änderung; der PROD-Rückweg stellt die alte Logik in DEV-Schreibweise her (inhaltlich gleich, Wortlaut nicht byte-gleich). Wortlaut PROD hier gesichert durch diese Abfrage.
- **Bewertung:** Keine Abweichung, die R3 verhindert. R1 bestanden.

### DB-MIG-2026-CLUB-CREATE-NO-ADMIN – Verein anlegen ohne Vereinsadmin (DEV, 18.12.2026)

- **Status: In DEV ausgeführt am 18.12.2026.** Projekt `pzazqvvoruqnqhcorbwx`.
- **Freigabe des Nutzers:** „Ja“ auf die Fragen, ob die Dateien hochgeladen (Commit `c3c4a27`) und die Migration danach in DEV ausgeführt werden darf, mit Nachkontrolle.
- **Ausführung:** Supabase-MCP `apply_migration`, Name `club_create_without_admin_dev`, Datei unverändert übergeben, Ergebnis `success`. **Ledger-Version `20261218175121`** (weicht vom Dateinamen ab). Pre- und Postflight erfolgreich.
- **Nachkontrolle (read-only):** neue Fassung aktiv (md5 der Funktionsdefinition `b3a24b951112185359743837ae16f0d3`); `authenticated` darf ausführen, `anon` nicht; Ledger-Eintrag vorhanden.
- **Anlass:** Weg B (Product Owner, 18.12.2026): Vereinsadmin direkt im Formular „Neuen Verein anlegen“ einladen. Grundlage DB-READ-2026-12-18-02.
- **Quelle:** `supabase/migrations/20261218120000_club_create_without_admin_dev.sql` (md5 `d23135c51e82703729b7f42a30a759e9`, 5942 Byte).
- **Änderung:** `public.admin_create_club` erlaubt `p_club_admin_user_id = null`; dann nur Verein anlegen und Kontext des Superadmins setzen. Mit gewähltem Konto unverändert (alle Prüfungen, Mitgliedschaft, Rolle `club_admin`). Signatur, Rückgabe, Rechte unverändert; Pre- und Postflight in der Datei.
- **Lokal geprüft (PostgreSQL 16, Nachbau der beteiligten Tabellen):** alte Fassung lehnt leeren Admin ab; neue Fassung legt Verein ohne Admin an, mit freiem Konto wie bisher; Konto schon in Verein, Superadmin als Admin und Nicht-Superadmin werden weiter abgewiesen; Rollback stellt das alte Verhalten wieder her.
- **Rollback:** `supabase/rollback/20261218120000_club_create_without_admin_dev_rollback.sql` (md5 `56debe414b667a0cf1a66bf92a04da0f`), Wortlaut der gelesenen DEV-Fassung.
- **App:** `index.html` – Formular mit Auswahl „Neu einladen“ (Name, E-Mail) oder „Bestehendes Konto“; nach dem Anlegen Einladung über `invite-member` (Rolle `club_admin`). Schlägt die Einladung fehl, bleibt der Verein bestehen, mit Hinweis.
### DB-MIG-2026-E24-2A-PROD – E24 Paket 2a: Wechselvorgang am Server (PROD, 15.12.2026)

- **Status: In PROD ausgeführt am 15.12.2026** (Europe/Berlin). Projekt `qdugtpzgefpswnnqbusd`. Release-Schritt R4.1.
- **Freigabe des Nutzers:** „Backups erstellt. Fuhre den nachsten Schritt aus“ (R3 erledigt, Freigabe für R4.1); Nachkontrolle mit „Ja“ freigegeben.
- **Vorprüfung:** DB-READ-2026-12-15-01 bis -03, bestanden.
- **Quelle:** `supabase/migrations/20261215100000_e24_paket_2a_player_team_transfers_prod.sql` (md5 `10dc7beb7944c2d98873bbcf22ddc9c7`, 39998 Byte, vor der Ausführung gepusht mit Commit `a2d51a0`); unverändert übergeben. Geprüft lokal (PostgreSQL 16) und in CI (PostgreSQL 17.6).
- **Ausführung:** Supabase-MCP `apply_migration`, Name `e24_paket_2a_player_team_transfers_prod`, Ergebnis `success`. **Ledger-Version `20261215172930`** (weicht vom Dateinamen ab). Pre- und Postflight in der Migration erfolgreich.
- **Betroffene Objekte:** wie DEV (DB-MIG-2026-E24-2A): Tabellen `player_team_transfers` und `e24_transfer_tx`, Zeitraum-Regeln `ptm_start_reason_check`/`ptm_end_reason_check` statt `ptm_paket1_initial_open`, 9 neue Funktionen, 6 neue Trigger, 3 SELECT-Policies. Geändert: `e05_assign_player_suspensions` (wie DEV) und `protect_player_active_status` (PROD-Logik ohne Superadmin-Zweig plus Ausnahme für den Wechselweg).
- **Nachkontrolle (read-only, Systemkatalog und Anzahlen):** alle 14 Funktionen md5-gleich mit dem Stand im lokalen Test derselben Datei (u. a. `protect_player_active_status` `a29bade29b8e4d8351ec163dd1820f9c`, `e05_assign_player_suspensions` `3bbc24e74d7791d36bc678578af73a68`, `e24_transfer_players` `4b6a9c9aff375601869122a95432504d`, `e24_transfers_reject_mutation` `923d183eca4233282ea7cf44acda281b`); Wechselprotokoll leer; 42 Spieler / 42 Zeiträume / 0 nicht-initiale; Regeln `ptm_end_consistency`, `ptm_end_reason_check`, `ptm_start_reason_check`, `ptm_valid_range`; RLS aktiv auf beiden neuen Tabellen; Client-Rechte nur `authenticated` SELECT auf `player_team_transfers`, keine auf `e24_transfer_tx`; 3 Policies; 8 `e24_*`-Trigger (2 aus 1a + 6 neu).
- **Rollback:** `supabase/rollback/20261215100000_e24_paket_2a_player_team_transfers_prod_rollback.sql` (md5 `6e66cb462164a959d5acbc6fb8a4fb72`), nicht ausgeführt; nur nach gesonderter Freigabe und nur verlustfrei, solange es keinen echten Wechsel gibt.
- **Wirkung für Nutzer:** keine sichtbare; die Wechsel-Oberfläche ist in PROD aus (`TRANSFER_ENABLED`).

### DB-MIG-2026-E24-3A-PROD – E24 Paket 3a: Vereinsliste ohne doppelte Personen (PROD, 15.12.2026)

- **Status: In PROD ausgeführt am 15.12.2026** (Europe/Berlin). Projekt `qdugtpzgefpswnnqbusd`. Release-Schritt R4.2.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob Paket 3a (R4.2) in der PROD-Datenbank eingespielt werden darf; Nachkontrolle mit „Ja“ freigegeben.
- **Quelle:** `supabase/migrations/20261215100100_e24_paket_3a_club_players_without_duplicates_prod.sql` (md5 `f9b242ecb518da5b358c4df25372ce62`, 3228 Byte, vor der Ausführung gepusht mit Commit `a2d51a0`); unverändert übergeben.
- **Ausführung:** Supabase-MCP `apply_migration`, Name `e24_paket_3a_club_players_without_duplicates_prod`, Ergebnis `success`. **Ledger-Version `20261215180013`**. Pre- und Postflight erfolgreich.
- **Betroffene Objekte:** nur `public.get_club_players(uuid)` (durch Wechsel abgelöste Einträge erscheinen nicht doppelt). Rückgabe, Rechteprüfung, Sortierung unverändert. Keine Daten geändert.
- **Nachkontrolle (read-only, Systemkatalog):** md5 `ba3efda7966ff55a2945e14ac1ceb3e3` = Stand im lokalen Test derselben Datei; ACL `{postgres=X, authenticated=X, service_role=X}` (unverändert), `anon` darf nicht ausführen; SECURITY DEFINER.
- **Rollback:** `supabase/rollback/20261215100100_e24_paket_3a_club_players_without_duplicates_prod_rollback.sql` (md5 `f43ee9f5c77c8b209725edf5a36f44d0`), nicht ausgeführt; stellt den PROD-Stand (`ac888430…`) zeichengenau wieder her.
- **Wirkung für Nutzer:** keine sichtbare, solange es in PROD keine Wechsel gibt.

### DB-MIG-2026-IMG-SEC-04-PROD – Spielerfotos für Vereinsadmins im Mannschaftskontext (PROD, 15.12.2026)

- **Status: In PROD ausgeführt am 15.12.2026** (Europe/Berlin). Projekt `qdugtpzgefpswnnqbusd`. Release-Schritt R4.3.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob IMG-SEC-04 (R4.3) in der PROD-Datenbank eingespielt werden darf; Nachkontrolle mit „Ja“ freigegeben.
- **Quelle:** `supabase/migrations/20261215100200_img_sec_04_player_photos_club_admin_context_prod.sql` (md5 `4bb8ffc09e446cf1d0783de337ce8b99`, 3907 Byte, vor der Ausführung gepusht mit Commit `a2d51a0`); unverändert übergeben.
- **Ausführung:** Supabase-MCP `apply_migration`, Name `img_sec_04_player_photos_club_admin_context_prod`, Ergebnis `success`. **Ledger-Version `20261215190600`**. Pre- und Postflight erfolgreich.
- **Betroffene Objekte:** nur `private.can_manage_player_photo(uuid,uuid)` (zusätzlich erlaubt: geöffneter Mannschaftskontext über `has_selected_team_context`). Speicherregeln, Buckets, Dateien und Pfadprüfung unverändert. Keine Daten geändert.
- **Nachkontrolle (read-only, Systemkatalog):** md5 `24e04bee96ccc7ee79639b073803d463` = Stand im lokalen Test derselben Datei; ACL `{postgres=X, authenticated=X}` (unverändert), `anon` darf nicht ausführen; weiterhin 4 Speicherregeln `player_photos*` mit der Prüffunktion.
- **Rollback:** `supabase/rollback/20261215100200_img_sec_04_player_photos_club_admin_context_prod_rollback.sql` (md5 `c7cb9309ac338626a75e769eaa7924a4`), nicht ausgeführt; stellt den PROD-Stand (`467da31d…`) zeichengenau wieder her.
- **Wirkung für Nutzer:** Vereinsadmins (und Superadmins) sehen in einer über die Vereinsansicht geöffneten Mannschaft die Spielerfotos und können sie hochladen und löschen. Für Mannschaftsmitglieder unverändert.

### DB-MIG-2026-E24-4B1-PROD – E24 Paket 4b-1: Wiederherstellung bricht nach einem Wechsel nicht mehr ab (PROD, 15.12.2026)

- **Status: In PROD ausgeführt am 15.12.2026** (Europe/Berlin). Projekt `qdugtpzgefpswnnqbusd`. Release-Schritt R4.4.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob Paket 4b-1 (R4.4) in der PROD-Datenbank eingespielt werden darf; Nachkontrolle mit „Ja“ freigegeben.
- **Quelle:** `supabase/migrations/20261215100300_e24_paket_4b1_restore_skip_after_transfer_prod.sql` (md5 `d21e4a6a5c1239a8a37ec7e770d242e7`, 45468 Byte, vor der Ausführung gepusht mit Commit `a2d51a0`); unverändert übergeben. Rumpf byte-gleich mit der DEV-Datei (DB-MIG-2026-E24-4B1).
- **Ausführung:** Supabase-MCP `apply_migration`, Name `e24_paket_4b1_restore_skip_after_transfer_prod`, Ergebnis `success`. **Ledger-Version `20261215191118`**. Preflight (Ausgangsstand `51f9ba26…`, Hilfsfunktion `92b8cb6a…`, Rechte) und Postflight (md5 `909eb505…`, Rechte) erfolgreich.
- **Betroffene Objekte:** nur `ap_br02_private.apply_restore_preview_receipt_v1` (Weglassen von Anwesenheiten/Zu-/Absagen nach einem Wechsel, Grund `PLAYER_TRANSFERRED_OUT`). Signatur, Rechte, Tabellen, RLS, Storage unverändert. Keine Daten geändert, kein DELETE.
- **Nachkontrolle (read-only, Systemkatalog):** Apply md5 `909eb5056d184df4107fb873310bff3d` (= DEV); Disziplin-Hilfsfunktion unverändert `92b8cb6a6ceccbd66bd2960a55b26ca6`; ACL `{postgres=X}`; `authenticated`, `service_role`, `anon` dürfen nicht direkt ausführen.
- **Rollback:** `supabase/rollback/20261215100300_e24_paket_4b1_restore_skip_after_transfer_prod_rollback.sql` (md5 `ca6487ff63d90c571a79aff78f978b21`), nicht ausgeführt.
- **Wirkung für Nutzer:** keine sichtbare; ältere Wiederherstellungspläne laufen wie bisher.

### DB-MIG-2026-E24-4B2-PROD – E24 Paket 4b-2: Wechselprotokoll und Zeiträume bei der Wiederherstellung (PROD, 15.12.2026)

- **Status: In PROD ausgeführt am 15.12.2026** (Europe/Berlin). Projekt `qdugtpzgefpswnnqbusd`. Release-Schritt R4.5.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob Paket 4b-2 (R4.5) in der PROD-Datenbank eingespielt werden darf; Nachkontrolle mit „Ja“ freigegeben.
- **Quelle:** `supabase/migrations/20261215100400_e24_paket_4b2_restore_transfer_history_prod.sql` (md5 `dfccce25f7d38129741b38c4604a0eec`, 73500 Byte, vor der Ausführung gepusht mit Commit `a2d51a0`); unverändert übergeben. Rumpf byte-gleich mit der DEV-Datei (DB-MIG-2026-E24-4B2).
- **Ausführung:** Supabase-MCP `apply_migration`, Name `e24_paket_4b2_restore_transfer_history_prod`, Ergebnis `success`. **Ledger-Version `20261215191802`**. Preflight und Postflight (md5 aller drei Funktionen, Rechte, Trigger, Kopie vollständig) erfolgreich.
- **Betroffene Objekte:** wie DEV: Spalten `from_player_id_snapshot`/`to_player_id_snapshot` und Trigger `e24_transfers_keep_player_ids` auf `player_team_transfers` (einmaliges Nachtragen betraf 0 Zeilen, Protokoll leer); Beleg-Regel `package_version` 1 oder 2; `issue_restore_preview_receipt_v2` und `apply_restore_preview_receipt_v1` (Zeiträume und Wechsel aus Backup-Format 2). Keine bestehenden Daten geändert.
- **Nachkontrolle (read-only, Systemkatalog und Anzahlen):** Apply `2fe31766…`, Beleg `a5885c59…`, Kopie `6b8e9b02…` (alle = DEV); Prüfregel `CHECK ((package_version = ANY (ARRAY[1, 2])))`; beide neuen Spalten vorhanden; Trigger `e24_transfers_keep_player_ids`, `e24_transfers_no_truncate`, `e24_transfers_no_update_delete` aktiv; Wechselprotokoll 0 Zeilen; Belege: 1 × Format 1, 0 × Format 2; Apply für `authenticated`/`service_role`/`anon` gesperrt; Beleg-Funktion nur `service_role`. (Erster Lauf der Abfrage scheiterte an einer fehlenden Typumwandlung `tgenabled::text`; derselbe Inhalt mit Umwandlung erneut gelesen.)
- **Rollback:** `supabase/rollback/20261215100400_e24_paket_4b2_restore_transfer_history_prod_rollback.sql` (md5 `ff4f20ec82bdd1cfaccbe3d2d4085b7f`), nicht ausgeführt.
- **Zugehörige Edge Functions:** `ap-br02-restore-preview` und `create-backup-package` (R5, eigene Freigaben).
- **Wirkung für Nutzer:** keine sichtbare bis R5; Wiederherstellungen laufen wie bisher.

### DB-MIG-2026-E22-P1 – E22 Paket P1: Benachrichtigungen, Grundgerüst (DEV, 16.12.2026)

- **Status: In DEV ausgeführt am 16.12.2026** (Europe/Berlin). Projekt `pzazqvvoruqnqhcorbwx`. PROD nicht betroffen.
- **Freigabe des Nutzers:** „Ja“ auf die Vorlage mit vollständigem SQL, Zweck, Zielumgebung DEV und lesender Nachkontrolle.
- **Quelle:** `supabase/migrations/20261213160000_e22_p1_notifications_foundation_dev.sql` (md5 `be88c9efefdad0bd45344530d4c748ed`, 10721 Byte, Stand `develop` Commit `a130257`); unverändert übergeben. Die Kopfzeile „ENTWURF – NICHT AUSGEFÜHRT“ in der Datei bleibt bewusst stehen, damit die Prüfsumme dem ausgeführten Text entspricht; maßgeblich ist dieser Eintrag. Vorher lokal getestet (PostgreSQL 16, inkl. Nachbau der E24-Wechselmarkierung).
- **Ausführung:** Supabase-MCP `execute_sql` (eine Transaktion, `begin … commit`), Ergebnis ohne Fehler. **Kein Eintrag im Migrations-Ledger** (nicht über `apply_migration` ausgeführt). Preflight in der Migration bestanden.
- **Betroffene Objekte (alle neu):** Schema `e22_private`; Tabelle `public.user_notifications` mit 4 Indizes (davon 1 eindeutig für ungelesene Zeilen je Empfänger und Gruppe), RLS aktiv, 1 SELECT-Policy `user_notifications_select_own`; Funktionen `public.e22_get_unread_notification_count()`, `public.e22_mark_notifications_read(uuid[])`, `public.e22_mark_all_notifications_read()`, `e22_private.team_recipients(uuid)`, `e22_private.notify(text,uuid,uuid,text,uuid,text,jsonb,uuid[],boolean)`. Keine bestehenden Tabellen, Funktionen, Trigger oder Policies geändert; keine Trigger angelegt.
- **Nachkontrolle (read-only, Systemkatalog):** Tabelle vorhanden; RLS an; 1 Policy; 0 Zeilen; `authenticated` darf nicht schreiben; `anon` darf nicht lesen und nicht zählen; `authenticated` hat keinen Zugriff auf `e22_private`; `authenticated` darf markieren; `public.e24_transfer_in_progress()` vorhanden (Wechselprüfung aktiv). Alle Werte wie erwartet.
- **Rollback:** `supabase/rollback/20261213160000_e22_p1_notifications_foundation_dev_rollback.sql` (md5 `6fb2ef3e632235a493b221f9b9a5c44d`); einmalig für die Neuanlage ausgeführt (siehe Nachtrag), sonst nur nach gesonderter Freigabe. Bricht ab, sobald Trigger aus P2–P4 die Funktionen nutzen.
- **Wirkung für Nutzer:** keine sichtbare; es entstehen noch keine Benachrichtigungen (Auslöser folgen in P2–P4, Oberfläche in P6).
- **Nachtrag 16.12.2026 – Neuanlage über die Migrationsfunktion (Freigabe „Ja“ zu Weg A):** Damit P1 im Supabase-Migrations-Ledger steht, wurde P1 auf DEV entfernt und unverändert neu angelegt:
  1. Lesende Vorprüfung `select count(*) from public.user_notifications` → 0 Zeilen.
  2. Rollback-Datei (md5 `6fb2ef3e632235a493b221f9b9a5c44d`) per `execute_sql` ausgeführt, ohne Fehler; Guard bestanden (keine abhängigen Trigger).
  3. Migrationsdatei unverändert (md5 `be88c9efefdad0bd45344530d4c748ed`) per `apply_migration`, Name `e22_p1_notifications_foundation_dev`, Ergebnis `success`. **Ledger-Version `20261216051105`** (weicht vom Dateinamen ab).
  4. Nachkontrolle wie oben, alle Werte wie erwartet; Ledger-Eintrag vorhanden.
  Damit ist der erste Ausführungsweg (`execute_sql`, ohne Ledger) abgelöst. Datenverlust: keiner (Tabelle war leer).

### DB-MIG-2026-E22-P2 – E22 Paket P2: Benachrichtigungen für Trainings und Spieltage (DEV, 16.12.2026)

- **Status: In DEV ausgeführt am 16.12.2026** (Europe/Berlin). Projekt `pzazqvvoruqnqhcorbwx`. PROD nicht betroffen.
- **Freigabe des Nutzers:** „Ja“ auf die Vorlage mit SQL, Zweck, Zielumgebung DEV und lesender Nachkontrolle.
- **Quelle:** `supabase/migrations/20261216100000_e22_p2_training_matchday_triggers_dev.sql` (md5 `0ef0fc676eaa99592fe10d4ffcd89f8f`, 11780 Byte, vor der Ausführung gepusht mit Commit `43bf1d8`); unverändert übergeben. Vorher lokal getestet (PostgreSQL 16, als `authenticated`).
- **Ausführung:** Supabase-MCP `apply_migration`, Name `e22_p2_training_matchday_triggers_dev`, Ergebnis `success`. **Ledger-Version `20261216055739`** (weicht vom Dateinamen ab). Preflight bestanden.
- **Betroffene Objekte:** geändert `e22_private.notify` (einzige Änderung: Zusammenführen von `params.ids` bei ungelesener Meldung derselben Gruppe, R4); neu `e22_private.event_at(date,time)`, `e22_private.on_training_change()`, `e22_private.on_matchday_change()`, Trigger `e22_trainings_notify` (AFTER UPDATE OF status, training_date, start_time ON `trainings`) und `e22_matchdays_notify` (AFTER INSERT OR UPDATE OF status, match_date, kickoff_time ON `matchdays`). Bestehende Tabellen, Daten und Trigger unverändert.
- **Nachkontrolle (read-only, Systemkatalog):** 2 E22-Trigger; 5 Trigger gesamt auf `trainings`/`matchdays` (3 bestehende + 2 neue); `notify` mit Sammelmeldung; `authenticated` hat kein EXECUTE auf die Triggerfunktionen; 0 Benachrichtigungen; Ledger-Eintrag vorhanden. Alle Werte wie erwartet.
- **Rollback:** `supabase/rollback/20261216100000_e22_p2_training_matchday_triggers_dev_rollback.sql` (md5 `1c86e0154b75718f87952177dd1ce486`), nicht ausgeführt; entfernt Trigger und Funktionen und setzt `notify` auf den P1-Stand zurück. Erzeugte Benachrichtigungen bleiben erhalten.
- **Wirkung für Nutzer:** Ab jetzt entstehen in DEV Benachrichtigungen für die Ereignisse 1–4, 12, 14 (Tabelle `user_notifications`); sichtbar erst mit P6 (Glocke/Liste).

### DB-MIG-2026-E22-P3 – E22 Paket P3: Benachrichtigungen für Kader, Sperren, Vormerkungen und Ereignisse (DEV, 16.12.2026)

- **Status: In DEV ausgeführt am 16.12.2026** (Europe/Berlin). Projekt `pzazqvvoruqnqhcorbwx`. PROD nicht betroffen.
- **Freigabe des Nutzers:** „ja“ auf die Vorlage mit SQL, Zweck, Zielumgebung DEV und lesender Nachkontrolle.
- **Quelle:** `supabase/migrations/20261216120000_e22_p3_squad_suspension_reminder_events_dev.sql` (md5 `7abfeb44ce231f18bff787ea82ddc279`, 8891 Byte, vor der Ausführung gepusht mit Commit `01adc88`); unverändert übergeben. Vorher lokal getestet (PostgreSQL 16, als `authenticated`, inkl. E24-Wechselmarkierung).
- **Ausführung:** Supabase-MCP `apply_migration`, Name `e22_p3_squad_suspension_reminder_events_dev`, Ergebnis `success`. **Ledger-Version `20261216150454`** (weicht vom Dateinamen ab). Preflight bestanden.
- **Betroffene Objekte (alle neu):** Funktionen `e22_private.on_squad_change()`, `on_suspension_change()`, `on_reminder_change()`, `on_behavior_event()`; Trigger `e22_matchday_players_insert_notify` / `e22_matchday_players_delete_notify` (Statement-Trigger mit Übergangstabelle auf `matchday_players`), `e22_suspensions_notify` (Constraint-Trigger, DEFERRABLE INITIALLY DEFERRED, auf `training_suspensions`), `e22_reminders_notify` (auf `matchday_nomination_reminders`), `e22_behavior_events_notify` (auf `training_behavior_events`). Bestehende Tabellen, Daten, Funktionen und Trigger unverändert.
- **Offener Punkt aus dem Konzept erledigt:** Der Altpfad Backup-Import im Frontend existiert nicht mehr (entfernt mit E24 Paket 4c, Commit `845f4d5`).
- **Nachkontrolle (read-only, Systemkatalog):** 7 E22-Trigger (2 aus P2 + 5 neue), alle 5 P3-Trigger vorhanden; Sperren-Trigger verzögert; `authenticated` hat kein EXECUTE auf die Triggerfunktionen; Ledger-Eintrag vorhanden. Alle Werte wie erwartet.
- **Rollback:** `supabase/rollback/20261216120000_e22_p3_squad_suspension_reminder_events_dev_rollback.sql` (md5 `d350335e987b90435534652fe072fb67`), nicht ausgeführt. Rückbau-Reihenfolge immer P3 → P2 → P1. Erzeugte Benachrichtigungen bleiben erhalten.
- **Wirkung für Nutzer:** Ab jetzt entstehen in DEV zusätzlich Benachrichtigungen für die Ereignisse 5, 6, 10, 15; sichtbar erst mit P6.

### DB-MIG-2026-E22-P4 – E22 Paket P4: Benachrichtigungen für Spieler, Mitglieder, Rollen und Mannschaftswechsel (DEV, 16.12.2026)

- **Status: In DEV ausgeführt am 16.12.2026** (Europe/Berlin). Projekt `pzazqvvoruqnqhcorbwx`. PROD nicht betroffen.
- **Freigabe des Nutzers:** „Ja“ auf die Vorlage mit SQL, Zweck, Zielumgebung DEV und lesender Nachkontrolle.
- **Quelle:** `supabase/migrations/20261216140000_e22_p4_players_members_roles_transfers_dev.sql` (md5 `61ff0a8842f7a14a6c96f4e4e5438e0b`, 12702 Byte, vor der Ausführung gepusht mit Commit `4422b70`); unverändert übergeben. Vorher lokal getestet (PostgreSQL 16, inkl. nachgestelltem E24-Sammelwechsel, Löschen von Benutzer und Mannschaft).
- **Ausführung:** Supabase-MCP `apply_migration`, Name `e22_p4_players_members_roles_transfers_dev`, Ergebnis `success`. **Ledger-Version `20261216164913`** (weicht vom Dateinamen ab). Preflight bestanden.
- **Betroffene Objekte (alle neu):** Funktionen `e22_private.on_player_change()`, `on_member_joined()`, `on_team_role_change()`, `on_club_role_change()`, `on_player_transfer()`; Trigger `e22_players_notify` (auf `players`), `e22_team_members_notify`, `e22_team_roles_notify`, `e22_club_roles_notify` (Constraint-Trigger, DEFERRABLE INITIALLY DEFERRED, auf `team_members`, `team_member_roles`, `club_member_roles`), `e22_transfers_notify` (auf `player_team_transfers`, Ereignis 16 mit `force`). Bestehende Tabellen, Daten, Funktionen und Trigger unverändert; `e24_transfer_players` unverändert (Abschnitt 4a des Konzepts).
- **Nachkontrolle (read-only, Systemkatalog):** 12 E22-Trigger (2 P2 + 5 P3 + 5 P4); Mitglieds- und Rollen-Trigger verzögert; `authenticated` hat kein EXECUTE auf die Triggerfunktionen; Ledger-Eintrag vorhanden. Alle Werte wie erwartet.
- **Rollback:** `supabase/rollback/20261216140000_e22_p4_players_members_roles_transfers_dev_rollback.sql` (md5 `d89e54d2faf065a99dc626eb606ed2a9`), nicht ausgeführt. Rückbau-Reihenfolge P4 → P3 → P2 → P1. Erzeugte Benachrichtigungen bleiben erhalten.
- **Wirkung für Nutzer:** Ab jetzt entstehen in DEV zusätzlich Benachrichtigungen für die Ereignisse 7, 8, 9, 16; sichtbar erst mit P6. Damit ist E24-Paket 5 (Benachrichtigungen) in DEV umgesetzt.

### DB-MIG-2026-E22-P5 – E22 Paket P5: Aufbewahrung und Löschen von Benachrichtigungen (DEV, 16.12.2026)

- **Status: In DEV ausgeführt am 16.12.2026** (Europe/Berlin). Projekt `pzazqvvoruqnqhcorbwx`. PROD nicht betroffen.
- **Freigabe des Nutzers:** „Ja“ auf die Vorlage mit SQL, Zweck, Zielumgebung DEV und lesender Nachkontrolle.
- **Quelle:** `supabase/migrations/20261216160000_e22_p5_notifications_retention_dev.sql` (md5 `ab5e3dba7ed76684b045ccdce8ec848e`, 5285 Byte, vor der Ausführung gepusht mit Commit `c6a00a0`); unverändert übergeben. Vorher lokal getestet (PostgreSQL 16).
- **Ausführung:** Supabase-MCP `apply_migration`, Name `e22_p5_notifications_retention_dev`, Ergebnis `success`. **Ledger-Version `20261216171234`**. Preflight bestanden.
- **Betroffene Objekte (alle neu):** Tabelle `e22_private.purge_runs` (nur Zeitpunkt, Dauer, Anzahlen); Funktion `e22_private.purge_notifications()` (gelesen > 30 Tage, angelegt > 90 Tage, Mannschaftsmeldungen ohne Rolle; Protokoll > 365 Tage); Funktion `e22_private.on_team_role_removed()` mit Constraint-Trigger `e22_team_roles_purge` (AFTER DELETE ON `team_member_roles`, DEFERRABLE INITIALLY DEFERRED): löscht Mannschaftsmeldungen sofort, wenn die letzte Rolle in der Mannschaft wegfällt; Rollenmeldungen (ohne `team_id`) bleiben.
- **Nachkontrolle (read-only):** Protokoll, Funktion und verzögerter Trigger vorhanden; `authenticated` hat kein EXECUTE; 14 Benachrichtigungen unverändert vorhanden; Ledger-Eintrag vorhanden. Alle Werte wie erwartet.
- **Rollback:** `supabase/rollback/20261216160000_e22_p5_notifications_retention_dev_rollback.sql` (md5 `ac952ab591f00ac7f68aee32b4ef0f2d`), nicht ausgeführt; bricht ab, solange der Zeitplan aus P5b besteht. Rückbau-Reihenfolge P5b → P5 → P4 → P3 → P2 → P1.

### DB-MIG-2026-E22-P5B – E22 Paket P5b: pg_cron eingeschaltet, täglicher Löschlauf (DEV, 16.12.2026)

- **Status: In DEV ausgeführt am 16.12.2026** (Europe/Berlin). Projekt `pzazqvvoruqnqhcorbwx`. PROD nicht betroffen.
- **Freigabe des Nutzers:** „Ja“ auf die gesonderte Vorlage (Einschalten von `pg_cron` und Zeitplan), mit SQL, Zweck, Zielumgebung DEV und lesender Nachkontrolle.
- **Quelle:** `supabase/migrations/20261216161000_e22_p5b_notifications_purge_schedule_dev.sql` (md5 `3f934a959ace2b6929264ee8ed8b685f`, 1421 Byte, gepusht mit Commit `c6a00a0`); unverändert übergeben. Lokal nicht testbar (pg_cron dort nicht vorhanden); Prüfung direkt in DEV.
- **Ausführung:** Supabase-MCP `apply_migration`, Name `e22_p5b_notifications_purge_schedule_dev`, Ergebnis `success`. **Ledger-Version `20261216171606`**.
- **Betroffene Objekte:** Erweiterung `pg_cron` 1.6.4 eingeschaltet (Schema `pg_catalog`, Verwaltungsschema `cron`); Zeitplan `e22-purge-notifications`, `17 2 * * *` (täglich 02:17 UTC), Befehl `select e22_private.purge_notifications()`.
- **Nachkontrolle (read-only):** `pg_cron` 1.6.4; 1 Zeitplan gesamt; E22-Zeitplan aktiv mit erwarteter Zeit und Befehl; Ledger-Eintrag vorhanden.
- **Erster Lauf geprüft (17.12.2026, read-only, freigegeben):** `cron.job_run_details`: Start 2026-12-17 02:17:00 UTC, Status `succeeded`, Rückmeldung `1 row`. `e22_private.purge_runs`: ein Eintrag (id 1), Dauer 112 ms, gelöscht 0 / 0 / 0 (gelesen, abgelaufen, Rollenverlust) – erwartet, da alle Meldungen jünger als 30 Tage sind.
- **Rollback:** `supabase/rollback/20261216161000_e22_p5b_notifications_purge_schedule_dev_rollback.sql` (md5 `1f165450ba69daf9b50d86cb9df5e131`), nicht ausgeführt; entfernt den Zeitplan und schaltet `pg_cron` nur aus, wenn kein anderer Zeitplan existiert.
- **Wirkung für Nutzer:** keine sichtbare; Benachrichtigungen werden nach den Fristen aus D07/E22 §6 automatisch gelöscht.

### DB-MIG-2026-E22-P4B – E22 Paket P4b: Rollen-Meldungen je Änderung (DEV, 16.12.2026)

- **Status: In DEV ausgeführt am 16.12.2026** (Europe/Berlin). Projekt `pzazqvvoruqnqhcorbwx`. PROD nicht betroffen.
- **Anlass:** DEV-Praxistest 16.12.2026: Rolle geben und später entziehen ohne Lesen dazwischen ergab nach R3 eine Sammelmeldung „hat deine Rollen … geändert“ (unklar).
- **Freigabe des Nutzers:** „Änderung an der Rollen Meldung bitte umsetzen“ und „Ja“ auf die Vorlage mit vollständigem SQL, Zweck und Zielumgebung DEV.
- **Quelle:** `supabase/migrations/20261216180000_e22_p4b_role_notifications_per_change_dev.sql` (md5 `3c8061f1b2e841601db4ce6e3085aba1`, 4194 Byte); unverändert übergeben. Lokal nicht getestet (Änderung je Funktion eine Zeile); Prüfung im DEV-Praxistest.
- **Ausführung:** Supabase-MCP `apply_migration`, Name `e22_p4b_role_notifications_per_change_dev`, Ergebnis `success`. **Ledger-Version `20261216203655`** (nachgelesen am 17.12.2026 über die Migrationsübersicht, freigegeben).
- **Betroffene Objekte:** `e22_private.on_team_role_change()`, `e22_private.on_club_role_change()` (`create or replace`). Gruppenschlüssel von Ereignis 9 um `txid_current()` ergänzt: eine Meldung je Vorgang. Trigger, Empfänger, params unverändert; bestehende Benachrichtigungen unverändert.
- **Begleitend gelesen (read-only, freigegeben):** Fremdschlüssel von `public.matchday_players`: `matchday_id → matchdays` und `player_id → players`, beide `on delete cascade`. Folge: Das Frontend löscht beim Spieltag-Löschen den Kader nicht mehr selbst (vorher entstand dadurch die Meldung „alle Spieler aus dem Kader entfernt“).
- **Rollback:** `supabase/rollback/20261216180000_e22_p4b_role_notifications_per_change_dev_rollback.sql` (md5 `f4d053bb4a92d9a90e1a49313d5a000b`), nicht ausgeführt; stellt beide Funktionen auf den Stand von P4 zurück. Rückbau-Reihenfolge: P5b → P5 → P4b → P4 → P3 → P2 → P1.
- **Wirkung für Nutzer:** Jede Rollenänderung erscheint als eigene Meldung („… hat dir die Rolle … gegeben/entzogen“).

### DB-MIG-2026-E06-TF1 – E06 Teambildung: Einteilungsart je Training/Spieltag (DEV, 19.12.2026)

- **Status: In DEV ausgeführt am 19.12.2026** (Europe/Berlin). Projekt `pzazqvvoruqnqhcorbwx`. PROD nicht betroffen.
- **Freigabe des Nutzers:** „Ja“ auf die Vorlage mit vollständigem SQL, Zweck, Zielumgebung DEV, Rückweg und lesender Nachkontrolle. Vorher lesende Schema-Abfrage (RLS, Hilfsfunktionen, Trigger, Rechte, Name frei) nach Freigabe „Ja“ ausgeführt.
- **Anlass:** E06 Anforderung „Gleich stark / Nach Stärke“ (`docs/E06_ANFORDERUNG_TEAMBILDUNG_NACH_STAERKE.md`, T-08, T-10).
- **Quelle:** `supabase/migrations/20261219120000_e06_team_formation_modes_dev.sql` (md5 `ef2211538d09b8fe7db6ecde92e342ad`, 6441 Byte, vor der Ausführung gepusht mit Commit `fe0fdb3`); unverändert übergeben. Vorher lokal getestet (PostgreSQL 16, `tools/e06-local-sql/`, 12/12 OK, Rückweg geprüft).
- **Ausführung:** Supabase-MCP `apply_migration`, Name `e06_team_formation_modes_dev`, Ergebnis `success`. **Ledger-Version `20261219124200`** (weicht vom Dateinamen ab).
- **Betroffene Objekte (alle neu):** Tabelle `public.team_formation_modes` (`training_id` → `trainings` bzw. `matchday_id` → `matchdays`, jeweils `on delete cascade`, genau eines gesetzt, je eindeutig; `mode` ∈ `balanced`/`by_strength`; `updated_at`), RLS an, 8 Policies nach dem Muster von `training_players`/`matchday_players` (Teammitglied lesen/schreiben, Kontext-Admin lesen, Superadmin im Kontext schreiben). Rechte: `authenticated` SELECT/INSERT/UPDATE/DELETE, `anon` keine. Keine Trigger. Bestehende Tabellen, Daten, Funktionen, Trigger, Backup und Wiederherstellung unverändert.
- **Nachkontrolle (read-only):** Tabelle vorhanden, RLS an, 8 Policies, 0 Zeilen, `anon` ohne Rechte; Ledger-Eintrag vorhanden. Alle Werte wie erwartet.
- **Rollback:** `supabase/rollback/20261219120000_e06_team_formation_modes_dev_rollback.sql` (md5 `937cf4a9aa12252342da5f7ccf850fdb`), nicht ausgeführt; entfernt nur die neue Tabelle. Vorher Frontend auf den Stand ohne E06-Teambildung zurücksetzen.
- **Wirkung für Nutzer:** zunächst keine; sichtbar erst mit der Frontend-Umsetzung in DEV.

### DB-MIG-2026-E06-TF1-PROD – E06 Teambildung: Einteilungsart je Training/Spieltag (PROD, 19.12.2026)

- **Status: In PROD ausgeführt am 19.12.2026** (Europe/Berlin). Projekt `qdugtpzgefpswnnqbusd`.
- **Freigabe des Nutzers:** „Backup ist erstellt, R3 ausführen“ (Plan `docs/prod-release/E06_TEAMBILDUNG_PROD_RELEASE_PLAN_2026-12-19.md`, Schritt R3). Vorher R1 bestanden (DB-READ-2026-12-19-03), R2 Sicherung durch den Product Owner erstellt.
- **Quelle:** `supabase/migrations/20261219200000_e06_team_formation_modes_prod.sql` (md5 `f548a4f5de5eab90bdcf6f2feb93db07`, gepusht mit Commit `a926d6d`); unverändert übergeben. Rumpf ab `begin;` byte-gleich mit der DEV-Datei (md5 Rumpf `ce3d37de744314922a8b6ff7b63e8f26`).
- **Ausführung:** Supabase-MCP `apply_migration`, Name `e06_team_formation_modes_prod`, Ergebnis `success`. **Ledger-Version `20261219150025`.**
- **Betroffene Objekte (alle neu):** wie DB-MIG-2026-E06-TF1 (DEV): Tabelle `public.team_formation_modes`, RLS an, 8 Policies, Rechte nur für `authenticated`. Bestehende Tabellen, Daten, Funktionen und Trigger unverändert.
- **Nachkontrolle (read-only):** Tabelle vorhanden, RLS an, 8 Policies, 0 Zeilen, `anon` ohne Rechte, Ledger-Eintrag `20261219150025`. Alle Werte wie in DEV.
- **Rollback:** `supabase/rollback/20261219200000_e06_team_formation_modes_prod_rollback.sql` (md5 `dbe1b0392aac545fd42ccda20297a25f`), nicht ausgeführt; vorher App mit „Rollback PROD“ auf `e0db215` zurücksetzen.
- **Wirkung für Nutzer:** keine, bis die App in PROD veröffentlicht ist (R4).

### DB-MIG-2026-LVL5 – Neue Level-Stufe „Herausragend“ (5 Sterne) (DEV, 19.12.2026)

- **Status: In DEV ausgeführt am 19.12.2026** (Europe/Berlin). Projekt `pzazqvvoruqnqhcorbwx`. PROD nicht betroffen.
- **Freigabe des Nutzers:** „Ja“ auf die Vorlage mit SQL, Zielumgebung DEV, Reihenfolge (Datei pushen → DEV ausführen → lesend prüfen → App pushen).
- **Anlass:** Wunsch des Product Owners nach einer fünften Stufe (5 Sterne). Zuerst „Weltklasse“ vorgeschlagen, auf Wunsch des Product Owners in „Herausragend“ geändert (klingt weniger endgültig).
- **Benennung:** Der Wert in der Datenbank ist genau das Wort in der App (`LEVELS` in `index.html`), damit es keine Missverständnisse gibt. Eine weitere Stufe später an beiden Stellen mit demselben Wort ergänzen; die Sterne-Anzeige richtet sich nach der Anzahl der Stufen.
- **Quelle:** `supabase/migrations/20261219210000_players_level_herausragend_dev.sql` (md5 `9c9fd09b670e5a4f17ebaca1d5752e1c`). Erweitert nur die Prüfregel `players_level_check` um `'Herausragend'`; bricht ab, wenn die Regel fehlt.
- **Lokal getestet** (PostgreSQL 16, Wegwerf-Datenbank): vorher wird „Herausragend“ abgelehnt, nach der Migration erlaubt, andere Werte weiter abgelehnt, bestehende Zeilen unverändert.
- **Ausführung:** Supabase-MCP `apply_migration`, Name `players_level_herausragend_dev`, Datei vorher gepusht mit Commit `827ef60`, unverändert übergeben (md5 `9c9fd09b670e5a4f17ebaca1d5752e1c`). Ergebnis `success`. **Ledger-Version `20261219195216`** (weicht vom Dateinamen ab).
- **Nachkontrolle (read-only):** Regel `players_level_check` = NULL oder Einsteiger/Fortgeschritten/Stark/Profi/Herausragend, geprüft (`convalidated = true`). Level-Verteilung unverändert: Einsteiger 8, Fortgeschritten 11, Stark 6, Profi 11, ohne Level 16, Herausragend 0. Ledger-Eintrag vorhanden.
- **Rollback:** `supabase/rollback/20261219210000_players_level_herausragend_dev_rollback.sql` (md5 `0c2713b4d3275bb3bf5b883490aea0c1`), nicht ausgeführt. Bricht ab, solange Spieler „Herausragend“ haben (ändert keine Daten); lokal geprüft. Vorher Frontend auf den Stand ohne „Herausragend“ zurücksetzen.
- **Frontend:** `index.html` (5. Stufe, Sterne-Anzeige auf 5, Gewicht 5 in Teambildung/Sortierung). Nach der Ausführung in DEV gepusht. Speichern scheiterte noch an `save_player_with_positions`, siehe DB-MIG-2026-LVL5B.
- **Wirkung für Nutzer:** keine, bis das Frontend veröffentlicht ist.

### DB-MIG-2026-LVL5B – Spieler speichern mit Level „Herausragend“ (DEV, 19.12.2026)

- **Status: In DEV ausgeführt am 19.12.2026** (Europe/Berlin). Projekt `pzazqvvoruqnqhcorbwx`. PROD nicht betroffen.
- **Freigabe des Nutzers:** „Ja“ auf die Vorlage (Commit pushen → Funktion in DEV ersetzen → lesend prüfen).
- **Anlass:** Test des Product Owners in DEV nach DB-MIG-2026-LVL5: Speichern mit „Herausragend“ ergab „Ungültiges Level“. Ursache: `public.save_player_with_positions` prüft das Level mit einer eigenen Liste (vier Stufen). Diese Funktion lag nicht im Repository und wurde bei LVL5 übersehen.
- **Lesende Prüfung vorher (Freigabe „Ja“):** Funktionstext aus DEV gelesen; Suche in `public`/`private` nach weiteren Funktionen mit `'Profi'` ergab keine weitere Stelle.
- **Quelle:** `supabase/migrations/20261219220000_save_player_level_herausragend_dev.sql` (md5 `5028bcd3b6abb07cac370587fc05cc26`). Nur die Level-Liste wird um `'Herausragend'` ergänzt; restlicher Text unverändert. Rechte bleiben (CREATE OR REPLACE).
- **Benennung:** Erlaubte Level stehen an drei Stellen und müssen gleich lauten: Prüfregel `players_level_check`, diese Funktion, App (`LEVELS` in `index.html`).
- **Lokal getestet** (PostgreSQL 16, Ersatzfunktionen für Anmeldung/Berechtigung): alter Stand lehnt „Herausragend“ ab; neuer Stand speichert „Herausragend“, „Profi“ und ohne Level, lehnt „Weltklasse“ ab; Rückweg lehnt „Herausragend“ wieder ab.
- **Ausführung:** Supabase-MCP `apply_migration`, Name `save_player_level_herausragend_dev`, Datei vorher gepusht mit Commit `74cc551`, unverändert übergeben. Ergebnis `success`. **Ledger-Version `20261219195954`.**
- **Nachkontrolle (read-only):** eine Fassung der Funktion, neue Level-Liste mit „Herausragend“ vorhanden, weiterhin SECURITY DEFINER, `authenticated` darf ausführen, `anon` nicht. Ledger-Eintrag vorhanden.
- **Rollback:** `supabase/rollback/20261219220000_save_player_level_herausragend_dev_rollback.sql` (md5 `fb0adedc10c08bebb67a5ebae17ef892`), nicht ausgeführt; stellt die gelesene Fassung wieder her, ändert keine Daten.

### DB-MIG-2026-LVL5-PROD – Neue Level-Stufe „Herausragend“ (PROD, 19.12.2026)

- **Status: In PROD ausgeführt am 19.12.2026** (Europe/Berlin). Projekt `qdugtpzgefpswnnqbusd`.
- **Freigabe des Nutzers:** „Backup ist erstellt, R3 ausführen“ (Plan `docs/prod-release/LEVEL_HERAUSRAGEND_PROD_RELEASE_PLAN_2026-12-19.md`, R3). Vorher R1 (lesend) mit Haltepunkt zur Funktion, geklärt; R2 Sicherung durch den Product Owner.
- **Quelle:** `supabase/migrations/20261219230000_players_level_herausragend_prod.sql` (md5 `9db798d40c9245fb095412b5285bc9a8`, Rumpf byte-gleich mit DEV), unverändert übergeben.
- **Ausführung:** Supabase-MCP `apply_migration`, Name `players_level_herausragend_prod`, Ergebnis `success`. **Ledger-Version `20261219201158`.**
- **Nachkontrolle (read-only):** Regel mit 5 Stufen, geprüft (`convalidated = true`), 0 Spieler „Herausragend“.
- **Rollback:** `supabase/rollback/20261219230000_players_level_herausragend_prod_rollback.sql` (md5 `a858e0e28f64a9976165d0d93bba6b52`), nicht ausgeführt.

### DB-MIG-2026-LVL5B-PROD – Spieler speichern mit Level „Herausragend“ (PROD, 19.12.2026)

- **Status: In PROD ausgeführt am 19.12.2026** (Europe/Berlin). Projekt `qdugtpzgefpswnnqbusd`. Freigabe wie oben.
- **Besonderheit:** Die PROD-Funktion weicht von DEV ab (strengere Prüfung des Mannschaftskontexts für Superadmins). Die Migration nimmt den PROD-Text aus der Datenbank und ersetzt nur die Level-Liste, mit md5-Prüfung vorher (`83284476248d5678df152d2d690ec713`) und nachher (`477e7773ce95a7428b728ea3fb0d3614`). Details im Release-Plan §4a.
- **Quelle:** `supabase/migrations/20261219230100_save_player_level_herausragend_prod.sql` (md5 `249c35b6354a4eeb395f0f36bf6feb50`), unverändert übergeben.
- **Ausführung:** Supabase-MCP `apply_migration`, Name `save_player_level_herausragend_prod`, Ergebnis `success`. **Ledger-Version `20261219201235`.**
- **Nachkontrolle (read-only):** eine Fassung, `fn_md5` = `477e7773ce95a7428b728ea3fb0d3614` wie erwartet, Kontextprüfung für Superadmins weiterhin vorhanden, SECURITY DEFINER, `authenticated` darf ausführen, `anon` nicht.
- **Rollback:** `supabase/rollback/20261219230100_save_player_level_herausragend_prod_rollback.sql` (md5 `8e1ec55b5738304d0870c3b26f30428f`), nicht ausgeführt; gleiches Verfahren rückwärts.
- **Wirkung für Nutzer:** keine, bis die App in PROD veröffentlicht ist (R4).

### DB-MIG-2026-LVL5C – save_player_with_positions in DEV an PROD angleichen (DEV, ausgeführt 19.12.2026)

- **Status: In DEV ausgeführt am 19.12.2026.** Freigabe des Product Owners: „Ja“. Ledger-Version `20261219205657` (`save_player_align_prod_dev`). PROD nicht betroffen.
- **Anlass:** Nebenbefund aus R1 des PROD-Release „Herausragend“: In PROD prüft die Funktion für Superadmins den gewählten Mannschaftskontext (`has_selected_team_context`) und meldet „Mannschaft fehlt“; in DEV fehlt das. Auftrag des Product Owners: „DEV-Funktion an PROD angleichen“.
- **Quelle:** `supabase/migrations/20261219233000_save_player_align_prod_dev.sql` (md5 `413c2fa9ebb30904650b975d6644266e`). Setzt die DEV-Funktion exakt auf den PROD-Text (md5 `477e7773ce95a7428b728ea3fb0d3614`, wie in PROD nach DB-MIG-2026-LVL5B-PROD). Abbruch, wenn DEV vorher nicht `b32fc600a6b637e9350382223162a523` ist oder das Ergebnis abweicht. Rechte bleiben.
- **Wirkung:** Superadmins können in DEV Spieler nur noch im ausgewählten Mannschaftskontext anlegen/bearbeiten (wie PROD). Teammitglieder unverändert.
- **Lokal getestet** (PostgreSQL 16, Ausgangsstand = DEV-Datei LVL5B, md5 `b32fc600…` wie DEV): Ergebnis `477e7773…`; Superadmin ohne Kontext wird abgelehnt, mit Kontext gespeichert, Teammitglied gespeichert, Rechte unverändert; zweiter Lauf bricht ab; Rückweg ergibt `b32fc600…`, zweiter Lauf bricht ab.
- **Rollback:** `supabase/rollback/20261219233000_save_player_align_prod_dev_rollback.sql` (md5 `918808c3a452da03baceb6df4cb9a618`), nicht ausgeführt; stellt den Stand von DB-MIG-2026-LVL5B wieder her, ändert keine Daten.
- **Nachprüfung DEV (nur lesend):** 1 Fassung der Funktion; md5 `477e7773ce95a7428b728ea3fb0d3614` (= PROD); Kontextprüfung `has_selected_team_context` vorhanden; SECURITY DEFINER; `authenticated` darf ausführen, `anon` nicht; Ledger-Eintrag vorhanden. ✅
- **Test in DEV durch den Product Owner (19.12.2026):** „In DEV getestet, klappt“. ✅

### DB-MIG-2026-E21-L1 – E21 Löschfristen Paket L1: Zeitstempel (DEV, ausgeführt 19.12.2026)

- **Status:** In DEV ausgeführt am 19.12.2026. Projekt `pzazqvvoruqnqhcorbwx`. PROD nicht ausgeführt.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob L1 in Supabase DEV eingespielt und danach lesend nachkontrolliert werden darf.
- **Quelle:** `supabase/migrations/20261219235000_e21_l1_retention_timestamps_dev.sql` (md5 `c8f5bc1baeb1c99b6821a0be0d5817bf`, = `docs/e21-loeschfristen/l1/migration_draft.sql`), vor der Ausführung gepusht (Commit `af62c53`), unverändert übergeben.
- **Ausführung:** Supabase-MCP `apply_migration`, Name `e21_l1_retention_timestamps_dev`, Ergebnis `success`. **Ledger-Version `20261219214221`**.
- **Wirkung:** Neues Schema `e21_private` mit `player_retention` (inaktiv seit, Notiz geändert) und `account_access_end` (ohne Berechtigung seit), 3 Funktionen, 6 Trigger (`players` sowie `club_members`, `club_member_roles`, `team_members`, `team_member_roles`, `global_user_roles`). Keine App-Tabelle geändert, nichts gelöscht.
- **Nachkontrolle (nur lesend, freigegeben):** Schema 1, Tabellen 2, Trigger 6 (alle aktiv); „inaktiv seit“ gesetzt 2 (von 4 inaktiven Spielern; die übrigen 2 sind durch Mannschaftswechsel inaktiv und erhalten bewusst kein Datum, D07 Zusatzregel 9); „Notiz geändert“ gesetzt 8 (= 8 Spieler mit Notiz laut L0); Konten ohne Berechtigung 0 (= L0); kein Schemazugriff für `authenticated`/`anon`.
- **Tests vorab:** isoliert lokal PostgreSQL 16 und CI PostgreSQL 17.6 (Lauf 50542324913), 44 Prüfschritte grün.
- **Rollback:** `supabase/rollback/20261219235000_e21_l1_retention_timestamps_dev_rollback.sql` (md5 `d2ac3d53335480de958530d6842080ae`), nicht ausgeführt.

### DB-MIG-2026-E21-L1-PROD – E21 Löschfristen Paket L1: Zeitstempel (PROD, 19.12.2026)

- **Status:** In PROD ausgeführt am 19.12.2026. Projekt `qdugtpzgefpswnnqbusd`. Release-Schritte R3 und R4 aus `docs/prod-release/E21_L1_PROD_RELEASE_PLAN_2026-12-19.md`.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob L1 in PROD eingespielt und danach lesend nachkontrolliert werden darf (R3 + R4). Vorher R1 bestanden (DB-READ-2026-12-19-07) und Sicherung durch den Product Owner erstellt (R2).
- **Quelle:** `supabase/migrations/20261219235500_e21_l1_retention_timestamps_prod.sql` (md5 `4fa553754a16748ac39e96a3f8651b18`; Rumpf ab Zeile 3 = DEV-Datei `c8f5bc1baeb1c99b6821a0be0d5817bf`), vor der Ausführung gepusht (Commit `c8fafdf`), unverändert übergeben.
- **Ausführung:** Supabase-MCP `apply_migration`, Name `e21_l1_retention_timestamps_prod`, Ergebnis `success`. **Ledger-Version `20261219215932`**.
- **Nachkontrolle R4 (nur lesend):** Schema 1, Tabellen 2, Trigger 6 (alle aktiv); „inaktiv seit“ 11 (= R1, = alle 11 inaktiven Spieler); „Notiz geändert“ 1 (= R1); Konten ohne Berechtigung 1 (= R1); kein Schemazugriff für `authenticated`/`anon`. **R4 bestanden.**
- **Rollback:** `supabase/rollback/20261219235500_e21_l1_retention_timestamps_prod_rollback.sql` (md5 `b64e28478bea02977ed9eba80ee5831a`), nicht ausgeführt.

### DB-MIG-2026-E21-L2 – E21 Löschfristen Paket L2: Trockenlauf, Protokoll, Sperren, gelöschte Kennungen (DEV, 20.12.2026)

- **Status:** In DEV ausgeführt am 20.12.2026. Projekt `pzazqvvoruqnqhcorbwx`. PROD nicht ausgeführt.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob L2 in Supabase DEV eingespielt, danach lesend nachkontrolliert und ein erster Trockenlauf in DEV ausgeführt werden darf.
- **Quelle:** `supabase/migrations/20261220001000_e21_l2_dry_run_dev.sql` (md5 `e247f09eea95f86137ed7874027f22ee`, = `docs/e21-loeschfristen/l2/migration_draft.sql`), vor der Ausführung gepusht (Commit `662f59a`), unverändert übergeben.
- **Ausführung:** Supabase-MCP `apply_migration`, Name `e21_l2_dry_run_dev`, Ergebnis `success`. **Ledger-Version `20261220042137`**.
- **Wirkung:** In `e21_private` neu: `retention_runs` (Protokoll, nur Anzahlen), `legal_holds` (Sperren für Spieler, Konto oder Mannschaft), `deleted_records` (gelöschte Kennungen, T05; leer); Funktionen `is_held`, `is_deleted`, `player_held`, `full_years_due`, `retention_dry_run`. Kein Ausführungsrecht für `anon`/`authenticated`. Keine App-Tabelle geändert, nichts gelöscht, kein Zeitplan.
- **Nachkontrolle (nur lesend):** Tabellen 3, Funktionen 5, `authenticated` darf `retention_dry_run()` nicht ausführen (`false`). ✅
- **Erster Trockenlauf** (`select e21_private.retention_dry_run();`, schreibt nur eine Protokollzeile): alle fälligen Anzahlen 0; `unklar_spieltage_ohne_saison` 4 (= L0); Sperren 0; gelöschte Kennungen 0. ✅
- **Tests vorab:** isoliert lokal PostgreSQL 16 und CI PostgreSQL 17.6 (Lauf 50546163992) grün.
- **Rollback:** `supabase/rollback/20261220001000_e21_l2_dry_run_dev_rollback.sql` (md5 `158a131ae9f676fe71ba94d1090240ab`), nicht ausgeführt; entfernt nur L2 und verweigert sich, wenn `deleted_records` nicht leer ist.

### DB-MIG-2026-E21-L2-PROD – E21 Löschfristen Paket L2: Trockenlauf, Protokoll, Sperren, gelöschte Kennungen (PROD, 20.12.2026)

- **Status:** In PROD ausgeführt am 20.12.2026. Projekt `qdugtpzgefpswnnqbusd`. Release-Schritte R3 und R4 aus `docs/prod-release/E21_L2_PROD_RELEASE_PLAN_2026-12-20.md`.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob L2 in Supabase PROD eingespielt (R3) und direkt danach lesend nachkontrolliert (R4) werden darf. Vorher R1 bestanden (DB-READ-2026-12-20-01) und Sicherung durch den Product Owner erstellt (R2).
- **Quelle:** `supabase/migrations/20261220001500_e21_l2_dry_run_prod.sql` (md5 `ee4890c865bf2dd510231fbce9a0683d`; Rumpf ab Zeile 3 = DEV-Datei `e247f09eea95f86137ed7874027f22ee`), vor der Ausführung gepusht (Commit `682a481`), unverändert übergeben.
- **Ausführung:** Supabase-MCP `apply_migration`, Name `e21_l2_dry_run_prod`, Ergebnis `success`. **Ledger-Version `20261220053918`**.
- **Nachkontrolle R4 (nur lesend):** Tabellen 3, Funktionen 5, `authenticated` darf `retention_dry_run()` nicht ausführen (`false`); Ledger-Eintrag vorhanden. **R4 bestanden.**
- **R5 – erster Trockenlauf (20.12.2026):** Freigabe „Ja“ auf die Frage, ob der erste Trockenlauf in Supabase PROD ausgeführt werden darf. `select e21_private.retention_dry_run();` – schreibt nur eine Protokollzeile. Ergebnis: `unklar_trainings_ohne_saison` 5, `unklar_spieltage_ohne_saison` 1 (beide = R1), alle fälligen Anzahlen 0, Sperren 0, gelöschte Kennungen 0. **R5 bestanden.**
- **Rollback:** `supabase/rollback/20261220001500_e21_l2_dry_run_prod_rollback.sql` (md5 `9d3cb8297b32e458db4ac19f7c39d50f`), nicht ausgeführt.

### DB-MIG-2026-E21-L3 – E21 Löschfristen Paket L3: Wiederherstellung bringt Gelöschtes nicht zurück (DEV, 20.12.2026)

- **Status:** Datenbankteil in DEV ausgeführt am 20.12.2026. Projekt `pzazqvvoruqnqhcorbwx`. Edge Function `ap-br02-restore-preview` in DEV Version 25 (SUPA-2026-027). PROD nicht ausgeführt.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob L3 in Supabase DEV eingespielt (Schritt 1) und direkt danach lesend nachkontrolliert werden darf.
- **Quelle:** `supabase/migrations/20261220013000_e21_l3_restore_skip_deleted_dev.sql` (md5 `f5985656cee1a73bed367e26ef50ea4c`, = `docs/e21-loeschfristen/l3/migration_draft.sql`), vor der Ausführung gepusht (Commit `157d7f8`), unverändert übergeben.
- **Ausführung:** Supabase-MCP `apply_migration`, Name `e21_l3_restore_skip_deleted_dev`, Ergebnis `success`. **Ledger-Version `20261220122447`**.
- **Wirkung:** `public.e21_restore_deleted_ids(uuid[])` (nur `service_role`), `e21_private.guard_not_deleted()` mit Trigger `e21_guard_not_deleted` (BEFORE INSERT) auf 18 Tabellen, Index `e21_private.deleted_records_record_id`. Vorprüfung (18 Tabellen mit uuid-Kennung) bestanden. Ausführungsfunktion der Wiederherstellung unverändert. Nichts gelöscht, keine App-Daten geändert.
- **Nachkontrolle (nur lesend):** 18 aktive Trigger; `service_role` darf die Abfrage ausführen (`true`), `authenticated` nicht (`false`); gelöschte Kennungen 0. ✅
- **Tests vorab:** lokal PostgreSQL 16 und Deno; CI PostgreSQL 17.6 (Lauf 50624277009) und Deno (Lauf 50624276912) grün.
- **Rollback:** `supabase/rollback/20261220013000_e21_l3_restore_skip_deleted_dev_rollback.sql` (md5 `fa3e62e4bfdeb12c63ae237ae84c7663`), nicht ausgeführt. Vorher Edge Function zurücksetzen.

### DB-MIG-2026-E04-1A – E04 Paket 1a: Vereinssaison als Grundlage (DEV, 20.12.2026)

- **Status:** In DEV ausgeführt am 20.12.2026, Projekt `pzazqvvoruqnqhcorbwx`. PROD nicht ausgeführt.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob Paket 1a in Supabase DEV ausgeführt und danach lesend nachkontrolliert werden darf.
- **Quelle:** `docs/e04-paket-1a/migration_draft.sql` (md5 `f5872494535abe00b491241e79b444f8`), unverändert übergeben. Erst nach der Ausführung als `supabase/migrations/20261220184306_e04_paket_1a_club_seasons_dev.sql` abgelegt (identisch, gleiche md5).
- **Ausführung:** Supabase-MCP `apply_migration`, Name `e04_paket_1a_club_seasons_dev`, Ergebnis `success`. **Ledger-Version `20261220184306`**.
- **Wirkung:** neu `public.club_seasons` (RLS; nur Lesen für `authenticated`, alles für `service_role`), `public.e04_season_tx`, Spalte `seasons.club_season_id`, Trigger `e04_club_seasons_guard`, `e04_seasons_guard`, `e04_club_seasons_propagate_dates`, Funktionen `e04_internal_in_progress`, `e04_can_read_club_seasons`, `e04_season_for_date`, `e04_current_season`. Pre- und Postflight bestanden. Keine Vereinssaison angelegt, keine bestehende Zeile verändert.
- **Nachkontrolle (nur lesend):** Vereinssaisons 0; verknüpfte Saisons 0; Saisons gesamt 5 (unverändert); E04-Trigger 3; E04-Funktionen 7; RLS aktiv `true`; `authenticated` lesen `true`, anlegen `false`; `anon` lesen `false`; `anon` darf `e04_season_for_date` nicht ausführen (`false`). ✅
- **Tests vorab:** lokal PostgreSQL 16 (69 Einzelprüfungen); CI PostgreSQL 17.6 grün (Lauf 50661023726; nach Angleichung der Fixture an DEV Lauf 50661542083).
- **Rollback:** `supabase/rollback/20261220184306_e04_paket_1a_club_seasons_dev_rollback.sql` (md5 `8bed6b0dc1f33b0447e6ae9f544623de`, = `docs/e04-paket-1a/rollback_draft.sql`), nicht ausgeführt. Bricht ab, sobald Vereinssaisons oder Verknüpfungen existieren.

### DB-MIG-2026-E04-1A-PROD – E04 Paket 1a: Vereinssaison als Grundlage (PROD, 20.12.2026)

- **Status:** In PROD ausgeführt am 20.12.2026. Projekt `qdugtpzgefpswnnqbusd`. Release-Schritte R3 und R4 aus `docs/prod-release/E04_PAKET_1A_PROD_RELEASE_PLAN_2026-12-20.md`; vorher R0 (DEV-Praxistest), R1 (DB-READ-2026-12-20-E04-04/-05) und R2 (Sicherung durch den Product Owner), danach R5 (Sichtprüfung) bestanden.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob Paket 1a in Supabase PROD eingespielt (R3) und direkt danach lesend nachkontrolliert (R4) werden darf.
- **Quelle:** `supabase/migrations/20261220190000_e04_paket_1a_club_seasons_prod.sql` (md5 `e4d10a0183c420404b0f699bc76bf34c`; Rumpf ab Zeile 3 `f5872494535abe00b491241e79b444f8` = DEV-Datei), vor der Ausführung gepusht (Commit `4dda101`), unverändert übergeben.
- **Ausführung:** Supabase-MCP `apply_migration`, Name `e04_paket_1a_club_seasons_prod`, Ergebnis `success`. **Ledger-Version `20261220195300`**.
- **Wirkung:** wie DEV (DB-MIG-2026-E04-1A): `public.club_seasons` (leer, RLS), `public.e04_season_tx`, Spalte `seasons.club_season_id` (leer), drei Trigger, vier Funktionen. Pre- und Postflight bestanden. Keine Vereinssaison angelegt, keine bestehende Zeile verändert. Die Lesefunktionen nutzen in PROD die dort strengere Fassung von `is_team_member(uuid)` (DB-READ-2026-12-20-E04-05).
- **Nachkontrolle (nur lesend):** Vereinssaisons 0; verknüpfte Saisons 0; Saisons gesamt 1 (wie R1); E04-Trigger 3; E04-Funktionen 7; RLS aktiv `true`; `authenticated` lesen `true`, anlegen `false`; `anon` lesen `false`; `anon` darf `e04_season_for_date` nicht ausführen (`false`). ✅
- **Rollback:** `supabase/rollback/20261220190000_e04_paket_1a_club_seasons_prod_rollback.sql` (md5 `4bdbeccb4514046631a44d274d00aec8`), nicht ausgeführt. Bricht ab, sobald Vereinssaisons oder Verknüpfungen existieren.

### DB-MIG-2026-E04-2A – E04 Paket 2a: Termine nach Datum (DEV, 21.12.2026)

- **Status:** In DEV ausgeführt am 21.12.2026, Projekt `pzazqvvoruqnqhcorbwx`. PROD nicht ausgeführt.
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob Paket 2a in Supabase DEV eingespielt und danach lesend nachkontrolliert werden darf.
- **Quelle:** `docs/e04-paket-2a/migration_draft.sql` (md5 `7ede44cce8c0855f1a60abcc9a587fb4`), unverändert übergeben. Erst nach der Ausführung als `supabase/migrations/20261221045658_e04_paket_2a_events_by_date_dev.sql` abgelegt (identisch, gleiche md5).
- **Ausführung:** Supabase-MCP `apply_migration`, Name `e04_paket_2a_events_by_date_dev`, Ergebnis `success`. **Ledger-Version `20261221045658`**.
- **Wirkung:** neu Kennzeichen-Tabelle `public.club_season_migration` (leer), Trigger `e04_trainings_season_guard`, `e04_matchdays_season_guard`, `e04_seasons_migrated_guard`, Funktionen `e04_ensure_team_season`, `e04_club_is_migrated`, `e04_club_calendar_data` (intern), `e04_team_season_calendar`, `e04_club_season_calendar`; `admin_create_team` und `admin_update_team_details` überspringen in überführten Vereinen den Saisonteil (sonst unverändert). Regeln greifen nur in überführten Vereinen; derzeit keiner. Pre- und Postflight bestanden, Prüfsummen von Saisons, Trainings und Spieltagen unverändert.
- **Nachkontrolle (nur lesend):** überführte Vereine 0; neue Trigger 3; E04-Funktionen 14; Saisons 5, Trainings 39, Spieltage 27 (unverändert); Kalender für `authenticated` ausführbar `true`, für `anon` `false`; interne Funktion für `authenticated` `false`; Kennzeichen setzen für `authenticated` `false`. ✅
- **Tests vorab:** lokal PostgreSQL 16 in beiden Varianten von `is_team_member` (60 Einzelprüfungen); CI PostgreSQL 17.6 grün (Lauf 50727256686).
- **Rollback:** `supabase/rollback/20261221045658_e04_paket_2a_events_by_date_dev_rollback.sql` (md5 `41255b5a4fb6a64c178ae2c20b834fb9`, = `docs/e04-paket-2a/rollback_draft.sql`), nicht ausgeführt. Bricht ab, sobald ein Verein überführt ist; stellt die beiden Mannschaftsformular-Funktionen wörtlich im DEV-Text wieder her.

### DB-DATA-2026-E04-7A-DEV – E04 Paket 7a: DEV-Praxistest Wiederherstellung mit Testverein IR (22.12.2026)

- **Status:** In DEV ausgeführt am 22.12.2026, Projekt `pzazqvvoruqnqhcorbwx`. PROD nicht betroffen. Keine Schemaänderung, kein Ledger-Eintrag (Datenänderung über `execute_sql`). Zustand danach wie vorher, bis auf `club_seasons.updated_at` der Saison „2026/2027“ von IR.
- **Teil A (ohne SQL, Product Owner in der App):** Backup von IR erstellt, ein Training der laufenden Saison gelöscht, Wiederherstellung mit Vorschau und Ausführung. Ergebnis wie erwartet: Training ergänzt und automatisch der richtigen Saison zugeordnet, Hinweis „Saisons bleiben, wie sie sind“, keine Saison angelegt. ✅
- **Teil B – Freigaben des Nutzers:** „Ja“ zu Schritt 1 (Saison 2026/2027 bei IR kurz abschließen); „Vorschau wie erwartet, Saison wieder öffnen“ zu Schritt 2.
- **SQL Schritt 1:**
  ```sql
  begin;
  do $$
  declare v_club uuid := '48ae58e8-699f-4e2f-bf45-70dda23cbf95'; v_n int;
  begin
    if not exists (select 1 from public.club_season_migration where club_id = v_club) then
      raise exception 'IR ist nicht überführt, Abbruch';
    end if;
    update public.club_seasons set closed_at = now()
     where club_id = v_club and name = '2026/2027' and closed_at is null;
    get diagnostics v_n = row_count;
    if v_n <> 1 then raise exception 'Erwartet 1 Saison, gefunden %', v_n; end if;
  end $$;
  commit;
  ```
- **Vorschau dazwischen (nur Vorschau, nicht ausgeführt):** wie erwartet – Hinweis „… Termine werden nicht übernommen“, keine Ergänzungen bei Trainings und Spieltagen, Hinweis „Saisons bleiben, wie sie sind“. ✅
- **SQL Schritt 2:**
  ```sql
  begin;
  do $$
  declare v_club uuid := '48ae58e8-699f-4e2f-bf45-70dda23cbf95'; v_n int;
  begin
    update public.club_seasons set closed_at = null, closed_by = null
     where club_id = v_club and name = '2026/2027' and closed_at is not null;
    get diagnostics v_n = row_count;
    if v_n <> 1 then raise exception 'Erwartet 1 Saison, gefunden %', v_n; end if;
  end $$;
  commit;
  ```
- **Wirkung:** keine bleibende; Saison „2026/2027“ von IR wieder offen.
- **Bezug:** SUPA-2026-034 (Edge Function Version 28; ursprünglich als SUPA-2026-032 eingetragen), Technikkonzept Paket 3, Abschnitt 2.

### DB-DATA-2026-E04-2B-DEV – E04 Paket 2b: DEV-Praxistest mit Testverein IR (21.12.2026)

- **Status:** In DEV ausgeführt am 21.12.2026, Projekt `pzazqvvoruqnqhcorbwx`. PROD nicht betroffen. Keine Schemaänderung, kein Ledger-Eintrag (Datenänderung über `execute_sql`).
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob das SQL (Vereinssaisons für IR, IR als überführt markieren) in DEV ausgeführt und danach lesend nachkontrolliert werden darf.
- **SQL:**
  ```sql
  begin;
  do $$
  declare v_club uuid := '48ae58e8-699f-4e2f-bf45-70dda23cbf95';
  begin
    if not exists (select 1 from public.clubs where id = v_club and short_name = 'IR') then
      raise exception 'Testverein IR nicht gefunden';
    end if;
    if exists (select 1 from public.club_seasons where club_id = v_club)
       or exists (select 1 from public.club_season_migration where club_id = v_club)
       or exists (select 1 from public.seasons s join public.teams t on t.id = s.team_id where t.club_id = v_club) then
      raise exception 'Ausgangslage hat sich geändert, Abbruch';
    end if;
    insert into public.club_seasons (club_id, name, start_date, end_date, closed_at)
    values (v_club, '2025/2026', '2025-07-01', '2026-06-30', now()),
           (v_club, '2026/2027', '2026-07-01', '2027-06-30', null);
    insert into public.club_season_migration (club_id) values (v_club);
  end $$;
  commit;
  ```
- **Wirkung:** Testverein „Internaçionale Rheine“ (IR) hat zwei Vereinssaisons und ist als überführt markiert (einziger überführter Verein in DEV). Andere Vereine unverändert. Ausgangslage vorher: DB-READ-2026-12-21-E04-08.
- **Nachkontrolle (nur lesend):** DB-READ-2026-12-21-E04-09 ✅
- **Praxistest in der DEV-App (Product Owner, 21.12.2026):** Checkliste vollständig „wie beschrieben“: Saison unter dem Datum; keine Saison bzw. abgeschlossene Saison sperrt mit Hinweis; Serie 04.05.–27.07.2027 legt 17 Termine an, 8 nicht; Verschieben in andere Saison gesperrt; Spieltag gleich; Mannschaftsformular zeigt die Saison nur an; anderer Verein unverändert. Zuordnung in der Datenbank: DB-READ-2026-12-21-E04-10 ✅
- **Rückweg:** `delete from public.club_season_migration where club_id = '48ae58e8-699f-4e2f-bf45-70dda23cbf95';` (nicht ausgeführt). Danach verhält sich IR wie heute; Vereinssaisons, Mannschaftssaison und Testtermine bleiben als DEV-Testdaten. Solange IR markiert ist, verweigert der Rückweg von Paket 2a (DB-MIG-2026-E04-2A) die Ausführung.

### DB-MIG-2026-E04-2A-PROD – E04 Paket 2a: Termine nach Datum (PROD, 21.12.2026)

- **Status:** In PROD ausgeführt am 21.12.2026, Projekt `qdugtpzgefpswnnqbusd`. Release-Schritte R3 und R4 aus `docs/prod-release/E04_PAKET_2_PROD_RELEASE_PLAN_2026-12-21.md`; vorher R0 (DEV fertig, DEV-Praxistest), R1 (DB-READ-2026-12-21-E04-11), R1b (PROD-Dateien, CI grün) und R2 (Sicherung durch den Product Owner).
- **Freigabe des Nutzers:** „Ja“ auf die Frage, ob Paket 2a in Supabase PROD eingespielt (R3) und direkt danach lesend nachkontrolliert (R4) werden darf.
- **Quelle:** `supabase/migrations/20261221150000_e04_paket_2a_events_by_date_prod.sql` (md5 `e9dd0551ac6178f8e9a4953dad78bad0`; Rumpf ab Zeile 3 `7ede44cce8c0855f1a60abcc9a587fb4` = DEV-Datei), vor der Ausführung gepusht (Commit `20c96e3`), unverändert übergeben.
- **Ausführung:** Supabase-MCP `apply_migration`, Name `e04_paket_2a_events_by_date_prod`, Ergebnis `success`. **Ledger-Version `20261221210045`**.
- **Wirkung:** wie DEV (DB-MIG-2026-E04-2A): Kennzeichen-Tabelle `public.club_season_migration` (leer), 3 Trigger, Kalender- und interne Funktionen; `admin_create_team` und `admin_update_team_details` lassen nur in überführten Vereinen den Saisonteil aus (neue md5 `e64c89f3d51da7b461c79f2473c2edae` / `2a1f1d78ac59fde14d34282f05798e7e`). Kein Verein überführt, daher keine Wirkung für Nutzer. Pre- und Postflight bestanden (Prüfsummen von Saisons, Trainings, Spieltagen unverändert).
- **Nachkontrolle (nur lesend, R4):** überführte Vereine 0; neue Trigger 3; E04-Funktionen 14; Saisons 1, Trainings 29, Spieltage 8, Vereinssaisons 0 (wie R1); Kalender für `authenticated` `true`, für `anon` `false`; interne Funktionen für `authenticated` `false`; Kennzeichen setzen für `authenticated` `false`. ✅
- **Tests vorab:** wie DEV; zusätzlich Prüfung der PROD-Dateien `docs/e04-paket-2a/test/run_prod_files.sh` (Ausgangslage PROD-Text) lokal grün und in der CI (PostgreSQL 17.6, Variante „prodfiles“, Lauf 50892131226) grün.
- **Rollback:** `supabase/rollback/20261221150000_e04_paket_2a_events_by_date_prod_rollback.sql` (md5 `a83cdf2e34d1a638d98fbf68dc802dd7`), nicht ausgeführt. Verweigert, sobald ein Verein überführt ist; stellt die beiden Funktionen wörtlich im PROD-Text wieder her (Postflight prüft `b213fdd0…` / `925cd80c…`).
