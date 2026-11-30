# AP-BR02 – FK- und Scope-Closure V1

- Stand: 30.11.2026
- Branch: develop
- DEV-Projekt: pzazqvvoruqnqhcorbwx
- Status: technische Spezifikation, keine Schreibfreigabe
- Nur read-only Metadaten und Code geprüft; keine Fachdaten gelesen oder verändert.

## 1. Ziel

Für den Restore in genau eine bestehende Mannschaft muss jede Backup-Zeile nachweislich zu genau dieser Mannschaft gehören. Fremde Team-IDs dürfen weder übernommen noch automatisch auf die Ziel-Team-ID umgeschrieben werden. Jede FK-Referenz muss auf einen Datensatz desselben Teams zeigen oder als ungelöst blockieren.

## 2. Tatsächliche FK-Kanten der sechs Kernkandidaten

Aus DEV pg_constraint:

| Kind | FK-Spalte | Eltern | Regel |
|---|---|---|---|
| positions | team_id | teams.id | ON DELETE CASCADE |
| players | team_id | teams.id | ON DELETE CASCADE |
| seasons | team_id | teams.id | ON DELETE CASCADE |
| training_series | team_id | teams.id | ON DELETE CASCADE |
| trainings | team_id | teams.id | ON DELETE CASCADE |
| trainings | season_id | seasons.id | ON DELETE SET NULL |
| trainings | series_id | training_series.id | ON DELETE SET NULL |
| matchdays | team_id | teams.id | ON DELETE CASCADE |
| matchdays | season_id | seasons.id | ON DELETE SET NULL |

Es gibt keine direkte FK-Constraint, die bei trainings/matchdays sicherstellt, dass season_id bzw. series_id zum selben team_id gehört. Das muss die Restore-RPC ausdrücklich prüfen.

## 3. Team-Scope-Regeln

Für jedes importierte Row-Objekt:
1. team_id muss exakt p_team_id entsprechen, wenn die Tabelle team_id besitzt.
2. team_id darf nicht aus dem Backup ungeprüft als Ziel-ID übernommen werden. Bei Team-Backup muss Manifest-Scope und Row-Team-ID konsistent sein; bei abweichender Team-ID BLOCKED.
3. Zielteam muss bereits existieren und Berechtigung/Kontext serverseitig bestätigt sein.
4. teams bleibt Kontext-only: Restore legt keine Mannschaft an und ändert keine Teamdaten.
5. IDs werden nicht remappt. Fremdteam-Datensätze werden nicht in das Zielteam kopiert.

## 4. FK-Auflösung je Datensatz

### trainings
- team_id → exakt ausgewähltes Zielteam.
- season_id NULL: zulässig.
- season_id gesetzt: Saison-ID muss entweder im selben Paket in seasons enthalten sein und dort team_id=p_team_id besitzen, oder bereits im Zielbestand als seasons.id mit team_id=p_team_id existieren.
- series_id NULL: zulässig.
- series_id gesetzt: Trainingsserie muss entweder im selben Paket in training_series enthalten sein und team_id=p_team_id besitzen, oder bereits im Zielbestand als training_series.id mit team_id=p_team_id existieren.
- Wenn ein Elternobjekt im Backup vorhanden ist, aber wegen Konflikt/Blockierung nicht angelegt wird, darf das Kind nicht trotzdem geschrieben werden, sofern der Eltern-Datensatz nicht bereits im Zielbestand existiert.
- Fehlt der Eltern-Datensatz im Backup und im Zielbestand, BLOCKED. Keine automatische NULL-Setzung, obwohl die DB-FK ON DELETE SET NULL verwendet; dieses Verhalten ist eine Löschregel und keine Restore-Heuristik.

### matchdays
- team_id → exakt ausgewähltes Zielteam.
- season_id NULL: zulässig.
- season_id gesetzt: Saison muss im Paket oder im Zielbestand existieren und demselben Zielteam angehören.
- Sonst BLOCKED; keine automatische NULL-Setzung.

### Direkte Teamtabellen
positions, players, seasons und training_series müssen team_id=p_team_id enthalten. Das Vorhandensein einer gleichnamigen Zeile in einem anderen Team genügt nicht als Referenz und darf nicht als Zielobjekt verwendet werden.

## 5. Kategorien und partielle Backups

Aktive Exportkategorien:
- team_core: positions, players, player_positions, teams
- training: training_series, trainings, attendance, training_players, training_trainers, training_responses
- matchday: matchdays, matchday_players, matchday_attendance, matchday_trainers, matchday_recommendation_runs, matchday_recommendation_players
- season_history: seasons, team_season_closure_audit
- discipline_history: Disziplin-/Sperrtabellen
- files_images: keine Tabellen; Asset-Export separat.

Für den V1-Kernrestore:
- positions/players benötigen team_core.
- seasons benötigt season_history.
- training_series/trainings benötigen training.
- matchdays benötigt matchday.
- trainings kann season_id auflösen, wenn seasons nicht im Paket enthalten ist, aber nur wenn die Saison bereits im Zielteam existiert.
- trainings kann series_id auflösen, wenn training_series im Paket nicht enthalten ist, aber nur wenn die Serie bereits im Zielteam existiert.
- matchdays kann season_id auflösen, wenn seasons nicht im Paket enthalten ist, aber nur wenn die Saison bereits im Zielteam existiert.
- Ein Backup mit Kindkategorie ohne benötigte Elternkategorie ist nicht pauschal ungültig; es ist nur dann ausführbar, wenn jede Referenz bereits im Zielteam auflösbar ist.
- Wenn Kategorie ausgewählt wurde, aber eine erwartete Tabelle im Paket fehlt oder strukturell unvollständig ist, PACKAGE_INVALID/BLOCKED. Nicht still als leere Tabelle interpretieren.
- Tabellen, die aktuell noch nicht für Restore freigegeben sind (player_positions, attendance, training_players etc.), werden unabhängig davon abgelehnt bzw. aus dem Apply-Scope ausgeschlossen; kein implizites Importieren aller Tabellen einer Exportkategorie.

## 6. Serverseitiger Ablauf vor dem ersten Write

1. JWT authentifizieren; Actor ausschließlich über auth.uid().
2. Zielteam und Berechtigung / gewählten Kontext prüfen.
3. Manifest-Version, Scope-Typ, scope_id und team_ids prüfen.
4. Paketkategorien auf feste serverseitige Restore-Tabellen-Allowlist abbilden.
5. Zeilen-Scope jeder Tabelle prüfen.
6. FK-Referenzen im Paketindex und Zielbestand auflösen; Ziel-Eltern immer auf team_id=p_team_id begrenzen.
7. Konflikt-/Unique-/Status-/Inaktivitätsregeln prüfen.
8. Preview-Fingerprint gegen Paket und aktuellen Zielbestand prüfen.
9. Erst wenn jede Zeile zulässig und jede Entscheidung aufgelöst ist, darf eine einzige atomare Transaktion schreiben.
10. Jede Abweichung blockiert den gesamten Restore; keine Teilübernahme.

## 7. Fail-closed Fehlercodes

- SCOPE_TEAM_MISMATCH
- FK_PARENT_MISSING
- FK_PARENT_WRONG_TEAM
- FK_PARENT_BLOCKED
- CATEGORY_PARENT_NOT_SELECTED
- PACKAGE_TABLE_MISSING
- PACKAGE_TABLE_INVALID
- RESTORE_TABLE_NOT_ALLOWED
- PREVIEW_STALE
- UNRESOLVED_CONFLICT

## 8. Noch offene fachliche Entscheidungen

Diese Spezifikation entscheidet ausdrücklich nicht:
- Ob inaktive Spieler in V1 importiert werden dürfen.
- Ob historische Trainings-/Spieltag-Status beim Restore neu angelegt werden dürfen.
- Wie Saisonaktivität bei Konflikten aufgelöst werden soll.
- Ob Backup-Pakete, die nur Teilkategorien enthalten, in der UI als „partieller Restore“ angeboten werden oder ob V1 eine feste Mindestkategorienkombination verlangt.

Diese Punkte müssen mit dem bestehenden Produkt-/Backup-Konzept abgeglichen werden, bevor SQL erstellt wird.

## 9. Prüfgrenze

Keine SQL-/DDL-/DML-Ausführung, keine Daten-/Storage-Writes, keine Migration, keine Edge-Function-Änderung oder Deploy, kein Restore, kein PROD-Deploy.
