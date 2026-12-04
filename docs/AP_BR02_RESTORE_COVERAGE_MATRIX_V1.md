# AP-BR02 – Vollständige Restore-Coverage-Matrix V1

- Stand: 04.12.2026
- Branch: develop
- Grundlage: Exportvertrag `create-backup-package/index.ts`, Restore-Kernmatrix vom 30.11., Read-only-Mapping vom 25.11., FK-Scope-Closure, `restore-row-plan.js` und `restore-execution-contract.js`
- Zweck: Vollständige Abdeckung aller 25 exportierten DB-Tabellen; keine Freigabe zur Ausführung
- Sicherheitsgrenze dieses Arbeitsschritts: nur GitHub-Dateien gelesen und Dokumentation erstellt; keine SQL-/DB-/Storage-Writes, kein Deploy, kein Restore, PROD unverändert

## 1. Ergebnis

Der Exportvertrag enthält **25 Datenbanktabellen** in fünf Datenkategorien. `files_images` ist eine sechste Exportkategorie, enthält aber keine DB-Tabelle; sie transportiert Assets.

Der aktuelle Restore-V1-Zeilenplan berücksichtigt sechs Kernkandidaten:
- `positions`
- `players`
- `seasons`
- `training_series`
- `trainings`
- `matchdays`

Davon sind nicht alle uneingeschränkt freigegeben: `seasons` benötigt den Saison-Guard; die übrigen Tabellen benötigen weiterhin die spätere serverseitige FK-/Scope-/Payload-Prüfung. Das ist Planungsumfang, kein Write-Executor.

`teams` ist Kontext-only. Die übrigen 18 Tabellen sind im aktuellen V1-Zeilenplan außerhalb des Schreibumfangs. Assets sind separat und ebenfalls nicht wiederherstellbar.

## 2. Vollständige Export-Coverage

| # | Kategorie | Tabelle / Inhalt | Aktueller V1-Status | Grund / erforderliche nächste Behandlung |
|---:|---|---|---|---|
| 1 | team_core | `teams` | Kontext-only | Zielteam muss bereits existieren; niemals aus Backup anlegen oder aktualisieren |
| 2 | team_core | `positions` | Kernkandidat | INSERT möglich nach Scope-/Unique-Prüfung; UPDATE ausgeschlossen, da kein belastbarer `updated_at`-Marker |
| 3 | team_core | `players` | Kernkandidat | INSERT/UPDATE-Newer-wins gemäß Feld-Allowlist; `active` beim INSERT aus Snapshot erhalten, beim UPDATE geschützt; Fotos ausgeschlossen |
| 4 | team_core | `player_positions` | BLOCKED | Join-Tabelle außerhalb der sechs Kernkandidaten; zusammengesetzte Spieler-/Positions-FKs; separate Trigger-/FK-/Fachprüfung nötig |
| 5 | training | `training_series` | Kernkandidat | INSERT/UPDATE-Newer-wins; Datums-, Dauer- und Wochentagsvalidierung |
| 6 | training | `trainings` | Kernkandidat | INSERT/UPDATE-Newer-wins inkl. validiertem `status`; Saison- und Serien-FKs müssen zum Zielteam gehören |
| 7 | training | `attendance` | BLOCKED | Teilnahme-/Historienbezug; außerhalb des sechs-Tabellen-Zeilenplans |
| 8 | training | `training_players` | BLOCKED | Join-/Teilnahmebezug; Spieler- und Trainings-FKs; außerhalb V1 |
| 9 | training | `training_trainers` | BLOCKED | Actor-/Trainerreferenzen; keine Profile, Rollen oder Mitgliedschaften aus Backup anlegen |
| 10 | training | `training_responses` | BLOCKED | Antwort-/Teilnahmehistorie; Actor-/Spieler-/Trainingsbezüge gesondert prüfen |
| 11 | matchday | `matchdays` | Kernkandidat | INSERT/UPDATE-Newer-wins; Status beim INSERT aus Snapshot erhalten; Status-UPDATE ausgeschlossen wegen Early-Reset-Reconciliation-Trigger |
| 12 | matchday | `matchday_players` | BLOCKED | INSERT-Trigger lösen Sperren-/Erinnerungslogik aus; keine generische Importbehandlung |
| 13 | matchday | `matchday_attendance` | BLOCKED | Anwesenheits-/Spieltagshistorie; außerhalb des aktuellen sechs-Tabellen-Zeilenplans |
| 14 | matchday | `matchday_trainers` | BLOCKED | Actor-/Trainerreferenzen; keine Profile/Rollen/Mitgliedschaften importieren |
| 15 | matchday | `matchday_recommendation_runs` | BLOCKED | Empfehlungshistorie; referenzierte Runs/Ergebnisse und Seiteneffekte gesondert prüfen |
| 16 | matchday | `matchday_recommendation_players` | BLOCKED | Empfehlungskinddaten; Run- und Spieler-FKs müssen gemeinsam geprüft werden |
| 17 | season_history | `seasons` | Kernkandidat – Guard-pflichtig | Nur INSERT nach Saison-Konsistenzprüfung; keinerlei UPDATE; Audit-/Aktivstatus müssen zusammen betrachtet werden |
| 18 | season_history | `team_season_closure_audit` | BLOCKED | Append-only/geschützte Audit-Historie; V1 importiert keine Abschluss-Audits |
| 19 | discipline_history | `training_behavior_events` | BLOCKED | Disziplinhistorie; Actor-/Spieler-/Team-/Zeitbezüge und mögliche Seiteneffekte prüfen |
| 20 | discipline_history | `training_suspensions` | BLOCKED | Sperrenhistorie; Saison-/Spieler-/Teambezüge und fachliche Zustandsübergänge prüfen |
| 21 | discipline_history | `training_suspension_exceptions` | BLOCKED | Ausnahmehistorie; Sperren-/Spieler-/Actorbezüge prüfen |
| 22 | discipline_history | `matchday_early_suspension_resets` | BLOCKED | Frühzeitige Sperrenaufhebungen; eng mit Spieltagsstatus und Triggerlogik verbunden |
| 23 | discipline_history | `matchday_nomination_reminders` | BLOCKED | Erinnerungs-/Nominierungsprozess; Triggerwirkungen und Actorbezüge prüfen |
| 24 | discipline_history | `team_suspension_game_type_settings` | BLOCKED | Mannschaftsweite Regelkonfiguration; eigene fachliche Konflikt-/Versionsregeln erforderlich |
| 25 | discipline_history | `team_suspension_game_types` | BLOCKED | Mannschaftsweite Spielart-Konfiguration; eigene fachliche Konflikt-/Versionsregeln erforderlich |

### Assets – außerhalb der 25 Tabellen

| Exportkategorie | Inhalt | V1-Status |
|---|---|---|
| `files_images` | Spielerfotos (Storage und Legacy-inline), Profilbilder, Vereinswappen gemäß Asset-Manifest | BLOCKED / separater Asset-Restore erforderlich; kein Storage-Write im aktuellen Restore |

## 3. Abgleich der Implementierung

### 3.1 Zeilenplan

`src/backup/restore-row-plan.js` führt eine feste Kernmenge aus genau sechs Tabellen. Jede andere übergebene Tabelle wird mit `TABLE_NOT_IN_CORE_V1_WRITE_SCOPE` blockiert. Das erklärt den DEV-Test RS05.23: 72 KEEP-Zeilen innerhalb der Kernmenge und 604 BLOCKED-Zeilen außerhalb des V1-Zeilenplans.

### 3.2 Execution-Contract

`src/backup/restore-execution-contract.js` enthält zusätzliche Schutzlisten:
- `teams` ist Kontext-only.
- Eine explizite Blockliste schützt insbesondere Matchday-Player, Disziplin-/Auditdaten, Recommendation-Daten und Trainer-Teilnahmedaten.
- INSERT ist nur für `positions`, `players`, `seasons`, `training_series`, `trainings`, `matchdays` erlaubt.
- UPDATE-Felder sind separat allowlisted; `matchday_attendance.present` ist dort als Feld aufgeführt.

### 3.3 Festgestellte Abweichung – vor Executor-Implementierung bereinigen

Der Execution-Contract kennt `matchday_attendance.present` als UPDATE-Allowlist-Feld, während der aktuelle `restore-row-plan.js` die Tabelle vollständig außerhalb seiner sechs Kernkandidaten blockiert. Damit kann dieser UPDATE-Pfad über den aktuellen Zeilenplan nicht erreicht werden.

**Folge:** `matchday_attendance` bleibt in dieser Coverage-Matrix BLOCKED. Die zusätzliche Allowlist ist kein Beleg für eine nutzbare oder freigegebene Funktion. Vor dem Executor muss die Abweichung entweder entfernt oder durch eine ausdrücklich geprüfte Erweiterung des V1-Zeilenplans aufgelöst werden. Keine implizite Scope-Erweiterung.

### 3.4 Tabellenreihenfolge ist keine FK-Freigabe

Die Reihenfolge in `restore-execution-contract.js` dient laut Code nur der deterministischen Darstellung. Sie ist weder eine ausführbare DB-Reihenfolge noch ein Beleg vollständiger FK-/Trigger-Sicherheit. Die spätere RPC muss FK-Abhängigkeiten selbst serverseitig validieren und innerhalb einer atomaren Transaktion verarbeiten.

## 4. Bereits belegte Regeln, die erhalten bleiben

- Same-scope / dasselbe bestehende Zielteam; kein Team-/Vereins-Remapping.
- Merge / Never-delete; kein DELETE, TRUNCATE oder Full-Replacement.
- `team_id` muss exakt zum Zielteam passen.
- Elternreferenzen müssen im Backup oder im aktuellen Zielbestand auflösbar und demselben Zielteam zugeordnet sein.
- `teams` wird nicht importiert.
- Keine Profile, Auth-Identitäten, Rollen oder Mitgliedschaften aus Backup anlegen.
- `players.active` beim INSERT aus Snapshot übernehmen; bestehende Aktivität nicht ändern.
- `trainings.status` streng validieren und gemäß bestehender Mapping-Regel als Newer-wins-Feld behandeln.
- `matchdays.status` beim INSERT erhalten; nie im UPDATE ändern.
- `seasons` nur nach dem dokumentierten Saison-Guard einfügen; niemals aktualisieren.
- Trigger-/Audit-/Disziplin-/Empfehlungsdaten bleiben außerhalb V1, solange kein separater vollständiger Vertrag und Testnachweis vorliegt.
- Fotos/Assets bleiben außerhalb des DB-Restore-V1.

## 5. Was ist abgeschlossen – und was nicht?

| Bereich | Status |
|---|---|
| Exportumfang: 25 Tabellen + separate Asset-Kategorie ermittelt | Dokumentiert und gegen Exportcode abgeglichen |
| Kernumfang des aktuellen Row-Plans | Implementiert: sechs Tabellen |
| Nicht-Kern-Tabellen fail-closed im Row-Plan | Implementiert |
| Execution-Contract Schutzlisten und Feld-Allowlist | Implementiert als synthetischer Vertrag |
| Vollständige fachliche Write-Freigabe aller 25 Tabellen | Nicht vorhanden und nicht Ziel von Restore V1 |
| Echte Restore-RPC / atomarer DB-Executor | Nicht implementiert |
| Asset-Restore | Nicht implementiert |
| Apply-/Restore-Praxistest | Nicht durchgeführt |
| PROD-Restore | Nicht freigegeben und nicht durchgeführt |

## 6. Nächste Schritte – begrenzt und zielorientiert

1. **Matrix fachlich bestätigen:** V1 bleibt auf den sechs Kernkandidaten begrenzt; alle übrigen Tabellen und Assets bleiben ausdrücklich blockiert. Die Tabelle `matchday_attendance` bleibt bis zur Entscheidung über die Contract-Abweichung blockiert.
2. **Kernvertrag finalisieren:** Nur noch konkrete offene Feld-/FK-/Guard-Regeln der sechs Kernkandidaten gegen Snapshot v16 und DEV-Schema prüfen. Bereits dokumentierte Regeln nicht erneut diskutieren.
3. **RPC-/Executor-Spezifikation abschließen:** Actor-/Scope-Gate, serverseitige Neuvalidierung, FK-Closure, Fingerprint/Preview-Bindung, Idempotenz und atomarer Rollback als ein zusammenhängender Ablauf.
4. **Separate Freigabe einholen, bevor SQL/RPC oder DB-Schema geschrieben wird.**
5. Danach DEV-Implementierung, automatisierte Negativ-/Rollback-Tests und praktischer DEV-Restore. Erst nach dokumentierter Abnahme separate PROD-Freigabe.

Definition of Done bleibt: Backup erstellen, Paket auswählen, Vorschau sehen, ausdrücklich bestätigen, fehlende zulässige Daten wiederherstellen, Daten nach Reload prüfen, denselben Restore ohne Duplikate wiederholen und einen absichtlich ausgelösten Fehler mit vollständigem Rollback nachweisen.

## 7. Quellen

- `supabase/functions/create-backup-package/index.ts` – aktive Exportkategorien und Tabellenumfang
- `docs/AP_BR02_RESTORE_CORE_TABLE_MATRIX_V1.md` – DEV-Kernmatrix und Saisonregeln
- `docs/AP_BR02_RESTORE_MAPPING_READONLY_2026-11-25.md` – Feld-/Konflikt-/Scope-Mapping
- `docs/AP_BR02_RESTORE_FK_SCOPE_CLOSURE_V1.md` – FK- und Scope-Closure
- `src/backup/restore-row-plan.js` – sechs Tabellen im aktuellen Row-Plan
- `src/backup/restore-execution-contract.js` – synthetischer Execution-Contract und zusätzliche Allow-/Blocklisten
- `docs/AP_BR02_RESTORE_STATUS_HANDOFF_2026-11-28.md` – fortlaufendes Handover und RS05.23-Nachweis

