# AP-BR02 Etappe B – Wiederherstellung nach PROD (Plan, 09.12.2026)

**Status:** Plan. Noch nichts ausgeführt. Jeder Schritt mit Supabase (DEV oder PROD), GitHub-Workflow oder PROD nur nach ausdrücklicher Freigabe des Nutzers.

**Ziel:** In PROD kann aus einem neuen Backup (Etappe A) über „Backup prüfen“ → Vorschau → Bestätigung wiederhergestellt werden, genau wie in DEV getestet (App-Tests 2.1–5.5).

**Voraussetzung:** Etappe A abgeschlossen (`AP_BR02_ETAPPE_A_BACKUP_PROD_PLAN_2026-12-09.md`).

## 1. Was nach PROD muss

### 1.1 Datenbank (8 Migrationen, Reihenfolge wie in DEV)

| Nr. | Datei | Inhalt |
|---|---|---|
| 1 | `20261204063000_ap_br02_restore_receipt_attempt_foundation_dev.sql` | Schema `ap_br02_private`, Tabellen `restore_receipts`, `restore_attempts` (Belege und Ausführungsprotokoll) |
| 2 | `20261204160000_ap_br02_restore_receipt_issue_rpc_v1.sql` | Beleg-Ausgabe V1 + schmale öffentliche Hülle |
| 3 | `20261205182000_ap_br02_restore_receipt_snapshot_v17_dev.sql` | Beleg-Ausgabe an Backup-Format 17 angepasst |
| 4 | `20261206190000_ap_br02_restore_apply_v1.sql` | Ausführung (atomar, belegsgebunden), Beleg V2, Ergebnisabfrage |
| 5 | `20261208090000_ap_br02_restore_apply_v1_preserve_timestamps.sql` | Original-Zeitstempel |
| 6 | `20261208180000_ap_br02_restore_apply_v1_training_links.sql` | Anwesenheit, Zu-/Absagen |
| 7 | `20261208200000_ap_br02_restore_apply_v1_matchday_players.sql` | Nominierungen, Einsätze |
| 8 | `20261208220000_ap_br02_restore_apply_v1_discipline.sql` | Karten, Sperren, Vormerkungen, Protokolle |

- Keine Datenänderung an Mannschaftsdaten, kein DELETE, keine Änderung an bestehenden Tabellen oder RLS. Neu sind nur das eigene Schema `ap_br02_private` mit zwei Protokoll-Tabellen, Funktionen und Rechte.
- Für jede Datei gibt es eine Rückbau-Datei in `supabase/rollback/`.
- **Optional (eigene Freigabe):** Wappen-Leseregel für den Superadmin (`20261209210000_img_sec_03_superadmin_view_club_assets_dev.sql`, DB-MIG-2026-IMGSEC03-SA).

### 1.2 Edge Functions

- `ap-br02-restore-preview`: Stand Version 20 aus DEV (9 Dateien, ohne Testdateien und ohne `restore-apply-contract.ts`).
- `ap-br02-restore-apply`: Stand aus DEV (`index.ts`).
- Beide erlauben heute nur `https://dev.kadassist.de` (CORS) → `https://kadassist.de` ergänzen.

### 1.3 App

- Schalter `RESTORE_ENABLED` in PROD einschalten (Zeile entfernen bzw. auf `true`), danach „Deploy PROD“.

## 2. Schritte

| Nr. | Schritt | Wo | Freigabe |
|---|---|---|---|
| B0 | Code: CORS in beiden Restore-Funktionen um kadassist.de ergänzen; Tests; beide Funktionen in DEV neu deployen (nur CORS) | `develop`, DEV | **ja** (DEV-Deploy) |
| B1 | DEV nur lesen: Ist der DEV-Stand genau das Ergebnis der 8 Dateien? (Ledger, md5 aller `ap_br02`-Funktionen, Tabellen, Rechte; Abgleich mit lokalem Wegwerf-Postgres) | DEV, read-only | **ja** |
| B2 | PROD nur lesen: Voraussetzungen der Migrationen (Tabellen/Spalten, Trigger an `matchday_players` u. a., Hilfsfunktionen, keine Namenskonflikte); Trigger-Funktionen mit DEV vergleichen | PROD, read-only | **ja** |
| B3 | Nutzer: frisches neues Backup in PROD (wie A5), Datei + Passwort sichern | Nutzer | – |
| B4 | PROD: 8 Migrationen nacheinander, je mit Vor-/Nachprüfung (md5 = DEV) | PROD | **ja** |
| B5 | PROD: beide Edge Functions deployen, zurücklesen (bytegleich mit `develop`) | PROD | **ja** |
| B6 | App: Schalter einschalten, Tests, „Deploy PROD“ | `develop` → PROD | **ja** |
| B7 | Test in PROD (Nutzer): Backup aus B3 prüfen → Vorschau → erwartet „Alles ist bereits aktuell“, **nicht ausführen** | Nutzer | – |
| B8 | Dokumentation (`DB_MIGRATION_LOG.md`, `SUPABASE_CHANGELOG.md`, Handoff) | `develop` | nein |

**Abbruchregel:** Weicht in B1 oder B2 etwas ab, oder schlägt eine Nachprüfung in B4/B5 fehl, wird angehalten und erst nach Rücksprache weitergemacht.

## 3. Test in PROD

- Sicherer Test (B7): nur Vorschau mit einem Backup von eben. Erwartung: nichts zu ergänzen; „Weiter zur Bestätigung“ erscheint nicht. Dabei wird nichts geschrieben (die Vorschau stellt höchstens einen Beleg aus).
- Eine echte Wiederherstellung an der echten Mannschaft wird **nicht** als Test gemacht. Die Ausführung ist in DEV mit App-Tests 2.1–5.5 und lokalen Datenbank-Tests geprüft.
- Optional, nur auf Wunsch: eine eigene PROD-Testmannschaft für einen echten Durchlauf (das wäre eine Datenänderung in PROD, eigene Freigabe).

## 4. Rückbau

| Teil | Rückbau |
|---|---|
| App | Schalter wieder aus, „Deploy PROD“ |
| Edge Functions | in PROD löschen |
| Datenbank | Rückbau-Dateien in umgekehrter Reihenfolge (8 → 1); entfernt Funktionen und zuletzt das Schema `ap_br02_private` samt Protokoll-Tabellen. Nach einer echten Wiederherstellung gehen damit deren Protokolle verloren → vorher sichern. |

## 5. Risiken

| Risiko | Gegenmaßnahme |
|---|---|
| DEV-Stand weicht von den Dateien ab (Entwicklung in Teilschritten) | B1: Abgleich DEV ↔ Dateien vor jeder PROD-Ausführung |
| PROD-Trigger/Hilfsfunktionen weichen von DEV ab | B2: md5-Vergleich; bei Abweichung Halt |
| Falsche Wiederherstellung in PROD | Vorschau mit Beleg, nur Ergänzen, nichts Neueres überschreiben, Abbruch bei gleichzeitiger Änderung (in DEV getestet) |
| App in PROD zeigt Restore, bevor Server bereit ist | Reihenfolge B4 → B5 → B6; Schalter erst zuletzt |

## 6. Fortschritt

| Schritt | Stand |
|---|---|
| B0 | Freigabe 09.12.2026 („Freigabe erteilt. Wappenregel mit nach prod“). Code-Commit `f61d5ae` (CI ok). DEV: `ap-br02-restore-apply` Version 2, `ap-br02-restore-preview` Version 21 (9/9 Dateien bytegleich zurückgelesen), CORS-Prüfung ok (SUPA-2026-015). Kurztest in der DEV-App laut Deiner Rückmeldung ok (10.12.2026). |
| B1 | Bestanden (10.12.2026): DEV = 8 Dateien, Gesamt-md5 `ef844f0bab1afa81df8213591a136165`, 12 Objekte; Ledger vollständig. Siehe `AP_BR02_ETAPPE_B1_DEV_READONLY_2026-12-10.md`. |
| B2 | Bestanden (10.12.2026): PROD hat alle Voraussetzungen, keine Namenskonflikte; Abweichungen zu DEV ohne Einfluss. Wappenregel in PROD weicht vom DEV-Altstand ab → eigene PROD-Rückbaudatei. Siehe `AP_BR02_ETAPPE_B2_PROD_READONLY_2026-12-10.md`. |
| Wappenregel | Laut Freigabe geht DB-MIG-2026-IMGSEC03-SA (`20261209210000_img_sec_03_superadmin_view_club_assets_dev.sql`) in B4 als 9. Migration mit nach PROD. |
| B3 | Frisches PROD-Backup laut Deiner Rückmeldung erstellt (10.12.2026, „Backup erstellt“). |
| B4 | Bestanden (10.12.2026): 8 Migrationen + Wappenregel in PROD eingespielt, Ledger 9 neue Einträge je einmal, Fingerabdruck PROD = DEV (`ef844f0b…`, 12 Objekte), Wappenregel = DEV (`df9d62f7…`). SUPA-2026-016, DB-MIG-2026-APBR02-B4. |
| B5 | Bestanden (10.12.2026): `ap-br02-restore-apply` V1 (ezbr `840e96f3…` = DEV V2) und `ap-br02-restore-preview` V1 (ezbr `467e82a7…` = DEV V21, 9/9 Dateien bytegleich zurückgelesen) in PROD. SUPA-2026-017. |
| B6 | Erledigt (10.12.2026): `RESTORE_ENABLED=true` in `index.html` (Commit `2a6758b`); 17 AP-BR02-Testdateien lokal grün (202 Tests), Inline-Skripte syntaktisch ok. „Deploy DEV“ erfolgreich; „Deploy PROD“ Lauf 48530712487 erfolgreich, `main` = `develop` = `2a6758b`. Kein Supabase-Eingriff. |
| B7 | Bestanden laut Deiner Rückmeldung (10.12.2026, „Sieht gut aus“): Vorschau in PROD mit dem Backup aus B3, nicht ausgeführt. |
| B8 | Erledigt (10.12.2026): Plan, `DB_MIGRATION_LOG.md`, `SUPABASE_CHANGELOG.md` und Handoff (`docs/AP_BR02_RESTORE_STATUS_HANDOFF_2026-11-28.md`, Abschnitt „Etappe B“) nachgeführt. Etappe B abgeschlossen. |
