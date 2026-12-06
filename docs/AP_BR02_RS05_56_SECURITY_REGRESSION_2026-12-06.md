# AP-BR02 – RS05.56 Audit-Sicherheitsregression (06.12.2026)

- Branch: `develop`
- CI-Commit: `6e90e1db93ab59ef94ec8d2c3a56dcf42abc4cec`
- CI: [AP-BR02 Preview Handler Check – Run 47664180487](https://github.com/bautnhaus/jugendmannschaft/actions/runs/47664180487) – **SUCCESS**
- PROD: unverändert
- Supabase DEV-Daten: unverändert
- Kein Restore/Apply, keine SQL-/Schemaänderung, keine Storage-Schreiboperation.

## Ausgangslage

Die DEV-Paketabnahme vom 06.12.2026 bestätigte ein entschlüsseltes und lokal geprüftes Backup mit 29 Datentabellen, 5 Assets (465,7 KB) und 107 Audit-Datensätzen über die vier Audit-Tabellen. Die read-only Restore-Vorschau ergab 73 KEEP und 711 BLOCKED, ohne Konflikte, manuelle Prüfpositionen oder Löschungen.

## Automatisierte Regression

Erweitert wurde ausschließlich:

`supabase/functions/ap-br02-restore-preview/restore-audit-preview-contract_test.ts`

Commit: `6e90e1d`.

Zusätzliche Prüfungen:
1. Fremde Parent-Ancestry wird für jede der vier Audit-Tabellen abgewiesen.
2. Alle vier Audit-Tabellen bleiben im Row-Plan `BLOCKED`.
3. Für Audit-Zeilen entstehen keine INSERT- oder UPDATE-Vorschläge.
4. `deleteCount = 0` und `executionEnabled = false`.
5. Sowohl vollständige als auch blockierte Preview-Envelopes melden `write_count = 0`.

Der bereits bestehende Test zur Ausnahme-only-Verknüpfung von `training_suspension_audit` bleibt enthalten und erfolgreich.

## CI-Nachweis

Der Workflow führte Typecheck sowie die bestehenden Planner-, Execution-Contract-, Season-Guard-, Auth-, Audit-Scope-, Receipt- und statischen Migrationstests aus. Alle Schritte waren erfolgreich. Der neue Audit-Scope-Test lief ebenfalls mit SUCCESS.

## Noch ausstehender DEV-Browsernachweis

Die automatisierten Tests sind keine zusätzliche Live-Browserausführung. Im DEV-Frontend ist deshalb mit dem bestehenden, unveränderten Testbackup noch einmal die Restore-Vorschau zu starten und zu kontrollieren:

- Vorschau bleibt read-only und zeigt `write_count = 0`.
- `summary.deletes = 0`.
- Die vier Audit-Tabellen werden vollständig als BLOCKED angezeigt.
- Kein Apply/Restore wird gestartet; Ausführung bleibt deaktiviert.

Nach Bestätigung dieses Browserlaufs kann RS05.56 als vollständig abgenommen dokumentiert werden.

## Sicherheitsgrenze

Diese Stufe ergänzt nur synthetische Tests und Dokumentation. Es wurde kein Restore-Writer geändert oder aufgerufen, keine Datenbank-/Storage-Schreiboperation ausgeführt und kein PROD-Deployment vorgenommen.
