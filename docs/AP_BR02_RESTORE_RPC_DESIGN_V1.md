# AP-BR02 – Transaktionaler Restore-RPC V1 (Design, kein SQL)

- Stand: 30.11.2026
- Branch: develop
- Status: **Entwurf zur fachlich-technischen Prüfung**
- Geltungsbereich: Restore V1, genau eine bestehende Mannschaft, Merge / Never-delete
- PROD: unverändert
- Datenbank/Storage: keine Writes in dieser Spezifikationsstufe

## 1. Ziel und klare Abgrenzung

Der Restore soll ein zuvor exportiertes KADAssist-Backup kontrolliert in genau den ausgewählten bestehenden Mannschaftskontext integrieren. Fehlende zulässige Datensätze dürfen ergänzt werden. Bestehende Datensätze dürfen nur nach der bereits definierten Newer-wins-Regel und ausschließlich für freigegebene Felder aktualisiert werden. Konflikte müssen vor der Ausführung sichtbar entschieden sein. Daten, die im Backup fehlen, werden niemals gelöscht.

Diese Spezifikation beschreibt den späteren transaktionalen Schreibpfad. Sie implementiert noch keine RPC, Edge Function, Migration oder UI und führt keine Datenänderung aus.

Nicht Teil von V1:
- Plattform-Restore
- Vereins-Restore mit mehreren Mannschaften
- Anlage/Änderung/Löschung von Mannschaften
- Auth-User, Profile, Teammitgliedschaften oder Rollen wiederherstellen
- Storage-Dateien, Spielerbilder, Vereinswappen oder sonstige Assets schreiben
- gesperrte Disziplin-, Audit-, Trainer- und Nominierungs-Tabellen importieren
- SQL-/DDL-Ausführung oder PROD-Rollout

## 2. Empfohlene Architektur

**Ein authentifizierter Edge-Function-Endpunkt + genau ein transaktionaler Postgres-RPC-Aufruf.**

1. Browser übermittelt das entschlüsselte Backup-Paket, die ausdrücklich gewählte Team-ID, die bestätigte Preview-Fingerprint und eine Attempt-ID an die Edge Function.
2. Edge Function authentifiziert den JWT mit `auth.getUser()`. Rollen und Kontext werden ausschließlich aus den Datenbankfunktionen und dem JWT/RLS-Kontext ermittelt – nie aus Manifest-Rollen oder Client-Flags.
3. Edge Function validiert Paketformat, Versionen, Kategorien, Größenlimits, Tabellen-/Spalten-Allowlist und Team-Closure. Das ist Vorprüfung, nicht die letzte Sicherheitsgrenze.
4. Edge Function ruft die RPC **mit dem Nutzer-JWT** auf (nicht mit einem Service-Role-Client). Dadurch bleibt `auth.uid()` in PostgreSQL der authentifizierte Actor. Die RPC ist zusätzlich SECURITY DEFINER, um die eng begrenzten Tabellenoperationen kontrolliert auszuführen, prüft aber vor jedem Schreibpfad selbst `auth.uid()`, Team-/Vereinskontext und Berechtigung.
5. Die RPC liest Zielbestand und prüft den Merge-Plan erneut innerhalb derselben Datenbanktransaktion. Sie vertraut weder dem Client-Plan noch einem vom Client gelieferten Feld-Allowlist-Array.
6. Die RPC führt alle zulässigen Änderungen in derselben Transaktion aus und liefert einen strukturierten Ergebnisbericht zurück. Jeder unerwartete Fehler führt zum vollständigen Rollback.

**Wichtig:** Die RPC darf nicht über einen Service-Role-Aufruf mit frei übergebener `actor_user_id` abgesichert werden. Ein solcher Parameter wäre keine vertrauenswürdige Identität. Falls die Supabase-Integration die Weitergabe des Nutzer-JWTs nicht zuverlässig gewährleistet, muss die Architektur vor SQL-Erstellung neu entschieden werden.

## 3. RPC-Schnittstelle – logischer Vertrag

Vorgeschlagener Name: `ap_br02_restore_team_v1`

Eingabe (konzeptionell, noch keine SQL-Typen):
- `p_team_id`: ausdrücklich ausgewähltes bestehendes Zielteam.
- `p_package`: validierter Snapshot-Datenkörper; enthält Manifest-Metadaten und ausgewählte Tabellendaten, aber keine clientseitigen SQL-/Operationsanweisungen.
- `p_confirmed_preview_fingerprint`: Fingerprint der vom Nutzer bestätigten Vorschau.
- `p_attempt_id`: zufällige UUID für genau einen Restore-Versuch.
- `p_expected_contract_version`: erwartete Restore-/Mapping-Vertragsversion.

Nicht als Eingabe zulässig:
- Actor-ID / Benutzer-ID als Berechtigungsquelle
- Rollen, Vereinsmitgliedschaften oder Berechtigungsflags
- freie Tabellennamen, SQL-Fragmente oder Select-Ausdrücke
- clientdefinierte INSERT-/UPDATE-Operationen
- clientdefinierte Feld-Allowlists
- clientdefinierte Ziel-Team-Zuordnungen für einzelne Zeilen

Die RPC bestimmt Actor über `auth.uid()`. Der Zielscope wird aus dem expliziten `p_team_id` und der serverseitig geprüften Mitgliedschaft/Kontextauswahl abgeleitet. Die Team-ID im Manifest muss zum Paket-Scope passen; bei Club-Paketen ist V1 nur zulässig, wenn das Manifest exakt eine Team-ID enthält und diese zum ausgewählten Team gehört. Plattform- und Mehrteam-Pakete werden abgelehnt.

## 4. Berechtigungsprüfung und EXECUTE-Rechte

- Edge Function verlangt Bearer-JWT und validiert ihn vor dem RPC-Aufruf.
- RPC prüft `auth.uid()` auf NULL und lehnt anon/service-Kontexte ohne Actor ab.
- Mannschaftsadmin: nur eigenes autorisiertes Team.
- Vereinsadmin: nur bei bestätigtem Vereinskontext und wenn das Zielteam zum eigenen Verein gehört.
- Superadmin: nur im ausdrücklich gewählten Team-/Vereinskontext; neutraler/globaler Kontext reicht nicht.
- Keine Berechtigung aus `manifest.created_by`, Exporteur-Rolle, `scope_type` allein oder einem UI-Flag ableiten.
- RPC soll SECURITY DEFINER mit festem, minimalem `search_path` erhalten. Alle Tabellen-/Funktionsnamen in der Implementierung schemaqualifizieren.
- EXECUTE nur an `authenticated` vergeben, falls die Funktion jede Berechtigung selbst prüft. `PUBLIC` und `anon` ausdrücklich entziehen. Kein direkter Service-Role-Bypass als normaler App-Pfad.
- Vor Implementierung muss der genaue bestehende Grant-/RPC-Stil in DEV geprüft werden. Keine Grant-Annahme ohne Metadatenprüfung.

## 5. Paket- und Datenvalidierung

Die RPC prüft erneut:
- Package-Format `KADAssist-Backup-Package`, Package-Version 1 und Snapshot-Version 16 (oder eine ausdrücklich freigegebene spätere Version).
- genau eine Team-ID in `manifest.scope.team_ids`, passend zu `p_team_id`.
- erlaubte Kategorien und daraus serverseitig abgeleitete Tabellenmenge.
- keine unbekannten Tabellen oder Felder; unbekannte Felder führen zu BLOCKED statt Ignorieren.
- JSON-Objekte, Datentypen, UUIDs, Pflichtfelder, Zeilenlimits und Gesamt-Payload-Limit.
- jede Zeile muss direkt oder über vollständige FK-Elternkette dem Zielteam angehören.
- alle referenzierten Eltern müssen entweder im Paket enthalten und gültig sein oder im Zielbestand desselben Teams bereits existieren.
- keine Umdeutung fremder Team-IDs in die Ziel-Team-ID.
- Auth-/Actor-IDs werden nicht remappt. Für V1 werden Tabellen mit Actor-User-FKs gesperrt, solange keine sichere Zielidentitätsauflösung und klare fachliche Semantik existiert.

Die Edge Function darf Vorvalidierung leisten; die RPC wiederholt alle sicherheitskritischen Prüfungen unabhängig. Eine Client-Prüfung zählt nie als Sicherheitsgrenze.

## 6. Tabellen- und Feldpolitik V1

### 6.1 Kontext-only
- `teams`: ausschließlich Referenz-/Scope-Datensatz. Kein INSERT, UPDATE oder DELETE.

### 6.2 Vorläufige Kernmenge für weitere Prüfung
Die folgenden Tabellen sind Kandidaten, keine automatische Freigabe. Die endgültige Freigabe erfolgt erst nach vollständiger Constraint-/Trigger-/RLS-/Spaltenmatrix:
- `positions`
- `players`
- `seasons`
- `training_series`
- `trainings`
- `matchdays`

Für INSERT gelten pro Tabelle feste Spaltenprojektionen. IDs dürfen nur übernommen werden, wenn die Same-scope-Identität und alle FK-Beziehungen validiert sind. Systemfelder wie `created_at` / `updated_at` werden nicht ungeprüft importiert; DB-Defaults und Trigger sollen sie setzen, sofern keine ausdrücklich dokumentierte historische Semantik dies erfordert.

Für UPDATE gilt ausschließlich die serverseitige Feld-Allowlist des endgültig freigegebenen Mappings. Geschützt sind mindestens IDs, Team-/Club-Zuordnung, Aktivstatus, Statusfelder, Actor-Felder, Erstellungs-/Änderungsmetadaten und fachliche Zustandsfelder. UPDATE ist nur bei nachweislich neuerem Backup-Datensatz zulässig.

### 6.3 Derzeit gesperrt
- `matchday_players` wegen Trigger-Nebenwirkungen bei Sperren und Nominierungserinnerungen.
- `training_behavior_events`, `training_suspensions`, `training_suspension_exceptions`, `matchday_early_suspension_resets`, `matchday_nomination_reminders` wegen Disziplin-/Status-/Actor-Semantik.
- `team_season_closure_audit` wegen append-only-/Audit-Semantik.
- `training_trainers`, `matchday_trainers` wegen `auth.users`-Referenzen.
- `matchday_recommendation_runs`, `matchday_recommendation_players` als abgeleitete Zustände und wegen Actor-Referenzen.
- `team_suspension_game_type_settings`, `team_suspension_game_types` bis Constraint-/Policy-/Fachlogik vollständig freigegeben ist.
- `attendance`, `training_players`, `training_responses`, `player_positions`, `matchday_attendance` bleiben zunächst gesperrt, bis ihre INSERT-/UPDATE-/Trigger-/FK-Semantik in der vollständigen Matrix einzeln freigegeben ist. Der bisherige synthetische Contract allein reicht dafür nicht.
- `files_images`: vollständig außerhalb dieser RPC; keine Storage-Writes und keine Aktualisierung von `photo_path` / `photo_data`.

## 7. Konflikt- und Vorschau-Bindung

Der bestätigte Preview-Fingerprint muss binden:
- kanonisch normalisiertes Paket (inkl. Kategorien, Scope und ausgewählter Tabellen-/Zeileninhalte),
- Ziel-Team-ID,
- Restore-Mapping-/Contract-Version,
- den bei Preview ermittelten Zielbestand bzw. dessen deterministischen Fingerprint.

Vor dem ersten Write liest die RPC den relevanten Zielbestand erneut und berechnet den Fingerprint neu. Weicht er vom bestätigten Fingerprint ab, wird der Restore als `PREVIEW_STALE` vollständig abgebrochen. Damit werden Änderungen verhindert, die zwischen Vorschau und Bestätigung entstanden sind.

Der Client sendet keine Einzelentscheidungen als Schreibbefehle. Die RPC berechnet INSERT / UPDATE_NEWER / KEEP / CONFLICT / BLOCKED erneut. Jede ungelöste Kollision, jede blockierte Zeile oder jede nicht auflösbare FK-Referenz beendet den gesamten Versuch vor dem ersten Write.

`KEEP_CURRENT_SKIP_BACKUP` darf nur ein explizit bestätigtes Überspringen eines fachlich zulässigen Konflikts bedeuten. Es darf niemals ein UPDATE auslösen. Trigger-sensitive Tabellen bleiben unabhängig davon gesperrt.

## 8. Transaktion, Reihenfolge und Rollback

- Ein RPC-Aufruf entspricht genau einer Postgres-Transaktion.
- Zuerst werden sämtliche Paket-, Scope-, Berechtigungs-, FK-, Constraint-, Trigger- und Konfliktprüfungen durchgeführt.
- Danach werden alle Operationen in einer aus den tatsächlichen FK-Kanten topologisch abgeleiteten Reihenfolge ausgeführt.
- Tabellen-/Spaltennamen stammen ausschließlich aus fest codierten CASE-Zweigen bzw. festen SQL-Anweisungen. Keine dynamischen Namen aus JSON.
- Keine Teil-Commits, keine asynchronen Teiljobs, kein automatisches Chunking in mehrere Transaktionen.
- Jeder unerwartete Constraint-, Trigger-, FK-, Unique-, Timeout- oder Schreibfehler führt zum vollständigen Rollback.
- Keine Löschoperation: kein DELETE, TRUNCATE, Upsert mit implizitem Überschreiben und kein Cascading-Delete-Pfad.
- Es wird kein Trigger deaktiviert oder umgangen.
- Falls die Paketgröße nicht in eine einzelne sichere Transaktion passt, muss V1 den Restore ablehnen. Kein stiller Wechsel zu Teil-Commits.

## 9. Idempotenz und Audit

Dedizierte Attempt-/Audit-Tabelle ist erforderlich und benötigt eine spätere gesonderte SQL-Freigabe.

Mindestens zu speichern:
- `attempt_id` (UNIQUE)
- `team_id`
- `actor_user_id` aus `auth.uid()`
- Paket-/Preview-Fingerprint
- Contract-/Mapping-Version
- Status (started/succeeded/failed)
- Zähler INSERT/UPDATE/KEEP/SKIP/BLOCKED
- Start-/Endzeit
- Fehlercode ohne Backup-Personendaten oder vollständige Row-Payloads

Regeln:
- Dieselbe Attempt-ID darf niemals ein zweites Mal schreiben.
- Gleiche ID mit abweichendem Team/Fingerprint wird abgelehnt.
- Erfolgreicher Attempt liefert beim Retry nur den gespeicherten Ergebnisbericht zurück.
- Fehlgeschlagene Transaktion hinterlässt keine teilweise geschriebenen Fachdaten. Ob ein Fehlversuch-Audit außerhalb der atomaren Fachdaten-Transaktion separat protokolliert werden kann, muss technisch sauber entworfen werden; kein autonomer Neben-Commit.
- Auditdaten selbst sind append-only und dürfen nicht über den Restore importiert oder verändert werden.

## 10. Ergebnisvertrag

Erfolg:
- `status: "succeeded"`
- `attempt_id`, `team_id`, `contract_version`
- Zähler je Aktion und Tabelle
- `preview_fingerprint`
- Zeitstempel
- keine vollständigen personenbezogenen Row-Daten

Abbruch:
- `status: "blocked"` oder `"failed"`
- stabiler maschinenlesbarer Fehlercode (z.B. `AUTH_REQUIRED`, `SCOPE_DENIED`, `PACKAGE_INVALID`, `PREVIEW_STALE`, `UNRESOLVED_CONFLICT`, `TABLE_NOT_ALLOWED`, `FK_SCOPE_INVALID`, `CONSTRAINT_VIOLATION`)
- `write_count: 0`, sofern vor Commit abgebrochen wurde
- keine partiellen Fachdatenänderungen

## 11. Größen- und Laufzeitgrenzen

Vor SQL-Entwurf festlegen:
- maximale Request-Bytes und Zeilen pro Tabelle/Gesamtpaket
- maximal zulässige Laufzeit der Edge Function und Postgres-Transaktion
- Verhalten bei Überschreitung: vollständige Ablehnung, niemals Teil-Restore
- keine Ausgabe kompletter Backup-Zeilen oder sensibler Inhalte in Logs

Die bereits vorhandenen Preview-Limits (u.a. maximal 5.000 Zielzeilen pro Tabelle) dürfen nicht ungeprüft als sichere Write-Limits übernommen werden.

## 12. Erforderliche Vorarbeiten vor SQL-Migration

1. Vollständige Tabellenmatrix für alle 25 Tabellen finalisieren: Spalten, NOT NULL, Defaults, PK/Unique/FK, Checks, RLS/Policies, Trigger/Funktionen, Actor-FKs, Exportfelder.
2. Kandidaten-Kernmenge Tabelle für Tabelle freigeben oder blockieren. Insbesondere prüfen, ob Inserts auf `players` / `positions` fachliche Nebenwirkungen auslösen.
3. Alle Triggerfunktionen auf Seiteneffekte prüfen; Trigger nicht nur anhand Triggernamen einstufen.
4. FK-Abhängigkeiten topologisch sortieren und nullable/deferrable FKs dokumentieren.
5. Hash-/Fingerprint-Kanonisierung festlegen und Preview-Endpunkt so erweitern, dass derselbe Fingerprint beim Apply zuverlässig neu berechnet werden kann.
6. Attempt-/Audit-Tabellenstruktur entwerfen.
7. SECURITY DEFINER / `auth.uid()` / EXECUTE-Grants und `search_path` anhand DEV-Konventionen gegenprüfen.
8. Synthetische Tests: Fremdteam, Club-Kontext, Superadmin ohne Kontext, Paket-Manipulation, Feldmanipulation, stale preview, duplicate attempt, Replay, FK-/Unique-/Check-Fehler, Triggerfehler, Rollback nach mehreren erfolgreichen Voroperationen.
9. Isolierter DEV-Test mit synthetischen Datensätzen und Nachweis, dass nach einem provozierten Fehler keinerlei Teiländerung bestehen bleibt.

## 13. Freigabepunkte

- Diese Datei ist nur ein Designentwurf.
- Der nächste Schritt ist Review und Vervollständigung der offenen Tabellen-/Trigger-Matrix sowie der Fingerprint- und Attempt-Details.
- Eine SQL-Datei/Migration wird erst nach gesonderter ausdrücklicher Freigabe erstellt.
- Migration ausführen, Edge Function deployen, reale DEV-Restores und PROD-Rollout benötigen jeweils eigene Freigabe.
- Bis dahin: kein SQL/DDL/DML, keine Storage-Writes, kein Restore, kein PROD-Deploy.

 
## 14. DEV-Triggerprüfung – Ergebnis RS05.6 (30.11.2026)

Read-only gegen die tatsächlichen DEV-Triggerdefinitionen geprüft. Diese Ergebnisse präzisieren die Kandidatenmatrix, sind aber noch keine Schreibfreigabe.

| Tabelle | Tatsächliche Trigger | Restore-Konsequenz |
|---|---|---|
| `positions` | Kein benutzerdefinierter Trigger | Kein Triggerhindernis erkennbar; Constraints/RLS/FK/Spalten noch vollständig zu prüfen |
| `players` | `updated_at`; Schutz von `team_id` und `active`; DELETE-Cleanup für Empfehlungen | Never-delete vermeidet DELETE-Cleanup; Team-ID und Aktivstatus müssen unverändert bleiben |
| `seasons` | `updated_at` bei UPDATE | Historische `updated_at` wird bei Update überschrieben; keine fachliche Nebenwirkung erkennbar |
| `training_series` | Kein benutzerdefinierter Trigger | Kein Triggerhindernis erkennbar; Constraints/RLS/FK/Spalten noch vollständig zu prüfen |
| `trainings` | `updated_at` bei UPDATE | Keine fachliche Nebenwirkung erkennbar |
| `matchdays` | `updated_at`; Statuswechsel reconciled offene Early-Suspension-Resets | `status` bleibt strikt geschützt und außerhalb der UPDATE-Allowlist; keine Statusänderung beim Restore |
| `training_players` | INSERT/UPDATE prüft aktiven Spieler | V1 zunächst blockiert |
| `matchday_players` | Sperrprüfung, Early-Reset-Storno, Reminder-Erfüllung/Audit, Active-Player-Prüfung | V1 blockiert |
| `team_season_closure_audit` | UPDATE/DELETE/TRUNCATE wird abgewiesen | V1 blockiert; append-only |

Die sechs Kernkandidaten zeigen nach Triggerprüfung keine offensichtlichen INSERT-Nebenwirkungen. Dies ist ausdrücklich keine finale Freigabe. Vor einer ersten RPC-Implementierung müssen für jede Kandidatentabelle Constraints, Pflichtfelder, Defaults, RLS-/Policy-Wirkung, FK-Ancestry und genaue INSERT-/UPDATE-Projektionen zusammen geprüft werden. Der RPC-Entwurf darf keine Felder aus dem Backup ungeprüft durchreichen.


## 15. Abgleich mit Coverage-Matrix und aktuellem Code – RS05.25 (04.12.2026)

Diese Ergänzung konkretisiert den Entwurf anhand der vollständigen Coverage-Matrix vom 04.12.2026 und der tatsächlich implementierten pure Contracts. Sie ändert keine Runtime-Logik und erteilt keine Schreibfreigabe.

### 15.1 Verbindlicher V1-Tabellenumfang

| Tabelle | INSERT | UPDATE | verbindliche V1-Grenze |
|---|---|---|---|
| `positions` | Ja, feste Projektion | Nein | Unique `(team_id,name)` prüfen; vorhandene Position bei abweichender Identität behalten/als Konflikt melden |
| `players` | Ja, feste Projektion inkl. Snapshot-`active` | Newer-wins: Name-/Profil-/Notizfelder | `active`, `team_id`, IDs, Zeitstempel und Fotos nie updaten; Snapshot-`active` beim INSERT zwingend erhalten |
| `seasons` | Nur nach Season-Guard | Nein | Kein UPDATE; aktive Saison/Audit-Konsistenz, Mehrfachaktivität und Unique `(team_id,name)` prüfen |
| `training_series` | Ja, feste Projektion | Newer-wins: Serienfelder | Datums-, Dauer- und Wochentagsregeln validieren |
| `trainings` | Ja, feste Projektion inkl. `status` | Newer-wins inkl. validiertem `status` | Status nur `planned`, `done`, `cancelled`; `series_id` und `season_id` müssen im selben Zielteam auflösbar sein |
| `matchdays` | Ja, feste Projektion inkl. Snapshot-`status` | Newer-wins ohne `status` | Status nullable, sonst nur `planned`, `done`, `cancelled`; Status-UPDATE wegen Early-Reset-Trigger verboten |

Alle anderen 19 Tabellen einschließlich `teams` bleiben außerhalb des Apply-Schreibumfangs: `teams` ist Kontext-only, die übrigen 18 DB-Tabellen BLOCKED. `files_images` ist ein separater Asset-Bereich und nicht Teil dieser RPC.

### 15.2 Korrekturen am allgemeinen Entwurfstext

- Der allgemeine Satz in Abschnitt 6.2, der Statusfelder pauschal als geschützt bezeichnet, gilt für `matchdays.status`, nicht für `trainings.status`. Trainingsstatus ist nach dem geprüften Mapping ein Newer-wins-Feld und muss strikt enum-validiert werden.
- `players.active` wird beim INSERT nicht durch einen DB-Default ersetzt: der Snapshotwert muss übernommen werden. Beim UPDATE bleibt `active` geschützt.
- `matchdays.status` wird beim INSERT aus dem Snapshot übernommen; beim UPDATE bleibt es geschützt.
- `positions` ist insert-only. Ein bestehender Datensatz wird nicht aufgrund eines Zeitstempels aktualisiert.
- `seasons` ist insert-only und vollständig vom serverseitigen Season-Guard abhängig.
- Die ältere Kernmatrix enthielt zunächst abweichende Annahmen zu diesen Feldern; die späteren Korrekturen RS05.9 und RS05.11 sowie der aktuelle Row-Plan sind maßgeblich.

### 15.3 Bereits vorhandene, wiederverwendbare Implementierungen

- `restore-operation-contract.js`: synthetische Entscheidung INSERT / UPDATE_NEWER / KEEP / CONFLICT / BLOCKED; prüft Identität, Insert-only, Unique-Konflikte, geschützte Felder und strikt neuere Zeitstempel.
- `restore-row-plan.js`: konkrete Projektionen und Zeilenentscheidungen für die sechs Kernkandidaten; `seasons` fail-closed ohne explizite Guard-Entscheidung.
- `restore-execution-contract.js`: synthetische Prüfung eines serverabgeleiteten Operationsplans, feste Insert-/Update-Allowlist, Scope-/Fingerprint-Gleichheit als Eingabeprüfung und Never-delete-Invariante.
- `restore-season-guard.js`: saisonbezogene Vorprüfung.
- FK-/Scope-Closure und DEV-Schema-/Triggerprüfungen sind dokumentiert.

Keines dieser Module führt SQL, Authentifizierung, Datenbankzugriffe oder Writes aus. Die in ihnen modellierte Fingerprint-Gleichheit ist kein Nachweis einer implementierten, kanonischen Paket-/Ziel-Fingerprint-Erzeugung oder serverseitigen Persistenz.

### 15.4 Konkrete offene Punkte vor SQL/RPC

1. **Preview-Bindung technisch festlegen:** Der Preview-Endpunkt liefert derzeit einen read-only Plan; ein belastbarer serverseitiger Preview-Beleg, der Paketinhalt, Team, Contract-Version und Zielbestand bindet und beim Apply erneut geprüft wird, ist noch nicht implementiert. Die RPC-Spezifikation muss eine eindeutige Persistenz-/Verifikationsvariante festlegen. Ein Client-Fingerprint allein ist nicht vertrauenswürdig.
2. **Attempt-/Idempotenzspeicher:** Der RPC-Entwurf verlangt eine dedizierte Attempt-/Audit-Tabelle. Sie ist nur konzeptionell beschrieben; Tabellen-/Constraint-Entwurf und SQL-Freigabe fehlen. Der erfolgreiche Vorgang muss innerhalb derselben Transaktion idempotent abgesichert sein. Ein Fehlversuch-Audit außerhalb der zurückgerollten Fachdaten-Transaktion ist gesondert zu behandeln.
3. **Konfliktbestätigung:** Der Planner kennt `KEEP_CURRENT_SKIP_BACKUP`; die spätere Apply-Schnittstelle muss eindeutig festlegen, wie der Nutzer das Überspringen einzelner fachlich zulässiger Konflikte ausdrücklich bestätigt. Sicherheits-/Integritäts-Blocker bleiben nicht übersteuerbar. Der Client darf keine SQL-Operationen vorgeben.
4. **Security Review:** Vor SQL sind Function-Owner, `SECURITY DEFINER`, fester `search_path`, EXECUTE-Grants, `auth.uid()` mit Nutzer-JWT und alle Rollen-/Club-/Team-Gates anhand des tatsächlichen DEV-Schemas zu prüfen. Die bestehende Preview-Autorisierung ersetzt keine Prüfung des Apply-Pfads.
5. **Vollständige Paket-/Payload-Prüfung:** Exakte Pflichtfelder, unbekannte Felder, Kategorien, Tabellenvollständigkeit, Zeilen-/Byte-Limits und Snapshot-Version müssen serverseitig fail-closed validiert werden.
6. **Transaktionale FK-Closure:** Parent-Referenzen müssen innerhalb des Zielteams und innerhalb derselben Transaktion erneut aufgelöst werden. Ein wegen Konflikt/Blockierung nicht angelegter Parent darf nicht als gültige neue Parent-Referenz für ein Child gelten.
7. **Fehler-/Rollback-Test:** Es fehlt ein echter RPC-Test, der nach mindestens einer erfolgreichen Voroperation absichtlich scheitert und nachweist, dass sämtliche Änderungen zurückgerollt wurden. Synthetische Contracts ersetzen diesen Test nicht.
8. **Contract-Abweichung:** `matchday_attendance.present` steht noch in der UPDATE-Allowlist des Execution-Contracts, ist aber im Row-Plan außerhalb des V1-Scopes. Vor SQL muss dieser tote Eintrag entfernt oder als explizite Scope-Änderung geprüft werden; aktueller Status bleibt BLOCKED.

### 15.5 Abschlusskriterium dieser Spezifikationsstufe

Der Tabellenumfang und die Feldpolitik der sechs Kernkandidaten sind anhand der vorhandenen Dokumentation und Contracts konkretisiert. Offen bleiben die serverseitige Preview-Bindung, persistente Attempt-/Idempotenzabsicherung, Konfliktbestätigung, finaler Security Review, Paket-/Payload-Grenzen und ein testbarer Rollback-Nachweis.

**Nächster Schritt:** diese offenen RPC-Vertragsdetails in einem einzigen technischen Ablauf zusammenführen und als prüfbare Implementierungsspezifikation abschließen. Erst danach wird eine separate Freigabe für SQL/RPC-Implementierung eingeholt. Bis dahin kein SQL/DDL/DML, keine DB-/Storage-Writes, kein Deploy, kein Apply/Restore und kein PROD-Rollout.
