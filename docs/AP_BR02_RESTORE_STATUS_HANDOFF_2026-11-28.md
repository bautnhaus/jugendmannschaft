# AP-BR02 Restore – Status & nächste Umsetzungsschritte

- Aktualisiert: 28.11.2026
- Branch: `develop`
- PROD: unverändert
- Datenbank/Storage: keine Writes in diesem Arbeitsschritt

## Bestätigter Stand

1. `src/backup/restore-planner.js`: Paket-/Manifest-Preflight, feste Tabellen-/Feld-Allowlists, Relations- und Team-Closure-Prüfung sowie deterministische Merge-Vorschau vorhanden.
2. `src/backup/restore-preview-contract.js`: read-only Zielvorschau-Vertrag mit festen Selects und Team-/FK-Scope-Closure vorhanden. Der Vertrag dokumentiert ausdrücklich, dass serverseitige Auth-/Scope-Prüfung VOR Ziel-SELECTs erfolgen muss.
3. `src/backup/restore-operation-contract.js`: reine synthetische Entscheidungshilfe für INSERT / UPDATE_NEWER / KEEP / CONFLICT / BLOCKED. Kein Executor und keine Authentifizierung.
4. DEV-Browser-Test `tests/backup/ap-br02-operation-contract-v1.html`: am 28.11.2026 durch Nutzer mit **11/11 passed** bestätigt. Der Protected-Field-Regressionstest `team_id → blocked` besteht.
5. Statusdokumentation bestätigt in Commit `81a1624`.

## Noch nicht umgesetzt (entscheidende Sicherheitsgrenze)

- Keine echte Restore-Write-Funktion.
- Keine live serverseitig authentifizierte Rollen-/Scope-Gate-Integration in den Restore-Ablauf.
- Keine autorisierte Zielabfrage als zusammenhängender Serverprozess.
- Kein persistenter Restore-Job, keine Transaktions-/Teilfehlerstrategie und kein finaler Commit-Schritt.
- Kein Rollen-/Konflikt-UI mit expliziter Auswahl und Bestätigung.
- Kein Restore mit realen Teamdaten; kein PROD-Restore.

## Nächster sinnvoller Schritt – vor Writes

**AP-BR02-RS03: Rollen- und Scope-Entscheidungsvertrag als reine, synthetische Funktion plus Negativtests – implementiert, Browserbestätigung ausstehend.**

Die Funktion darf ausschließlich trusted serverseitig ermittelte Identität/Rollen/Mitgliedschaften und den vom Nutzer ausdrücklich gewählten Scope entgegennehmen. Manifest-Rollen und clientseitig übermittelte Berechtigungen sind nie Autorität. Die Tests sollen mindestens abdecken:

- Mannschaftsadmin: nur die eigene autorisierte Mannschaft.
- Vereinsadmin: nur den eigenen Verein und nur ausdrücklich ausgewählte, zugehörige Mannschaften/Kategorien.
- Superadmin: nur den ausdrücklich gewählten Verein-/Mannschaftskontext; neutraler globaler Zugriff ohne Kontext wird abgelehnt.
- fehlender oder mehrdeutiger Kontext, nicht zugehörige Team-ID, fremder Club, leere Scope-Auswahl und nicht erlaubte Kategorie: fail-closed.
- Vor jeder Ziel-Datenabfrage muss die serverseitige Prüfung erfolgreich sein.

Implementiert auf develop: `src/backup/restore-scope-contract.js` und `tests/backup/ap-br02-restore-scope-contract-rs03.html` (synthetische Rollen-/Kontextfälle). Der DEV-Browserlauf wurde am 28.11.2026 vom Nutzer mit **11/11 PASS** bestätigt. Die reine Contract-Stufe bleibt ohne Supabase-Verbindung, SQL, Storage-Zugriff oder Writes. Erst nach bestätigten Tests wird die sichere Server-Read-Integration geplant. Write-Executor, Transaktions-/Rollback-Konzept und echte Restore-Praxistests bleiben getrennte spätere Stufen.

## Arbeitsregeln

- Nur `develop`; DEV zuerst.
- Keine SQL-/Schemaänderung ohne gesonderte Freigabe.
- Keine PROD-Änderung ohne gesonderte Freigabe.
- Keine Datenlöschung: Restore V1 bleibt merge/never-delete.
- Vor jeder Zielabfrage: Authentifizierung, Rollen- und Scope-Closure serverseitig.
- Konflikte werden sichtbar und nachvollziehbar gemacht; niemals stillschweigend überschrieben.


## RS03 – Implementierungsnachtrag

- Commit `69d9954`: erste Scope-Contract-Funktion.
- Commit `41b036d`: Superadmin darf einen Mannschafts-Scope nur bei explizit übereinstimmendem, servervalidiertem Teamkontext prüfen; keine implizite globale Auswahl.
- Commit `0d7bede`: Vereinsadmin-Clubscope basiert auf bestätigter Vereinsmitgliedschaft und den serverermittelten Teams dieses Vereins; nicht auf der zufälligen aktiven Trainer-Teammitgliedschaft.
- Commit `42f127b`: Testfall ergänzt, dass ein Vereinsadmin mehrere ausdrücklich ausgewählte Teams innerhalb des eigenen Vereins sichern/restaurieren darf.
- Browser-Testseite: `tests/backup/ap-br02-restore-scope-contract-rs03.html`.
- Erwartung nach DEV-Deploy: alle 11 synthetischen Fälle PASS. Noch keine Serverintegration oder Writes.


## RS03 – DEV-Browsernachweis und nächste Sicherheitsprüfung (28.11.2026)

- Nutzerbestätigung per Screenshot: `tests/backup/ap-br02-restore-scope-contract-rs03.html` zeigt **11/11 passed**.
- Das bestätigt die reine synthetische Scope-Funktion; es bestätigt ausdrücklich noch keine echte Edge-Function-/Supabase-Rollenintegration.
- Code-Audit der bestehenden `supabase/functions/ap-br02-restore-preview/index.ts` und `restore-preview-auth.ts` ergab: Der aktuelle Preview-Endpunkt autorisiert ausschließlich über `is_team_admin(p_team_id)`. Die RS03-Funktion wird dort noch nicht eingebunden. Die bestehenden SQL-Policies/RPCs kennen außerdem den ausgewählten Vereinskontext über `can_manage_club_context(p_club_id)` und Superadmin-Teamkontext über `is_team_admin(p_team_id)`.
- Daher ist **RS04 – serverseitige Rollen-/Scope-Integration in die bestehende read-only Preview** der nächste sinnvolle Schritt. Vor einer Änderung müssen die Auth-Prüfung, der Kontextwechsel (Team/Verein), Club-Zuordnung und Reihenfolge aller Service-Role-Reads im bestehenden Endpoint als zusammenhängender Ablauf abgestimmt werden.
- Ziel-Rollenmatrix RS04: Mannschaftsadmin im autorisierten Team; Vereinsadmin im ausdrücklich ausgewählten Verein und innerhalb dessen Teamzugehörigkeit; Superadmin nur im explizit ausgewählten Team-/Vereinskontext. Jede Ablehnung muss vor dem ersten privilegierten Ziel-SELECT erfolgen.
- RS04 bleibt read-only: kein Restore-Write, keine Storage-Aktion, keine SQL-/Schemaänderung, kein PROD-Deploy. Zuerst synthetische Unit-Tests für Auth-Reihenfolge und alle drei Rollen, danach isolierter DEV-Preview-Praxistest.


## RS04 – serverseitige Preview-Autorisierung integriert (28.11.2026)

- Commits auf `develop`: `bd083f9` (Auth-Gate), `6d14795` (Einbindung in Preview vor Service-Role-Client/Target-SELECT), `d21b676` (synthetische Club-Gate-Tests).
- Der bestehende JWT-Client prüft zuerst `is_team_admin(selected_team_id)`. Für ein ein-Teamiges Club-Backup kann danach `can_manage_club_context(package_club_id)` greifen; bei erfolgreicher Clubprüfung wird die Mannschafts-/Vereinszugehörigkeit über eine RLS-geschützte Abfrage des Nutzerclients verifiziert.
- Erst nach erfolgreichem Gate wird im Handler der Service-Role-Client erstellt und der erste privilegierte Ziel-SELECT ausgeführt. Auth-/Clubfehler sind fail-closed.
- Tests ergänzen Clubadmin-Erlaubnis, Fremdverein-Mannschaft, fehlende Clubberechtigung und Fehler bei RLS-Zuordnungsprüfung. Bestehende Teamadmin-/Auth-Tests bleiben enthalten.
- **Noch offen:** GitHub Actions/Typecheck-Ausführung und DEV-Deployment/Browsertest stehen aus. Diese Codeintegration ist kein bestätigter Laufzeitnachweis.
- Unverändert: keine SQL-/Schemaänderung, keine Storage-Aktion, keine Writes, kein Restore und kein PROD-Deploy.


### RS04 – Scope-Abschlusskorrektur

- Zusätzlich wird bei **jedem Club-Backup** die Team-/Club-Zugehörigkeit mit dem JWT-/RLS-Client geprüft – auch wenn die Teamadmin-RPC bereits erlaubt. Damit kann ein Teamadmin-Grant keine Fremdverein-Mannschaft in einen Club-Paket-Scope hineinziehen.
- Synthetischer Regressionstest ergänzt: Teamgrant + abweichende Clubzugehörigkeit → deny vor Service-Role-Client.
- Aktuelle relevante Folgecommits: `4f08016` (korrekter Auth-Modulpfad), `3ff0ad4` (Club-Paket-Ancestry auch bei Teamgrant), `fd9f236` (Regressionstest). Versehentlich zunächst angelegter Root-Helfer wurde entfernt (`dc2ff77`).
- Lokales Deno ist in der Arbeitsumgebung nicht installiert; Typecheck/Tests können hier nicht lokal behauptet werden. GitHub Actions muss den bestehenden Workflow `AP-BR02 Preview Handler Check` ausführen. Danach erst DEV-Deploy und realer read-only Rollen-Praxistest.


## RS04 – DEV Edge Function Deployment und CI-Nachweis (28.11.2026, abends)

- Verifiziert: GitHub Actions `AP-BR02 Preview Handler Check` Run `46160104934` (Commit `fd9f236`) erfolgreich; Deno-Typecheck, Preview-Contract-Check und synthetische Auth-Tests PASS.
- Verifiziert: GitHub Actions `Deploy DEV` Run `46160131681` (Commit `7d2d61d`) erfolgreich. Dieser Workflow veröffentlicht die Web-App, nicht die Supabase Edge Function.
- Zunächst wurde festgestellt, dass Supabase DEV `ap-br02-restore-preview` noch Version 1 mit altem Teamadmin-only-Code ausführte. Das ist nun behoben.
- Für den Supabase-Bundler wurden die beiden reinen Module `restore-planner.js` und `restore-preview-contract.js` als lokale Edge-Function-Abhängigkeiten unter `supabase/functions/ap-br02-restore-preview/` gespiegelt; `index.ts` importiert diese lokalen Module. Die kanonischen Quellen unter `src/backup/` bleiben unverändert. Das vermeidet unaufgelöste Imports beim Supabase-Bundling.
- Supabase DEV-Projekt `pzazqvvoruqnqhcorbwx`: Edge Function `ap-br02-restore-preview` erfolgreich auf **Version 2** deployed; `verify_jwt=true). Anschließend per `get_edge_function` gegengeprüft: Version 2 aktiv und Bundle enthält `index.ts`, `restore-preview-auth.ts`, `restore-planner.js`, `restore-preview-contract.js`.
- Neueste GitHub-Actions-Nachweise nach dem Vendor-Bundle-Fix: DEV Deploy Run `46189092915` erfolgreich; Preview Handler Check Run `46189092924` erfolgreich (Deno-Typecheck und synthetische Auth-Tests).
- Kein SQL/DDL, keine DB-/Storage-Writes, kein Restore, kein PROD-Deploy.

### Noch erforderlicher RS04-Praxistest

Die automatisierten Tests beweisen den Codepfad, aber noch nicht die tatsächliche Supabase-Rollenintegration. Im DEV-Frontend muss die Restore-Vorschau mit echten, angemeldeten Testkonten geprüft werden:
1. Mannschaftsadmin im eigenen Team: erlaubt.
2. Vereinsadmin im ausdrücklich ausgewählten eigenen Verein / zugehöriger Mannschaft: erlaubt.
3. Vereinsadmin mit Mannschaft eines fremden Vereins: abgelehnt.
4. Superadmin im ausdrücklich gewählten Teamkontext: gemäß `is_team_admin` erlaubt; ohne passenden Kontext abgelehnt.
5. Trainer ohne Adminrecht: abgelehnt.
Für jeden Fall muss die Antwort `write_count=0` enthalten; bei Ablehnung darf kein privilegierter Ziel-Read erfolgen. Bis diese Fälle geprüft sind, bleibt RS04 nicht als Laufzeit-abgenommen markiert. Restore-Write, SQL/RPC-Executor und PROD bleiben gesperrt.


## RS04 Fortsetzung – Konfliktdetails in der Preview (28.11.2026, später Abend)

### Umgesetzt auf develop / DEV
- `src/backup/restore-planner.js` und das Edge-Function-Bundle `supabase/functions/ap-br02-restore-preview/restore-planner.js` liefern jetzt strukturierte Konfliktdetails:
  - Konfliktgrund
  - Identität des Backup-Datensatzes
  - kollidierende Unique-Felder und deren Backup-/Ist-Werte
  - Identität des kollidierenden aktuellen Datensatzes, soweit vorhanden
  - Feldunterschiede bei Datensatzkollisionen.
- DEV-Weboberfläche in `index.html` rendert Konfliktgrund, Identität und Feldwerte je Konflikt.
- Regressionstestdatei `supabase/functions/ap-br02-restore-preview/restore-planner_test.ts` ergänzt; Workflow `.github/workflows/ap-br02-preview-handler-check.yml` führt diese Tests aus.
- Ein erster Testlauf scheiterte an TypeScript-Typannotationen in den Tests. Die Annotationen wurden korrigiert.
- Finaler Workflow-Lauf auf Commit `a9835d9d3dfb51412613d2670bd837fe5ae40eb2`: **success**. Schritte: Edge-Handler Typecheck, Preview-Contract Check, Planner-Konflikttests, synthetische Authorization-Gate-Tests alle erfolgreich.
- Deploy DEV Workflow auf demselben Commit: **success** (Web-App).
- Supabase DEV Edge Function `ap-br02-restore-preview` separat auf Version **3**, Status ACTIVE, `verify_jwt=true` deployed. Projekt `pzazqvvoruqnqhcorbwx`.
- Deployment danach per `get_edge_function` kontrolliert: Bundle enthält `index.ts`, `restore-preview-auth.ts`, `restore-planner.js`, `restore-preview-contract.js`; Planner enthält `conflictIdentity` und `conflictFieldDifferences`. Keine PROD-Funktion deployed.
- Edge Function bleibt SELECT-only; kein Restore-Aufruf und keine Daten-/Storage-/SQL-Schreiboperation.

### Nächster Schritt
1. In DEV mit unverändertem Testbackup eine Vorschau starten.
2. Prüfen, ob Konfliktdetails für `matchday_players` angezeigt werden (Identität über `matchday_id` + `player_id`, Unterschiede z.B. `team_number`).
3. Falls Vorschau weiterhin Konflikte meldet, Screenshot/Details sichern und fachlich klären. Keine Restore-Ausführung.
4. Erst danach restliche Rollen-/Scope-Praxistests durchführen. Club-Admin-Zugriff ist im Handler über `can_manage_club_context` vorgesehen; nur nach positiver Praxisprüfung als bestätigt dokumentieren.

### Sicherheitsstatus
- DEV only.
- Keine SQL-/Schemaänderungen.
- Keine Daten- oder Storage-Schreibzugriffe.
- Kein Restore ausgeführt.
- PROD unverändert.


## RS04 – Vereinsadmin-Praxistest und Konfliktanzeige (29.11.2026)

- Nutzer-Praxistest in DEV mit Vereinsadmin und demselben Mannschaftsbackup vom 27.11.2026 erfolgreich: Paketprüfung erfolgreich; Zielvorschau vollständig (read_only_ready), write_count=0.
- Ergebnis: Ergänzungen 0, Aktualisierungen 0, Beibehalten 655, Konflikte zur Prüfung 2, Never-delete 677, Deletes 0.
- Beide Konflikte liegen in matchday_players. Identität jeweils über matchday_id + player_id; Feldabweichung team_number: Backup null, Zielbestand 2. Der Planner klassifiziert sie als INSERT_ONLY_ID_COLLISION; kein automatisches Überschreiben.
- Damit ist der positive Vereinsadmin-Praxistest für ein Mannschaftsbackup im ausgewählten eigenen Vereins-/Mannschaftskontext bestätigt. Fremdverein-, Trainer- und Superadmin-Negativ-/Positivfälle bleiben separat zu prüfen.
- UI-Darstellung hatte zunächst literale Backslash-n statt Zeilenumbrüche. Auf develop korrigiert in Commit 1f3156944052be1b64e7eedf7a0f436d803da900; Deploy DEV Run 46228718580 erfolgreich. Die Ausgabe verwendet nun echte Zeilenumbrüche im Textinhalt.
- Supabase DEV Edge Function bleibt Version 4 aktiv; keine Änderung an der Edge Function in diesem UI-Fix.
- Keine SQL-/Schemaänderung, keine Daten-/Storage-Writes, kein Restore, kein PROD-Deploy.

### Nächste fachliche Klärung vor einem Konflikt-Auswahl-UI

- src/backup/restore-operation-contract.js ist weiterhin nur ein synthetischer Entscheidungsvertrag, kein Executor. Für matchday_players ist die Tabelle ausdrücklich INSERT-only; team_number ist zudem als geschütztes Feld definiert.
- Deshalb darf die Oberfläche für den konkreten Konflikt nicht einfach „Backup-Wert übernehmen“ anbieten: Das wäre eine Änderung an einem INSERT-only-Datensatz und würde die bisherige Restore-V1-Regel umgehen.
- Vor Umsetzung eines Auswahl-UI muss fachlich festgelegt werden, welche zulässigen Entscheidungen für INSERT-only-Identitätskonflikte gelten. Sicherer aktueller Standard bleibt: Zielwert beibehalten, Konflikt protokollieren/anzeigen und Restore dieses Datensatzes auslassen. Eine manuelle Korrektur des Live-Datensatzes wäre ein separater normaler App-Vorgang, nicht Teil des Restore-Previews.
- Kein Konflikt-Auswahl-UI und kein Write-Executor umgesetzt. Vor jeder späteren Write-Stufe sind gesonderte Spezifikation, Freigabe und Tests erforderlich.


## RS04 – Restore-V1-Konfliktregel für INSERT-only (29.11.2026)

- Nutzer hat die Regel bestätigt: Bei jedem INSERT-only-Identitätskonflikt bleibt der aktuelle Zieldatensatz unverändert; der Backup-Datensatz wird für diesen Konflikt übersprungen; der Konflikt bleibt sichtbar/dokumentiert. Keine automatische Übernahme oder Änderung geschützter Felder.
- Planner-Änderung auf develop: Konfliktdetails für INSERT_ONLY_ID_COLLISION erhalten resolution=KEEP_CURRENT_SKIP_BACKUP. Kanonische Quelle src/backup/restore-planner.js und lokales Edge-Bundle supabase/functions/ap-br02-restore-preview/restore-planner.js wurden synchron aktualisiert.
- Regressionstest in restore-planner_test.ts prüft nun zusätzlich die explizite resolution. AP-BR02 Preview Handler Check Run 46271151840 auf Commit 448bb22f9b30b0d87144e181a28053c5f1413e21 erfolgreich.
- UI in index.html zeigt für diese Konflikte die konkrete Restore-V1-Entscheidung an. UI-Commit 9a0cfcbd77ccdc85197dc9212c67eb1fbde4b074; Deploy DEV Run 46271177787 war zum Zeitpunkt dieser Dokumentation queued.
- Dies ist weiterhin nur Vorschau-/Planungsmetadatum. Kein Write-Executor, keine Konflikt-Übernahme, kein Restore-Commit.
- Keine SQL-/Schemaänderung, keine Daten-/Storage-Writes, kein Restore, kein PROD-Deploy.


## RS05 – Vorbereitung Restore-Ausführung: Read-only Schema-/Policy-/Trigger-Audit (29.11.2026)

### Geprüft in Supabase DEV (nur SELECT/Metadaten)
- Aktueller Restore-Preview-Handler bleibt SELECT-only. Er authentifiziert den Aufrufer, prüft Team-/Clubkontext, liest Zielbestand über Service Role und berechnet den Merge-Plan. Der Client-Request liefert Manifest/Snapshot; ein späterer Executor darf daraus nicht ungeprüft einen Schreibpayload übernehmen.
- Restore-Operation-Contract `src/backup/restore-operation-contract.js` ist reine synthetische Entscheidungshilfe (INSERT / UPDATE_NEWER / KEEP / CONFLICT / BLOCKED), kein Executor und ohne Auth/DB-Zugriff.
- Information-Schema-Spalten für alle 25 Restore-Tabellen gelesen; keine Schemaänderung vorgenommen. Relevante Beispiele: `matchday_players` hat zusammengesetzten Schlüssel (matchday_id, player_id), `team_number` nullable integer, `goalkeeper`/`available` booleans; `matchday_attendance` hat `updated_at` und `present`.
- RLS-Policies sind tabellenweise unterschiedlich. Mehrere Tabellen haben neben Team-Mitgliedschaft auch explizite ausgewählte Kontext-/Superadmin-Policies. Ein Service-Role-Executor umgeht RLS; deshalb muss das Rollen-/Scope-Gate zwingend vor jedem privilegierten Lese- oder Schreibzugriff serverseitig erfolgen.
- Trigger-Audit: `matchday_players` INSERT triggert u.a. `prevent_suspended_matchday_nomination`, `e05_cancel_early_reset_on_nomination` und `epic23_fulfill_nomination_reminder`. Ein Insert kann also fachliche Seiteneffekte in Sperren-/Erinnerungsabläufen auslösen und darf nicht als bloßer Tabellenimport behandelt werden.
- `players` hat Trigger zum Schutz von Teamwechsel und Aktivstatus sowie Cleanup vor DELETE; `team_season_closure_audit` blockiert UPDATE/DELETE/TRUNCATE. `matchdays`, `trainings`, `players`, `teams`, `seasons`, `training_series` besitzen updated_at-Trigger.
- Daraus folgt: Restore-Executor muss je Tabelle allowlisted sein, Eltern vor Kindern einfügen, Trigger-/Geschäftsregeln berücksichtigen und jede Löschung kategorisch ausschließen. Triggerwirkungen müssen entweder sicher akzeptiert und getestet oder betreffende Tabellen/Operationen zunächst blockiert werden.

### Architekturentscheidung / nächster Umsetzungsschritt
- Kein direkter Edge-Function-Loop mit vielen Supabase INSERT/UPDATE-Aufrufen: Das wäre bei Teilfehlern nicht atomar und könnte einen unvollständigen Restore hinterlassen.
- Bevorzugtes Ziel: separater authentifizierter Restore-Commit-Endpoint, der denselben Rollen-/Scope-Gate-Ansatz wie Preview verwendet, den Paketinhalt serverseitig erneut validiert, den Zielbestand unmittelbar vor Ausführung neu liest/Plan neu berechnet (Preview ist nicht vertrauenswürdig und kann veraltet sein) und nur den serverseitig erzeugten Plan ausführt.
- Für einen atomaren Commit über mehrere Tabellen wird voraussichtlich eine eng begrenzte PostgreSQL-RPC/SQL-Funktion benötigt. Diese muss innerhalb einer Transaktion laufen, Tabellen-/Feld-Allowlist erzwingen, ausschließlich INSERT und explizit erlaubte UPDATE_NEWER-Felder ausführen, Konflikte KEEP_CURRENT_SKIP_BACKUP überspringen, niemals DELETE/TRUNCATE ausführen, und bei unerwartetem Fehler vollständig zurückrollen.
- RPC muss serverseitig Rolle/Scope erneut prüfen oder ausschließlich von einem streng begrenzten Edge-Function-Service-Role-Aufruf erreichbar sein; keine öffentliche direkte Ausführbarkeit. Service Role darf nie vom Client aufrufbar sein. Idempotenz/Replay-Schutz und Audit-Ergebnis müssen vor Freigabe spezifiziert werden.
- Vor SQL/RPC-Erstellung: reiner synthetischer Executor-/Plan-Contract mit Fixtures für Eltern-Kind-Reihenfolge, INSERT_ONLY-Konflikt, Newer-wins nur bei verifizierbaren Zeitstempeln, Unique/FK-Kollision, geschützte Felder, fremde Team-ID, Triggerblockade, Wiederholungs-/Idempotenzfall und Rollback-Szenario.
- SQL-/RPC-Migration ist ein separater Schritt und erfordert die bereits geltende ausdrückliche Freigabe. Bis dahin keine Writes, kein Restore, keine Storage-Änderung, kein PROD.

### RS05 Sicherheitsstatus
- Read-only Metadaten-/Policy-/Triggerprüfung in Supabase DEV abgeschlossen.
- Keine SQL-/DDL-/DML-Änderung; keine Daten-/Storage-Writes; kein Restore; kein PROD-Deploy.


## RS05.1 – Synthetischer Restore-Ausführungsvertrag (29.11.2026)

### Implementiert auf develop
- Neue reine Funktion src/backup/restore-execution-contract.js.
- Kein Supabase-Client, kein SQL, kein Netzwerk, keine Auth-Abfrage und keinerlei Schreibzugriff.
- Der Vertrag akzeptiert nur serverseitig abgeleitete Entscheidungen (INSERT / UPDATE_NEWER / KEEP / CONFLICT / BLOCKED) und erzeugt daraus einen synthetischen Operationsplan ohne Row-Payload. Ein Client darf daraus keine frei definierbaren Schreibdaten einspeisen.
- Feste Eltern-vor-Kind-Tabellenreihenfolge für die 25 Restore-Tabellen.
- KEEP_CURRENT_SKIP_BACKUP wird ausschließlich als SKIP abgebildet; ungelöste Konflikte und BLOCKED-Entscheidungen sperren den gesamten Plan.
- Fail-closed-Prüfungen für Tabellen-Allowlist, Team-Scope, Preview-Fingerprint/Bestätigung, fehlende Identität, doppelte Entscheidungen und leere UPDATE-Feldlisten.
- Attempt-Token wird an Team-Scope und Preview-Fingerprint gebunden.
- Explizite zukünftige Ausführungsrichtlinie: eine atomare Transaktion, bei unerwartetem Fehler vollständiger Rollback, keine Teil-Commits, keine Deletes, keine Storage-Writes.
- Tests: supabase/functions/ap-br02-restore-preview/restore-execution-contract_test.ts; 10 synthetische Deno-Fälle.
- Workflow .github/workflows/ap-br02-preview-handler-check.yml erweitert: Test wird automatisch ausgeführt; Workflow-Trigger überwacht zusätzlich die neue Contract-Quelldatei.
- Relevante Commits: 3d1176b (Contract), 6591d4f (Tests), dd71a30 (Testschritt), fa462f1 (Triggerpfad).

### Bewusste Grenzen / offene Punkte
- Dieser Contract ist noch kein vollständiger Executor. Er validiert Entscheidungen und ordnet Operationen; er enthält keine DB-Row-Payloads und führt nichts aus.
- Der UPDATE-Feldschutz muss vor dem späteren RPC zusätzlich gegen eine serverseitige Tabellen-/Feld-Allowlist geprüft werden. Die bloße Feldliste einer Entscheidung ist keine Autorität.
- Idempotenz ist konzeptionell an Attempt-ID + Fingerprint gebunden; eine persistente Replay-Sperre/Audit-Tabelle existiert noch nicht und benötigt spätere SQL-Spezifikation/Freigabe.
- Triggerverhalten, FK-Zielbestand und tatsächliche Rollback-Wirkung müssen in einer isolierten DEV-Testumgebung vor einem echten Restore geprüft werden.
- Keine Edge Function für Writes, keine SQL-/Schemaänderung, keine Daten-/Storage-Writes, kein Restore, kein PROD-Deploy.

## RS05.2 – Sicherheitsprüfung Execution Contract (29.11.2026)

- Sicherheitslücke im ersten Contract-Entwurf geschlossen: UPDATE-Felder werden nun gegen eine zweite, serverseitig im Contract definierte Feld-Allowlist geprüft. Die Felder aus einer Planner-Entscheidung sind nicht selbst die Autorität.
- INSERT-only-Tabellen können nicht aktualisiert werden.
- UPDATE wird nur mit reason BACKUP_STRICTLY_NEWER akzeptiert.
- KEEP_CURRENT_SKIP_BACKUP wird nur für INSERT_ONLY_IDENTITY_COLLISION auf einer INSERT-only-Tabelle akzeptiert.
- Tests für geschützte Felder (team_id, id, created_at, team_number, goalkeeper), unbekannte Felder, INSERT-only-UPDATE, falschen UPDATE-Grund, gültiges Newer-wins-UPDATE und unzulässige Konfliktauflösung ergänzt.
- Ein Testlauf scheiterte zunächst wegen veralteter Testannahmen und TypeScript-Optionalität; Testfälle wurden an den verschärften Contract angepasst.
- Finaler GitHub Actions Lauf 46289963630 auf Commit 7500efb17c4b4e7a71579ccbc41674cf68fe90e7: success. Typecheck + Planner-Tests + Execution-Contract-Tests + 21 Auth-/Scope-Tests erfolgreich.
- DEV-Webdeploy Run 46289963626 auf demselben Commit: success.
- Keine SQL-/Schemaänderung, keine Daten-/Storage-Writes, keine Restore-Ausführung, kein PROD-Deploy.

### RS05.3 – Anforderungen für die spätere transaktionale RPC (Spezifikation, noch kein SQL)

1. Aufrufgrenze: Nur über eine authentifizierte Edge Function mit JWT. RPC nicht direkt für anon/authenticated freigeben; EXECUTE nur für einen eng begrenzten serverseitigen Aufrufer. Service-Role-Key bleibt ausschließlich serverseitig.
2. Scope-Prüfung: Edge Function prüft JWT, ausgewählten Verein-/Teamkontext, Rollen und Paketzugehörigkeit vor jedem privilegierten Zugriff. RPC prüft zusätzlich die erwartete Ziel-Team-ID und bindet sie an den serverseitig verifizierten Scope. Keine Manifest-Rolle und kein Client-Flag ist Berechtigungsquelle.
3. Payload-Vertrauen: Client sendet Paket/Backup und bestätigte Preview-Fingerprint/Attempt-ID. Edge Function validiert Paketformat, Tabellen, Zeilen, Beziehungen und Team-Closure erneut und berechnet den Merge-Plan frisch. Client sendet niemals SQL, frei definierte Operationen oder Feld-Allowlists.
4. Serverseitige Allowlist: RPC akzeptiert nur feste Tabellen und feste Spalten. UPDATE nur für die im Planner und Execution Contract freigegebenen Felder; Identitäts-, Team-, Club-, Status-, Audit- und sonstige geschützte Felder bleiben unveränderbar. INSERT nur für explizit freigegebene Tabellen/Spalten.
5. Konflikte: KEEP_CURRENT_SKIP_BACKUP bedeutet ausschließlich SKIP. Ungelöste Konflikte oder BLOCKED-Operationen verhindern den Commit vollständig. Für matchday_players bleibt team_number unverändert; kein Update und kein Duplikat.
6. Atomarität: Alle zulässigen Operationen eines Restore-Laufs innerhalb einer DB-Transaktion. Jede unerwartete FK-, Unique-, Check-, Trigger- oder Berechtigungsverletzung führt zum vollständigen Rollback. Kein Teil-Commit.
7. Never-delete: Kein DELETE, TRUNCATE oder sonstiger Löschpfad in Funktion oder RPC. Nicht im Backup vorhandene aktuelle Datensätze bleiben erhalten.
8. Idempotenz / Replay: Attempt-ID + Scope + Fingerprint werden serverseitig persistent registriert. Wiederholung derselben Attempt-ID darf nicht erneut schreiben; abweichender Fingerprint mit gleicher ID wird abgelehnt. Benötigt eine dedizierte Audit-/Attempt-Tabelle (SQL-Freigabe erforderlich).
9. Trigger-/Nebenwirkungen: Trigger dürfen nicht pauschal deaktiviert werden. Vor Freigabe sind alle betroffenen Triggerwirkungen zu inventarisieren und in DEV-Tests zu validieren. Tabellen mit nicht sicher reproduzierbaren Nebenwirkungen werden zunächst für Restore blockiert.
10. Ergebnisbericht: Persistentes Ergebnis mit Insert-/Update-/Skip-/Konfliktzahlen, betroffenen Tabellen, Attempt-ID, Fingerprint, Actor-ID und Zeitstempel. Keine sensiblen Backup-Inhalte oder unnötigen personenbezogenen Daten im Log.
11. Größen-/Zeitgrenzen: Paketgrößen, Zeilenanzahl und Ausführungsdauer müssen begrenzt werden; große Restore-Vorgänge dürfen nicht unbemerkt in Teil-Commits zerfallen.
12. Staging: Erst isolierter DEV-Test mit synthetischen Daten und Rollback-Nachweis; danach gesonderter realer DEV-Praxistest mit vorherigem Backup. PROD bleibt eigener späterer Freigabeschritt.

### RS05.3 – offene technische Prüfungen vor SQL-Entwurf
- Tatsächliche EXECUTE-Berechtigungen und Security-Definer-Konvention der vorhandenen RPCs prüfen.
- Alle Tabellen-FK-Kanten und Unique-/Check-Constraints gegen die geplante Einfügereihenfolge abgleichen; Tabellenreihenfolge nicht allein aus Namen ableiten.
- Trigger-Quellcode und Seiteneffekte jeder Insert-/Update-Tabelle vollständig inventarisieren.
- Prüfen, ob Paketgröße/Zeilenanzahl innerhalb Supabase Edge-/Postgres-Limits bleibt.
- Entscheidung treffen, ob eine einzelne RPC mit JSONB-Plan oder eine Edge Function mit einer einzigen RPC-Transaktion verwendet wird. Bevorzugt: Edge Function validiert und erstellt serverseitigen Plan; RPC nimmt nur eng typisierte Daten entgegen und prüft alle Invarianten erneut.
- Noch keine SQL-Datei oder Migration angelegt. Jede SQL-/RPC-Migration benötigt gesonderte ausdrückliche Freigabe.

### RS05.3 – Read-only Audit der vorhandenen RPC-Rechte und Constraints (29.11.2026)

- DEV-Metadatenprüfung ausschließlich per SELECT abgeschlossen. Es existiert derzeit keine Restore-/Backup-RPC.
- Vorhandene Berechtigungs-RPCs: `is_team_admin(uuid)` und `can_manage_club_context(uuid)` sind SECURITY DEFINER und für `authenticated` sowie `service_role` ausführbar. Die überladene `is_team_admin(user_id, team_id)`-Variante ist nur für `postgres`/`service_role` ausführbar. `search_path` ist bei diesen Funktionen explizit eingeschränkt.
- Konsequenz: Die spätere Restore-RPC darf nicht pauschal für `authenticated` freigegeben werden. Ein neuer privilegierter Schreibpfad benötigt eine eigene minimale EXECUTE-Freigabe und eine explizite serverseitige Actor-/Scope-Prüfung.
- FK-Audit bestätigt viele Eltern-Kind-Beziehungen (u.a. Trainings → Attendance/Training Players/Trainers/Responses; Spieltage → Matchday Players/Attendance/Trainers/Recommendation Runs; Spieler → Positionszuordnungen/Attendance/Nominierungen). Die vorherige statische Reihenfolge darf daher nicht als final betrachtet werden; die tatsächlichen FK-Kanten und nullable/set-null/restrict/cascade-Regeln müssen pro Tabelle in eine topologische Insert-Reihenfolge übersetzt werden.
- Mehrere FKs besitzen ON DELETE CASCADE, andere SET NULL oder RESTRICT. Obwohl Restore V1 keine Löschoperation enthält, bestätigt dies die Notwendigkeit eines technisch vollständigen Delete-Verbots im späteren RPC.
- Fachliche Check-Constraints bestehen u.a. für Dauer-/Statusfelder und Disziplinvorgänge (Sperren, Ausnahmen, vorzeitige Rücksetzungen, Nominierungserinnerungen). Ein Restore darf solche Werte nicht umgehen; ein Constraint-Fehler muss die gesamte Transaktion zurückrollen.
- Kein DDL/DML ausgeführt, keine Daten-/Storage-Writes, keine Migration, kein Restore, kein PROD-Deploy.

### RS05.3 – nächste konkrete Arbeit
- Vor Erstellung einer SQL-Migration wird eine tabellenweise Matrix erstellt: Insert erlaubt ja/nein, Update-Felder, PK/Unique-Key, FK-Eltern, Pflichtfelder/Defaults, Check-Constraints, Trigger-/Nebenwirkungen, Scope-Feld, User-ID-Bezug und Entscheidung (freigegeben oder vorerst blockiert).
- Erst nach dieser Matrix wird eine transaktionale RPC-Signatur samt minimalen Grants, Attempt-/Audit-Idempotenz und Rollback-Tests als SQL-Entwurf vorbereitet. Ausführung bleibt gesondert freigabepflichtig.

## RS05.3 – Restore-Matrix, Schema-/Trigger-Audit (29.11.2026, DEV read-only)

### Quellen und Prüfgrenze
- Geprüft wurden `information_schema.columns`, Tabellen-Constraints/FKs sowie nicht-interne Trigger samt Triggerfunktionsdefinitionen im DEV-Projekt `pzazqvvoruqnqhcorbwx`.
- Die Spalten-/Constraint-Abfrage lieferte bei der großen Ergebnismenge eine gekürzte Tool-Ausgabe. Daher ist diese Matrix eine belastbare Risikoeinstufung, aber noch keine vollständige Feld-für-Feld-Freigabe. Für jede Tabelle muss die vollständige PK-/Unique-/FK-/NOT NULL-/Default-Matrix in kleineren Abfragen nachgezogen werden.
- Keine DDL-/DML-Änderung und keine Daten-/Storage-Schreiboperation.

### Triggerbefunde mit unmittelbarer Restore-Relevanz
| Tabelle | Trigger / Verhalten | Restore-Einstufung |
|---|---|---|
| `matchday_players` | BEFORE: aktive Spieler prüfen; Sperre für Spieltag blockiert Nominierung. AFTER: ausstehender vorzeitiger Sperrausgleich wird storniert; Nominierungserinnerung wird erfüllt und Audit geschrieben. | Vorerst BLOCKIERT. INSERT löst fachliche Aktionen aus und benötigt explizite Restore-Semantik/Actor-Kontext. |
| `matchdays` | AFTER UPDATE des Status: offene vorzeitige Sperrausgleiche werden bei `cancelled` storniert bzw. bei `done` angewendet. | Status-UPDATE VORERST BLOCKIERT. Normale Inserts lösen diesen Trigger nicht aus; Updates dürfen Status nicht ändern. |
| `players` | BEFORE UPDATE: Teamwechsel verboten; Aktivstatusänderung nur durch Teamadmin bzw. Superadmin im gewählten Kontext. | `team_id` und `active` geschützt. Andere Updates nur nach Feld-Allowlist und genauer Trigger-/Constraint-Prüfung. |
| `training_players` | BEFORE INSERT/UPDATE: neue Zuordnung nur zu aktivem Spieler. | INSERT nur, wenn aktiver Zielspieler im gleichen Teamkontext verifiziert ist; zunächst bedingt freigeben. |
| `team_season_closure_audit` | UPDATE/DELETE/TRUNCATE werden abgewiesen (append-only). | INSERT-only; UPDATE/DELETE/TRUNCATE dauerhaft ausgeschlossen. Audit-Actor/Quelle gesondert prüfen. |
| `matchday_attendance` | BEFORE UPDATE setzt `updated_at`. | UPDATE nur für `present`; `updated_at` wird DB-seitig gesetzt und nicht aus Backup übernommen. |
| `teams`, `players`, `seasons`, `trainings`, `matchdays` | BEFORE UPDATE setzt `updated_at`. | `updated_at` nicht aus Backup übernehmen; DB-Trigger soll den Wert erzeugen. |

### Vorläufige Matrix für die 25 Tabellen
| Tabelle | FK-/Abhängigkeitsbefund | Vorläufige Restore-Regel |
|---|---|---|
| `teams` | Team-Kontext-Wurzel; genaue Club-/Owner-Felder separat vollständig verifizieren. | BLOCKIERT als Insert/Update im Team-Scoped Restore; Zielteam ist bereits vorhanden und darf nicht neu angelegt/umgehängt werden. |
| `positions` | Noch vollständige Scope-/Unique-Key-Prüfung erforderlich. | BLOCKIERT bis geklärt ist, ob globale Stammdaten oder teamgebundene Datensätze. |
| `players` | Gehört zu Team; Update-Trigger schützt `team_id` und `active`. | INSERT nur mit Ziel-Team-ID serverseitig erzwungen; UPDATE nur freigegebene Profilfelder, niemals `team_id`/`active`. |
| `player_positions` | Abhängig von `players` und `positions`. | INSERT-only, erst nach beiden Eltern; zunächst bedingt freigeben nach Unique-/Scope-Prüfung. |
| `seasons` | Gehört zu Team; `updated_at`-Trigger. | INSERT für fehlende Saison möglich; UPDATE nur fachliche Stammdatenfelder, `team_id`/IDs/`updated_at` geschützt. |
| `training_series` | Team-/Saisonbezug muss vollständig verifiziert werden. | Vorläufig BLOCKIERT bis FK- und Unique-Matrix vollständig ist. |
| `trainings` | FK zu `teams`, optional `seasons` und `training_series`; `updated_at`-Trigger. | INSERT nach Team/Saison/Serie; UPDATE nur Inhaltsfelder, IDs/Team/`updated_at` geschützt. |
| `attendance` | Zusammengesetzter PK `(training_id, player_id)`; FK zu Trainings und Spielern. | INSERT-only, nach Training und Spieler; kein Überschreiben vorhandener Anwesenheit. |
| `training_players` | Zusammengesetzter PK; FK zu Training/Spieler; Trigger prüft aktiven Spieler. | INSERT-only, bedingt nach Training/Spieler und Aktivitätsprüfung. |
| `training_trainers` | Zusammengesetzter PK; FK zu Training und `auth.users`. | VORERST BLOCKIERT: User-ID darf nicht ungeprüft aus Backup übernommen werden; Identitätszuordnung fehlt. |
| `training_responses` | Abhängigkeiten und Actor-/User-Felder vollständig nachziehen. | VORERST BLOCKIERT bis User-ID-/FK-Zuordnung geklärt. |
| `matchdays` | Team-/Saisonbezug; `updated_at`; Status-Trigger bei UPDATE. | INSERT nach Team/Saison; UPDATE ohne Statusänderung, Statusfeld geschützt. |
| `matchday_players` | FK zu Spieltag/Spieler; mehrere fachliche Trigger mit Nebenwirkungen. | VORERST BLOCKIERT, bis kontrollierte Restore-Strategie für Sperren/Reminder/Audit festgelegt ist. |
| `matchday_attendance` | Zusammengesetzter PK; FK zu Spieltag/Spieler; `updated_at`-Trigger. | INSERT-only; UPDATE nur `present`; `updated_at` DB-seitig. |
| `matchday_trainers` | User-ID-Bezug zu `auth.users` zu prüfen. | VORERST BLOCKIERT bis User-ID-Mapping geklärt. |
| `matchday_recommendation_runs` | Empfehlungsläufe sind abgeleitete Daten; Player-Detailtabelle abhängig. | VORERST BLOCKIERT (keine Übernahme abgeleiteter Laufzustände ohne eigene Semantik). |
| `matchday_recommendation_players` | Abhängig von Empfehlungslauf und Spieler. | VORERST BLOCKIERT; erst nach Entscheidung zur Übernahme abgeleiteter Empfehlungen. |
| `team_season_closure_audit` | Append-only Trigger. | INSERT-only, nur wenn Audit-Actor und referenzierte Saison sicher auflösbar; sonst blockieren. |
| `training_behavior_events` | Abhängigkeit zu Team/Spieler/User und Disziplinlogik vollständig nachziehen. | VORERST BLOCKIERT bis Actor-/Event-Integrität geprüft ist. |
| `training_suspensions` | FK zu Spieler und `training_behavior_events`; Status-/Metadaten-Checks. | VORERST BLOCKIERT; nicht als gewöhnliche Stammdaten behandeln. |
| `training_suspension_exceptions` | FK zu Sperre; Widerrufsmetadaten-Checks. | VORERST BLOCKIERT; erst nach Sperren und mit fachlicher Zustandsprüfung. |
| `matchday_early_suspension_resets` | Referenzen zu Spieler/Spieltag/Saison und Actor; Status-Checks. | VORERST BLOCKIERT; Trigger-/Actor-/Status-Semantik erfordert eigenen Restore-Pfad. |
| `matchday_nomination_reminders` | Referenzen zu Team/Spieler/Spieltag und Actor; Fulfillment-Audit durch Nominierungstrigger. | VORERST BLOCKIERT; Reminder-Status darf nicht versehentlich durch nachgelagerte Nominierungen verändert werden. |
| `team_suspension_game_type_settings` | Scope-/Unique-Key/Defaults vollständig nachziehen. | VORERST BLOCKIERT bis Constraint- und Scope-Prüfung vollständig. |
| `team_suspension_game_types` | Scope-/Unique-Key/Defaults vollständig nachziehen. | VORERST BLOCKIERT bis Constraint- und Scope-Prüfung vollständig. |

### Korrektur am bisherigen Execution Contract
- Die bisherige feste Tabellenreihenfolge und die UPDATE-Allowlist sind nur synthetische Vorarbeiten und ausdrücklich NICHT als DB-freigegeben zu betrachten.
- Insbesondere `matchday_players` darf nicht einfach als INSERT-only freigegeben werden: die Trigger führen echte Disziplin-/Reminder-Zustandsänderungen aus. Bis zu einer kontrollierten Strategie bleibt die Tabelle für Restore blockiert.
- `matchday_attendance` hat in der DB einen `updated_at`-Trigger; der bisherige Contract muss sicherstellen, dass `updated_at` nicht aus dem Backup übernommen wird.
- Die finale Insert-Reihenfolge muss aus vollständigen FK-Kanten topologisch ermittelt werden; keine Reihenfolge wird allein aus Tabellenbezeichnungen abgeleitet.

### Nächste Prüfschritte
1. Vollständige PK-/Unique-/FK-/NOT NULL-/Default-Matrix in kleinen, pro Tabelle begrenzten SELECT-Abfragen exportieren.
2. RLS-Policies, FK auf `auth.users`, Trigger und CHECK-Constraints für alle 25 Tabellen vollständig ergänzen.
3. Backup-Exportformat gegen tatsächliche Spalten abgleichen (insbesondere neue/fehlende Felder und IDs).
4. Erst danach Execution Contract und Tabellen-Allowlist anpassen; danach neue synthetische Tests.
5. SQL/RPC-Entwurf bleibt gesonderter Schritt mit separater Freigabe; keine Ausführung ohne explizite Zustimmung.
## RS05.3 – Ergänzende RLS-/Constraint-Prüfung (30.11.2026, DEV read-only)

### RLS-Bestand
- RLS ist auf allen 25 geprüften Restore-Tabellen aktiviert; `FORCE ROW LEVEL SECURITY` ist bei keiner der 25 Tabellen aktiviert.
- `teams` hat aktuell nur SELECT-/UPDATE-Policies, keine INSERT-Policy. Für ein Team-Scoped Restore ist das konsistent damit, dass das Zielteam bereits existiert und nicht neu angelegt werden darf.
- `attendance`, `matchday_attendance`, `matchday_players`, `training_players`, `training_responses`, `player_positions`, `matchday_trainers`, `matchday_recommendation_runs`, `matchday_recommendation_players`, `positions`, `seasons`, `trainings` und `training_series` haben Policies für INSERT/UPDATE/DELETE/SELECT. Das ist kein Restore-Freibrief: die spätere privilegierte RPC darf RLS nicht als alleinige Sicherheitsgrenze behandeln und muss Team-/Elternbeziehungen selbst erzwingen.
- `training_behavior_events`, `training_suspensions`, `training_suspension_exceptions`, `matchday_early_suspension_resets`, `matchday_nomination_reminders`, `team_season_closure_audit`, `team_suspension_game_type_settings` und `team_suspension_game_types` besitzen derzeit in der abgefragten Policy-Menge nur SELECT. Für diese Tabellen existiert damit kein normaler direkter Insert-Pfad über die geprüften authenticated-Policies; vorerst BLOCKIERT. Ein späterer privilegierter Restore-Pfad müsste eine eigene, ausdrücklich geprüfte Policy-/RPC-Sicherheitsentscheidung erhalten.
- `RLS enabled` ohne `FORCE RLS` bedeutet: privilegierte DB-Owner-/SECURITY DEFINER-Pfade können RLS unter Umständen umgehen. Daher müssen RPC-Grants, SECURITY DEFINER, `search_path`, Actor- und Scope-Validierung ausdrücklich kontrolliert werden.

### Schlüssel- und Abhängigkeitsbefunde
- `positions` ist teamgebunden (`team_id`) und hat UNIQUE `(team_id, name)`. Die frühere Einstufung 'Scope ungeklärt' wird präzisiert: Team-Scope ist vorhanden; Restore bleibt dennoch bis zur Feld-/Policy-Prüfung gesperrt.
- `seasons` hat UNIQUE `(team_id, name)`; vorhandene Saisonidentität darf nicht durch abweichende UUIDs dupliziert werden. Konfliktbehandlung muss fachlich über Team + Name geprüft werden, nicht nur UUID.
- `training_series` hängt direkt an `teams`; Constraints enthalten `end_date >= start_date`, `duration_minutes > 0` und eine nichtleere `weekdays`-Liste ausschließlich mit Werten 1–7.
- `trainings` hängt an `teams`, optional `seasons` und `training_series`; Constraints: positive Dauer (falls gesetzt), `overrides` muss JSON-Objekt sein, Status nur `planned|done|cancelled`.
- `attendance` und `training_responses` besitzen PK `(training_id, player_id)` und FKs auf Training und Spieler. Der Restore muss zusätzlich erzwingen, dass beide Eltern zum selben Team gehören.
- `matchday_attendance` und `matchday_players` besitzen PK `(matchday_id, player_id)` und FKs auf Spieltag und Spieler; gleicher Teamkontext muss serverseitig geprüft werden.
- `matchday_recommendation_runs` hat UNIQUE `(matchday_id)`; `matchday_recommendation_players` hat PK `(recommendation_id, player_id)` und UNIQUE `(recommendation_id, rank)`. Empfehlungsläufe sind damit nicht beliebig mehrfach importierbar.
- `team_suspension_game_type_settings` hat PK `(team_id)`; `team_suspension_game_types` hängt über PK `(team_id, game_type)` an dieser Settings-Tabelle. Reihenfolge: Settings vor Game Types.
- `team_season_closure_audit` hat UNIQUE `(season_id)`, FKs mit ON DELETE RESTRICT und einen Append-only-Trigger. Ein zweiter Audit-Datensatz für dieselbe Saison ist technisch ausgeschlossen.
- User-gebundene FKs auf `auth.users` wurden bestätigt, u.a. `training_trainers.user_id`, `matchday_trainers.user_id`, sowie Actor-Felder in Audit-/Disziplin-Tabellen. Backup-UUIDs dürfen nicht blind übernommen werden.

### Konsequenz für die Restore-Allowlist
- Tabellen ohne INSERT-Policy oder mit Actor-/Status-/Audit-Semantik bleiben vorerst gesperrt, auch wenn die spätere RPC als privilegierter Pfad konzipiert wird.
- Die einfache Feld-Allowlist im JS-Execution-Contract ist weiterhin nur ein synthetischer Guard. Sie ersetzt weder RLS-/RPC-Prüfung noch Tabellen-spezifische INSERT-Spaltenlisten.
- Vor dem RPC-Entwurf ist als nächstes der tatsächliche Backup-Exportcode samt Manifest und Spaltenprojektion zu prüfen. Erst dann kann festgestellt werden, welche IDs/Actor-Felder im Paket enthalten sind und ob ein sicherer Import ohne User-ID-Mapping möglich ist.
- Es wurde nur Metadaten-SQL (SELECT auf `pg_constraint`, `pg_policy`, `pg_class` und `information_schema`) ausgeführt. Keine DDL/DML, keine Daten-/Storage-Writes, keine Migration, kein Restore, kein PROD-Deploy.
## RS05.3 – Abgleich mit dem tatsächlich verwendeten Backup-Export (30.11.2026)

### Geprüfte Quellen
- `index.html` auf develop: UI-Aufruf der Edge Function.
- `supabase/functions/create-backup-package/index.ts`: tatsächlich von der UI aufgerufener ZIP-/Manifest-Export.
- `supabase/functions/create-backup/index.ts`: ältere Snapshot-Variante; wird von der aktuellen UI an dieser Stelle NICHT aufgerufen.
- `src/backup/restore-planner.js`, `restore-preview-contract.js`, `restore-scope-contract.js`, `restore-operation-contract.js` sowie `restore-execution-contract.js`.
- Alles ausschließlich per GitHub-Dateilesen auf `develop`; keine Codeänderung, kein Deploy, keine Datenbankabfrage in diesem Schritt.

### 1. Tatsächlich aktiver Exportpfad
- Die Backup-UI ruft `POST /functions/v1/create-backup-package` auf, nicht `create-backup`.
- Die Function baut ein ZIP-Archiv mit `manifest.json` und den ausgewählten Datenkategorien. Manifest: `format=KADAssist-Backup-Package`, `format_version=1`, `snapshot.format=KADAssist-Teamdaten-JSON`, `snapshot.version=16`.
- Der Restore-Preflight akzeptiert genau Package-Version 1 und Snapshot-Version 16. Diese Versionen sind damit aktuell konsistent.
- Unterstützte Kategorien: `team_core`, `training`, `matchday`, `season_history`, `discipline_history`, `files_images`. `files_images` enthält keine Datenbanktabelle (`CATEGORY_TABLES.files_images=[]`), sondern Dateiobjekte im ZIP.
- Team-, Vereins- und Plattformscope werden im Exportcode unterstützt. Vereins-Backups können optional auf explizit ausgewählte Team-IDs eingeschränkt werden. Der aktuelle Restore-Preview-Vertrag ist dagegen weiterhin Teamziel-orientiert und verlangt genau eine ausgewählte Team-ID. Plattform- und Mehrteam-Restore sind damit nicht durch den aktuellen V1-Preview-/Executor-Vertrag abgedeckt.

### 2. Exportierte Tabellen und Felder – tatsächlicher Exportvertrag
- Der aktive Export enthält die 25 Tabellen aus `CATEGORY_TABLES` und verwendet die festen Select-Listen in `TEAM_TABLES`.
- `teams` wird mit Team-ID, Club-ID und Teamstammdaten exportiert. Für Same-scope Restore ist der Teamdatensatz nur Kontext-/Referenzbestand; er darf nicht als neue Mannschaft eingefügt und seine `club_id`/Identität nicht verändert werden.
- `players` exportiert u.a. `team_id`, Namen, Geburtsjahr, bevorzugten Fuß, Level, `photo_data`, `photo_path`, Notizen, `active`, `created_at`, `updated_at`. `active`/`team_id` bleiben geschützt; `photo_data`/`photo_path` sind ohne Asset-Restore-Gate nicht schreibbar.
- `positions` exportiert `id,team_id,name,sort_order,color,created_at`; der DB-Unique-Key `(team_id,name)` ist zusätzlich zum Primärschlüssel zu beachten.
- `trainings` exportiert inzwischen `season_id`, `created_at`, `updated_at`; `matchdays` exportiert `season_id`, `created_at`, `updated_at`. Damit sind die früher dokumentierten Select-Lücken im aktiven ZIP-Export geschlossen.
- `training_responses` enthält zusätzlich `created_at`; `matchday_attendance` enthält `updated_at`; `matchday_players` enthält `available,team_number,goalkeeper,played`.
- User-/Actor-IDs werden u.a. in `training_trainers.user_id`, `matchday_trainers.user_id`, `matchday_recommendation_runs.created_by`, `awarded_by`, `created_by`, `voided_by`, `granted_by`, `revoked_by`, `cancelled_by`, `closed_by` und `updated_by` exportiert. Diese IDs dürfen nicht blind in einen anderen Auth-Bestand übertragen werden. V1 bleibt Same-scope-only und ohne Auth-User-/Profil-/Mitgliedschaftsanlage; jede Actor-FK muss im Ziel existieren und die jeweilige Operation muss die Actor-Referenz explizit behandeln.

### 3. Export-Reihenfolge und FK-Abdeckung
- Child-Abfragen ohne `team_id` werden anhand bereits geladener Parent-IDs begrenzt; `player_positions` wird anhand der geladenen Player-IDs begrenzt.
- Für optionale Kategorien lädt die Exportfunktion zusätzliche interne ID-Mengen zur Validierung (z.B. Spieler-/Positions-/Saison-IDs), ohne diese Daten zwingend in den Snapshot aufzunehmen.
- Der Export prüft interne Referenzen, darunter Player-Positionen, Trainings-/Spieltag-Children, Empfehlungsspieler sowie Saison-/Serienbezüge. Das ist ein Exportintegritäts-Gate, aber kein Ersatz für die spätere erneute FK-Prüfung beim Restore gegen den aktuellen Zielbestand.
- Parent-Abhängigkeiten und optionale Referenzen können über Kategoriengrenzen hinweg bestehen. Ein Paket mit `training` ohne `team_core` oder `season_history` kann daher Referenzen auf Datensätze enthalten, die nicht als Snapshot-Tabelle mitgeliefert werden. Der Restore muss solche Referenzen im Same-scope Zielbestand auflösen; fehlen sie dort, muss er blockieren statt IDs umzuschreiben.

### 4. Dateien und Bilder
- `files_images` lädt referenzierte Spielerfotos aus `player-photos`, Legacy-Inline-Bilder aus `players.photo_data`, Profilbilder aus `profile-avatars` sowie Vereinswappen aus `club-assets` in das ZIP.
- Asset-Manifest-Einträge enthalten `bucket`, `object_path`, `archive_path`, `bytes` und `source`; die ZIP-Dateien liegen unter kontrollierten `assets/...` Pfaden. Die Function begrenzt Anzahl und Bytes, prüft Bucket-/Pfad-Scope und lädt nur referenzierte Objekte.
- Das Manifest kennzeichnet `completeness.files_images_included`, `asset_count` und `asset_bytes`. Der Restore-Preflight prüft deklarierte Pfade und tatsächliche ZIP-Bytes.
- Für RS05 bleibt Asset-Restore separat gesperrt: kein Storage-Write in V1-DB-Executor; DB-Felder `photo_path`/`photo_data` nicht aktualisieren, solange Zielpfadableitung, Hash-/Inhaltskonflikt, bestehende Datei und Referenzkonsistenz nicht als eigener Apply-Plan umgesetzt und freigegeben sind.

### 5. Konkrete Korrekturen / offene Risiken aus dem Abgleich
- Der alte `create-backup`-Snapshot-Endpunkt ist nicht die aktuelle UI-Quelle. Künftige Exportänderungen müssen am `create-backup-package`-Pfad geprüft werden; alte Exportinventare dürfen nicht als alleiniger Ist-Stand verwendet werden.
- Die `files_images` Kategorie ist im Package-/Preflight-Vertrag vorhanden, aber enthält keine DB-Tabellen. Asset-Inhalte sind separate ZIP-Einträge; sie dürfen nicht als gewöhnliche Zeilen in die 25 Tabellen-Matrix aufgenommen werden.
- Der aktive Export erlaubt `platform` Scope; der Restore-V1-Preview-/Scope-Vertrag erlaubt aktuell nur Team- oder Clubmanifest mit genau einer Zielteam-ID. Deshalb: Plattform-Pakete und Club-Pakete mit mehreren Team-IDs müssen für Restore V1 explizit abgelehnt werden, bis ein eigener Mehrteam-/Plattform-Restorevertrag entworfen ist.
- `restore-execution-contract.js` enthält noch `teams` in der INSERT/UPDATE-Logik und eine statische Tabellenreihenfolge. Für Same-scope Restore muss `teams` als vorhandener Kontextdatensatz behandelt werden; keine Team-INSERTs. Reihenfolge muss vor Executor-Implementierung aus tatsächlichen FK-Kanten neu abgeleitet werden.
- Die aktuelle INSERT-only-Liste enthält `matchday_players`, obwohl diese Tabelle Trigger mit Sperren-/Reminder-Nebenwirkungen auslöst. Sie bleibt bis zu einer eigens geprüften Triggerstrategie BLOCKIERT; die synthetische Contract-Klassifizierung ist noch zu korrigieren.
- Die aktuelle Exportfunktion inkludiert `training_behavior_events`, Disziplin-/Sperren-/Reminder- und Auditdaten in `discipline_history`; der Restore darf diese Tabellen nicht allein deshalb freigeben, dass sie exportiert werden. Actor- und Status-/Trigger-Semantik bleibt ein separates Gate.
- Die aktuelle UI erstellt das ZIP serverseitig und verschlüsselt es lokal; Restore-Preflight lokal entschlüsselt/prüft das Paket. Es gibt keinen Restore-Apply-Endpunkt und keinen transaktionalen RPC im aktiven Pfad.

### Ergebnis und nächster Schritt
- Der Exportvertrag ist nun gegen den tatsächlich aufgerufenen Code abgeglichen. Der Snapshot ist Version 16 und der Preflight unterstützt Version 16.
- Der nächste Schritt ist die Korrektur des rein synthetischen Restore-Vertrags: Same-scope `teams` als Referenz-only; Tabellen mit nicht sicherer Trigger-/Actor-/RLS-Semantik blockieren; `files_images` separat; Plattform-/Mehrteam-Pakete ablehnen; Tabellenreihenfolge nicht als DB-Freigabe verwenden.
- Danach synthetische Regressionstests und erst anschließend ein RPC-/Transaktionsentwurf. SQL/DDL-Ausführung und echte Writes bleiben separat freigabepflichtig.
- Keine Änderung an App-/Edge-Code, kein Deploy, keine SQL-/Schemaänderung, keine DB-/Storage-Writes, kein Restore, kein PROD-Deploy.
 
## RS05.4 – Restore-Execution-Contract gehärtet (30.11.2026)

### Änderungen auf develop
- `src/backup/restore-execution-contract.js`:
  - `teams` ist jetzt ausdrücklich Kontext-only. INSERT/UPDATE auf `teams` wird mit `CONTEXT_TABLE_WRITE_FORBIDDEN` abgewiesen.
  - UPDATE-Allowlist enthält keine `teams` mehr.
  - INSERT ist auf die explizite Kernmenge `positions`, `players`, `seasons`, `training_series`, `trainings`, `matchdays` begrenzt.
  - Trigger-/Actor-/Audit-sensitive Tabellen sind für Schreibaktionen fail-closed gesperrt: `matchday_players`, `training_behavior_events`, `training_suspensions`, `training_suspension_exceptions`, `matchday_early_suspension_resets`, `matchday_nomination_reminders`, `team_suspension_game_type_settings`, `team_suspension_game_types`, `team_season_closure_audit`, `matchday_recommendation_runs`, `matchday_recommendation_players`, `training_trainers`, `matchday_trainers`.
  - Die bisherige Reihenfolge wird nur noch als deterministische Ausgabe-Sortierung beschrieben; sie ist ausdrücklich keine freigegebene SQL-/FK-Ausführungsreihenfolge.
- `supabase/functions/ap-br02-restore-preview/restore-execution-contract_test.ts`:
  - bestehende Tests an die konservative V1-Policy angepasst;
  - neue Tests für Team-Kontext-only und Sperre sensibler Tabellen ergänzt.
- Keine Änderung am Restore-Preview-Edge-Function-Code und kein Edge-Function-Deploy.
- Keine SQL-/DDL-Ausführung, keine DB-/Storage-Writes, kein Restore und kein PROD-Deploy.

### Commits und CI
- Contract-Änderung: `ceb2d77f98fbd2eb3432087a37cbf2c3be03cdf2`.
- Teständerung: `abf44851848fa62805a0eb7d40f8ad73018eb17e`.
- GitHub Actions `AP-BR02 Preview Handler Check` für den finalen Commit `abf4485` wurde gestartet und war bei letzter Prüfung noch `in_progress`; daher noch kein erfolgreicher Testabschluss behaupten.
- DEV-Web-Deploy für `abf4485` lief ebenfalls an. Der Commit enthält keine UI-Änderung; es wurde keine Restore-Funktion aktiviert. Deploy-Status bei nächstem Schritt verifizieren.

### Noch offen
- CI-Endstatus für `abf4485` abwarten und ggf. Fehler beheben.
- Tabellen-Trigger/FK-Verhalten weiterhin anhand tatsächlicher DEV-Definitionen prüfen, bevor eine Tabelle aus der Sperrliste herausgenommen wird.
- `files_images` bleibt vollständig außerhalb des DB-Execution-Plans.
- Mehrteam-/Plattform-Restore bleibt außerhalb V1.
- Der Execution-Contract bleibt ein synthetischer Planvalidator, kein Executor. Es existiert weiterhin kein Restore-Apply-Endpunkt.

 
### RS05.4 – CI-Fehleranalyse und Korrektur (30.11.2026)
- Die erste RS05.3-CI-Ausführung zeigte echte Lücken: die Guard-Bedingungen waren nicht an der tatsächlichen Decision-Verarbeitung eingefügt worden; dadurch waren Team-INSERT und sensitive Tabellen weiterhin durch den alten generischen INSERT-Pfad möglich.
- Korrektur in `src/backup/restore-execution-contract.js` auf Commit `e88b25103147e7795fd4bc43c1804460734aea68`:
  - Kontext-only- und gesperrte Tabellen werden jetzt unmittelbar nach der Decision-Form-/Allowlist-Prüfung abgewiesen, bevor ein Operationstyp verarbeitet wird.
  - generischer INSERT-Pfad ist durch die explizite `INSERT_ALLOWED_TABLES`-Liste ersetzt.
  - deterministische Sortierung ist ausdrücklich nur Präsentationsreihenfolge.
- Testkorrektur auf Commit `1ad3768dc61821eccdf075a2225f5b8eacc5a5a1`: sichere Kern-Tabellen im Sortierungstest; `matchday_players` Konflikt muss wegen Triggerreview blockieren; Actor-/Audit-sensitive Tabellen müssen mit `TABLE_REQUIRES_SEPARATE_TRIGGER_REVIEW` blockieren.
- DEV-Webdeploy für Contract-Commit `e88b251` war erfolgreich (Run 46513251965). Es wurden keine UI-Funktionen geändert.
- CI-Run `46513251822` für `e88b251` war bei letzter Prüfung noch `in_progress`; finalen Status nach dem letzten Test-Commit `1ad3768` neu prüfen. Keine Erfolgsmeldung vor Abschluss.
- Keine Edge Function neu deployed; keine SQL-/DDL-/DML-Operation, keine Storage-Writes, kein Restore und kein PROD-Deploy.

 
### RS05.4 – finale Korrekturprüfung erfolgreich (30.11.2026)
- Weitere zwei veraltete Testannahmen korrigiert: Sortierungstest muss `positions` in seiner eigenen `allowedTables`-Liste führen; der INSERT-only-UPDATE-Test für `matchday_players` erwartet jetzt die vorgelagerte Triggerreview-Sperre.
- Finaler getesteter Commit: `af46e2c7219b70bcf1e9f89bf460f22238c9e986`.
- GitHub Actions `AP-BR02 Preview Handler Check` Run `46513380851`: success. Alle Jobs erfolgreich: Typecheck, Preview Contract, Konfliktdetails-Planner, synthetischer Execution Contract und Authorization-Gates.
- DEV-Webdeploy Run `46513380967`: success.
- DEV enthält damit den reinen Contract-Code ohne Restore-Apply-Funktion. Kein Supabase Edge Function Deploy.
- Kein SQL/DDL/DML, keine Daten-/Storage-Writes, keine Restore-Ausführung, kein PROD-Deploy.
- Die Tests belegen nur den synthetischen Contract. Sie belegen ausdrücklich NICHT, dass ein echter DB-Restore bereits implementiert oder freigegeben ist.

 
## RS05.5 – RPC-Designentwurf V1 erstellt (30.11.2026)
- Neue Datei: `docs/AP_BR02_RESTORE_RPC_DESIGN_V1.md`.
- Dokumentiert ist ein konzeptioneller Restore-Pfad über authentifizierte Edge Function und genau einen transaktionalen Postgres-RPC-Aufruf.
- Vorgesehene RPC: `ap_br02_restore_team_v1` (Name noch nicht verbindlich; keine SQL-Funktion erstellt).
- Sicherheitsentscheidung im Entwurf: RPC-Aufruf mit Nutzer-JWT, damit `auth.uid()` den tatsächlichen Actor liefert; kein frei übergebener `actor_user_id` und kein Service-Role-Bypass als regulärer App-Pfad.
- RPC soll Berechtigungen, Team-/Clubkontext, Paket-/Tabellen-/Feld-Allowlist, FK-Teamclosure, Konflikte und Preview-Staleness unabhängig erneut prüfen.
- Der Client liefert keine Operationen oder Feld-Allowlist als Autorität; INSERT/UPDATE/KEEP/CONFLICT/BLOCKED wird serverseitig neu abgeleitet.
- Eine einzige Transaktion, vollständiger Rollback, Never-delete, kein Storage-Write, kein Trigger-Deaktivieren, keine Teil-Commits.
- Attempt-/Audit-Tabelle ist als notwendige Idempotenz-/Replay-Sperre beschrieben, aber noch nicht angelegt.
- V1-Scope: genau ein bestehendes Team. Plattform-/Mehrteam-Restore, Auth-/Profil-/Mitgliedschaftsdaten und Dateien/Bilder ausgeschlossen.
- Tabellen mit Trigger-, Audit-, Disziplin- oder User-ID-Semantik bleiben gesperrt. Selbst die Kernkandidaten (positions, players, seasons, training_series, trainings, matchdays) sind noch nicht endgültig freigegeben; vollständige Spalten-/Trigger-/Constraint-Matrix ist Voraussetzung.
- Keine SQL-Datei/Migration erstellt oder ausgeführt, keine Edge Function geändert/deployed, keine DB-/Storage-Writes, kein Restore, kein PROD-Deploy.
- Nächster Schritt: offene Punkte im Design anhand vollständiger Tabellen-/Trigger-Matrix und Fingerprint-/Attempt-Semantik schließen. Danach Review durch Nutzer; SQL-Erstellung bleibt separat freigabepflichtig.

 
## RS05.6 – DEV-Triggerprüfung der Restore-Kernkandidaten (30.11.2026)
- Read-only Metadatenabfrage auf DEV-Projekt `pzazqvvoruqnqhcorbwx`: `pg_trigger`, `pg_class`, `pg_proc`, `pg_get_triggerdef`, `pg_get_functiondef`. Keine Datenzeilen gelesen/geändert.
- Untersuchte Tabellen: alle 25 Tabellen aus dem Restore-Exportvertrag.
- Triggerbefunde für die sechs Kernkandidaten:
  - `positions`: kein benutzerdefinierter Trigger gefunden.
  - `seasons`: nur BEFORE UPDATE `seasons_updated_at` → `set_updated_at()`; setzt `updated_at=now()`.
  - `training_series`: kein benutzerdefinierter Trigger gefunden.
  - `trainings`: nur BEFORE UPDATE `trainings_updated_at` → `set_updated_at()`; setzt `updated_at=now()`.
  - `players`: BEFORE UPDATE `players_updated_at`; BEFORE UPDATE OF `team_id` `prevent_player_team_change`; BEFORE UPDATE OF `active` `protect_player_active_status`; BEFORE DELETE Recommendation-Cleanup. Der DELETE-Trigger ist durch Never-delete nicht auslösbar. UPDATE-Allowlist schließt `team_id` und `active` aus. Kein INSERT-Trigger gefunden.
  - `matchdays`: BEFORE UPDATE `matchdays_updated_at`; AFTER UPDATE OF `status` `e05_reconcile_early_resets_on_matchday_status`. Der Status-Trigger storniert oder appliziert offene vorzeitige Sperrausgleiche bei Statuswechsel zu `cancelled` bzw. `done`; Status bleibt geschützt und ist nicht in der UPDATE-Allowlist. Kein INSERT-Trigger gefunden.
- Zusätzliche relevante Befunde:
  - `training_players`: INSERT/UPDATE-Trigger prüft, dass neu zugeordnete Spieler aktiv sind. Diese Tabelle bleibt gesperrt, bis fachliche Behandlung und FK-/Trigger-Interaktion separat freigegeben sind.
  - `matchday_players`: BEFORE-Trigger prüft aktive Spieler und bestehende Sperren; AFTER-Trigger storniert vorzeitige Sperrausgleiche und erfüllt Vormerkungen inkl. Audit-Einträgen. Bestätigt die bestehende BLOCKED-Einstufung.
  - `team_season_closure_audit`: BEFORE DELETE/UPDATE/TRUNCATE Statement-Trigger wirft immer Fehler (append-only).
  - `matchday_attendance`: nur `updated_at`-Trigger bei UPDATE.
  - `teams`: nur `updated_at`-Trigger bei UPDATE; bleibt dennoch Kontext-only.
- Vorläufige Einschätzung (keine Schreibfreigabe): Die Kernkandidaten `positions`, `players`, `seasons`, `training_series`, `trainings`, `matchdays` haben keine erkennbaren INSERT-Trigger mit Nebenwirkungen. UPDATE-Trigger sind bei den freigegebenen Feldern weitgehend kontrollierbar; `players.team_id/active` und `matchdays.status` bleiben ausgeschlossen. Das reicht allein noch nicht für die endgültige Freigabe: Constraints, RLS-/Policy-Semantik, FK-Teamclosure, NOT NULL/Defaults und die tatsächlichen RPC-INSERT-Spalten müssen im nächsten Schritt pro Tabelle zusammengeführt werden.
- Keine DDL/DML, keine Daten-/Storage-Writes, keine Migration, keine Edge-Function-Änderung oder Deploy, kein Restore, kein PROD-Deploy.

 
## RS05.7 – Kernmatrix V1 erstellt (30.11.2026)
- Neue Datei: `docs/AP_BR02_RESTORE_CORE_TABLE_MATRIX_V1.md` (Commit `0f7c6858ed13d6af9553c0d48182184452b9ec68`).
- Matrix basiert auf DEV-Metadaten (Spalten, NULL/Defaults, PK/Unique/FK/Checks, Trigger, RLS-Policies) und den festen Select-Projektionen des aktiven `create-backup-package`-Exports.
- Sechs Kandidaten detailliert dokumentiert: `positions`, `players`, `seasons`, `training_series`, `trainings`, `matchdays`.
- Neue wichtige Blockierbedingungen:
  - `players.active=false`: darf nicht durch DB-Default `true` still als aktiver Spieler wiederhergestellt werden; vorerst blockieren, bis Fachregel entschieden ist.
  - `trainings.status` und `matchdays.status`: Status wird nicht aus Backup übernommen. Fehlende Datensätze mit historischem Status ungleich `planned` blockieren; Statusänderungen könnten fachliche Historie bzw. Sperrlogik verändern.
  - `seasons.is_active`: fachlicher Aktivstatus, bei Konflikten explizite Entscheidung und Newer-wins erforderlich.
  - `positions` und `seasons`: zusätzliche Unique-Constraints auf `(team_id,name)` müssen unabhängig von UUID-Kollisionen berücksichtigt werden.
  - `trainings`: `season_id` und `series_id` müssen auf Eltern desselben Zielteams zeigen; fehlende Eltern blockieren statt Team-ID/Referenz umzuschreiben.
  - `players.photo_data/photo_path`: weiterhin außerhalb DB-Restore; Assets separat.
- RLS-Policies zeigen unterschiedliche Rollenschranken; insbesondere ist `training_series`/ `trainings` Policy-Check auf `is_team_member` keine ausreichende Autorisierung für eine privilegierte Restore-RPC. RPC muss Actor, Teamkontext und explizite Restore-Berechtigung unabhängig prüfen.
- Die Matrix ist eine technische Prüfbasis und keine Schreibfreigabe. Keine SQL-/DDL-/DML-Ausführung, keine Daten-/Storage-Writes, keine Edge-Function-Änderung oder Deploy, kein Restore, kein PROD-Deploy.
- Nächster Schritt: die offenen fachlichen Blockierregeln (inaktive Spieler, historische Trainings-/Spieltag-Status, Saisonaktivität) in den bestehenden Produktentscheidungen/Backup-Regeln abgleichen und anschließend die serverseitige FK-/Scope-Closure für ausgewählte Kategorien präzisieren. SQL-Entwurf bleibt separat freigabepflichtig.

 
## RS05.8 – FK- und Scope-Closure V1 dokumentiert (30.11.2026)
- Neue Datei `docs/AP_BR02_RESTORE_FK_SCOPE_CLOSURE_V1.md` (Commit `41161d353aae1e972e79d130b2156e349042c36e`).
- Grundlage: read-only Abfrage der tatsächlichen DEV-FK-Constraints der sechs Kernkandidaten plus aktiver Export-Kategorien in `create-backup-package/index.ts`.
- Verifiziert: trainings hat FKs auf teams, seasons und training_series; matchdays auf teams und seasons. Die DB-FKs erzwingen NICHT, dass season_id/series_id zum selben team_id gehören. Diese Teamzugehörigkeit muss die RPC explizit prüfen.
- Definiert: jede team_id muss exakt p_team_id sein; keine Team-ID-Remaps; Elternreferenz muss entweder im selben Paket enthalten und im Zielteam sein oder bereits im Zielbestand desselben Teams existieren. Fehlende/gesperrte/fremde Eltern blockieren das gesamte Restore.
- Partielle Kategorien: training ohne season_history ist nur möglich, wenn jede referenzierte Saison schon im Zielteam existiert; training ohne training_series ist nur möglich, wenn referenzierte Serie schon existiert. matchday ohne season_history analog. Keine implizite NULL-Setzung.
- Explizit klargestellt: Exportkategorie ≠ Restore-Allowlist; noch nicht freigegebene Tabellen innerhalb einer Kategorie werden nicht automatisch importiert.
- Fachliche Punkte bleiben offen und werden nicht aus Technik abgeleitet: inaktive Spieler, historische done/cancelled Status, Saisonaktivität, UI-Umgang mit Teilkategorien.
- Keine SQL-/DDL-/DML-Ausführung, keine Daten-/Storage-Writes, keine Migration, keine Edge-Function-Änderung oder Deploy, kein Restore, kein PROD-Deploy.
- Nächster Schritt: bestehende Produkt-/Backup-Dokumentation zu den vier offenen fachlichen Punkten gezielt durchsuchen und Entscheidungen mit vorhandenen Beschlüssen abgleichen. Keine neuen Regeln erfinden, wenn bereits definiert.

 
## RS05.9 – Fachregeln mit vorhandenem Restore-Mapping abgeglichen (30.11.2026)
- Erneut vollständig geprüft: `docs/AP_BR02_RESTORE_MAPPING_READONLY_2026-11-25.md`, insbesondere Abschnitt 8.2 und die globalen Insert-/Update-Regeln. Die dortige fachliche Mapping-Entscheidung ist maßgeblich; die jüngere Kernmatrix hatte an vier Stellen zu konservative Annahmen ergänzt und wurde korrigiert.
- `positions`: kein `updated_at`, daher ausdrücklich kein Newer-wins-UPDATE. Vorhandene Position behalten; Unique-Kollision melden. INSERT bleibt Kandidat.
- `players.active`: bestehende Spieler nicht deaktivieren/reaktivieren; `active` bleibt aus UPDATE ausgeschlossen. Bei INSERT muss der Snapshotwert übernommen werden, damit `active=false` nicht still durch DB-Default `true` ersetzt wird. Ein pauschaler Block inaktiver fehlender Spieler war nicht durch das Mapping gedeckt und wurde entfernt.
- `trainings.status`: Abschnitt 8.2 führt Status als Update-Kandidat nach Newer-wins; erlaubte Werte validieren. DEV-Triggerprüfung zeigte nur `updated_at`-Trigger, keine Matchday-Sperren-Reconciliation.
- `matchdays.status`: Status-UPDATE bleibt wegen `e05_reconcile_early_resets_on_matchday_status` gesperrt. INSERT muss den validierten Snapshotstatus erhalten; nicht still auf `planned` normalisieren. Insert-Nebenwirkungen vor RPC-Implementierung nochmals prüfen.
- `seasons.is_active`: Mapping verlangt vor Insert Prüfung auf mehrere aktive Saisonwerte und Saisonabschluss-Auditdaten; es enthält keine pauschale Newer-wins-Freigabe. Saison-UPDATE bleibt bis zu einer klaren Regel gesperrt; Insert nur nach Aktivitäts-/Auditprüfung.
- Korrigiert in `docs/AP_BR02_RESTORE_CORE_TABLE_MATRIX_V1.md`, Commit `e93cb7355314f76dac97a74387a57d5448efde87`.
- Offener Punkt Teilkategorien: FK-/Scope-Closure erlaubt fehlende Parent-Kategorien nur, wenn jede konkrete FK-Referenz im bestehenden Zielteam auflösbar ist. Keine implizite NULL-Setzung und kein automatisches Umdeuten. Exportkategorie ≠ Apply-Allowlist.
- Keine SQL-/DDL-/DML-Ausführung, keine Daten-/Storage-Writes, keine Edge-Function-Änderung oder Deploy, kein Restore, kein PROD-Deploy.
- Nächster Schritt: den bestehenden Pure-Operation-Contract und seine Tests gegen die nun korrigierte Mapping-Matrix prüfen; Abweichungen dokumentieren/korrigieren, weiterhin ohne Executor/SQL.

 
## RS05.10 – Pure Operation-Contract an Mapping angeglichen (30.11.2026)
- Codeprüfung ergab Drift zwischen dem verbindlichen Mapping 25.11. und den beiden pure helper Allowlists.
- `src/backup/restore-operation-contract.js`:
  - `positions` bleibt insert-only (bereits so modelliert).
  - `seasons` aus `MUTABLE_FIELDS` entfernt: Saison-UPDATE bleibt gesperrt, bis Aktivitäts-/Auditregel geklärt ist.
  - `trainings.status` in Newer-wins-Mutable-Felder aufgenommen, wie Mapping 8.2 es vorsieht.
- `src/backup/restore-execution-contract.js`:
  - parallele UPDATE-Allowlist identisch korrigiert: seasons entfernt, trainings.status ergänzt.
  - matchdays.status bleibt geschützt; players.active bleibt geschützt.
- Neue synthetische Regressionstests in `restore-execution-contract_test.ts`: positions update denied, seasons update denied, trainings.status allowed, matchdays.status denied.
- Commits: planner `de78e0d4802b325e61fa5e4717f21b5c3b94db6d`; executor contract `ad3a10b2157c276ff517d173956e314b14826869`; tests `377dd249fc606625aa33852e90304630717d285d`.
- CI Run `46520465206` und Deploy DEV Run `46520465236` für Executor-Contract-Commit `ad3a10b` wurden gestartet; finalen Status noch prüfen. Der letzte Test-Commit `377dd24` löst ggf. weitere Runs aus.
- Keine Edge Function neu deployed; kein SQL/DDL/DML, keine Daten-/Storage-Writes, kein Restore, kein PROD-Deploy.

 
### RS05.10 – CI-Korrektur abgeschlossen (30.11.2026)
- Erste Testausführung auf Commit `377dd24` zeigte 18 PASS / 3 FAIL. Die drei Fehler waren Test-Fixture-Probleme (Testtabellen nicht in der lokalen `allowedTables`-Liste; erwarteter Guard-Code für insert-only `positions` falsch), keine fehlgeschlagenen Implementierungsregeln.
- Test-Fixtures korrigiert auf Commit `b191b8fe5cb580f6f1d7c7081db3bf7491b012db`.
- GitHub Actions `AP-BR02 Preview Handler Check` Run `46520586066`: completed / success.
- DEV-Webdeploy Run `46520586107`: completed / success.
- Finaler Stand enthält nur Helper-/Test- und Dokumentationsänderungen; keine Restore-Apply-Funktion, kein Edge-Function-Deploy.
- Kein SQL/DDL/DML, keine Daten-/Storage-Writes, kein Restore, kein PROD-Deploy.


## RS05.11 – Saison-Konsistenzregel definiert (30.11.2026)
- Gelesen: echte Saisonabschluss-Migration `supabase/migrations/20261114220000_e05_prod_paket_07_controlled_season_closure.sql`, Restore-Kernmatrix, RPC-Design und FK-/Scope-Closure.
- Belegte Abschlussfolge: nur aktive Saison abschließbar; offene Sperren werden expired und auditiert; danach `seasons.is_active=false`; append-only `team_season_closure_audit` wird geschrieben (UNIQUE season_id, FK RESTRICT).
- V1-Regel nun dokumentiert in `docs/AP_BR02_RESTORE_CORE_TABLE_MATRIX_V1.md` Abschnitt 9 und im Tabellenabschnitt 2.3:
  - Seasons: keinerlei UPDATE.
  - Aktive Saison nur INSERT, wenn im Backup höchstens eine aktive Saison und im Zielteam noch keine aktive Saison besteht und kein Abschluss-Audit für diese Saison existiert.
  - Mehrfachaktivität im Backup/Ziel oder is_active=true mit Audit => BLOCKED.
  - Auditzeile im Paket => Saisonübernahme BLOCKED, da Audit-Import selbst in V1 gesperrt ist; keine unvollständige Historie erzeugen.
  - Inaktive Saison ohne Audit bleibt zulässig; keine Auditzeile erfinden.
  - Unique-Kollisionen melden, nicht umbenennen.
  - Ohne season_history keine Saison-INSERTs; Kind-FKs müssen gemäß FK-Closure im Zielbestand auflösbar sein.
- Wichtig: Das sind konservative Restore-V1-Preflight-Regeln; normale Saisonverwaltung bleibt unverändert. Sie sind noch nicht im ausführbaren Server-Preflight implementiert oder getestet.
- Matrix-Commit: `c7aa65afbb18d1e8d46d7812aa8cc45991c80441`.
- Keine SQL/DDL/DML, keine Daten-/Storage-Writes, keine RPC/Edge-Function-Änderung, kein Restore, kein PROD-Deploy.
- Nächster Schritt: diese Regel als reinen synthetischen Season-Guard abbilden und testen; danach Einbindung in serverseitige Preview/Apply-Planung erst nach separater Codeprüfung.


## RS05.12 – Synthetischer Season-Guard erstellt und getestet (30.11.2026)
- Neu: `src/backup/restore-season-guard.js` – reine Funktion, kein DB-/Netzwerkzugriff, keine Writes. Eingaben müssen aus einem vertrauenswürdigen Planner stammen; Team-ID wird explizit geprüft.
- Neu: `supabase/functions/ap-br02-restore-preview/restore-season-guard_test.ts`.
- Testfälle: inaktive Saison INSERT ohne Audit; aktive Saison INSERT ohne aktive Zielsaison; aktive Zielsaison blockiert; Mehrfachaktivität Backup/Ziel blockiert; Backup-Abschluss-Audit blockiert; aktiver Status plus Audit blockiert; bestehende Saison KEEP-only; Namenskollision als Konflikt; keine Saison-INSERTs ohne season_history; ungültige Zeile; fremde Team-ID.
- GitHub Actions `AP-BR02 Preview Handler Check` Run `46522595103` completed success (Commit `9aa567bc95047d9392ff1651888819f39199b6cd`). Alle vorhandenen Checks einschließlich Season-Guard erfolgreich.
- DEV-Webdeploy Run `46522595127` success; betrifft nur die normale Web-App-Deploy-Pipeline. Kein Supabase-Edge-Function-Deploy und keine Einbindung des Guards in den produktiven Preview-Handler.
- Wichtig: Guard ist derzeit isolierter Testbaustein; noch nicht in `buildMergePreview`, Preview Edge Function oder Apply-Plan integriert. Kein realer Preview-/Restore-Verhaltenswechsel.
- Keine SQL/DDL/DML, keine Daten-/Storage-Writes, keine Edge-Function-Änderung/Deploy, kein Restore, kein PROD-Deploy.
- Nächster Schritt: Guard-Schnittstelle mit Preview-Planner abstimmen und prüfen, welche scoped target rows/Audit-Metadaten der Preview-Handler bereits lädt. Erst danach read-only Einbindung in Preview und erneute Tests; kein Apply-/Write-Pfad.


## RS05.13 – Season-Guard in read-only Preview integriert (30.11.2026)
- Code-Audit vor Integration: Preview liest `seasons` und `team_season_closure_audit` bei Kategorie `season_history` bereits über die feste SELECT-Allowlist und die team-gefilterte Parent-Closure. Kein zusätzlicher privilegierter Read erforderlich.
- Saison-Update-Drift beseitigt: `seasons` aus `UPDATE_FIELDS` des Preview-Planners entfernt; Edge-Bundle synchronisiert. Auch Trainingsstatus in Preview-Allowlist gemäß Mapping ergänzt. `matchdays.status` bleibt ausgeschlossen.
- Season-Guard erweitert: blockiert jetzt auch inkonsistente aktive Ziel-Saison mit vorhandenem Abschluss-Audit sowie aktive Backup-Saison, wenn für dieselbe ID im Zielbestand ein Abschluss-Audit existiert.
- Edge Function integriert `evaluateSeasonRestore` nach erfolgreichem Auth-/Scope-Gate und vollständigem SELECT-Read, vor Antworterstellung. Bei Kategorie `season_history` fließen Backup-Saisons, Ziel-Saisons und Audit-Zeilen in den Guard. Bei Teilbackup ohne diese Kategorie wird keine Saisonübernahme erzeugt.
- Bei bestandenem Guard wird die Tabelle `seasons` in der Preview auf INSERT/KEEP/Konflikt gemäß Guard-Entscheidung korrigiert; Saison-UPDATE bleibt 0. Konflikt bei gleicher Team-/Saisonbezeichnung wird als KEEP_CURRENT_SKIP_BACKUP ausgewiesen. Bei Guard-Blockade wird Preview-Envelope als `blocked` mit `SEASON_RESTORE_GUARD_BLOCKED` und Detailobjekt `season_guard` zurückgegeben.
- Regressionstests erweitert um Ziel-Saison mit Audit und aktive Backup-Saison mit passendem Ziel-Audit.
- CI `AP-BR02 Preview Handler Check` Run `46523255277` auf Commit `3fce6f0433f791260b4a22f073a49e4fc5a121c5`: completed success; Handler Typecheck, Planner-Tests, Execution-Contract-Tests, Season-Guard-Tests und Auth-Tests alle PASS.
- DEV-Webdeploy Run `46523255469`: success. Das betrifft Web-App; die Supabase Edge Function wurde **noch nicht** deployed.
- Vorherige CI-Fehler auf Commits `e5cfd05`, `2db655e` waren TypeScript-Typfehler der neuen Handler-Integration bzw. liefen vor dem letzten Typ-Fix; finaler Commit `3fce6f0` ist grün.
- Kein Supabase Edge Function Deploy, keine SQL/DDL/DML, keine Daten-/Storage-Writes, kein Restore, kein PROD-Deploy.
- Nächster Schritt: erneute Codeprüfung der Edge-Function-Bundle-Dateien und danach separate DEV-Edge-Function-Deployment-Entscheidung. Nach Deploy: echte read-only Preview mit Testbackup und Saisonhistorie / Teilbackup testen. Kein Apply.


## RS05.14 – DEV Preview Edge Function Version 6 deployed (01.12.2026)
- Vor Deployment Bundle-Review auf `develop`: `index.ts`, `restore-preview-auth.ts`, `restore-planner.js`, `restore-preview-contract.js`, `restore-season-guard.js`.
- Prüfsumme/Quellen: aktueller Stand `develop`; Edge Function verwendet ausschließlich lokale relative Imports für die fünf Dateien.
- Supabase DEV-Projekt `pzazqvvoruqnqhcorbwx`: `ap-br02-restore-preview` erfolgreich auf **Version 6**, Status ACTIVE deployed; `verify_jwt=true`; Bundle SHA256 `83f9dc58d99d2c049f4ecfcf77d8a36e83c0a647a2fdc08aaa97a493068badac`.
- Direkt nach Deployment per `get_edge_function` verifiziert: Version 6 ACTIVE; Bundle enthält `index.ts`, `restore-preview-auth.ts`, `restore-season-guard.js`, `restore-planner.js`, `restore-preview-contract.js`. Handler importiert `evaluateSeasonRestore`; Saison-Guard und die UPDATE-Allowlist-Korrekturen sind enthalten.
- Runtime-Praxistest mit echtem Backup steht noch aus: Vorschau mit `season_history` und ohne `season_history` ausführen, Ergebnisstatus, Saisonentscheidungen und `write_count=0` kontrollieren.
- Deployment ersetzt nur die DEV-Edge-Function. Kein PROD-Deploy, kein SQL/DDL/DML, keine DB-/Storage-Writes, kein Restore.

## RS05.15 – Echter DEV-Preview-Praxistest bestätigt (01.12.2026)
- Nutzer hat nach Deployment der Edge Function V6 dieselbe Testbackup-Datei erneut in DEV als Vereinsadmin im passenden Vereins-/Teamkontext geprüft.
- Ergebnis laut Screenshots: „Vorschau vollständig – keine Änderungen ausgeführt“.
- Gesamtwerte: 0 Ergänzungen, 0 Aktualisierungen, 655 Beibehalten, 2 Konflikte zur Prüfung, 677 Never-delete.
- `matchday_players`: Backup 32 / Ziel 42 / 0 Ergänzungen / 0 Updates / 32 Beibehalten / 2 Konflikte. Beide Konflikte zeigen dieselbe `matchday_id` mit unterschiedlichen `player_id`; `team_number` ist im Backup `null` und im Ziel `2`. Die UI zeigt Restore-V1-Entscheidung: aktuellen Datensatz behalten und Backup-Datensatz überspringen. Das entspricht der Insert-only-/Never-overwrite-Regel für diese Tabelle.
- `seasons`: Backup 1 / Ziel 1 / 0 Ergänzungen / 0 Updates / 1 Beibehalten / 0 Konflikte. `team_season_closure_audit`: 0 / 0. Kein Saison-Update und keine Saison-Neuanlage im getesteten Paket.
- Alle weiteren sichtbaren Tabellen ohne Konflikte; Preview meldet keine Änderungen. Der Handler-Envelope setzt `write_count=0`; Nutzeransicht bestätigt „keine Änderungen ausgeführt“. Es wurde kein Restore-/Apply-Button betätigt.
- Damit ist der reale DEV-Read-only-Lauf mit Saisonhistorie als bestanden dokumentiert. Der separate Vergleichslauf ohne Kategorie `season_history` ist noch offen.
- Kein SQL/DDL/DML, keine Daten-/Storage-Writes, kein Restore, kein PROD-Deploy.
- Nächster Implementierungsschritt Richtung Restore: einen reinen, serverseitig abgeleiteten zeilenweisen Apply-Plan aus den vertrauenswürdig gelesenen Preview-Daten definieren und synthetisch testen. Noch kein Apply-Endpunkt und keine Schreiboperation. Dabei zuerst die sechs Kernkandidaten gegen die verbindliche Kernmatrix abgrenzen; gesperrte Tabellen/Actor-FKs/Assets bleiben explizit SKIP/BLOCKED. Bestehende Preview-Aggregate allein reichen nicht als Apply-Input; der Plan muss Identität, Aktion, erlaubte Feldprojektion und Blockgrund je Zeile enthalten und darf keine clientseitig gelieferten Schreibdaten akzeptieren.
## RS05.16 – Reiner zeilenweiser Restore-Plan (01.12.2026)
- Neu: `src/backup/restore-row-plan.js`. Der Pure-Builder erzeugt pro Backup-Datensatz einen Vorschlag für die sechs Kernkandidaten `positions`, `players`, `seasons`, `training_series`, `trainings`, `matchdays`.
- Der Plan enthält Identität, Operation (`insert`, `update_newer`, `keep`, `conflict`, `blocked`), Status (bereit / manuelle Prüfung / blockiert), Begründung und bei Insert/Update eine explizite Feldprojektion. `team_id` wird an den geprüften Zielteamkontext gebunden; Backup-Zeilen mit abweichender Team-ID werden blockiert.
- `seasons` benötigen zwingend eine separate Entscheidung aus dem Season-Guard; ohne Guard-Entscheidung wird kein Insert vorgeschlagen. Vorhandene Guard-Entscheidungen werden nur in den Plan übernommen, nicht neu erfunden.
- Tabellen außerhalb der sechs Kernkandidaten werden im Plan explizit blockiert und nicht als schreibbar vorgeschlagen. Insbesondere `matchday_players` bleibt damit außerhalb der ersten Apply-Kernmatrix; die zwei im Praxistest gefundenen Konflikte bleiben Skip/Review und werden nicht überschrieben.
- Spieler-INSERT verlangt einen expliziten Boolean-Wert `active` aus dem Snapshot; fehlt er, wird blockiert statt ein DB-Default still zu verwenden.
- Abgleich fand einen echten Allowlist-Widerspruch: `trainings.status` war in `MUTABLE_FIELDS` erlaubt, wurde aber zugleich durch den globalen `PROTECTED_FIELDS.status`-Guard blockiert. `status` wurde aus der globalen Sperrliste entfernt; andere Tabellen erhalten dadurch keine Status-Updates, da deren Update-Allowlist das Feld nicht enthält. `matchdays.status` bleibt weiterhin nicht updatefähig.
- Neue synthetische Tests: Insert-Projektion mit Zielteam-Bindung, Newer-wins-Update nur mit erlaubten Feldern, insert-only Konflikt außerhalb des Kernscopes, Season-Guard-Pflicht, Team-Scope-Abweichung, Nicht-Kerntabelle blockiert, fehlendes `players.active` blockiert.
- Workflow `AP-BR02 Preview Handler Check` um den neuen Testlauf ergänzt. Commits: Builder `e7253e63f95852d999c0b8ef5daa9b5f2e46fc0c`; Scope-/Active-Guard `24c67950968c4d1a4978b3188729cc002a71d336`; Workflow `927ec1c17b0499abc12f7ac0b9ff79bb4959ab19`; trainings.status Guard-Fix `ff607d13f076ad5bdecaaf77eb0a984be456b9fd`; zusätzlicher Active-Test `634fa17bac6296318f78172579d18aeee5ba75f0`.
- Reiner synthetischer Planer; noch nicht in Preview-Edge-Function integriert, kein Apply-Endpunkt und keine SQL-/RPC-Ausführung. Kein DEV-Edge-Function-Deploy, kein Restore, keine Daten-/Storage-Writes, kein PROD-Deploy.
- Nächster Schritt: CI-Ergebnis abwarten/prüfen und den Plan gegen alle sechs Tabellen plus Season-Guard und Execution-Contract regressiv abgleichen. Erst nach bestandener Prüfung kann eine serverseitige Plan-Preview integriert werden; tatsächliche Apply-/Write-Implementierung bleibt ein separater Freigabeschritt.
## RS05.17 – Integration des zeilenweisen Plans in die read-only Preview (01.12.2026)
- `restore-row-plan.js` wurde zusätzlich als Edge-Function-Bundle-Datei bereitgestellt; `restore-operation-contract.js` wird ebenfalls lokal im Function-Bundle gespiegelt, damit die Edge Function keine Imports außerhalb des deploybaren Function-Verzeichnisses benötigt.
- `ap-br02-restore-preview/index.ts` ruft nach Target-SELECT, Scope-/FK-Prüfung und Season-Guard den reinen `buildRestoreRowPlan` auf und gibt das Ergebnis als `restore_plan` in der Preview-Antwort zurück. Das bleibt ein SELECT-only Preview-Endpunkt; `executionEnabled` ist false und `deleteCount` ist 0.
- Testimport auf die Bundle-Kopie umgestellt. Workflow testet den lokalen Row-Plan. `matchdays.status` wird beim INSERT aus dem Backup projiziert, bleibt aber aus der UPDATE-Allowlist ausgeschlossen. Dadurch wird der geschützte Status nicht bei Updates überschrieben, aber beim Neuaufbau eines fehlenden Spieltags auch nicht stillschweigend durch einen DB-Default ersetzt.
- Die sechs Kernkandidaten sind weiterhin nur Vorschläge; alle übrigen Tabellen werden im Row-Plan explizit blockiert. Es gibt weiterhin keinen Apply-Endpunkt und keine Write-Operation.
- Änderungen zuletzt: Preview-Integration `b4779062c7fc4db0015e777d9a8a2232d4d2dc5f`; lokale Bundle-Kopien `27ffdae3bdf90a60efba807d7b7b432168d332cd`, `f6d74128bee3bd46054f1350ba6d474f32a903a6`; Testimport `c08067612d2677b08c8cdc4598b9896ecba76454`; Status-Insertprojektion `720f7241dfe300f102e2761f5ffdf111657c6ca6`; Bundle-Sync `a94a23227fc840f5df0f64d3d8286db37174032f`; zusätzlicher Matchday-Status-Test `ab4455d1762b52e010abf1276c6cc542ec1dcda1`.
- Status: Code auf `develop`; CI-Resultat und Typecheck müssen noch geprüft werden. Kein DEV-Edge-Function-Deploy, kein SQL, keine Daten-/Storage-Writes, kein Restore und kein PROD-Deploy.
- Nächster Schritt: CI-Workflow prüfen, eventuelle Fehler korrigieren, anschließend den Preview-Response-Vertrag samt UI-Darstellung von `restore_plan` prüfen. Erst nach bestandener technischer und fachlicher Prüfung ist ein DEV-Edge-Function-Deploy sinnvoll.

## RS05.18 – Row-Plan-Statusvalidierung und vollständige Preview-Entscheidungen (01.12.2026)

- Code-Audit hat die vorherige RS05.17-Kernmatrix-Abstimmung nochmals gegen Abschnitt 8 der aktuellen Restore-Kernmatrix und RS05.9 geprüft. Maßgeblich bleibt das Mapping vom 25.11.: `players.active` muss bei INSERT als Boolean-Snapshotwert erhalten bleiben (auch `false`); `trainings.status` ist Newer-wins-updatefähig; `matchdays.status` wird beim INSERT als Snapshotwert erhalten, bleibt aber aus UPDATE ausgeschlossen. Diese Regeln waren im Row-Plan bereits korrekt abgebildet.
- Tatsächlich fehlte im Row-Plan eine explizite Enum-Validierung der Status-Snapshotwerte. Ergänzt: `trainings.status` muss vorhanden sein und exakt `planned|done|cancelled` entsprechen; `matchdays.status` muss vorhanden sein und entweder NULL oder exakt `planned|done|cancelled` entsprechen. Ungültige/fehlende Werte führen fail-closed zu `TRAINING_STATUS_INVALID` bzw. `MATCHDAY_STATUS_INVALID`; es wird kein DB-Default still eingesetzt.
- Kanonische Quelle `src/backup/restore-row-plan.js` und Edge-Bundle-Kopie `supabase/functions/ap-br02-restore-preview/restore-row-plan.js` synchronisiert.
- Regressionstests ergänzt: ungültiger Trainingsstatus blockiert INSERT-Projektion; ungültiger Spieltagsstatus blockiert INSERT-Projektion; nullable Spieltagsstatus bleibt explizit NULL. Bestehender Matchday-INSERT-Test nutzt den gültigen DB-Wert `done` statt `completed`.
- Preview-UI zeigt jetzt alle Row-Plan-Entscheidungen einschließlich einzelner KEEP-/Beibehalten-Zeilen, nicht nur Review-/Blocked-Zeilen. Die Anzeige bleibt auf 100 Datensätze begrenzt und weist auf weitere Einträge hin.
- CI `AP-BR02 Preview Handler Check` Run `46679015750` (Run #101, Commit `04a18c3`) erfolgreich: Typecheck und alle Testgruppen PASS.
- DEV-Webdeploy Run `46679040715` (Run #2029, Commit `267b59d`) erfolgreich. Dies ist ausschließlich der Web-App-Deploy.
- **Noch nicht deployed:** Die geänderte lokale Edge-Function-Bundle-Datei ist noch nicht in Supabase DEV veröffentlicht. Dafür ist ein separater DEV-Edge-Function-Deploy erforderlich; erst danach kann die Statusvalidierung im echten Preview-Handler praktisch geprüft werden.
- Keine SQL/DDL/DML, keine Daten-/Storage-Writes, kein Restore, kein PROD-Deploy. `executionEnabled=false`, `deleteCount=0` bleiben unverändert.

### Nächster Schritt
Separat freizugebender Deploy von `ap-br02-restore-preview` nach Supabase DEV (danach Versions-/Bundle-Prüfung), anschließend erneuter read-only Preview-Praxistest mit demselben Testbackup. Insbesondere Statuswerte und Einzelentscheidungen einschließlich KEEP-Zeilen kontrollieren. Kein Apply.


## RS05.19 – Supabase DEV Edge Function Version 7 deployed (01.12.2026)

- Separate explicit approval received from user for DEV-only deployment of `ap-br02-restore-preview`.
- Target independently resolved by project listing: **Jugendmannschaft DEV**, project ref `pzazqvvoruqnqhcorbwx`. PROD project ref `qdugtpzgefpswnnqbusd` was not targeted.
- Deployed exact source from GitHub `develop`, commit `267b59d90ddec664c93521732e6b159034dbfe55`, including `index.ts` and all six direct local dependencies (`restore-preview-auth.ts`, `restore-season-guard.js`, `restore-planner.js`, `restore-row-plan.js`, `restore-operation-contract.js`, `restore-preview-contract.js`).
- Supabase confirms function `ap-br02-restore-preview`: status ACTIVE, **version 7**, `verify_jwt=true`, no import map. Deployed bundle SHA256: `ec069c4e46b4b36388a9fae7bc08c2d2c0ec79f124c94c6dc27eaa88929cf1d8`.
- Post-deploy `list_edge_functions` and `get_edge_function` independently confirmed version 7 and retrieved deployed source.
- No SQL, schema changes, DML, storage changes, restore execution or PROD deployment. Function remains a SELECT-only preview; its response contract continues to state `write_count=0`.
- **Remaining verification:** execute the existing restore preview from DEV UI with the previously used test backup and inspect the returned `restore_plan`, including KEEP rows and status guards. This live UI/API test was not performed by the deployment itself; no claim of end-to-end preview success is made.

### Next step
User runs the existing test backup through DEV restore preview and shares the resulting screen/output. Verify preview completeness, per-row decisions, status validation and `write_count=0`. Do not apply/restore and do not touch PROD.


## RS05.19 – Supabase DEV Edge Function Deployment (01.12.2026)

- Zielprojekt eindeutig aufgelöst: `Jugendmannschaft DEV`, Ref/Projekt-ID `pzazqvvoruqnqhcorbwx`. PROD-Projekt `qdugtpzgefpswnnqbusd` wurde nicht adressiert.
- Deployment der Funktion `ap-br02-restore-preview` nach ausdrücklicher Nutzerfreigabe ausgeführt.
- Beim Wiederaufnehmen des Vorgangs war die Funktion bereits auf Version 7; der erneute, explizite Deploy des aktuellen `develop`-Bundles erzeugte Version 8. Das Bundle-SHA blieb `ec069c4e46b4b36388a9fae7bc08c2d2c0ec79f124c94c6dc27eaa88929cf1d8`.
- Verifiziert über Supabase `list_edge_functions` und `get_edge_function`: Status ACTIVE, Version 8, `verify_jwt=true`, Entry point `index.ts`; ausgelieferte Dateien enthalten die Row-Plan-Integration und Statusvalidierung.
- Deploy-Upload enthielt die sieben Runtime-Dateien aus `develop`: `index.ts`, `restore-preview-auth.ts`, `restore-season-guard.js`, `restore-planner.js`, `restore-row-plan.js`, `restore-preview-contract.js`, `restore-operation-contract.js`.
- Keine SQL-/Schemaänderungen, keine Datenbank-Schreiboperationen, kein Backup-Apply/Restore, kein Storage-Schreibzugriff und kein PROD-Deploy.
- Die Funktion bleibt eine read-only Preview; `write_count=0`, `deleteCount=0` und `executionEnabled=false` bleiben fachliche Sicherheitsanforderungen.

### Nächster Schritt
DEV-Praxistest in der Web-App mit dem bereits verwendeten Testbackup. Nutzer soll `Nur Vorschau erstellen` ausführen und Ergebnis/Fehlerbild bereitstellen. Prüfen: vollständige Vorschau, Row-Plan inkl. KEEP-Zeilen, Statusvalidierung, Season-Guard, Scope-Kontext, `write_count=0`. Kein Apply.


## RS05.20 – DEV-Preview-Praxistest Row-Plan abgeschlossen (02.12.2026)

- Nutzer hat nach Deployment der Edge Function V8 dasselbe Testbackup in der DEV-Web-App erneut mit „Nur Vorschau erstellen“ geprüft. Ergebnis: „Vorschau vollständig – keine Änderungen ausgeführt“.
- Tabellenübersicht: 0 Ergänzungen, 0 Aktualisierungen, 655 Beibehalten, 2 Konflikte zur Prüfung, 677 Never-delete.
- Die zwei Konflikte liegen in `matchday_players`: gleiche `matchday_id`, unterschiedliche `player_id`; Backup-`team_number=null`, Ziel-`team_number=2`. Angezeigte Restore-V1-Entscheidung: aktuellen Datensatz behalten und Backup-Datensatz überspringen.
- Zeilenweiser Restore-Plan: 0 Ergänzungen, 0 Aktualisierungen, 73 Beibehalten, 0 Konflikte, 582 blockiert, 0 manuell zu prüfen, 0 Löschungen. Die 73 KEEP-Zeilen entfallen auf die sechs Kernkandidaten; 582 Zeilen außerhalb der freigegebenen Restore-V1-Kernmatrix werden blockiert. `matchday_players` bleibt vollständig außerhalb des V1-Schreibumfangs.
- Die UI zeigt höchstens 100 Einzelentscheidungen; weitere 555 werden zusammengefasst. Das ist ausschließlich eine technische Prüfansicht und **nicht** das akzeptierte UX-Ziel für den späteren Restore.
- Verbindliche UX-Anforderung des Nutzers: produktive Restore-Ansicht muss konsolidiert und verständlich sein. Standardmäßig gruppierte Summen je Datenbereich und Entscheidung; Konflikte/Ausnahmen gezielt hervorheben; technische Einzelzeilen/UUIDs und interne Reason-Codes nur auf expliziten Drill-down. Sicherheitsinformationen, Zielkontext, Never-delete und tatsächliche Schreibaktionen bleiben transparent. Rollenabhängige Detailtiefe; Superadmins dürfen nicht zur manuellen Einzelprüfung großer Datenmengen gezwungen werden.
- Read-only-Sicherheit: UI meldet keine ausgeführten Änderungen; Preview-Vertrag setzt `write_count=0`; Row-Plan bleibt `executionEnabled=false`, `deleteCount=0`. Kein Apply/Restore wurde ausgelöst.
- Die zwei tabellarischen Konflikte und die 0 Row-Plan-Konflikte sind kein Widerspruch: `matchday_players` ist außerhalb der sechs Kernkandidaten und wird im Row-Plan blockiert statt als ausführbarer Konflikt geführt.
- Keine SQL/DDL/DML, keine Daten-/Storage-Writes, kein Apply/Restore, kein PROD-Deploy.

### Nächster Schritt
Gezielten Negativtest der Statusvalidierung vorbereiten und ausführen, ohne DEV-/PROD-Daten zu verändern: synthetische Testfälle müssen ungültigen/fehlenden `trainings.status` und ungültigen `matchdays.status` fail-closed blockieren; gültige Werte und nullable `matchdays.status=null` müssen unverändert korrekt behandelt werden. Danach Testresultat dokumentieren. Eine produktive konsolidierte Restore-UI ist zwingende Voraussetzung vor einer späteren Restore-Freigabe; keine Einzelzeilen-Massenprüfung.


## RS05.21 – Fehlende Status-Snapshotwerte als Negativtests ergänzt (02.12.2026)

- In `restore-row-plan_test.ts` zwei zusätzliche synthetische Tests ergänzt: fehlendes `trainings.status` muss mit `TRAINING_STATUS_INVALID` blockiert werden; fehlendes `matchdays.status` muss mit `MATCHDAY_STATUS_INVALID` blockiert werden. In beiden Fällen darf keine INSERT-Projektion entstehen.
- Commit: `f8f889e02ace2e6e40140e6bbe35d0a1465b47d1` auf `develop`.
- Der Workflow `AP-BR02 Preview Handler Check` ist für Pushes auf `develop` bei Änderungen in diesem Funktionsbereich konfiguriert. Ein zuordenbarer Workflow-Run konnte über die verfügbare Commit-Run-Abfrage noch nicht verifiziert werden; Testergebnis daher **offen**, nicht als bestanden dokumentieren.
- Keine Edge-Function-Änderung oder Deploy, keine SQL/DDL/DML, keine Daten-/Storage-Writes, kein Apply/Restore, kein PROD-Deploy.

### Nächster Schritt
CI-Ausführung für Commit `f8f889e` prüfen. Nur bei grünem Typecheck und grünen Testgruppen ist die synthetische Statusvalidierung abgeschlossen. Anschließend als nächstes geplantes Arbeitspaket den gezielten Season-Guard-/Teilbackup-Negativtest vorbereiten; weiterhin kein Apply.


## RS05.22 – Status- und Season-Guard-Negativtests erfolgreich (02.12.2026)

- Commit `f8f889e02ace2e6e40140e6bbe35d0a1465b47d1`: CI `AP-BR02 Preview Handler Check` Run #102 (`46813949639`) erfolgreich. Typecheck sowie alle Testgruppen PASS; darin enthalten sind die Negativtests für fehlende Trainings- und Spieltagsstatuswerte.
- Ein zusätzlicher Teilbackup-Test wurde in `restore-row-plan_test.ts` ergänzt: `seasonHistorySelected=false` erzeugt keine Season-Guard-Entscheidungen; der Row-Plan blockiert eine im Backup vorhandene Saison mangels expliziter Guard-Entscheidung mit `SEASON_GUARD_DECISION_REQUIRED`. Keine INSERT-Projektion, `deleteCount=0`, `executionEnabled=false`.
- Erster CI-Lauf für diesen neuen Test schlug ausschließlich beim Typecheck der Testdatei fehl (TypeScript-Union-Typ des Guard-Ergebnisses und Testparameter). Der Test wurde durch explizite Typisierung des synthetischen Guard-Ergebnisses korrigiert; keine Produktionslogik geändert.
- Korrigierter Commit `4eb07259c8825bc77a6ba19646c8249dc8f470f9`: CI `AP-BR02 Preview Handler Check` Run #104 (`46814738218`) erfolgreich. Typecheck und sämtliche Schritte PASS, einschließlich Row-Plan, Season-Guard und Autorisierungstests.
- Der Test ist rein synthetisch und ruft weder Supabase noch Netzwerk-/Datenbankoperationen auf. Es wurde kein DEV-Edge-Function-Deploy ausgelöst.
- Keine SQL/DDL/DML, keine Daten-/Storage-Writes, kein Apply/Restore, kein PROD-Deploy.

### Nächster Schritt
Read-only Integrationsprüfung eines echten **Teilbackup-Pakets ohne Kategorie `season_history`** in der DEV-Vorschau. Erwartung: keine Saison wird zur Wiederherstellung vorgeschlagen; falls Saisonzeilen dennoch im Snapshot vorhanden sind, müssen sie ohne Guard-Entscheidung blockiert bleiben. Zusätzlich prüfen, dass `write_count=0`, `deleteCount=0` und `executionEnabled=false) bleiben. Nur Vorschau, kein Apply. Falls kein passendes Testpaket vorhanden ist, zuerst klären, wie ein Testpaket ohne Datenbankänderungen sicher bereitgestellt werden kann.


## RS05.23 – Teilbackup-Preview ohne Saisonhistorie erfolgreich (02.12.2026)

- Read-only Praxistest in DEV mit einem Teilbackup für genau eine Mannschaft. Enthaltene Kategorien: `team_core`, `training`, `matchday`, `discipline_history`; ausdrücklich ausgeschlossen: `season_history` und `files_images`.
- Paketprüfung: 23 Datentabellen, 0 Assets / 0 Bytes; Snapshot vorhanden. Enthalten waren u.a. 4 positions, 25 players, 32 player_positions, 1 teams; 8 training_series, 21 trainings, 95 attendance, 85 training_players, 3 training_trainers, 59 training_responses; 14 matchdays, 42 nominations, 59 matchday responses, 3 matchday trainers, 10 recommendation runs und 160 recommendation players; 22 behavior events, 8 suspensions, 8 exceptions, 10 early resets und 7 nomination reminders.
- Keine `seasons` und keine `team_season_closure_audit` im Paket. Damit wurde die Teilbackup-Auswahl ohne Saisonhistorie im realen DEV-Paket bestätigt.
- Preview: „Vorschau vollständig – keine Änderungen ausgeführt“. Zusammenfassung: 0 Ergänzungen, 0 Aktualisierungen, 676 Beibehalten, 0 Konflikte, 676 Never-delete.
- Detaillierter Row-Plan: 0 INSERT, 0 UPDATE, 72 KEEP, 0 CONFLICT, 604 BLOCKED, 0 MANUAL_REVIEW, 0 DELETE. Die 72 KEEP-Zeilen liegen in den sechs Kernkandidaten; die übrigen 604 Zeilen werden wegen `TABLE_NOT_IN_CORE_V1_WRITE_SCOPE` blockiert. Insbesondere `teams`, `player_positions`, Anwesenheits-/Teilnahmetabellen und Disziplin-/Empfehlungsdaten sind nicht Teil des aktuellen V1-Schreibumfangs.
- Die unterschiedliche Zahl in der Tabellenübersicht (676 KEEP) und im Row-Plan (72 KEEP + 604 BLOCKED) ist erklärbar: Die Tabellenübersicht zeigt den unveränderten Datenvergleich; der Row-Plan erzwingt zusätzlich die engere V1-Schreib-Allowlist. Die UI muss diese beiden Perspektiven später eindeutig unterscheiden.
- Der Test bestätigt keine Schreibfunktion. `executionEnabled=false`, `deleteCount=0`; kein Restore/Apply ausgeführt. Kein SQL/DDL/DML, keine Daten-/Storage-Writes und kein PROD-Deploy.

### RS05.23 Ergebnis / Abschluss
- Der in RS05.22 vorgesehene read-only Teilbackup-Integrationstest ohne `season_history` ist durchgeführt und bestanden.
- Der synthetische Season-Guard-Test aus RS05.22 und der reale Teilbackup-Test ergänzen sich: Keine Saison wird aus der nicht ausgewählten Kategorie wiederhergestellt; Season-Guard bleibt fail-closed.
- Die Preview-Funktion bleibt read-only. Der echte Restore-Executor ist weiterhin nicht implementiert.

### Nächster Schritt – AP-BR02 Fertigstellungspfad
1. Bestehende Dokumentation und Testergebnisse als Grundlage behalten; keine Neuarchitektur/V2 beginnen.
2. Eine konsolidierte Restore-Abdeckungsmatrix für alle 25 Tabellen erstellen: je Tabelle fachlicher Umfang, Kategorie, INSERT/UPDATE/KEEP/BLOCKED, FK-Abhängigkeiten, Trigger-/Actor-Risiken und Teststatus.
3. Bereits geprüfte Tabellen-/Trigger-/RLS-/FK-Ergebnisse übernehmen; nur echte Lücken nachprüfen.
4. Danach den vorhandenen RPC-Entwurf und Execution Contract anhand der finalen Abdeckungsmatrix schließen.
5. Erst nach fachlicher Abnahme und separater Freigabe SQL/RPC implementieren; danach DEV-Restore- und Rollbacktests, UI-Abnahme und separate PROD-Freigabe.

### Verbindlicher Arbeits- und Handover-Prozess
- Vor jedem neuen AP-BR02-Arbeitsschritt zuerst dieses Handover und die referenzierten Artefakte prüfen.
- Jeden offenen Punkt gegen aktuellen Code, CI-Nachweise, DEV-Deployment und Nutzer-Praxistests verifizieren. Bereits erledigte Schritte nicht erneut durchführen.
- Status strikt unterscheiden: dokumentiert/entworfen, implementiert, CI-getestet, in DEV deployed, praktisch in DEV bestätigt, PROD freigegeben.
- Neue Ergebnisse mit Datum, Branch/Commit, Workflow-/Testreferenz, Ergebnis und Sicherheitsgrenze zeitnah hier dokumentieren.
- Den nächsten konkreten Schritt und dessen Abschlusskriterium jeweils aktualisieren.
- Keine SQL-/Schemaänderung ohne separate ausdrückliche Freigabe; keine PROD-Änderung ohne separate ausdrückliche Freigabe; kein Restore/Apply ohne separate ausdrückliche Freigabe.
- Keine Änderungen an diesem Handover als Ersatz für technische Verifikation darstellen. Nur nachweisbare Ergebnisse eintragen.


## RS05.24 – Vollständige Restore-Coverage-Matrix erstellt (04.12.2026)

- Neue Dokumentation auf `develop`: `docs/AP_BR02_RESTORE_COVERAGE_MATRIX_V1.md`.
- Commit der Matrix: `2f69766575d84e39d82b225e7de846ca1da65d2c`.
- Die Matrix gleicht den aktiven Exportvertrag mit der Kernmatrix, dem Read-only-Mapping, dem FK-Scope-Vertrag, `restore-row-plan.js` und `restore-execution-contract.js` ab.
- Exportumfang: 25 DB-Tabellen in fünf Datenkategorien; `files_images` ist separat und enthält keine DB-Tabelle, sondern Assets.
- V1-Schreibplan bleibt auf sechs Kernkandidaten beschränkt: `positions`, `players`, `seasons`, `training_series`, `trainings`, `matchdays`. `teams` ist Kontext-only. Die übrigen 18 DB-Tabellen bleiben im Row-Plan BLOCKED; Assets bleiben separat blockiert.
- Die Matrix übernimmt die bereits dokumentierten FK-/Scope-, Trigger-, Actor-, Saison- und Never-delete-Regeln. Es wurden keine Fachdaten oder neuen DB-Metadaten abgefragt; keine bereits erledigten Tests wurden wiederholt.
- **Konkrete Code-Abweichung festgehalten:** `restore-execution-contract.js` enthält `matchday_attendance.present` in seiner UPDATE-Feld-Allowlist, während `restore-row-plan.js` die gesamte Tabelle außerhalb des sechs-Tabellen-Scopes blockiert. Der zusätzliche Contract-Eintrag ist daher aktuell nicht erreichbar und keine Freigabe. Vor dem Executor muss diese Abweichung explizit entfernt oder fachlich geprüft und kontrolliert aufgelöst werden.
- Matrix und Handover sind Dokumentation, keine technische Ausführungsfreigabe. Keine SQL/DDL/DML, keine Daten-/Storage-Writes, kein Deploy, kein Apply/Restore, PROD unverändert.

### Ergebnis / Abschlusskriterium
- Der in RS05.23 geplante konsolidierte Tabellen-Coverage-Schritt ist dokumentiert und gegen den aktuellen Export- und Planercode abgeglichen.
- Die vollständige fachliche Write-Freigabe aller 25 Tabellen ist ausdrücklich **nicht** Ziel von V1. 18 Tabellen und Assets bleiben vorerst blockiert.
- Nächster Schritt: den bestehenden RPC-/Executor-Entwurf anhand der sechs Kernkandidaten und der neuen Matrix abschließen. Dabei nur noch offene konkrete Feld-/FK-/Guard-Regeln schließen und bereits dokumentierte Regeln nicht erneut aufrollen. Keine SQL-/RPC-Schreibimplementierung ohne separate Freigabe.


## RS05.31 – AP-BR02 Receipt-/Attempt-Grundlage in DEV ausgeführt (04.12.2026)

**Nutzerfreigabe:** ausdrückliche Freigabe zur Ausführung der vorbereiteten Receipt-/Attempt-Migration in Supabase DEV erteilt.

### Ausführung
- Zielprojekt: Supabase DEV `pzazqvvoruqnqhcorbwx`; PROD `qdugtpzgefpswnnqbusd` nicht angesprochen.
- Migration: `ap_br02_restore_receipt_attempt_foundation_dev`.
- Supabase-Ledger-Version: **`20261204145315`**; Supabase bestätigte die Ausführung erfolgreich.
- Schema `ap_br02_private` mit `restore_receipts` und `restore_attempts` angelegt.

### Postflight / Sicherheit
- Beide Tabellen vorhanden und leer (0 Zeilen).
- RLS und FORCE RLS aktiv; keine RLS-Policies.
- Kein Schema-USAGE und kein Tabellenzugriff (SELECT/INSERT/UPDATE/DELETE) für `anon`, `authenticated` oder `service_role`.
- PK/FK-Struktur, Constraints und Kommentare über Tabellenmetadaten geprüft.
- Keine Receipt-/Attempt-Datensätze angelegt; keine fachlichen Daten oder Storage-Objekte verändert.
- Keine RPC angelegt und kein Edge-Function-Deploy ausgeführt.

### Release-Dokumentation
- Migration: `supabase/migrations/20261204063000_ap_br02_restore_receipt_attempt_foundation_dev.sql`
- Rollback: `supabase/rollback/20261204063000_ap_br02_restore_receipt_attempt_foundation_dev_rollback.sql` (vorbereitet, nicht ausgeführt)
- Dossier: `docs/AP_BR02_RECEIPT_ATTEMPT_FOUNDATION_DEV_2026-12-04.md`
- `DB_CHANGELOG.md` und `DB_MIGRATION_LOG.md` mit Ledger-Version und Postflight ergänzt.

### Status / nächste Arbeit
- Receipt-/Attempt-Speicher: **DEV implementiert**.
- Receipt-Erstellungs-RPC, Apply-RPC, serverseitige Apply-Berechtigungsprüfung, Fingerprint-Kanonisierung, Preview-Anbindung und echte Replay-/Rollback-Integrationstests: offen.
- PROD unverändert; jede PROD-Übernahme bleibt separat freigabepflichtig.


## RS05.32 – Receipt-Erstellungs-RPC V1 vorbereitet (04.12.2026)

**Status: SQL und statische Tests auf develop versioniert; NICHT in Supabase ausgeführt; keine Edge Function deployed.**

### Dateien
- Migration: `supabase/migrations/20261204160000_ap_br02_restore_receipt_issue_rpc_v1.sql`
- Rollback: `supabase/rollback/20261204160000_ap_br02_restore_receipt_issue_rpc_v1_rollback.sql`
- Statischer Migrationstest: `supabase/functions/ap-br02-restore-preview/receipt-rpc-migration_test.ts`
- CI erweitert: `.github/workflows/ap-br02-preview-handler-check.yml`

### Inhalt / Sicherheit
- Private SECURITY DEFINER-Implementierung `ap_br02_private.issue_restore_preview_receipt_v1` plus schmaler öffentlicher PostgREST-Wrapper `public.ap_br02_issue_restore_preview_receipt_v1`.
- Actor ausschließlich über `auth.uid()`; feste `search_path`.
- Teamadmin über bestehendes `is_team_admin(team_id)`; Vereinsadmin nur mit bestätigter Clubberechtigung, `can_manage_club_context` und explizitem `user_club_context`.
- Nur `authenticated` erhält EXECUTE auf dem Wrapper; `PUBLIC`, `anon` und `service_role` sind entzogen. Private Implementierung hat keinen API-Rollen-EXECUTE-Grant.
- 15-Minuten-TTL aus demselben `transaction_timestamp()`; identische Ausgabeanfragen werden transaktionsgesperrt und erhalten denselben noch gültigen Receipt.
- Paket-/Snapshot-Version fest auf 1/16; Hashformate und Eingabegrößen werden validiert.
- **Fail-closed:** Die aktuelle Preview liefert noch keine stabilen Konflikt-IDs. Daher werden bis zur Implementierung serverseitiger Konflikt-IDs nur leere Skip-Konfliktlisten akzeptiert.
- Keine Fachdaten-Writes; diese RPC erstellt ausschließlich Receipt-Kontrolldaten.

### Wichtige Grenze
Die RPC beweist allein noch nicht, dass die übermittelten Fingerprints aus einer echten serverseitigen Vorschau stammen. Vor der produktiven Nutzung müssen Preview-Edge-Integration und Apply zwingend Paket, Preview, Zielzustand und Konflikt-IDs serverseitig kanonisch neu berechnen und gegen den Receipt prüfen. Die bestehende Preview wurde in diesem Schritt nicht verändert.

### Test- und Ausführungsstatus
- Statischer Deno-Vertragstest ergänzt und in CI-Workflow aufgenommen.
- Testlauf/CI-Ergebnis: ausstehend.
- SQL-Migration statisch auf zentrale Sicherheitsmerkmale geprüft; keine Ausführung.
- Supabase DEV-Migration: **nicht ausgeführt**.
- Postflight: offen.
- Edge Function: nicht geändert/deployed.
- PROD: unverändert.

### Nächste Schritte
1. CI-Ergebnis des statischen Migrationstests prüfen und SQL-Syntax kontrolliert validieren.
2. Nach separater Freigabe Migration in DEV ausführen, anschließend RPC-Grants, Auth-Kontext, TTL, Replay und Negativfälle praktisch testen.
3. Preview-Handler um serverseitige Fingerprint-Bildung und Receipt-Ausgabe erweitern; stabile Conflict-IDs ergänzen.
4. Erst danach Apply-RPC/Executor anbinden. Kein echter Restore ist durch RS05.32 möglich.


### RS05.32 – CI-Nachtrag (04.12.2026, 17:xx)

- Erster CI-Lauf #106 zeigte zwei Testfehler im neu hinzugefügten statischen Migrationstest: zunächst fehlte das explizite Lese-Recht auf die SQL-Quelldatei; danach passten zwei Assertions noch zur alten Konfliktlisten-Validierung.
- Korrekturen: CI-Schritt erhielt eng begrenztes `--allow-read` nur für die konkrete Migration; Testassertions wurden auf die aktuelle Fail-closed-Regel (Konfliktliste muss leer sein) angepasst.
- Zusätzlich wurde die Versionsprüfung gehärtet: `IS DISTINCT FROM` weist nun auch NULL für Paket-/Snapshot-Versionen ab.
- **CI Run #110:** `AP-BR02 Preview Handler Check` erfolgreich; alle bisherigen Deno-Checks plus Receipt-Migrationstest PASS.
- **DEV Web-Deploy Run #2080:** erfolgreich; deployt nur den Web-Stand auf DEV. Keine Supabase-Edge-Function wurde deployed.
- Commit der letzten Test-/Versionskorrektur: `e918e558d7774871c69e8b1e8b0d2f2104e5ce94`.
- Die SQL-Migration wurde weiterhin **nicht ausgeführt**. CI bestätigt nur statische Quelltextmerkmale, keine PostgreSQL-Syntax-/Laufzeit-/Grant-Prüfung.


## RS05.33 – Receipt-Club-Bindung geprüft und CI korrigiert (04.12.2026)

- Read-only Prüfung der Constraints auf `ap_br02_private.restore_receipts` / `restore_attempts`: Der vorhandene Unique-Key und der exakte Attempt-FK enthalten Preview-ID, Actor, Team, Paket-/Preview-/Ziel-Fingerprint und Contract-Version, aber **nicht** `selected_club_id`.
- Die Receipt-RPC wurde deshalb in ihrer versionierten SQL-Quelle korrigiert: `selected_club_id` wird für jeden Team-Receipt aus `teams.club_id` serverseitig kanonisiert. Derselbe Wert wird für Receipt-Lookup, Insert und Antwort verwendet. Der eingehende Clubkontext bleibt Teil der Vereinsadmin-Berechtigungsprüfung; falscher Club wird abgewiesen. Bestehende Tabellen-Constraints bleiben unverändert.
- Statischer Regressionstest für kanonischen Club-Anker ergänzt. Ein erster Lauf scheiterte nur an einem überescaped Regex im Test; Regex korrigiert.
- **CI Run #113:** `AP-BR02 Preview Handler Check` erfolgreich, einschließlich Receipt-Migrationstest.
- **DEV Web-Deploy Run #2084:** erfolgreich; nur Web-App deployt. Keine Supabase-Edge-Function.
- Die SQL-Migration `20261204160000_ap_br02_restore_receipt_issue_rpc_v1.sql` bleibt **nicht ausgeführt**. Keine RPC, keine Receipt-Daten, keine DB-Writes; PROD unverändert.
- Sämtliche SQL-Quellen und Rollbacks bleiben separat versioniert. Die geplante RPC-Migration ist im `DB_MIGRATION_LOG.md` als „Geplant / Nicht ausgeführt“ eingetragen; DEV und PROD erhalten später getrennte Ausführungsnachweise.

### Nächster Schritt
Kontrollierte SQL-Syntax-/Definitionsprüfung und danach – nur nach separater ausdrücklicher Freigabe – Ausführung der Receipt-RPC-Migration in DEV mit Postflight der Funktionsdefinitionen, ACLs und Negativ-/Positivfällen. Kein Restore/Apply.


## RS05.34 – Abschließender statischer und DEV-Strukturabgleich der Receipt-RPC (05.12.2026)

- Read-only DEV-Prüfung: PostgreSQL 17.6; public.teams.id ist UUID NOT NULL, teams.club_id ist UUID NULL und per validiertem FK an clubs(id) gebunden.
- Receipt-/Attempt-Constraints und Spalten wurden mit der Migration abgeglichen. Der Receipt-Unique-Key und der exakte Attempt-FK enthalten dieselben Bindungsfelder; selected_club_id bleibt separat über clubs(id) abgesichert. Die RPC speichert dafür den serverseitig aufgelösten Team-Club-Anker.
- Bestehende Berechtigungsfunktionen is_team_admin(uuid) und can_manage_club_context(uuid) sind SECURITY DEFINER, Owner postgres, fester search_path=pg_catalog, public; beide sind für authenticated ausführbar.
- restore_receipts und restore_attempts: RLS und FORCE RLS aktiv; keine Policies; keine Tabellenrechte für API-Rollen.
- SQL-Härtung: private RPC wird mit CREATE FUNCTION statt CREATE OR REPLACE FUNCTION angelegt; EXECUTE wird ausdrücklich auch für authenticated entzogen. Öffentlicher Wrapper wird ebenfalls mit CREATE FUNCTION angelegt und erhält EXECUTE nur für authenticated.
- Statischer Migrationstest entsprechend erweitert. CI Run #115 erfolgreich (alle Prüfschritte einschließlich Receipt-Migrationstest). DEV-Web-Deploy Run #2091 erfolgreich; nur Web-App, keine Supabase-Edge-Function.
- Migration nicht ausgeführt. Es existiert weiterhin keine Receipt-RPC; keine DB-Objekte/Daten wurden durch diesen Schritt verändert; PROD unverändert.
- Einschränkung: CI prüft SQL-Quelltext statisch. Eine echte PostgreSQL-Parser-/Laufzeitprüfung der noch nicht angelegten Funktion wurde nicht durchgeführt. Diese kann erst mit kontrollierter Migration und anschließendem Postflight vollständig belegt werden.
- Git-Commits: SQL-Härtung 5bd96211522ef2a9c6986dc1448f0fc3e9925085; Test c8bcf892c5b8eb5c50cfd08197e977cb5d849cc6.
- Ergebnis: Code-/Strukturreview abgeschlossen; Migration zur DEV-Ausführung vorbereitet, jedoch nicht ausgeführt. Vor Ausführung separate Freigabe erforderlich.


## RS05.36 – Receipt-Issue-RPC V1 in DEV ausgeführt (05.12.2026)

- Nutzerfreigabe zur DEV-Ausführung lag vor.
- Migration erfolgreich ausgeführt: Ledger-Version 20261205045216, Name ap_br02_restore_receipt_issue_rpc_v1.
- Angelegt: private Implementierung ap_br02_private.issue_restore_preview_receipt_v1(...) und öffentlicher Wrapper public.ap_br02_issue_restore_preview_receipt_v1(...).
- Postflight: beide Funktionen vorhanden, SECURITY DEFINER, Owner postgres, fester search_path pg_catalog, public, ap_br02_private, auth.
- ACL verifiziert: private Funktion ausschließlich postgres; Wrapper postgres + authenticated. Kein EXECUTE für PUBLIC, anon oder service_role.
- selected_club_id-Spaltenkommentar entspricht dem kanonischen Team-Club-Anker.
- Receipt-/Attempt-Tabellen weiterhin RLS + FORCE RLS; beide leer (0 Receipt-, 0 Attempt-Datensätze).
- Keine Fachdaten verändert, keine Receipt-Ausgabe durch Test, kein Apply/Restore. PROD unverändert.
- Rollback-Datei ist versioniert, wurde nicht ausgeführt.
- Noch offen: authentifizierte Positiv-/Negativtests (Teamadmin und Vereinsadmin), Receipt-Reuse und TTL; anschließend erst Anbindung an die vorhandene Vorschau. Kein Apply.


## RS05.37 – Receipt-Eignungsprüfung vereinheitlicht und CI-Regressionstest ergänzt (05.12.2026)

- Ausgangspunkt: echter DEV-Previewtest eines Vereinsbackups mit genau einer Mannschaft. Paketprüfung und Vorschau vollständig; Row-Plan: 72 KEEP, 604 BLOCKED, 0 Konflikte, 0 Review, 0 Deletes. Die Detailgründe für `teams` und `player_positions` bestätigen ausdrücklich `TABLE_NOT_IN_CORE_V1_WRITE_SCOPE`.
- Abgleich mit `AP_BR02_RESTORE_COVERAGE_MATRIX_V1.md`: Das ist erwartetes V1-Verhalten. `teams` ist Kontext-only; nur sechs Kernkandidaten gehören zum V1-Schreibumfang. Die weiteren Tabellen bleiben absichtlich blockiert. Keine Änderung der Write-Allowlist und keine Freigabe zusätzlicher Tabellen.
- Codeabweichung behoben: `index.ts` hatte die Receipt-Eignung lokal und strenger geprüft als die vorhandene zentrale Funktion `canIssuePreviewReceipt`. Der Handler verwendet jetzt diese zentrale Funktion. Damit sind `ready` und `manual_review` bei 0 Konflikten und 0 blockierten Zeilen konsistent zulässig; blockierte Pläne (einschließlich erwarteter Nicht-Core-Tabellen), Konflikte, unaufgelöste Actor-Referenzen, ausgewählte Assets, unvollständige oder nicht bereite Previews bleiben ausgeschlossen.
- Reine Regressionstests ergänzt: Ready zulässig; Manual Review ohne Blockierungen zulässig; 604 absichtlich blockierte Zeilen unzulässig; Konflikte, Actor-/Asset-Gates, unvollständige und nicht bereite Previews unzulässig.
- CI-Workflow erweitert, damit der neue Test tatsächlich ausgeführt wird.
- Commitfolge auf `develop`: `00b6ef7bdd9812f443beb62af0ec9a9ce1938a79` (Handler nutzt zentrale Receipt-Prüfung), `1e1b11a373d61020127aea4acd785985e4bf5956` (Regressionstest), `f840d9b166577da559f6a894e692e407af9b18c3` (CI-Testschritt).
- **CI Run #125** `47486878922`: erfolgreich. Typecheck, bestehende Testgruppen, neue Receipt-Eignungstests und statischer Receipt-RPC-Migrationstest PASS.
- Deploy DEV Run #2110 `47486878968`: Web-Deploy-Workflow, kein Supabase-Edge-Function-Deploy. Der Receipt-Handler in Supabase DEV bleibt daher auf der zuvor bereitgestellten Version 9; die neue Handler-Änderung ist nur auf `develop` versioniert und CI-getestet.
- Keine SQL/DDL/DML, keine Daten-/Storage-Writes, keine Receipt-/Attempt-Datensätze, kein Apply/Restore, kein PROD-Deploy. DEV-Datenbank und PROD unverändert.
- Konsequenz für den aktuellen Test: Der Row-Plan mit 604 absichtlich blockierten Zeilen bleibt **nicht receipt-fähig**. Das ist beabsichtigt und wird nicht durch Aufweichen der Blockierungsregel umgangen. Ein Receipt-Test benötigt ein vollständiges Preview-Paket, dessen Row-Plan innerhalb der bestehenden V1-Allowlist keine blockierten Zeilen erzeugt. Ein positiver echter HTTP-Receipt-Test steht weiterhin aus.

### Nächster Schritt
- Separates, für die bestehende V1-Allowlist geeignetes DEV-Testpaket identifizieren bzw. vorbereiten und den echten authentifizierten HTTP-Aufruf einschließlich Receipt-Ausgabe und Replay prüfen. Keine SQL-/PROD-/Apply-Änderungen.


## RS05.38 – Receipt bei vollständiger Vorschau mit bewusst ausgeschlossenen Tabellen: Semantikprüfung (05.12.2026)

**Status: Read-only Code-/Vertragsprüfung; keine Codeänderung, kein Deploy, keine SQL-/DB-/Storage-Aktion.**

### Geprüfte Semantik
- `makePreviewEnvelope()` setzt `status=read_only_ready` und `complete=true`, wenn alle erforderlichen Zieltabellen vollständig gelesen wurden und keine Read-Fehler vorliegen. Diese Felder beschreiben die Vollständigkeit der **Vorschau-/Datenlesung**, nicht die Restore-Freigabe jeder Backup-Tabelle.
- `buildRestoreRowPlan()` bewertet separat die Restore-Fähigkeit. Der Plan wird `blocked`, sobald eine Zeile blockiert ist. Nicht-Kerntabellen erhalten `TABLE_NOT_IN_CORE_V1_WRITE_SCOPE`; dies ist bei den 18 Tabellen außerhalb des V1-Kernumfangs eine bewusste Ausschlussentscheidung und nicht automatisch ein fehlerhafter oder unvollständiger Preview-Read.
- Die Receipt-Prüfung verlangt derzeit `rowPlan.status=ready|manual_review` und `counts.blocked=0`. Damit vermischt sie Vorschau-Vollständigkeit und Restore-Ausführbarkeit und verhindert einen Receipt für eine vollständig gelesene, korrekt deklarierte Vorschau, sobald das Paket erwartungsgemäß Nicht-Core-Tabellen enthält.
- Der synthetische `buildRestoreExecutionPlan()` ist separat und fail-closed: Er lehnt `operation=blocked` ab. Das ist für den späteren Apply wichtig; ein Receipt allein darf blockierte Datensätze nicht in ausführbare Operationen verwandeln.
- Die Receipt-RPC speichert Paket-, Preview- und Ziel-Fingerprints und verlangt, dass Apply diese serverseitig neu berechnet und vergleicht. Sie führt selbst keine fachlichen Restore-Writes aus. Die aktuelle Apply-/Executor-Implementierung existiert noch nicht.

### Fachliche Bewertung
Ein Receipt darf künftig eine **vollständige Vorschau quittieren**, auch wenn die Vorschau ausdrücklich ausgewiesene, absichtlich nicht wiederherstellbare Tabellen enthält. Das ist aber nur sicher, wenn Receipt und spätere Apply-Freigabe klar getrennte Bedeutungen haben:
1. `preview_complete`: alle für die gewählte Kategorie erforderlichen Ziel-Daten wurden vollständig und im richtigen Teamkontext gelesen.
2. `restore_plan_status`: `ready`, `manual_review` oder `blocked`; beschreibt, was V1 überhaupt wiederherstellen darf.
3. `excluded_rows`: jede absichtlich ausgeschlossene Zeile bleibt im Fingerprint/Preview sichtbar und wird als nicht wiederherstellbar ausgewiesen.
4. Receipt bestätigt ausschließlich die exakt angezeigte Vorschau. Er ist **keine** Berechtigung, blockierte Zeilen zu schreiben.
5. Ein späterer Apply muss die sechs V1-Kerntabellen strikt allowlisten, nur deren zulässige INSERT-/UPDATE-/KEEP-Entscheidungen übernehmen und alle ausgeschlossenen Tabellen/Zeilen explizit überspringen oder als nicht ausführbar behandeln. Unerwartete Blockierungsgründe, Scope-Fehler, ungültige Daten, Konflikte oder unvollständige Reads müssen weiterhin fail-closed stoppen. Die aktuelle Execution-Contract-Funktion lehnt Blocked-Operationen noch ab; ihre spätere Apply-Integration muss daher einen expliziten, geprüften Umgang mit bekannten V1-Ausschlüssen erhalten, statt Blockierungen pauschal zu ignorieren.

### Auswirkungen der Tabellen (in Alltagssprache)
- `teams`: Das Team selbst wird nicht aus dem Backup angelegt oder überschrieben. Das passende Team muss bereits existieren.
- `player_positions`: Die Zuordnung Spieler ↔ Position wird nicht importiert. Spieler können daher wiederhergestellt sein, ohne dass ihre Positionszuordnungen aus dem Backup übernommen werden.
- Trainings-/Spielteilnahmen und Rückmeldungen: Historische Anwesenheiten, Nominierungen, Trainerzuordnungen und Rückmeldungen werden nicht importiert.
- Sperren, Disziplin- und Empfehlungsverläufe sowie Auditdaten: Diese bleiben im Zielbestand unangetastet; das Backup ergänzt sie in V1 nicht.
- Die sechs Kernkandidaten sind `positions`, `players`, `seasons`, `training_series`, `trainings`, `matchdays`. `seasons` bleibt Guard-pflichtig; die übrigen Feld-/FK-/Triggerprüfungen und der spätere Executor bleiben zwingend.

### Ergebnis / Entscheidungsvorschlag
- Die 604 bekannten V1-Ausschlüsse des getesteten Pakets sind kein Grund, eine vollständige Vorschau als unvollständig zu bezeichnen.
- Die Blockierung dieser Tabellen bleibt unverändert. Es wird keine Write-Allowlist erweitert.
- Empfohlene nächste Änderung: Receipt-Eignung auf die Vollständigkeit und Integrität der Vorschau ausrichten und die Restore-Fähigkeit separat ausweisen. Vor Codeänderung müssen die erlaubten Blockierungsgründe eng und exakt definiert werden; keinesfalls `rowPlan.status=blocked` pauschal akzeptieren.
- UI muss künftig klar zwischen „vollständig geprüft“, „für V1 wiederherstellbar“ und „bewusst nicht enthalten“ unterscheiden. Die bisherige Tabellenübersicht „Beibehalten“ darf nicht als Aussage verstanden werden, dass diese Zeilen später tatsächlich importiert/aktualisiert werden.
- Keine Änderung am Code oder an der Datenbank in diesem Prüfschritt. DEV und PROD unverändert.

### Nächster Schritt
- Einen eng begrenzten Receipt-Vertrag entwerfen und mit Tests absichern: Receipt bei vollständiger Vorschau mit ausschließlich erwarteten V1-Ausschlüssen zulassen; bei unerwarteten Blockierungsgründen, Scope-/Validierungsfehlern, Konflikten, Actor-/Asset-Gates oder unvollständigen Reads weiterhin ablehnen. Parallel festlegen, wie Apply später die bekannten Ausschlüsse explizit überspringt, ohne sie auszuführen. Erst nach Review eine Codeänderung auf `develop`; keine SQL-/PROD-/Apply-Aktion.


## RS05.39 – Receipt-/RPC-Ausrichtung auf Snapshot v17 (05.12.2026)

**Status: Migration in Supabase DEV erfolgreich ausgeführt; Edge Function DEV v11 aktiv; CI-Prüfung für Snapshot-v17-Migration ergänzt. Kein PROD-Deploy, kein Restore/Apply.**

### Anlass
- Der Backup-Export und der Restore-Paketvalidator verwenden Snapshot-Version 17.
- Die Receipt-RPC und die Constraint-Prüfung der Tabelle `ap_br02_private.restore_receipts` waren noch auf Snapshot-Version 16 festgelegt.
- Damit hätte die Vorschau für ein gültiges v17-Paket keinen Receipt ausstellen können.

### Umsetzung
- Neue Migration: `supabase/migrations/20261205182000_ap_br02_restore_receipt_snapshot_v17_dev.sql`.
- Die private Receipt-Funktion und der öffentliche authentifizierte Wrapper bleiben in ihrer bestehenden Sicherheitsform erhalten; die Versionsprüfung akzeptiert jetzt Package v1 / Snapshot v17.
- Die Constraint `restore_receipts_snapshot_version_check` wurde von `snapshot_version = 16` auf `snapshot_version = 17` angepasst.
- Die Migration ändert keine fachlichen Tabellen, Spieler-, Trainings-, Spieltags- oder Storage-Daten.
- Statischer Migrationstest: `supabase/functions/ap-br02-restore-preview/receipt-rpc-snapshot-v17-migration_test.ts`.
- Der AP-BR02-CI-Workflow führt den neuen Test aus.
- `supabase/functions/ap-br02-restore-preview/index.ts` übergibt beim Receipt-Aufruf nun `p_snapshot_version: 17`.

### Verifikation
- DEV-Projekt `pzazqvvoruqnqhcorbwx` war `ACTIVE_HEALTHY`.
- Migration `ap_br02_restore_receipt_snapshot_v17_dev` erfolgreich ausgeführt; Supabase bestätigte `success=true`.
- Postflight: Constraint-Definition bestätigt `CHECK (snapshot_version = 17)`.
- Postflight: Receipt-Tabelle enthielt 0 Datensätze; keine bestehenden Receipts mussten migriert werden.
- Edge Function `ap-br02-restore-preview`: Version 11, `ACTIVE`, `verify_jwt=true`.
- Die deployte Funktion enthält die acht benötigten Quell-Dateien einschließlich des Receipt-v17-Aufrufs.
- Der CI-Lauf für den Commit mit dem neuen Migrationstest wurde gestartet; Abschlussstatus wird separat nachgetragen.
- GitHub-Commits:
  - Migration: `ed13edc1f06088b19b86ec15901cea6655c1b217`
  - Receipt-v17-Aufruf: `164ea5e08679cf4f94c4802ebb06b3418b665fcd`
  - Migrationstest: `851e89fae43de4f162afa7f0b4af2d8a4b510ee5`
  - CI-Erweiterung: `9150fb9192c6be70c07b628b0ef77c65601bdacd`

### Grenzen / nächster Nachweis
- Ein echter authentifizierter HTTP-Aufruf mit einem gültigen Snapshot-v17-Backup wurde in diesem Schritt noch nicht durchgeführt.
- Die Receipt-RPC ist keine Restore-Funktion. Sie führt keine fachlichen INSERT-/UPDATE-/DELETE-Operationen aus.
- Die bekannte Trennung zwischen vollständiger Preview und V1-Write-Allowlist bleibt bestehen. Blockierte Nicht-Core-Tabellen werden durch diese Änderung nicht ausführbar.
- Kein Apply/Restore, keine Storage-Writes, keine PROD-Aktion.


## RS05.40 – Diagnosepfad für fehlgeschlagene Zielvorschau (05.12.2026)

**Status: Diagnoseänderung auf develop; Edge Function DEV v12 aktiv; Deploy DEV für Frontend-Commit läuft/zuletzt gestartet. Kein PROD-Deploy, kein Restore/Apply.**

### Anlass
- Der Browser zeigte bei einem HTTP-Fehler der Edge Function nur die generische Meldung „Edge Function returned a non-2xx status code“.
- Dadurch war nicht erkennbar, ob Paketprüfung, Berechtigung, Ziel-SELECT, Scope-Prüfung, Planerstellung oder Receipt-Ausstellung fehlschlug.

### Umsetzung
- `supabase/functions/ap-br02-restore-preview/index.ts` protokolliert jetzt beim unerwarteten Fehler eine interne Stufe (`error_stage`) und gibt zusammen mit `PREVIEW_FAILED` einen nicht-sensiblen Stufenhinweis zurück.
- Die Stufen sind: Request-/Paketprüfung, Autorisierung, Ziel-SELECT, Scope-Prüfung, Planerstellung und Receipt.
- `index.html` liest bei einem fehlgeschlagenen Functions-Aufruf – soweit vom Client verfügbar – den JSON-Fehlerkörper und zeigt Fehlercode, Stufe und HTTP-Status an. Falls kein JSON-Fehlerkörper vorliegt, bleibt eine verständliche Fallback-Meldung.
- Es werden keine SQL-/Schemaänderungen vorgenommen. Die Diagnose gibt weder Dateninhalte noch IDs oder Credentials aus.

### Verifikation
- Edge Function `ap-br02-restore-preview` direkt in DEV auf Version 12 deployed; Status ACTIVE, `verify_jwt=true`.
- AP-BR02 Preview Handler Check für Edge-Commit `bc575d8cf6cad3c46c0a1ad0182ea5c63f1b2e48`: erfolgreich (Run `47564393408`).
- Deploy DEV für Frontend-Commit `18a83a46a17383ea7fa1091241852f31d86db068`: gestartet; Abschlussstatus separat prüfen.
- Der echte authentifizierte Vorschau-Aufruf wurde noch nicht wiederholt. Daher ist die ursprüngliche Ursache weiterhin offen.

### Nächster Schritt
- Nach erfolgreichem Deploy DEV denselben Backup-Vorschau-Aufruf mit Mannschaftsadmin wiederholen.
- Den nun angezeigten Fehlercode / die Stufe zurückmelden. Danach gezielte Fehlerbehebung; keine erneute Wiederholung vor Ermittlung der Diagnose.
- Kein Apply/Restore. PROD bleibt unverändert.


## RS05.41 – Backup-Exporter auf Snapshot v17 angeglichen (05.12.2026)

**Status: Ursache identifiziert; Backup-Edge-Function in DEV auf Version 5 deployed und verifiziert. Kein Restore/Apply, keine fachlichen Datenänderungen, kein PROD-Deploy.**

### Befund
- Die Restore-Preview war bereits korrekt auf Snapshot-Version 17 eingestellt.
- Der tatsächlich aktive DEV-Backup-Exporter `create-backup-package` war dagegen noch Version 4 und erzeugte im Paketmanifest weiterhin `snapshot.version = 16`.
- Damit wurde ein technisch gültiges, frisch erstelltes Backup vom Restore-Preflight mit `RESTORE_PREFLIGHT_SNAPSHOT_VERSION_UNSUPPORTED` abgewiesen.
- Das Problem lag somit nicht an der Mannschaftsadmin-Rolle oder an den Backup-Daten, sondern an einem nicht synchronisierten DEV-Deployment des Exporters.

### Umsetzung
- Quelle auf `develop` geprüft: `supabase/functions/create-backup-package/index.ts` erzeugt Snapshot-Version 17 und enthält die Audit-Export-Abhängigkeit.
- DEV Edge Function `create-backup-package` mit beiden benötigten Dateien deployed:
  - `index.ts`
  - `audit-export-contract.ts`
- Neue DEV-Version: **5**, Status `ACTIVE`, `verify_jwt=true`.
- Postflight aus der tatsächlich deployten Funktion: Snapshot-Version 17 vorhanden, Snapshot-Version 16 nicht vorhanden; Kategorie `audit_history` ist vorhanden.

### Auswirkung auf vorhandene Backups
- Bereits erstellte ZIP-Backups werden durch das Deployment nicht verändert und bleiben Snapshot v16.
- Für den nächsten Praxistest muss nach diesem Deployment ein **neues Backup** erstellt und geprüft werden. Dieses neue Paket sollte Snapshot v17 enthalten.
- Das alte Backup nicht überschreiben oder als v17 behandeln.

### Nächster Schritt
1. Als Mannschaftsadmin in DEV ein neues Backup derselben Mannschaft erstellen.
2. Dieses neue Backup direkt prüfen und „Nur Vorschau erstellen“ ausführen.
3. Bei Erfolg Vorschauzahlen und Receipt-Nachweis kontrollieren. Bei erneutem Fehler den neuen Fehlercode melden.
- Kein Apply/Restore. PROD unverändert.


## RS05.42 – Clientseitigen Restore-Preflight auf Snapshot-Version 17 ausrichten (05.12.2026)

- Fehlerursache abschließend lokalisiert: Die Backup-Prüfung scheitert bereits im Browser, bevor `ap-br02-restore-preview` aufgerufen wird.
- `index.html` lädt `./src/backup/restore-planner.js` dynamisch und ruft dort `inspectRestoreArchive(decryptedArchive)` auf.
- Der Client-Validator `src/backup/restore-planner.js` stand noch auf `SNAPSHOT_VERSION = 16`, während der aktive DEV-Exporter `create-backup-package` Version 5 Snapshot-Version 17 erzeugt und die serverseitige Restore-Preview ebenfalls Version 17 erwartet.
- Dadurch wurde jedes neu exportierte v17-Paket bereits lokal mit `SNAPSHOT_VERSION_UNSUPPORTED` abgewiesen; der Vorschau-Button konnte folglich nicht erreicht werden.
- Clientseitige Konstante auf Version 17 angehoben (Commit `6dff65033893344426b7954a0e78d571f0a596ff`).
- Synthetisches Preflight-Testfixture in `docs/dev-tests/ap-br02-restore-preflight.html` ebenfalls von Snapshot-Version 16 auf 17 angepasst (Commit `c29155fdbdb28c39d0f915ab733de673deeaa83d`).
- Keine Änderung an Restore-Schreibumfang, Ausführungsfreigaben, Datenbank oder PROD.
- Nächste Verifikation: DEV-Deploy des Frontends, Preflight-Test mit frisch erzeugtem v17-Backup; danach erst erneuter Read-only-Vorschauaufruf.


## RS05.43 – Erfolgreicher praktischer DEV-Test von Snapshot v17 (05.12.2026)

**Status: Paketprüfung und vollständige Read-only-Zielvorschau praktisch erfolgreich. Kein Apply/Restore, keine fachlichen Datenänderungen, keine Storage-Writes, kein PROD.**

### Testdurchlauf
- Mannschaftsbackup für Club TuS Hoberge / Team DEV Mannschaft.
- Backup erstellt am 05.12.2026 um 22:00:14.
- Paketprüfung im Browser erfolgreich: Schema, ausgewählte Tabellen, IDs, interne Referenzen, ZIP-Einträge, Asset-Manifest und tatsächliche Asset-Byte-Größen geprüft.
- Paket: 25 Datentabellen, 5 Assets, 465,7 KB Assetdaten.
- UI bestätigte: „Backup entschlüsselt und AP-BR02-Paketprüfung bestanden – es wurde nichts wiederhergestellt.“
- Zielvorschau: „Vorschau vollständig – keine Änderungen ausgeführt.“
- Vorschau-Ergebnis: 0 Ergänzen, 0 Aktualisieren, 73 Beibehalten, 0 Konflikte, 604 Blockiert, 0 manuell zu prüfen, 0 Löschungen.
- Die 73 Beibehalten entfallen auf die sechs V1-Kerntabellen: positions 4, players 25, training_series 8, trainings 21, matchdays 14, seasons 1.
- Die 604 blockierten Zeilen liegen in Tabellen außerhalb des aktuellen V1-Writer-Umfangs. Sie sind nicht als fehlerhafte Backup-Daten zu interpretieren.
- Assets wurden validiert, aber Asset-Restore ist nicht aktiviert.
- Die vier Audit-History-Tabellen wurden in diesem konkreten Testnachweis nicht gesondert sichtbar bestätigt; ihre tatsächliche Paketaufnahme bleibt separat zu verifizieren.

### Konsequenz
- Snapshot-v17-Preflight und vollständige Read-only-Vorschau sind praktisch bestätigt.
- Der Test ist ausdrücklich kein Restore-Test und erteilt keine Freigabe zur Ausführung.
- Kein PROD-Deploy und keine Datenbankänderung.

## RS05.44 – Read-only-Prüfung der Spieltagsanwesenheit `matchday_attendance` (05.12.2026)

**Status: DEV-Schema und Anwendungspfad geprüft; Tabelle bleibt außerhalb des V1-Writer-Umfangs. Keine SQL-Ausführung, keine Datenbankänderung, kein Apply/Restore, kein PROD.**

### DEV-Schema
- Tabelle: `public.matchday_attendance`
- DEV-Zeilenanzahl zum Prüfzeitpunkt: 59.
- Primärschlüssel: `(matchday_id, player_id)`.
- Felder:
  - `matchday_id` (UUID, FK auf `matchdays.id`)
  - `player_id` (UUID, FK auf `players.id`)
  - `present` (Boolean)
  - `updated_at` (timestamptz, Default `now()`)
- RLS ist aktiviert.
- Keine zusätzlichen CHECK-Constraints oder Unique Keys wurden in der Tabellenübersicht ausgewiesen.

### Anwendungssemantik
- Die App lädt die Zeilen je Spieltag und baut daraus die Spieltags-Anwesenheitskarte `md.attendance[player_id]`.
- Einzelne Rückmeldungen werden mit Upsert auf Konfliktziel `(matchday_id, player_id)` gespeichert.
- „Alle als anwesend/abwesend“ schreibt die Anwesenheit für die aktuell nominierten Spieler (`md.selected`).
- Anwesenheit ist damit ein eigenständiger Sachverhalt und darf nicht mit Verfügbarkeit/Nominierung in `matchday_players` oder tatsächlichem Einsatz (`matchday_players.played`) gleichgesetzt werden.
- Die App setzt beim Ändern der Anwesenheit nur `present`; `updated_at` wird durch den DB-Default bei INSERT und möglicherweise durch vorhandene DB-Mechanismen bei UPDATE gepflegt. Trigger-Verhalten wurde in diesem Schritt nicht verifiziert.

### Restore-Planer-Befund
- `matchday_attendance` ist in `TABLE_KEYS` mit dem Schlüssel `(matchday_id, player_id)` und in `TABLE_REFS` mit den Eltern `matchdays` und `players` bekannt.
- `PREVIEW_SELECTS` und `PREVIEW_PARENT_REFS` enthalten die Tabelle ebenfalls; die Read-only-Vorschau kann sie somit strukturell erfassen.
- `UPDATE_FIELDS` enthält bereits `matchday_attendance: ["present"]`.
- Trotzdem ist die Tabelle aktuell nicht Teil von `CORE_TABLES`; die Planner-Logik blockiert daher ihre Zeilen. Der Eintrag in `UPDATE_FIELDS` allein ist keine Writer-Freigabe.
- Dieser bestehende Mismatch ist vor einer künftigen Erweiterung ausdrücklich zu bereinigen und durch Tests abzusichern. Keine Änderung wurde vorgenommen.

### Bewertung / mögliche spätere Behandlung
- Fachlich grundsätzlich gut geeignet für eine kontrollierte Ergänzung.
- Nur innerhalb der geschlossenen Zielmenge aus vorhandenen Ziel-Spieltag- und Ziel-Spieler-IDs.
- Bestehende Anwesenheitswerte sollten nicht ungeprüft überschrieben werden; die vorhandene `UPDATE_FIELDS`-Regel ist eine Newer-wins-Vorschau-Regel, keine automatische Freigabe.
- Kein Löschen.
- Vor einer Freigabe sind Trigger, RLS-/RPC-Kontext, Aktualisierung von `updated_at` und die Abgrenzung zu `matchday_players` zu prüfen.
- Der konkrete Trigger-Nachweis steht noch aus; die bisherige Schemaübersicht reicht dafür nicht.

### Ergebnis
`matchday_attendance` bleibt blockiert. Der Planer-Mismatch (UPDATE-Feld vorhanden, Tabelle aber außerhalb `CORE_TABLES`) ist als konkreter technischer Klärungspunkt festgehalten. Kein Apply/Restore, keine Datenbank- oder Storage-Schreiboperation, kein PROD.


## RS05.45 – Read-only-Prüfung der Spieltags-Trainerzuordnungen `matchday_trainers` (05.12.2026)

**Status: DEV-Schema und Anwendungspfad geprüft; Tabelle bleibt außerhalb des V1-Writer-Umfangs. Keine SQL-Ausführung, keine Datenbankänderung, kein Apply/Restore, kein PROD.**

### DEV-Schema
- Tabelle: `public.matchday_trainers`
- DEV-Zeilenanzahl zum Prüfzeitpunkt: 3.
- Primärschlüssel: `(matchday_id, user_id)`.
- Felder:
  - `matchday_id` (UUID, FK auf `matchdays.id`)
  - `user_id` (UUID, FK auf `auth.users.id`)
  - `present` (Boolean, Default `false`)
  - `created_at` (timestamptz, Default `now()`)
- RLS ist aktiviert.
- Die Tabelle besitzt keine direkte `team_id`; Mannschaftsbezug entsteht ausschließlich über den referenzierten Spieltag.
- Der FK auf `auth.users` stellt nur die Existenz eines Auth-Benutzers sicher, nicht dessen Mitgliedschaft oder Trainerrolle in der Zielmannschaft.

### Anwendungssemantik
- Die App lädt die Traineranwesenheit je Spieltag und bildet daraus `md.trainerAttendance[user_id]`.
- Änderung erfolgt per Upsert mit Konfliktziel `(matchday_id, user_id)`; gespeichert werden `matchday_id`, `user_id` und `present`.
- Vor dem Speichern prüft die UI mit `isTrainerInCurrentTeam(userId)`, ob der Benutzer aktuell eine Trainerrolle im ausgewählten Mannschaftskontext besitzt.
- Diese UI-Prüfung ist keine ausreichende serverseitige Restore-Autorisierung. Ein Restore muss die Zielmitgliedschaft und Trainerrolle serverseitig neu validieren; eine bloße FK-Prüfung auf `auth.users` genügt nicht.
- Traineranwesenheit ist getrennt von Spieleranwesenheit (`matchday_attendance`) und Spieler-Nominierung/Einsatz (`matchday_players`).

### Restore-Planer-Befund
- `matchday_trainers` ist in `TABLE_KEYS` mit Schlüssel `(matchday_id, user_id)` enthalten.
- `PREVIEW_SELECTS` und `PREVIEW_PARENT_REFS` enthalten die Tabelle.
- `INSERT_ONLY_TABLES` führt sie als Insert-only-Tabelle; die bekannte Zeilenplanung kann sie daher grundsätzlich als Insert/Keep einordnen, sofern die gesamte Tabelle in den Writer-Scope aufgenommen wird.
- `TABLE_REFS` enthält derzeit nur `matchday_id -> matchdays`; ein Ziel-Elternnachweis für `user_id` bzw. die aktuelle Teammitgliedschaft/Trainerrolle ist im Restore-Preview-Vertrag nicht abgebildet.
- Die Tabelle ist nicht Teil von `CORE_TABLES` und bleibt daher aktuell blockiert.
- Die App- und Exportpfade kennen die Tabelle. Der aktuelle v17-Praxistest weist 3 `matchday_trainers`-Zeilen im Paket aus; der Restore-Vorschau-Lauf blockiert sie als Nicht-Core-Tabelle.

### Bewertung / mögliche spätere Behandlung
- Nicht ohne zusätzliche Autorisierung wiederherstellen.
- Ziel-Spieltag muss eindeutig zum ausgewählten Team gehören.
- Ziel-`user_id` muss im Zielsystem existieren und aktuell Mitglied derselben Mannschaft mit Rolle `trainer` oder `admin` sein, entsprechend der verbindlichen Rollenregeln.
- Keine Benutzerkonten und keine Teammitgliedschaften aus einem Backup anlegen oder ändern.
- Nur fehlende Zuordnungen ergänzen; bestehende `present`-Werte nicht ungeprüft überschreiben.
- Keine Löschungen.
- Vor einer Freigabe sind serverseitige Mitgliedschafts-/Rollenprüfung, RLS-/RPC-Kontext sowie mögliche Trigger zu prüfen. Das konkrete Trigger-Verhalten wurde in diesem Schritt nicht verifiziert.

### Ergebnis
`matchday_trainers` bleibt blockiert. Wichtigster zusätzlicher Sicherheitsbedarf gegenüber Spieler-Anwesenheit: Die Zuordnung referenziert einen Auth-Benutzer und muss gegen die aktuelle Ziel-Teammitgliedschaft samt Rolle validiert werden. Kein Apply/Restore, keine Datenbank- oder Storage-Schreiboperation, kein PROD.


## RS05.46 – Read-only-Prüfung der Kaderempfehlungsläufe `matchday_recommendation_runs` (05.12.2026)

**Status: DEV-Schema, Ladepfad und Restore-Verträge geprüft; Tabelle bleibt außerhalb des V1-Writer-Umfangs. Keine SQL-Ausführung, keine Datenbankänderung, kein Apply/Restore, kein PROD.**

### DEV-Schema
- Tabelle: `public.matchday_recommendation_runs`
- DEV-Zeilenanzahl zum Prüfzeitpunkt: 13.
- Primärschlüssel: `id`.
- Zusätzlicher Unique-Key: `matchday_id` (pro Spieltag höchstens ein gespeicherter Empfehlungslauf).
- Felder:
  - `id` (UUID, Default `gen_random_uuid()`)
  - `matchday_id` (UUID, FK auf `matchdays.id`, UNIQUE)
  - `created_at` (timestamptz, Default `now()`)
  - `created_by` (nullable UUID, Default `auth.uid()`, FK auf `auth.users.id`)
- RLS ist aktiviert.

### Anwendungssemantik
- Die App lädt den Empfehlungslauf je Spieltag und danach die zugehörigen Empfehlungs-Spieler.
- Die Rangfolge wird anhand `rank` sortiert und als `md.recommendation` rekonstruiert.
- `created_at` wird als `md.recommendationAt` verwendet.
- Die gespeicherte Empfehlung ist damit ein persistierter Vorschlags-/Historienstand, nicht identisch mit der tatsächlichen Nominierung in `matchday_players`.
- Nominierung und Einsatz bleiben getrennte Datenbereiche. Eine historische Empfehlung darf beim Restore nicht automatisch Spieler nominieren oder Einsatzdaten verändern.

### Restore-Planer-Befund
- `matchday_recommendation_runs` ist in `TABLE_KEYS` mit `id` bekannt.
- `TABLE_UNIQUE_KEYS` berücksichtigt zusätzlich `matchday_id`; dies ist wichtig, weil die Datenbank pro Spieltag nur einen Lauf zulässt.
- `INSERT_ONLY_TABLES` führt die Tabelle als Insert-only.
- `TABLE_REFS` und `PREVIEW_PARENT_REFS` referenzieren `matchday_id -> matchdays`.
- Der DEV-Schema-FK `created_by -> auth.users` ist im Restore-Planer nicht als Zielreferenz abgebildet. Vor einer späteren Writer-Freigabe muss entschieden und geprüft werden, wie dieser optionale Benutzerbezug sicher behandelt wird; Backup-Benutzer-IDs dürfen nicht ungeprüft in das Ziel übernommen werden.
- Die Tabelle ist nicht Teil von `CORE_TABLES` und bleibt daher aktuell blockiert.
- Die Preview kennt die Tabelle und kann sie read-only erfassen.

### Bewertung / mögliche spätere Behandlung
- Als historische Empfehlung grundsätzlich sinnvoll zu erhalten, aber nicht mit der tatsächlichen Nominierung gleichzusetzen.
- Nur ergänzen, wenn Ziel-Spieltag vorhanden ist und dort noch kein Empfehlungslauf existiert; die Unique-Regel `matchday_id` muss berücksichtigt werden.
- Bei bestehendem Ziel-Lauf nicht überschreiben.
- `created_by` nur übernehmen, wenn der Benutzer im Ziel existiert und die Übernahme fachlich/rechtlich sinnvoll ist; alternativ muss ein bewusst definierter neutraler/null-Wert im Restore-Vertrag festgelegt werden. Keine Auth-Benutzer anlegen.
- Keine Löschungen.
- Keine Neuberechnung der Empfehlung beim Restore; nur historische Rangfolge übernehmen.
- Trigger-/RLS-Nebenwirkungen wurden in diesem Schritt nicht verifiziert.

### Ergebnis
`matchday_recommendation_runs` bleibt blockiert. Der zusätzliche Prüfpunkt ist der optionale `created_by`-FK auf `auth.users`; die Unique-Regel pro Spieltag muss im späteren Insert-only-Verhalten zwingend berücksichtigt werden. Kein Apply/Restore, keine Datenbank- oder Storage-Schreiboperation, kein PROD.


## RS05.47 – Read-only-Prüfung der Kaderempfehlungs-Spieler `matchday_recommendation_players` (05.12.2026)

**Status: DEV-Schema, Ladepfad und Restore-Verträge geprüft; Tabelle bleibt außerhalb des V1-Writer-Umfangs. Keine SQL-Ausführung, keine Datenbankänderung, kein Apply/Restore, kein PROD.**

### DEV-Schema
- Tabelle: `public.matchday_recommendation_players`
- DEV-Zeilenanzahl zum Prüfzeitpunkt: 172.
- Primärschlüssel: `(recommendation_id, player_id)`.
- Zusätzlicher Unique-Key: `(recommendation_id, rank)`; innerhalb eines Empfehlungslaufs ist ein Rang nur einmal zulässig.
- Felder:
  - `recommendation_id` (UUID, FK auf `matchday_recommendation_runs.id`)
  - `player_id` (UUID, FK auf `players.id`)
  - `rank` (integer, CHECK `rank > 0`)
- RLS ist aktiviert.
- Kein direkter `team_id`; Teamzugehörigkeit ergibt sich über den Empfehlungslauf -> Spieltag sowie über den Spieler.

### Anwendungssemantik
- Die App lädt die Empfehlungs-Spieler für die IDs der gespeicherten Empfehlungsläufe.
- Pro Spieltag wird der Empfehlungslauf ermittelt; seine Spieler werden nach `rank` aufsteigend sortiert und als `md.recommendation` rekonstruiert.
- Die Rangfolge ist damit Teil der gespeicherten Empfehlung und beeinflusst die Darstellung des Empfehlungsvorschlags.
- Sie ist weiterhin nicht die tatsächliche Nominierung: nominierte Spieler werden getrennt aus `matchday_players` geladen; tatsächlicher Einsatz wird dort über `played` geführt.
- Ein Restore darf daher weder Nominierungen noch Einsatzstatus aus Empfehlungseinträgen ableiten oder überschreiben.

### Restore-Planer-Befund
- `matchday_recommendation_players` ist in `TABLE_KEYS` mit Schlüssel `(recommendation_id, player_id)` enthalten.
- `TABLE_UNIQUE_KEYS` berücksichtigt zusätzlich `(recommendation_id, rank)`.
- `INSERT_ONLY_TABLES` führt die Tabelle als Insert-only.
- `TABLE_REFS` und `PREVIEW_PARENT_REFS` verlangen beide Eltern:
  - `recommendation_id -> matchday_recommendation_runs`
  - `player_id -> players`
- Die Vorschau kann die Tabelle strukturell erfassen und die Elternbeziehungen prüfen.
- Die Tabelle ist nicht Teil von `CORE_TABLES` und bleibt daher aktuell blockiert.
- Der aktuelle Snapshot-v17-Praxistest weist 160 Empfehlungs-Spieler im Backup aus; die 172 DEV-Zeilen sind der aktuelle Schema-/Datenbankstand zum Zeitpunkt dieser Einzelprüfung und müssen nicht mit dem damaligen Backup übereinstimmen.

### Bewertung / mögliche spätere Behandlung
- Als Bestandteil eines gespeicherten Empfehlungslaufs grundsätzlich sinnvoll zu erhalten.
- Nur übernehmen, wenn sowohl der zugehörige Empfehlungslauf als auch der Spieler im Zielkontext vorhanden und dem ausgewählten Team zugeordnet sind.
- Pro Empfehlungslauf dürfen Spieler nicht doppelt vorkommen; Rangwerte müssen positiv und innerhalb eines Laufs eindeutig sein.
- Bestehende Empfehlungen nicht mischen oder überschreiben. Wenn ein Lauf bereits existiert, muss der gesamte zugehörige Ranglisten-Satz konsistent behandelt werden (bei V1-Empfehlung: vorhandenen Lauf samt Rangliste behalten, Backup-Rangliste überspringen).
- Keine automatische Nominierung und keine Änderung von `matchday_players`.
- Keine Löschungen und keine Neuberechnung.
- Trigger-/RLS-Nebenwirkungen wurden in diesem Schritt nicht verifiziert.

### Ergebnis
`matchday_recommendation_players` bleibt blockiert. Ein späterer Restore muss Empfehlungslauf und Rangliste als zusammengehörigen historischen Datensatz behandeln und beide Elternbeziehungen sowie die Unique-Regel für `rank` prüfen. Keine Vermischung mit Nominierung oder Einsatz. Kein Apply/Restore, keine Datenbank- oder Storage-Schreiboperation, kein PROD.


## RS05.48 – Vertiefte Read-only-Prüfung der Ereignis-/Sperrenkopplung `training_behavior_events` (05.12.2026)

**Status: DEV-Schema sowie dokumentierte SQL-Funktionen/Migrationsdefinitionen geprüft. Tabelle bleibt außerhalb des V1-Writer-Umfangs. Keine SQL-Ausführung, keine Datenbankänderung, kein Apply/Restore, kein PROD.**

### DEV-Schema (erneut gelesen)
- Tabelle: `public.training_behavior_events`
- DEV-Zeilenanzahl zum Prüfzeitpunkt: 74.
- Primärschlüssel: `id`.
- RLS aktiviert.
- Relevante Felder: `team_id`, `season_id`, `training_id`, Trainings-Snapshots, nullable `player_id`, `player_name_snapshot`, `event_type`, `reason`, `status`, `awarded_by`, `awarded_at`, `voided_by`, `voided_at`, `void_reason`, `created_at`, `updated_at`.
- Eventtypen: `yellow_card`, `red_card`, `positive_star`; Status: `active`, `voided`.
- Gelbe/rote Karten benötigen eine Begründung; positiver Stern nicht.
- Bei aufgehobenen Ereignissen sind Aufhebungszeitpunkt und Begründung erforderlich.
- Partielle Unique-Indizes verhindern je Training/Spieler mehr als eine aktive Karte (gelb/rot zusammen) und mehr als einen aktiven positiven Stern. Die Indizes gelten nur bei nicht-null `player_id`.
- `player_id` hat FK auf `players` mit `ON DELETE SET NULL`; `team_id`, `season_id` und `training_id` sind laut Paket-01-DDL absichtlich Snapshot-/Historienreferenzen ohne FK. `awarded_by` und `voided_by` verweisen auf `auth.users` mit `ON DELETE SET NULL`.

### SQL-/Geschäftslogikbefund
- Paket 01 definiert keine fachlichen Trigger auf `training_behavior_events`. Es definiert jedoch Trigger auf `training_behavior_event_audit`, die UPDATE, DELETE und TRUNCATE blockieren (append-only).
- Schreibzugriff auf Ereignisse ist laut Paket 01 ausschließlich über geprüfte RPCs vorgesehen; direkte Tabellen-Schreibrechte sind entzogen.
- `award_training_behavior_event` prüft Authentifizierung, Teamrolle bzw. ausgewählten Superadmin-Teamkontext, aktiven Spieler, Trainingsstatus, tatsächliche Trainingsanwesenheit und aktive Saison.
- Die aktuelle Chronologie-Migration (Paket 10) erweitert die RPC:
  - Rote Karte erzeugt eine offene rote Sperre.
  - Gelbe Karten werden chronologisch ausgewertet; die fünfte aktive gelbe Karte löst die gelbe Sperre aus.
  - Die Sperrenzuordnung wird anschließend über die kanonische Zuweisungsroutine anhand der konfigurierten Spielarten und Trainings-/Spieltagschronologie berechnet.
- Die dokumentierte Korrektur-/Reconciliation-Logik behandelt Storno und Wiederherstellung von Ereignissen nicht isoliert: Bei roten Karten kann eine offene Sperre aufgehoben oder eine aufgehobene Sperre wieder geöffnet werden; bei gelben Karten wird die chronologische Zählung neu abgeglichen und betroffene Sperren können neu erstellt, aufgehoben oder neu zugeordnet werden.
- Daraus folgt: Ein Import über die Ereignis-RPC wäre fachlich falsch, weil er die Sperrenlogik erneut auslösen könnte. Ein direkter Tabellenimport umgeht dagegen die RPC-/Audit- und Reconciliation-Semantik und könnte Ereignis- und Sperrenbestand inkonsistent machen.
- Der Audit-Trigger schützt nur die Audit-Tabelle; er ist kein Ersatz für die Geschäftslogik und macht den Import der Ereignistabelle nicht automatisch sicher.

### Restore-Planer-Befund / Konsequenz
- `training_behavior_events` ist im aktuellen V1-Planer nicht Teil von `CORE_TABLES` und bleibt blockiert.
- Die Eventtabelle ist fachlich nicht unabhängig: Sie ist Quelle für `training_suspensions.source_event_id`; die Sperren hängen ihrerseits an Spieltagszuordnungen, Ausnahmen, Rücksetzungen und Audit-Historie.
- Snapshots müssen erhalten bleiben, insbesondere Spielername sowie Trainingsname/-datum, weil die Spielerreferenz nullable ist und Team-/Saison-/Trainingsreferenzen absichtlich nicht als FK modelliert wurden.
- Die Unique-Indizes und die Chronologie machen eine naive Upsert-/RPC-Wiederholung ungeeignet.

### Empfehlung
- `training_behavior_events` nicht einzeln und nicht über `award_training_behavior_event` restaurieren.
- Ereignisse und den vollständigen abhängigen Sperren-/Ausnahme-/Rücksetzungsbestand als zusammenhängenden historischen Disziplin-Datensatz behandeln.
- Für eine spätere Restore-Version ist ein eigens definierter, serverseitig validierter Importpfad nötig, der keine Vergabe-RPCs und keine automatische Neuberechnung auslöst, gleichzeitig aber Auditierbarkeit, Snapshot-Treue, partielle Unique-Indizes und konsistente Verknüpfungen gewährleistet.
- Vor Implementierung muss der tatsächliche Triggerbestand im DEV-Katalog nochmals live gelesen werden; die vorliegende Prüfung belegt die in Git dokumentierten DDL-/RPC-Definitionen, nicht eine unabhängige Live-Inventur aller Trigger.
- Keine automatische Änderung an bestehenden Sperren, keine Neuberechnung und keine Löschungen im Restore.

### Ergebnis
`training_behavior_events` bleibt blockiert und ist als Hochrisiko-/Verbundtabelle klassifiziert. Die dokumentierte RPC-Geschäftslogik kann beim Anlegen/Korrigieren von Ereignissen Sperren erzeugen, aufheben, wiederherstellen und neu zuordnen. Ein späterer Restore benötigt daher einen separaten Importvertrag für den gesamten Disziplin-Verbund. Kein Apply/Restore, keine Datenbank- oder Storage-Schreiboperation, kein PROD.


## RS05.49 – Read-only-Prüfung der Sperrdatensätze `training_suspensions` (05.12.2026)

**Status: DEV-Schema live gelesen und dokumentierte Sperren-RPCs/Migrationen geprüft. Tabelle bleibt außerhalb des V1-Writer-Umfangs. Keine SQL-Ausführung, keine Datenbankänderung, kein Apply/Restore, kein PROD.**

### DEV-Schema
- Tabelle: `public.training_suspensions`
- DEV-Zeilenanzahl zum Prüfzeitpunkt: 9.
- Primärschlüssel: `id`; RLS aktiviert.
- Statuswerte: `open`, `served`, `expired`, `voided`.
- Sperrentypen: `yellow`, `red`.
- Relevante Felder:
  - Herkunft: `source_event_id` (NOT NULL, FK `training_behavior_events.id`, ON DELETE RESTRICT)
  - Team/Saison: `team_id`, `season_id` (in Paket-03-DDL ohne FK)
  - Spieler: nullable `player_id` (FK `players.id`, ON DELETE SET NULL) und Pflicht-Snapshot `player_name_snapshot`
  - Ziel-Spieltag: `intended_matchday_id`, Datum-/Gegner-Snapshots
  - Ableistung: `served_matchday_id`, Datum-/Gegner-Snapshots, `served_at`
  - Statushistorie: `expired_at`, `voided_by`, `voided_at`, `void_reason`
  - Anlage: `created_by`, `created_at`
  - manuelle Zielbindung: `manual_target_locked` (Default false)
- Benutzerreferenzen `created_by` und `voided_by` verweisen auf `auth.users` mit `ON DELETE SET NULL`.
- Constraints erzwingen konsistente Metadaten: `served` benötigt Spieltag und Zeitstempel; `expired` benötigt `expired_at`; `voided` benötigt Zeitpunkt und Begründung. Nicht passende Statuswerte dürfen die jeweiligen Metadaten nicht tragen.
- Unique Index: höchstens eine Sperre pro `source_event_id`.
- Indexe unterstützen offene Sperren je Spieler/Saison und Ziel-Spieltag.
- Verknüpfte Tabelle `training_suspension_exceptions`: 8 DEV-Zeilen; sie referenziert die Sperre und besitzt eigene Spieltags-/Spieler-Snapshots (separate Prüfung folgt).

### Fachliche Geschäftslogik aus dokumentierten Migrationen
- Rote Sperren entstehen aus roten Ereignissen; gelbe Sperren aus dem chronologisch fünften aktiven gelben Ereignis im maßgeblichen Zeitraum.
- Die Zuweisungsroutine `e05_assign_player_suspensions` berücksichtigt Team, Saison, Spieler, auslösendes Trainingsdatum, geplante zukünftige Spieltage, Spieltagsstatus und aktive Ausnahmen.
- Manuell festgelegte Ziele (`manual_target_locked=true`) werden zunächst reserviert und nicht automatisch überschrieben, solange sie gültig bleiben. Ungültige manuelle Ziele werden entsperrt und automatisch neu zugewiesen; Änderungen werden im Suspension-Audit protokolliert.
- Eine manuelle Korrektur über `correct_suspension` ist nur für offene Sperren zulässig und verlangt einen zukünftigen geplanten Spieltag desselben Teams und derselben Saison, nach dem auslösenden Training. Ein aktiver Ausnahme-Eintrag für genau diesen Spieltag schließt die Zuordnung aus. Der manuelle Zielstatus wird gesetzt und auditiert.
- `serve_matchday_suspensions` verarbeitet Sperren erst, wenn der Spieltag den Status `done` hat. Frühere offene Sperren desselben Spielers können verhindern, dass eine spätere Sperre abgeleistet wird. Nach der Ableistung werden verbleibende offene Sperren neu zugeordnet.
- Korrekturen/Storno/Wiederherstellung des auslösenden Ereignisses können die verknüpfte Sperre ändern und die Zuweisung neu berechnen. Die Sperre ist daher kein unabhängiger Stammdatensatz.
- Das Audit `training_suspension_audit` ist laut DDL append-only (UPDATE/DELETE/TRUNCATE blockiert). Auditzeilen müssen bei einer späteren Restore-Konzeption separat und unverändert betrachtet werden.

### Restore-Konsequenzen
- Die Sperrtabelle darf nicht isoliert importiert werden: mindestens das Quellereignis, Team-/Saisonkontext und ggf. Spieler müssen konsistent vorhanden sein; Ziel- und Ableistungsspieltag sowie Ausnahmen beeinflussen die aktuelle Sperrwirkung.
- Niemals `award_training_behavior_event`, `e05_assign_player_suspensions`, `correct_suspension` oder `serve_matchday_suspensions` als generische Restore-Schreibpfade aufrufen. Sie lösen fachliche Neuberechnung, Statuswechsel oder Audit-Einträge aus.
- Historische Status- und Snapshot-Felder müssen erhalten bleiben; ein Restore darf nicht aus dem aktuellen Spieltagsstatus ableiten, dass eine alte Sperre nun abgeleistet werden soll.
- `source_event_id` ist eindeutig: pro Ereignis kann nicht mehr als eine Sperre existieren. Diese Regel muss bei jeder späteren Importstrategie berücksichtigt werden.
- `manual_target_locked` ist fachlich relevant und darf nicht verloren gehen.
- Benutzer-IDs aus `auth.users` dürfen nicht ungeprüft übernommen werden; keine Auth-Benutzer anlegen.
- Keine automatische Neuberechnung, keine Änderung bestehender Sperren, keine Löschungen.

### Ergebnis
`training_suspensions` bleibt blockiert und ist als Hochrisiko-Verbundtabelle klassifiziert. Sie trägt den aktuellen Sperrenstatus und die historische Ziel-/Ableistungsinformation; die tatsächliche Wirkung hängt von Quellereignis, Spieltagschronologie, manueller Zuordnung und Ausnahmen ab. Für einen späteren Restore ist ein eigener, atomarer Importvertrag für den gesamten Disziplin-Verbund erforderlich. Live-Triggerinventur ist weiterhin offen; die fachliche Bewertung stützt sich auf das live gelesene Tabellenschema und die im Repository dokumentierten RPC-/Migrationsdefinitionen. Kein Apply/Restore, keine Datenbank- oder Storage-Schreiboperation, kein PROD.


## RS05.50 – Read-only-Prüfung der Sperrausnahmen `training_suspension_exceptions` (05.12.2026)

**Status: DEV-Schema live gelesen und dokumentierte DDL-/RPC-Logik geprüft. Tabelle bleibt außerhalb des V1-Writer-Umfangs. Keine SQL-Ausführung, keine Datenbankänderung, kein Apply/Restore, kein PROD.**

### DEV-Schema
- Tabelle: `public.training_suspension_exceptions`
- DEV-Zeilenanzahl zum Prüfzeitpunkt: 8.
- Primärschlüssel: `id`; RLS aktiviert.
- Pflichtfelder/Snapshots: `suspension_id`, `team_id`, `team_name_snapshot`, `player_name_snapshot`, `matchday_id`, `matchday_date_snapshot`, `reason`, `granted_at`.
- Optionale Referenzen: `player_id`, `granted_by`, `revoked_by`; Benutzerreferenzen zeigen auf `auth.users` mit `ON DELETE SET NULL), Spielerreferenz auf `players` mit `ON DELETE SET NULL).
- `suspension_id` ist FK auf `training_suspensions.id` mit `ON DELETE RESTRICT`.
- Im Schema-Listing wurden keine direkten FKs für `team_id` und `matchday_id` ausgewiesen; ihre fachliche Konsistenz wird durch die RPC geprüft.
- CHECK-Regeln verlangen eine nichtleere Begründung und konsistente Widerrufsdaten.
- Partieller Unique-Index verhindert mehr als eine aktive Ausnahme je `(suspension_id, matchday_id)`; widerrufene Ausnahmen bleiben historisch erhalten.

### Geschäftslogik aus Paket-05-DDL
- `grant_suspension_exception` ist der autorisierte Schreibpfad.
- Nur offene Sperren können eine Ausnahme erhalten.
- Der Akteur muss Trainer/Admin der Mannschaft oder Superadmin mit ausgewähltem Mannschaftskontext sein.
- Der Spieltag muss zum selben Team und derselben Saison gehören, exakt der aktuell zugewiesene Sperrspieltag sein und den Status `planned` haben.
- Eine Begründung ist Pflicht.
- Beim Anlegen werden Team-, Spieler- und Spieltags-Snapshots sowie Genehmiger und Zeitpunkt festgehalten.
- Danach wird `e05_assign_player_suspensions` aufgerufen. Die Ausnahme kann also die Zuordnung weiterer offener Sperren verändern.
- Das Suspension-Audit unterstützt Ausnahmen als eigenes Subjekt (`exception_id)); jede Genehmigung wird dort protokolliert.
- Der Tabellenzugriff ist für normale Benutzer read-only; Schreibrechte laufen über die RPC.

### Restore-Bewertung
- Ausnahme niemals unabhängig von der zugehörigen Sperre übernehmen.
- Team, Saison, Spieler und Spieltag müssen zum Zielverbund passen; bei fehlender Spielerreferenz bleibt der Snapshot erhalten.
- Genehmigungs- und Widerrufszustand einschließlich Snapshots exakt bewahren.
- Aktive Ausnahmen dürfen nicht dupliziert werden; Unique-Regel beachten.
- Keine Vergabe-RPC und keine automatische Neuberechnung beim Restore aufrufen.
- Keine Auth-Benutzer anlegen; optionale Benutzerreferenzen nur nach sicherer Zielprüfung erhalten oder bewusst neutralisieren.
- Keine Löschungen. Trigger-/Live-Kataloginventur bleibt separat offen.

### Ergebnis
`training_suspension_exceptions` bleibt blockiert und ist Teil des Hochrisiko-Disziplinverbunds. Die Ausnahme beeinflusst nicht nur eine Anzeige, sondern die automatische Zuweisung weiterer Sperren. Kein Apply/Restore, keine Datenbank- oder Storage-Schreiboperation, kein PROD.

## RS05.51 – Read-only-Prüfung vorzeitiger Sperrausgleiche `matchday_early_suspension_resets` (05.12.2026)

**Status: DEV-Schema live gelesen und Paket-08-DDL/Trigger/RPCs geprüft. Tabelle bleibt außerhalb des V1-Writer-Umfangs. Keine SQL-Ausführung, keine Datenbankänderung, kein Apply/Restore, kein PROD.**

### DEV-Schema
- Tabelle: `public.matchday_early_suspension_resets`
- DEV-Zeilenanzahl zum Prüfzeitpunkt: 10.
- Primärschlüssel: `id`; RLS aktiviert.
- Statuswerte: `pending`, `applied`, `cancelled`.
- Pflicht-Snapshots: Teamname, Saisonname, Spielername, Spieltagsdatum; zusätzlich Matchday-Gegner-Snapshot optional.
- Referenzen: `player_id` -> `players` (ON DELETE SET NULL); `created_by` und `cancelled_by` -> `auth.users` (ON DELETE SET NULL).
- Das Live-Schema weist keine FKs für `team_id`, `season_id` oder `matchday_id` aus. Diese Werte werden in der RPC gegen den Team-/Saison-/Spieler-/Spieltagkontext geprüft.
- CHECK-Constraint koppelt Status und Metadaten: pending ohne Abschlussdaten; applied mit `applied_at`; cancelled mit `cancelled_at` und nichtleerer `cancel_reason`.
- Partieller Unique-Index: höchstens ein nicht-stornierter Reset (`pending` oder `applied`) je `(matchday_id, player_id)`.
- Separate Audit-Tabelle `matchday_early_suspension_reset_audit` referenziert den Reset per FK ON DELETE RESTRICT; Audit ist append-only.

### Geschäftslogik aus Paket-08-DDL
- Anlage ausschließlich über `schedule_early_suspension_reset` mit authentifiziertem Trainer/Admin oder Superadmin im ausgewählten Teamkontext.
- Zulässig nur für zukünftigen geplanten Spieltag, aktive Saison, aktiven Spieler derselben Mannschaft und Spieler, der für diesen Spieltag noch nicht nominiert ist. Begründung ist Pflicht.
- Anlage erzeugt einen `pending`-Reset und einen Audit-Eintrag.
- Manuelle Stornierung ist nur für `pending` zulässig und benötigt eine Begründung; sie erzeugt einen Audit-Eintrag.
- Trigger `matchday_players_cancel_early_reset`: Wird der Spieler später für denselben Spieltag nominiert, wird ein passender pending Reset automatisch storniert und auditiert.
- Trigger `matchdays_reconcile_early_resets`: Bei Spieltagsstatus `cancelled` wird pending storniert; bei `done` wird pending auf `applied` gesetzt. Beide Übergänge schreiben Audit.
- Die Sperrenberechnung berücksichtigt das maximale `applied_at` als zusätzlichen Startpunkt für die gelbe-Karten-Chronologie. Ein angewendeter vorzeitiger Ausgleich beeinflusst somit die spätere Zählung gelber Karten.
- Audit-Tabelle blockiert UPDATE, DELETE und TRUNCATE über einen Trigger.

### Restore-Bewertung
- Reset-Datensatz ist kein isolierter Vermerk: Status und Zeitpunkt `applied_at` beeinflussen die Sperrenberechnung.
- Niemals die Scheduling-/Cancel-RPCs oder Transition-Helper für einen generischen Restore aufrufen; das würde Statusübergänge und Audit-Einträge auslösen.
- Historische Status- und Zeitstempel müssen erhalten bleiben; ein Restore darf nicht anhand des aktuellen Spieltagsstatus pending automatisch in applied/cancelled umwandeln.
- Team-/Saison-/Spieltag-/Spielerbezüge trotz fehlender FKs serverseitig gegen den Zielkontext prüfen.
- Unique-Regel je Spieltag/Spieler beachten; vorhandene Reset-Historie nicht vermischen oder überschreiben.
- Reset und Audit-Historie zusammenhängend betrachten. Keine Löschungen, keine Neuberechnung und keine automatische Stornierung während des Imports.

### Ergebnis
`matchday_early_suspension_resets` bleibt blockiert und ist als Hochrisiko-Teil des Disziplinverbunds klassifiziert. Besonders kritisch ist die direkte Auswirkung des Status `applied` auf die gelbe-Karten-Chronologie sowie die automatische Triggersteuerung durch Nominierung und Spieltagsstatus. Kein Apply/Restore, keine Datenbank- oder Storage-Schreiboperation, kein PROD.


## RS05.52 – Read-only-Prüfung der Nominierungserinnerungen `matchday_nomination_reminders` (06.12.2026)

**Status: DEV-Schema live gelesen und dokumentierte DDL-/Trigger-/RPC-Logik geprüft. Tabelle bleibt außerhalb des V1-Writer-Umfangs. Keine SQL-Ausführung, keine Datenbankänderung, kein Apply/Restore, kein PROD.**

### DEV-Schema
- Tabelle: `public.matchday_nomination_reminders`
- DEV-Zeilenanzahl zum Prüfzeitpunkt: 11.
- Primärschlüssel: `id`; RLS aktiviert.
- Statuswerte: `pending`, `fulfilled`, `cancelled`.
- Wesentliche Felder:
  - Team-/Spieler-Snapshots: `team_name_snapshot`, `player_name_snapshot`
  - Ausgangsspieltag: `source_matchday_id`, Datum-/Gegner-Snapshot
  - Ursprüngliche Nominierung: `source_nomination_snapshot` (jsonb)
  - Status/Grund: `status`, `reason`
  - Ersteller: `created_by`, `created_by_snapshot`, `created_at`
  - Erfüllung: `fulfilled_matchday_id`, Datum-Snapshot, `fulfilled_at`
  - Stornierung: `cancelled_by`, Snapshot, `cancelled_at`, `cancel_reason`
- FKs: `team_id -> teams` (ON DELETE CASCADE), `player_id -> players` (ON DELETE SET NULL), `source_matchday_id -> matchdays` und `fulfilled_matchday_id -> matchdays` (je ON DELETE SET NULL), `created_by/cancelled_by -> auth.users` (ON DELETE SET NULL).
- CHECK-Constraint erzwingt konsistente Statusmetadaten: pending ohne Fulfillment-/Stornierungsdaten; fulfilled mit Fulfillment-Spieltag und -Zeitpunkt; cancelled mit Stornierungszeitpunkt und nichtleerer Begründung.
- Partieller Unique-Index: höchstens eine offene Erinnerung pro `(team_id, player_id)`, sofern `player_id` nicht NULL ist.
- Separate Audit-Tabelle `matchday_nomination_reminder_audit`; FK auf Reminder mit ON DELETE RESTRICT. Audit ist append-only und blockiert UPDATE, DELETE und TRUNCATE.

### Geschäftslogik aus Epic-23-DDL
- Anlage erfolgt über `create_matchday_nomination_reminder`; erfordert Authentifizierung, Trainer/Admin der Mannschaft oder Superadmin mit ausgewähltem Teamkontext, geplanten und nicht vergangenen Ausgangsspieltag sowie aktiven Spieler derselben Mannschaft.
- Wenn bereits eine Nominierung besteht, darf der Spieler nicht als nicht verfügbar markiert oder bereits als eingesetzt markiert sein. Die bestehende Nominierung wird als JSON-Snapshot gespeichert und aus `matchday_players` entfernt.
- Die Erstellung schreibt eine Audit-Zeile (`created`). Eine offene Erinnerung pro Spieler/Mannschaft wird durch RPC-Prüfung und partiellen Unique-Index verhindert.
- Manuelle Stornierung über `cancel_matchday_nomination_reminder` ist nur bei pending möglich, benötigt Begründung, setzt cancelled-Metadaten und schreibt Audit.
- Trigger `matchday_players_fulfill_nomination_reminder` reagiert auf INSERT bzw. UPDATE von Spieltags-/Spielerzuordnung. Eine spätere Nominierung desselben Spielers für einen späteren Spieltag derselben Mannschaft erfüllt eine ältere pending-Erinnerung und schreibt Audit. Historische Nominierungen vor Erstellung der Erinnerung werden nicht berücksichtigt.
- Trigger `matchday_players_reopen_nomination_reminder` reagiert auf DELETE einer Nominierung. Eine zuvor erfüllte Erinnerung wird nur dann wieder pending, wenn keine weitere spätere Nominierung des Spielers mehr existiert. Die Wiederöffnung wird auditiert.
- Fulfillment-Hotfixes enthalten zusätzliche Sperr-/Serialisierungslogik gegen konkurrierende Reminder-Erstellung und Nominierungsereignisse.
- Die Audit-Tabelle ist append-only; direkte Tabellen-Schreibrechte sind eingeschränkt, Schreiboperationen laufen über geprüfte RPCs bzw. Trigger.

### Restore-Planer-Befund
- `matchday_nomination_reminders` ist in `TABLE_KEYS` mit Schlüssel `id` bekannt, als Insert-only geführt und besitzt Referenzprüfungen für Team, Spieler sowie Ausgangs- und Erfüllungsspieltag.
- Die Tabelle ist nicht in `CORE_TABLES` enthalten und bleibt daher aktuell blockiert.
- Audit-Tabelle ist ebenfalls im Preview-/Planner-Vertrag als Insert-only und mit Parent-Referenz `reminder_id -> matchday_nomination_reminders` erfasst.
- Ein Restore, der `matchday_players` gleichzeitig einfügt/löscht, kann die Reminder-Trigger auslösen. Daher reicht es nicht, nur Reminder-Zeilen zu importieren; Reihenfolge und Triggerinteraktionen des gesamten Vorgangs müssen ausdrücklich kontrolliert werden.
- Die Snapshot-v17-Prüfung hatte 7 Reminder-Zeilen im Backup; der aktuelle DEV-Schema-Stand umfasst 11 Zeilen. Die unterschiedlichen Werte beziehen sich auf verschiedene Prüfzeitpunkte und dürfen nicht gleichgesetzt werden.

### Restore-Bewertung
- Reminder-Datensatz und Audit-Historie als zusammengehörigen historischen Verbund behandeln.
- Status, Snapshot und Zeitstempel exakt bewahren; nicht anhand aktueller Nominierungen neu erfüllen oder wieder öffnen.
- Niemals Reminder-RPCs als generischen Restore-Pfad aufrufen.
- Bei gleichzeitigem Restore von `matchday_players` Triggerauswirkungen kontrollieren bzw. durch einen speziell entworfenen atomaren Importpfad verhindern, ohne Auditierbarkeit zu umgehen.
- Partiellen Unique-Index beachten; bestehende offene Reminder nicht überschreiben oder duplizieren.
- Keine Benutzerkonten aus Backup anlegen; optionale Benutzerreferenzen nur nach sicherer Zielprüfung übernehmen oder bewusst neutralisieren.
- Keine Löschungen, keine Neuberechnung und keine unbeabsichtigten Statuswechsel.

### Ergebnis
`matchday_nomination_reminders` bleibt blockiert und ist als Trigger-sensitiver Bestandteil des Spieltags-/Disziplinverbunds klassifiziert. Nominierungen können Reminder automatisch erfüllen; das Entfernen einer späteren Nominierung kann Reminder wieder öffnen. Ein späterer Restore muss Reminder, Audit und `matchday_players` als koordinierten Vorgang behandeln. Kein Apply/Restore, keine Datenbank- oder Storage-Schreiboperation, kein PROD.


## RS05.54 – Read-only-Prüfung der Vereinsvorgabe `club_suspension_settings` (06.12.2026)

**Status: DEV-Schema live gelesen, vorhandene Vereinskonfiguration per SELECT geprüft und dokumentierte Read-RPC-/Berechnungslogik ausgewertet. Keine Datenänderung, kein Apply/Restore, kein PROD.**

### DEV-Schema und aktueller Datensatz
- Tabelle: `public.club_suspension_settings`; RLS aktiviert.
- DEV-Zeilenanzahl: 1.
- Primärschlüssel: `club_id`; FK auf `clubs.id`.
- `relevant_game_types`: `text[]`, Default leeres Array; CHECK erlaubt ausschließlich `Meisterschaft`, `Freundschaftsspiel`, `Turnier`.
- `updated_at`: timestamptz, Default `now()`.
- `updated_by`: nullable UUID, FK auf `auth.users.id`.
- Die aktuelle DEV-Zeile gehört zu TuS Hoberge und enthält alle drei Spielarten: `Freundschaftsspiel`, `Meisterschaft`, `Turnier`.
- `updated_at` des Datensatzes: 2026-11-11 20:02:23 UTC.
- Die konkrete Vereins-ID und Benutzer-ID werden hier bewusst nicht in der Projektdokumentation wiederholt.

### Vererbungs- und Berechnungslogik
- `get_team_suspension_game_type_settings(p_team_id)` prüft Teammitgliedschaft bzw. ausgewählten Teamkontext und liefert Team-Override-Status, Team-Spielarten und Vereins-Spielarten.
- Die Sperren-Zuweisungsroutine in `20261111161403_e05_package_10_training_date_suspensions.sql` verwendet den Team-Override, wenn ein Datensatz in `team_suspension_game_type_settings` existiert. Andernfalls verwendet sie `club_suspension_settings.relevant_game_types` des Vereins.
- Ein Team-Override mit leerer Kindliste bedeutet weiterhin eine leere Menge; die Vereinsvorgabe wird nur verwendet, wenn überhaupt kein Override-Parent existiert.
- Die Spielarten bestimmen, welche Matchdays bei der Sperrenzuordnung und -chronologie berücksichtigt werden. Änderungen an der Vereinsvorgabe können deshalb die effektive Sperrenlogik aller Teams ohne Override dieses Vereins beeinflussen.
- Die vorhandene Read-RPC `get_club_suspension_game_types` verlangt Authentifizierung und `can_manage_club_context(p_club_id)`; sie ist nur für authenticated freigegeben, nicht für PUBLIC/anon.

### Restore-Planer-Befund
- Die Vereinsvorgabetabelle ist nicht Teil der Snapshot-v17-Team-Backup-Kategorien und nicht Bestandteil des aktuellen AP-BR02-Team-Preview-/Row-Planer-Scopes.
- Die Team-Backup-Kategorie exportiert Teamdaten, nicht den Vereins-Stammdatensatz oder die Vereinsweite Konfiguration.
- Die Vereinsvorgabe darf daher nicht aus einem Team-Backup rekonstruiert oder in ein anderes Zielteam/-verein kopiert werden.
- Die Team-Overrides sind separate Tabellen und aktuell ebenfalls außerhalb des V1-Writer-Scopes.

### Restore-Bewertung
- `club_suspension_settings` ist vereinsweiter Konfigurationsstamm, kein teamlokaler Backup-Datensatz.
- Bei Team-Restore muss die bestehende Zielvereinskonfiguration maßgeblich bleiben; sie darf durch ein Team-Backup nicht geändert werden.
- Team-Overrides bleiben eigenständige explizite Einstellungen; keine automatische Übertragung oder Umwandlung der Vereinsvorgabe in einen Team-Override.
- Änderungen an Vereins- oder Team-Spielarten während Restore sind ausgeschlossen; keine Sperren-Neuberechnung.
- Ein eigener Vereins-Backup-/Restore-Scope wäre eine separate Produktentscheidung und darf nicht in AP-BR02 Team-Restore hineingezogen werden.

### Ergebnis
Die aktuelle DEV-Vereinsvorgabe für TuS Hoberge umfasst alle drei unterstützten Spielarten. Sie gilt als Fallback für Teams ohne eigenen Override und beeinflusst deren Sperrenzuordnung. `club_suspension_settings` bleibt außerhalb des Team-Restore-Scopes; Team-Restore darf diese Konfiguration nicht verändern. Keine Datenänderung, kein Apply/Restore, kein Storage-Schreibzugriff, kein PROD.


## RS05.55 – Audit-Historie automatisch an Disziplin-Backup koppeln (06.12.2026)

**Status: Implementierung auf develop committed; automatisierte Vertragsprüfungen und DEV-Paketabnahme sind noch offen. Kein SQL, keine DEV-Datenänderung, kein Restore/Apply und kein PROD-Deploy.**

### Ausgangsbefund
- Die Backup-UI übermittelte bei Auswahl von `discipline_history` ausschließlich diese Kategorie; `audit_history` wurde nicht mitgesendet.
- Der Exporter und der Restore-Preflight kannten die vier Audit-Tabellen bereits. Deshalb fehlten sie trotz bestehender Exportlogik in den Snapshot-v17-Paketen.
- Die lokale Paketprüfung listete Audit-Tabellen nicht in der Kategorie-/Tabellenübersicht.

### Umsetzung auf develop
- `normalizeBackupCategories` ergänzt `audit_history` automatisch, wenn `discipline_history` gewählt wurde.
- Der Exporter nutzt die normalisierten Kategorien für Snapshot und Manifest.
- Zwei reine Vertrags-Tests prüfen die automatische Ergänzung und dass Audit-Historie ohne Disziplinbereich nicht versehentlich ergänzt wird.
- Die Backup-UI kennzeichnet, dass Disziplin-Backups die Änderungshistorie einschließen.
- Die lokale Paketprüfung kennt die vier Audit-Tabellen, deren Bezeichnungen und die Kategorie `audit_history`; die Datensatzanzahlen werden damit separat dargestellt.
- Die Audit-Tabellen bleiben im Restore-Plan insert-only/gesperrt. Die Änderung erweitert ausschließlich Backup und Paketprüfung, nicht den Restore-Writer.

### Geänderte Dateien / Commits
- `supabase/functions/create-backup-package/audit-export-contract.ts` – Commit `50d2257`
- `supabase/functions/create-backup-package/audit-export-contract_test.ts` – Commit `bd12847`
- `supabase/functions/create-backup-package/index.ts` – Commit `d9aeecc`
- `index.html` – Commit `a5c3fe3`

### Noch offene Abnahme
1. GitHub Actions: Exporter-Typecheck und Audit-Export-Vertragstests müssen PASS sein.
2. DEV-Deployment der Edge Function und der UI über den vorgesehenen DEV-Workflow; kein PROD-Deploy.
3. Neues DEV-Teambackup erstellen und prüfen, dass Manifest und Snapshot `audit_history` sowie alle vier Audit-Tabellen enthalten.
4. Erwartete Tabellenzahl bei vollständigem bisherigen Umfang: 29 statt 25; tatsächliche Zahl und Audit-Zeilen werden aus dem Paket ermittelt.
5. Read-only Restore-Preview kontrollieren: Audit-Zeilen bleiben BLOCKED; keine Schreiboperationen und keine Löschungen.

**Keine Freigabe für Apply/Restore, Audit-Schreiboperationen oder PROD.**


## RS05.58 – Receipt für ausdrücklich ausgewiesenen DB-only-Restore (06.12.2026)

**Status: Implementierung auf develop; automatisierte Prüfungen PASS; DEV-Webdeploy PASS; Supabase-DEV-Edge-Function aktiv und bytegenau mit develop abgeglichen. Der erneute Browser-/Paketlauf mit dem realen Backup steht noch aus. Kein Apply/Restore und kein PROD.**

### Beschlossene Produktregel
- Ein Receipt darf für einen ausdrücklich ausgewiesenen **DB-only-Restore** ausgestellt werden, auch wenn das Backup die Kategorie `files_images` enthält.
- Dateien und Bilder werden in Restore V1 ausdrücklich ausgeschlossen. Es erfolgen keinerlei Storage-Writes, Datei-/Bildkopien oder implizite Asset-Übernahmen.
- Der Preview-Bericht muss `restore_mode: database_only` und `excluded_categories: ["files_images"]` ausweisen, sofern Assets im Paket enthalten sind.
- Die vollständige Paket-Fingerprint-Bindung bleibt bestehen; die Preview-Fingerprint-Bindung enthält zusätzlich Restore-Modus und ausgeschlossene Kategorien.
- Die bestehende Restore-V1-Write-Allowlist bleibt unverändert: `positions`, `players`, `seasons`, `training_series`, `trainings`, `matchdays`.
- Die vier Audit-Tabellen sowie alle anderen Nicht-Core-Tabellen bleiben BLOCKED.

### Actor-Gate
- Actor-IDs werden ausschließlich in ausgewählten Restore-V1-Write-Tabellen geprüft.
- Actor-Referenzen in vollständig BLOCKED Tabellen (z. B. Trainer-Zuordnungen und Audit-Historie) verhindern die Receipt-Ausstellung nicht mehr pauschal.
- Actor-Referenzen in schreibbaren Core-Zeilen bleiben fail-closed; keine Profil-/Auth-User-Abfrage anhand beliebiger Backup-IDs, kein Remapping und keine Benutzeranlage.

### UI / Nachweis
- Die Restore-Vorschau zeigt Receipt-ID und Ablaufzeit, sofern die RPC ein Receipt zurückliefert.
- Bei fehlendem Receipt wird der Ablehnungsgrund bzw. ein stabiler Fallback sichtbar gemacht.
- Bei enthaltenen Assets erscheint der ausdrückliche Hinweis, dass Dateien und Bilder nicht wiederhergestellt oder verändert werden.
- Die Oberfläche stellt weiterhin klar, dass die Vorschau keine Änderungen ausführt.

### Geänderte Dateien / Commits
- `restore-preview-fingerprint.ts` – Asset-Eligibility, DB-only-Fingerprint-Metadaten und Actor-Collector (Commits `b0549c9`, `8f9005f`, `55aeee3`, `890d6d1`)
- `index.ts` – DB-only-Modus, explizite Asset-Ausnahme und auf V1-Write-Scope begrenztes Actor-Gate (Commits `536f837`, `259c802`, `55aeee3`, `3b144c1`)
- `restore-preview-receipt-eligibility_test.ts` – Assets-Ausnahme und Audit-Tabellen als bekannte BLOCKED-Exclusions (`dd2a9bc`, `a9b31e0`)
- `restore-preview-fingerprint_test.ts` – Actor-Gate-Scope und Asset-Eligibility (`9dcd2fc`, `e7bd13b`)
- `index.html` – Receipt-Ausgabe und DB-only-Asset-Hinweis (`76405e6`, finaler Stand `8a04b43`)

### Automatisierte Abnahme und DEV-Deployment
- AP-BR02 Preview Handler Check Run #159: PASS, Commit `a9b31e0`.
- DEV-Webdeploy Run #2187: PASS, Commit `a9b31e0`.
- Supabase DEV Edge Function `ap-br02-restore-preview`: Status ACTIVE, Version 13, `verify_jwt = true`.
- Alle acht deployten Funktionsdateien wurden bytegenau mit dem aktuellen `develop`-Stand verglichen: PASS.
- Kein Supabase-DB-Migrationslauf und keine SQL-Änderung in RS05.58.

### Reale DEV-Abnahme – 06.12.2026

Der Nutzer führte die entschlüsselte Paketprüfung und anschließende Restore-Vorschau mit dem vorhandenen Backup erneut aus. Ergebnis:
- Paketprüfung bestanden: 29 Datentabellen, 5 Assets, 465,7 KB; Schema, IDs, interne Referenzen, ZIP-Einträge, Asset-Manifest und Bytegrößen geprüft.
- Preview vollständig: 0 Ergänzen, 0 Aktualisieren, 73 Beibehalten, 711 Blockiert, 0 Konflikte, 0 manuell zu prüfen, 0 Löschungen vorgesehen.
- Receipt erfolgreich erstellt: `3755ec45-8008-4790-937e-fa2ebec6c859`.
- Angezeigte Ablaufzeit: 06.12.2026, 17:47:05.
- Receipt ist an die ausgewählte DEV-Mannschaft gebunden.
- UI zeigt ausdrücklich: `DB-only-Restore`; enthaltene Dateien und Bilder werden in Restore V1 nicht wiederhergestellt und nicht verändert.
- Alle vier Audit-Tabellen bleiben BLOCKED: 32 + 45 + 16 + 14 = 107 Datensätze.
- Keine Wiederherstellung ausgeführt; die Oberfläche bestätigt „Noch keine Änderungen ausgeführt“ und 0 Löschungen.

**Zeitliche Einschränkung:** Das Receipt hat eine TTL von 15 Minuten und die angezeigte Ablaufzeit 17:47:05 ist inzwischen verstrichen. Es ist daher nur ein erfolgreicher Ausstellungsnachweis und darf nicht für einen späteren Apply wiederverwendet werden. Für jede weitere Prüfung muss eine neue Vorschau mit neuem Receipt erstellt werden.

**Nachweisgrenze:** Die Browserausgabe enthält kein separates technisches Feld `write_count`; dessen Nullwert bleibt über den Preview-Contract und automatisierte Tests abgesichert. Die sichtbaren Browserindikatoren sind vollständiger Read-only-Preview-Status, 0 Löschungen und „Noch keine Änderungen ausgeführt“.

**RS05.58 Status: PASS – Code, CI, DEV-Webdeploy, aktive Edge Function und reale Browser-/Paketprüfung.**

**Sicherheitsgrenze:** Keine Apply-/Restore-Ausführung, keine Datenbank-/Storage-Schreiboperation, keine SQL-/Schemaänderung und kein PROD-Deployment. Receipt-Ausstellung ist keine Apply-Freigabe.


## RS06 – Restore Apply V1: Plan-Validierung (06.12.2026)

**Status: erster technischer Apply-Baustein implementiert; CI und DEV-Webdeploy PASS. Noch keine Datenbankmigration, keine Apply-RPC/Edge-Function-Ausführung, kein Restore und kein PROD.**

### Umsetzung auf develop
- Neues reines Modul `supabase/functions/ap-br02-restore-preview/restore-apply-contract.ts`.
- Validiert den kanonischen Row-Plan gegen die sechs Restore-V1-Kerntabellen: `positions`, `players`, `seasons`, `training_series`, `trainings`, `matchdays`.
- Prüft Zielteam-Bindung, Zeilenidentitäten, eindeutige Operationen, Zählerkonsistenz, Statuskonsistenz und die explizite Bestätigung jeder INSERT-/UPDATE-Zeile.
- INSERT-Payloads sind auf die tabellenspezifischen Felder begrenzt; `team_id` und `id` müssen exakt zum Ziel-/Zeilenkontext passen.
- UPDATE ist nur für die bestehende Newer-wins-Allowlist zulässig. Geschützte Felder, unbekannte Felder und nicht erlaubte Tabellenoperationen werden abgelehnt.
- Konflikte mit `KEEP_CURRENT_SKIP_BACKUP` werden als Skip/KEEP behandelt und erzeugen keine Writes.
- Bekannte Nicht-Core-Tabellen werden ausschließlich als explizite BLOCKED-Ausschlüsse akzeptiert. BLOCKED-Core-Zeilen verhindern Apply.
- Löschungen bleiben kategorisch ausgeschlossen; das Modul führt selbst keinerlei Datenbankzugriffe oder Writes aus.
- Tests in `restore-apply-contract_test.ts`; der bestehende Workflow `.github/workflows/ap-br02-preview-handler-check.yml` führt sie aus.

### Korrekturen aus CI
- Die ersten CI-Läufe #164–#170 deckten nacheinander TypeScript-Typfehler und Abweichungen zwischen Test-Fixtures und dem kanonischen Row-Plan-Format auf.
- Die Implementierung wurde daraufhin an die tatsächlichen Planner-Statuswerte (`manual_review`), Konfliktauflösung (`KEEP_CURRENT_SKIP_BACKUP`) und Nicht-Core-Blockzeilen (ohne Zeilenidentität) angepasst.
- Finaler AP-BR02 Preview Handler Check Run #171 auf Commit `462f2abd10de5c064de8f39ee7ea1178db19a63f`: **SUCCESS**. Der Apply-Vertragstest enthält 7 erfolgreiche Fälle; alle übrigen Workflow-Schritte einschließlich Handler-Typecheck und bestehender Receipt-Migration-Contract-Tests ebenfalls PASS.
- DEV-Webdeploy Run #2201 auf demselben Commit: **SUCCESS**. Das ist ausschließlich der Web-App-Deploy; keine Supabase-DB-Migration und kein Apply-Deploy.

### SQL-Änderungsprotokoll RS06
- In diesem RS06-Schritt wurde **keine SQL-Datei erstellt oder geändert**.
- Es wurde keine SQL-Anweisung mit Schreibwirkung ausgeführt; Supabase DEV wurde nur im Rahmen früherer Read-only-Prüfungen betrachtet.
- Vor der ersten SQL-Änderung wird eine versionierte Migration in `supabase/migrations/` erstellt und im Handover mit Zweck, DDL/RPC-Änderungen, betroffenen Objekten, Sicherheits-/Rollback-Konzept, Tests, Commit und Ausführungsstatus dokumentiert.
- Eine passende Rollback-Datei und ein statischer Migration-Contract-Test werden mitgeführt, soweit die Änderung reversibel ist.
- Migrationen werden ausschließlich nach separater ausdrücklicher Freigabe in Supabase DEV ausgeführt. PROD bleibt bis zu einer weiteren separaten Freigabe unangetastet.

### Nächster konkreter Schritt
Die transaktionale PostgreSQL-Apply-RPC vorbereiten. Dafür werden Receipt-Verbrauch/Idempotenz, Auth-/Team-Scope, serverseitig erneute Plan-/Fingerprint-Prüfung, Tabellen-/Feld-Allowlist, stale-target-Schutz, Eltern-Kind-Reihenfolge, vollständiger Rollback und Ergebnisprotokoll in einem Transaktionsentwurf umgesetzt. Vor einer Migration-Ausführung wird die vollständige SQL-Änderung einschließlich Rollback und Dokumentation separat zur Freigabe vorgelegt.

**Sicherheitsgrenze:** Der Apply-Vertrag ist noch kein ausführbarer Restore. Keine DB-/Storage-Writes, keine Restore-Ausführung, kein PROD.


### RS06 – Datenbankgrundlage geprüft (06.12.2026, Ergänzung)

- Read-only DEV-Audit der Receipt-/Attempt-Tabellen, Constraints, Indizes, Receipt-RPCs, Core-Tabellenconstraints und Migrationshistorie abgeschlossen.
- Detailbericht: `docs/AP_BR02_RS06_DATABASE_FOUNDATION_AUDIT_2026-12-06.md`, Commit `1fa818f`.
- Wichtige Feststellung: Die in DEV registrierte Foundation-Migration `20261204145315_ap_br02_restore_receipt_attempt_foundation_dev` ist unter dem erwarteten Dateinamen nicht in `develop` abrufbar. Die beiden Folge-Migrationen für Receipt-Ausstellung und Snapshot v17 sind vorhanden. Diese Quelllücke muss vor einer neuen DDL-Migration geschlossen werden; kein Überschreiben oder Überdecken durch eine neue Migration.
- Receipt-/Attempt-Schema und Constraints sind live bestätigt. Apply-RPC-Entwurf bleibt server-only, transaktional, mit Receipt-Zeilenlock, einmaligem Erfolg pro Receipt, stale-target-Schutz und atomarem Attempt-Protokoll.
- In diesem Audit ausschließlich SELECT/Metadatenabfragen; keine SQL-/Datenbankänderung, keine Apply-Ausführung, kein PROD.


### RS06 – Foundation-Migration abgeglichen und Quellenlücke geschlossen (06.12.2026)

- Die zuvor vermutete Quellenlücke war ein Suchfehler: Die Originaldatei ist vorhanden unter `supabase/migrations/20261204063000_ap_br02_restore_receipt_attempt_foundation_dev.sql` (Blob `649170c3ef600b802977315949dd71bf77bfcc20`).
- Zugehöriges guarded Rollback: `supabase/rollback/20261204063000_ap_br02_restore_receipt_attempt_foundation_dev_rollback.sql` (Blob `9dc17258ce47ab118d723ad2040a20bcc5e3bbc8`).
- Begleitdokumentation bestätigt DEV-Ausführung und Postflight.
- Dateizeitstempel und Supabase-Ledger-Version unterscheiden sich: Foundation-Datei `20261204063000`, Ledger `20261204145315`; Receipt-Issue-Datei `20261204160000`, Ledger `20261205045216`; Snapshot-v17-Datei `20261205182000`, Ledger `20261205172416`. Die jeweiligen Ledger-Einträge sind live in DEV bestätigt. Dateinamen werden nicht in Ledger-Versionen umgedeutet; keine Migration wird umbenannt oder erneut ausgeführt.
- Read-only-Abgleich: alle 16 Receipt-Spalten und 17 Attempt-Spalten einschließlich Typen, Nullability und Defaults stimmen mit Foundation-DDL überein. PK/FK/Unique-/Check-Constraints, Indizes, RLS/FORCE RLS und Policy-Abwesenheit sind live bestätigt.
- Snapshot-Version 17 ist die erwartete Folgeänderung durch die Snapshot-v17-Migration; initiale Foundation-Version 16 ist historisch korrekt.
- Der ursprüngliche Audit-Fehlbefund wurde in `docs/AP_BR02_RS06_DATABASE_FOUNDATION_AUDIT_2026-12-06.md` korrigiert, Commit `a371bff32d8341a4671f99e0e84a04e3a767748e`.
- Die Foundation-SQL-Datei enthält einen historischen Statuskommentar „nicht ausgeführt“, der durch die später dokumentierte DEV-Ausführung überholt ist. Die historische SQL-Quelle wurde nicht verändert; Ledger und Postflight sind die maßgeblichen Ausführungsnachweise.
- Im Abgleich wurden keine SQL-Dateien geändert und ausschließlich SELECT-/Metadatenabfragen ausgeführt. Kein DDL/DML, kein Apply/Restore, kein PROD.
- **Ergebnis: Foundation-Abgleich PASS; keine offene Quellenlücke.**

### Nächster Schritt RS06
Mit der verifizierten Receipt-/Attempt-Grundlage den transaktionalen Apply-Entwurf weiter ausarbeiten. Vor Erstellung der finalen SQL-Migration werden insbesondere der vollständige Row-Plan-Payload, serverseitige Revalidierung, Triggerwirkungen und FK-Abhängigkeiten für alle sechs Core-Tabellen geschlossen. Die vollständige Migration, ihr guarded Rollback, Contract-Test und SQL-Änderungsprotokoll werden vor jeder DEV-Ausführung separat vorgelegt.


### RS06 – Zielzustandsbindung und Core-Tabellen-Trigger/FK-Abgleich (06.12.2026)

- Read-only DEV-Abgleich der sechs V1-Core-Tabellen abgeschlossen: Constraints, Fremdschlüssel und nicht-interne Trigger wurden live geprüft; Details siehe Audit-Bericht Abschnitt 8.
- V1-FK-Struktur: alle sechs Tabellen hängen an `teams`; `trainings` referenziert optional `seasons` und `training_series`; `matchdays` referenziert optional `seasons`.
- Kritische Trigger identifiziert: Player-Update-Schutz für Team-/Aktivstatus, Matchday-Status-Folgeaktion `e05_reconcile_early_resets_on_matchday_status`, Updated-at-Trigger. Apply-Update-Allowlist schließt geschützte Felder und Matchday-Status aus. Trigger bleiben aktiv.
- `restore-row-plan.js` liefert bei jedem `update_newer` zusätzlich `expectedCurrent`: `id`, `team_id`, `updated_at` und die vollständige Tabelle-spezifische Update-Allowlist aus dem frisch gelesenen Zielzustand.
- `restore-apply-contract.ts` verlangt diesen erwarteten Zielzustand und validiert Identität, Team und Timestamp. SQL-Apply muss den gleichen Zustand unter Row-Lock in der DB-Transaktion vergleichen; sonst Abbruch und Rollback.
- Commit der Planner-Änderung `33ea07f`, Testfixture `c159241`, Validator `49687b0`, Validator-Test `3737aee`, differenzierte Fehlercodes `4c53a96`, stale-state-Test `254ae3c`.
- AP-BR02 Preview Handler Check #177: PASS; DEV-Webdeploy #2213: PASS.
- Dokumentation: Audit-Bericht Abschnitt 8/9, Commit `0c3e96a`.
- Kein SQL geändert oder ausgeführt; keine DB-/Storage-Writes, kein Apply/Restore, kein PROD.

### Nächster konkreter RS06-Schritt
Den transaktionalen Apply-Mechanismus auf Basis des vollständigen serverseitig neu validierten Row-Plans implementieren. Vor dem SQL-Entwurf müssen die serverseitige Revalidierung (Manifest/Snapshot und Fingerprints), exakte JSON-Payload-Vertragsform, RPC-Argumente, Service-Role-/Edge-Handler-Grenze und Transaktions-/Idempotenzregeln als gemeinsamer Vertrag feststehen. Danach vollständige Migration + guarded Rollback + statische SQL-Contract-Tests + SQL-Änderungsprotokoll in develop. Keine DEV-Ausführung ohne separate Freigabe.


### RS06 – Atomarer Apply V1 Quellimplementierung vorbereitet (06.12.2026)

- SQL-Quelle `supabase/migrations/20261206190000_ap_br02_restore_apply_v1.sql` angelegt; guarded Rollback unter `supabase/rollback/20261206190000_ap_br02_restore_apply_v1_rollback.sql`.
- Neue Edge Function `supabase/functions/ap-br02-restore-apply/index.ts`: Authentifizierung, aktuelle Berechtigungsprüfung, Receipt-/Fingerprint-Abgleich, erneute Read-only Preview und Aufruf der service_role-only Apply-RPC.
- Preview-Handler verwendet nun Receipt-V2, um den vollständigen serverseitig abgeleiteten Restore-Plan zusammen mit Fingerprints auf dem Receipt zu binden.
- SQL-RPCs: Receipt-V2-Ausstellung, Attempt-Replay-Lookup und atomarer Apply. Apply prüft Team-/Vereins-/Superadmin-Scope, sperrt Receipt und Zielzeilen, validiert Allowlist/Bestätigungen, vergleicht UPDATE- und KEEP-Zielzustände und protokolliert Erfolg in derselben Transaktion.
- V1 Write Scope bleibt auf `positions`, `players`, `seasons`, `training_series`, `trainings`, `matchdays` beschränkt; keine Deletes, Storage-Writes oder abhängigen Tabellen.
- Statischer SQL-Vertragstest ergänzt; CI-Workflow prüft Apply-TypeScript und SQL-Textvertrag.
- SQL-Änderungsprotokoll in `DB_MIGRATION_LOG.md` ergänzt; Migration als geplant/nicht ausgeführt gekennzeichnet.
- Audit-Bericht Abschnitt 10 dokumentiert Quellstand und offene Verifikationsgrenzen.
- CI #182 fand einen TypeScript-Typfehler bei der Receipt-Rückgabe; behoben. CI #183 läuft/Ergebnis noch offen.
- **Wichtig:** Migration nicht auf DEV ausgeführt; Apply Edge Function nicht deployed; kein echter Restore, keine Fachdaten-/Storage-Writes und kein PROD.
- Vor Freigabe zur DEV-Ausführung müssen SQL-/PLpgSQL-Parserprüfung, vollständige CI, RPC-Security-/Service-Role-Claim-Verifikation, kontrollierter Integrationstest einschließlich Rollback und Retry durchgeführt werden.

**Status:** Implementierung in `develop` vorbereitet, nicht einsatzbereit/abgenommen. Nächster Schritt: CI #183 abschließen und SQL-/RPC-Laufzeitrisiken vor DEV-Migrationsfreigabe beheben.


### RS06 – CI-Ergebnis nach Korrekturen (06.12.2026)
- AP-BR02 Preview Handler Check #184: SUCCESS auf Commit `663fb61d2e6e7c8cd119420b93406eab31cc4f15`.
- Alle 17 Prüfschritte erfolgreich, darunter Preview-/Apply-Typechecks und statische SQL-Vertragstests.
- DEV-Deploy #2233: SUCCESS (Webdeploy; keine Supabase-Edge-Function-Deploys).
- Migration, Preview-V2-Handler und Apply-Edge-Function sind noch nicht in Supabase DEV deployed. Kein SQL ausgeführt, keine Daten verändert, kein Restore, kein PROD.
- Statische Tests beweisen keine PL/pgSQL-Laufzeitfähigkeit. Vor DEV-Ausführung muss eine separate SQL-/RPC-Laufzeitprüfung und Security-Verifikation abgeschlossen werden.


## RS07 – Lokale Abnahme und Edge-Function-Deploy nach DEV (07.12.2026)

**Status: Preview V14 und Apply V1 in Supabase DEV aktiv und verifiziert. Kein Apply aufgerufen, kein Restore, keine SQL-Änderung, kein PROD.**

### Lokale automatisierte Prüfung
- Alle 16 Schritte des Workflows `.github/workflows/ap-br02-preview-handler-check.yml` lokal mit Deno 2 ausgeführt: 126 Tests, 0 Fehler (Typechecks Preview/Apply, Row-Plan, Fingerprints, Receipt-Eignung, statischer SQL-Vertragstest).

### Supabase DEV (pzazqvvoruqnqhcorbwx)
- `ap-br02-restore-apply`: neu, Version 1, ACTIVE, `verify_jwt=true`; Live-Quelltext zurückgelesen und mit `develop` verglichen (SUPA-2026-003).
- `ap-br02-restore-preview`: Version 13 → 14, ACTIVE, `verify_jwt=true`; alle 8 Bundle-Dateien per SHA-256 mit `develop` (Commit `a48d4b9`) verglichen, 8/8 identisch (SUPA-2026-004).
- Freigabe des Nutzers: „Ja, starte mit Schritt 1 und deploye danach nach DEV“.

### Dokumentationsnachträge
- `SUPABASE_CHANGELOG.md`: SUPA-2026-003/004 neu; SUPA-2026-005 verweist auf die bisher nur hier im Handoff belegten früheren AP-BR02-Deployments. Dabei aufgefallen: `create-backup-package` steht in DEV auf **Version 6** (06.12.2026, 14:44), im Handoff ist nur Version 5 ausdrücklich belegt; der Live-Code enthält die Audit-Kopplung aus RS05.55.
- `src/backup/restore-row-plan.js` war gegenüber der Edge-Function-Kopie veraltet (fehlende RS06-Logik `expectedCurrent` / `KEEP_TARGET_MISSING`). Von der Edge-Function-Kopie übernommen; Dateien jetzt identisch. Die Datei wird derzeit von keinem Client-Code importiert.

### Bekannte offene Punkte (nicht bearbeitet)
- PROD (`main`) enthält noch die alte, destruktive Funktion „JSON wiederherstellen“; auf `develop` ist sie deaktiviert.
- `main` enthält den Commit `80b0e3c`, der nicht auf `develop` liegt; der Fast-Forward-Workflow „Deploy PROD“ würde daran scheitern.
- In PROD fehlen alle AP-BR02-Migrationen.
- Security-Advisor-Hinweis: Wrapper `public.ap_br02_issue_restore_preview_receipt_v1` ist weiterhin für `authenticated` ausführbar (aus der Zeit vor RS06).

### RS07 – Isolierte Testumgebung in DEV angelegt (07.12.2026)
- Eigene Cloud-Arbeitsumgebung „jugendmannschaft“ mit Netzwerkfreigabe ausschließlich für `pzazqvvoruqnqhcorbwx.supabase.co` (DEV); PROD nicht erreichbar.
- Testverein „AP-BR02 Restore-Test“ mit Mannschaft A (`…0000000000a1`, Testinhalt) und B (`…0000000000b1`) sowie vier Testkonten `apbr02-{admin-a,trainer-a,admin-b,club-admin}@example.com`. Details, IDs und Rückbau: `DB_MIGRATION_LOG.md`, DB-DATA-2026-APBR02-RS07.
- Passwörter nur in einer zugriffsgeschützten Datei der Arbeitssitzung; nicht im Repo, nicht im Chat.

### RS07 – Negativtests gegen Preview V14 / Apply V1 (07.12.2026)
Freigabe des Nutzers: „Ja, starte mit 1–4, Restore-Test heben wir für Schritt 5 auf“.

Vorbereitung: Admin A erstellt über `create-backup-package` ein Backup von Mannschaft A (Kategorien team_core, training, matchday, season_history; Snapshot v17) und ruft die Vorschau auf. Ergebnis: `read_only_ready`, Row-Plan 10× keep, 2× blocked (`teams`, `player_positions` außerhalb V1-Write-Scope), 0 insert/update/conflict; Beleg R1 ausgestellt.

Sicherheitsregel während der Tests: Admin A hat nie einen vollständig korrekt gebundenen Apply-Aufruf mit gültigem Beleg gesendet (das wäre ein echter Restore).

| Nr. | Fall | Erwartung | Ergebnis |
|---|---|---|---|
| 1a | Admin B: Vorschau für Mannschaft A | 403 | PASS – 403 „Kein Zugriff auf diesen Mannschaftskontext.“ |
| 1b | Admin B: Apply für Mannschaft A mit Beleg R1 | 403 | PASS – 403 `TEAM_ACCESS_DENIED` |
| 1c | Admin B: Paket von A als Mannschaft B ausgegeben (Scope im Manifest umgeschrieben) | blockiert | PASS – 200, `status=blocked`, `BACKUP_TEAM_OR_FOREIGN_KEY_SCOPE_INVALID`, kein Beleg, `write_count=0` |
| 2a | Trainer A (ohne Admin): Vorschau | 403 | PASS – 403 |
| 2b | Trainer A: Apply mit Beleg R1 | 403 | PASS – 403 `TEAM_ACCESS_DENIED` |
| 3 | Admin A: Apply mit abgelaufenem Beleg R1 (Aufruf 47 s nach Ablauf) | 409 | PASS – 409 `RESTORE_PREVIEW_STALE_OR_CHANGED` (die erneute Vorschau stellt einen neuen Beleg aus, dessen ID nicht zu R1 passt) |
| 4a | Apply ohne Anmeldung | 401 | PASS – 401 `AUTH_REQUIRED` |
| 4b | Apply mit gefälschtem Token | 401 | PASS – 401 `Invalid JWT` (Gateway) |
| 4c | Admin A: Beleg R1 mit verändertem Zielzustands-Fingerprint | 409 | PASS – 409 `RESTORE_PREVIEW_STALE_OR_CHANGED` |
| 4d | Admin A: erfundene Beleg-ID | 409 | PASS – 409 `RESTORE_PREVIEW_STALE_OR_CHANGED` |
| 4e | Admin A: manipuliertes Paket (Spieler-Notiz + Zeitstempel 2099) mit Beleg R1 | 409 | PASS – 409 `RESTORE_PREVIEW_STALE_OR_CHANGED` |
| 4f | Admin A: Anfrage ohne Bestätigungsliste | 400 | PASS – 400 `APPLY_BINDING_OR_CONFIRMATIONS_INVALID` |
| 4g | Admin A: Apply-RPC direkt per REST an der Edge Function vorbei | verweigert | PASS – 403, Postgres 42501 permission denied |

Postflight nach Test 3 (17:21 UTC): weiterhin 0 Einträge in `restore_attempts`, Fachdaten von Mannschaft A unverändert, 4 Belege für Mannschaft A (zusätzlich der bei Test 3 neu ausgestellte, ungenutzte Beleg).

**Ergebnis RS07-Negativtests 1–4: alle 13 Fälle PASS.** Replay-Test (doppeltes Absenden) bewusst auf Schritt 5 (echter Restore-Test) verschoben.

Postflight (Datenbank, nach Tests 1/2/4): 0 Einträge in `ap_br02_private.restore_attempts`; Fachdaten von Mannschaft A unverändert (alle `updated_at` = Anlagezeitpunkt). In `ap_br02_private.restore_receipts` entstanden für Mannschaft A 3 Belege (R1, Test 4e, Vereinsadmin) – erwartetes Verhalten der Vorschau.

### Befund F-RS07-01 – Vereinsadmin erhält ohne ausgewählten Vereinskontext keinen Beleg
- Beobachtung: Der Test-Vereinsadmin erhält von der Vorschau `read_only_ready`, aber `receipt_error = RESTORE_RECEIPT_ISSUE_FAILED`.
- Ursache: Die Edge Function autorisiert über `can_manage_club_context` (für Nicht-Superadmins genügt `club_members` + `club_member_roles`). Die SQL-RPC `ap_br02_issue_restore_preview_receipt_v2` verlangt für den Vereinsweg zusätzlich eine Zeile in `user_club_context` (ausgewählter Vereinskontext).
- Gegenprobe: Nach `select_club_context` durch den Test-Vereinsadmin wird der Beleg ausgestellt.
- Tragweite: In DEV hat aktuell kein Vereinsadmin einen gespeicherten Vereinskontext; in `index.html` wird `select_club_context` nur im Vereinskachel-Dialog aufgerufen. Vereinsadmins könnten Restore damit in der Praxis nicht nutzen; Mannschaftsadmins sind nicht betroffen. Sicherheitsrisiko: keines (die Prüfung ist strenger, nicht lockerer).
- Entscheidung offen: Edge- und SQL-Regel angleichen (entweder Kontext in der UI vor Restore erzwingen oder SQL-Bedingung lockern). Erst klären, wie der Vereinsadmin-Ablauf in der App fachlich gedacht ist.
- Nebenwirkung der Gegenprobe: `user_club_context`-Zeile für das Test-Vereinsadmin-Konto (Teil der Testdaten, wird mit dem Konto entfernt).

### RS07 – Entscheidungen des Nutzers zur Restore-Ansicht (07.12.2026)
- Skizze (Wireframe, 5 Bildschirme): Claude-Artifact „KADAssist – Skizze Restore-Bestätigung“.
- Frage 1 – einzelne Einträge abwählbar: zunächst „ja“, am 08.12.2026 vom Nutzer revidiert: **nein – alles oder nichts.** Mit der Bestätigung werden alle insert/update-Vorschläge zusammen übernommen. Das entspricht dem bestehenden Verhalten der Apply-RPC (`RESTORE_APPLY_ROW_NOT_CONFIRMED` / `RESTORE_APPLY_CONFIRMATION_SET_MISMATCH`); keine Änderung nötig. Die Oberfläche sendet bei Bestätigung alle Vorschlags-Schlüssel.
- Frage 2 – technische Details (IDs, Prüfcodes) nur für Superadmin: **ja**.
- Frage 3 – Vereinsadmin / Mehrmannschafts-Backups: Restore V1 akzeptiert nur Pakete mit genau einer Mannschaft (`TEAM_SET_MISMATCH` in `validateRestorePreviewRequest`; UI zeigt „Mehrteam- und Plattformpakete bleiben gesperrt“). Vereinbart: nach Schritt 5 als eigener Schritt „Mannschaft aus Vereins-/Plattform-Backup wählen“ – Restore immer einzeln pro Mannschaft; beim Vereinsweg setzt die App dabei den Vereinskontext (löst F-RS07-01, SQL-Regel bleibt streng).

### RS07 – Schritt 5: echter Restore-Test in Testmannschaft A (07.12.2026)
Freigabe des Nutzers: „Ok weiter“ auf den Vorschlag „zuerst Schritt 5 mit einer Mannschaft“. Ausgeführt ausschließlich in Testmannschaft A über die Edge Functions (noch ohne App-Oberfläche).

| Schritt | Ergebnis |
|---|---|
| Datenverlust simulieren: Admin A löscht per REST (wie die App) Spieler „Testspieler Drei“ (`…00e3`) und „AP-BR02 Training 2“ (`…0102`) | je 1 Zeile gelöscht |
| Vorschau mit Backup von 17:03 UTC | `read_only_ready`, insert 2, keep 8, blocked 2 (`teams`, `player_positions`), Beleg `a9c6823b-…` |
| **Fehler-/Rollback-Test:** nur `players:…00e3` bestätigt, Training nicht | 409 `RESTORE_APPLY_FAILED` / `RESTORE_APPLY_ROW_NOT_CONFIRMED`; der zuerst eingefügte Spieler ist danach **nicht** vorhanden → Transaktion vollständig zurückgerollt; Beleg nicht verbraucht |
| **Echter Restore** mit beiden Bestätigungen | 200 `succeeded`, insert 2, keep 8, delete 0, `assets_restored=false` |
| **Wiederholung** mit identischer Anfrage | 200 `succeeded`, `replayed=true`, gleiches `committed_at`; keine Duplikate (3 Spieler, 2 Trainings) |
| Datenbank danach | Spieler und Training inhaltlich wie im Backup; 1 Eintrag in `restore_attempts`, 1 Beleg `consumed` |
| Neue Vorschau mit demselben Backup | insert 0, keep 8, blocked 4 → siehe F-RS07-02; kein Beleg (`RESTORE_RECEIPT_NOT_ISSUABLE`) |

Definition of Done (Server-Ebene): fehlende Daten wiederhergestellt ✔, Wiederholung ohne Duplikate ✔, gezielter Fehler vollständig zurückgerollt ✔. Offen: Ablauf über die App-Oberfläche (Backup wählen → Vorschau → ausdrücklich bestätigen → Kontrolle nach Neuladen).

### Befund F-RS07-02 – Wiederhergestellte Einträge erscheinen in späteren Vorschauen als „blockiert“
- Beobachtung: Nach dem Restore meldet die Vorschau mit demselben Backup die beiden wiederhergestellten Zeilen als `blocked` / `PROTECTED_FIELD`.
- Ursache: Die Insert-Projektion (`INSERT_FIELDS` in `restore-row-plan.js` und Allowlist in der Apply-RPC) übernimmt `created_at`/`updated_at` nicht; die DB setzt den Restore-Zeitpunkt. `decideRestoreOperation` zählt `created_at` zu `PROTECTED_FIELDS` und blockiert bei Abweichung.
- Folgen: Kein Datenschaden, keine Duplikate. Aber: (a) der Nutzer sähe „2 blockiert“ ohne verständlichen Grund, (b) mit diesem Backup ist kein weiterer Beleg/Restore möglich, (c) das ursprüngliche Anlagedatum geht verloren.
- Stand 08.12.2026: Option 1 umgesetzt (Commit `9f3957d`, Migration `20261208090000`, `created_at` **und** `updated_at`) und **in DEV ausgeführt** – siehe Abschnitt unten, DB-MIG-2026-APBR02-RS07 und SUPA-2026-006.
- Lösungsoptionen (ursprünglich): (1) `created_at` beim Insert aus dem Backup übernehmen (Row-Plan + SQL-Allowlist, also neue Migration) – bewahrt das Original; (2) `created_at` beim Keep-Vergleich ignorieren – kleiner, verliert aber das Originaldatum. Empfehlung: Option 1.

### Nächste Schritte
1. Negativtests in DEV gegen die deployten Funktionen: fremde Mannschaft, Trainer ohne Adminrecht, abgelaufenes Receipt, Replay mit gleichem Receipt (benötigt Testkonten; separate Freigabe).
2. Skizze/Wireframe der Restore-Bestätigungsansicht mit dem Nutzer abstimmen (Summen je Datenbereich und Entscheidung, Konflikte hervorgehoben, technische Details nur auf Aufklappen, rollenabhängige Detailtiefe).
3. ~~Echter Restore-Test in DEV~~ – auf Server-Ebene erledigt (siehe oben); offen: F-RS07-02 beheben, App-Oberfläche nach Skizze, danach „Mannschaft aus Vereins-Backup wählen“.
4. Kontext-Übergabe für neue Chats: `docs/AP_BR02_KONTEXT_UEBERGABE_2026-12-08.md` (Stand 08.12.2026, inkl. Startnachricht).

### RS07 – F-RS07-02 in DEV umgesetzt (08.12.2026)
Freigabe des Nutzers: „Freigabe erteilt.“

| Schritt | Ergebnis |
|---|---|
| Probelauf der Migration in DEV (Transaktion, erzwungener Abbruch) | fehlerfrei; neuer Funktionskörper = Datei; danach Live-Stand unverändert |
| Migration ausgeführt (Ledger `20261208041813`) | Postflight: Funktionskörper, SECURITY DEFINER, search_path, Signatur und Rechte wie erwartet |
| Preview Version 15 deployt | 8/8 Dateien identisch mit `develop` (SUPA-2026-006) |
| Restore-Test Testmannschaft A wiederholt | insert 2, Teilbestätigung vollständig zurückgerollt, Wiederholung `replayed=true`, **neue Vorschau keep 10, Konflikte 0, Beleg ausgestellt**; Zeitstempel = Backup |

**Befund F-RS07-02: behoben in DEV.** Verbleibende „blockiert“-Zeilen (`teams`, `player_positions`) sind bewusst außerhalb des V1-Schreibumfangs und verhindern den Beleg nicht.

## RS08 – Restore-Ansicht in der App (08.12.2026)

**Status: auf `develop` umgesetzt, lokal und im Browser (mit simuliertem Server) geprüft. Keine Supabase-Änderung, kein SQL, kein PROD, kein Restore ausgeführt.**

### Ablauf
- High-Fidelity-Entwurf vom Nutzer freigegeben („Ok. Weiter“): Claude-Artifact „KADAssist – Restore-Ansicht (High-Fidelity)“, https://claude.ai/artifact/C2ymjpxaLyYUbE2ALiotch (5 Bildschirme, Grundlage: Wireframe „KADAssist – Skizze Restore-Bestätigung“).
- Einstieg unverändert: Daten & Sicherung → „Backup prüfen“ → Paket entschlüsseln/prüfen → Knopf „Wiederherstellung prüfen (Vorschau)“. Die bisherige Text-Vorschau ist ersetzt.
- Bildschirme im bestehenden Dialog: Übersicht (Summen ergänzt/aktualisiert/gelöscht, Datenbereiche, „Nicht Teil dieser Wiederherstellung“, Restlaufzeit des Belegs) → Datenbereich (Einträge im Klartext, Feldvergleich „Aktuell/Danach“) → Bestätigen (ein Häkchen für alle Änderungen, Knopf erst danach aktiv) → Ergebnis bzw. „Nicht wiederhergestellt“ mit genau dem zutreffenden Grund und „Neue Vorschau erstellen“.
- 5.5 (09.12.2026, laut Rückmeldung des Nutzers **ok**): 2.1 (Training) und 4.1 (Spieltag) erneut erfolgreich.
- **Ergebnis App-Tests Restore V2 in DEV:** 2.1–2.3, 3.1, 4.1–4.5, 5.3–5.5 bestanden laut Rückmeldung des Nutzers. 5.1 und 5.2 sind in der App nicht nachstellbar und lokal abgedeckt. Befund Vereinswappen: Variante a (Superadmin darf Wappen lesen) nach Freigabe in DEV umgesetzt (DB-MIG-2026-IMGSEC03-SA, SUPA-2026-012), App-Test laut Rückmeldung des Nutzers ok (Wappen sichtbar). Weiter offen: Wiederherstellung einzelner Mannschaften/Vereine aus Plattform- bzw. Vereinsbackups (Stufen 1–3), PROD-Übernahme (nur mit Freigabe).
- Nach erfolgreichem Restore lädt die App die Daten neu (`loadApp`).
- Technische Details (Tabellen, gekürzte IDs, Prüfcodes, Fehlercodes) nur für Superadmin, zugeklappt.

### Umsetzung
- `src/backup/restore-review-model.js` (neu, reine Logik ohne DOM/Netzwerk): Anzeige-Modell aus Preview-Antwort und Paket, vollständige Bestätigungsliste (`confirmed_row_keys` = alle insert/update-Vorschläge, Format `tabelle:uuid`), Apply-Request, Zuordnung der Apply-Antworten zu den Fällen „abgelaufen / geändert / keine Berechtigung / Anmeldung / technischer Fehler“.
- `index.html`: `openRestoreReview(preview, manifest)` und Styles `#ap-br02-restore-review` (inkl. dunklem Modus). Schreibt ausschließlich über `ap-br02-restore-apply`.
- Test: `supabase/functions/ap-br02-restore-preview/restore-review-model_test.ts` (7 Fälle, Pläne aus dem echten `buildRestoreRowPlan`), im Workflow `ap-br02-preview-handler-check.yml` ergänzt.

### Prüfung
- Alle 15 Workflow-Schritte lokal mit Deno 2: 141 Tests bestanden, 0 fehlgeschlagen (vorher 134).
- Browser-Test (Playwright) mit dem Original-Code aus `index.html` und simulierten Edge-Function-Antworten: Knopf vor dem Häkchen gesperrt, danach aktiv; gesendete Bestätigungsliste vollständig; Erfolg → Daten neu geladen; 409 → Abbruchansicht → neue Vorschau; Konflikt → kein Bestätigungsknopf; keine JavaScript-Fehler; heller und dunkler Modus.
- Offen: Abnahme durch den Nutzer in DEV über die App (braucht Testkonten mit neu gesetzten Passwörtern → eigene Freigabe).

### Befund F-RS08-01 – Konflikte: Entwurf und Server weichen ab
- Entwurf/Skizze zeigen einen Restore, bei dem ein Konflikt-Eintrag übersprungen wird („aktueller Stand bleibt“).
- Der Server erlaubt das in V1 nicht: Bei mindestens einem Konflikt stellt die Vorschau keinen Beleg aus (`canIssuePreviewReceipt`: `counts.conflict === 0`, `tableConflicts === 0`), und die Apply-RPC lehnt Pläne mit Konflikten ab.
- Umsetzung in der App: Bei Konflikten zeigt die Übersicht die betroffenen Einträge mit „aktuell / im Backup“ und erklärt, dass mit diesem Backup derzeit nicht wiederhergestellt werden kann; es gibt keinen Bestätigungsknopf. Kein Sicherheitsrisiko (strenger, nicht lockerer).
- **Entscheidung des Nutzers (08.12.2026): Variante A – so lassen.** Konflikte sperren den Restore; kein serverseitiges „Konflikte überspringen“. Die Abbildung im High-Fidelity-Entwurf (Konflikt wird übersprungen) gilt damit nicht.

### RS08 – Testkonten für die App-Abnahme (08.12.2026)
- Passwörter der 4 Testkonten in DEV neu gesetzt (Freigabe „Passwörter setzen“), Login und Rollen verifiziert. Details: `DB_MIGRATION_LOG.md`, Nachtrag DB-DATA-2026-APBR02-RS07 vom 08.12.2026.
- Sitzung dafür auf die Cloud-Umgebung „jugendmannschaft“ umgestellt (Netzwerk nur DEV).

### Befund F-RS08-02 – Training mit Ereignissen gelöscht: Vorschau blockiert (08.12.2026)
- Beobachtung (laut Rückmeldung des Nutzers): Nach dem Löschen eines Trainings meldet die Vorschau `TARGET_FOREIGN_KEY_SCOPE_INVALID`. Read-only-Prüfung in DEV: in genau einer Mannschaft (nicht Testmannschaft A) zeigt 1 Verhaltensereignis auf ein nicht mehr vorhandenes Training.
- Ursache (Code/Doku): `training_behavior_events.training_id` ist absichtlich ohne Fremdschlüssel (Historienreferenz), die Vorschau prüft sie aber als harte Referenz. Details und Folgen für die Kaderempfehlung: `docs/AP_BR02_KADEREMPFEHLUNG_DATENABDECKUNG_2026-12-08.md`.
- Status: **behoben in DEV (08.12.2026)**, siehe nächster Abschnitt.

### F-RS08-02 behoben – Vorschau Version 16 (08.12.2026)
- Freigabe des Nutzers: „Ja“ (Schritt 1 des Plans Restore V2).
- Schema-Lesung (nur Struktur) bestätigte: ohne Fremdschlüssel sind `training_behavior_events.training_id/season_id`, `training_suspensions.season_id/intended_matchday_id/served_matchday_id`, `training_suspension_exceptions.matchday_id`, `matchday_early_suspension_resets.matchday_id/season_id`. Dieselbe Blockade wäre also auch nach dem Löschen eines Spieltags mit Sperrbezug aufgetreten.
- Änderung (Commit `2981d10`): diese Verweise in `PREVIEW_PARENT_REFS` als `historical:true` markiert. Zielprüfung in `index.ts` und `validateBackupTeamClosure` dulden einen fehlenden Elterneintrag; ein vorhandener muss weiter zur Mannschaft gehören (Test „Vorhandenes Training einer fremden Mannschaft bleibt verboten“). `validatePackageManifest` prüft diese Verweise nicht mehr innerhalb des Pakets (sonst scheitern Backups, die nach dem Löschen erstellt wurden). Alle übrigen Verweise bleiben hart.
- Tests: neue Datei `restore-preview-historical-refs_test.ts` (7 Tests), CI-Schritt ergänzt; lokal alle 16 Workflow-Schritte grün, 148 Tests.
- Deployment DEV: `ap-br02-restore-preview` Version 16 (SUPA-2026-007), 8/8 Dateien nach dem Deployment bytegleich zurückgelesen; OPTIONS 200, POST ohne Anmeldung 401. Kein SQL, PROD unberührt.
- Offen: fachlicher Test durch den Nutzer (Vorschau in der betroffenen Mannschaft erneut öffnen). Hinweis: V1 stellt nur das Training selbst wieder her, nicht Anwesenheit, Zu-/Absagen oder Ereignisse (Schritte 2 und 5).

### Restore V2 Schritt 2 – Anwesenheit und Zu-/Absagen (in DEV umgesetzt 08.12.2026)
- Anlass: Nutzer (Vorschau nach V16 laut Rückmeldung erfolgreich: „1 wird ergänzt“): kaderempfehlungsrelevante Daten wiederherstellen. Nebenbefund des Nutzers: im Kasten „Nicht Teil dieser Wiederherstellung“ standen technische Tabellennamen → behoben (nur Klartext, unbekannte Tabellen als „Weitere Daten“).
- Schema-Lesung DEV (nur Struktur): `attendance(training_id, player_id, present boolean NOT NULL DEFAULT false)`, `training_responses(training_id, player_id, status text NOT NULL DEFAULT 'open' CHECK open/yes/no, created_at timestamptz NOT NULL DEFAULT now())`, je PK `(training_id, player_id)`, FKs CASCADE; keine Trigger.
- Regeln: nur ergänzen. Fehlt ein Eintrag → Einfügung (bestätigungspflichtig, Schlüssel `tabelle:training_id:player_id`). Vorhandener Eintrag mit anderem Wert → **aktueller Wert bleibt** (`LINK_CURRENT_VALUE_KEPT`, kein Konflikt, weil kein Zeitstempel vorhanden). Training und Spieler müssen nach dem Kern-Restore zur Mannschaft gehören.
- Code (Commit folgt): `restore-row-plan.js` (LINK_TABLES, Planung nach den Kern-Tabellen), `restore-planner.js` (abweichende Werte kein Konflikt), `restore-apply-contract.ts` (JS-Spiegel), `src/backup/restore-review-model.js` (Bereiche „Anwesenheit“, „Zu- und Absagen“, Klartextnamen).
- SQL: `supabase/migrations/20261208180000_ap_br02_restore_apply_v1_training_links.sql`, Rollback unter `supabase/rollback/`. Ersetzt nur `ap_br02_private.apply_restore_preview_receipt_v1`; alte Pläne bleiben gültig.
- Vorab-Prüfung DEV (read-only): Live-`prosrc` md5 `5499201e79422f1d41efd9cd8ff03f11` = RS07-Migration. Erwarteter md5 nach Migration: `07fe6aa615f96d1f6d36f518494f5181`.
- Tests: CI lokal 17 Schritte, 157 Tests grün; zusätzlich echter Lauf der Funktion auf lokalem Wegwerf-Postgres (`tools/ap-br02-local-sql/`, 10/10 Szenarien PASS).
- Ausgeführt nach Freigabe „Freigabe erteilt“: Migration in DEV (Ledger `20261208172255`, Postflight md5 `07fe6aa6…` wie erwartet, DB-MIG-2026-APBR02-V2S2), danach Vorschau Version 17 (SUPA-2026-008, 8/8 Dateien bytegleich, OPTIONS 200, POST ohne Anmeldung 401).
- Offen: Test in der App durch den Nutzer (zuerst Testmannschaft A).

### Restore V2 Schritt 3 – Kadergröße (08.12.2026, nur Anzeige)
- Entscheidung des Nutzers: „Nur anzeigen“. Die Wiederherstellung überschreibt `teams.recommended_squad_size` nie.
- Umsetzung nur in der App: `squadSizeNotice()` in `src/backup/restore-review-model.js` vergleicht den Backup-Wert der gewählten Mannschaft mit dem frisch gelesenen aktuellen Wert (`teams.recommended_squad_size`, über die normale Anmeldung/RLS). Bei Abweichung zeigt die Übersicht einen neutralen Hinweis; die Bestätigungsseite nennt „Die Kadergröße bleibt X“. Kein SQL, keine Edge-Function-Änderung, keine Bestätigungsschlüssel.
- Tests: 2 neue Tests in `restore-review-model_test.ts`; alle 17 CI-Schritte lokal grün (159 Tests).
- Offen: Sichtprüfung durch den Nutzer in DEV (Kadergröße unter „Kaderplanung“ ändern, danach Vorschau öffnen).

### Restore V2 Schritt 4 – Nominierungen und Einsätze (in DEV umgesetzt 08.12.2026)
- Schema-Lesung DEV (nur Struktur, Freigabe „Ja“): siehe `docs/AP_BR02_KADEREMPFEHLUNG_DATENABDECKUNG_2026-12-08.md`, Abschnitt 6.
- Entscheidungen des Nutzers: inaktive und gesperrte Spieler weglassen (mit Hinweis); automatische Folgen zulassen und vorher anzeigen.
- Planer (`restore-row-plan.js`): `matchday_players` als Zuordnungstabelle mit Schlüssel `(matchday_id, player_id)`. Neue Operation `skip` (Status `ready`, Gründe `MATCHDAY_PLAYER_INACTIVE`, `MATCHDAY_PLAYER_SUSPENDED`), Zähler `counts.skip`. Einfügungen tragen `sideEffects` (`reminder_fulfilled`, `early_reset_cancelled`), berechnet wie die Trigger in der Einfügereihenfolge der RPC. `restore-planner.js`: abweichende Nominierung ist kein Konflikt.
- Vorschau (`index.ts`): liest bei Nominierungen zusätzlich Sperren, Ausnahmen, Vormerkungen und vorzeitige Rücksetzungen der Mannschaft (nur SELECT, über die bestehende Eltern-Hülle). Wird Version 18.
- SQL: `supabase/migrations/20261208200000_ap_br02_restore_apply_v1_matchday_players.sql` (Blob `fd5ac091…`), Rollback `supabase/rollback/20261208200000_…_rollback.sql` (Blob `f92f6757…`, = Funktionskörper Schritt 2). Ersetzt nur `ap_br02_private.apply_restore_preview_receipt_v1`; Trigger laufen normal (keine Umgehung); `skip` wird beim Ausführen erneut geprüft; `auth.uid()` wird transaktionslokal auf den wiederherstellenden Benutzer gesetzt, damit die Audit-Einträge der Trigger ihn nennen. Alte Pläne bleiben gültig.
- Erwarteter md5 des Funktionskörpers: vorher `07fe6aa615f96d1f6d36f518494f5181` (lokal nachgerechnet = DEV-Stand), nachher `f7d607a9b7ec5f3168460ba6d13d7779` (Länge 36270).
- App: Bereich „Nominierungen und Einsätze“, Abschnitt „Wird nicht ergänzt“, Hinweis „Dadurch passiert automatisch“ in Übersicht, Bereich und Bestätigung. Sichtprüfung mit simulierter Vorschau (Playwright, lokal).
- Tests: alle 18 CI-Schritte lokal grün (169 Tests; neu `restore-matchday-players_test.ts` mit 8 Tests, 3 statische SQL-Tests). Lokaler Postgres mit den echten Triggern: `run-matchday.ts` 14/14 PASS, `run.ts` (Schritt 2 gegen neue Funktion) 10/10 PASS.
- **Ausgeführt nach „Freigabe erteilt“ (08.12.2026):** Migration in DEV (Ledger `20261208191844`, md5 vorher/nachher wie erwartet, DB-MIG-2026-APBR02-V2S4), danach Vorschau Version 18 (8/8 Dateien bytegleich, ezbr `dbdb5801…`, SUPA-2026-009). OPTIONS 200, POST ohne Anmeldung 401.
- Offen: Test über die App durch den Nutzer (Testmannschaft A: Spieltag mit Nominierungen löschen, wiederherstellen).

### Restore V2 Schritt 5 – Disziplin-Verbund (in DEV umgesetzt 08.12.2026)
- Schema-Lesung DEV (nur Struktur, Freigabe „Vorschlag ok, Struktur lesen ja“): siehe `docs/AP_BR02_KADEREMPFEHLUNG_DATENABDECKUNG_2026-12-08.md`, Abschnitt 7.
- Entscheidungen des Nutzers („Vorschlag ok“): (1) neu verknüpfen + Fehlendes als ganze Kette ergänzen, nichts neu berechnen, nichts Vorhandenes ändern (Neu-Verknüpfen füllt nur ein heute **leeres** `player_id`); (2) Benutzer-Verweise bleiben, wenn das Konto existiert, sonst leer (Namens-Snapshot bleibt); (3) Widersprüche zum heutigen Stand werden weggelassen und angezeigt; (4) offene Sperren/Rücksetzungen mit fehlendem oder vergangenem Spieltag kommen unverändert zurück, mit Hinweis. Zusätzlich (Vorschlag Claude): Spielarten-Einstellungen der Mannschaft werden nicht geschrieben (wie Kadergröße).
- Tabellen: `training_behavior_events`, `training_suspensions`, `training_suspension_exceptions`, `matchday_early_suspension_resets`, `matchday_nomination_reminders` und die vier Protokolltabellen.
- Planer: neu `restore-discipline-plan.js` (Kopie in `src/backup/`). Operationen `keep`, `relink` (Status `manual_review`, `relinkData {player_id}`, Zähler `counts.relink`), `insert` (alle Spalten, `team_id` = Zielmannschaft, optional `notices`), `skip` (Gründe `DISCIPLINE_PARENT_PRESENT`, `…_PARENT_NOT_RESTORED`, `…_PLAYER_NOT_AVAILABLE`, `…_REFERENCE_MISSING`, `…_UNIQUE_CONFLICT`, `…_RELINK_CONFLICT`). Ungültige Backup-Zeilen → `blocked` (`DISCIPLINE_VALUE_INVALID`). Eindeutigkeitsregeln werden auf dem Endstand simuliert. `restore-planner.js`: vorhandene Disziplin-Einträge sind kein Konflikt („bleibt“).
- Vorschau (`index.ts`): keine Code-Änderung außer dem Planer; liest für Sperren zusätzlich die Nominierungen (Hinweis „gesperrter Spieler ist nominiert“). Wird **Version 19** mit 9 Dateien (neu `restore-discipline-plan.js`).
- SQL: `supabase/migrations/20261208220000_ap_br02_restore_apply_v1_discipline.sql` (Blob `81a7e2f0…`), Rollback `supabase/rollback/20261208220000_ap_br02_restore_apply_v1_discipline_rollback.sql` (Blob `3c0eec62…`, = Funktionskörper Schritt 4 + `DROP FUNCTION` der Hilfsfunktion). Neue private Hilfsfunktion `ap_br02_private.apply_restore_discipline_rows_v1` (SECURITY INVOKER, für alle Rollen entzogen, nur aus der Apply-Funktion aufgerufen). Die Apply-Funktion ruft sie **nach** den Nominierungen auf. Einziges UPDATE: `player_id` nur wo heute leer. Einfügen nur nach Bestätigung, mit Prüfung von Mannschaft, Eltern, Zeitstempeln und Benutzer-Verweisen. Jede Abweichung seit der Vorschau bricht alles ab (`RESTORE_APPLY_TARGET_CHANGED`). Kein DELETE, keine Tabellen-, RLS- oder Storage-Änderung. Alte Pläne bleiben gültig.
- Erwarteter md5 des Funktionskörpers der Apply-Funktion: vorher `f7d607a9b7ec5f3168460ba6d13d7779` (lokal nachgerechnet = DEV-Stand), nachher `ea08167096697dd3f2215e32da739333` (Länge 38949). Hilfsfunktion: `04ba8bca158f79329de4ebf98c818bda` (Länge 14864). Nach dem Rollback lokal wieder `f7d607a9…`.
- App: neue Bereiche „Sterne und Karten“, „Sperren“, „Ausnahmen von Sperren“, „Vorzeitige Sperr-Aufhebungen“, „Nominierungs-Vormerkungen“ und „Änderungsprotokolle (Sterne, Karten, Sperren)“. Neu-Verknüpfen erscheint unter „Wird aktualisiert“ als „Spieler: – (nicht zugeordnet) → Name“. Kasten „Bitte beachten“ für die Hinweise. Text im Kasten „nicht ergänzt“ allgemeiner: „Das passt nicht zum heutigen Stand.“
- Tests: alle 19 CI-Schritte lokal grün (neu `restore-discipline_test.ts` mit 13 Tests, 4 statische SQL-Tests). Lokaler Postgres: `run-discipline.ts` 16/16 PASS; `run.ts` 10/10 und `run-matchday.ts` 14/14 auch gegen die neue Funktion (`APBR02_MIG=20261208220000_…`). Browser-Tests `tests/backup/`: alle PASS. Dabei korrigiert: `ap-br02-write-plan-regression.html` erwartete seit Schritt 4 (Commit `13ff65d`) noch einen Konflikt bei abweichender Nominierung; jetzt „bleibt“ gemäß Nutzerentscheidung.
- **Ausgeführt nach „Freigabe erteilt“ (08.12.2026):** Migration in DEV (Ledger `20261208200831`, md5 vorher/nachher wie erwartet, Grants nur `postgres`, DB-MIG-2026-APBR02-V2S5), danach Vorschau Version 19 (9/9 Dateien bytegleich, ezbr `5e6d92e4…`, SUPA-2026-010). OPTIONS 200, POST ohne Anmeldung 401. App-Test durch den Nutzer steht aus.

### App-Tests Restore V2 (laut Rückmeldung des Nutzers, 08./09.12.2026)
- Bestanden: 2.1 (Training gelöscht → mit Anwesenheit und Zu-/Absagen zurück), 2.2 (abweichende Anwesenheit bleibt; nach Anzeige-Korrektur `9c78aaa`), 2.3 (zweites Wiederherstellen ohne Duplikate), 3.1 (Kadergröße bleibt), 4.1 (Spieltag mit Nominierungen und Einsätzen zurück).
- Befund 2.2 (behoben, nur App): abweichende heutige Einträge wurden als „bereits aktuell“ gezählt; jetzt Kasten und Abschnitt „bleibt wie heute“.
- Befund Backup (behoben, nur App, `2812c2c`): „Ausgewählte Mannschaften“ als Superadmin im Mannschaftskontext wurde vom Server als ungültiger Umfang abgelehnt.
- Befund 4.2 (09.12.2026, in DEV umgesetzt: Vorschau Version 20, SUPA-2026-011; App-Test 4.2 laut Rückmeldung des Nutzers ok): Spieler im Backup aktiv, heute inaktiv → Vorschau meldete „Spieler gesperrt“ (`PROTECTED_FIELD`) und einen Tabellen-Konflikt (`NO_VALID_NEWER_MUTABLE_FIELDS`); Wiederherstellung nicht möglich. Korrektur: `players.active` wird nie geschrieben, der heutige Wert gewinnt (`restore-operation-contract.js`); Unterschiede nur in nie geschriebenen Feldern sind kein Konflikt mehr (`restore-planner.js`). Anzeige zeigt „Aktiv: heute nein, im Backup ja – bleibt wie heute“. Keine SQL-Änderung nötig (Apply prüft `keep` gegen den heutigen Stand). Tests: CI 19/19, neuer Deno-Test, lokaler Postgres `run-matchday.ts` 14/14 mit „im Backup aktiv, heute inaktiv“, `run.ts` 10/10, `run-discipline.ts` 16/16. Nach „Freigabe erteilt“ deployt: Version 20, 9/9 Dateien bytegleich, ezbr `6d78bdb8…`, OPTIONS 200, POST ohne Anmeldung 401.
- 4.2 Nachtest (09.12.2026): erst keine Schaltfläche „Weiter zur Bestätigung“, Ursache laut Nutzer: Vorschau älter als 15 Minuten (Status `expired`), dafür gab es keinen Hinweis. Mit frischer Vorschau: **4.2 ok**. App-Korrektur (nur `index.html`): bei `expired` Hinweis „Vorschau abgelaufen“, und bei jedem anderen nicht freigegebenen Zustand ein allgemeiner Hinweis, damit die Schaltfläche nie mehr ohne Grund fehlt.
- 4.3 (09.12.2026, laut Rückmeldung des Nutzers **ok**): Eins und Zwei für den Spieltag 13.12. nominiert → Backup → offene Sperre für Eins auf diesen Spieltag → Spieltag gelöscht → Vorschau: Zwei „wird ergänzt“, Eins „wird nicht ergänzt – Spieler ist für diesen Spieltag gesperrt“ (`MATCHDAY_PLAYER_SUSPENDED`). Nach dem Restore: Spieltag zurück, Zwei im Kader, Eins gesperrt und nicht nominiert. Die Sperre behält beim Löschen des Spieltags ihren Bezug. Ein erster Versuch lief auf einem anderen Spieltag (Sperre galt für den 13.12., gelöscht war der 09.12.) und war darum kein Befund.
- 4.4 (09.12.2026, laut Rückmeldung des Nutzers **ok**): Zwei am 13.12. nominiert → Backup → Zwei aus dem Kader genommen → „Sperrausgleich vormerken“ für Zwei am 13.12. (offen) → Vorschau: Zwei „wird ergänzt“ mit Hinweis „Offene vorzeitige Sperr-Aufhebung für diesen Spieltag wird storniert“ (`early_reset_cancelled`) → bestätigt: Zwei wieder im Kader, Vormerkung storniert. Die Variante „Nominierungs-Vormerkung wird erledigt“ (`reminder_fulfilled`) wurde in der App nicht getestet; sie ist durch Deno-Tests und lokale Postgres-Tests abgedeckt.
- 4.5 (09.12.2026, laut Rückmeldung des Nutzers per Screenshot **ok**): Backup → bei Zwei am 13.12. „gespielt“ gesetzt → Vorschau: kein Konflikt, „Weicht ab – bleibt wie heute (1)“ mit Gespielt: heute ja, im Backup –. Damit ist Schritt 4 in der App komplett getestet (4.1–4.5).
- 5.1 und 5.2 (09.12.2026): in der App **nicht nachstellbar**. Spieler können laut Nutzer nur deaktiviert, nicht gelöscht werden, auch nicht als Superadmin. Für „Spielarten für Sperren“ (`team_suspension_game_types`) gibt es in `index.html` keine Bedienung, nur das Lesen fürs Backup. Beide Fälle sind lokal abgedeckt (`run-discipline.ts` 16/16, Deno-Tests). Ein DEV-Test über Datenänderung findet nur mit Freigabe statt und wird nicht empfohlen.
- 5.3 (09.12.2026, laut Rückmeldung des Nutzers **ok**): Backup ohne Änderung sofort in der Vorschau, nichts zu ergänzen oder zu aktualisieren.
- 5.4 (09.12.2026, laut Rückmeldung des Nutzers mit Screenshot **ok**): Vorschau und Bestätigung offen, im zweiten Tab Zwei wieder in den Kader gesetzt, dann ausgeführt → „Nicht wiederhergestellt – Es wurde nichts geändert“ mit „Die Daten haben sich inzwischen geändert“ und „Neue Vorschau erstellen“.
- Offener Befund (nicht Restore): Vereinswappen fehlen in der Plattformübersicht für Superadmins ohne geöffneten Verein (Speicherregel `can_view_club_asset` verlangt Vereinsmitgliedschaft oder Vereinskontext; aus Migrationsdateien abgeleitet, DEV nicht gelesen).


## Vorgemerkt (nicht vergessen): Wiederherstellung aus großen Backups

- **Wunsch des Nutzers (09.12.2026):** Als Superadmin regelmäßig Plattform-Backups erstellen und daraus bei Bedarf einzelne Mannschaften, ganze Vereine oder die ganze Plattform wiederherstellen. Heute wird nur aus einem Backup derselben Mannschaft wiederhergestellt (Vereinsbackups mit mehreren Mannschaften: `TEAM_SET_MISMATCH`).
- **Entscheidung des Nutzers (09.12.2026):** zuerst Restore V2 für die eine PROD-Mannschaft absichern; die Erweiterung auf große Backups folgt danach und ist ausdrücklich vorgemerkt.
- **Vorschlag (noch nicht gebaut):** Stufe 1 eine Mannschaft aus einem Vereins- oder Plattform-Backup auswählen und wie bisher wiederherstellen; Stufe 2 mehrere Mannschaften bzw. ein ganzer Verein nacheinander; Stufe 3 Plattform. Supabase-Änderungen nur mit Freigabe.

## Etappe A: neues Backup in PROD (09.12.2026, abgeschlossen)

- Plan und Verlauf: `docs/prod-release/AP_BR02_ETAPPE_A_BACKUP_PROD_PLAN_2026-12-09.md`, read-only Abgleich `docs/prod-release/AP_BR02_ETAPPE_A1_PROD_READONLY_2026-12-09.md`.
- PROD: `create-backup-package` Version 1 (SUPA-2026-014), App-Stand `7380704` (Deploy PROD Run 48403618824). Wiederherstellung in PROD per `RESTORE_ENABLED` ausgeblendet; alter Import „JSON wiederherstellen“ entfernt.
- Laut Rückmeldung des Nutzers: App in PROD ok, neues Backup erstellt und geprüft.
- Nächstes: Etappe B (Wiederherstellung in PROD), danach Erweiterung auf große Backups (siehe „Vorgemerkt“).

## Etappe B: Wiederherstellung in PROD (10.12.2026, abgeschlossen)

- Plan und Verlauf: `docs/prod-release/AP_BR02_ETAPPE_B_RESTORE_PROD_PLAN_2026-12-09.md` (Abschnitt „Fortschritt“), read-only Abgleiche `AP_BR02_ETAPPE_B1_DEV_READONLY_2026-12-10.md` und `AP_BR02_ETAPPE_B2_PROD_READONLY_2026-12-10.md`.
- PROD-Datenbank: 8 Restore-Migrationen plus Wappenregel (`img_sec_03_superadmin_view_club_assets_prod`) eingespielt; Fingerabdruck PROD = DEV (`ef844f0bab1afa81df8213591a136165`, 12 Objekte). DB-MIG-2026-APBR02-B4, SUPA-2026-016.
- PROD Edge Functions: `ap-br02-restore-preview` V1 (= DEV V21) und `ap-br02-restore-apply` V1 (= DEV V2), Dateien bytegleich zurückgelesen. SUPA-2026-017.
- App: `RESTORE_ENABLED=true` (Commit `2a6758b`, Deploy PROD Run 48530712487).
- Laut Rückmeldung des Nutzers: frisches PROD-Backup vor dem Einspielen erstellt (B3); Vorschau in PROD ok, „Sieht gut aus“ (B7, nicht ausgeführt).
- Der frühere offene Befund „Vereinswappen fehlen in der Plattformübersicht für Superadmins“ ist mit der Wappenregel jetzt auch in PROD behoben (DB-Teil). Sichtprüfung in PROD derzeit nicht möglich: laut Rückmeldung des Nutzers (10.12.2026) gibt es in PROD nur einen Verein, daher erscheint die Plattformübersicht dort nicht. In DEV geprüft; in PROD prüfen, sobald ein zweiter Verein angelegt ist.
- Rückbau bei Bedarf: Dateien unter `supabase/rollback/` (je Migration, Wappenregel mit eigener `_prod`-Datei); nur mit Freigabe.
- Nächstes möglich: „Vorgemerkt“ – Wiederherstellung aus großen Backups (Stufen 1–3). Noch nicht begonnen.
