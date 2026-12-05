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


## 8. Technische Trigger- und Audit-Prüfung – erster Befund (05.12.2026)

Die Migrationen auf `develop` zeigen, dass mehrere historische Datenbereiche nicht als gewöhnliche Tabellenzeilen importiert werden dürfen:

### 8.1 Trigger auf `matchday_players`

- `matchday_players` löst beim INSERT/UPDATE einen Trigger zur automatischen Erfüllung von Nominierungsvormerkungen aus (`epic23_fulfill_nomination_reminder`).
- Ein weiterer Trigger kann passende frühe Sperrausgleich-Vormerkungen automatisch stornieren (`e05_cancel_early_reset_on_nomination`).
- Ein DELETE kann eine erfüllte Nominierungsvormerkung wieder öffnen (`epic23_reopen_nomination_reminder_on_delete`).
- Zusätzlich existiert ein Sperren-Nominierungs-Guard (`prevent_suspended_matchday_nomination`).

**Konsequenz:** Ein Restore-INSERT in `matchday_players` könnte aktuelle Prozesszustände verändern und neue Audit-Einträge auslösen. Historische Nominierungen müssen daher über einen ausdrücklich triggerbewussten Importpfad behandelt werden. Die normale Anwendungslogik darf nicht unkontrolliert erneut ausgeführt werden.

### 8.2 Trigger auf `matchdays`

- Änderungen am Spieltagsstatus lösen `e05_reconcile_early_resets_on_matchday_status` aus.
- Bei Status `done` werden passende offene frühe Sperrausgleich-Vormerkungen als angewendet markiert.
- Bei Status `cancelled` werden sie storniert.

**Konsequenz:** Der bisherige Schutz, `matchdays.status` bei Updates nicht zu übernehmen, ist fachlich wichtig. Ein Restore darf historische Spieltagsstatus nicht durch gewöhnliche Updates nachträglich als neue Statuswechsel behandeln.

### 8.3 Trigger und automatische Erzeugung von Sperren

Die Funktion `award_training_behavior_event` erzeugt zu einem neuen Verhaltensereignis automatisch:
- bei Rot eine rote Sperre,
- bei der fünften relevanten aktiven gelben Karte eine gelbe Sperre.

Sie schreibt außerdem in `training_behavior_event_audit` und bei Sperrauslösung in `training_suspensions` sowie `training_suspension_audit`.

**Konsequenz:** Ein Restore von `training_behavior_events` darf nicht einfach die normale Award-RPC aufrufen. Sonst könnten historische Sperren neu erzeugt oder doppelt erzeugt werden. Ereignisse und bestehende Sperrzustände müssen gemeinsam betrachtet und kontrolliert importiert werden.

### 8.4 Audit-Tabellen fehlen im aktuellen Exportumfang

Die geprüfte Exportliste der 25 DB-Tabellen enthält nicht die folgenden Audit-Tabellen:
- `training_behavior_event_audit`
- `training_suspension_audit`
- `matchday_early_suspension_reset_audit`
- `matchday_nomination_reminder_audit)

Diese Tabellen sind append-only bzw. gegen UPDATE/DELETE/TRUNCATE geschützt. Sie enthalten die nachvollziehbare Entstehungs- und Änderungshistorie der Ereignisse, Sperren, Resets und Vormerkungen.

**Wichtige Einschränkung:** Die aktuelle Empfehlungsberechnung liest die aktiven Ereigniszeilen und offenen Sperren direkt, nicht die Audit-Tabellen. Fehlende Audit-Daten müssen daher nicht automatisch den aktuellen Score verändern; sie bedeuten aber einen Verlust der vollständigen fachlichen Änderungshistorie und erschweren die Nachvollziehbarkeit und Prüfung eines wiederhergestellten Zustands.

Die Exportabdeckung muss deshalb ausdrücklich entscheiden, ob diese Audit-Historien in einem vollständigen Backup enthalten sein sollen. Falls ja, braucht es einen kontrollierten, append-only-kompatiblen Importmechanismus, der bestehende Audit-Schutzmechanismen nicht pauschal deaktiviert und keine falschen Akteure erfindet.

### 8.5 Actor-Referenzen

Die Sperr-, Reset- und Reminder-Datensätze enthalten teilweise UUID-Referenzen auf `auth.users` sowie Profilnamen-Snapshots. Benutzeridentitäten und Profile dürfen nicht aus einem Teambackup neu angelegt werden. Vorläufige Regel:
- vorhandene Actor-UUIDs nur übernehmen, wenn sie im Zielsystem gültig und zulässig sind;
- bei fehlenden Actor-Konten die Snapshot-/NULL-Semantik anhand der konkreten Tabellenregeln bewerten;
- keine fremden oder fehlenden Nutzer durch erfundene IDs ersetzen.

### 8.6 Konsequenz für die Restore-Architektur

Für die betroffenen Historientabellen ist ein eigener, kontrollierter Importpfad erforderlich. Er muss:
1. den Zielteam- und FK-Scope vor jedem Write erneut prüfen;
2. historische Zeilen von neu auszulösenden Geschäftsereignissen unterscheiden;
3. Triggerwirkungen gezielt verhindern oder kontrolliert neutralisieren, ohne allgemeine Sicherheits- und Audit-Trigger abzuschalten;
4. bestehende Audit-Einträge append-only und idempotent behandeln;
5. nach dem Import die fachlichen Zustände (aktive Ereignisse, Sperrstatus, Ausnahmen, Reset-Status, Reminder-Status) gegen den Backup-Snapshot abgleichen;
6. den gesamten Restore atomar ausführen und bei jedem Fehler vollständig zurückrollen.

**Status:** Quellcode-/Migrationsprüfung, kein Laufzeitnachweis der aktuell installierten DEV-Datenbank. Die tatsächliche Triggerdefinition in DEV muss vor einer späteren Implementierung read-only gegengeprüft werden.


## 9. Verbindliche Grundanforderung: vollständige historische Datenbasis

Der Backup- und Restore-Umfang ist **nicht** auf den aktuellen Berechnungszeitraum der Kaderempfehlung (derzeit rollierende 56 Tage) begrenzt.

### 9.1 Grundsatz

Ein vollständiges KADAssist-Backup muss die gesamte verfügbare, fachlich relevante Historie der Mannschaft enthalten – vom frühesten vorhandenen Datensatz bis zum Backup-Zeitpunkt. Dazu gehören insbesondere:
- sämtliche Trainings und die zugehörigen Anwesenheits-/Rückmeldedaten;
- sämtliche Spieltage, Nominierungen, tatsächlichen Einsätze und Spieltagsrückmeldungen;
- sämtliche Verhaltensereignisse, Karten, Sperren, Ausnahmen und Sperrausgleichs-/Reset-Vorgänge;
- sämtliche Nominierungsvormerkungen und deren Status;
- sämtliche gespeicherten Empfehlungsläufe und deren Spieler-Rangfolgen;
- erforderliche Saison-, Positions-, Spieler- und Konfigurationszuordnungen;
- fachlich relevante Audit-Historien, soweit sie für Nachvollziehbarkeit und vollständige Historienwiederherstellung benötigt werden.

### 9.2 Keine zeitliche Filterung anhand aktueller Produktlogik

Ein Zeitraumfilter wie „letzte 56 Tage“ darf ausschließlich in der jeweiligen Statistik- oder Empfehlungsberechnung angewendet werden. Er darf nicht:
- den Backup-Export beschneiden;
- den Restore-Import beschneiden;
- die Vorschau auf vermeintlich relevante historische Datensätze beschränken;
- ältere Datensätze pauschal als entbehrlich oder ausgeschlossen behandeln.

Falls ein Backup bewusst nur einen Teilzeitraum enthält, muss es ausdrücklich als Teilbackup gekennzeichnet werden. Ein Teilbackup darf nicht als vollständige Wiederherstellung der Mannschaftshistorie ausgewiesen werden.

### 9.3 Zukunftssicherheit und Reproduzierbarkeit

Die vollständige Historie soll spätere Änderungen ermöglichen, ohne dass ein erneuter Datenexport aus einer alten Umgebung nötig wird, zum Beispiel:
- Änderung des Empfehlungszeitraums oder der Gewichtung;
- neue Statistiken und Auswertungen über mehrere Saisons;
- Langzeitvergleiche und Spielerentwicklungsverläufe;
- neue Funktionen, die historische Trainings-, Spieltags- oder Disziplininformationen benötigen.

Zusätzlich soll ein Backup den fachlichen Stand zum Erstellungszeitpunkt reproduzierbar machen. Deshalb sind neben Ereigniszeilen auch relevante Zustände, Zuordnungen, Konfigurationen und – soweit verfügbar – die Audit-Historie zu sichern.

### 9.4 Abnahmekriterien für AP-BR02

Ein Backup/Restore gilt hinsichtlich Historie erst dann als vollständig, wenn:
1. der Export alle verfügbaren relevanten Datensätze unabhängig von ihrem Alter enthält;
2. keine implizite 56-Tage- oder sonstige aktuelle Produktlogik-Zeitgrenze im Export oder Restore greift;
3. die Vorschau die vollständigen Mengen je Tabelle ausweist und fehlende/teilweise Kategorien sichtbar kennzeichnet;
4. der Restore alle freigegebenen historischen Datensätze innerhalb des korrekten Team-/Saisonkontexts wiederherstellt;
5. nach dem Restore Langzeitstatistiken über den gesamten vorhandenen Zeitraum mit dem Backup-Snapshot abgeglichen werden können;
6. neue oder künftige Auswertungslogik aus denselben historischen Quelldaten berechnet werden kann;
7. Audit- und Actor-Einschränkungen transparent ausgewiesen werden, statt historische Daten stillschweigend wegzulassen.

**Wichtig:** „Vollständige historische Datenbasis“ bedeutet nicht, dass jede Tabelle unkontrolliert geschrieben werden darf. FK-, Team-Scope-, Trigger-, Actor-, Audit-, Idempotenz- und Transaktionsschutz bleiben zwingend. Für nicht sicher importierbare Datentypen muss ein sicherer, explizit dokumentierter Importpfad entwickelt werden; sie dürfen nicht aufgrund ihres Alters oder des aktuellen 56-Tage-Fensters ausgelassen werden.

### 9.5 Noch zu prüfende Exportlücken

Die bisherige Exportabdeckung nennt 25 fachliche DB-Tabellen. Die technische Prüfung hat zusätzlich Audit-Tabellen identifiziert, die derzeit nicht in dieser Liste enthalten sind. Der Backup-Export muss deshalb gegen das vollständige Schema und die fachlichen Datenabhängigkeiten geprüft werden, nicht nur gegen die bisherige 25-Tabellen-Liste. Außerdem ist zu verifizieren, ob alle Exportabfragen tatsächlich ohne Zeitfilter arbeiten und ob Pagination/Zeilenlimits große historische Datenbestände vollständig erfassen.

**Status:** Verbindliche fachliche Anforderung dokumentiert. Exportimplementierung, DEV-Datenbank und reale Backup-Pakete müssen separat darauf geprüft werden.


## 10. Prüfung der Exportimplementierung `create-backup-package` (05.12.2026)

Geprüfte Datei: `supabase/functions/create-backup-package/index.ts` auf `develop`.

### 10.1 Zeitliche Vollständigkeit

- In den geprüften Tabellenabfragen ist kein 56-Tage-, Saison- oder sonstiger Datumsfilter enthalten.
- Die Exportfunktion liest die ausgewählten Tabellen über `.range(offset, offset + 499)` in 500er-Seiten.
- Sie setzt die Abfrage fort, bis eine Seite weniger als 500 Zeilen enthält.
- Damit ist im Code ein Mechanismus vorhanden, der die übliche Supabase-Standardbegrenzung nicht als stilles 1.000-Zeilen-Limit wirken lassen soll.

**Befund:** Für die aktuell exportierten Tabellen ist keine zeitliche Beschränkung auf die letzten 56 Tage erkennbar. Die 56-Tage-Logik liegt in der Statistik-/Empfehlungsberechnung und nicht in dieser Exportfunktion.

### 10.2 Kritische Lücke: Audit-Tabellen fehlen im Export

Die aktuelle `TEAM_TABLES`-/Kategoriezuordnung exportiert unter anderem die fachlichen Tabellen `training_behavior_events`, `training_suspensions`, `training_suspension_exceptions`, `matchday_early_suspension_resets` und `matchday_nomination_reminders`.

Nicht in `TEAM_TABLES` und keiner `CATEGORY_TABLES`-Kategorie enthalten sind jedoch die bereits in den Migrationen gefundenen Audit-Tabellen:
- `training_behavior_event_audit`
- `training_suspension_audit`
- `matchday_early_suspension_reset_audit`
- `matchday_nomination_reminder_audit`

Die Saisonabschluss-Audit-Tabelle `team_season_closure_audit` ist dagegen enthalten.

**Auswirkung:** Ein Backup kann die aktuellen fachlichen Zustände dieser Bereiche enthalten, aber nicht deren vollständige Änderungs- und Entstehungshistorie. Die Eigenschaft `completeness.snapshot = true` besagt aktuell nur, dass die angefragten Snapshot-Abfragen erfolgreich abgeschlossen wurden; sie besagt nicht, dass alle fachlich relevanten Tabellen oder Audit-Tabellen im Paket enthalten sind.

### 10.3 Kategorien sind ausdrücklich auswählbar und können Teilmengen sein

Die Funktion verlangt eine explizite Kategorienliste und exportiert nur die ausgewählten Kategorien. Das ist für gezielte Backups legitim, bedeutet aber:
- ein Paket kann technisch erfolgreich erstellt werden, obwohl es nur ausgewählte Datenbereiche enthält;
- `completeness.snapshot = true` darf nicht als „vollständiges Mannschaftsbackup“ interpretiert werden;
- der Manifest-Eintrag `categories` muss bei Preview und Restore als Vollständigkeitsgrenze ausgewertet werden;
- ein Restore darf bei fehlenden Kategorien nicht stillschweigend den Eindruck einer vollständigen Wiederherstellung vermitteln.

### 10.4 Pagination und Integritätsprüfung

Positiv:
- Die Tabellenabfragen werden seitenweise durchgeführt.
- Für viele Kindtabellen werden Eltern-IDs aus bereits autorisierten Snapshot-Daten ermittelt.
- Die Funktion prüft mehrere Spieler-, Trainings-, Spieltags-, Empfehlungs- und Saisonreferenzen gegen den autorisierten Scope.
- Asset-Downloads haben explizite Mengen- und Größenlimits und führen bei Überschreitung zu einem Fehler, nicht zu einem erfolgreichen stillen Teilauszug.

Noch nicht bewiesen:
- Die tatsächliche Vollständigkeit bei sehr großen Tabellen wurde nicht mit mehr als 500 bzw. 1.000 Datensätzen praktisch getestet.
- Es gibt keine explizite Zeilenanzahl-/Checksumme je Tabelle im Manifest, mit der sich Export und spätere Wiederherstellung unabhängig abgleichen lassen.
- Der Code erzeugt keinen konsistenten transaktionalen Datenbank-Snapshot über alle nacheinander gelesenen Tabellen. Bei parallelen Änderungen während eines Exports könnten Tabellenstände aus leicht unterschiedlichen Zeitpunkten im Paket landen.
- Die Liste der exportierten Tabellen ist fest codiert. Neue fachliche Tabellen oder Audit-Tabellen werden nicht automatisch aufgenommen und könnten bei späteren Schemaerweiterungen unbemerkt fehlen.

### 10.5 Konsequenzen / erforderliche Folgearbeiten

1. Audit-Tabellen in den fachlichen Backup-Umfang aufnehmen oder begründet als separate, ausdrücklich nicht enthaltene Kategorie ausweisen.
2. Manifest-Vollständigkeit differenzieren: ausgewählte Kategorien vollständig gelesen ist nicht gleich vollständiges Mannschaftsbackup.
3. Pro Tabelle Zeilenanzahl und geeignete Integritätsinformationen (z. B. deterministische Inhaltsprüfsumme) erfassen.
4. Eine konsistente Snapshot-Strategie für parallel veränderte Daten festlegen.
5. Tests mit mehr als 500 und mehr als 1.000 historischen Datensätzen pro Tabelle durchführen.
6. Einen Schema-/Exportabdeckungs-Test etablieren, der neue fachliche Tabellen und Audit-Tabellen gegen die Exportliste meldet.
7. Die Restore-Vorschau muss fehlende Kategorien und fehlende Audit-Bereiche sichtbar ausweisen.

**Status:** Statische Quellcodeprüfung auf `develop`; keine Funktion ausgeführt, keine DEV-/PROD-Datenbank gelesen oder verändert, kein Edge-Function-Deploy.


## 11. Schema- und Exportabgleich – fachliche Tabellenabdeckung (05.12.2026)

### 11.1 Ergebnis der Gegenüberstellung

Die vorhandene read-only DEV-Schema-Inventur vom 21.11.2026 in `docs/AP_BR02_BACKUP_EXPORT_INVENTORY_REVIEW_2026-11-21.md` klassifiziert 25 fachliche Teamdaten-Tabellen. Diese 25 Tabellen stimmen mit den 25 Einträgen des aktuellen `TEAM_TABLES`-/`CATEGORY_TABLES`-Exportvertrags in `supabase/functions/create-backup-package/index.ts` überein.

**Damit ist im statischen Abgleich keine vollständige fachliche Teamdaten-Tabelle aus dem bisherigen 25-Tabellen-Katalog im Exportvertrag ausgelassen.** Insbesondere sind die Quelldaten für Trainingsanwesenheit, tatsächliche Spieltagseinsätze, Nominierungen, Verhaltensereignisse, Sperren, Ausnahmen, Reset-Vorgänge und Empfehlungshistorie als Exporttabellen vorgesehen.

Das ist eine Aussage über den Tabellenkatalog und die Code-Konfiguration, nicht über einen aktuell erfolgreich ausgeführten Live-Export. Es ist auch keine Aussage, dass jede Kategorie in jedem einzelnen Paket ausgewählt wird.

### 11.2 Nicht Bestandteil der 25 fachlichen Tabellen

Die bisherige DEV-Schema-Inventur unterscheidet zusätzlich:
- technische Audit-Tabellen: `training_behavior_event_audit`, `training_suspension_audit`, `matchday_early_suspension_reset_audit`, `matchday_nomination_reminder_audit`;
- Clubdaten/-konfiguration: `clubs`, `club_suspension_settings`;
- Identitäts-, Mitgliedschafts- und Berechtigungsdaten: `profiles`, `club_members`, `club_member_roles`, `global_user_roles`, `team_members`, `team_member_roles`, `team_role_change_log`, `user_club_context`, `user_team_context`.

Die Identitäts-/Rollen-/Kontexttabellen dürfen nicht als normale Team-Backup-Nutzdaten importiert werden. Clubdaten und Clubkonfiguration gehören nur in einen ausdrücklich gewählten und separat autorisierten Club-Backup-Scope.

### 11.3 Fachliche Historie versus technische Audit-Historie

Für die zukünftige Berechnung von Statistiken und Empfehlungen sind die fachlichen Ereignis- und Zustandstabellen entscheidend. Diese sind im 25-Tabellen-Katalog enthalten. Die technischen Audit-Tabellen sind davon zu unterscheiden:
- Sie sind nicht die primäre Quelle für die aktuelle Trainingsanwesenheits-, Einsatz- oder Empfehlungsauswertung.
- Sie dokumentieren, wer wann welchen fachlichen Zustand angelegt oder geändert hat.
- Ihr Fehlen verhindert nicht automatisch die Berechnung der aktuellen Statistiken aus den fachlichen Tabellen.
- Ihr Fehlen bedeutet aber, dass die vollständige Änderungs- und Entstehungshistorie nicht wiederhergestellt werden kann.

Da die verbindliche Anforderung eine langfristig vollständige historische Datenbasis und nachvollziehbare Backups verlangt, muss die Audit-Frage als eigener Backup-Bereich entschieden werden. Die Tabellen dürfen weder stillschweigend als „unwichtig“ verworfen noch ohne Konzept in einen Restore geschrieben werden. Insbesondere Append-only-Schutz, Actor-Referenzen und Datenschutz müssen berücksichtigt werden.

### 11.4 Noch offene Vollständigkeitsrisiken trotz vollständigem Tabellenkatalog

1. **Kategorieauswahl:** Die Exportfunktion erstellt nur die vom Benutzer ausdrücklich ausgewählten Kategorien. Ein Paket mit Teilkategorien ist ein Teilbackup, kein vollständiges Mannschaftsbackup.
2. **Feldvollständigkeit:** Die Inventur vom 21.11. dokumentiert konkrete fehlende Select-Felder (u. a. `trainings.season_id/created_at/updated_at`, `matchdays.season_id/created_at/updated_at`, `matchday_attendance.updated_at`, `training_responses.created_at`, Trainerzuordnungs-`created_at`, `positions.created_at`). Diese Abweichungen sind gegen den aktuellen Exportcode weiterhin zu korrigieren oder ausdrücklich zu begründen.
3. **Live-Schema:** Der Schema-Katalog stammt aus der read-only DEV-Prüfung vom 21.11.2026. Vor Freigabe ist er erneut gegen das aktuelle DEV-`information_schema` abzugleichen.
4. **Große Datenmengen:** Pagination ist im Code vorhanden, aber die vollständige Verarbeitung sehr großer historischer Tabellen wurde noch nicht praktisch nachgewiesen.
5. **Konsistenz:** Es fehlt ein transaktionskonsistenter Snapshot über alle Tabellen hinweg.
6. **Integritätsnachweis:** Das Manifest enthält noch keine unabhängigen Zeilenzahlen und Prüfsummen pro Tabelle.

### 11.5 Status

- [x] Statischer Vergleich des bisherigen 25-Tabellen-DEV-Inventars mit dem Exportvertrag.
- [x] Vier technische Audit-Tabellen als außerhalb des fachlichen 25-Tabellen-Katalogs liegend identifiziert.
- [x] Identitäts-/Rollen-/Kontextdaten von fachlichen Teamdaten getrennt.
- [ ] Aktuellen DEV-Schema-Katalog erneut read-only verifizieren.
- [ ] Feldlisten aller 25 Tabellen gegen das aktuelle Schema abgleichen und fehlende Felder dokumentieren.
- [ ] Vollständigkeitsregeln für Kategorien und Audit-Historien festlegen.
- [ ] Pagination, Konsistenz und Prüfsummen praktisch testen.

**Zwischenfazit:** Der aktuelle Code sieht alle 25 bisher inventarisierten fachlichen Teamdaten-Tabellen vor. Die offenen Probleme sind nicht ein fehlender kompletter Trainings- oder Spieltagsbereich, sondern die nicht exportierten technischen Audit-Historien, einzelne fehlende Felder, optionale Teilkategorien und noch nicht praktisch nachgewiesene Vollständigkeit des gesamten Snapshots. Die aktuelle DEV-Datenbank wurde in diesem Arbeitsschritt nicht live abgefragt.


## 12. Aktueller DEV-Schemaabgleich – Live-Metadaten (05.12.2026)

Quelle: Supabase DEV-Projekt `pzazqvvoruqnqhcorbwx`; `list_tables(verbose=true/false)` und read-only `information_schema.columns` für die 25 fachlichen Exporttabellen sowie die vier bekannten Audit-Tabellen. Es wurden keine fachlichen Datenzeilen gelesen oder verändert.

### 12.1 Aktueller Tabellenbestand

- Alle 25 fachlichen Teamdaten-Tabellen aus dem Exportvertrag sind im aktuellen DEV-Schema vorhanden.
- Alle vier bekannten Audit-Tabellen sind ebenfalls im aktuellen DEV-Schema vorhanden:
  - `training_behavior_event_audit`
  - `training_suspension_audit`
  - `matchday_early_suspension_reset_audit`
  - `matchday_nomination_reminder_audit`
- Daneben bestehen Club-, Profil-, Mitgliedschafts-, Rollen- und Kontexttabellen. Diese bleiben außerhalb eines gewöhnlichen Team-Backups und dürfen nicht als Restore-Berechtigungsquelle verwendet werden.
- `team_role_change_log` ist ein Rollen-/Mitgliedschaftsprotokoll und gehört nicht in einen Teamdaten-Restore.
- Die vier fachlichen Audit-Tabellen sind nicht bloß theoretische Tabellen: der aktuelle DEV-Katalog weist vorhandene Datensätze aus. Ihre fehlende Exportabdeckung ist daher eine reale Historienlücke, nicht nur eine vorsorgliche Schemafrage.

### 12.2 Feldabgleich: zwei bestätigte Select-Lücken

Der Vergleich aller aktuellen Spalten der 25 fachlichen Tabellen mit den `TEAM_TABLES`-Selects in `create-backup-package/index.ts` bestätigt zwei fehlende Felder:

| Tabelle | Aktuelles DEV-Feld | Export-Select | Befund |
|---|---|---|---|
| `training_trainers` | `created_at` | `training_id,user_id,present` | fehlt im Export |
| `matchday_trainers` | `created_at` | `matchday_id,user_id,present` | fehlt im Export |

Die zuvor vermuteten Feldlücken bei `trainings`, `matchdays`, `matchday_attendance`, `training_responses` und `positions` sind im aktuellen Exportcode inzwischen geschlossen: die entsprechenden Selects enthalten `season_id`, `created_at`, `updated_at` bzw. `updated_at`/`created_at` wie im aktuellen DEV-Schema vorhanden.

Für die restlichen fachlichen Tabellen stimmt die aktuelle Select-Liste mit den in DEV vorhandenen Spalten überein.

### 12.3 Audit-Felder und Actor-Semantik

Die vier Audit-Tabellen besitzen jeweils fachliche Referenzen und Actor-/Snapshot-Felder:
- `training_behavior_event_audit`: `event_id`, Aktion, alte/neue Werte, Grund, `changed_by`, `changed_by_snapshot`, `changed_at`.
- `training_suspension_audit`: `suspension_id`, optional `exception_id`, Aktion, alte/neue Werte, Grund, Actor und Zeitstempel.
- `matchday_early_suspension_reset_audit`: `reset_id`, Aktion, alte/neue Werte, Grund, Actor und Zeitstempel.
- `matchday_nomination_reminder_audit`: `reminder_id`, Aktion, alte/neue Werte, Grund, Actor und Zeitstempel.

Die Actor-UUIDs verweisen auf Auth-Benutzer. Die Snapshot-Namen sind für historische Lesbarkeit wichtig. Ein zukünftiger Export/Restore muss diese Historie daher so behandeln, dass Snapshot-Namen erhalten bleiben, aber keine Auth-Identitäten oder Profile erzeugt werden. Ob Audit-Actor-UUIDs beim Restore erhalten, neutralisiert oder nur als historische Referenz behandelt werden, ist noch separat zu spezifizieren.

### 12.4 Korrigierter Zwischenstand

- [x] Aktuellen DEV-Tabellenkatalog live read-only abgefragt.
- [x] Aktuelle Spalten der 25 fachlichen Exporttabellen live read-only abgefragt.
- [x] Vier bekannte Audit-Tabellen im aktuellen DEV-Schema bestätigt.
- [x] Zwei fehlende Exportfelder identifiziert: `training_trainers.created_at`, `matchday_trainers.created_at`.
- [x] Frühere Vermutungen zu fehlenden Zeit-/Saisonfeldern der Trainings-/Spieltagsdaten anhand des aktuellen Exportcodes korrigiert.
- [ ] Die zwei Select-Felder nach separater Freigabe ergänzen und mit Exporttests absichern.
- [ ] Vollständigkeits-/Kategorienachweis und transaktionskonsistenten Snapshot konzipieren.
- [ ] Audit-Tabellen als eigene vollständige historische Backup-Kategorie spezifizieren; keine pauschale Restore-Freigabe.
- [ ] Pagination mit mehr als 500/1.000 Datensätzen praktisch testen.

**Ergebnis:** Das aktuelle DEV-Schema und der 25-Tabellen-Exportvertrag sind weitgehend deckungsgleich. Zwei konkrete Feldlücken und vier nicht exportierte Audit-Tabellen bleiben. Keine Änderungen an DEV/PROD oder am Exportcode wurden vorgenommen.


## 13. Audit-Historien – Live-Abhängigkeits- und Schutzprüfung (05.12.2026)

Quelle: Supabase DEV `pzazqvvoruqnqhcorbwx`, ausschließlich SELECT auf `information_schema`, `pg_constraint`, `pg_trigger`, `pg_policy`, `information_schema.role_table_grants` sowie aggregierte Zuordnungs-/Integritätsabfragen. Keine Audit-Inhalte oder personenbezogenen Actor-Daten ausgegeben; keine Writes.

### 13.1 Exakte Bestands- und Zuordnungsprüfung

| Audit-Tabelle | Zeilen | Parent-Zuordnung | Verwaiste Parent-Referenzen |
|---|---:|---|---:|
| `training_behavior_event_audit` | 35 | `event_id → training_behavior_events.id` | 0 |
| `training_suspension_audit` | 46 | `suspension_id` und/oder `exception_id` | 0 |
| `matchday_early_suspension_reset_audit` | 16 | `reset_id → matchday_early_suspension_resets.id` | 0 |
| `matchday_nomination_reminder_audit` | 21 | `reminder_id → matchday_nomination_reminders.id` | 0 |
| **Gesamt** | **118** | | |

Spezialfall `training_suspension_audit`: 12 von 46 Zeilen haben `suspension_id IS NULL`, aber eine gültige `exception_id`. Das sind legitime `exception_granted`-/`exception_revoked`-Historieneinträge, keine verwaisten Datensätze. 34 Zeilen referenzieren einen Sperrvorgang. Es gibt keine Zeile ohne beide Parent-Referenzen und keine ungültige Exception-Referenz.

Teamzuordnung über Parent-Tabellen:
- `training_behavior_event_audit`: 32 Zeilen Team `4a8830e3-8852-4bb6-be22-279296d0a727`, weitere 2 und 1 Zeilen in zwei anderen Teams.
- `training_suspension_audit`: 33 Zeilen Team `4a8830e3-8852-4bb6-be22-279296d0a727`, 1 Zeile in einem weiteren Team; 12 Ausnahme-Auditzeilen sind ebenfalls über die jeweilige Ausnahme fachlich zuzuordnen.
- `matchday_early_suspension_reset_audit`: 16 Zeilen im Team `4a8830e3-8852-4bb6-be22-279296d0a727`.
- `matchday_nomination_reminder_audit`: 14, 4, 2 und 1 Zeilen über vier Teams verteilt.

Die Abfragen belegen, dass die Audit-Historie nicht auf eine einzelne Mannschaft begrenzt ist. Ein Team-Backup muss strikt über die Parent-Objekte und deren Teamzugehörigkeit scopen; ein Vereinsbackup muss die ausgewählten Mannschaften abdecken, ohne andere Teams einzuschließen.

### 13.2 Datenbank-Schutz und Leserechte

Alle vier Audit-Tabellen haben RLS aktiviert. Die SELECT-Policies leiten den Teamzugriff über die jeweilige Parent-Tabelle und prüfen `is_team_member(...)` oder `has_selected_team_context(...)`.

Die Audit-Tabellen sind append-only geschützt:
- `training_behavior_event_audit` und `training_suspension_audit`: Trigger blockieren UPDATE, DELETE und TRUNCATE.
- `matchday_early_suspension_reset_audit` und `matchday_nomination_reminder_audit`: Trigger blockieren UPDATE, DELETE und TRUNCATE auf Statement-Ebene.
- Die zugehörigen fachlichen RPCs/Trigger schreiben Audit-Einträge im Rahmen der kontrollierten Geschäftsoperationen.

Folgerung: Restore darf niemals bestehende Audit-Zeilen ändern oder löschen. Ein Import alter Historie müsste ausschließlich INSERT-only erfolgen und als gesonderter, eng begrenzter technischer Pfad umgesetzt werden. Er darf keine fachlichen RPCs zur erneuten Ausführung historischer Vorgänge aufrufen, weil dadurch neue Audit-Einträge und Zustandsübergänge ausgelöst werden könnten.

### 13.3 Kritischer Exporter-Befund: generische Parent-Auflösung reicht nicht

Der aktuelle `create-backup-package/index.ts`-Exporter ordnet Tabellen ohne `team_id` generisch einem Parent zu:
- `training_*` und `attendance` → `trainings`
- andere Tabellen → `matchdays`
- Sonderfall `matchday_recommendation_players` → `matchday_recommendation_runs`

Für die vier Audit-Tabellen wäre diese Ableitung falsch:
- `training_behavior_event_audit` muss über `training_behavior_events` auf Team/Scope aufgelöst werden.
- `training_suspension_audit` muss über `training_suspensions` und/oder `training_suspension_exceptions` auf Team/Scope aufgelöst werden.
- `matchday_early_suspension_reset_audit` muss über `matchday_early_suspension_resets` aufgelöst werden.
- `matchday_nomination_reminder_audit` muss über `matchday_nomination_reminders` aufgelöst werden.

Zusätzlich fehlen die vier Audit-Tabellen aktuell in `TEAM_TABLES` und `CATEGORY_TABLES`. Ein bloßes Anhängen der Tabellennamen wäre deshalb nicht ausreichend und könnte zu leeren oder falsch gefilterten Exporten führen.

### 13.4 Verbindliche Export-/Restore-Spezifikation

1. Audit-Tabellen als explizite Unterkategorie `audit_history` oder als verpflichtenden Teil der jeweiligen `discipline_history`-Kategorie aufnehmen. Empfehlung: eigene Kategorie `audit_history`, damit Vollständigkeit klar prüfbar ist.
2. Parent-Auflösung pro Audit-Tabelle explizit konfigurieren; keine generische Namensheuristik.
3. Team-Scope serverseitig über Parent-Objekte auflösen und bei jedem Join die ausgewählten Team-IDs validieren.
4. Bei `training_suspension_audit` beide Pfade abbilden: `suspension_id` und `exception_id`. Ausnahme-Auditzeilen dürfen nicht verworfen werden, nur weil `suspension_id` NULL ist.
5. Export-Felder vollständig aus dem DEV-Schema übernehmen, einschließlich Actor-UUIDs, Snapshot-Namen, Aktionen, alter/neuer Werte, Gründe und Zeitstempel.
6. Actor-UUIDs bleiben historische Referenzwerte. Kein Import in `auth.users`, `profiles`, `team_members`, `club_members` oder Rollen-Tabellen; keine Wiederherstellung von Berechtigungen.
7. Import ausschließlich INSERT-only in leere/missing Audit-Zielzeilen nach Prüfung der Parent- und Teamzugehörigkeit. Vorhandene Audit-Zeilen niemals überschreiben.
8. Audit-Import muss in derselben atomaren Restore-Transaktion wie die zugehörigen Parent-Datensätze erfolgen oder als klar definierte, abhängige Transaktionsphase mit vollständigem Rollback.
9. Audit-Zeilen dürfen keine fachlichen Trigger-/RPC-Übergänge auslösen. Trigger-Schutz nicht global deaktivieren. Ein kontrollierter Importpfad muss explizit und minimal autorisiert sein; das konkrete technische Design ist noch offen.
10. Preview muss fehlende Parent-Datensätze, fehlende Actor-Identitäten, doppelte Audit-IDs und nicht auflösbare Team-Scope-Beziehungen separat ausweisen. Actor-UUIDs allein sind kein Grund, historische Zeilen zu verwerfen.

### 13.5 Nächste Schritte (ohne Ausführung)

- [x] Parent-FKs und Delete-Regeln read-only ermittelt.
- [x] Append-only-Trigger, RLS-Policies und Rollenrechte read-only geprüft.
- [x] 118 Audit-Zeilen über Parent-Beziehungen gezählt und Team-Scope geprüft.
- [x] 12 legitime Ausnahme-Auditzeilen als Sonderfall identifiziert.
- [x] Falsche generische Parent-Auflösung des aktuellen Exporters für alle vier Audit-Tabellen identifiziert.
- [ ] Export-Spezifikation und Tests für die vier Audit-Tabellen implementieren – erst nach gesonderter Freigabe.
- [ ] Audit-Importkonzept mit unveränderlichen IDs und minimalem Insert-only-Pfad technisch entwerfen.
- [ ] Parent-/Child-Reihenfolge, doppelte IDs, Actor-Snapshot-Erhalt, Scope-Isolation und Rollback testen.
- [ ] Erst danach Audit-Tabellen in Restore-Planung aufnehmen; keine pauschale Freigabe aller Discipline-Tabellen.

**Sicherheitsstatus:** Keine Datenbankänderungen, keine SQL-Writes, keine Änderungen am Exporter oder Restore-Code, kein Deploy, kein Apply/Restore. DEV und PROD unverändert.


## 14. Export-Erweiterung – Implementierungsstand auf develop (05.12.2026)

### 14.1 Umgesetzte Änderungen

In `supabase/functions/create-backup-package/index.ts` wurde auf `develop` vorbereitet/implementiert:
- Kategorie `audit_history` in der erlaubten Kategorienliste und Kategoriezuordnung ergänzt.
- Alle vier Audit-Tabellen mit expliziten Select-Feldlisten aufgenommen.
- `training_trainers.created_at` und `matchday_trainers.created_at` in den Selects ergänzt.
- Parent-IDs werden ausschließlich über die autorisierten Team-IDs geladen.
- Audit-Daten werden pro Parent-Fremdschlüssel in Batches zu höchstens 200 IDs und je 500 Zeilen gelesen.
- Stabile Reihenfolge nach `changed_at`, danach `id`.
- Deduplizierung der `training_suspension_audit`-Zeilen, die sowohl über `suspension_id` als auch `exception_id` gefunden werden können.
- Beide gültigen Pfade werden berücksichtigt; Ausnahme-only-Zeilen mit NULL `suspension_id` bleiben enthalten.
- Scope-Validierung schlägt geschlossen fehl, wenn eine Parent-Referenz nicht zum autorisierten Team-Scope gehört.
- Snapshot-Version wurde zunächst auf 17 gesetzt, weil der Snapshot-Vertrag um eine zusätzliche Datenkategorie erweitert wurde.

Neue pure Hilfsfunktionen und Tests:
- `supabase/functions/create-backup-package/audit-export-contract.ts`
- `supabase/functions/create-backup-package/audit-export-contract_test.ts`

CI:
- Neuer Workflow `.github/workflows/ap-br02-backup-export-check.yml`.
- Run `47530797053` (Commit `b3e200942a473e64d4f6af1c31ca924c45180ff1`) erfolgreich: Deno-Typecheck und pure Audit-Scope-Tests bestanden.
- Ein anfänglicher Typecheck-Fehler wurde korrigiert; der nachfolgende Run ist erfolgreich.
- Deploy-DEV-Workflow `47530797099` lief erfolgreich, deployt jedoch nur die statische Web-App ins separate DEV-GitHub-Pages-Repository. Die Supabase Edge Function wurde dadurch **nicht** deployed.

### 14.2 Noch nicht freigegeben / Integrationsblocker

Die Restore-Preview auf `develop` kennt weiterhin nur die bisherigen Kategorien und Snapshot-Version 16:
- `CATEGORY_TABLES` in `supabase/functions/ap-br02-restore-preview/restore-planner.js` kennt `audit_history` noch nicht.
- `PREVIEW_SELECTS` und `PREVIEW_PARENT_REFS` enthalten die vier Audit-Tabellen noch nicht.
- Die Preview-Reihenfolge enthält sie noch nicht.
- `ap-br02-restore-preview/index.ts` übergibt aktuell `p_snapshot_version: 16`.
- Der Row-Plan blockiert alle Nicht-Core-Tabellen derzeit pauschal. Audit-Zeilen würden daher nicht wiederhergestellt, selbst wenn die Preview sie lesen könnte.
- Receipt Eligibility akzeptiert keine unerwartet geblockten Zeilen; die bekannte Ausschlusslogik muss explizit und getrennt von tatsächlicher Preview-Vollständigkeit modelliert werden.

**Folgerung:** Die Exportänderung ist noch nicht Ende-zu-Ende kompatibel. Ein Backup mit `audit_history` darf noch nicht praktisch erzeugt oder als vollständig wiederherstellbar dargestellt werden. Export- und Preview-Vertrag müssen gemeinsam versioniert und getestet werden. Der Snapshot-Version-Bump auf 17 ist vor Deploy mit dem Preview-/Receipt-Vertrag abzustimmen.

### 14.3 Status und Sicherheitsgrenze

- [x] Exporter-Erweiterung auf `develop` implementiert.
- [x] Pure Scope-Tests hinzugefügt.
- [x] Deno-Typecheck bestanden.
- [x] CI-Testlauf erfolgreich.
- [ ] Preview-Kategorie, SELECT-Allowlist, Parent-Closure und Preview-Reihenfolge ergänzen.
- [ ] Row-Plan für Audit-Historie als explizite, weiterhin nicht ausführbare Plan-Klasse abbilden.
- [ ] Receipt-Fingerprint und Eligibility mit bekannten Ausschlüssen koordinieren.
- [ ] Export-UI um Auswahl bzw. verpflichtende Einbeziehung der Audit-Historie ergänzen.
- [ ] Ende-zu-Ende-Test: Team-/Vereinsbackup, Team-Scope, Ausnahme-only-Auditzeilen, >500 Audit-Zeilen, vollständige Paket-/Preview-Übereinstimmung.
- [ ] Erst nach separater Freigabe Edge Function in DEV deployen und praktisch testen.

**Keine** Backup-Anfrage wurde ausgeführt; keine neue ZIP-Datei erstellt; keine Audit-Daten wurden geschrieben oder verändert. Keine Supabase-Edge-Function wurde deployed. Kein Apply/Restore. PROD unverändert.
