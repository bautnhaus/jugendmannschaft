# AP-BR02 – Restore-Kernmatrix V1 (DEV-Iststand)

- Stand: 30.11.2026
- Branch: develop
- Quelle: DEV-Projekt pzazqvvoruqnqhcorbwx (read-only Metadaten) und aktiver Export create-backup-package/index.ts
- Status: technische Prüfbasis, keine Schreibfreigabe
- Scope: genau ein bestehendes Zielteam; Merge / Never-delete
- Keine SQL-/DDL-/DML-Ausführung, keine Daten-/Storage-Writes

## 1. Ergebnis in Kürze

Die sechs Kernkandidaten sind hinsichtlich ihrer tatsächlichen Spalten, Defaults, Checks, FKs, bekannten Trigger und RLS-Policies erfasst. Eine generelle Tabellenfreigabe ist daraus noch nicht abzuleiten.

Vorläufige Einordnung:
- INSERT-Kandidaten nach finaler RPC-Prüfung: positions, players, seasons, training_series, trainings, matchdays.
- UPDATE: nur Newer-wins und nur bestehende Preview-Allowlist-Felder; zusätzliche Einschränkungen unten.
- Nie übernehmen: team_id aus fremdem Kontext, System-/Auditzeitstempel, geschützte Status-/Actor-/Asset-Felder.
- Nie löschen: kein DELETE/UPSERT mit implizitem Überschreiben.

Diese Einstufung ist keine Ausführungserlaubnis. Die spätere SECURITY DEFINER-RPC muss RLS nicht als einzige Sicherheitsgrenze ansehen und muss Team-Scope und FK-Eltern explizit prüfen.

## 2. Tabellenmatrix

### 2.1 positions

Exportfelder: id, team_id, name, sort_order, color, created_at.

DEV-Schema:
- PK: id.
- FK: team_id → teams.id ON DELETE CASCADE.
- Unique: (team_id, name).
- Pflicht: id, team_id, name, sort_order, created_at.
- Defaults: id=gen_random_uuid(), sort_order=0, created_at=now(), color='#6b7280'.
- Trigger: keiner.
- RLS: SELECT für Teammitglieder; INSERT/UPDATE nur is_team_admin(team_id) bzw. Superadmin im gewählten Teamkontext; DELETE-Policies existieren, Restore darf sie nicht nutzen.

Restore-Vorschlag:
- INSERT-Projektion: id, team_id, name, sort_order, color; created_at aus DB-Default. team_id muss exakt das Zielteam sein.
- UPDATE: **kein Newer-wins-Update**, da `positions` keinen belastbaren `updated_at`-Änderungsmarker besitzt. Bestehende Position behalten.
- Konflikt bei gleicher ID oder Unique-Kollision `(team_id,name)`: melden und behalten; nicht umbenennen oder überschreiben.
- Vorläufig: INSERT-Kandidat; UPDATE ausgeschlossen.

### 2.2 players

Exportfelder: id, team_id, name, first_name, last_name, birth_year, preferred_foot, level, photo_data, photo_path, notes, active, created_at, updated_at.

DEV-Schema:
- PK: id.
- FK: team_id → teams.id ON DELETE CASCADE.
- Pflicht: id, team_id, name, active, created_at, updated_at.
- Defaults: id=gen_random_uuid(), active=true, created_at/updated_at=now(), notes=''.
- Checks: Level in Einsteiger|Fortgeschritten|Stark|Profi; birth_year zwischen 1900 und aktuellem Jahr; preferred_foot in links|rechts|beidfüßig.
- Trigger: updated_at; team_id-Änderung wird abgewiesen; Änderung von active benötigt Teamadmin bzw. Superadmin im gewählten Teamkontext; DELETE-Trigger räumt Empfehlungsläufe auf (durch Never-delete nicht auszulösen).
- RLS: SELECT Teammitglied; INSERT/UPDATE Teammitglied-Policy plus Superadmin-Kontext-Policy; DELETE gesonderte Teamadmin-/Superadmin-Policies.

Restore-Vorschlag:
- INSERT-Projektion: id, team_id, name, first_name, last_name, birth_year, preferred_foot, level, notes. active bei INSERT nicht aus Backup übernehmen, DB-Default true; Zeitstempel nicht übernehmen. photo_data/photo_path ausgeschlossen.
- UPDATE-Newer: name, first_name, last_name, birth_year, preferred_foot, level, notes. Nie team_id, active, id, created_at, updated_at, photo_data, photo_path.
- Zusätzliche Validierung: birth_year darf nicht in der Zukunft liegen; Level/Fuß müssen exakte erlaubte Werte sein.
- Kritische fachliche Frage: Wenn Backup-Spieler active=false enthält und Zielspieler fehlt, würde INSERT mit Default true den Spieler reaktiv anlegen. Daher muss die RPC solche Zeilen BLOCKIEREN, bis entschieden ist, ob inaktive Spieler überhaupt importiert werden dürfen. Kein stiller Default.
- Vorläufig: INSERT bedingt, blockiere active=false; UPDATE-Kandidat nur Allowlist.

### 2.3 seasons

Exportfelder: id, team_id, name, start_date, end_date, is_active, created_at, updated_at.

DEV-Schema:
- PK: id.
- FK: team_id → teams.id ON DELETE CASCADE.
- Unique: (team_id, name).
- Pflicht: id, team_id, name, is_active, created_at, updated_at.
- Defaults: id=gen_random_uuid(), is_active=true, Zeitstempel now().
- Trigger: updated_at bei UPDATE.
- RLS: SELECT Teammitglied; INSERT/UPDATE Teamadmin; Superadmin im gewählten Teamkontext; DELETE-Policies vorhanden, werden nicht genutzt.

Restore-Vorschlag:
- INSERT-Projektion: id, team_id, name, start_date, end_date, is_active; Zeitstempel DB-default.
- UPDATE: vollständig gesperrt. Insbesondere `is_active` darf weder automatisch noch per generischem Newer-wins geändert werden.
- INSERT: nur nach der unten definierten Saison-Konsistenzprüfung. Unique-Kollision `(team_id,name)` muss unabhängig von ID erkannt werden.
- Eine Saison mit Abschluss-Audit muss `is_active=false` haben. Eine Saison mit `is_active=true` darf nicht eingefügt werden, wenn im Zielteam bereits eine aktive Saison existiert.
- Mehr als eine aktive Saison im Paket oder Zielbestand, widersprüchlicher Aktivstatus/Audit oder eine Abschluss-Audit-Zeile im Paket führt für die Saisonübernahme zu BLOCKED. Das Audit selbst bleibt in V1 nicht importierbar.
- Vorläufig: INSERT-Kandidat nur nach bestandener Saison-Konsistenzprüfung; UPDATE ausgeschlossen.

### 2.4 training_series

Exportfelder: id, team_id, start_date, end_date, start_time, duration_minutes, weekdays, location, name, created_at, updated_at.

DEV-Schema:
- PK: id.
- FK: team_id → teams.id ON DELETE CASCADE.
- Pflicht: id, team_id, start_date, end_date, start_time, duration_minutes, weekdays, created_at, updated_at.
- Defaults: id=gen_random_uuid(), Zeitstempel now().
- Checks: end_date >= start_date; duration_minutes > 0; weekdays nicht leer und ausschließlich 1–7.
- Trigger: keiner.
- RLS: SELECT/INSERT/UPDATE-Policies verwenden is_team_member(team_id); Superadmin-Kontext-Policies vorhanden; DELETE-Policies vorhanden, Restore nutzt sie nicht.

Restore-Vorschlag:
- INSERT-Projektion: id, team_id, start_date, end_date, start_time, duration_minutes, weekdays, location, name; Zeitstempel DB-default.
- UPDATE-Newer: start_date, end_date, start_time, duration_minutes, weekdays, location, name; ID/Team/Zeitstempel geschützt.
- RPC muss Array-Typ/Range sowie Datums- und Dauerchecks unabhängig validieren.
- Vorläufig: INSERT-/UPDATE-Kandidat nach vollständiger FK-/RLS-Prüfung.

### 2.5 trainings

Exportfelder: id, team_id, training_date, name, start_time, duration_minutes, location, status, note, series_id, overrides, season_id, created_at, updated_at.

DEV-Schema:
- PK: id.
- FKs: team_id → teams.id ON DELETE CASCADE; season_id → seasons.id ON DELETE SET NULL; series_id → training_series.id ON DELETE SET NULL.
- Pflicht: id, team_id, training_date, created_at, updated_at, status, overrides.
- Defaults: id=gen_random_uuid(), status='planned', overrides='{}', Zeitstempel now().
- Checks: Dauer NULL oder >0; Status nur planned|done|cancelled; overrides muss JSON-Objekt sein.
- Trigger: updated_at bei UPDATE.
- RLS: SELECT/INSERT/UPDATE verwenden is_team_member(team_id); zusätzliche SELECT-Policy für Vereinsadmins; Superadmin-Kontext-Policies; DELETE-Policies existieren, Restore nutzt sie nicht.

Restore-Vorschlag:
- INSERT-Projektion: id, team_id, training_date, name, start_time, duration_minutes, location, status, note, series_id, overrides, season_id; Zeitstempel DB-default.
- UPDATE-Newer: training_date, name, start_time, duration_minutes, location, note, series_id, overrides, season_id. status ist aus der bestehenden Preview-Allowlist ausgeschlossen und soll geschützt bleiben.
- FK-Auflösung: season_id muss auf eine Saison desselben Zielteams zeigen; series_id muss auf Trainingsserie desselben Zielteams zeigen. Wenn referenzierte Eltern fehlen oder nur wegen nicht ausgewählter Backup-Kategorie fehlen, BLOCKIEREN.
- Fachliche Frage: Ein INSERT mit status=done/cancelled könnte historische Zustände einführen; keine Trigger aktuell, aber Statuswirkung muss als bewusste Datenübernahme angezeigt werden. Für V1 konservativ nur planned importieren oder andere Status blockieren, bis explizit freigegeben.
- Vorläufig: INSERT bedingt, UPDATE-Kandidat ohne Status.

### 2.6 matchdays

Exportfelder: id, team_id, match_date, name, opponent, location, notes, kickoff_time, duration_minutes, game_type, status, season_id, created_at, updated_at.

DEV-Schema:
- PK: id.
- FKs: team_id → teams.id ON DELETE CASCADE; season_id → seasons.id ON DELETE SET NULL.
- Pflicht: id, team_id, match_date, created_at, updated_at; Status nullable, Default planned.
- Checks: Dauer NULL oder >0; Status NULL oder planned|done|cancelled.
- Trigger: updated_at bei UPDATE; AFTER UPDATE OF status reconciled offene Early-Suspension-Resets bei Wechsel zu done/cancelled. INSERT-Trigger nicht vorhanden.
- RLS: SELECT/INSERT/UPDATE für Teammitglieder; Superadmin-Kontext-Policies; DELETE-Policies existieren, Restore nutzt sie nicht.

Restore-Vorschlag:
- INSERT-Projektion: id, team_id, match_date, name, opponent, location, notes, kickoff_time, duration_minutes, game_type, season_id; status beim INSERT nicht aus Backup übernehmen, DB-Default planned; Zeitstempel DB-default.
- UPDATE-Newer: match_date, name, opponent, location, notes, kickoff_time, duration_minutes, game_type, season_id; niemals status, team_id, id, created_at, updated_at.
- Wenn Backup-Zeile status != planned enthält und Zielzeile fehlt, V1 BLOCKIEREN, statt sie still als geplanten Spieltag neu anzulegen.
- FK season_id muss zur selben Mannschaft gehören.
- Vorläufig: INSERT bedingt, UPDATE-Kandidat ohne Status.

## 3. Abhängigkeitsgraph (für INSERT-Reihenfolge)

Nur innerhalb der sechs Kernkandidaten:
1. Zielteam existiert bereits (Kontext-only).
2. positions, players, seasons, training_series hängen direkt am Zielteam und können nach Scope-Prüfung zuerst kommen.
3. trainings benötigt vorhandene seasons und/oder training_series, sofern IDs gesetzt sind.
4. matchdays benötigt vorhandene seasons, sofern season_id gesetzt ist.

player_positions ist nicht Teil dieser sechs Kandidaten und bleibt gesperrt. Kein anderer FK darf über die Zielteamgrenze zeigen.

## 4. RLS-/SECURITY DEFINER Konsequenz

- Die vorhandenen Policies sind permissive und nutzen je nach Tabelle is_team_member, is_team_admin oder has_selected_team_context; trainings hat zusätzlich eine Club-Admin-SELECT-Policy.
- Weil die geplante RPC SECURITY DEFINER sein soll, darf sie sich nicht auf diese Policies als alleinige Autorisierung verlassen. Sie muss Actor auth.uid(), Team-/Clubmitgliedschaft, gewählten Teamkontext und explizite Restore-Berechtigung selbst prüfen.
- Vor allem die permissiven is_team_member-Policies auf training_series und trainings sind keine ausreichende Schreibfreigabe für eine privilegierte Restore-RPC.
- Kein service_role-Bypass als normaler RPC-Aufruf.

## 5. Vorläufige V1-Allowlist (nicht final freigegeben)

| Tabelle | INSERT | UPDATE | Status / Blockierbedingung |
|---|---|---|---|
| positions | Kandidat | name, sort_order, color | Unique-Kollision (team_id,name) blockiert bis Konfliktentscheidung |
| players | Bedingt | Profilfelder ohne active | Backup active=false blockiert; Fotos ausgeschlossen |
| seasons | Bedingt nach Saison-Konsistenzprüfung | Nein | Keine Aktivstatus-Updates; höchstens eine aktive Saison; Audit muss zu is_active=false passen; Audit-Import selbst bleibt gesperrt |
| training_series | Kandidat | Serienfelder | Datums-/Dauer-/Wochentag-Checks |
| trainings | Bedingt | Inhaltsfelder ohne status | FK-Eltern prüfen; Status ungleich planned blockiert bei fehlendem Zielrecord |
| matchdays | Bedingt | Inhaltsfelder ohne status | FK-Eltern prüfen; Status ungleich planned blockiert bei fehlendem Zielrecord |
| teams | Nein | Nein | Kontext-only |
| files_images | Nein | Nein | Separater künftiger Asset-Restore |

Die Tabelle ist eine technische Vorschlagsmatrix, keine Berechtigung für tatsächliche Writes.

## 6. Offene Prüfpunkte vor RPC-SQL-Entwurf

1. RLS-Policy-Ausdrücke und Rollenfunktionen für alle sechs Tabellen im RPC-Kontext endgültig prüfen; insbesondere SECURITY DEFINER Owner-/RLS-Bypass und auth.uid()-Weitergabe.
2. Exakte INSERT-Feldprojektionen gegen Snapshot v16 und Preview-Parser testen; unbekannte/fehlende Felder fail-closed.
3. Verhalten für inaktive Spieler und historische done/cancelled Trainings/Spieltage fachlich festlegen.
4. Eindeutige Identitätsauflösung bei Unique-Kollisionen (Positions-/Saisonname) definieren, ohne UUIDs still umzuschreiben.
5. Tests für FK-Referenzen über nicht ausgewählte Kategorien, fremde Team-IDs, veraltete Preview und komplette Rollback-Semantik vorbereiten.

## 7. Prüfgrenze

Diese Matrix wurde aus DEV-Metadaten und Exportcode abgeleitet. Es wurden keine Fachdaten gelesen oder verändert. Keine SQL-Migration, kein RPC-Code, kein Edge-Deploy, kein Storage-Write, kein Restore und kein PROD-Deploy.


## 8. Abgleich mit dem verbindlichen Restore-Mapping vom 25.11.2026 (RS05.9)

Die erneute Prüfung von `docs/AP_BR02_RESTORE_MAPPING_READONLY_2026-11-25.md`, Abschnitt 8.2, korrigiert vier zu konservative bzw. widersprüchliche Annahmen dieser Matrix:

1. **positions:** Das Mapping schließt Newer-wins ausdrücklich aus, weil kein `updated_at` vorhanden ist. Vorhandene Position behalten; Unique-Konflikt melden. INSERT bleibt Kandidat.
2. **players.active:** Das Mapping sagt: `active` nicht restore-updaten, kein Deaktivieren/Reaktivieren bestehender Spieler. Beim INSERT muss der Backup-Snapshotwert erhalten bleiben; niemals den DB-Default `true` still verwenden. Damit ist `active=false` kein pauschaler Blocker für eine fehlende Spieler-ID.
3. **trainings.status:** Das Mapping führt `status` ausdrücklich als Update-Kandidat nach Newer-wins. Der vorhandene Trainings-Trigger ist nur der `updated_at`-Trigger; eine matchday-artige Sperren-Reconciliation ist hier nicht dokumentiert. Statuswerte müssen dennoch strikt validiert werden.
4. **matchdays.status:** Status-UPDATE bleibt gesperrt wegen des bestätigten Early-Reset-Reconciliation-Triggers. Beim INSERT soll der fachliche Snapshotstatus erhalten bleiben, nicht still auf `planned` normalisiert werden. Vor Apply bleibt zu prüfen, dass kein anderer Insert-Trigger/Constraint eine unerwartete Nebenwirkung auslöst.

**seasons.is_active:** Das Mapping vom 25.11. fordert vor Insert Prüfung auf mehrere aktive Saisonwerte und Saisonabschluss-Auditdaten. Es legt aber keine automatische Konfliktregel oder generische Newer-wins-Freigabe fest. Deshalb bleibt Saison-UPDATE vorerst gesperrt; Insert nur nach Prüfung der Aktivitäts-/Auditlage.

Diese Korrektur ersetzt die zuvor in Abschnitt 2/5 formulierten Annahmen zu diesen Feldern. Die FK-/Scope-Closure bleibt unverändert. Keine SQL-/DDL-/DML-Ausführung und keine Schreibfreigabe.


## 9. Saison-Konsistenzregel RS05.11 (30.11.2026)

### 9.1 Belegte fachliche Grundlage
Die vorhandene Migration `20261114220000_e05_prod_paket_07_controlled_season_closure.sql` definiert `close_team_season` wie folgt:
1. Nur eine aktuell aktive Saison kann abgeschlossen werden.
2. Offene Sperren dieser Saison werden auf `expired` gesetzt und in der Sperren-Audit-Historie protokolliert.
3. Die Saison wird auf `is_active=false` gesetzt.
4. Danach wird genau ein Datensatz in `team_season_closure_audit` angelegt.
5. Die Audit-Tabelle ist append-only; `season_id` ist UNIQUE und FK mit ON DELETE RESTRICT.

Daraus folgt: `is_active` und Abschluss-Audit bilden einen zusammengehörigen fachlichen Zustand. Ein Restore darf sie nicht unabhängig voneinander verändern.

### 9.2 Verbindliche V1-Preflight-Regeln für seasons
- **Keine UPDATE-Operationen** auf `seasons` in V1 – auch nicht für `name`, Datumsfelder oder `is_active`. Ein vorhandener Saison-Datensatz bleibt unverändert; abweichende Backup-Werte werden als Konflikt/KEEP CURRENT angezeigt.
- **INSERT einer inaktiven Saison:** nur zulässig, wenn im Backup kein Abschluss-Audit-Datensatz für diese Saison enthalten ist oder die Audit-Zeile nicht Teil des ausgewählten Pakets ist. Falls das Paket die zugehörige Abschluss-Audit-Zeile enthält, muss die Saisonübernahme für V1 blockieren, weil das Audit selbst nicht importiert wird und sonst die Abschluss-Historie unvollständig wäre.
- **INSERT einer aktiven Saison:** nur zulässig, wenn im Backup höchstens eine aktive Saison für das Zielteam enthalten ist, im aktuellen Zielbestand keine aktive Saison existiert und keine Abschluss-Audit-Zeile für diese Saison im Zielbestand existiert.
- **Audit-/Status-Widerspruch:** `is_active=true` bei vorhandenem Abschluss-Audit ist BLOCKED. `is_active=false` ohne Audit bleibt zulässig, weil das Schema/Altbestand diesen Zustand nicht ausschließt; keine Audit-Zeile wird erfunden.
- **Mehrfachaktivität:** Wenn Backup oder Zielbestand mehr als eine aktive Saison enthält, wird die Saisonübernahme vollständig blockiert. Keine automatische Deaktivierung einer bestehenden Saison und keine automatische Auswahl einer "richtigen" aktiven Saison.
- **Unique-Kollision `(team_id,name)`:** Konflikt melden; keine automatische Umbenennung. Eine gleiche ID mit abweichenden Werten bleibt ebenfalls unverändert.
- **Teilbackup ohne Kategorie `season_history`:** Es werden keine Saisons eingefügt. Trainings/Spieltage dürfen eine nicht mitgelieferte Saisonreferenz nur dann behalten, wenn die ID bereits im Zielteam existiert (FK-/Scope-Closure).
- **Nie** offene Sperren, Saisonabschluss-Audits oder Actor-Referenzen aus einer Saisonzeile ableiten. Die Disziplin-/Auditdaten bleiben separat gesperrt.

### 9.3 Konsequenz für die Vorschau
Die Vorschau soll pro Saison mindestens anzeigen:
- Backup-Status (aktiv/inaktiv)
- Zielbestand: Anzahl aktiver Saisons
- vorhandenes Abschluss-Audit (ja/nein; keine sensiblen Actor-Daten)
- Entscheidung: INSERT zulässig / unverändert behalten / Konflikt / BLOCKED
- verständlichen Grund, insbesondere "aktive Saison existiert bereits", "Abschluss-Audit nicht Bestandteil des Restore-V1" oder "Saisonstatus widerspricht Abschluss-Audit".

Diese Regeln sind eine konservative Restore-V1-Sicherheitsregel, keine Änderung der normalen Saisonverwaltung. Sie müssen als eigener Preflight-Guard serverseitig umgesetzt und synthetisch getestet werden. Bis dahin bleibt `seasons` ein bedingter INSERT-Kandidat, keine Apply-Freigabe.
