# AP-BR02 RS06 – Datenbankgrundlage Restore Apply

- Datum: 06.12.2026
- Branch: `develop`
- Supabase-Umgebung: DEV (`pzazqvvoruqnqhcorbwx`)
- Prüftyp: ausschließlich lesende Schema-, Constraint-, Index-, Funktions- und Migrationshistorienprüfung
- PROD: nicht geprüft/verändert
- SQL-Schreiboperationen: keine
- Restore/Apply: nicht ausgeführt

## 1. Vorhandene Receipt-Struktur

Schema: `ap_br02_private`

### `restore_receipts`
Vorhandene Felder:
- `preview_id` UUID, PK, `gen_random_uuid()`
- `actor_user_id`, `scope_type`, `team_id`, `selected_club_id`
- `package_fingerprint`, `preview_fingerprint`, `target_fingerprint`
- `confirmed_skip_conflict_ids` JSONB
- `contract_version`, `package_version`, `snapshot_version`
- `status`, `created_at`, `expires_at`, `consumed_at`

Relevante Constraints:
- Snapshot-Version ist exakt 17; Package-Version exakt 1.
- Fingerprints müssen 64-stellige Hex-SHA-256-Werte sein.
- Ablaufzeit liegt nach Erstellung und maximal 15 Minuten danach.
- Status ist auf `issued`, `consumed`, `expired`, `revoked` begrenzt.
- `consumed_at` ist genau dann gesetzt, wenn Status `consumed` ist.
- Club-, Team- und Actor-FKs verwenden `ON DELETE RESTRICT`.

### `restore_attempts`
Vorhandene Felder:
- `attempt_id`, `preview_id`, `actor_user_id`, `team_id`
- Package-, Preview- und Target-Fingerprint
- `contract_version`, `status`, `result`
- `write_count`, `insert_count`, `update_count`, `keep_count`, `skip_count`, `blocked_count`
- `committed_at`

Relevante Constraints:
- Status ist derzeit ausschließlich `succeeded`.
- `write_count = insert_count + update_count`.
- Alle Zähler sind nicht-negativ.
- `result` muss ein JSON-Objekt sein.
- `preview_id` ist UNIQUE: maximal ein erfolgreicher Attempt pro Receipt.
- Zusammengesetzter FK bindet Attempt exakt an Receipt, Actor, Team, alle drei Fingerprints und Contract-Version.
- Team-/Actor-FKs verwenden `ON DELETE RESTRICT`.

### Indizes
- Receipt: Actor/Team/Erstellungszeit; Ablaufzeit für issued Receipts; eindeutige Attempt-Bindung.
- Attempt: eindeutiger Erfolg pro Preview; Actor/Team/Commitzeit.

## 2. Bestehende Receipt-RPC

- Private Implementierung: `ap_br02_private.issue_restore_preview_receipt_v1`.
- Öffentlicher PostgREST-Wrapper: `public.ap_br02_issue_restore_preview_receipt_v1`.
- Beide wurden live aus `pg_get_functiondef` gelesen.
- Private Implementierung verwendet `auth.uid()`, prüft Team-/Vereinskontext und stellt ein 15-Minuten-Receipt aus bzw. verwendet ein identisches, noch gültiges Receipt erneut.
- Aktueller Receipt-Ausstellungsweg unterstützt keine Konfliktbestätigungen; nur leeres Array wird akzeptiert.
- Die Receipt-Ausstellung führt keinen Restore aus.

## 3. Sicherheitsfolgen für den Apply-Entwurf

1. **Nur vertrauenswürdiger Server darf Apply aufrufen.** Der spätere Apply-RPC-EXECUTE-Grant darf nicht an `authenticated`, `anon` oder `PUBLIC` gehen. Vorgesehen ist ausschließlich `service_role`; der Edge-Handler muss vorher JWT, Actor, Team-/Clubkontext und Berechtigung prüfen.
2. **Receipt atomar sperren und konsumieren.** Die RPC muss Receipt per `SELECT ... FOR UPDATE` sperren, Actor/Team/Version/Fingerprints/Status/TTL prüfen und erst innerhalb derselben erfolgreichen Transaktion auf `consumed` setzen.
3. **Idempotenz.** Bereits erfolgreich verwendete Receipt-IDs müssen über `restore_attempts.preview_id UNIQUE` als bereits erledigt erkannt werden. Kein zweiter Write-Durchlauf.
4. **Plan nicht vom Browser übernehmen.** Edge-Handler muss Manifest/Snapshot erneut validieren, Zielbestand frisch und vollständig lesen und den Plan serverseitig neu berechnen. Nur dieser vertrauenswürdige Plan darf der Apply-RPC übergeben werden.
5. **Stale-target-Schutz.** Vor jedem UPDATE muss die RPC den exakten erwarteten alten Zustand bzw. eine serverseitig berechnete Row-Version vergleichen und die betroffene Zeile sperren. Bei Abweichung gesamte Transaktion abbrechen.
6. **Allowlist und Feldprojektion in beiden Schichten.** Nur die sechs V1-Core-Tabellen; keine dynamischen unkontrollierten Tabellennamen/Felder, kein DELETE, keine Storage-Writes.
7. **Reihenfolge und Constraints.** Eltern vor Kindern: mindestens Positions/Players/Seasons/Training Series vor Trainings/Matchdays, mit expliziter Prüfung der FK-Ziele. Trigger und Constraints bleiben aktiv; Triggerwirkungen müssen vor einer Freigabe je Tabelle berücksichtigt werden.
8. **Atomare Ergebnisprotokollierung.** Erfolgsdatensatz in `restore_attempts` und Receipt-Konsum müssen Teil derselben Transaktion wie alle Inserts/Updates sein. Jeder Fehler rollt Daten, Receipt-Status und Attempt vollständig zurück.

## 4. Migrationshistorie / Quellenlücke (ursprünglicher Befund, durch Abschnitt 7 korrigiert)

Die DEV-Migrationshistorie enthält:
- `20261204145315_ap_br02_restore_receipt_attempt_foundation_dev`
- `20261205045216_ap_br02_restore_receipt_issue_rpc_v1`
- `20261205172416_ap_br02_restore_receipt_snapshot_v17_dev`

Die beiden späteren SQL-Dateien sind in `develop` unter den erwarteten Zeitstempel-Dateinamen vorhanden und wurden geprüft. Die Datei zur Foundation-Migration `20261204145315_ap_br02_restore_receipt_attempt_foundation_dev.sql` konnte unter diesem und mehreren naheliegenden Dateinamen in `develop` nicht abgerufen werden, obwohl die Migration in Supabase DEV registriert ist.

**Konsequenz:** Vor einer neuen DDL-Migration muss diese Quellenlücke geschlossen werden: Foundation-DDL aus dem Repository/Commit-Verlauf wiederfinden oder den aktuellen DEV-DDL-Stand vollständig rekonstruieren und mit dem Live-Schema vergleichen. Keine Annahmen über unbekannte Defaults, Policies oder Constraints. Diese Lücke darf nicht durch eine weitere Migration überdeckt werden.

## 5. SQL-Änderungsprotokoll

- In dieser Prüfung wurden ausschließlich SELECTs auf `information_schema`, `pg_catalog`, `pg_constraint`, `pg_indexes`, `pg_policies`, `information_schema.routine_privileges` und `supabase_migrations.schema_migrations` ausgeführt.
- Keine Migration wurde angelegt, angewendet, geändert oder zurückgerollt.
- Keine DDL-, DML-, RPC-Write- oder Storage-Operation ausgeführt.
- Die nächste SQL-Änderung wird als versionierte Datei unter `supabase/migrations/` erstellt, mit passender Rollback-Datei und statischem Migration-Contract-Test dokumentiert und erst nach gesonderter ausdrücklicher DEV-Freigabe ausgeführt.

## 6. Nächster Schritt

Foundation-Migrationsquelle wiederherstellen bzw. vollständig rekonstruieren; danach den Apply-RPC-Entwurf gegen das tatsächliche Receipt-/Attempt-Schema, Rechte und die sechs Tabellenconstraints validieren. Erst anschließend die komplette SQL-Migration samt Rollback und Änderungsprotokoll zur Freigabe vorlegen.


## 7. Abgleich abgeschlossen – Foundation-Quelle wiedergefunden (06.12.2026)

**Korrektur zum Abschnitt 4: Die zuvor angenommene Quellenlücke besteht nicht.** Die Datei war vorhanden, wurde zunächst nur unter dem falschen Dateinamen gesucht.

### Maßgebliche Foundation-Quelle
- SQL: `supabase/migrations/20261204063000_ap_br02_restore_receipt_attempt_foundation_dev.sql`
- Git-Blob-SHA: `649170c3ef600b802977315949dd71bf77bfcc20`
- Guarded Rollback: `supabase/rollback/20261204063000_ap_br02_restore_receipt_attempt_foundation_dev_rollback.sql`
- Rollback-Blob-SHA: `9dc17258ce47ab118d723ad2040a20bcc5e3bbc8`
- Begleitdokumentation: `docs/AP_BR02_RECEIPT_ATTEMPT_FOUNDATION_DEV_2026-12-04.md`
- Detailliertes Foundation-Paket bestätigt die tatsächliche DEV-Ausführung und den Postflight.

### Dateiname vs. Supabase-Ledger
| Stufe | Datei-/Ledger-Version | Status |
|---|---|---|
| Foundation | Dateiname `20261204063000`; Ledger `20261204145315` | In DEV registriert |
| Receipt Issue RPC | Dateiname `20261204160000`; Ledger `20261205045216` | In DEV registriert |
| Snapshot v17 | Dateiname `20261205182000`; Ledger `20261205172416` | In DEV registriert |

Die Ledger-Abfrage bestätigt den Foundation-Eintrag `20261204145315 / ap_br02_restore_receipt_attempt_foundation_dev`. Der Dateiname ist daher **nicht** als Ledger-Version zu behandeln. Die vorhandene Release-Dokumentation erklärt die abweichenden Versionswerte. Es wird keine Migration umbenannt oder erneut ausgeführt.

### Schema-Abgleich Foundation gegen Live-DEV
- `restore_receipts`: alle 16 Spalten, Datentypen, Nullability und Defaults stimmen mit der Foundation-DDL überein.
- `restore_attempts`: alle 17 Spalten, Datentypen, Nullability und Defaults stimmen mit der Foundation-DDL überein.
- Primärschlüssel, FK-Bindungen, zusammengesetzter Receipt-/Attempt-FK, CHECK-Constraints und Unique-Constraints entsprechen der Foundation-DDL.
- Die drei Foundation-Indizes auf Receipts sowie zwei Indizes auf Attempts sind vorhanden.
- RLS und FORCE RLS sind auf beiden Tabellen aktiv; keine Policies vorhanden.
- Tabellen-Owner ist `postgres`. Die frühere Postflight-Dokumentation hält zusätzlich fest, dass API-Rollen weder Schema-USAGE noch Tabellenrechte besitzen.
- Live-Snapshot-v17-Constraint `snapshot_version = 17` entspricht der nachfolgenden v17-Migration, nicht dem initialen Foundation-Stand 16. Der Übergang ist beabsichtigt und durch die Folge-DDL belegt.

### SQL-Quellen- und Ledger-Status
- Die Foundation-DDL ist als maßgebliche SQL-Quelle vorhanden; keine Rekonstruktion erforderlich.
- Die SQL-Datei enthält im Kopf einen historischen Statuskommentar „NICHT auf DEV ... ausgeführt“, der inzwischen durch die spätere Ausführungsdokumentation überholt ist. Die Datei selbst wird nicht nachträglich verändert, um die ursprüngliche ausgeführte Quelle nicht zu verfälschen. Der aktuelle Ausführungsstatus ist durch Ledger und Postflight belegt.
- Die Receipt-Issue-RPC und Snapshot-v17-Migration sind ebenfalls als Dateien vorhanden und entsprechen den registrierten Folgeversionen.
- Keine SQL-Datei wurde im Rahmen dieses Abgleichs geändert.
- Alle Live-Abfragen waren SELECT/Metadatenabfragen. Keine DDL-/DML-/RPC-Write-Operation, kein Restore/Apply, kein PROD.

**Ergebnis: Foundation-Abgleich PASS.** Die Datenbankgrundlage ist vollständig nachvollziehbar und kann als Basis für den RS06-Apply-Entwurf verwendet werden.


## 8. Core-Tabellen: Trigger- und FK-Prüfung für Apply V1 (06.12.2026)

### Aktive Trigger im DEV
- `players_updated_at`: BEFORE UPDATE, setzt `updated_at`.
- `prevent_player_team_change`: BEFORE UPDATE OF `team_id`; Apply darf `team_id` nicht ändern.
- `protect_player_active_status`: BEFORE UPDATE OF `active`; Apply-Update-Allowlist schließt `active` aus.
- `matchdays_updated_at`: BEFORE UPDATE, setzt `updated_at`.
- `matchdays_reconcile_early_resets`: AFTER UPDATE OF `status`, führt E05-Abgleich aus. `status` ist in der Apply-Update-Allowlist für Matchdays ausgeschlossen; der Restore kann diesen Trigger nicht durch einen normalen Matchday-Update auslösen.
- `seasons_updated_at`, `trainings_updated_at`: BEFORE UPDATE, setzen `updated_at`.
- `trg_cleanup_matchday_recommendations_before_player_delete`: BEFORE DELETE auf players; Restore V1 führt keine DELETE-Operationen aus, der Trigger ist daher nicht Teil des Apply-Pfads.
- Für `positions` und `training_series` wurden keine nicht-internen Trigger zurückgegeben.

### FK-Abhängigkeiten
- Alle sechs Tabellen hängen über `team_id` an `teams`.
- `trainings.season_id -> seasons.id` (ON DELETE SET NULL).
- `trainings.series_id -> training_series.id` (ON DELETE SET NULL).
- `matchdays.season_id -> seasons.id` (ON DELETE SET NULL).
- Die Team-FKs verwenden ON DELETE CASCADE; Apply führt keinerlei DELETE auf Eltern- oder Kindtabellen aus.
- V1-Insertreihenfolge: `positions`, `players`, `seasons`, `training_series`, danach `trainings` und `matchdays`. Innerhalb des V1-Scope gibt es keine FK-Beziehung zwischen den ersten vier Tabellen; die beiden Eventtabellen referenzieren nur Seasons bzw. Training Series.

### Weitere live bestätigte Checks
- `players.birth_year`: NULL oder zwischen 1900 und aktuellem Kalenderjahr.
- `players.preferred_foot`: NULL oder links/rechts/beidfüßig.
- `players.level`: NULL oder Einsteiger/Fortgeschritten/Stark/Profi.
- `training_series.end_date >= start_date`, Dauer > 0, weekdays nicht leer und ausschließlich 1..7.
- `trainings.duration_minutes`: NULL oder > 0; `overrides` muss JSON-Objekt sein; Status planned/done/cancelled.
- `matchdays.duration_minutes`: NULL oder > 0; Status NULL oder planned/done/cancelled.
- `positions(team_id,name)` und `seasons(team_id,name)` sind zusätzlich UNIQUE.

### Konsequenzen für Apply
- Team-, Spieler-Aktivstatus- und Actor-/Systemfelder sind keine Update-Felder.
- Matchday-Status bleibt beim Update unverändert, damit E05-Status-Trigger nicht ausgelöst wird.
- Jede INSERT-Operation wird mit intakten Constraints ausgeführt; ein Unique-/FK-/CHECK-Verstoß muss die gesamte Apply-Transaktion abbrechen.
- UPDATEs benötigen einen exakten erwarteten Zielzustand für alle erlaubten veränderbaren Felder sowie `id`, `team_id` und `updated_at`; Abweichung führt zum Abbruch.
- Keine Trigger werden deaktiviert oder umgangen. Keine DELETEs und keine Storage-Writes.

### SQL-Änderungsprotokoll
Ausschließlich SELECT-Abfragen auf `pg_trigger`, `pg_constraint`, `pg_class`, `pg_proc` und `pg_namespace`. Keine SQL-Datei geändert, keine Migration ausgeführt, keine Daten verändert.


## 9. Apply-Plan: stale-target-Bindung (06.12.2026)

### Umsetzung auf develop
- `restore-row-plan.js` ergänzt jede `update_newer`-Zeile um `expectedCurrent`.
- Die erwartete Zielprojektion umfasst exakt `id`, `team_id`, `updated_at` und sämtliche erlaubten mutierbaren Felder der jeweiligen Tabelle.
- Die Projektion stammt aus dem frisch gelesenen, serverseitig scope-geprüften Zielbestand; sie wird nicht aus dem Backup abgeleitet.
- `restore-apply-contract.ts` verlangt diese Projektion bei jeder Update-Operation und prüft Identität, Zielteam und gültigen Änderungszeitpunkt.
- Ein fehlender oder teamfremder erwarteter Zielzustand wird fail-closed abgelehnt.
- Die SQL-RPC muss dieselben Felder innerhalb der Transaktion unter Row-Lock erneut vergleichen. Ein abweichender Wert führt zum vollständigen Rollback; die Edge Function allein kann diese Race Condition nicht schließen.

### CI / DEV
- CI Run #175 deckte einen zu allgemeinen Testfehlercode auf; der Validator unterscheidet nun Allowlist-Fehler von ungültigem erwarteten Zielzustand.
- AP-BR02 Preview Handler Check Run #176: SUCCESS.
- DEV-Webdeploy Run #2212: SUCCESS.
- Ergänzender Test für fehlenden/fremden erwarteten Zielzustand hinzugefügt.
- AP-BR02 Preview Handler Check Run #177 auf Commit `254ae3c62a1f70029746edc74b983d38848ab8d1`: SUCCESS.
- DEV-Webdeploy Run #2213 auf demselben Commit: SUCCESS.
- Apply-Contract-Tests: 8 Fälle erfolgreich; der bestehende Row-Plan-Test bestätigt zusätzlich, dass Update-Vorschläge den erwarteten Zielzustand mitführen.

### Statusgrenze
Dies ist weiterhin nur eine serverseitig abgeleitete Plan-/Vertragsabsicherung. Es gibt noch keine ausführbare Apply-RPC, keine Receipt-Verbrauchslogik im Apply, keine Apply-Edge-Function und keinen realen Restore. Kein SQL wurde geändert oder ausgeführt; kein PROD.


## 10. RS06 – Atomarer Apply V1: Implementierungsstand auf develop (06.12.2026)

### Angelegte Artefakte
- Migration: `supabase/migrations/20261206190000_ap_br02_restore_apply_v1.sql`
- Guarded Rollback: `supabase/rollback/20261206190000_ap_br02_restore_apply_v1_rollback.sql`
- Apply Edge Function: `supabase/functions/ap-br02-restore-apply/index.ts`
- Statischer SQL-Vertragstest: `supabase/functions/ap-br02-restore-apply/restore-apply-sql-contract_test.ts`
- Preview-Receipt-Ausgabe nutzt V2-RPC und bindet den vollständigen serverseitig erzeugten Row-Plan sowie Package-/Preview-/Target-Fingerprints.
- CI-Workflow erweitert um Apply-Typecheck und SQL-Vertragstest.

### Sicherheitsmechanismen im Quellstand
- Receipt-V2-Plan-Ausstellung ausschließlich über Service-Role-RPC; Actor-ID wird vom authentifizierten Preview-Handler abgeleitet und in der DB gegen aktuelle Team-/Vereins-/Superadmin-Kontexte geprüft.
- Apply-RPC und Attempt-Lookup ausschließlich für service_role; keine direkte Ausführbarkeit für PUBLIC, anon oder authenticated.
- Apply-Edge-Function authentifiziert Nutzer, prüft aktuelle Team-/Vereinsberechtigung, revalidiert das vollständige Paket über die Read-only Preview und vergleicht Preview-ID plus alle drei Fingerprints.
- Datenbank sperrt Receipt, UPDATE-Zielzeilen und KEEP-Zielzeilen; jede Zeile muss mit dem vollständigen erwarteten Zustand übereinstimmen.
- INSERT-/UPDATE-Zeilen erfordern exakte Bestätigungsschlüssel und Tabellen-/Feld-Allowlist.
- Sechs Tabellen in Eltern-vor-Kind-Reihenfolge; keine DELETEs, kein Storage und keine Writes in abhängige/audit Tabellen.
- Receipt-Verbrauch, fachliche Writes und erfolgreicher Attempt werden in derselben RPC-Transaktion geschrieben; Fehler sollen die Transaktion vollständig zurückrollen.
- Erfolgreiche Wiederholung wird über gespeicherten Attempt beantwortet, ohne die fachlichen Writes erneut auszuführen.

### Noch offene Verifikation / bekannte Grenze
- Die SQL-Migration wurde **nicht** auf DEV ausgeführt. Es gibt noch keinen realen PostgreSQL-/PLpgSQL-Parser- oder RPC-Laufzeittest.
- Der erste CI-Lauf #182 fand einen TypeScript-Typfehler bei `receipt.preview_id`; die Typdeklaration wurde korrigiert.
- CI-Lauf #183 ist der Lauf auf dem korrigierten Stand; abschließendes Ergebnis muss separat geprüft werden.
- Ein erfolgreicher Deno-Typecheck und statischer SQL-Texttest sind keine Bestätigung, dass PL/pgSQL in DEV fehlerfrei kompiliert oder die RPC-Laufzeitrechte wie vorgesehen greifen.
- Vor einer DEV-Ausführung muss zusätzlich die Receipt-V2-Ausstellungsgrenze samt Service-Role-JWT-Claims, RPC-Schema, SQL-Syntax und tatsächlichem Retry-/Rollback-Verhalten in einer kontrollierten DEV-Testumgebung verifiziert werden.
- Apply Edge Function ist nur Quellcode auf develop; noch nicht deployt. Der Preview-Edge-Handler ist ebenfalls noch nicht mit dem V2-RPC deployed.
- Keine SQL-Ausführung, keine DDL-/DML-Änderung, kein Apply/Restore, kein Storage-Write, kein PROD.

**RS06 Status:** Quellimplementierung vorbereitet, technische CI-Verifikation offen, Datenbankmigration nicht ausgeführt. Nicht als einsatzbereit oder abgenommen kennzeichnen.


### CI-Abschluss (06.12.2026, 23:xx CET)
- AP-BR02 Preview Handler Check #184 auf Commit `663fb61d2e6e7c8cd119420b93406eab31cc4f15`: SUCCESS.
- Erfolgreich: Preview Typecheck, Planner-/Execution-/Season-/Auth-/Audit-/Receipt-Tests, Apply-Contract-Test, Receipt-SQL-Static-Tests, Snapshot-v17-Static-Tests, Apply-Edge-Typecheck und Apply-SQL-Static-Contract-Test.
- DEV-Deploy Workflow #2233: SUCCESS. Dieser Workflow betrifft die DEV-Webseite; die Supabase Edge Functions wurden dadurch **nicht** deployed.
- SQL-Migration wurde weiterhin nicht ausgeführt. Es fand kein DB-Write, kein Apply/Restore und kein PROD-Vorgang statt.



## 11. RS06 – gezielte SQL-Härtung und erneute CI-Abnahme (07.12.2026)

Nach erneuter Prüfung der vollständigen Apply-Migration wurden drei deterministische/sicherheitsrelevante Details korrigiert:

1. **Deterministische INSERT-Projektion:** Spaltennamen und Werteausdrücke werden nun jeweils mit identischer alphabetischer Sortierung aggregiert. Dadurch ist die Zuordnung unabhängig von der nicht garantierten Reihenfolge von `jsonb_object_keys`.
2. **Receipt-Kontext nach Sperre:** Ablaufzeit wird nach dem Erhalt des Receipt-Row-Locks erneut mit `clock_timestamp()` bestimmt. Zusätzlich wird die gespeicherte Vereinsbindung mit dem aktuellen Verein der Zielmannschaft verglichen.
3. **UPDATE-Planvalidierung:** `updateFields` muss ausdrücklich ein nichtleeres JSON-Array sein, bevor Array-Funktionen und Feldabgleiche ausgeführt werden.

### Geänderte Dateien / Commits
- `supabase/migrations/20261206190000_ap_br02_restore_apply_v1.sql`
  - Commit: `91d3fb5ee522eda614c8f107b259f0d82f874235`
  - Blob: `6fc1adddf312a184e187a75a651ca7da7a146234`
- `supabase/functions/ap-br02-restore-apply/restore-apply-sql-contract_test.ts`
  - Commit: `3883c2dbacc0758388b4283d21cdf0203b18ce96`
  - Blob: `ef48193f1ebf35747eca2647b6012cf173d3b3e0`

### CI / DEV-Website
- AP-BR02 Preview Handler Check Run `47764846293`: SUCCESS.
- DEV-Deploy Run `47764846091`: SUCCESS.
- Der CI-Check umfasst die Restore-Apply-Plan-Tests, Receipt-RPC-/Snapshot-Migrations-Contracts, Apply-Edge-Typecheck und den erweiterten statischen SQL-Vertragstest.
- DEV-Deploy betrifft ausschließlich die GitHub-Pages-Website. Keine Supabase-Edge-Function wurde damit deployed.

### Weiterhin bewusst nicht ausgeführt
- Keine SQL-Migration auf Supabase DEV angewendet.
- Keine Edge Function deployed.
- Keine DB-DML-/RPC-Schreiboperation, kein Restore/Apply, keine Storage-Änderung.
- Kein PROD-Zugriff und kein PROD-Deploy.

**RS06 Status nach dieser Runde:** Quellcode-Härtung und CI PASS. PostgreSQL-Compile-/RPC-Laufzeitprüfung weiterhin offen. Die Migration ist vorbereitet, aber noch nicht für einen echten Restore freigegeben.


## 13. RS06 – DEV-Migration freigegeben und finales Preflight (07.12.2026)

- Nutzerfreigabe zur Anwendung der Migration `20261206190000_ap_br02_restore_apply_v1` auf Supabase DEV liegt ausdrücklich vor.
- DEV-Projekt `pzazqvvoruqnqhcorbwx`: ACTIVE_HEALTHY, PostgreSQL 17.6.
- Ledger-Preflight: RS06-Migration noch nicht registriert; vorherige Receipt-Migrationen vorhanden.
- Tatsächlicher Schemaabgleich: Receipt-/Attempt-Spalten, Constraints und Kernspalten der sechs Write-Tabellen wurden gegen die Migration geprüft.
- Finaler SQL-Stand: Blob `25e0d574c442d1901bcead11752f099c68e6abf2`.
- Fail-closed JSON-Validierung: fehlende/falsch typisierte Plan-Arrays werden abgewiesen; JSONB-Array-/Objektfunktionen verwenden defensive CASE-Eingaben.
- Receipt TTL: Ausgabe und Apply berechnen den Zeitpunkt nach Erhalt ihrer Advisory-/Row-Locks neu.
- Dynamische INSERT-/UPDATE-Projektionen sind deterministisch sortiert.
- Service-Role-only RPC-Wrapper; keine EXECUTE-Rechte für PUBLIC, anon oder authenticated. Apply prüft Actor-/Team-/Club-Kontext erneut.
- CI-/Laufzeitgrenze: Die statischen Tests prüfen SQL-Vertragsmerkmale; echte PL/pgSQL-Kompilierung und RPC-Laufzeitprüfung erfolgen erst nach der freigegebenen DEV-Migration.
- Diese Freigabe umfasst ausschließlich die RS06-Datenbankmigration auf DEV. Sie umfasst weder Edge-Function-Deployment noch einen Restore/Apply-Aufruf.
- Keine Fachdaten-/Storage-Änderungen vorgesehen; keine Deletes; PROD bleibt unangetastet.
- Guarded Rollback liegt unter `supabase/rollback/20261206190000_ap_br02_restore_apply_v1_rollback.sql`; Ausführung nur mit separater Freigabe.
