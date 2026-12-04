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


## 16. Konsolidierter Apply-Ablauf und technische Vertragsentscheidung – RS05.26 (04.12.2026)

Diese Sektion führt die offenen Punkte aus Abschnitt 15 zu einem einzigen zukünftigen Ablauf zusammen. Sie ist eine Implementierungsspezifikation, keine Implementierung oder Freigabe für SQL/DB-Writes.

### 16.1 Verbindliche Architektur für V1

- Ein authentifizierter Preview-/Apply-Workflow und ein eng begrenzter transaktionaler PostgreSQL-Schreibpfad.
- Der Browser liefert Paket, explizite Ziel-Team-ID, Preview-Beleg und Attempt-ID. Er liefert **keine** Actor-ID, Rolle, Tabellen-/Spalten-Allowlist, SQL-Operationen oder verbindlichen Row-Payloads.
- Actor ist ausschließlich `auth.uid()` aus dem Nutzer-JWT.
- Die Apply-RPC wird mit dem Nutzer-JWT aufgerufen. Kein Service-Role-Apply und kein frei übergebener Actor.
- Die RPC ist SECURITY DEFINER mit festem minimalem `search_path`, schemaqualifizierten Objekten und minimalen EXECUTE-Grants. Sie prüft Berechtigung und Kontext selbst.
- Alle fachlichen Datenänderungen laufen in genau einer PostgreSQL-Transaktion. Keine REST-Schreibschleifen, Teil-Commits, Hintergrundjobs oder stilles Chunking.

### 16.2 Preview-Beleg: persistenter, serverseitiger Receipt

**Entscheidung für den V1-Entwurf: persistenter Preview-Receipt statt Client-Fingerprint oder reinem signiertem Client-Token.**

Der Receipt wird serverseitig nach erfolgreicher read-only Planung erzeugt und enthält mindestens:
- zufällige `preview_id` (UUID, Primärschlüssel)
- `actor_user_id` aus authentifiziertem JWT
- `team_id` und ggf. bestätigten Vereinskontext
- Hash des kanonisch normalisierten vollständigen Pakets inkl. Manifest, Kategorien, ausgewählter Tabellen und Zeilen
- Hash des serverseitig gelesenen relevanten Zielbestands
- Restore-/Mapping-Contract-Version
- Erstellungs- und Ablaufzeit
- Status `ready / consumed / expired / invalidated`

Regeln:
1. Kanonisierung und Hashbildung erfolgen serverseitig mit festgelegter UTF-8-/JSON-Kanonisierung, stabiler Schlüsselreihenfolge und eindeutiger Behandlung von NULL, Zahlen, Arrays und Unicode. Die konkrete kanonische Implementierung wird als gemeinsame Edge-/DB-Test-Fixture festgelegt; keine naive `JSON.stringify`-Annahme als plattformübergreifender Vertrag.
2. Receipt wird nur nach vollständig erfolgreicher Preview erstellt. Eine blockierte/unvollständige Vorschau erhält keinen anwendbaren Receipt.
3. Beim Apply werden Actor, Team, Ablauf, Contract-Version und Paket-Hash erneut geprüft. Die RPC liest die für die sechs Kernkandidaten relevanten Zielzeilen erneut und vergleicht den Zielbestand-Hash. Abweichung führt zu `PREVIEW_STALE`, vor jedem fachlichen Write.
4. Receipt ist an genau einen Actor und genau ein Team gebunden. Ein anderer Nutzer oder Kontext kann ihn nicht verwenden.
5. Der Receipt ist kurzlebig; konkrete TTL wird als Konstante versioniert (Startwert 15 Minuten, konfigurierbar nur über neue Contract-Version). Ablauf führt zu neuer Preview, nicht zu stiller Verlängerung.
6. Ein Receipt wird erst im erfolgreichen Apply-Commit als consumed markiert. Fehlgeschlagene Apply-Transaktion rollt die Markierung zurück; erneute Ausführung muss den gesamten Plan erneut validieren.
7. Receipt enthält keine Backup-Personendaten oder vollständige Row-Payloads, sondern nur Hashes, IDs, Versionen und Status.

Der aktuelle Preview-Endpunkt ist SELECT-only und erstellt noch keinen Receipt. Für diese Architektur wäre eine separat abgesicherte Receipt-Erstellung (bevorzugt eine kleine SECURITY DEFINER-RPC mit Nutzer-JWT und `auth.uid()`) erforderlich. Das ist eine neue DB-Schreibfunktion und benötigt vor Umsetzung die gesonderte SQL-Freigabe. Der Preview-Endpunkt darf nicht stillschweigend in einen schreibenden Endpunkt umgebaut werden.

### 16.3 Attempt- und Idempotenzmodell

Die Attempt-ID wird vom Client als zufällige UUID pro bestätigtem Apply-Versuch erzeugt; sie ist nur ein Korrelationswert, keine Berechtigung.

Persistenter Attempt-Datensatz (in derselben technischen Restore-Kontrolltabelle oder einer separaten Tabelle):
- `attempt_id` UNIQUE
- `preview_id`
- `actor_user_id`
- `team_id`
- Paket-/Preview-Fingerprint
- Contract-Version
- Ergebnisstatus und Ergebniszähler
- Erstellungs-/Abschlusszeit

Transaktionsregeln:
1. Apply sperrt Receipt/Attempt mit `SELECT ... FOR UPDATE` und prüft Actor, Team, Fingerprints, TTL und Status.
2. Ist derselbe Attempt bereits erfolgreich abgeschlossen, wird der gespeicherte Ergebnisbericht ohne erneute Datenänderung zurückgegeben.
3. Gleiche Attempt-ID mit anderem Receipt, Actor, Team oder Fingerprint wird abgewiesen.
4. Vor den ersten Fach-Writes wird der komplette Plan erneut serverseitig abgeleitet und validiert.
5. Attempt-Erfolg, Receipt-Verbrauch und alle Fach-Writes werden im selben Commit gespeichert. Damit kann kein erfolgreicher Fach-Restore ohne Idempotenznachweis committen.
6. Jeder Fehler wirft die gesamte Transaktion zurück. Es gibt keinen Teilcommit.
7. Ein Fehlversuch-Audit kann nicht in derselben zurückgerollten Transaktion dauerhaft gespeichert werden. V1 muss daher zunächst nur stabile Fehlercodes an den Client liefern; ein separates, minimiertes Failure-Logging ist eine spätere, getrennte Sicherheits-/Datenschutzentscheidung und darf nicht durch autonome Neben-Commits entstehen.

### 16.4 Konfliktbestätigung: sichere V1-Regel

- Integritäts-, Berechtigungs-, FK-, Scope-, Paket-, Status-, Unique- und Trigger-Blocker beenden den gesamten Apply. Sie sind nicht übersteuerbar.
- Unabhängige, fachlich zulässige Identitätskonflikte mit der bereits definierten sicheren Auflösung `KEEP_CURRENT_SKIP_BACKUP` dürfen übersprungen werden, wenn die Preview sie einzeln ausweist und der Nutzer die Zusammenfassung ausdrücklich bestätigt.
- Die Bestätigung bindet die exakte Menge der zu überspringenden Konflikt-IDs an den Receipt. Beim Apply wird sie serverseitig gegen den neu berechneten Plan geprüft.
- Der Client sendet keine Operationen, sondern höchstens die bestätigte Menge stabiler Konflikt-Referenzen. Der Server prüft, dass jede Referenz weiterhin derselbe zulässige Skip-Konflikt ist.
- Änderungen an der Konfliktmenge oder am Zielbestand machen den Receipt stale. Kein „Backup erzwingt Überschreiben“.

### 16.5 Vollständiger serverseitiger Ablauf

**Preview**
1. JWT authentifizieren und Actor ermitteln.
2. Zielteam und Berechtigung/Kontext serverseitig prüfen.
3. Paketformat, Snapshot-Version, Kategorien, Tabellenvollständigkeit, unbekannte Tabellen/Felder, UUIDs, Typen und Zeilen-/Byte-Limits fail-closed prüfen.
4. Same-scope-Team-ID und jede FK-Closure prüfen; kein Remapping.
5. Zielbestand ausschließlich über feste SELECT-Allowlist und teamgebundene Queries lesen.
6. Sechs-Tabellen-Row-Plan und Season-Guard berechnen; alle nicht freigegebenen Tabellen als BLOCKED ausweisen.
7. Paket- und Zielbestand-Hashes serverseitig bilden.
8. Nur bei vollständiger, nicht blockierter Preview einen serverseitigen Preview-Receipt erstellen.
9. Vorschau, Receipt-ID, Ablauf und Konfliktübersicht an den Client zurückgeben. Noch keine fachlichen Daten schreiben.

**Apply**
1. Nutzer bestätigt die konkrete Preview und zulässigen Skip-Konflikte; Client sendet Paket, Team, `preview_id`, Attempt-ID und Bestätigung.
2. Edge Function authentifiziert JWT und führt nur Vorvalidierung aus.
3. Edge Function ruft die Apply-RPC mit demselben Nutzer-JWT auf.
4. RPC prüft `auth.uid()`, Rolle, ausgewählten Team-/Vereinskontext und Receipt-Bindung erneut.
5. RPC sperrt Receipt/Attempt, prüft TTL, Replay/Idempotenz und Contract-Version.
6. RPC prüft Paket-Hash, liest Zielbestand erneut und prüft Ziel-Hash.
7. RPC berechnet den vollständigen Row-Plan, Season-Guard, Unique-/FK-/Actor-/Status-/Trigger-Gates unabhängig neu. Keine Client-Operationen werden ausgeführt.
8. Bei einem nicht übersteuerbaren Blocker oder nicht bestätigten Konflikt: Abbruch vor dem ersten Fach-Write.
9. Alle zulässigen Inserts/Updates werden mit festen, schemaqualifizierten Statements in FK-sicherer Reihenfolge ausgeführt.
10. Attempt-Ergebnis und Receipt-Verbrauch werden mit den Fach-Writes atomar committed.
11. Der Client erhält nur Status, Fehlercode und datensparsame Zähler/Referenzen; keine vollständigen Backup-Zeilen.

### 16.6 Paket- und Payload-Grenzen V1

Der aktuelle Preview-Endpunkt setzt bereits 32 MiB Request-Body und 5.000 Ziel-/Backup-Zeilen je Tabelle als Preview-Grenze. Das ist kein automatisch sicherer Apply-Grenzwert.

Für V1 wird der Apply zunächst auf dieselben oder engere Grenzen beschränkt; die endgültigen Konstanten müssen vor Implementierung in Edge Function und RPC identisch versioniert werden:
- maximaler HTTP-Body: 32 MiB (einschließlich JSON-Overhead)
- maximal 5.000 Backup-Zeilen je Tabelle
- zusätzlich ein Gesamtlimit über alle sechs Kernkandidaten, das vor Implementierung anhand des DB-/Edge-Laufzeitbudgets festgelegt und in Tests belegt wird
- nur Snapshot-Version 16 und bekannte Package-Version 1, bis eine neue Contract-Version ausdrücklich getestet ist
- unbekannte Tabellen, Kategorien, Spalten oder fehlende ausgewählte Tabellen: BLOCKED, niemals still ignorieren
- bei Überschreitung: vollständige Ablehnung vor dem ersten Fach-Write

Das Gesamtzeilenlimit und das maximale Transaktionszeitbudget sind noch konkret zu messen und dürfen nicht geraten werden.

### 16.7 Security- und Rollback-Abnahmekriterien

Vor erster DEV-Schreibfreigabe:
- tatsächlicher Function-Owner, SECURITY DEFINER, fester `search_path`, schemaqualifizierte Referenzen und EXECUTE-Grants geprüft
- `PUBLIC` und `anon` ausgeschlossen; nur erforderliche Rolle darf aufrufen
- `auth.uid()` im Apply-RPC mit Nutzer-JWT nachweislich korrekt
- Teamadmin, Vereinsadmin im eigenen ausgewählten Verein, Superadmin im explizit ausgewählten Kontext als positive/negative Tests
- Trainer, fremdes Team, fremder Verein, fehlender/abgelaufener Receipt, manipuliertes Paket, geänderter Zielbestand, Replay und falsche Attempt-Bindung werden abgewiesen
- synthetischer Test provoziert einen Fehler nach mindestens einem erfolgreichen INSERT/UPDATE innerhalb derselben RPC; danach sind sämtliche Fachdaten unverändert und kein erfolgreicher Attempt/verbrauchter Receipt vorhanden
- Wiederholung eines erfolgreich abgeschlossenen Attempt liefert nur das gespeicherte Ergebnis und erzeugt keine Duplikate oder Trigger-Nebenwirkungen

### 16.8 Umsetzungsgrenze und nächster Schritt

Dieser Ablauf schließt die Designfragen für Preview-Bindung, Attempt-/Idempotenz, Konfliktbestätigung, Paketgrenzen und Transaktionsablauf auf Spezifikationsebene. Die Security-Prüfung der konkreten RPC-Implementierung und der gemessene Gesamtumfang bleiben technische DEV-Abnahmekriterien.

**Nächster Schritt:** eine einzelne Review-Runde auf diese Ablaufsektion und die vorhandenen Rollen-/Kontextregeln; danach ein klar abgegrenztes Implementierungspaket (Receipt-RPC + Apply-RPC + Edge-Function-Aufruf + Tests) zur separaten Freigabe vor jeder SQL-/RPC-Schreibarbeit.

Keine SQL-/DDL-/DML-Ausführung, keine DB-/Storage-Writes, kein Deploy, kein Apply/Restore und keine PROD-Änderung in RS05.26.


## 17. Abschlussreview Rollen- und Kontextregeln – RS05.27 (04.12.2026)

Geprüfte Quellen:
- `docs/AP02_SUPERADMIN_CONTEXT_CORRECTION_2026-11-20.md`
- `docs/DEV_SUPERADMIN_CLUB_PICKER_RLS_2026-11-15.md`
- `supabase/functions/ap-br02-restore-preview/restore-preview-auth.ts`
- Abschnitte 4, 16.1 und 16.7 dieses RPC-Entwurfs

### 17.1 Review-Ergebnis

Die vorgesehene Apply-Autorisierung kann mit den dokumentierten AP02-Kontextregeln konsistent umgesetzt werden. Es ist keine neue Rollenart und kein zusätzlicher Berechtigungs-Bypass erforderlich.

Der Apply-Pfad muss die Autorisierung unabhängig von der Preview erneut prüfen. Die bestehende Preview-Edge-Function ist nur ein Referenzmuster und keine Autorisierung für Apply.

### 17.2 Verbindliche Rollen-/Kontextmatrix für Apply V1

| Actor | Kontext | Apply-Ziel | Entscheidung |
|---|---|---|---|
| Nicht angemeldet / anon | beliebig | beliebig | Verweigern |
| Trainer | eigenes Team | eigenes Team | Verweigern |
| Mannschaftsadmin | passendes eigenes Team | dieses Team | Zulassen |
| Mannschaftsadmin | fremdes Team | fremdes Team | Verweigern |
| Normaler Vereinsadmin | ausdrücklich ausgewählter eigener Verein; Zielteam gehört zu diesem Verein | Team dieses Vereins | Zulassen |
| Normaler Vereinsadmin | fremder/nicht ausgewählter Verein | Team außerhalb des eigenen bestätigten Kontexts | Verweigern |
| Superadmin | neutral, ohne ausgewählten Teamkontext | beliebiges Team | Verweigern |
| Superadmin | nur Vereinskontext ausgewählt, kein passender Teamkontext | Team innerhalb des Vereins | Verweigern |
| Superadmin | passender Teamkontext ausdrücklich ausgewählt | genau dieses Team | Zulassen |
| Superadmin mit zusätzlicher gespeicherter Trainer-/Teamrolle | kein passender Teamkontext | Team dieser gespeicherten Rolle | Verweigern |

Wichtig: Ein ausgewählter Vereinskontext allein ersetzt beim Superadmin keinen Mannschaftskontext. Die zusätzliche gespeicherte Teamrolle des Superadmins eröffnet keinen kontextunabhängigen Teamzugriff. Für normale Vereinsadmins bleibt der dokumentierte Vereinsadmin-Fallback bestehen.

### 17.3 Umsetzungsvorgaben

- Actor ausschließlich über `auth.uid()`; kein Actor-Parameter und keine Rolle aus dem Backup.
- Apply-RPC mit Nutzer-JWT aufrufen; kein Service-Role-Schreibpfad.
- Teamadmin-Prüfung über die kontextgebundene Ein-Argument-Funktion `is_team_admin(p_team_id)`.
- Vereinsadmin-Fallback nur für normale Vereinsadmins: `can_manage_club_context(team.club_id)` plus serverseitiger Nachweis, dass das Zielteam zu genau diesem Verein gehört.
- Superadmin muss vor jedem Team-Write zusätzlich den explizit ausgewählten Teamkontext für exakt `p_team_id` erfüllen. `can_manage_club_context` oder eine gespeicherte Teamrolle darf dies nicht ersetzen.
- Team-/Club-Kontext und Rollen werden innerhalb der Apply-RPC erneut geprüft, nicht nur in der Edge Function.
- EXECUTE nur für `authenticated`; `PUBLIC` und `anon` ausdrücklich ausschließen. Bestehende DEV-Grants/Owner/search_path vor SQL read-only erfassen und nicht aus dem Preview-Endpunkt ableiten.
- Negative Tests müssen insbesondere Superadmin mit Vereinskontext aber ohne Teamkontext, Superadmin mit fremdem Teamkontext, Trainer und fremden Vereinsadmin abdecken.

### 17.4 Offene technische Nachweise – keine Designblockade mehr

Die fachliche Rollen-/Kontextsemantik ist damit spezifiziert. Noch nicht nachgewiesen sind die tatsächlichen Owner-/ACL-/search_path-Einstellungen einer neuen Apply-RPC, da diese Funktion nicht existiert. Ebenso fehlen Laufzeittests des Apply-Pfads; sie gehören zur späteren DEV-Implementierung und Abnahme.

Die bestehende Preview-Auth implementiert bereits ein Muster aus `is_team_admin`, RLS-gebundener Team-/Club-Auflösung und `can_manage_club_context`. Dieses Muster darf übernommen, aber nicht unbesehen kopiert werden: Apply benötigt die zusätzliche explizite Superadmin-Teamkontext-Sperre aus AP02.

### 17.5 Spezifikationsreview abgeschlossen

Mit RS05.27 sind die Rollen-/Kontextregeln mit dem Receipt-/Apply-Ablauf abgeglichen. Die Designphase für den Restore-V1-Kern ist damit auf Dokumentationsebene abgeschlossen. Offen bleiben Implementierung und technische DEV-Abnahme:
- Receipt-Persistenz und -Erstellung,
- Apply-RPC mit serverseitiger Neuberechnung,
- Edge-Function-Aufruf mit Nutzer-JWT,
- gemeinsame Paket-/Ziel-Hash-Kanonisierung und Grenzen,
- Attempt-/Idempotenzabsicherung,
- automatisierte Rollen-/Negativ-/Replay-/Rollback-Tests,
- manuelle DEV-Abnahme.

**Nächster Arbeitsschritt:** ein klar abgegrenztes Implementierungspaket (SQL-Migration für Receipt-/Attempt-Struktur und RPCs, Edge Function, Tests und UI-Anbindung) als Vorschlag vorlegen. Noch keine SQL-Datei erstellen oder ausführen. Dafür ist weiterhin eine separate ausdrückliche Nutzerfreigabe erforderlich.


## 18. Korrektur Superadmin-Reichweite und Plattform-Scope – RS05.28 (04.12.2026)

**Korrektur zu RS05.27:** Die dortige Aussage „Superadmin neutral = Restore verweigern“ ist fachlich falsch, soweit sie globale Superadmin-Fähigkeiten generell ausschließt. Sie wird hiermit ausdrücklich ersetzt.

### 18.1 Verbindliches Berechtigungsziel

Ein globaler Superadmin besitzt die übergeordneten Plattformrechte. Die Kontextauswahl darf diese globalen Rechte nicht beseitigen. Es gelten drei ausdrücklich auswählbare Arbeitsumfänge:

| Actor | Ausgewählter Scope | Backup-/Restore-Berechtigung |
|---|---|---|
| Superadmin | Plattform (global/neutraler Kontext) | Vollständiges Plattform-Backup und Plattform-Restore im ausdrücklich ausgewählten Plattformumfang |
| Superadmin | Ein Verein | Mindestens die Backup-/Restore-Möglichkeiten eines Vereinsadmins für genau diesen Verein |
| Superadmin | Eine Mannschaft | Mindestens die Backup-/Restore-Möglichkeiten eines Mannschaftsadmins für genau diese Mannschaft |
| Normaler Vereinsadmin | Eigener, ausgewählter Verein | Vereins-Backup/-Restore innerhalb des eigenen Vereins |
| Mannschaftsadmin | Eigene Mannschaft | Mannschafts-Backup/-Restore innerhalb der eigenen Mannschaft |
| Trainer | beliebig | Kein Backup-/Restore-Adminrecht |

Der neutrale Superadmin-Kontext bedeutet nicht „ohne Berechtigung“. Er ist der Ausgangspunkt für die explizite Wahl des globalen Plattform-Scopes. Ohne ausdrückliche Auswahl eines Scopes darf keine Datenoperation starten.

### 18.2 Trennung von globaler Rolle und ausgewähltem Ausführungsscope

- `is_super_admin()` weist die globale Superadmin-Identität nach.
- Die Scope-Auswahl bestimmt, welche Datenmenge der konkrete Vorgang bearbeiten soll: `platform`, `club` oder `team`.
- Für Team- und Vereinsvorgänge gelten die bereits dokumentierten Kontextprüfungen und Grenzen.
- Für einen Plattformvorgang muss die Apply-Autorisierung explizit den globalen Superadmin-Status und den Scope `platform` prüfen. Ein Team- oder Vereinskontext darf dafür nicht erforderlich sein.
- Ein normaler Vereinsadmin oder Mannschaftsadmin kann den Scope `platform` niemals auswählen oder durch Paketmanifest/Clientparameter vortäuschen.
- Actor bleibt `auth.uid()`; Scope und Rolle werden serverseitig geprüft. Ein Client-Flag oder Manifest-Rollenfeld ist kein Berechtigungsnachweis.
- Jede Preview und jeder Receipt bindet den exakten Scope. Ein Team-Receipt ist nicht als Vereins- oder Plattform-Receipt verwendbar; ein Plattform-Receipt ist nicht auf einen engeren Scope umdeutbar.

### 18.3 Plattform-Backup/-Restore ist ein eigener Umfang – nicht stillschweigend Teil von Restore V1

Der bestehende Restore-V1-Executor bleibt gemäß seinem ausdrücklich begrenzten Vertrag ein Same-scope-Restore für genau eine bestehende Mannschaft. Die hier vorgenommene Korrektur erweitert V1 nicht stillschweigend auf mehrere Vereine oder die gesamte Plattform.

Stattdessen gilt:
- **Rollen-/Produktziel:** Superadmin muss Plattform-Backup und Plattform-Restore grundsätzlich durchführen können.
- **Technischer Lieferumfang:** Der aktuelle Team-Restore-V1 kann nur den Team-Scope ausführen. Plattform- und Mehrteam-Restore benötigen einen eigenen, ausdrücklich spezifizierten und getesteten Plattform-Executor.
- **Backup:** Der vorhandene Exportvertrag muss den Plattform-Scope als eigene Auswahl unterstützen bzw. seine bereits dokumentierte Scope-Auswahl entsprechend vervollständigen. Der frühere Export-Review dokumentiert dieses Ziel bereits; der aktuelle Export war dort noch Team-bezogen.
- **Restore:** Plattform-Restore muss alle zulässigen Vereins-/Teamdaten in einer kontrollierten, scopeübergreifenden Planung behandeln. Eine bloße Wiederholung des Team-RPC pro Team wäre kein gleichwertiger atomarer Plattform-Restore und darf nicht als solcher bezeichnet werden.

### 18.4 Schutzbereiche innerhalb eines Plattform-Backups

„Vollständiges Plattform-Backup“ bedeutet die vollständige Sicherung der fachlich vorgesehenen Plattformdaten und zugehörigen Assets gemäß einem versionierten Katalog. Es bedeutet nicht, dass Backup-Dateien globale Identitäten oder Berechtigungen ungeprüft wiederherstellen dürfen.

Bereits dokumentierte Schutzgrenzen bleiben erhalten:
- Auth-Identitäten, Profile, Mitgliedschaften, Rollen und aktive Kontextauswahl sind keine gewöhnlichen Restore-Nutzdaten und dürfen nicht durch einen Paketimport vergeben werden.
- Technische Audit-Tabellen bleiben gemäß bestehender Audit-Trennung ausgeschlossen, sofern kein separates Konzept sie ausdrücklich einbezieht.
- Vereins-/Team-Stammdaten und fachliche Daten müssen in der Plattform-Variante mit vollständiger FK-Closure und stabilen IDs behandelt werden.
- Storage-Assets benötigen einen eigenen vollständigen Asset-Katalog, Hashprüfung und sichere Dateioperationen.
- Jede eingeschlossene und jede bewusst ausgeschlossene Datenklasse muss im Plattformmanifest nachvollziehbar sein. „Vollständig“ darf nicht behauptet werden, wenn Kategorien oder Assets fehlen.

Eine gesonderte, kontrollierte Wiederherstellung von Identitäten/Rollen wäre ein eigener privilegierter Vorgang mit eigener Sicherheits- und Abnahmespezifikation; sie darf nicht aus dem normalen Fachdaten-Restore entstehen.

### 18.5 Korrigierte technische Abnahmematrix

| Testidentität | Scope | Erwartung |
|---|---|---|
| Superadmin | Plattform ausdrücklich ausgewählt | Plattform-Backup/-Restore autorisiert; Plattform-Executor muss vorhanden und freigegeben sein |
| Superadmin | neutral, noch kein Scope gewählt | keine Datenoperation bis zur expliziten Scope-Auswahl |
| Superadmin | ausgewählter Verein | Vereins-Backup/-Restore im ausgewählten Verein |
| Superadmin | ausgewähltes Team | Team-Backup/-Restore im ausgewählten Team |
| Normaler Vereinsadmin | eigener ausgewählter Verein | Vereinsumfang zulässig |
| Normaler Vereinsadmin | Plattform | verweigert |
| Mannschaftsadmin | eigenes Team | Teamumfang zulässig |
| Mannschaftsadmin | Verein oder Plattform | verweigert |
| Trainer | beliebig | verweigert |

### 18.6 Wirkung auf RS05.27

RS05.27 bleibt nur insoweit gültig, wie es die Team-/Vereinskontextregeln für normale Verwaltungsaktionen und die zusätzlichen Superadmin-Schutzregeln innerhalb eines ausgewählten Teamkontexts beschreibt. Die dortige pauschale Verweigerung des neutralen Superadmins für Restore wird aufgehoben und durch RS05.28 ersetzt.

**Nächster Schritt:** die technische Lieferplanung muss Team-Restore V1 und Plattform-Backup/-Restore als getrennte, aufeinander aufbauende Lieferumfänge ausweisen. Vor einem Plattform-Restore sind Scope-Katalog, Tabellen-/Asset-Abdeckung, FK-Closure, Transaktions-/Recovery-Strategie und privilegierte Identitätsgrenzen gesondert zu spezifizieren.

Keine SQL-/DDL-/DML-Ausführung, keine DB-/Storage-Writes, kein Deploy, kein Apply/Restore und keine PROD-Änderung in RS05.28.


## 19. Ergänzung Vereinsadmin im ausgewählten Mannschaftskontext – RS05.29 (04.12.2026)

Diese Ergänzung präzisiert die Backup-/Restore-Berechtigung aus RS05.28. Sie ändert nicht die allgemeinen AP02-Teamverwaltungsrechte oder die zentrale Funktion `is_team_admin(team_id)`.

### 19.1 Verbindliche Berechtigung

Ein normaler Vereinsadmin darf nicht nur ein Vereins-Backup/-Restore ausführen. Er darf zusätzlich eine einzelne Mannschaft seines eigenen Vereins ausdrücklich auswählen und in diesem Mannschaftskontext ein Mannschafts-Backup bzw. einen Mannschafts-Restore durchführen.

Voraussetzungen für den Vereinsadmin:
1. Der Benutzer besitzt eine gültige Vereinsadmin-Berechtigung für den Verein.
2. Der Vereinskontext dieses Vereins ist ausdrücklich ausgewählt bzw. serverseitig bestätigt.
3. Die Zielmannschaft gehört nach serverseitiger Prüfung genau zu diesem Verein.
4. Die Zielmannschaft ist als aktueller Ausführungsscope ausdrücklich ausgewählt.
5. Preview/Receipt und Apply sind exakt an diesen Team-Scope gebunden.

Die Vereinsadmin-Berechtigung gilt hier als eigenständige Backup-/Restore-Berechtigung. Sie darf nicht dadurch umgesetzt werden, dass der Vereinsadmin global zum Mannschaftsadmin gemacht oder `is_team_admin(team_id)` allgemein erweitert wird. Andere Teamverwaltungs-RPCs behalten ihre bestehenden AP02-Regeln.

### 19.2 Aktualisierte Rollen-/Scope-Matrix für Backup und Restore

| Actor | Ausgewählter Scope | Backup-/Restore-Berechtigung |
|---|---|---|
| Superadmin | Plattform | Plattform-Backup/-Restore |
| Superadmin | Eigener, ausgewählter Verein | Vereins-Backup/-Restore |
| Superadmin | Ausgewählte Mannschaft | Mannschafts-Backup/-Restore |
| Normaler Vereinsadmin | Eigener, ausgewählter Verein | Vereins-Backup/-Restore |
| Normaler Vereinsadmin | Ausgewählte Mannschaft innerhalb dieses eigenen Vereins und bestätigten Vereinskontexts | Mannschafts-Backup/-Restore |
| Normaler Vereinsadmin | Mannschaft eines fremden Vereins oder ohne gültigen Vereinskontext | Verweigern |
| Mannschaftsadmin | Eigene, ausgewählte Mannschaft | Mannschafts-Backup/-Restore |
| Mannschaftsadmin | Andere Mannschaft, Verein oder Plattform | Verweigern |
| Trainer | beliebig | Verweigern |

### 19.3 Serverseitige Durchsetzung

- Die Backup-/Restore-Autorisierung erhält einen eigenen Scope-Resolver. Er prüft Actor, globale Rolle, Vereinsmitgliedschaft/-rolle, ausgewählten Kontext, Zielteam und `teams.club_id` serverseitig.
- Für einen Vereinsadmin im Team-Scope muss sowohl der bestätigte Vereinskontext als auch die Zugehörigkeit des Zielteams zu genau diesem Verein nachgewiesen werden.
- Ein Client kann weder `club_id` noch `team_id` als Berechtigungsnachweis vorgeben. Die IDs sind lediglich Anfragen; der Server löst und prüft die tatsächliche Beziehung.
- Ein Preview-Receipt für den Vereins-Scope ist nicht als Team-Receipt verwendbar. Für das ausgewählte Team wird ein eigener Receipt mit `scope=team`, Team-ID und bestätigtem Vereinskontext erzeugt.
- Der Vereinsadmin erhält dadurch keine allgemeinen Mannschaftsadmin-Rechte und keinen Zugriff auf fremde Teamverwaltungsfunktionen.
- Für den Plattform-Scope bleibt ausschließlich der globale Superadmin berechtigt.

### 19.4 Abnahmetests

Positive Tests:
- Vereinsadmin im eigenen ausgewählten Verein erstellt Vereins-Backup/-Restore.
- Derselbe Vereinsadmin wählt eine Mannschaft dieses Vereins aus und kann Team-Backup/-Restore ausführen.
- Superadmin kann denselben Team-Scope sowie Plattform- und Vereinsscope gemäß RS05.28 verwenden.
- Mannschaftsadmin kann sein eigenes Team sichern/wiederherstellen.

Negative Tests:
- Vereinsadmin mit ausgewähltem Verein, aber Team aus einem anderen Verein.
- Vereinsadmin ohne bestätigten Vereinskontext.
- Vereinsadmin mit manipuliertem `team_id`/`club_id`-Paar.
- Mannschaftsadmin mit fremdem Team.
- Trainer sowie normaler Vereinsadmin/Mannschaftsadmin mit Plattform-Scope.

**Abgrenzung:** Dies ist eine fachliche Backup-/Restore-Berechtigung. Sie ändert keine allgemeinen AP02-Teamverwaltungsrechte und ist noch nicht implementiert oder praktisch getestet. Die spätere Apply-RPC muss diese Prüfung selbst durchführen; eine Edge-Function- oder UI-Prüfung allein reicht nicht.

Keine SQL-/DDL-/DML-Ausführung, keine DB-/Storage-Writes, kein Deploy, kein Apply/Restore und keine PROD-Änderung in RS05.29.


## 20. Statuskorrektur: Vereinsadmin-Team-Backup bereits umgesetzt und praktisch bestätigt – RS05.30 (04.12.2026)

Die Ergänzung RS05.29 darf **nicht** als neue fachliche Anforderung oder noch offene Berechtigungsentscheidung verstanden werden. Der Vereinsadmin-Team-Scope war bereits vor dieser Ergänzung definiert, implementiert und in DEV praktisch getestet. RS05.29 präzisiert nur, dass diese bestehende Berechtigung beim künftigen Apply erhalten bleiben muss.

### 20.1 Bereits vorhandene Nachweise

- `docs/AP_BR02_STATUS_HANDOFF_2026-11-21.md` dokumentiert die frühere Scope-Vertragsentscheidung:
  - Vereinsadmin-Clubscope basiert auf bestätigter Vereinsmitgliedschaft und serverermittelten Teams des Vereins.
  - Commit `42f127b` ergänzte ausdrücklich den Test, dass ein Vereinsadmin mehrere ausgewählte Teams innerhalb des eigenen Vereins sichern/wiederherstellen darf.
  - Die RS03-Scope-Contract-Fixtures wurden vom Nutzer mit 11/11 PASS bestätigt.
- `docs/AP_BR02_RESTORE_STATUS_HANDOFF_2026-11-28.md`, Abschnitt RS04 vom 29.11.2026:
  - echter DEV-Praxistest als Vereinsadmin mit einem Mannschaftsbackup im ausgewählten eigenen Vereins-/Mannschaftskontext;
  - Preview `read_only_ready`, `write_count=0`;
  - 655 KEEP, 2 Konflikte, 677 Never-delete, 0 Deletes.
- Derselbe Handover, Abschnitt RS05.15 vom 01.12.2026:
  - erneuter echter DEV-Previewlauf als Vereinsadmin im passenden Vereins-/Teamkontext nach Deployment V6;
  - „Vorschau vollständig – keine Änderungen ausgeführt“;
  - 655 KEEP, 2 Konflikte, 677 Never-delete, `write_count=0`.
- `supabase/functions/create-backup-package/index.ts` enthält bereits die serverseitigen Scope-Zweige:
  - `club`: `can_manage_club_context(scope_id)`, serverseitig ermittelte Teams über `teams.club_id`, optional ausdrücklich ausgewählte `team_ids`, die erneut gegen genau diesen Verein geprüft werden;
  - `team`: bestehende Teamadmin-Prüfung;
  - `platform`: globaler Superadmin-Nachweis.
  Der Export erzeugt die Datenabfragen anschließend ausschließlich über die serverseitig ermittelten Team-IDs.
- Die bestehende Restore-Preview-Integration (RS04) enthält den Vereinsadmin-Fallback über `can_manage_club_context` plus serverseitigen Nachweis der Team-/Vereinszugehörigkeit, bevor privilegierte Ziel-Reads erfolgen.

### 20.2 Verbindliche Auswirkung auf den neuen Apply-Pfad

- Das bestehende Vereinsadmin-Verhalten ist **Bestandsschutz / bereits bestätigtes Produktverhalten**, keine neue Funktion.
- Die zukünftige Apply-RPC muss dieselbe fachliche Scope-Berechtigung abbilden: Vereinsadmin im bestätigten eigenen Vereinskontext darf ein oder mehrere ausdrücklich ausgewählte Teams dieses Vereins sichern/wiederherstellen.
- Die Prüfung muss in der Apply-RPC erneut serverseitig erfolgen. Ein UI-/Edge-Function-Check allein reicht nicht.
- Diese Restore-spezifische Berechtigung darf nicht durch eine globale Erweiterung von `is_team_admin(team_id)` umgesetzt werden und verleiht keine allgemeinen Teamverwaltungsrechte.
- Bereits bestätigte Backup- und Preview-Fälle müssen als Regressionstests erhalten bleiben. Die vorhandenen DEV-Preview-Nachweise sind keine Apply-/Restore-Write-Nachweise.

### 20.3 Korrigierte Statusbewertung

| Funktion | Status |
|---|---|
| Vereinsadmin kann eigenes Vereinsbackup erstellen | Bereits implementiert im Exportpfad |
| Vereinsadmin kann im eigenen Vereinskontext ausgewählte Mannschaft(en) sichern | Bereits implementiert und durch Scope-Contract/Exportlogik abgedeckt |
| Vereinsadmin kann Mannschaftsbackup im eigenen Kontext prüfen | In DEV praktisch bestätigt (RS04, RS05.15) |
| Vereinsadmin kann echten Restore/Apply ausführen | Noch nicht implementiert; keine Apply-RPC vorhanden |
| Apply-RPC erhält dieselbe Vereinsadmin-Team-Scope-Berechtigung | Verbindliche Implementierungsanforderung und Regressionstest |

Damit wird die frühere Formulierung in RS05.29 „zusätzliche Berechtigung“ präzisiert: **Sie ist keine neue Berechtigung, sondern die bereits vorhandene und bestätigte Berechtigung, die der neue Apply-Pfad übernehmen muss.**

Keine SQL-/DDL-/DML-Ausführung, keine DB-/Storage-Writes, kein Deploy, kein Apply/Restore und keine PROD-Änderung in RS05.30.
