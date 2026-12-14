# E24 Paket 4a – Wechsel im Backup

**Status:** 4a-1 (Lesen) in DEV ausgerollt am 14.12.2026 (Vorschau-Funktion Version 23, SUPA-2026-020, byte-gleich zurückgelesen). 4a-2 (Schreiben) offen. PROD: nicht ausgeführt.
**Bezug:** `docs/E24_TECHNIKKONZEPT_PAKET_4_BACKUP.md` §4a. Freigabe der Aufteilung durch den Product Owner am 14.12.2026.

## Warum zwei Schritte
„Backup prüfen“, die Vorschau der Wiederherstellung und die Datenbank nehmen heute nur Backups im Format 1 an und lehnen unbekannte Tabellen ab. Würde zuerst die Sicherung umgestellt, wären neue Backups weder prüfbar noch wiederherstellbar. Deshalb kommt zuerst das Lesen (4a-1), dann das Schreiben (4a-2). Dieselbe Reihenfolge gilt später für PROD.

## 4a-1 · Lesen (ohne SQL-Änderung)
- `src/backup/restore-planner.js` und die gleichlautende Kopie in `supabase/functions/ap-br02-restore-preview/` akzeptieren `format_version` 1 und 2.
- Nur in Format 2 und nur mit der Kategorie `team_core` dürfen zusätzlich `player_team_memberships` und `player_team_transfers` enthalten sein. In Format 1 oder in anderen Kategorien werden sie weiter abgelehnt.
- Geprüft werden:
  - Zeiträume: Schlüssel `id` eindeutig, Pflichtfelder, Mannschaft im Sicherungsumfang, Spieler im Backup enthalten, `valid_to` nach `valid_from`, `valid_to` und `end_reason` nur gemeinsam.
  - Wechsel: Schlüssel `id` eindeutig, Pflichtfelder, `kind` ist `transfer` oder `return`, abgebende **oder** aufnehmende Mannschaft im Sicherungsumfang. Verweise auf Spieler der anderen Mannschaft werden nicht gegen das Backup geprüft.
- Die beiden Tabellen werden **nicht** zur Wiederherstellung geplant (`tableNames` unverändert, neu `backupOnlyTableNames`). Die Übernahme folgt mit 4b-2 (W1–W3).
- Der Beleg in der Datenbank erhält weiter `package_version = 1`. Das beschreibt die angewendeten Wiederherstellungsregeln: Sie nutzen nur den Teil, den auch Format 1 enthält. Das Backup selbst ist über den Paket-Fingerabdruck vollständig gebunden. Die Umstellung des Belegs auf 2 gehört zur SQL-Änderung in 4b-2.
- „Backup prüfen“ (`index.html`) zeigt die Bereiche „Mannschaftszeiträume“ und „Mannschaftswechsel“ mit Anzahl sowie die Wechsel als „Name (A → B)“.
- Tests: `supabase/functions/ap-br02-restore-preview/restore-e24-backup-format2_test.ts` (7 Fälle), aufgenommen in `ap-br02-preview-handler-check.yml`. Alle 21 Schritte dieser CI lokal grün.
- Ausrollen: Edge Function `ap-br02-restore-preview` in DEV als Version 23 (SUPA-2026-020).

## 4a-2 · Schreiben (offen)
- `create-backup-package`: `team_core` um beide Tabellen erweitern, `format_version` und Kopfzeile `X-KADAssist-Backup-Format` auf 2.
- Erst ausrollen, wenn 4a-1 in DEV läuft.
