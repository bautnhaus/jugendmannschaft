# AP-BR02 Backup & Restore – Kontext-Übergabe für einen neuen Chat (Stand 08.12.2026)

Dieses Dokument ist der Einstieg für eine neue Arbeitssitzung. Ausführliche Historie: `docs/AP_BR02_RESTORE_STATUS_HANDOFF_2026-11-28.md` (Abschnitte RS01–RS08).

## 1. Verbindliche Projektregeln
- Gearbeitet wird nur auf `develop`, immer zuerst DEV. Keine eigenständigen Commits oder Force-Push auf `main`.
- **Ohne gesonderte, ausdrückliche Freigabe des Nutzers:** keine SQL-/Schema-Änderung, kein Eingriff in PROD, kein Restore/Apply, kein Löschen von Testdaten.
- Keine Geheimnisse (Passwörter, Tokens, Service-Keys) in Chat, Git oder Logs.
- Nicht anfassen: DEV-Testdaten „TEST G1–G5“ / Marker „KADAssist E05 TESTDATEN“, den echten Verein TuS Hoberge. Verwaiste Storage-Dateien nie löschen.
- Jede Supabase-Änderung dokumentieren: Edge Functions/Konfiguration in `SUPABASE_CHANGELOG.md`, SQL und Daten in `DB_MIGRATION_LOG.md`.
- Der Nutzer ist kein Programmierer: auf Deutsch, per „Du“, in einfacher Sprache erklären. Tests, die der Nutzer selbst gemacht hat, als „laut Deiner Rückmeldung“ kennzeichnen.
- UI-Arbeit in der Reihenfolge Anforderungen → Wireframe → High-Fidelity → Umsetzung. High-Fidelity darf nur mit Zustimmung des Nutzers entfallen.
- Push: `git -c push.negotiate=true push -u origin develop`.

## 2. Umgebungen
| | DEV | PROD |
|---|---|---|
| App | dev.kadassist.de | kadassist.de |
| Supabase-Projekt | `pzazqvvoruqnqhcorbwx` | `qdugtpzgefpswnnqbusd` |
| Branch | `develop` | `main` |

- Cloud-Umgebung „jugendmannschaft“: Netzwerkfreigabe nur für `pzazqvvoruqnqhcorbwx.supabase.co` (DEV). PROD ist von dort nicht erreichbar.
- Lokale Tests: Deno 2 (z. B. `npm i -g deno`). Alle Schritte des Workflows `.github/workflows/ap-br02-preview-handler-check.yml` lokal ausführen; Stand 08.12. (nach Restore V2 Schritt 4): 18 Schritte, 169 bestanden, 0 fehlgeschlagen.

## 3. Was Restore V1 ist (Kurzfassung)
- Wiederherstellung **pro einzelner Mannschaft**, Zusammenführen in dieselbe Mannschaft, es wird **nie gelöscht**.
- Geschrieben werden nur 6 Kern-Tabellen: `positions`, `players`, `seasons`, `training_series`, `trainings`, `matchdays`.
- Ablauf: Backup wählen → Edge Function `ap-br02-restore-preview` (nur lesen, stellt einen Beleg aus, 15 Min. gültig, gebunden an Person, Mannschaft und 3 Fingerprints) → Nutzer bestätigt → Edge Function `ap-br02-restore-apply` → service_role-RPC `ap_br02_apply_restore_preview_receipt_v1` (eine Transaktion, Replay-sicher).
- **Alles oder nichts:** Alle insert/update-Vorschläge müssen bestätigt werden (`confirmed_row_keys` im Format `tabelle:uuid`).
- Pakete mit mehr als einer Mannschaft sind gesperrt (`TEAM_SET_MISMATCH`).

## 4. Stand in DEV
- `ap-br02-restore-apply` **Version 1**, ACTIVE, Quelltext mit `develop` abgeglichen (SUPA-2026-003).
- `ap-br02-restore-preview` ist inzwischen auf **Version 20** (SUPA-2026-011, Spieler nach dem Backup inaktiv; davor Version 19, SUPA-2026-010, Disziplin-Verbund; davor Version 18, SUPA-2026-009, Nominierungen und Einsätze; davor Version 17, SUPA-2026-008, Anwesenheit und Zu-/Absagen; davor Version 16, SUPA-2026-007, Historienverweise F-RS08-02).
- Apply-SQL: Migrationen `20261206190000_ap_br02_restore_apply_v1.sql` (Ledger `20261207065513`) und `20261208090000_…_preserve_timestamps.sql` (Ledger `20261208041813`) und `20261208180000_…_training_links.sql` (Ledger `20261208172255`, Restore V2 Schritt 2), `…_matchday_players.sql` (Ledger `20261208191844`, Schritt 4) und `20261208220000_…_discipline.sql` (Ledger `20261208200831`, Schritt 5) sind in DEV ausgeführt.
- RS07-Negativtests: alle 13 Fälle PASS. Echter Restore-Test in Testmannschaft A: bestanden (fehlende Daten zurück, kein Duplikat bei doppeltem Absenden, Teilbestätigung vollständig zurückgerollt).
- Die App-Oberfläche für den neuen Restore ist seit 08.12.2026 auf `develop` umgesetzt (RS08, nach High-Fidelity-Entwurf https://claude.ai/artifact/C2ymjpxaLyYUbE2ALiotch); Abnahme durch den Nutzer in DEV steht aus. Die alte, destruktive Funktion „JSON wiederherstellen“ ist auf `develop` deaktiviert.

## 5. Testumgebung in DEV (Details: `DB_MIGRATION_LOG.md`, DB-DATA-2026-APBR02-RS07)
- Testverein „AP-BR02 Restore-Test“ (`a9b20000-0000-4000-8000-000000000001`), Mannschaft A `…0000000000a1` (mit Testinhalt), Mannschaft B `…0000000000b1`.
- Konten: `apbr02-admin-a`, `apbr02-trainer-a`, `apbr02-admin-b`, `apbr02-club-admin` (jeweils `@example.com`).
- **Passwörter:** Am 08.12.2026 neu gesetzt (Nachtrag DB-DATA-2026-APBR02-RS07); sie liegen nur im Scratchpad der Sitzung vom 08.12. und sind für einen neuen Chat nicht verfügbar. Für neue Tests müssen sie nach Freigabe neu gesetzt werden (z. B. Passwort-Hash per SQL in DEV ändern und in einer geschützten Datei der neuen Sitzung ablegen). Niemals ins Repo oder in den Chat schreiben.
- Testskripte: `tools/ap-br02-dev-tests/` (README beachten; `s5b.js` führt einen echten Restore aus).
- Seiteneffekte bisher: mehrere ungenutzte Belege, 2 `restore_attempts`-Einträge, 1 `user_club_context`-Zeile für das Test-Vereinsadmin-Konto. Rückbau-Verfahren im DB_MIGRATION_LOG; Ausführung nur nach Freigabe.

## 6. Befunde
- **F-RS07-01 (Vereinsadmin bekommt ohne gewählten Vereinskontext keinen Beleg):** entschieden. Die App setzt den Vereinskontext automatisch, wenn ein Vereinsadmin eine Mannschaft für den Restore wählt. Die SQL-Regel bleibt streng. Umsetzung mit dem Schritt „Mannschaft aus Vereins-Backup wählen“.
- **F-RS07-02 (wiederhergestellte Einträge erscheinen später als „blockiert“):** **behoben und in DEV umgesetzt (08.12.2026)**; Restore-Test wiederholt, danach Vorschau keep 10, Konflikte 0. Beim Einfügen werden `created_at` und `updated_at` aus dem Backup übernommen, mit Plausibilitätsprüfung (nicht in der Zukunft, `updated_at` ≥ `created_at`).
  - Dateien: `supabase/migrations/20261208090000_ap_br02_restore_apply_v1_preserve_timestamps.sql`, Rollback unter `supabase/rollback/`, Row-Plan in `supabase/functions/ap-br02-restore-preview/restore-row-plan.js` (Kopie in `src/backup/`), `restore-apply-contract.ts`, neue Tests.
  - Eintrag DB-MIG-2026-APBR02-RS07 im `DB_MIGRATION_LOG.md`.

- **F-RS08-02 (Vorschau bricht nach Löschen eines Trainings mit Ereignissen ab):** **behoben und in DEV umgesetzt (08.12.2026, Version 16)**. Verweise ohne Datenbank-Fremdschlüssel (Ereignis→Training/Saison, Sperre/Ausnahme/Rücksetzung→Spieltag/Saison) gelten als Historienverweis; fehlende Eltern sind erlaubt, vorhandene müssen zur Mannschaft gehören. Fachlicher Test durch den Nutzer steht aus.
- **Kaderempfehlung:** Restore V1 schreibt Anwesenheit, Ereignisse, Nominierungen, Sperren und Kadergröße nicht zurück. Analyse und Plan „Restore V2“ (Schritte 1–5): `docs/AP_BR02_KADEREMPFEHLUNG_DATENABDECKUNG_2026-12-08.md`. Schritte 1–3 erledigt (Schritt 2: Anwesenheit und Zu-/Absagen, nur ergänzen; Schritt 3: Kadergröße wird nur angezeigt, nie überschrieben; App-Tests durch den Nutzer stehen aus). Schritt 4 (Nominierungen/Einsätze) ist in DEV umgesetzt (DB-MIG-2026-APBR02-V2S4, Vorschau Version 18, SUPA-2026-009; inaktive/gesperrte Spieler werden mit Hinweis weggelassen, automatische Folgen werden vorher angezeigt). Schritt 5 (Disziplin-Verbund) ist in DEV umgesetzt (DB-MIG-2026-APBR02-V2S5, Vorschau Version 19, SUPA-2026-010; Details im Handoff, Abschnitt „Restore V2 Schritt 5“). App-Tests der Schritte 2–5 durch den Nutzer stehen aus.

## 7. Entscheidungen des Nutzers zur Restore-Ansicht
1. Einzelne Einträge sind **nicht** abwählbar – alles oder nichts.
2. Technische Details (IDs, Prüfcodes) sieht nur der Superadmin.
3. Restore immer einzeln pro Mannschaft. Aus Vereins-/Plattform-Backups wählt der Nutzer eine Mannschaft (eigener Schritt). Für Vereinsadmins setzt die App den Vereinskontext automatisch.

Wireframe-Skizze (5 Bildschirme, Fragen als „Entschieden“ markiert): Claude-Artifact „KADAssist – Skizze Restore-Bestätigung“, https://claude.ai/artifact/HathsLn65iDvkegFosphBY

## 8. Nächste Schritte (jeweils mit Freigabe)
1. ~~F-RS07-02 nach DEV~~ – erledigt am 08.12.2026.
2. ~~App-Oberfläche nach Skizze~~ – auf `develop` umgesetzt am 08.12.2026 (RS08). Befund F-RS08-01 entschieden (Variante A): Konflikte sperren den Restore, kein Überspringen.
3. **„Mannschaft aus Vereins-/Plattform-Backup wählen“** inklusive automatischem Vereinskontext (löst F-RS07-01).
4. Abnahme über die App in DEV durch den Nutzer.
5. **Restore V2 – Kaderempfehlung** (Freigabe je Schritt): 2. Anwesenheit (und Zu-/Absagen) wiederherstellen, 3. Kadergröße, 4. Nominierung/Einsatz, 5. Disziplin-Verbund.
6. Danach separat zu klären:
   - Rückbau der Testdaten.
   - PROD-Themen:
     - Die alte Restore-Funktion ist in PROD noch aktiv.
     - `main` enthält den Commit `80b0e3c`, der nicht auf `develop` liegt.
     - In PROD fehlen die AP-BR02-Migrationen.
   - Der Wrapper `public.ap_br02_issue_restore_preview_receipt_v1` ist noch für `authenticated` ausführbar.

## 9. Startnachricht für den neuen Chat (zum Kopieren)
> Wir arbeiten am Projekt bautnhaus/jugendmannschaft, Branch develop, am Feature AP-BR02 Backup & Restore. Lies zuerst `docs/AP_BR02_KONTEXT_UEBERGABE_2026-12-08.md` und halte Dich an die Regeln darin. Danach die Abschnitte RS07 in `docs/AP_BR02_RESTORE_STATUS_HANDOFF_2026-11-28.md`. Fasse mir kurz zusammen, wo wir stehen, und schlage den nächsten Schritt vor. Führe nichts in Supabase aus, bevor ich es freigebe.
