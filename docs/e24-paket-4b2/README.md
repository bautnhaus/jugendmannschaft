# E24 Paket 4b-2 – Wechselprotokoll und Mannschaftszeiträume bei der Wiederherstellung

**Status:** In DEV am 14.12.2026: Datenbank-Migration (Ledger `20261214205952`, DB-MIG-2026-E24-4B2) und Edge Function `ap-br02-restore-preview` Version 24 (SUPA-2026-022); am 15.12.2026 Edge Function `create-backup-package` Version 9 (SUPA-2026-023), alle zurückgelesen. PROD: nicht ausgeführt.
**Grundlage:** `docs/E24_TECHNIKKONZEPT_PAKET_4_BACKUP.md` (Regeln W1–W3, W5). Entscheidung des Product Owners vom 14.12.2026: Spieler im Wechselprotokoll werden über ihre UUID erkannt, nicht über den Namen („UUID-Kopie“).

## Problem
1. **W1:** Fehlt ein Wechsel im Protokoll, kommt er mit der Wiederherstellung nicht zurück.
2. **W2/W3:** Ein gelöschter Spieler, der laut Protokoll die Mannschaft verlassen hat, kommt heute als **aktiver** Spieler zurück. Er bekommt einen offenen Zeitraum ab heute. Er würde dann wieder in Nominierungen und Anwesenheit auftauchen.
3. **Erkennung:** Wird ein Spieler gelöscht, setzt die Datenbank `from_player_id` bzw. `to_player_id` im Protokoll auf leer. Danach weiß niemand mehr, welcher Spieler gewechselt hat.
4. **W5:** Ein altes Backup (Format 1) enthält gar keine Wechsel. Darauf soll ein Hinweis aufmerksam machen.

## Änderung

| Teil | Datei | Inhalt |
|---|---|---|
| Datenbank | `migration_draft.sql` | Zwei neue Spalten `from_player_id_snapshot` und `to_player_id_snapshot` in `player_team_transfers`. Sie werden bei jedem neuen Wechsel automatisch gefüllt und bleiben nach dem Löschen des Spielers erhalten. Vorhandene Wechsel werden einmalig nachgetragen. Dazu wird die Ausführungsfunktion erweitert (siehe unten). |
| Vorschau-Planung | `supabase/functions/ap-br02-restore-preview/restore-row-plan.js` (Kopie `src/backup/restore-row-plan.js`, byte-gleich) | Neue Funktion `planTransferHistory`: fehlende Wechsel ergänzen (W1), Zeiträume für ergänzte Spieler übernehmen (W2), Spieler nach Wechsel inaktiv ergänzen und Zeitraum am Wechseltag schließen (W3), Hinweis bei Format 1 (W5). |
| Vorschau-Daten | `supabase/functions/ap-br02-restore-preview/index.ts` | Liest die Wechsel der Mannschaft (nur wenn Spieler wiederhergestellt werden) und übergibt das Backup-Format an Planung und Quittung. |
| Prüfregeln (JS-Spiegel) | `restore-apply-contract.ts` | Gleiche Regeln wie die Datenbank für `player_team_memberships` und `player_team_transfers`. |
| Backup | `supabase/functions/create-backup-package/transfer-export-contract.ts` | Das Backup enthält jetzt auch die beiden Kopie-Spalten. **Erst nach der Datenbank-Migration deployen.** |
| Anzeige | `src/backup/restore-review-model.js`, `index.html` | Neue Bereiche „Mannschaftswechsel“ und „Mannschaftszeiträume“, Symbol `sync_alt`. Neuer Hinweiskasten „Mannschaftswechsel“ in der Vorschau. |

**Die Ergänzungen der Datenbank-Funktion `ap_br02_private.apply_restore_preview_receipt_v1`:**
1. **Format 2 erlaubt:** Quittungen dürfen Format 1 oder 2 haben (bisher nur 1). Das gilt für `issue_restore_preview_receipt_v2` und die Prüfregel der Tabelle `restore_receipts`.
2. **Zeiträume (`replace_initial`):** Nur für einen Spieler, der in diesem Plan neu ergänzt wird. Die Datenbank legt dafür automatisch einen offenen Anfangszeitraum an. Genau dieser wird ersetzt. Die neuen Zeiträume dürfen sich nicht überschneiden und müssen zur Mannschaft gehören. Sonst Abbruch mit `RESTORE_APPLY_MEMBERSHIP_INVALID`.
3. **Wechsel:** Nur bei Format 2. Ein fehlender Wechsel wird nur eingefügt, wenn Du ihn in der Vorschau bestätigt hast. Er überschreibt nie einen vorhandenen. Verweise auf Dinge, die es nicht mehr gibt, bleiben leer. Die Kopie der Spieler-UUID bleibt erhalten.
4. **Schutz (W3):** Soll ein Spieler **aktiv** ergänzt werden, obwohl sein letzter Wechsel aus dieser Mannschaft hinausführt, bricht die Funktion mit `RESTORE_APPLY_PLAYER_TRANSFERRED_ACTIVE` ab. Das gilt auch für alte Pläne.
5. **Ergebnis:** enthält zusätzlich `membership_count` und `transfer_count`.

Unverändert bleiben Signatur, `SECURITY DEFINER`, `search_path` und Rechte. Pläne ohne die neuen Tabellen laufen wie bisher. Der Schutz gegen Ändern und Löschen von Wechseln bleibt. Er wird nur für das einmalige Nachtragen der Kopien kurz ausgesetzt, und zwar in derselben Transaktion.

## Reihenfolge beim Einspielen (wichtig)
1. **Datenbank-Migration.** Die Vorschau liest danach die neuen Spalten. Ohne die Migration schlägt sie fehl.
2. **Edge Function `ap-br02-restore-preview` deployen.**
3. **Edge Function `create-backup-package` deployen.** Sie liest die neuen Spalten.
4. **`index.html` und `src/` mit dem normalen DEV-Deploy.**

## Sicherheit
- **Preflight:**
  - md5 der Funktionen gleich dem DEV-Stand. Lesend geprüft am 14.12.2026 mit Deiner Freigabe (Abfragen A–E): Ausführung `909eb505…`, Quittung `02b60b70…`, Disziplin `92b8cb6a…`, Wechselschutz `923d183e…`, Anfangszeitraum `7f145034…`.
  - Die neuen Spalten und die neue Funktion gibt es noch nicht.
  - Prüfregel der Quittungen ist `package_version = 1`.
  - Der Wechselschutz ist aktiv.
  - Rechte sind wie erwartet.
- **DEV-Daten (14.12.2026):** 5 Wechsel, bei keinem fehlt die Spieler-UUID. Alle 5 bekommen also eine vollständige Kopie.
- **Postflight:** neue md5 (Ausführung `2fe31766…`, Quittung `a5885c59…`, Kopie-Funktion `6b8e9b02…`), Rechte unverändert, Trigger aktiv, alle Kopien gefüllt.
- **Rückweg** (`rollback_draft.sql`): läuft nur auf dem 4b-2-Stand.
  - **Vorher** Edge Functions `ap-br02-restore-preview` und `create-backup-package` auf den vorigen Stand zurücksetzen.
  - Entfernt Spalten, Trigger und Funktion. **Die Kopien gehen dabei verloren.**
  - Stellt beide Funktionen wortgleich wieder her. Die Prüfregel der Quittungen wird wieder `= 1`. Gibt es schon Quittungen mit Format 2, wird sie als `NOT VALID` gesetzt.

## Tests
- **PostgreSQL** (`test/run.sh`, lokal PG 16, CI PG 17.6):
  - Ausgangsstand gleich DEV (6 md5-Werte).
  - Rückweg vor 4b-2 abgelehnt. Migration ausgeführt, zweiter Lauf abgelehnt.
  - 11 Prüfungen (`test/assertions.sql`): Nachtragen der Kopien, Wechsel bleiben unveränderlich, Kopie wird automatisch gefüllt und bleibt nach dem Löschen, inaktive Rückkehr mit geschlossenem Zeitraum, Schutz gegen aktive Rückkehr (Format 1 und 2), Ergänzen eines Wechsels mit leeren Verweisen, Wechsel nur mit Format 2 und kein Überschreiben, Zeiträume (Überschneidung, Mannschaft, Spieler nicht neu), Format 1 unverändert, Quittungs-Formate.
  - Rückweg wortgleich, danach erneut ausgeführt.
- **Ende-zu-Ende lokal:** Plan aus der Vorschau-Planung (Format 1, Spieler gelöscht, Wechsel in der Datenbank) wurde von der Datenbank-Funktion ausgeführt. Ergebnis: Spieler inaktiv, Zeitraum 01.01.2026 bis 01.06.2026.
- **Deno** (`restore-e24-transfer-history_test.ts`, 8 Tests): W3, Zusammenspiel mit 4b-1 (W4), keine Änderung nötig, Rückkehr, W1/W2 mit Format 2, ungültige Zeiträume, Prüfregeln, Anzeige. Alle 25 Deno-Schritte der CI bestanden.
- **Oberfläche:** Hinweiskasten hell und dunkel bei 360 px geprüft (`vorschau-hinweis-hell.png`, `vorschau-hinweis-dunkel.png`). Nur vorhandene Bausteine (`rrBox rrNeutral`, `rrLi`), keine neuen Farben.
- **CI:** `.github/workflows/e24-paket-4b2-ci.yml` (SQL) und ein zusätzlicher Schritt in `.github/workflows/ap-br02-preview-handler-check.yml` (Deno).

## Grenzen
- Wechsel, deren Spieler **vor** der Migration gelöscht wurde, haben keine Kopie. Sie können keinem Spieler zugeordnet werden. In DEV gibt es keinen solchen Fall.
- Ein altes Backup (Format 1) bringt keine Wechsel zurück. Die Vorschau sagt das. Die Wechsel aus der Datenbank werden trotzdem berücksichtigt.
- Die App empfiehlt, der Trainer entscheidet: Fehlende Wechsel werden nur nach Bestätigung in der Vorschau ergänzt.

## Nicht Teil von 4b-2
- Entfernen der alten Wiederherstellung `replaceTeamDataWithBackup` (4c).
- PROD-Freigabe.
