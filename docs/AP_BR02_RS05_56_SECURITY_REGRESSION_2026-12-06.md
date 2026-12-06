# AP-BR02 – RS05.56 Audit-Sicherheitsregression (06.12.2026)

- Branch: `develop`
- Test-Commit: `6e90e1db93ab59ef94ec8d2c3a56dcf42abc4cec`
- Dokumentations-Commit (CI-Nachweis): `e5fd4c888d440928205fd16e0326f9bbd0f008f4`
- CI: [AP-BR02 Preview Handler Check – Run 47664180487](https://github.com/bautnhaus/jugendmannschaft/actions/runs/47664180487) – **SUCCESS**
- PROD: unverändert
- Supabase DEV-Daten: unverändert
- Kein Restore/Apply, keine SQL-/Schemaänderung, keine Storage-Schreiboperation.

## Ausgangslage und DEV-Paketabnahme

Der Nutzer bestätigte am 06.12.2026 erneut die erfolgreiche Entschlüsselung und AP-BR02-Paketprüfung:
- 29 Datentabellen
- 5 Assets mit insgesamt 465,7 KB
- 107 Datensätze in den vier Audit-Tabellen
- Schema, ausgewählte Tabellen, Datensatz-IDs, interne Referenzen, ZIP-Einträge, Asset-Manifest und tatsächliche Asset-Bytegrößen geprüft.

Die anschließende read-only Restore-Vorschau war vollständig:
- 0 Ergänzen
- 0 Aktualisieren
- 73 Beibehalten
- 711 Blockiert
- 0 Konflikte
- 0 manuell zu prüfen
- 0 Löschungen vorgesehen.

Die 73 KEEP verteilen sich auf die sechs Core-V1-Tabellen: positions (4), players (25), training_series (8), trainings (21), matchdays (14), seasons (1).

## Audit-Tabellen – Browsernachweis

Alle vier Audit-Tabellen wurden in der Nutzer-Vorschau vollständig als BLOCKED ausgewiesen:

| Tabelle | Backup-Zeilen | Ergebnis |
|---|---:|---|
| `training_behavior_event_audit` | 32 | BLOCKED |
| `training_suspension_audit` | 45 | BLOCKED |
| `matchday_early_suspension_reset_audit` | 16 | BLOCKED |
| `matchday_nomination_reminder_audit` | 14 | BLOCKED |
| **Gesamt** | **107** | **BLOCKED** |

Die Vorschau zeigte ausdrücklich: „Vorschau vollständig – keine Änderungen ausgeführt“ und „Löschungen vorgesehen: 0“. Der Nutzer bestätigte, dass nichts wiederhergestellt wurde.

Hinweis zur Messbarkeit: Die vom Nutzer übermittelte Browserausgabe enthält kein separates technisches Feld `write_count`. Der Wert `write_count = 0` ist durch die automatisierten Contract-Tests abgesichert; im Browser-Praxistest sind read-only Status, null Änderungen und null Löschungen sichtbar bestätigt. Diese Nachweise werden nicht miteinander verwechselt.

## Automatisierte Regression

Erweitert wurde ausschließlich:
`supabase/functions/ap-br02-restore-preview/restore-audit-preview-contract_test.ts`

Test-Commit: `6e90e1d`.

Zusätzliche Prüfungen:
1. Fremde Parent-Ancestry wird für jede der vier Audit-Tabellen abgewiesen.
2. Alle vier Audit-Tabellen bleiben im Row-Plan `BLOCKED`.
3. Für Audit-Zeilen entstehen keine INSERT- oder UPDATE-Vorschläge.
4. `deleteCount = 0` und `executionEnabled = false`.
5. Sowohl vollständige als auch blockierte Preview-Envelopes melden `write_count = 0`.

Der bereits bestehende Test zur Ausnahme-only-Verknüpfung von `training_suspension_audit` bleibt enthalten und erfolgreich.

## CI-Nachweis

GitHub Actions Workflow [Run 47664180487](https://github.com/bautnhaus/jugendmannschaft/actions/runs/47664180487) auf Commit `6e90e1d`: **SUCCESS**. Typecheck sowie Planner-, Execution-Contract-, Season-Guard-, Auth-, Audit-Scope-, Receipt- und statische Migrationstests waren erfolgreich. Der neue Audit-Scope-Test lief ebenfalls erfolgreich.

## Abnahme RS05.56

**Status: PASS – automatisierte Sicherheitsregression und read-only DEV-Browserprüfung bestanden.**

Die Audit-Historie ist im Backup enthalten und wird in der Restore-Vorschau vollständig erkannt, bleibt aber außerhalb des Core-V1-Writer-Scopes. Der Restore-Writer wurde nicht geändert oder aufgerufen. Es fand kein Apply/Restore statt.

## Sicherheitsgrenze

Diese Stufe ergänzt ausschließlich synthetische Tests und Dokumentation. Es wurde keine Datenbank-/Storage-Schreiboperation ausgeführt, keine SQL-/Schemaänderung vorgenommen und kein PROD-Deployment durchgeführt. Restore-Apply bleibt eine getrennte, gesondert freizugebende spätere Stufe.
