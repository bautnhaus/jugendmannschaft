# AP-BR02 – Fachliche Datenabhängigkeiten für Statistiken und Kaderempfehlungen

- Stand: 05.12.2026
- Branch: `develop`
- Status: erste Codeprüfung abgeschlossen; technische Trigger-/FK-Prüfung folgt
- Sicherheitsgrenze: ausschließlich GitHub-Quellcode gelesen und diese Dokumentation ergänzt
- Keine SQL-/DB-/Storage-Writes, kein Deploy, kein Restore, PROD unverändert

## 1. Verbindliches fachliches Ziel

Ein Restore ist für KADAssist erst fachlich vollständig, wenn nach der Wiederherstellung die relevanten Statistiken, Historien und Kaderempfehlungen wieder korrekt berechnet bzw. angezeigt werden können. Die Daten dürfen nicht allein deshalb ausgeschlossen werden, weil sie außerhalb des bisherigen sechs Tabellen umfassenden Restore-V1-Kernplans liegen.

Diese Anforderung erweitert den Prüfauftrag, ist aber keine pauschale Write-Freigabe für Tabellen. Jede Tabelle benötigt weiterhin eine eigene Scope-, FK-, Trigger-, Actor-, Idempotenz- und Testbewertung.

## 2. Im Frontend-Code bestätigte Empfehlungslogik

Die aktuelle Empfehlungslogik in `index.html` verwendet folgende Daten:

### 2.1 Trainingsanwesenheit – Hauptfaktor

- `attendance`: tatsächliche Anwesenheit pro Training und Spieler (`present`).
- `trainings`: Trainingsdatum, Startzeit und Status; bestimmt, welche Trainings in die Statistik eingehen.
- `players.created_at`: Eintrittszeitpunkt des Spielers; Trainings vor dem Eintritt werden für diesen Spieler nicht als Fehltermine gewertet.

Der allgemeine Anwesenheitswert zählt vergangene, nicht abgesagte Trainings. Die Kaderempfehlung betrachtet zusätzlich ein rollierendes Zeitfenster von 56 Tagen.

### 2.2 Positive Ereignisse und gelbe Karten

- `training_behavior_events`: aktive Ereignisse je Spieler und Saison.
- `event_type=positive_star` fließt positiv in die Empfehlung ein.
- `event_type=yellow_card` führt zu einem Abzug; die Karten werden in Fünferzyklen ausgewertet.
- Rote Karten werden in der Ereignisübersicht gezählt, sind in der aktuell geprüften `recommendationScore`-Funktion aber kein eigener direkter Score-Faktor.

Der derzeitige Score-Code kombiniert:
- 70 % Anwesenheitsquote,
- bis zu 30 % positive Ereignisrate, abhängig von der Anzahl besuchter Trainings,
- einen Abzug abhängig von den relevanten gelben Karten.

Die genauen Berechnungsregeln sind im Quellcode in `recommendationAttendanceStats`, `recommendationEventStats` und `recommendationScore` hinterlegt. Bei einer späteren Änderung der Empfehlungslogik muss diese Restore-Abhängigkeit erneut geprüft werden.

### 2.3 Fairness und tatsächliche Einsätze

- `matchdays`: Datum und Anstoßzeit; definiert den betrachteten Zeitraum und die Spielberechtigung zum Ereigniszeitpunkt.
- `matchday_players`: nominierte Spieler sowie `played` (tatsächlicher Einsatz), `team_number` und `goalkeeper`.
- Die aktuelle Rangfolge verwendet tatsächliche Einsätze in den letzten 56 Tagen als Fairness-Kriterium bei eng beieinanderliegenden Scores.
- Frühere Nominierungen werden ebenfalls als Fairness-Kriterium berücksichtigt.

Damit sind `matchday_players` und `matchdays` nicht bloß optionale Spieltagsdetails: Sie beeinflussen die Reihenfolge der Kaderempfehlung.

### 2.4 Sperren und Ausnahmen

- `training_suspensions`: offene Sperren; gesperrte Spieler können aus der Empfehlung ausgeschlossen werden.
- `training_suspension_exceptions`: gültige Ausnahmen können eine Sperre für einen Spieltag aufheben.
- `matchday_early_suspension_resets`: vorzeitige Sperrausgleich-/Reset-Vorgänge und deren Status.
- `team_suspension_game_type_settings` und `team_suspension_game_types`: Mannschaftskonfiguration für die Sperrlogik.
- `matchday_nomination_reminders`: Vormerkungen, die nach dem Ausgangsspieltag die Priorisierung späterer Empfehlungen beeinflussen; die Oberfläche lädt sie über `get_matchday_nomination_reminders`.

Diese Tabellen müssen als zusammenhängender fachlicher Bereich bewertet werden. Nur die Sperrtabelle zu importieren, ohne Ausnahmen, Reset-Status oder die dazugehörige Konfiguration zu berücksichtigen, kann zu falscher Verfügbarkeit führen.

## 3. Weitere Daten für vollständige Teamfunktion

| Tabelle | Fachliche Bedeutung | Vorläufige Restore-Relevanz |
|---|---|---|
| `players` | Spieler-Stammdaten und Eintrittszeitpunkt | Unverzichtbar; Grundlage aller Spielerstatistiken |
| `positions` | Mannschaftspositionskatalog | Unverzichtbar für Positionsdarstellung |
| `player_positions` | Spieler-Positionszuordnungen | Unverzichtbar für korrekte Spielerprofile und Positionsauswertung |
| `training_series` | Trainingsserien | Erhält Trainingsplanung und Serienzuordnung |
| `trainings` | Trainingsereignisse und Status | Unverzichtbar für Anwesenheitsnenner und Verlauf |
| `attendance` | tatsächliche Trainingsanwesenheit | Unverzichtbar für Anwesenheitsstatistik und Empfehlungs-Hauptfaktor |
| `training_players` | Trainings-Spielerzuordnungen, Team-/Torwartzuordnung | Für Trainingsgruppen und Trainingsrollen relevant |
| `training_trainers` | Trainerzuordnungen und Anwesenheit | Für vollständige Trainingshistorie relevant; Actor-/Mitgliedschaftsreferenzen gesondert prüfen |
| `training_responses` | Zusagen, Absagen und offene Rückmeldungen | Für Rückmeldehistorie relevant; nicht mit tatsächlicher Anwesenheit verwechseln |
| `matchdays` | Spieltage | Unverzichtbar für Einsatz- und Fairness-Zeitfenster |
| `matchday_players` | Nominierung, Einsatz, Teamnummer, Torwartzuordnung | Unverzichtbar für Einsatz-/Fairnessstatistik |
| `matchday_attendance` | Rückmeldung/Anwesenheit am Spieltag | Für vollständige Spieltagsrückmeldehistorie relevant |
| `matchday_trainers` | Trainerzuordnungen am Spieltag | Für vollständige Spieltagshistorie relevant; Actor-Referenzen gesondert prüfen |
| `matchday_recommendation_runs` | gespeicherte Empfehlungsläufe | Erhält frühere Empfehlungshistorie |
| `matchday_recommendation_players` | Spieler und Rang eines Empfehlungslaufs | Erhält konkrete frühere Empfehlungsergebnisse |
| `seasons` | Saisonkontext | Für saisonbezogene Statistiken und Disziplinhistorie relevant |
| `team_season_closure_audit` | Saisonabschluss-Audit | Historisch relevant; append-only-/Audit-Schutz gesondert behandeln |
| `training_behavior_events` | positive Ereignisse und Karten | Unverzichtbar für aktuelle Ereignisstatistik und Score-Anteile |
| `training_suspensions` | Sperren | Unverzichtbar für Verfügbarkeits- und Empfehlungskorrektheit |
| `training_suspension_exceptions` | Sperrausnahmen | Unverzichtbar für korrekte Sperrentscheidung |
| `matchday_early_suspension_resets` | vorzeitige Sperr-Resets | Für korrekte Sperrhistorie und Statusauflösung relevant |
| `matchday_nomination_reminders` | Nominierungsvormerkungen | Unverzichtbar für die dokumentierte Priorisierung späterer Empfehlungen |
| `team_suspension_game_type_settings` | Sperrregel-Konfiguration | Für reproduzierbare Disziplinlogik relevant |
| `team_suspension_game_types` | konfigurierte Spielarten | Für reproduzierbare Disziplinlogik relevant |

## 4. Gesondert zu prüfen: Mannschaftseinstellung

Die aktuelle Oberfläche liest und speichert `teams.recommended_squad_size`. Diese Einstellung bestimmt, wie viele Spieler aus dem Ranking in die Empfehlung übernommen werden. Da `teams` im bisherigen Restore-Konzept ausdrücklich Kontext-only ist, muss geklärt werden, ob diese Einstellung als separat validiertes Team-Konfigurationsfeld sicher wiederhergestellt werden kann. Daraus folgt ausdrücklich keine Freigabe, die Teamzeile selbst anzulegen oder zu aktualisieren.

## 5. Vorläufige Priorisierung der Restore-Prüfung

1. **Empfehlungs-Kern:** `players`, `trainings`, `attendance`, `training_behavior_events`, `matchdays`, `matchday_players`.
2. **Korrekte Zuordnung und Verfügbarkeit:** `positions`, `player_positions`, `training_players`, `training_responses`, Sperren, Ausnahmen, Resets, Spielart-Konfiguration und Nominierungsvormerkungen.
3. **Vollständige Historie:** `matchday_attendance`, Trainerzuordnungen, gespeicherte Empfehlungsläufe/-spieler, Saison- und Abschlussdaten.
4. **Teamkonfiguration und Assets:** empfohlene Kadergröße als separat zu prüfendes Feld; Bilder/Dateien als eigener Restore-Bereich.

Die Priorisierung ist eine Reihenfolge für die Prüfung, keine Reihenfolge für ungesicherte Datenbank-INSERTs.

## 6. Noch offene technische Prüfung

Vor jeder späteren Write-Freigabe sind für jede Tabelle zu dokumentieren:

- Primärschlüssel, Unique Constraints und vollständige Foreign-Key-Abhängigkeiten.
- Team-/Vereins-Scope und Verhalten bei fehlenden Elternzeilen.
- Trigger, Triggerfunktionen und mögliche Seiteneffekte (insbesondere bei Spieltagsnominierungen, Sperren und Erinnerungen).
- Actor-/User-Referenzen: keine Auth-Identitäten, Profile, Rollen oder Mitgliedschaften aus einem Backup neu anlegen.
- Status-/Zeitstempel-/Audit-Semantik und Append-only-Regeln.
- Idempotenter Merge ohne Duplikate und ohne DELETE/Full-Replacement.
- Verhalten bei Teilbackups, fehlenden Kategorien und bereits vorhandenen Zieldaten.
- Automatisierte Positiv-, Negativ-, FK-, Trigger- und Rollback-Tests sowie ein praktischer DEV-Nachweis.

Zusätzlich ist die tatsächliche Datenbankimplementierung der RPCs `save_matchday_recommendation` und `get_matchday_nomination_reminders` sowie der Sperr-/Reset-Trigger zu prüfen. Die Frontend-Codeprüfung allein belegt nicht deren vollständige Datenabhängigkeiten.

## 7. Quellen und Prüfgrundlage

- `index.html` auf `develop`: `attendanceStats`, `recommendationAttendanceStats`, `recommendationEventStats`, `recommendationScore`, `actualAppearances`, `matchdayFairnessCompare`, `top16Ranking`, `loadPlayerEventStats`, Trainings-/Spieltagsdaten-Mapping.
- `docs/AP_BR02_RESTORE_COVERAGE_MATRIX_V1.md`: Exportabdeckung aller 25 DB-Tabellen und bestehende V1-Blockierungen.
- `docs/AP_BR02_RESTORE_CORE_TABLE_MATRIX_V1.md`: bisherige Schema-/FK-/Trigger-/RLS-Prüfung der sechs Kernkandidaten.
- `supabase/functions/create-backup-package/index.ts`: Exportumfang und Backup-Kategorien.

**Ergebnis:** Die bisherige Restore-V1-Abdeckung ist für die fachlich vollständige Wiederherstellung der KADAssist-Statistiken und Kaderempfehlungen nicht ausreichend. Der Prüfauftrag muss mindestens die in dieser Matrix aufgeführten Datenbereiche umfassen. Es wurde keine Tabelle freigegeben und keine Datenbankänderung vorgenommen.
