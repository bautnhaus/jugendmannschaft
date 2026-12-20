# E21 / D07 – Paket L4a: Schreibschutz dreier Protokolle je Zeile statt je Anweisung

- **Status:** Lokal (PostgreSQL 16) grün; CI (PostgreSQL 17.6) grün (Lauf 50676217060). **In DEV seit 20.12.2026** (DB-MIG-2026-E21-L4a, Ledger `20261220203204`, Kontrolle bestanden). **In PROD seit 20.12.2026** (DB-MIG-2026-E21-L4-L4a-PROD, Ledger `20261220210806`).
- **Anlass:** Der erste echte L4-Lauf in DEV brach ab, ohne etwas zu löschen (DB-DEV-2026-12-20-06). Drei Protokolle haben einen Schreibschutz **je Anweisung**. Beim Löschen eines Kontos leert die Datenbank Verweise wie „abgeschlossen von“ mit einem UPDATE, auch wenn keine Zeile betroffen ist. Der Schutz bricht dann ab. Folge: **Es lässt sich derzeit kein Konto löschen.** (DB-READ-2026-12-20-09)
- **Ändert keine Daten.** Ändert nur drei Trigger; die Schutzfunktionen bleiben unverändert.

## Inhalt

| Tabelle | vorher | nachher |
|---|---|---|
| `team_season_closure_audit` | `…_no_mutation`: je Anweisung, Ändern/Löschen/Leeren | `…_no_update_delete`: je Zeile, Ändern/Löschen; `…_no_truncate`: je Anweisung, Leeren |
| `matchday_early_suspension_reset_audit` | dito | dito |
| `matchday_nomination_reminder_audit` | dito | dito |

So sind die Protokolle `training_suspension_audit`, `training_behavior_event_audit` und `player_team_transfers` schon gebaut.

**Wirkung:** Jede echte Änderung an einem Protokolleintrag bleibt verboten, ebenso das Leeren der Tabelle. Ein Konto, das in diesen Protokollen vorkommt, bleibt unlöschbar, weil sein Verweis geändert würde. Für L4 ist das eine Spur; für L7 muss es später entschieden werden. Ein Konto ohne solche Einträge lässt sich löschen.

## Dateien

| Datei | md5 |
|---|---|
| `migration_draft.sql` | `63a53478670925d4eb8bd709979ecfbd` |
| `rollback_draft.sql` | `dd3d2e804e103c12179df66a1a7fae79` |
| `test/bootstrap.sql`, `test/assertions.sql` | laufen in `docs/e21-loeschfristen/l4/test/run.sh` mit |

## Geprüft (isoliert, zusammen mit L4)

Ohne L4a bricht der echte L4-Lauf ab und löscht nichts (wie in DEV). Rückweg vor L4a abgelehnt; L4a ausgeführt; zweite Ausführung abgebrochen (Vorprüfung verlangt genau den DEV-Zustand); danach alle L4-Prüfungen grün. Trigger-Aufbau geprüft. Ändern, Löschen und Leeren bleiben verboten. Ein Konto mit Protokolleintrag bleibt unlöschbar, der Eintrag unverändert. Ein Konto ohne Spuren lässt sich löschen. Der Rückweg stellt den alten Zustand her; danach erneut ausführbar.

## Rückweg

`rollback_draft.sql` stellt den Schutz je Anweisung wieder her. Danach lässt sich wieder kein Konto löschen.
