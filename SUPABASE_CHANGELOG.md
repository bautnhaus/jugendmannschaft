# Supabase-Laufzeit- und Konfigurationsänderungsprotokoll

**Stand:** 08.12.2026  
**Geltungsbereich:** Nicht-SQL-basierte Änderungen in Supabase DEV und Supabase PROD.  
**Führende Prozessdokumentation:** `docs/SUPABASE_CHANGE_CONTROL.md`

## 1. Zweck und Abgrenzung

Dieses Protokoll dokumentiert tatsächliche Änderungen, die nicht vollständig über versionierte SQL-Migrationen abgebildet werden, insbesondere:

- Bereitstellungen und Aktualisierungen von Supabase Edge Functions,
- Auth-Einstellungen, Redirect-URLs, E-Mail-/SMTP-Konfigurationen,
- Storage-Bucket-Konfigurationen und administrative Storage-Einstellungen,
- Projekt-, Laufzeit- und sonstige Supabase-Konfigurationen,
- Änderungen an Secrets oder Umgebungsvariablen (ausschließlich Metadaten, niemals Secret-Werte).

Schreibende SQL-Änderungen bleiben zusätzlich und verbindlich in `DB_MIGRATION_LOG.md` dokumentiert. Datenbankobjekte und Sicherheitszustände werden in `DB_CHANGELOG.md` beschrieben.

## 2. Verbindliche Regeln

- DEV und PROD erhalten getrennte Einträge.
- Ein vorbereiteter Quellcode ist kein Deployment-Nachweis.
- Eine erfolgreiche Deployment-Antwort ist noch kein Funktionsnachweis.
- Jede Änderung muss auf einen GitHub-Commit und die zugehörige Quelle zurückführbar sein.
- Fehlgeschlagene, abgebrochene oder teilweise Änderungen bleiben als solche dokumentiert.
- Secret-Werte, Passwörter, API-Keys und Tokens dürfen niemals eingetragen werden.
- Eine fachliche Freigabe ersetzt nicht die ausdrückliche Freigabe für Deployment oder Konfigurationsänderung.

## 3. Eintragsvorlage

### SUPA-YYYY-NNN – Kurzbeschreibung

- **Datum/Uhrzeit (mit Zeitzone):**
- **Umgebung:** DEV / PROD
- **Supabase-Projektkennung:**
- **Änderungstyp:** Edge Function / Auth / Redirect / E-Mail / Storage / Secret-Metadaten / Sonstiges
- **Anlass/Zweck:**
- **Betroffene Funktion/Einstellung:**
- **Vorheriger Zustand:**
- **Neuer Zustand:**
- **Freigabe:** konkrete Freigabe und Umfang
- **Ausführungsweg:**
- **Quellpfad und Commit-SHA:**
- **Deployment-/Änderungsergebnis:** erfolgreich / fehlgeschlagen / teilweise
- **Aktive Version bzw. Konfigurationsnachweis:**
- **Verifikation:** konkrete Prüfung und Ergebnis
- **Rollback/Wiederherstellung:**
- **Zugehörige DB-Migrationen:** IDs oder „nicht zutreffend“
- **PROD-Gegenstück:** ausgeführt / nicht ausgeführt / gesondert freizugeben
- **Offene Punkte/Nachweisgrenzen:**

---

## 4. Neue Einträge

### SUPA-2026-001 – Release 1.6: Einladungs-Edge-Functions aktualisiert

- **Datum/Uhrzeit (Europe/Berlin):** 04.11.2026, 16:15:22 (invite-member) und 16:15:24 (invite-trainer).
- **Umgebung:** ausschließlich DEV.
- **Supabase-Projektkennung:** pzazqvvoruqnqhcorbwx.
- **Änderungstyp:** Edge Function.
- **Anlass/Zweck:** Die zentrale Einladung erlaubt bestehende Superadmin-Konten als Zielpersonen, sofern Vereins- und Mannschaftsregeln eingehalten werden. Der historische Endpunkt invite-trainer wird auf einen 410-Gone-Ersatz umgestellt.
- **Betroffene Funktionen:** invite-member, invite-trainer.
- **Vorheriger Zustand:** Beide Funktionen ACTIVE, Version 3, JWT-Prüfung aktiviert. invite-member wies Superadmins als Zielpersonen ausdrücklich ab; invite-trainer enthielt noch den alten Einladungsablauf.
- **Neuer Zustand:** Beide Funktionen ACTIVE, Version 4, JWT-Prüfung weiterhin aktiviert.
- **Freigabe:** Ausdrückliche Nutzerfreigabe am 04.11.2026 ausschließlich für diese beiden Edge-Function-Deployments in DEV. Keine SQL-Änderung, keine PROD-Änderung, keine Änderung an GitHub main.
- **Ausführungsweg:** Supabase Edge-Function-Deployment.
- **Quellpfade und GitHub-Blob-SHAs in develop:**
  - supabase/functions/invite-member/index.ts – 23234ab65ae1c9ba85067cf8d72d1a290f5a486e
  - supabase/functions/invite-trainer/index.ts – 004499fe27bef85d9896fd1f1c35883dd12ee0bc
- **Deployment-/Änderungsergebnis:** Beide Deployments erfolgreich angenommen.
- **Aktive Version / Deployment-SHA:**
  - invite-member: Version 4, 84dd949d0952615cb59bd2e661d0c722de738bd94751d0989695e5d050f6e0ea
  - invite-trainer: Version 4, 0f2e6e69caa730a80220e4e1f959ade5f1f218d00eb6d0a26f325e7608a323a7
- **Verifikation:** Beide Funktionen unmittelbar nach Deployment über Supabase erneut ausgelesen. Beide Live-Quelltexte stimmen bytegenau mit den jeweiligen develop-Dateien überein. invite-member enthält keine Superadmin-Zielpersonen-Sperre mehr und leitet anhand der Supabase-Projektkennung auf die DEV-App weiter. invite-trainer antwortet für Nicht-OPTIONS-Anfragen mit HTTP 410 und verweist auf invite-member. Beide Funktionen melden ACTIVE, Version 4 und verify_jwt=true.
- **Grenze des Nachweises:** Deployment-Metadaten und Live-Quelltexte sind verifiziert. Ein authentifizierter HTTP-Aufruf des Legacy-Endpunkts und der Superadmin-Einladungs-End-to-End-Test in der Browser-App stehen noch aus.
- **Rollback/Wiederherstellung:** Bei Bedarf die zuvor ausgelesenen Version-3-Quellen als neue Deployments wiederherstellen. Das wäre eine neue, separat freizugebende Supabase-Laufzeitänderung.
- **Zugehörige DB-Migrationen:** Keine neue Migration. DB-DEV-009 (20261104143331) war zuvor separat in DEV ausgeführt worden.
- **PROD-Gegenstück:** Nicht ausgeführt und nicht freigegeben. PROD bleibt unverändert.

Künftige tatsächliche Deployments und Konfigurationsänderungen werden ab diesem Protokoll mit dem Eintragsmuster aus Abschnitt 3 dokumentiert. Historische Änderungen werden nicht ohne Beleg rückwirkend rekonstruiert.


### SUPA-2026-002 – PROD: Einladung auf kadassist.de bereitgestellt

- **Datum:** 06.11.2026
- **Umgebung:** ausschließlich Supabase PROD
- **Supabase-Projektkennung:** qdugtpzgefpswnnqbusd
- **Änderungstyp:** Edge Functions und Auth-URL-Konfiguration
- **Anlass/Zweck:** Domaingetrennte Einladung für die PROD-App unter https://kadassist.de; Stilllegung des historischen Einladungsendpunkts.
- **Freigabe:** Ausdrückliche Nutzerfreigabe für die jeweiligen PROD-Deployments und die Auth-URL-Anpassung.
- **Quellpfade und Commits in GitHub develop:**
  - `supabase/functions/invite-member-prod/index.ts` – PROD-Variante auf Basis der getesteten DEV-Version 5; Commit `0fd6bab357cbb31e8715d745b672f4091e5ca658`.
  - `supabase/functions/invite-trainer-prod/index.ts` – dokumentierter Legacy-Ersatz; Commit `acb3a5ca85aefa4e7ab9dd1b5d0778a27ce0c994`.
- **invite-member:** Version 1 ACTIVE, `verify_jwt=true`; CORS-Origin ausschließlich `https://kadassist.de`; Redirect für PROD-Projekt auf `https://kadassist.de/`. Deployment und Status wurden nach dem Deploy read-only zurückgelesen.
- **invite-trainer:** Version 3 ACTIVE, `verify_jwt=true`; OPTIONS-Preflight wird beantwortet, alle anderen Aufrufe liefern HTTP 410 Gone mit Verweis auf `invite-member`. Deployment und Status wurden nach dem Deploy read-only zurückgelesen.
- **Auth-URL-Konfiguration:** Der Nutzer hat Site URL `https://kadassist.de` und Redirect URL `https://kadassist.de/` im Supabase-Dashboard gesetzt und im Chat bestätigt. Kein unabhängiger API-Readback.
- **PROD-Web-Deploy:** Nutzer hat den GitHub-Actions-Workflow „Deploy PROD“ erfolgreich ausgeführt und bestätigt.
- **End-to-End-Verifikation:** Nutzer hat danach den vollständigen Standard-Einladungsablauf über die PROD-Oberfläche (Einladung, E-Mail, Link, Passwortvergabe, Anmeldung) erfolgreich getestet und bestätigt. Keine unabhängige Einsicht in das neu angelegte Konto.
- **Datenbankumfang:** Keine SQL-Migration, keine Tabellen-/Daten-/RLS-/RPC-/Trigger-Änderung und keine Änderung von Supabase-Secrets im Rahmen dieses Arbeitsschritts.
- **Offene optionale Randfälle:** Ablehnung einer zweiten Mannschaftszuordnung bei erneuter Einladung, CORS-Ablehnung einer nicht erlaubten Origin und erneute Einladung eines bereits bestätigten Benutzers. Der Standardablauf ist abgeschlossen; diese optionalen Tests dürfen nicht mit einem offenen Standardablauf verwechselt werden.
- **PROD-Gegenstück:** Dies ist der PROD-Nachweis; DEV ist separat in SUPA-2026-001 und AP05 dokumentiert.


### SUPA-2026-003 – AP-BR02: Edge Function `ap-br02-restore-apply` erstmals in DEV bereitgestellt

- **Datum/Uhrzeit (Europe/Berlin):** 07.12.2026, 17:42:25.
- **Umgebung:** ausschließlich DEV.
- **Supabase-Projektkennung:** pzazqvvoruqnqhcorbwx.
- **Änderungstyp:** Edge Function (Neuanlage).
- **Anlass/Zweck:** Serverseitiger Apply-Endpunkt für Restore V1 (RS06). Authentifiziert den Aufrufer, prüft die aktuelle Mannschafts- bzw. Vereinsberechtigung (`is_team_admin`, Fallback `can_manage_club_context`), beantwortet Wiederholungen über `ap_br02_get_restore_attempt_result_v1`, erstellt die Vorschau serverseitig neu, vergleicht `preview_id` und alle drei Fingerprints und ruft erst dann die atomare service_role-only RPC `ap_br02_apply_restore_preview_receipt_v1` auf.
- **Betroffene Funktion:** ap-br02-restore-apply.
- **Vorheriger Zustand:** Funktion existierte in DEV nicht.
- **Neuer Zustand:** Version 1, ACTIVE, `verify_jwt=true`, Funktions-ID `e61192ce-6090-4832-8b01-c9411106668e`.
- **Freigabe:** Ausdrückliche Nutzerfreigabe am 07.12.2026 („Ja, starte mit Schritt 1 und deploye danach nach DEV“) für die Edge-Function-Deployments von Preview und Apply in DEV. Keine SQL-Änderung, kein PROD, keine Restore-/Apply-Ausführung.
- **Ausführungsweg:** Supabase-Management-Deployment über die Supabase-MCP-Schnittstelle (`deploy_edge_function`), Entry point `index.ts`.
- **Quellpfad und Commit-SHA:** `supabase/functions/ap-br02-restore-apply/index.ts` auf `develop`, Stand Commit `a48d4b9` (Datei-SHA256 beginnt mit `c8ce4e49`).
- **Deployment-/Änderungsergebnis:** erfolgreich.
- **Aktive Version / Deployment-SHA:** Version 1, ezbr_sha256 `89e5d1aad6b12fcc86812865b650bff5c3c5f3c6192feece702720cc08642923`.
- **Verifikation:**
  - Vor dem Deploy lokal alle 16 Prüfschritte des CI-Workflows `ap-br02-preview-handler-check.yml` ausgeführt: 126 Tests, 0 Fehler, inklusive Apply-Typecheck und statischem SQL-Vertragstest.
  - Nach dem Deploy per `get_edge_function` zurückgelesen: ACTIVE, Version 1, `verify_jwt=true`; ausgelieferter Quelltext stimmt mit `develop` überein.
- **Rollback/Wiederherstellung:** Funktion in DEV löschen oder durch einen 410-Gone-Ersatz überschreiben; separat freizugeben. Ohne Client-Aufruf (in `index.html` existiert noch kein Apply-Button) wird die Funktion derzeit von der App nicht angesprochen.
- **Zugehörige DB-Migrationen:** `20261207065513_ap_br02_restore_apply_v1` (RS06, separat in DEV ausgeführt, siehe `DB_MIGRATION_LOG.md`).
- **PROD-Gegenstück:** Nicht ausgeführt, nicht freigegeben. In PROD fehlen zudem sämtliche AP-BR02-Migrationen.
- **Offene Punkte/Nachweisgrenzen:** Kein authentifizierter HTTP-Aufruf, kein Negativtest (fremde Mannschaft, fehlende Rolle, abgelaufenes Receipt, Replay) und kein echter Apply durchgeführt. Deployment ist kein Funktionsnachweis.


### SUPA-2026-004 – AP-BR02: Edge Function `ap-br02-restore-preview` auf Version 14 (Receipt V2)

- **Datum/Uhrzeit (Europe/Berlin):** 07.12.2026, 17:47:56.
- **Umgebung:** ausschließlich DEV.
- **Supabase-Projektkennung:** pzazqvvoruqnqhcorbwx.
- **Änderungstyp:** Edge Function (Aktualisierung).
- **Anlass/Zweck:** Der Preview-Handler stellt Receipts jetzt über `ap_br02_issue_restore_preview_receipt_v2` aus und bindet den vollständigen serverseitig abgeleiteten Restore-Plan an das Receipt. Der Row-Plan liefert für UPDATE- und KEEP-Zeilen den erwarteten Zielzustand (`expectedCurrent`), den die Apply-RPC unter Zeilensperre vergleicht. Voraussetzung dafür, dass `ap-br02-restore-apply` überhaupt ein gültiges Receipt vorfindet.
- **Betroffene Funktion:** ap-br02-restore-preview.
- **Vorheriger Zustand:** Version 13, ACTIVE, `verify_jwt=true` (Receipt V1; Stand RS05.58).
- **Neuer Zustand:** Version 14, ACTIVE, `verify_jwt=true`, Funktions-ID `8b92c4d8-a6d9-4823-bef5-a74a7648e848`.
- **Freigabe:** wie SUPA-2026-003.
- **Ausführungsweg:** Supabase-MCP `deploy_edge_function`, Entry point `index.ts`, acht Dateien.
- **Quellpfad und Commit-SHA:** `supabase/functions/ap-br02-restore-preview/` auf `develop`, Stand Commit `a48d4b9`. Dateien: `index.ts`, `restore-preview-auth.ts`, `restore-season-guard.js`, `restore-planner.js`, `restore-row-plan.js`, `restore-operation-contract.js`, `restore-preview-fingerprint.ts`, `restore-preview-contract.js`. Testdateien sind nicht Teil des Bundles.
- **Deployment-/Änderungsergebnis:** erfolgreich.
- **Aktive Version / Deployment-SHA:** Version 14, ezbr_sha256 `0ae9a7a9797ef09813401846952d43a52d1e9bf17dafe8a41d481b0dd4b79178`.
- **Verifikation:** Nach dem Deploy per `get_edge_function` zurückgelesen; für alle acht Dateien wurde der SHA-256 des Live-Quelltexts maschinell mit der jeweiligen `develop`-Datei verglichen: 8/8 identisch. Lokale Tests wie in SUPA-2026-003.
- **Rollback/Wiederherstellung:** Bundle-Stand von RS05.58 (Version 13) erneut deployen; separat freizugeben. Achtung: Mit dem V1-Receipt-Handler kann der Apply-Pfad kein gültiges Receipt finden.
- **Zugehörige DB-Migrationen:** `20261207065513_ap_br02_restore_apply_v1` (enthält `ap_br02_issue_restore_preview_receipt_v2`).
- **PROD-Gegenstück:** Nicht ausgeführt, nicht freigegeben.
- **Offene Punkte/Nachweisgrenzen:** Noch keine reale Browser-Vorschau gegen Version 14 durchgeführt. Die Browser-Anzeige des Receipts ist unverändert; ein Apply-Aufruf aus der App existiert noch nicht.


### SUPA-2026-006 – AP-BR02: Edge Function `ap-br02-restore-preview` auf Version 15 (Original-Zeitstempel, F-RS07-02)

- **Datum/Uhrzeit (Europe/Berlin):** 08.12.2026, 05:30:16.
- **Umgebung:** ausschließlich DEV.
- **Supabase-Projektkennung:** pzazqvvoruqnqhcorbwx.
- **Änderungstyp:** Edge Function (Aktualisierung).
- **Anlass/Zweck:** Befund F-RS07-02. Der Row-Plan übernimmt beim Einfügen jetzt `created_at`/`updated_at` aus dem Backup (bei `positions` nur `created_at`) und blockiert ungültige oder in der Zukunft liegende Zeitstempel mit `BACKUP_TIMESTAMP_INVALID`. Dadurch erkennt eine spätere Vorschau wiederhergestellte Zeilen als unverändert.
- **Betroffene Funktion:** ap-br02-restore-preview.
- **Vorheriger Zustand:** Version 14, ACTIVE, `verify_jwt=true` (SUPA-2026-004).
- **Neuer Zustand:** Version 15, ACTIVE, `verify_jwt=true`, Funktions-ID `8b92c4d8-a6d9-4823-bef5-a74a7648e848`.
- **Freigabe:** Nutzer am 08.12.2026: „Freigabe erteilt.“ (auf den Vorschlag: Probelauf, Migration, Postflight, Preview V15, Wiederholung Restore-Test).
- **Ausführungsweg:** Supabase-MCP `deploy_edge_function`, Entry point `index.ts`, acht Dateien wie SUPA-2026-004.
- **Quellpfad und Commit-SHA:** `supabase/functions/ap-br02-restore-preview/` auf `develop`, Stand Commit `9f3957d` (unverändert in `849a2b6`). Geändert gegenüber Version 14 nur `restore-row-plan.js`.
- **Deployment-/Änderungsergebnis:** erfolgreich.
- **Aktive Version / Deployment-SHA:** Version 15, ezbr_sha256 `afa8cb6d1087444c4ccb7eb28b2b566685260d39e380909e9f95e544c2fdd222`.
- **Verifikation:** Per `get_edge_function` zurückgelesen; SHA-256 aller acht Live-Dateien mit `develop` verglichen: 8/8 identisch. Funktionstest: Restore-Test in Testmannschaft A wiederholt (Handoff RS07, Abschnitt „F-RS07-02 in DEV umgesetzt“): danach Vorschau keep 10, Konflikte 0, Beleg wieder ausstellbar.
- **Rollback/Wiederherstellung:** Bundle-Stand Commit `a48d4b9` (Version 14) erneut deployen; separat freizugeben. Version 14 bleibt mit der neuen Apply-Funktion kompatibel (Pläne ohne Zeitstempel sind weiterhin gültig).
- **Zugehörige DB-Migrationen:** DB-MIG-2026-APBR02-RS07, Ledger `20261208041813_ap_br02_restore_apply_v1_preserve_timestamps` (vorher ausgeführt).
- **PROD-Gegenstück:** Nicht ausgeführt, nicht freigegeben.
- **Offene Punkte/Nachweisgrenzen:** Noch keine Prüfung über die App-Oberfläche (die Restore-Ansicht ist noch nicht gebaut).


### SUPA-2026-007 – AP-BR02: Edge Function `ap-br02-restore-preview` auf Version 16 (Historienverweise, F-RS08-02)

- **Datum/Uhrzeit (Europe/Berlin):** 08.12.2026, 17:08:56.
- **Umgebung:** ausschließlich DEV.
- **Supabase-Projektkennung:** pzazqvvoruqnqhcorbwx.
- **Änderungstyp:** Edge Function (Aktualisierung). Kein SQL, keine Datenänderung.
- **Anlass/Zweck:** Befund F-RS08-02. Nach dem Löschen eines Trainings brach die Vorschau mit `TARGET_FOREIGN_KEY_SCOPE_INVALID` ab, weil ein Ereignis weiter auf das gelöschte Training zeigt. Diese Verweise sind in der Datenbank absichtlich ohne Fremdschlüssel angelegt (Schema-Lesung DEV 08.12.2026). Betroffen: `training_behavior_events.training_id/season_id`, `training_suspensions.season_id/intended_matchday_id/served_matchday_id`, `training_suspension_exceptions.matchday_id`, `matchday_early_suspension_resets.matchday_id/season_id`. Sie sind jetzt als Historienverweis (`historical:true`) markiert: Ein fehlender Elterneintrag ist erlaubt; ein vorhandener muss weiterhin zur Mannschaft gehören. Die Paketprüfung (`validatePackageManifest`) prüft diese Verweise nicht mehr innerhalb des Pakets, damit auch Backups gültig sind, die nach dem Löschen erstellt wurden. Alle übrigen Verweise bleiben harte Prüfungen.
- **Betroffene Funktion:** ap-br02-restore-preview.
- **Vorheriger Zustand:** Version 15, ACTIVE, `verify_jwt=true` (SUPA-2026-006); vor dem Deployment per `get_edge_function` zurückgelesen: 8/8 Dateien identisch mit `develop` (Commit `b77e8a2`).
- **Neuer Zustand:** Version 16, ACTIVE, `verify_jwt=true`, Funktions-ID `8b92c4d8-a6d9-4823-bef5-a74a7648e848`.
- **Freigabe:** Nutzer am 08.12.2026: „Ja“ auf die Frage „Darf ich Schritt 1 so umsetzen und in DEV hochladen?“.
- **Ausführungsweg:** Supabase-MCP `deploy_edge_function`, Entry point `index.ts`, acht Dateien wie SUPA-2026-006.
- **Quellpfad und Commit-SHA:** `supabase/functions/ap-br02-restore-preview/` auf `develop`, Commit `2981d10`. Geändert gegenüber Version 15: `index.ts`, `restore-preview-contract.js`, `restore-planner.js` (gleiche Änderung in `src/backup/`).
- **Deployment-/Änderungsergebnis:** erfolgreich.
- **Aktive Version / Deployment-SHA:** Version 16, ezbr_sha256 `d7ed8c7ef5cc0842c96a6564b7d33901f262ee1975a2f3c0f90d18cf9a823c59`.
- **Verifikation:** Lokal alle 16 Deno-Schritte des Workflows grün (148 Tests, davon 7 neu in `restore-preview-historical-refs_test.ts`). Nach dem Deployment per `get_edge_function` zurückgelesen: 8/8 Live-Dateien bytegleich mit dem Commit. Erreichbarkeit: OPTIONS 200, POST ohne Anmeldung 401. Fachlicher Test über die App steht aus (Nutzer).
- **Rollback/Wiederherstellung:** Bundle-Stand Commit `b77e8a2` (Version 15) erneut deployen; separat freizugeben. Keine Datenbankabhängigkeit, Apply-Funktion unverändert.
- **Zugehörige DB-Migrationen:** keine.
- **PROD-Gegenstück:** Nicht ausgeführt, nicht freigegeben.
- **Offene Punkte/Nachweisgrenzen:** Restore V1 schreibt Ereignisse weiterhin nicht zurück (Schritt 5). Wer später Ereignisse importiert, muss Historienverweise selbst erneut prüfen (z. B. dass eine `training_id` nicht auf ein Training einer fremden Mannschaft zeigt).


### SUPA-2026-008 – AP-BR02: Edge Function `ap-br02-restore-preview` auf Version 17 (Anwesenheit und Zu-/Absagen, Restore V2 Schritt 2)

- **Datum/Uhrzeit (Europe/Berlin):** 08.12.2026, ca. 18:50.
- **Umgebung:** ausschließlich DEV.
- **Supabase-Projektkennung:** pzazqvvoruqnqhcorbwx.
- **Änderungstyp:** Edge Function (Aktualisierung). Kein zusätzliches SQL (zugehörige Migration: DB-MIG-2026-APBR02-V2S2).
- **Anlass/Zweck:** Restore V2 Schritt 2. Die Vorschau plant jetzt fehlende Einträge in `attendance` und `training_responses` als Einfügung (bestätigungspflichtig). Abweichende aktuelle Werte bleiben (`LINK_CURRENT_VALUE_KEPT`, kein Konflikt).
- **Betroffene Funktion:** ap-br02-restore-preview.
- **Vorheriger Zustand:** Version 16 (SUPA-2026-007).
- **Neuer Zustand:** Version 17, ACTIVE, `verify_jwt=true`, Funktions-ID `8b92c4d8-a6d9-4823-bef5-a74a7648e848`.
- **Freigabe:** Nutzer am 08.12.2026: „Freigabe erteilt“.
- **Ausführungsweg:** Supabase-MCP `deploy_edge_function`, Entry point `index.ts`, acht Dateien.
- **Quellpfad und Commit-SHA:** `supabase/functions/ap-br02-restore-preview/` auf `develop`, Commit `5162b16`. Geändert gegenüber Version 16: `restore-row-plan.js`, `restore-planner.js` (gleiche Änderung in `src/backup/`).
- **Deployment-/Änderungsergebnis:** erfolgreich.
- **Aktive Version / Deployment-SHA:** Version 17, ezbr_sha256 `125b18b0745ddca937e1c07e20d7f2b1ec5febd8cff0771b3a8dbc6d190e385c`.
- **Verifikation:** Per `get_edge_function` zurückgelesen: 8/8 Live-Dateien bytegleich mit `develop`. OPTIONS 200, POST ohne Anmeldung 401. Fachlicher Test über die App steht aus (Nutzer).
- **Rollback/Wiederherstellung:** Bundle-Stand Commit `2981d10` (Version 16) erneut deployen; separat freizugeben.
- **Zugehörige DB-Migrationen:** DB-MIG-2026-APBR02-V2S2 (`20261208180000_…_training_links.sql`, Ledger `20261208172255`).
- **PROD-Gegenstück:** Nicht ausgeführt, nicht freigegeben.
- **Offene Punkte/Nachweisgrenzen:** Kadergröße, Nominierungen und Disziplin-Verbund folgen in den Schritten 3–5.


### SUPA-2026-009 – AP-BR02: Edge Function `ap-br02-restore-preview` auf Version 18 (Nominierungen und Einsätze, Restore V2 Schritt 4)

- **Datum/Uhrzeit (Europe/Berlin):** 08.12.2026, ca. 20:30.
- **Umgebung:** ausschließlich DEV.
- **Supabase-Projektkennung:** pzazqvvoruqnqhcorbwx.
- **Änderungstyp:** Edge Function (Aktualisierung). Kein zusätzliches SQL (zugehörige Migration: DB-MIG-2026-APBR02-V2S4).
- **Anlass/Zweck:** Restore V2 Schritt 4. Die Vorschau plant fehlende Nominierungen (`matchday_players`) als Einfügung (bestätigungspflichtig), lässt heute inaktive oder für den Spieltag gesperrte Spieler bewusst weg (`skip` mit Hinweis) und zeigt die automatischen Folgen (Vormerkung erledigt, vorzeitige Sperr-Aufhebung storniert) vorher an. Dafür liest sie zusätzlich Sperren, Ausnahmen, Vormerkungen und vorzeitige Rücksetzungen der Mannschaft (nur SELECT).
- **Betroffene Funktion:** ap-br02-restore-preview.
- **Vorheriger Zustand:** Version 17 (SUPA-2026-008).
- **Neuer Zustand:** Version 18, ACTIVE, `verify_jwt=true`, Funktions-ID `8b92c4d8-a6d9-4823-bef5-a74a7648e848`.
- **Freigabe:** Nutzer am 08.12.2026: „Freigabe erteilt“.
- **Ausführungsweg:** Supabase-MCP `deploy_edge_function`, Entry point `index.ts`, acht Dateien.
- **Quellpfad und Commit-SHA:** `supabase/functions/ap-br02-restore-preview/` auf `develop`, Commit `13ff65d`. Geändert gegenüber Version 17: `index.ts`, `restore-row-plan.js`, `restore-planner.js` (gleiche Änderung in `src/backup/`).
- **Deployment-/Änderungsergebnis:** erfolgreich.
- **Aktive Version / Deployment-SHA:** Version 18, ezbr_sha256 `dbdb58015a9d9b3d0a3fdce69aa706255b333433789abbefd9dee65315fa01e1`.
- **Verifikation:** Per `get_edge_function` zurückgelesen: 8/8 Live-Dateien bytegleich mit `develop`. OPTIONS 200, POST ohne Anmeldung 401. Fachlicher Test über die App steht aus (Nutzer).
- **Rollback/Wiederherstellung:** Bundle-Stand Commit `5162b16` (Version 17) erneut deployen; separat freizugeben. Bei Rollback der Migration V2S4 zwingend mit zurücksetzen.
- **Zugehörige DB-Migrationen:** DB-MIG-2026-APBR02-V2S4 (`20261208200000_…_matchday_players.sql`, Ledger `20261208191844`).
- **PROD-Gegenstück:** Nicht ausgeführt, nicht freigegeben.
- **Offene Punkte/Nachweisgrenzen:** Disziplin-Verbund folgt in Schritt 5.


### SUPA-2026-010 – AP-BR02: Edge Function `ap-br02-restore-preview` auf Version 19 (Disziplin-Verbund, Restore V2 Schritt 5)

- **Datum/Uhrzeit (Europe/Berlin):** 08.12.2026, abends.
- **Umgebung:** ausschließlich DEV.
- **Supabase-Projektkennung:** pzazqvvoruqnqhcorbwx.
- **Änderungstyp:** Edge Function (Aktualisierung). Kein zusätzliches SQL (zugehörige Migration: DB-MIG-2026-APBR02-V2S5).
- **Anlass/Zweck:** Restore V2 Schritt 5. Die Vorschau plant den Disziplin-Verbund (Sterne/Karten, Sperren, Ausnahmen, vorzeitige Sperr-Aufhebungen, Nominierungs-Vormerkungen, vier Änderungsprotokolle): fehlende Einträge als Kette einfügen, leeren Spieler-Verweis neu verknüpfen (`relink`), Widersprüche weglassen (`skip`), Hinweise (`notices`) bei veraltetem Spieltag. Liest für Sperren zusätzlich die Nominierungen (nur SELECT).
- **Betroffene Funktion:** ap-br02-restore-preview.
- **Vorheriger Zustand:** Version 18 (SUPA-2026-009).
- **Neuer Zustand:** Version 19, ACTIVE, `verify_jwt=true`, Funktions-ID `8b92c4d8-a6d9-4823-bef5-a74a7648e848`.
- **Freigabe:** Nutzer am 08.12.2026: „Freigabe erteilt“.
- **Ausführungsweg:** Supabase-MCP `deploy_edge_function`, Entry point `index.ts`, neun Dateien (neu: `restore-discipline-plan.js`; `restore-apply-contract.ts` ist nur für Tests und wird nicht deployt).
- **Quellpfad und Commit-SHA:** `supabase/functions/ap-br02-restore-preview/` auf `develop`, Commit `5779052`. Geändert gegenüber Version 18: `restore-discipline-plan.js` (neu), `restore-row-plan.js`, `restore-planner.js` (gleiche Änderungen in `src/backup/`).
- **Deployment-/Änderungsergebnis:** erfolgreich.
- **Aktive Version / Deployment-SHA:** Version 19, ezbr_sha256 `5e6d92e4645fcf35086c445aed73623fe12143a0bd85bff6a809121566a912cb`.
- **Verifikation:** Per `get_edge_function` zurückgelesen: 9/9 Live-Dateien bytegleich mit `develop`. OPTIONS 200, POST ohne Anmeldung 401. Fachlicher Test über die App steht aus (Nutzer).
- **Rollback/Wiederherstellung:** Bundle-Stand Commit `13ff65d` (Version 18, acht Dateien) erneut deployen; separat freizugeben. Bei Rollback der Migration V2S5 zwingend mit zurücksetzen.
- **Zugehörige DB-Migrationen:** DB-MIG-2026-APBR02-V2S5 (`20261208220000_…_discipline.sql`, Ledger `20261208200831`).
- **PROD-Gegenstück:** Nicht ausgeführt, nicht freigegeben.
- **Offene Punkte/Nachweisgrenzen:** App-Tests der Schritte 2–5 durch den Nutzer.

### SUPA-2026-011 – AP-BR02: Edge Function `ap-br02-restore-preview` auf Version 20 (Spieler nach dem Backup inaktiv, Befund App-Test 4.2)

- **Datum/Uhrzeit (Europe/Berlin):** 09.12.2026, abends.
- **Umgebung:** ausschließlich DEV.
- **Supabase-Projektkennung:** pzazqvvoruqnqhcorbwx.
- **Änderungstyp:** Edge Function (Aktualisierung). Kein SQL.
- **Anlass/Zweck:** App-Test 4.2 des Nutzers: Ein Spieler war im Backup aktiv und wurde danach inaktiv gesetzt. Die Vorschau sperrte die Spieler-Zeile (`PROTECTED_FIELD`) und meldete einen Tabellen-Konflikt (`NO_VALID_NEWER_MUTABLE_FIELDS`); die Wiederherstellung war nicht möglich. Korrektur: `players.active` wird nie geschrieben, der heutige Wert gewinnt (`keep`); Unterschiede nur in nie geschriebenen Feldern sind kein Tabellen-Konflikt mehr.
- **Betroffene Funktion:** ap-br02-restore-preview.
- **Vorheriger Zustand:** Version 19 (SUPA-2026-010).
- **Neuer Zustand:** Version 20, ACTIVE, `verify_jwt=true`, Funktions-ID `8b92c4d8-a6d9-4823-bef5-a74a7648e848`.
- **Freigabe:** Nutzer am 09.12.2026: „Freigabe erteilt“.
- **Ausführungsweg:** Supabase-MCP `deploy_edge_function`, Entry point `index.ts`, neun Dateien.
- **Quellpfad und Commit-SHA:** `supabase/functions/ap-br02-restore-preview/` auf `develop`, Commit `4f473ed`. Geändert gegenüber Version 19: `restore-operation-contract.js`, `restore-planner.js` (gleiche Änderungen in `src/backup/`).
- **Deployment-/Änderungsergebnis:** erfolgreich.
- **Aktive Version / Deployment-SHA:** Version 20, ezbr_sha256 `6d78bdb83a83c650263396d3bdd50889d910e7692067fb667e7ddc4b47dc515b`.
- **Verifikation:** Per `get_edge_function` zurückgelesen: 9/9 Live-Dateien bytegleich mit `develop`. OPTIONS 200, POST ohne Anmeldung 401. Vorab: CI 19/19, neuer Deno-Test, lokaler Postgres `run-matchday.ts` 14/14 (Spieler im Backup aktiv, heute inaktiv → bleibt inaktiv), `run.ts` 10/10, `run-discipline.ts` 16/16. Fachlicher Test über die App steht aus (Nutzer, Test 4.2).
- **Rollback/Wiederherstellung:** Bundle-Stand Commit `5779052` (Version 19) erneut deployen; separat freizugeben.
- **Zugehörige DB-Migrationen:** keine.
- **PROD-Gegenstück:** Nicht ausgeführt, nicht freigegeben.
- **Offene Punkte/Nachweisgrenzen:** keine zusätzlichen.

### SUPA-2026-012 – IMG-SEC-03: Superadmin darf Vereinswappen aller Vereine sehen

- **Datum/Uhrzeit (Europe/Berlin):** 09.12.2026, abends.
- **Umgebung:** ausschließlich DEV.
- **Supabase-Projektkennung:** pzazqvvoruqnqhcorbwx.
- **Änderungstyp:** SQL (Funktion `private.can_view_club_asset`, Lesezugriff Storage `club-assets`).
- **Anlass/Zweck:** In der Plattform-Vereinsübersicht fehlten für den Superadmin die Wappen (Befund während der App-Tests Restore V2).
- **Vorheriger Zustand:** Lesen nur für Vereinsmitglieder und `is_club_admin` (Superadmin nur im geöffneten Verein).
- **Neuer Zustand:** zusätzlich `public.is_super_admin()`. Schreibrechte unverändert.
- **Freigabe:** Nutzer am 09.12.2026: „Wappen Variante a, Freigabe erteilt“.
- **Ausführungsweg:** Supabase-MCP `apply_migration`; Details in `DB_MIGRATION_LOG.md`, DB-MIG-2026-IMGSEC03-SA.
- **Verifikation:** Postcheck in der Migration, Definition md5 `df9d62f79a00060a03cd22b96f074047`, Rechte unverändert (kein `anon`). App-Test durch den Nutzer steht aus.
- **Rollback/Wiederherstellung:** `supabase/rollback/20261209210000_img_sec_03_superadmin_view_club_assets_dev_rollback.sql`; separat freizugeben.
- **PROD-Gegenstück:** Nicht ausgeführt, nicht freigegeben.

### SUPA-2026-013 – AP-BR02 Etappe A0: Edge Function `create-backup-package` auf Version 7 (CORS kadassist.de)

- **Datum/Uhrzeit (Europe/Berlin):** 09.12.2026, abends.
- **Umgebung:** ausschließlich DEV.
- **Supabase-Projektkennung:** pzazqvvoruqnqhcorbwx.
- **Änderungstyp:** Edge Function (Aktualisierung). Kein SQL.
- **Anlass/Zweck:** Vorbereitung Etappe A (neues Backup nach PROD, `docs/prod-release/AP_BR02_ETAPPE_A_BACKUP_PROD_PLAN_2026-12-09.md`): gleicher Code in DEV und PROD. Einzige Änderung: CORS erlaubt zusätzlich `https://kadassist.de`.
- **Betroffene Funktion:** create-backup-package (ID `06b1e275-cb56-4dd5-83c1-17d19183a75f`).
- **Vorheriger Zustand:** Version 6, ezbr_sha256 `213fd1bebb78999ba6c05f232e07e161d3c70fa1b698193d535aab3ee30725b1`; Inhalt vor dem Deploy gelesen und gegen `develop` geprüft (nur die CORS-Zeile weicht ab).
- **Neuer Zustand:** Version 7, ACTIVE, `verify_jwt=true`, ezbr_sha256 `d33dda34d0f3eade053d084c0f24e208bf6fae6211f9170e226d1ed54ca48ca8`.
- **Freigabe:** Nutzer am 09.12.2026: „Freigabe erteilt“.
- **Ausführungsweg:** Supabase-MCP `deploy_edge_function`, Dateien `index.ts` und `audit-export-contract.ts` (ohne Testdatei).
- **Quellpfad und Commit-SHA:** `supabase/functions/create-backup-package/` auf `develop`, Commit `3d533cd`.
- **Verifikation:** OPTIONS mit Origin `https://kadassist.de` und `https://dev.kadassist.de` → 200 mit passendem `Access-Control-Allow-Origin`; fremder Origin → kein CORS-Kopf; POST ohne Anmeldung → 401. App-Kurztest durch den Nutzer steht aus.
- **Rollback/Wiederherstellung:** Stand von Commit `f1ce3be` (Version 6) erneut deployen; separat freizugeben.
- **Zugehörige DB-Migrationen:** keine.
- **PROD-Gegenstück:** Nicht ausgeführt, nicht freigegeben (Etappe A, Schritt A3).

### SUPA-2026-014 – AP-BR02 Etappe A3: Edge Function `create-backup-package` in PROD neu angelegt (Version 1)

- **Datum/Uhrzeit (Europe/Berlin):** 09.12.2026, abends.
- **Umgebung:** **PROD**.
- **Supabase-Projektkennung:** qdugtpzgefpswnnqbusd.
- **Änderungstyp:** Edge Function (Neuanlage). Kein SQL, keine Daten-, Tabellen-, RLS- oder Storage-Änderung.
- **Anlass/Zweck:** Etappe A (neues Backup nach PROD), Schritt A3. Voraussetzungen in A1 read-only geprüft (`docs/prod-release/AP_BR02_ETAPPE_A1_PROD_READONLY_2026-12-09.md`).
- **Betroffene Funktion:** create-backup-package (ID `08b43c73-3760-41fc-b9a8-a83673cd3864`).
- **Vorheriger Zustand:** nicht vorhanden.
- **Neuer Zustand:** Version 1, ACTIVE, `verify_jwt=true`, ezbr_sha256 `d33dda34d0f3eade053d084c0f24e208bf6fae6211f9170e226d1ed54ca48ca8` (identisch mit DEV Version 7, SUPA-2026-013).
- **Freigabe:** Nutzer am 09.12.2026: „Backup gesichert, Freigabe erteilt“ (altes PROD-Backup vorher vom Nutzer gezogen, A2).
- **Ausführungsweg:** Supabase-MCP `deploy_edge_function`, Dateien `index.ts` und `audit-export-contract.ts`.
- **Quellpfad und Commit-SHA:** `supabase/functions/create-backup-package/` auf `develop`, Commit `3d533cd`.
- **Verifikation:** Per `get_edge_function` zurückgelesen: beide Dateien gleich mit `develop`, ezbr-Prüfsumme gleich DEV. HTTP-Prüfung (OPTIONS/401) aus dieser Arbeitsumgebung nicht möglich (Netzwerkfreigabe erlaubt den PROD-Host nicht); Funktionsnachweis über A5 (Backup in der PROD-App durch den Nutzer). Die heutige PROD-App ruft die Funktion noch nicht auf.
- **Rollback/Wiederherstellung:** Funktion in PROD löschen; separat freizugeben. Ohne Auswirkung auf die heutige App.
- **Zugehörige DB-Migrationen:** keine.
- **Offene Punkte/Nachweisgrenzen:** Erledigt: Nutzer hat am 09.12.2026 in der PROD-App ein neues Backup erstellt und geprüft (A5).

### SUPA-2026-015 – AP-BR02 Etappe B0: Restore-Funktionen in DEV neu eingespielt (nur CORS kadassist.de)

- **Datum/Uhrzeit (Europe/Berlin):** 09./10.12.2026, nachts.
- **Umgebung:** DEV.
- **Supabase-Projektkennung:** pzazqvvoruqnqhcorbwx.
- **Änderungstyp:** Edge Functions (neue Versionen). Kein SQL, keine Daten-, Tabellen-, RLS- oder Storage-Änderung.
- **Anlass/Zweck:** Etappe B (Wiederherstellung nach PROD), Schritt B0. Die Funktionen müssen Aufrufe von `https://kadassist.de` zulassen, damit sie später in PROD nutzbar sind. Einzige Code-Änderung seit Preview V20 / Apply V1: Zeile `ORIGINS` um `https://kadassist.de` ergänzt.
- **Betroffene Funktionen:**
  - `ap-br02-restore-apply`: vorher Version 1 (ezbr `89e5d1aa…`), jetzt **Version 2**, ezbr_sha256 `840e96f3e1d224a3f56f814a2dbc132806672a017e11facecc8c21d91cbde0f3`, `verify_jwt=true`, 1 Datei (`index.ts`).
  - `ap-br02-restore-preview`: vorher Version 20 (ezbr `6d78bdb8…`), jetzt **Version 21**, ezbr_sha256 `467e82a75a2a8e4d452c097ddbfc1cbadb121a2c0d700cad8fac4806056db650`, `verify_jwt=true`, 9 Dateien (index.ts, restore-discipline-plan.js, restore-operation-contract.js, restore-planner.js, restore-preview-auth.ts, restore-preview-contract.js, restore-preview-fingerprint.ts, restore-row-plan.js, restore-season-guard.js).
- **Freigabe:** Nutzer am 09.12.2026: „Freigabe erteilt. Wappenregel mit nach prod“ (B0).
- **Ausführungsweg:** Supabase-MCP `deploy_edge_function`.
- **Quellpfad und Commit-SHA:** `supabase/functions/ap-br02-restore-apply/` und `supabase/functions/ap-br02-restore-preview/` auf `develop`, Commit `f61d5ae`.
- **Verifikation:** Preview per `get_edge_function` zurückgelesen: 9/9 Dateien bytegleich mit `develop`. Apply-Inhalt beim Deploy exakt aus dem Repo übernommen. CORS-Vorabanfrage (OPTIONS, ohne Daten) gegen DEV: `https://kadassist.de` und `https://dev.kadassist.de` erhalten die Freigabe, eine fremde Adresse nicht – für beide Funktionen.
- **Rollback/Wiederherstellung:** vorherige Fassung (Commit vor `f61d5ae`) erneut einspielen; separat freizugeben. Funktional ohne Unterschied für DEV.
- **Zugehörige DB-Migrationen:** keine.
- **Offene Punkte/Nachweisgrenzen:** Kurztest in der DEV-App durch den Nutzer (Vorschau funktioniert weiter).

### SUPA-2026-016 – AP-BR02 Etappe B4: Wiederherstellung und Wappenregel in PROD (SQL)

- **Datum/Uhrzeit (Europe/Berlin):** 10.12.2026, morgens.
- **Umgebung:** PROD.
- **Supabase-Projektkennung:** qdugtpzgefpswnnqbusd.
- **Änderungstyp:** SQL-Migrationen (privates Schema `ap_br02_private`, RPC-Wrapper `public.ap_br02_*`, Funktion `private.can_view_club_asset`). Keine Daten-, RLS-Policy- oder Storage-Änderung.
- **Anlass/Zweck:** Etappe B, Schritt B4: Datenbankteil der Wiederherstellung (8 Migrationen) und Wappenregel IMG-SEC-03-SA nach PROD.
- **Vorheriger Zustand:** keine ap_br02-Objekte in PROD; Wappen für Superadmin nur im geöffneten Verein sichtbar.
- **Neuer Zustand:** gleicher Stand wie DEV (Fingerabdruck `ef844f0bab1afa81df8213591a136165`, 12 Objekte); Superadmin sieht alle Vereinswappen (nur Lesen).
- **Freigabe:** Nutzer am 10.12.2026: „Backup erstellt, Freigabe erteilt“ (vorher frisches PROD-Backup); Wappenregel: „Freigabe erteilt. Wappenregel mit nach prod“.
- **Ausführungsweg:** Supabase-MCP `apply_migration`; Details, Ledger-Versionen und Prüfsummen in `DB_MIGRATION_LOG.md`, DB-MIG-2026-APBR02-B4.
- **Verifikation:** nach jeder Migration Ledger bzw. Funktionskörper-md5 geprüft; Schluss-Fingerabdruck identisch mit DEV; Wappen-Definition md5 `df9d62f79a00060a03cd22b96f074047` = DEV.
- **Rollback/Wiederherstellung:** Rollback-Dateien in `supabase/rollback/` (Wappen: `…_prod_rollback.sql`); separat freizugeben. Zusätzlich frisches PROD-Backup aus B3.
- **Zugehörige DB-Migrationen:** DB-MIG-2026-APBR02-B4.
- **Offene Punkte/Nachweisgrenzen:** Die Wiederherstellung ist in der PROD-App weiter ausgeschaltet (Schalter `RESTORE_ENABLED`, B6). Edge Functions in PROD folgen in B5.

### SUPA-2026-017 – AP-BR02 Etappe B5: Restore-Funktionen in PROD neu angelegt

- **Datum/Uhrzeit (Europe/Berlin):** 10.12.2026, morgens.
- **Umgebung:** PROD.
- **Supabase-Projektkennung:** qdugtpzgefpswnnqbusd.
- **Änderungstyp:** Edge Functions (neu angelegt). Kein SQL, keine Daten-, RLS- oder Storage-Änderung.
- **Anlass/Zweck:** Etappe B, Schritt B5: Vorschau- und Ausführungs-Endpunkt der Wiederherstellung in PROD bereitstellen. Die App-Schaltfläche bleibt aus (`RESTORE_ENABLED`, B6).
- **Vorheriger Zustand:** beide Funktionen in PROD nicht vorhanden.
- **Neuer Zustand:**
  - `ap-br02-restore-apply`: **Version 1**, ezbr_sha256 `840e96f3e1d224a3f56f814a2dbc132806672a017e11facecc8c21d91cbde0f3` (= DEV Version 2), `verify_jwt=true`, 1 Datei (`index.ts`).
  - `ap-br02-restore-preview`: **Version 1**, ezbr_sha256 `467e82a75a2a8e4d452c097ddbfc1cbadb121a2c0d700cad8fac4806056db650` (= DEV Version 21), `verify_jwt=true`, 9 Dateien.
- **Freigabe:** Nutzer am 10.12.2026: „Freigabe erteilt“ (B5).
- **Ausführungsweg:** Supabase-MCP `deploy_edge_function`, Dateiinhalte unverändert aus `develop` (Stand `f61d5ae`, seither unverändert).
- **Verifikation:** ezbr_sha256 beider Funktionen identisch mit DEV; Preview per `get_edge_function` zurückgelesen: 9/9 Dateien bytegleich mit `develop`; Apply zurückgelesen, identisch. Nur von Supabase automatisch gesetzte Variablen (`SUPABASE_URL`, `SUPABASE_ANON_KEY`, `SUPABASE_SERVICE_ROLE_KEY`), keine zusätzlichen Geheimnisse.
- **Rollback/Wiederherstellung:** beide Funktionen löschen (nur nach Freigabe); solange `RESTORE_ENABLED` in PROD aus ist, ruft die App sie nicht auf.
- **Zugehörige DB-Migrationen:** DB-MIG-2026-APBR02-B4 (SUPA-2026-016).
- **Offene Punkte/Nachweisgrenzen:** CORS-Vorabprüfung gegen PROD aus der Sandbox nicht möglich (PROD-Host gesperrt); Code identisch mit DEV, dort geprüft (SUPA-2026-015). Praktischer Nachweis im Vorschau-Test B7.

### SUPA-2026-018 – E24 Paket 3b: Edge Function `e24-move-player-photo` in DEV neu angelegt (Version 1)

- **Datum/Uhrzeit (Europe/Berlin):** 13.12.2026, abends.
- **Umgebung:** **DEV**.
- **Supabase-Projektkennung:** pzazqvvoruqnqhcorbwx.
- **Änderungstyp:** Edge Function (Neuanlage). Kein SQL, keine Daten-, Tabellen-, RLS- oder Storage-Regeländerung.
- **Anlass/Zweck:** E24 Paket 3b, Entscheidung T-06: Das Foto eines Spielers geht beim Mannschaftswechsel mit (Speicher `player-photos`, Pfad des neuen Eintrags), ohne Doppelablage. Aufruf durch die App nach `e24_transfer_players` mit `{ batch_id }`. Beschreibung: `docs/e24-paket-3b/README.md`.
- **Betroffene Funktion:** e24-move-player-photo (ID `532e8753-2170-4d74-be18-f3c1b374cd4c`).
- **Vorheriger Zustand:** nicht vorhanden.
- **Neuer Zustand:** Version 1, ACTIVE, `verify_jwt=true`, ezbr_sha256 `82d5bee7eba87b8e5483b5fdc946c46039750990594b9d1fddfe7a80b9fbc6d0`.
- **Freigabe:** Nutzer am 13.12.2026: „Ja“ auf die Frage, ob der Foto-Dienst `e24-move-player-photo` in DEV eingerichtet werden darf.
- **Ausführungsweg:** Supabase-MCP `deploy_edge_function`, Dateien `index.ts` (md5 `eca38429af14c1acc83333df22fd7621`) und `photo-move-plan.ts` (md5 `eb223b52da4a4099a89b0b10b65b0396`).
- **Quellpfad und Commit-SHA:** `supabase/functions/e24-move-player-photo/` auf `develop`, Commit `4c1ab36` (CI 49158857362: Typprüfung und 12 Tests grün).
- **Verifikation:** Per `get_edge_function` zurückgelesen: ACTIVE, Version 1, `verify_jwt=true`, beide Dateien inhaltlich gleich mit `develop` (Durchsicht). Ende-zu-Ende-Test mit echtem Foto folgt beim Test der Oberfläche (3c) in DEV.
- **Rechte:** Dienstrechte nur innerhalb des Dienstes; Aufruf nur angemeldet; Wirkung nur, wenn der Aufrufer `can_manage_club_context` für den Verein des Wechsels erfüllt und der heutige Stand noch dem Wechsel entspricht.
- **Rollback/Wiederherstellung:** Funktion in DEV löschen; separat freizugeben. Ohne Auswirkung auf Daten; die App zeigt dann nach einem Wechsel den Hinweis „Das Foto wurde nicht übernommen“.

### SUPA-2026-019 – E24 Paket 4b-1: Edge Function `ap-br02-restore-preview` in DEV aktualisiert (Version 22)

- **Datum/Uhrzeit (Europe/Berlin):** 14.12.2026, morgens.
- **Umgebung:** **DEV**.
- **Supabase-Projektkennung:** pzazqvvoruqnqhcorbwx.
- **Änderungstyp:** Edge Function (Aktualisierung). Zugehörige SQL-Änderung: DB-MIG-2026-E24-4B1 (vorher ausgeführt).
- **Anlass/Zweck:** E24 Paket 4b-1. Die Vorschau der Wiederherstellung plant Anwesenheiten und Zu-/Absagen nach einem Mannschaftswechsel als „weggelassen“ (`skip`, Grund `PLAYER_TRANSFERRED_OUT`), statt sie einzufügen und an der Schutzregel aus Paket 2a zu scheitern. Dafür liest sie die Zeiträume der Mannschaft (`player_team_memberships`, nur lesend); sie fließen in den Ziel-Fingerabdruck ein. Beschreibung: `docs/e24-paket-4b1/README.md`.
- **Betroffene Funktion:** ap-br02-restore-preview (ID `8b92c4d8-a6d9-4823-bef5-a74a7648e848`).
- **Vorheriger Zustand:** Version 21, ACTIVE, `verify_jwt=true`, ezbr_sha256 `467e82a75a2a8e4d452c097ddbfc1cbadb121a2c0d700cad8fac4806056db650`. Vor dem Deploy zurückgelesen: alle 9 Dateien byte-gleich mit `develop` vor 4b-1 (Commit `6fe31bb`).
- **Neuer Zustand:** Version 22, ACTIVE, `verify_jwt=true` (unverändert), ezbr_sha256 `69411e219df06d1d6c32287489e692552c9b89d39259c6a385d86b722dcf5241`.
- **Freigabe:** Nutzer am 14.12.2026: „Ja“ zu den Schritten 1–4 in DEV (Schritt 4: Vorschau-Funktion einrichten, nur wenn die Migration sauber durchläuft, danach zurücklesen und vergleichen).
- **Ausführungsweg:** Supabase-MCP `deploy_edge_function` mit den 9 Dateien der Funktion. Geändert sind nur `index.ts` (md5 `146fc5ceba8ea8437423b419deda99a8`) und `restore-row-plan.js` (md5 `e5f8268651f009a31e9e433b51949e6d`); die übrigen 7 Dateien sind unverändert.
- **Quellpfad und Commit-SHA:** `supabase/functions/ap-br02-restore-preview/` auf `develop`, Commit `033d504` (CI: AP-BR02 Preview Handler Check 49215826864 success, 201 Wiederherstellungs-Tests grün).
- **Verifikation:** Per `get_edge_function` zurückgelesen: Version 22, ACTIVE, `verify_jwt=true`, **alle 9 Dateien maschinell byte-gleich** mit Commit `033d504`.
- **Rechte:** unverändert (Anmeldung, Prüfung `is_team_admin` bzw. `can_manage_club_context`; nur lesende Zugriffe; Quittung über `ap_br02_issue_restore_preview_receipt_v2`).
- **Rollback/Wiederherstellung:** Version 21 aus Commit `6fe31bb` erneut deployen; separat freizugeben. Danach erst die Datenbank zurücksetzen (Rückweg in DB-MIG-2026-E24-4B1).

### SUPA-2026-020 – E24 Paket 4a-1: Edge Function `ap-br02-restore-preview` in DEV aktualisiert (Version 23)

- **Datum/Uhrzeit (Europe/Berlin):** 14.12.2026, abends.
- **Umgebung:** **DEV**.
- **Supabase-Projektkennung:** pzazqvvoruqnqhcorbwx.
- **Änderungstyp:** Edge Function (Aktualisierung). Keine SQL-Änderung.
- **Anlass/Zweck:** E24 Paket 4a-1 (Lesen vor Schreiben). Die Vorschau nimmt Backups im Format 1 und 2 an. In Format 2 dürfen unter `team_core` zusätzlich `player_team_memberships` und `player_team_transfers` enthalten sein; sie werden geprüft, aber noch nicht wiederhergestellt (folgt mit 4b-2). Der Beleg meldet weiter `p_package_version: 1`. Beschreibung: `docs/e24-paket-4a/README.md`.
- **Betroffene Funktion:** ap-br02-restore-preview (ID `8b92c4d8-a6d9-4823-bef5-a74a7648e848`).
- **Vorheriger Zustand:** Version 22, ACTIVE, `verify_jwt=true`, ezbr_sha256 `69411e219df06d1d6c32287489e692552c9b89d39259c6a385d86b722dcf5241`. Vor dem Deploy zurückgelesen: alle 9 Dateien byte-gleich mit Commit `033d504`.
- **Neuer Zustand:** Version 23, ACTIVE, `verify_jwt=true` (unverändert), ezbr_sha256 `3a980a1f17720da1a318b52832e8f9e1a85387a18f2330a32ba337ddf9204597`.
- **Freigabe:** Nutzer am 14.12.2026: „Ja“ zum Ausrollen der Vorschau-Funktion in DEV (vorher lesen, ausrollen, zurücklesen).
- **Ausführungsweg:** Supabase-MCP `deploy_edge_function` mit den 9 Dateien der Funktion. Geändert ist nur `restore-planner.js` (md5 `4c6f3c0d8da84dd1caec5c1f874a54be`); die übrigen 8 Dateien sind unverändert.
- **Quellpfad und Commit-SHA:** `supabase/functions/ap-br02-restore-preview/` auf `develop`, Commit `9fe7be6` (CI: AP-BR02 Preview Handler Check 49342993970 success).
- **Verifikation:** Per `get_edge_function` zurückgelesen: Version 23, ACTIVE, `verify_jwt=true`, **alle 9 Dateien maschinell byte-gleich** mit Commit `9fe7be6`.
- **Rechte:** unverändert.
- **Rollback/Wiederherstellung:** Version 22 aus Commit `033d504` erneut deployen; separat freizugeben. Erst nach dem Rückbau von 4a-2 (Sicherung schreibt wieder Format 1), sonst wären neue Backups nicht mehr lesbar.

### SUPA-2026-021 – E24 Paket 4a-2: Edge Function `create-backup-package` in DEV aktualisiert (Version 8)

- **Datum/Uhrzeit (Europe/Berlin):** 14.12.2026, abends.
- **Umgebung:** **DEV**.
- **Supabase-Projektkennung:** pzazqvvoruqnqhcorbwx.
- **Änderungstyp:** Edge Function (Aktualisierung). Keine SQL-Änderung.
- **Anlass/Zweck:** E24 Paket 4a-2 (Schreiben nach Lesen). Die Sicherung schreibt jetzt Format 2: Unter `team_core` kommen `player_team_memberships` (Mannschaftszeiträume) und `player_team_transfers` (Mannschaftswechsel, abgebende oder aufnehmende Mannschaft im Umfang) dazu. Antwort-Header `X-KADAssist-Backup-Format: 2`. Voraussetzung war SUPA-2026-020 (Vorschau liest Format 2). Beschreibung: `docs/e24-paket-4a/README.md`.
- **Betroffene Funktion:** create-backup-package (ID `06b1e275-cb56-4dd5-83c1-17d19183a75f`).
- **Vorheriger Zustand:** Version 7, ACTIVE, `verify_jwt=true`, ezbr_sha256 `d33dda34d0f3eade053d084c0f24e208bf6fae6211f9170e226d1ed54ca48ca8`. Vor dem Deploy zurückgelesen: `index.ts` und `audit-export-contract.ts` byte-gleich mit Commit `9714544`.
- **Neuer Zustand:** Version 8, ACTIVE, `verify_jwt=true` (unverändert), ezbr_sha256 `3fb9b3790e10fbbf2fa115092deb2aeac18546c2e5ab846afe34d0bcfbb81cec`.
- **Freigabe:** Nutzer am 14.12.2026: „Ja“ zum Ausrollen der Sicherungs-Funktion in DEV (vorher lesen, ausrollen, zurücklesen).
- **Ausführungsweg:** Supabase-MCP `deploy_edge_function` mit 3 Dateien: `index.ts` (geändert), `audit-export-contract.ts` (unverändert), `transfer-export-contract.ts` (neu).
- **Quellpfad und Commit-SHA:** `supabase/functions/create-backup-package/` auf `develop`, Commit `b289c4d` (CI: AP-BR02 Backup Export Contract Check 49356633218 success).
- **Verifikation:** Per `get_edge_function` zurückgelesen: Version 8, ACTIVE, `verify_jwt=true`, **alle 3 Dateien maschinell byte-gleich** mit Commit `b289c4d`.
- **Rechte:** unverändert.
- **Rollback/Wiederherstellung:** Version 7 aus Commit `9714544` erneut deployen (nur `index.ts` und `audit-export-contract.ts`); separat freizugeben. Backups im Format 2, die bis dahin entstanden sind, bleiben mit der Vorschau-Funktion Version 23 lesbar.

### SUPA-2026-022 – E24 Paket 4b-2: Edge Function `ap-br02-restore-preview` in DEV aktualisiert (Version 24)

- **Datum/Uhrzeit (Europe/Berlin):** 14.12.2026, abends.
- **Umgebung:** **DEV**.
- **Supabase-Projektkennung:** pzazqvvoruqnqhcorbwx.
- **Änderungstyp:** Edge Function (Aktualisierung). Zugehörige SQL-Änderung: DB-MIG-2026-E24-4B2 (vorher ausgeführt).
- **Anlass/Zweck:** E24 Paket 4b-2 (W1–W3, W5). Die Vorschau liest das Wechselprotokoll der Mannschaft (mit den neuen Kopie-Spalten der Spieler-ID, nur lesend) und plant: fehlende Wechsel ergänzen (nur Backup-Format 2), Mannschaftszeiträume neu ergänzter Spieler übernehmen (`replace_initial`), einen nach einem Wechsel gelöschten Spieler inaktiv ergänzen mit am Wechseltag geschlossenem Zeitraum, Hinweis `BACKUP_WITHOUT_TRANSFERS` bei Backups im Format 1. Der Beleg meldet jetzt das echte Backup-Format (`p_package_version` 1 oder 2). Beschreibung: `docs/e24-paket-4b2/README.md`.
- **Betroffene Funktion:** ap-br02-restore-preview (ID `8b92c4d8-a6d9-4823-bef5-a74a7648e848`).
- **Vorheriger Zustand:** Version 23, ACTIVE, `verify_jwt=true`, ezbr_sha256 `3a980a1f17720da1a318b52832e8f9e1a85387a18f2330a32ba337ddf9204597`. Vor dem Deploy zurückgelesen: alle 9 Dateien byte-gleich mit Commit `9fe7be6`.
- **Neuer Zustand:** Version 24, ACTIVE, `verify_jwt=true` (unverändert), ezbr_sha256 `6cdf3b78394f3d77efddcf202949c28f8e50c7efe4dbea430ef37672fc114765`.
- **Freigabe:** Nutzer am 14.12.2026: „Ja“ zum Deploy der Vorschau-Funktion in DEV (vorher lesen, deployen, zurücklesen).
- **Ausführungsweg:** Supabase-MCP `deploy_edge_function` mit den 9 Dateien der Funktion. Geändert sind `index.ts` (md5 `4b0730787f88ae67dfa1a8472fefa534`) und `restore-row-plan.js` (md5 `8731a3402686c2a5ffa3b726bfa69153`); die übrigen 7 Dateien sind unverändert. `restore-apply-contract.ts` (JS-Spiegel der Datenbankregeln) wird nur in den Tests verwendet und nicht deployt.
- **Quellpfad und Commit-SHA:** `supabase/functions/ap-br02-restore-preview/` auf `develop`, Commit `86482bd` (CI: AP-BR02 Preview Handler Check 49387444243 success).
- **Verifikation:** Per `get_edge_function` zurückgelesen: Version 24, ACTIVE, `verify_jwt=true`, **alle 9 Dateien maschinell byte-gleich** mit Commit `86482bd`.
- **Rechte:** unverändert.
- **Rollback/Wiederherstellung:** Version 23 aus Commit `9fe7be6` erneut deployen; separat freizugeben. Vor einem Rückbau der Datenbank (DB-MIG-2026-E24-4B2) zwingend nötig, weil Version 24 die neuen Spalten liest.

### SUPA-2026-023 – E24 Paket 4b-2: Edge Function `create-backup-package` in DEV aktualisiert (Version 9)

- **Datum/Uhrzeit (Europe/Berlin):** 15.12.2026.
- **Umgebung:** **DEV**.
- **Supabase-Projektkennung:** pzazqvvoruqnqhcorbwx.
- **Änderungstyp:** Edge Function (Aktualisierung). Zugehörige SQL-Änderung: DB-MIG-2026-E24-4B2 (vorher ausgeführt).
- **Anlass/Zweck:** E24 Paket 4b-2. Neue Backups enthalten im Wechselprotokoll zusätzlich die Kopie der Spieler-IDs (`from_player_id_snapshot`, `to_player_id_snapshot`). Damit erkennt die Wiederherstellung einen Spieler auch dann eindeutig, wenn er nach dem Wechsel gelöscht wurde. Backup-Format bleibt 2. Beschreibung: `docs/e24-paket-4b2/README.md`.
- **Betroffene Funktion:** create-backup-package (ID `06b1e275-cb56-4dd5-83c1-17d19183a75f`).
- **Vorheriger Zustand:** Version 8, ACTIVE, `verify_jwt=true`, ezbr_sha256 `3fb9b3790e10fbbf2fa115092deb2aeac18546c2e5ab846afe34d0bcfbb81cec`. Vor dem Deploy zurückgelesen: alle 3 Dateien byte-gleich mit Commit `b289c4d`.
- **Neuer Zustand:** Version 9, ACTIVE, `verify_jwt=true` (unverändert), ezbr_sha256 `7553e25eba9c33b2c6d38761c5dfe08afaca593b1fef42203b196ce44de685d5`.
- **Freigabe:** Nutzer am 14.12.2026: „JA“ zum Deploy der Backup-Funktion in DEV (vorher lesen, deployen, zurücklesen).
- **Ausführungsweg:** Supabase-MCP `deploy_edge_function` mit den 3 Dateien der Funktion. Geändert ist nur `transfer-export-contract.ts` (md5 `b618526384173caaf052698aefbe5e64`, `TRANSFER_SELECT` um die zwei Kopie-Spalten erweitert); `index.ts` und `audit-export-contract.ts` sind unverändert. Die `_test.ts`-Dateien werden nicht deployt.
- **Quellpfad und Commit-SHA:** `supabase/functions/create-backup-package/` auf `develop`, Commit `c92e06c` (bis `befe6e7` unverändert; CI: AP-BR02 Backup Export Contract Check 49384843004 success).
- **Verifikation:** Per `get_edge_function` zurückgelesen: Version 9, ACTIVE, `verify_jwt=true`, **alle 3 Dateien maschinell byte-gleich** mit Commit `befe6e7`.
- **Rechte:** unverändert.
- **Rollback/Wiederherstellung:** Version 8 aus Commit `b289c4d` erneut deployen; separat freizugeben. Vor einem Rückbau der Datenbank (DB-MIG-2026-E24-4B2) zwingend nötig, weil Version 9 die neuen Spalten liest.

### SUPA-2026-024 – E24 PROD-Release R5.1: Edge Function `ap-br02-restore-preview` in PROD aktualisiert (Version 3)

- **Datum/Uhrzeit (Europe/Berlin):** 15.12.2026.
- **Umgebung:** **PROD**.
- **Supabase-Projektkennung:** qdugtpzgefpswnnqbusd.
- **Änderungstyp:** Edge Function (Aktualisierung). Zugehörige SQL-Änderungen: DB-MIG-2026-E24-4B1-PROD und DB-MIG-2026-E24-4B2-PROD (vorher in R4 ausgeführt).
- **Anlass/Zweck:** PROD-Release E24 Pakete 2–4 (`docs/prod-release/E24_PAKET_2_BIS_4_UND_IMG_SEC_04_PROD_RELEASE_PREPARATION_2026-12-15.md`, Schritt R5.1). Die Vorschau bekommt den DEV-Stand von Paket 4a, 4b-1 und 4b-2 (Backup-Format 1 und 2, Einträge nach einem Mannschaftswechsel überspringen, Wechselprotokoll und Zeiträume übernehmen).
- **Betroffene Funktion:** ap-br02-restore-preview (ID `4514374d-a95a-4f01-a955-038088c463d6`).
- **Vorheriger Zustand:** Version 1, ACTIVE, `verify_jwt=true`, ezbr_sha256 `467e82a75a2a8e4d452c097ddbfc1cbadb121a2c0d700cad8fac4806056db650`. Vor dem Deploy zurückgelesen: alle 9 Dateien byte-gleich mit Commit `f61d5ae`.
- **Zwischenstand Version 2 (verworfen):** Erster Deploy, ezbr_sha256 `dbc579ff82c620e891de458d4b20728f3ac3c48de851e513fed91c7904840743`. Beim Zurücklesen waren 8 von 9 Dateien byte-gleich; in `restore-preview-contract.js` Zeile 230 enthielt der hochgeladene Text einen Abschreibfehler (`code: "BACKUP_TABLE_MISSING" === "" ? "" : "BACKUP_TEAM_OR_FOREIGN_KEY_SCOPE_INVALID"` statt `code: "BACKUP_TEAM_OR_FOREIGN_KEY_SCOPE_INVALID"`). Ohne Auswirkung auf das Verhalten (gleicher Fehlercode), aber nicht byte-gleich. Mit gesonderter Freigabe sofort durch Version 3 ersetzt.
- **Neuer Zustand:** Version 3, ACTIVE, `verify_jwt=true` (unverändert), ezbr_sha256 `3b8c9dd33fcb1d12f0d2a24b40612420ece981dd698884e9c8c20f483a6195f3`.
- **Freigabe:** Nutzer am 15.12.2026: „Ja“ zu R5.1 (vorher lesen, deployen, zurücklesen); „Ja“ zum Korrektur-Deploy (Version 3).
- **Ausführungsweg:** Supabase-MCP `deploy_edge_function` mit den 9 Dateien der Funktion. Gegenüber PROD Version 1 geändert: `index.ts` (md5 `4b0730787f88ae67dfa1a8472fefa534`), `restore-planner.js` (md5 `4c6f3c0d8da84dd1caec5c1f874a54be`), `restore-row-plan.js` (md5 `8731a3402686c2a5ffa3b726bfa69153`); die übrigen 6 Dateien unverändert. `restore-apply-contract.ts` und die `_test.ts`-Dateien werden nicht deployt.
- **Quellpfad und Commit-SHA:** `supabase/functions/ap-br02-restore-preview/` auf `develop`, Stand `86482bd` (bis `2bedc7f` unverändert; entspricht DEV Version 24).
- **Verifikation:** Per `get_edge_function` zurückgelesen: Version 3, ACTIVE, `verify_jwt=true`, **alle 9 Dateien maschinell byte-gleich** mit `develop` (Commit `2bedc7f`).
- **Rechte:** unverändert.
- **Rollback/Wiederherstellung:** Version 1 aus Commit `f61d5ae` erneut deployen (Sicherung der 9 Dateien auch vor dem Deploy zurückgelesen); separat freizugeben. Vor einem Rückbau der Datenbank (4b-2) zwingend nötig, weil Version 3 die neuen Spalten liest.

### SUPA-2026-025 – E24 PROD-Release R5.2: Edge Function `create-backup-package` in PROD aktualisiert (Version 2)

- **Datum/Uhrzeit (Europe/Berlin):** 15.12.2026.
- **Umgebung:** **PROD**.
- **Supabase-Projektkennung:** qdugtpzgefpswnnqbusd.
- **Änderungstyp:** Edge Function (Aktualisierung). Zugehörige SQL-Änderungen: DB-MIG-2026-E24-2A-PROD (Tabellen) und DB-MIG-2026-E24-4B2-PROD (Kopie-Spalten), beide vorher in R4 ausgeführt.
- **Anlass/Zweck:** PROD-Release E24 Pakete 2–4, Schritt R5.2. Neue Backups haben Format 2: Sie enthalten zusätzlich die Mannschaftszeiträume der Spieler und das Wechselprotokoll (mit Kopie der Spieler-IDs).
- **Betroffene Funktion:** create-backup-package (ID `08b43c73-3760-41fc-b9a8-a83673cd3864`).
- **Vorheriger Zustand:** Version 1, ACTIVE, `verify_jwt=true`, ezbr_sha256 `d33dda34d0f3eade053d084c0f24e208bf6fae6211f9170e226d1ed54ca48ca8`. Vor dem Deploy zurückgelesen: beide Dateien (`index.ts`, `audit-export-contract.ts`) byte-gleich mit Commit `3d533cd`.
- **Neuer Zustand:** Version 2, ACTIVE, `verify_jwt=true` (unverändert), ezbr_sha256 `9bd73b4fed19ed0e716c5a224cb2d0b357e58b2d00a3e1085db2271620dbee40`.
- **Freigabe:** Nutzer am 15.12.2026: „Ja“ zu R5.2 (vorher lesen, deployen, zurücklesen).
- **Ausführungsweg:** Supabase-MCP `deploy_edge_function` mit 3 Dateien: `index.ts` (geändert, md5 `f837bb56d16e5da8e9625531424b52cd`), `audit-export-contract.ts` (unverändert, md5 `58752ae25f768ea5ddf15067b37e919c`), `transfer-export-contract.ts` (neu, md5 `b618526384173caaf052698aefbe5e64`). Die `_test.ts`-Dateien werden nicht deployt.
- **Quellpfad und Commit-SHA:** `supabase/functions/create-backup-package/` auf `develop`, Stand `c92e06c` (bis `0fe1985` unverändert; entspricht DEV Version 9).
- **Verifikation:** Per `get_edge_function` zurückgelesen: Version 2, ACTIVE, `verify_jwt=true`, **alle 3 Dateien maschinell byte-gleich** mit `develop` (Commit `0fe1985`).
- **Rechte:** unverändert.
- **Rollback/Wiederherstellung:** Version 1 aus Commit `3d533cd` erneut deployen (2 Dateien); separat freizugeben. Vor einem Rückbau der Datenbank (4b-2 bzw. 2a) zwingend nötig, weil Version 2 die neuen Tabellen und Spalten liest.

### SUPA-2026-026 – E24 PROD-Release R5.3: Edge Function `e24-move-player-photo` in PROD neu angelegt (Version 1)

- **Datum/Uhrzeit (Europe/Berlin):** 15.12.2026.
- **Umgebung:** **PROD**.
- **Supabase-Projektkennung:** qdugtpzgefpswnnqbusd.
- **Änderungstyp:** Edge Function (Neuanlage). Kein SQL, keine Daten-, Tabellen-, RLS- oder Storage-Regeländerung. Nutzt die in R4 angelegte Tabelle `player_team_transfers` (DB-MIG-2026-E24-2A-PROD).
- **Anlass/Zweck:** PROD-Release E24 Pakete 2–4, Schritt R5.3. Das Foto eines Spielers geht beim Mannschaftswechsel mit (Entscheidung T-06), ohne Doppelablage. Bis R8 ohne Wirkung für Nutzer, weil Wechsel in PROD noch ausgeschaltet sind.
- **Betroffene Funktion:** e24-move-player-photo (PROD-ID `80784c6d-5e0d-457f-83a0-c05dd91bea87`).
- **Vorheriger Zustand:** nicht vorhanden (vor dem Deploy per `list_edge_functions` geprüft).
- **Neuer Zustand:** Version 1, ACTIVE, `verify_jwt=true`, ezbr_sha256 `f1e6e568e3ae0f3418b5b7a7bd26088f7bb396a91b7d271ac0e569dd960f4bea`.
- **Freigabe:** Nutzer am 15.12.2026: „Ja“ zu R5.3 (Foto-Dienst in PROD neu anlegen und zurücklesen).
- **Ausführungsweg:** Supabase-MCP `deploy_edge_function` mit 2 Dateien: `index.ts` (md5 `eca38429af14c1acc83333df22fd7621`) und `photo-move-plan.ts` (md5 `eb223b52da4a4099a89b0b10b65b0396`). Die Testdatei `photo-move-plan_test.ts` wird nicht deployt.
- **Quellpfad und Commit-SHA:** `supabase/functions/e24-move-player-photo/` auf `develop`, Stand `4c1ab36` (bis `2c817ae` unverändert; gleiche md5 wie DEV Version 1, SUPA-2026-018).
- **Verifikation:** Per `get_edge_function` zurückgelesen: Version 1, ACTIVE, `verify_jwt=true`, **beide Dateien maschinell byte-gleich** mit `develop` (Commit `2c817ae`).
- **Rechte:** Dienstrechte nur innerhalb des Dienstes; Aufruf nur angemeldet; Wirkung nur, wenn der Aufrufer `can_manage_club_context` für den Verein des Wechsels erfüllt und der heutige Stand noch dem Wechsel entspricht.
- **Rollback/Wiederherstellung:** Funktion in PROD löschen; separat freizugeben. Ohne Auswirkung auf Daten; die App zeigt dann nach einem Wechsel den Hinweis „Das Foto wurde nicht übernommen“.

### SUPA-2026-036 – E21 Zeitplan: Edge Function `e21-weekly-check` in PROD neu angelegt (Version 1)

- **Hinweis zur Nummer:** Ursprünglich als SUPA-2026-034 eingetragen. Diese Nummer war doppelt vergeben (auch E04 Paket 7a DEV). Am 25.12.2026 auf Anweisung des Product Owners in SUPA-2026-036 umbenannt; der Inhalt ist unverändert.

- **Datum/Uhrzeit (Europe/Berlin):** 24.12.2026.
- **Umgebung:** **PROD**, Projekt `qdugtpzgefpswnnqbusd`.
- **Änderungstyp:** Edge Function, Neuanlage.
- **Plan:** `docs/prod-release/E21_WOCHENPRUEFUNG_PROD_RELEASE_PLAN_2026-12-23.md`, Schritt R5.
- **Zugehörige SQL-Änderung:** DB-MIG-2026-E21-WOCHE-PROD (Ledger `20261224191254`).
- **Anlass/Zweck:** Wochenprüfung der Löschfristen. Sie zählt nur und löscht nichts.
- **Betroffene Funktion:** e21-weekly-check, PROD-ID `2b0ed7bd-cbb0-4c91-bf84-77e47c83d456`.
- **Vorheriger Zustand:** nicht vorhanden.
- **Neuer Zustand:** Version 1, ACTIVE, **`verify_jwt=false`**, ezbr_sha256 `5335ce7f4d562314be8b9a5b1f223485be75158a6bedb510b7f2ca81d791da9c` (gleich wie DEV, SUPA-2026-033).
  - Der Schlüssel `E21_WEEKLY_CHECK_SECRET` ist in PROD **noch nicht hinterlegt**. Bis dahin wird jeder Aufruf abgewiesen (401).
- **Freigabe:** Nutzer am 24.12.2026 mit „Ja“ auf die Frage, ob die Edge Function `e21-weekly-check` in PROD bereitgestellt und danach mit Git verglichen werden darf.
- **Ausführungsweg:** Supabase-MCP `deploy_edge_function` mit 2 Dateien:
  - `index.ts`
  - `weekly-check-logic.ts`
- **Quellpfad:** `supabase/functions/e21-weekly-check/` auf `develop`, Dateien unverändert seit SUPA-2026-033.
- **Verifikation:** Mit `get_edge_function` zurückgelesen: Version 1, ACTIVE, `verify_jwt=false`. **Beide Dateien sind maschinell bytegleich** mit `develop`:
  - `index.ts`: md5 `fceba232…`
  - `weekly-check-logic.ts`: md5 `e992344a…`
- **Rollback/Wiederherstellung:** Funktion im Dashboard löschen oder Schlüssel entfernen; dann wird jeder Aufruf abgewiesen (401). Beides nur nach eigener Freigabe.

### SUPA-2026-035 – E04 Paket 7a: Edge Function `ap-br02-restore-preview` in PROD aktualisiert (Version 6)

- **Hinweis zur Nummer:** am 22.12.2026 zunächst als SUPA-2026-033 eingetragen; am 23.12.2026 umnummeriert, weil SUPA-2026-033 parallel auch für E21 vergeben wurde. Inhalt unverändert.

- **Datum/Uhrzeit (Europe/Berlin):** 22.12.2026.
- **Umgebung:** **PROD**.
- **Supabase-Projektkennung:** qdugtpzgefpswnnqbusd.
- **Änderungstyp:** Edge Function (Aktualisierung). Keine SQL-Änderung. Release-Schritt P2 aus `docs/prod-release/E04_PAKET_7A_PROD_RELEASE_PLAN_2026-12-22.md`.
- **Anlass/Zweck:** wie SUPA-2026-034 (DEV), R-22. Ohne Wirkung, solange in PROD kein Verein überführt ist (T-13).
- **Betroffene Funktion:** ap-br02-restore-preview (ID `4514374d-a95a-4f01-a955-038088c463d6`).
- **Vorheriger Zustand:** Version 5, ACTIVE, `verify_jwt=true`, ezbr_sha256 `d4500df3579dd263c73b1fd9b147be004363e98b12a988992c9da5a0e69e377e`; unmittelbar vor dem Deploy zurückgelesen: alle 10 Dateien byte-gleich mit Commit `444c4ba` (= Inhalt Version 4, SUPA-2026-028). **Version 5 ist hier nicht dokumentiert** (wie DEV 26/27, ohne inhaltliche Änderung).
- **Neuer Zustand:** Version 6, ACTIVE, `verify_jwt=true`, ezbr_sha256 `917521899198c6578caf71e2d4e3b74dc7785ec21e95c9a1b6672fae8200ba89` (gleich DEV Version 28).
- **Freigabe:** Nutzer am 22.12.2026: „Ja“ zu „Darf ich die Edge Function „ap-br02-restore-preview“ in PROD jetzt noch einmal lesen, die neue Fassung einspielen und danach zurücklesen und vergleichen?“.
- **Ausführungsweg:** Supabase-MCP `deploy_edge_function` mit denselben 11 Dateien wie in DEV (SUPA-2026-034). Testdateien und `restore-apply-contract.ts` werden nicht bereitgestellt.
- **Quellpfad und Commit-SHA:** `supabase/functions/ap-br02-restore-preview/` auf `develop`, Commit `4099a60` (Funktionsordner bis `3514c94` unverändert).
- **Verifikation:** Per `get_edge_function` zurückgelesen: Version 6, ACTIVE, `verify_jwt=true`, **alle 11 Dateien maschinell byte-gleich** mit `4099a60`.
- **Rollback/Wiederherstellung:** Die 10 Dateien aus Commit `444c4ba` erneut bereitstellen; separat freizugeben. Ohne Auswirkung auf Daten.
- **Zugehörige DB-Migrationen:** nicht zutreffend.

### SUPA-2026-033 – E21 Zeitplan: Edge Function `e21-weekly-check` in DEV neu angelegt (Version 1)

- **Datum/Uhrzeit (Europe/Berlin):** 23.12.2026.
- **Umgebung:** **DEV**.
- **Supabase-Projektkennung:** pzazqvvoruqnqhcorbwx.
- **Änderungstyp:** Edge Function (Neuanlage). Zugehörige SQL-Änderung: DB-MIG-2026-E21-WOCHE (vorher ausgeführt, Ledger `20261223145646`).
- **Anlass/Zweck:** Wochenprüfung der Löschfristen. Sie zählt nur und löscht nichts. Der Start erfolgt nur von außen über den GitHub-Ablauf „E21 Wochenprüfung“. Beschreibung: `docs/e21-loeschfristen/zeitplan/README.md`.
- **Betroffene Funktion:** e21-weekly-check (DEV-ID `583c61ed-f5f9-4c9b-adcc-6415461bcadf`).
- **Vorheriger Zustand:** nicht vorhanden.
- **Neuer Zustand:** Version 1, ACTIVE, **`verify_jwt=false`**, ezbr_sha256 `5335ce7f4d562314be8b9a5b1f223485be75158a6bedb510b7f2ca81d791da9c`.
  - Schutz allein über den eigenen Schlüssel `E21_WEEKLY_CHECK_SECRET` im Kopf `x-e21-retention-secret`, mindestens 32 Zeichen.
  - **Der Schlüssel ist noch nicht hinterlegt; bis dahin lehnt die Funktion jeden Aufruf ab (401).**
- **Freigabe:** Nutzer am 23.12.2026: „Ja“ zu „Soll ich die Edge Function `e21-weekly-check` in DEV bereitstellen und danach mit Git vergleichen?“.
- **Ausführungsweg:** Supabase-MCP `deploy_edge_function` mit 2 Dateien (`index.ts`, `weekly-check-logic.ts`). Die Testdatei wird nicht deployt.
- **Quellpfad und Commit-SHA:** `supabase/functions/e21-weekly-check/` auf `develop`, Commit `22495eb` (CI grün, Lauf 51355484109).
- **Verifikation:** Per `get_edge_function` zurückgelesen: Version 1, ACTIVE, `verify_jwt=false`. **Beide Dateien sind maschinell byte-gleich** mit `develop` (md5 `fceba232…` bzw. `e992344a…`).
- **Rollback/Wiederherstellung:** Funktion im Dashboard löschen oder Schlüssel entfernen (dann 401). Das muss separat freigegeben werden.

### SUPA-2026-034 – E04 Paket 7a: Edge Function `ap-br02-restore-preview` in DEV aktualisiert (Version 28)

- **Hinweis zur Nummer:** am 22.12.2026 zunächst als SUPA-2026-032 eingetragen; am 23.12.2026 umnummeriert, weil SUPA-2026-032 parallel auch für E21 vergeben wurde. Inhalt unverändert.

- **Datum/Uhrzeit (Europe/Berlin):** 22.12.2026, ca. 15:15.
- **Umgebung:** **DEV**.
- **Supabase-Projektkennung:** pzazqvvoruqnqhcorbwx.
- **Änderungstyp:** Edge Function (Aktualisierung). Keine SQL-Änderung.
- **Anlass/Zweck:** R-22 (Technikkonzept Paket 3, Abschnitt 2): In Vereinen, deren Saisons im Vereinsbereich verwaltet werden, legt eine Wiederherstellung keine Saison an und ändert keine. Termine ohne offene Vereinssaison für ihr Datum, in einer abgeschlossenen Saison oder mit Wechsel in eine andere Saison werden samt allem, was daran hängt, nicht übernommen; die Vorschau zeigt das an (`e04_season_filter`).
- **Betroffene Funktion:** ap-br02-restore-preview (DEV-ID `8b92c4d8-a6d9-4823-bef5-a74a7648e848`).
- **Vorheriger Zustand:** Version 27, ACTIVE, `verify_jwt=true`, ezbr_sha256 `d4500df3579dd263c73b1fd9b147be004363e98b12a988992c9da5a0e69e377e`; alle 10 Dateien inhaltsgleich mit Commit `444c4ba` (Stand Version 25). **Versionen 26 und 27 sind hier nicht dokumentiert** (vermutlich aus einem parallelen Chat, ohne inhaltliche Änderung).
- **Neuer Zustand:** Version 28, ACTIVE, `verify_jwt=true`, ezbr_sha256 `917521899198c6578caf71e2d4e3b74dc7785ec21e95c9a1b6672fae8200ba89`.
- **Freigabe:** Nutzer am 22.12.2026: „Ja“ zur Bereitstellung in DEV mit Rücklesen und „Ja“ zu Option A (trotz Version 27 fortfahren und hier vermerken).
- **Ausführungsweg:** Supabase-MCP `deploy_edge_function` mit 11 Dateien; geändert `index.ts` (md5 `c59a970fc818d092509fd55dbd44c745`), neu `restore-e04-season-filter.js` (md5 `b467b4790c708a078c583644807ec6cd`), übrige 9 unverändert. Testdateien und `restore-apply-contract.ts` werden nicht bereitgestellt.
- **Quellpfad und Commit-SHA:** `supabase/functions/ap-br02-restore-preview/` auf `develop`, Commit `4099a60` (CI grün: „AP-BR02 Preview Handler Check“).
- **Verifikation:** Per `get_edge_function` zurückgelesen: Version 28, ACTIVE, `verify_jwt=true`, **alle 11 Dateien maschinell byte-gleich** mit `4099a60`. Fachlicher Nachweis steht noch aus (Praxistest mit IR).
- **Rollback/Wiederherstellung:** Die 10 Dateien aus Commit `444c4ba` erneut bereitstellen; separat freizugeben. Ohne Auswirkung auf Daten.
- **Zugehörige DB-Migrationen:** nicht zutreffend.
- **PROD-Gegenstück:** nicht ausgeführt; gesondert freizugeben (T-13: vor der ersten Überführung in PROD).

### SUPA-2026-032 – E21 L7: Edge Function `e21-retention-accounts` in PROD neu angelegt (Version 1)

- **Datum/Uhrzeit (Europe/Berlin):** 22.12.2026.
- **Umgebung:** **PROD**.
- **Supabase-Projektkennung:** qdugtpzgefpswnnqbusd.
- **Änderungstyp:** Edge Function (Neuanlage). Die zugehörige SQL-Änderung ist DB-MIG-2026-E21-L7-PROD (vorher ausgeführt, Ledger `20261222205322`). Das ist Release-Schritt R5 aus `docs/prod-release/E21_L7_PROD_RELEASE_PLAN_2026-12-22.md`.
- **Anlass/Zweck:** wie SUPA-2026-031 (DEV), jetzt für PROD.
- **Betroffene Funktion:** e21-retention-accounts (PROD-ID `c35469de-3397-4341-ba5c-969fff9ff7f4`).
- **Vorheriger Zustand:** nicht vorhanden.
- **Neuer Zustand:** Version 1, ACTIVE, **`verify_jwt=false`**, ezbr_sha256 `d929448401c8179fd7e63fb5be27761e57987aa3cde2db78cddaf6312bc8e18d` (gleich wie DEV).
  - **Der Schlüssel `E21_RETENTION_ACCOUNTS_SECRET` ist in PROD noch nicht hinterlegt.** Bis dahin lehnt die Funktion jeden Aufruf ab (401).
- **Freigabe:** Nutzer am 22.12.2026: „Ja“ zu „Soll ich die Edge Function `e21-retention-accounts` in PROD bereitstellen und danach mit Git vergleichen?“.
- **Ausführungsweg:** Supabase-MCP `deploy_edge_function` mit 2 Dateien (`index.ts`, `retention-accounts-logic.ts`). Die Testdatei wird nicht deployt.
- **Quellpfad und Commit-SHA:** `supabase/functions/e21-retention-accounts/` auf `develop`, Commit `3153bf4` (unverändert seit DEV).
- **Verifikation:** Per `get_edge_function` zurückgelesen: Version 1, ACTIVE, `verify_jwt=false`. **Beide Dateien sind maschinell byte-gleich** mit `develop` (md5 `175c9c66…` bzw. `5330cc65…`).
- **Rollback/Wiederherstellung:** Funktion im Dashboard löschen oder Schlüssel entfernen (dann 401). Das muss separat freigegeben werden. Vor einem Rückbau der Datenbank (DB-MIG-2026-E21-L7-PROD) ist es zwingend.

### SUPA-2026-031 – E21 L7: Edge Function `e21-retention-accounts` in DEV neu angelegt (Version 1)

- **Datum/Uhrzeit (Europe/Berlin):** 21.12.2026.
- **Umgebung:** **DEV**.
- **Supabase-Projektkennung:** pzazqvvoruqnqhcorbwx.
- **Änderungstyp:** Edge Function (Neuanlage). Zugehörige SQL-Änderung: DB-MIG-2026-E21-L7 (vorher ausgeführt, Ledger `20261221201312`).
- **Anlass/Zweck:** Fristgerechtes Löschen von Benutzerkonten samt Profilbildern (`profile-avatars`) nach D07; Start nur von außen über den GitHub-Ablauf „E21 Kontolauf“ (L7-F7). Beschreibung: `docs/e21-loeschfristen/l7/README.md`.
- **Betroffene Funktion:** e21-retention-accounts (DEV-ID `47029a35-a00e-4dcd-a52f-bf39674aca62`).
- **Vorheriger Zustand:** nicht vorhanden.
- **Neuer Zustand:** Version 1, ACTIVE, **`verify_jwt=false`** (Schutz allein über den eigenen Schlüssel `E21_RETENTION_ACCOUNTS_SECRET` im Kopf `x-e21-retention-secret`, mindestens 32 Zeichen), ezbr_sha256 `d929448401c8179fd7e63fb5be27761e57987aa3cde2db78cddaf6312bc8e18d`. **Schlüssel noch nicht hinterlegt; bis dahin lehnt die Funktion jeden Aufruf ab (401).**
- **Freigabe:** Nutzer am 21.12.2026: „Ja“ zu „Darf ich die Edge Function „e21-retention-accounts“ in DEV bereitstellen und danach die bereitgestellte Fassung zurücklesen und vergleichen?“.
- **Ausführungsweg:** Supabase-MCP `deploy_edge_function` mit 2 Dateien (`index.ts`, `retention-accounts-logic.ts`); die Testdatei wird nicht deployt.
- **Quellpfad und Commit-SHA:** `supabase/functions/e21-retention-accounts/` auf `develop`, Commit `3153bf4` (CI grün, Lauf 50887684335).
- **Verifikation:** Per `get_edge_function` zurückgelesen: Version 1, ACTIVE, `verify_jwt=false`, **beide Dateien maschinell byte-gleich** mit `develop` (md5 `175c9c66…` bzw. `5330cc65…`).
- **Rollback/Wiederherstellung:** Funktion im Dashboard löschen oder Schlüssel entfernen (dann 401); separat freizugeben. Vor einem Rückbau der Datenbank (DB-MIG-2026-E21-L7) zwingend.

### SUPA-2026-030 – E21 L6a: Edge Function `e21-retention-photos` in PROD neu angelegt (Version 1)

- **Datum/Uhrzeit (Europe/Berlin):** 21.12.2026.
- **Umgebung:** **PROD**.
- **Supabase-Projektkennung:** qdugtpzgefpswnnqbusd.
- **Änderungstyp:** Edge Function (Neuanlage). Zugehörige SQL-Änderung: DB-MIG-2026-E21-L6a-PROD (vorher ausgeführt, Ledger `20261221175223`). Release-Schritt R5 aus `docs/prod-release/E21_L6A_PROD_RELEASE_PLAN_2026-12-21.md`.
- **Anlass/Zweck:** wie SUPA-2026-029 (DEV), jetzt für PROD.
- **Betroffene Funktion:** e21-retention-photos (PROD-ID `697c2037-505a-4b84-9378-d8b657a41e0b`).
- **Vorheriger Zustand:** nicht vorhanden.
- **Neuer Zustand:** Version 1, ACTIVE, **`verify_jwt=false`**, ezbr_sha256 `66887e2157c37d8c7b5c9f4c155d52c5ba730bb726501463f3214e011b4dd712`. **Schlüssel `E21_RETENTION_SECRET` in PROD noch nicht hinterlegt; bis dahin lehnt die Funktion jeden Aufruf ab (401).**
- **Freigabe:** Nutzer am 21.12.2026: „Ja“ zu „Darf ich die Edge Function „e21-retention-photos“ in PROD bereitstellen und danach die bereitgestellte Fassung zurücklesen und vergleichen?“.
- **Ausführungsweg:** Supabase-MCP `deploy_edge_function` mit 2 Dateien (`index.ts`, `retention-photos-logic.ts`); die Testdatei wird nicht deployt.
- **Quellpfad und Commit-SHA:** `supabase/functions/e21-retention-photos/` auf `develop` (unverändert seit Commit `0511726`; Stand beim Deploy `16e0836`).
- **Verifikation:** Per `get_edge_function` zurückgelesen: Version 1, ACTIVE, `verify_jwt=false`, **beide Dateien maschinell byte-gleich** mit `develop` (md5 `314e634e…` bzw. `4dbdc0ab…`) und damit gleich DEV.
- **Rollback/Wiederherstellung:** Funktion im Dashboard löschen oder Schlüssel entfernen (dann 401); separat freizugeben.

### SUPA-2026-029 – E21 L6a: Edge Function `e21-retention-photos` in DEV neu angelegt (Version 1)

- **Datum/Uhrzeit (Europe/Berlin):** 21.12.2026.
- **Umgebung:** **DEV**.
- **Supabase-Projektkennung:** pzazqvvoruqnqhcorbwx.
- **Änderungstyp:** Edge Function (Neuanlage). Zugehörige SQL-Änderung: DB-MIG-2026-E21-L6a (vorher ausgeführt, Ledger `20261221113229`).
- **Anlass/Zweck:** Fristgerechtes Löschen von Spielerfotos (Dateien in `player-photos`) nach D07; Start nur von außen über den GitHub-Ablauf „E21 Fotolauf“ (L6a-F7). Beschreibung: `docs/e21-loeschfristen/l6a/README.md`.
- **Betroffene Funktion:** e21-retention-photos (DEV-ID `ce2031df-f88e-41aa-8dc7-aec66dfb7382`).
- **Vorheriger Zustand:** nicht vorhanden.
- **Neuer Zustand:** Version 1, ACTIVE, **`verify_jwt=false`** (Schutz allein über den Schlüssel `E21_RETENTION_SECRET` im Kopf `x-e21-retention-secret`, mindestens 32 Zeichen, Vergleich in konstanter Zeit), ezbr_sha256 `664cd84ce0069d95660241bb643323ae239abb8e4e9802fbb4bebe6f573ef93f`. **Der Schlüssel ist noch nicht hinterlegt; bis dahin lehnt die Funktion jeden Aufruf ab (401).**
- **Freigabe:** Nutzer am 21.12.2026: „Ja“ zu „Darf ich die Server-Funktion `e21-retention-photos` in DEV bereitstellen und danach zurücklesen?“.
- **Ausführungsweg:** Supabase-MCP `deploy_edge_function` mit 2 Dateien (`index.ts`, `retention-photos-logic.ts`); die Testdatei wird nicht deployt.
- **Quellpfad und Commit-SHA:** `supabase/functions/e21-retention-photos/` auf `develop`, Commit `0511726` (CI grün, Lauf 50747995405).
- **Verifikation:** Per `get_edge_function` zurückgelesen: Version 1, ACTIVE, `verify_jwt=false`, **beide Dateien maschinell byte-gleich** mit `develop` (md5 `314e634e…` bzw. `4dbdc0ab…`).
- **Rechte:** Die Funktion nutzt `service_role` nur für `public.e21_l6a_photo_plan`/`_finish` und das Löschen in `player-photos`.
- **Rollback/Wiederherstellung:** Funktion im Dashboard löschen oder Schlüssel entfernen (dann 401); separat freizugeben. Vor einem Rückbau der Datenbank (DB-MIG-2026-E21-L6a) zwingend.

### SUPA-2026-028 – E21 L3: Edge Function `ap-br02-restore-preview` in PROD aktualisiert (Version 4)

- **Datum/Uhrzeit (Europe/Berlin):** 20.12.2026.
- **Umgebung:** **PROD**.
- **Supabase-Projektkennung:** qdugtpzgefpswnnqbusd.
- **Änderungstyp:** Edge Function (Aktualisierung). Zugehörige SQL-Änderung: DB-MIG-2026-E21-L3-PROD (vorher ausgeführt, Ledger `20261220175144`). Release-Schritt R5 aus `docs/prod-release/E21_L3_PROD_RELEASE_PLAN_2026-12-20.md`.
- **Anlass/Zweck:** wie SUPA-2026-027 (DEV): Nach Ablauf der Löschfrist gelöschte Einträge kommen mit einer Wiederherstellung nicht zurück; neues Anzeigefeld `retention_excluded`. Beschreibung: `docs/e21-loeschfristen/l3/README.md`.
- **Betroffene Funktion:** ap-br02-restore-preview (ID `4514374d-a95a-4f01-a955-038088c463d6`).
- **Vorheriger Zustand:** Version 3, ACTIVE, `verify_jwt=true`, ezbr_sha256 `3b8c9dd33fcb1d12f0d2a24b40612420ece981dd698884e9c8c20f483a6195f3`. Vor dem Deploy zurückgelesen: alle 9 Dateien byte-gleich mit Commit `86482bd`.
- **Neuer Zustand:** Version 4, ACTIVE, `verify_jwt=true` (unverändert), ezbr_sha256 `d4500df3579dd263c73b1fd9b147be004363e98b12a988992c9da5a0e69e377e` (gleich DEV Version 25).
- **Freigabe:** Nutzer am 20.12.2026: „Ja“ zu „Darf ich die Vorschau-Funktion in PROD lesen, die neue Fassung einspielen und danach zurücklesen?“.
- **Ausführungsweg:** Supabase-MCP `deploy_edge_function` mit denselben 10 Dateien wie in DEV (SUPA-2026-027). Test- und Spiegeldateien werden nicht deployt.
- **Quellpfad und Commit-SHA:** `supabase/functions/ap-br02-restore-preview/` auf `develop`, Commit `f269a65` (Funktionsdateien seit `d32a5f4` unverändert).
- **Verifikation:** Per `get_edge_function` zurückgelesen: Version 4, ACTIVE, `verify_jwt=true`, **alle 10 Dateien maschinell byte-gleich** mit Commit `f269a65`.
- **Rechte:** unverändert.
- **Rollback/Wiederherstellung:** die 9 Dateien aus Commit `86482bd` erneut deployen (Stand Version 3); separat freizugeben. Vor einem Rückbau der Datenbank (DB-MIG-2026-E21-L3-PROD) zwingend nötig.

### SUPA-2026-027 – E21 L3: Edge Function `ap-br02-restore-preview` in DEV aktualisiert (Version 25)

- **Datum/Uhrzeit (Europe/Berlin):** 20.12.2026.
- **Umgebung:** **DEV**.
- **Supabase-Projektkennung:** pzazqvvoruqnqhcorbwx.
- **Änderungstyp:** Edge Function (Aktualisierung). Zugehörige SQL-Änderung: DB-MIG-2026-E21-L3 (vorher ausgeführt, Ledger `20261220122447`).
- **Anlass/Zweck:** E21 L3 (Entscheidung T05, „Überspringen“). Die Vorschau fragt vor der Planung über `public.e21_restore_deleted_ids` ab, welche Kennungen aus dem Backup nach Ablauf der Löschfrist gelöscht wurden, und entfernt diese Einträge samt allem, was an ihnen hängt. Neues Feld `retention_excluded` (nur Anzahl je Tabelle, nicht Teil der Fingerabdrücke). Schlägt die Abfrage fehl, ist die Vorschau gesperrt (`RETENTION_LOOKUP_FAILED`). Beschreibung: `docs/e21-loeschfristen/l3/README.md`.
- **Betroffene Funktion:** ap-br02-restore-preview (ID `8b92c4d8-a6d9-4823-bef5-a74a7648e848`).
- **Vorheriger Zustand:** Version 24, ACTIVE, `verify_jwt=true`, ezbr_sha256 `6cdf3b78394f3d77efddcf202949c28f8e50c7efe4dbea430ef37672fc114765`. Vor dem Deploy zurückgelesen: alle 9 Dateien byte-gleich mit Commit `86482bd`.
- **Neuer Zustand:** Version 25, ACTIVE, `verify_jwt=true` (unverändert), ezbr_sha256 `d4500df3579dd263c73b1fd9b147be004363e98b12a988992c9da5a0e69e377e`.
- **Freigabe:** Nutzer am 20.12.2026: „Ja“ zu „Darf ich die Vorschau-Funktion in DEV lesen, die neue Fassung einspielen und danach zurücklesen?“.
- **Ausführungsweg:** Supabase-MCP `deploy_edge_function` mit 10 Dateien. Geändert ist `index.ts` (md5 `ccd7fa5f91eae0e27232d513609956ec`), neu ist `restore-retention-filter.js` (md5 `085dd59eda291b3c6c469c66e7e94c3d`); die übrigen 8 Dateien sind unverändert. Test- und Spiegeldateien (`*_test.ts`, `restore-apply-contract.ts`) werden nicht deployt.
- **Quellpfad und Commit-SHA:** `supabase/functions/ap-br02-restore-preview/` auf `develop`, Commit `444c4ba` (Funktionsdateien seit `d32a5f4` unverändert; CI: Deno Lauf 50624276912 success).
- **Verifikation:** Per `get_edge_function` zurückgelesen: Version 25, ACTIVE, `verify_jwt=true`, **alle 10 Dateien maschinell byte-gleich** mit Commit `444c4ba`.
- **Rechte:** unverändert. Die neue Datenbankabfrage ist nur für `service_role` freigegeben.
- **Rollback/Wiederherstellung:** Version 24 aus Commit `86482bd` erneut deployen; separat freizugeben. Vor einem Rückbau der Datenbank (DB-MIG-2026-E21-L3) zwingend nötig, weil Version 25 `e21_restore_deleted_ids` aufruft.

### SUPA-2026-005 – Nachtrag: frühere AP-BR02-Deployments (Verweis, keine Rekonstruktion)

- **Anlass:** Zwischen 29.11. und 06.12.2026 wurden in DEV mehrere AP-BR02-Edge-Function-Deployments ausgeführt, die bisher nur im Handoff `docs/AP_BR02_RESTORE_STATUS_HANDOFF_2026-11-28.md` und nicht in diesem Protokoll erfasst sind. Gemäß Abschnitt 4 werden sie hier nicht rückwirkend als Einzeleinträge rekonstruiert, sondern mit ihrer Belegstelle referenziert.
- **Umgebung:** ausschließlich DEV (pzazqvvoruqnqhcorbwx).
- **`ap-br02-restore-preview` Versionen 1–13:** Belege im Handoff, u. a. Version 3 (Abschnitt „RS04 Fortsetzung“, 28.11.2026), Version 6 (RS05.14, Bundle-SHA `83f9dc58…`), Version 7/8 (RS05.19, Bundle-SHA `ec069c4e…`), Version 9 (erwähnt in RS05.37), Version 11 (RS05.39), Version 12 (RS05.40) und Version 13 (RS05.58, 8/8 Dateien bytegenau verglichen). Nicht jede Zwischenversion ist im Handoff einzeln belegt.
- **`create-backup-package` Versionen 4–6:** Version 5 (Snapshot-Version 17) ist im Handoff belegt. **Version 6** (aktualisiert 06.12.2026, 14:44:36 Europe/Berlin, ezbr_sha256 `213fd1bebb78999ba6c05f232e07e161d3c70fa1b698193d535aab3ee30725b1`, `verify_jwt=true`) ist im Handoff nicht ausdrücklich als Deployment dokumentiert. Am 07.12.2026 read-only zurückgelesen: Der Live-Quelltext enthält die automatische Audit-Kopplung (`normalizeBackupCategories` aus `audit-export-contract.ts`, Commits `b570733`/`d9aeecc`, RS05.55). Ein maschineller Byte-Vergleich mit `develop` wurde für diese Funktion nicht durchgeführt.
- **`create-backup`:** Version 4, ACTIVE; laut Handoff nicht mehr die von der UI genutzte Exportquelle.
- **Grenze:** Freigaben, Uhrzeiten und Ausführungswege dieser früheren Deployments sind nur so belegt, wie es der Handoff ausweist.
