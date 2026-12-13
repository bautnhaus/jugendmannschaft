# E24 Paket 2a – Wechselvorgang am Server (SQL-Entwurf)

- **Status:** Entwurf, lokal (PostgreSQL 16) und in isolierter CI (PostgreSQL 17.6, Lauf 49135536016) grün, 76 Prüfungen. DEV-Ausführung freigegeben 13.12.2026 als `supabase/migrations/20261213190000_e24_paket_2a_player_team_transfers_dev.sql`. **PROD nicht.**
- **Grundlage:** `docs/E24_TECHNIKKONZEPT_PAKET_2_WECHSELVORGANG.md` (Entscheidungen T-04 bis T-08, Vorabprüfung V7–V13 in Abschnitt 9.1)
- **Voraussetzung:** Paket 1a ist ausgeführt (DEV und PROD seit 13.12.2026).

## Dateien

| Datei | Inhalt |
|---|---|
| `migration_draft.sql` | Migration 2a (eine Transaktion, mit Vor- und Nachprüfung) |
| `rollback_draft.sql` | Rückweg auf den Stand nach 1a; bricht ab, sobald ein echter Wechsel stattgefunden hat |
| `test/bootstrap.sql` | isolierte Testumgebung: in DEV gelesene Strukturen ohne echte Daten; `protect_player_active_status` und `e05_assign_player_suspensions` wortgleich DEV |
| `test/assertions.sql` | 69 Prüfungen (Rechte, Ablehnungen, Vorschau, Sammelwechsel, Folgen, Sperren, Sicht, Schutzregeln, Protokoll, Rückkehr, unveränderte Abläufe) |
| `test/rollback_assertions.sql` | 7 Prüfungen nach dem Rückweg |
| `.github/workflows/e24-paket-2a-ci.yml` | CI: Testumgebung → 1a → 2a → Rückweg → Prüfung → 2a erneut → Prüfungen → zweiter Lauf muss scheitern → Rückweg nach Wechseln muss scheitern |

## Was die Migration macht

1. **Zeiträume:** Die Paket-1-Regel „nur offene Anfangszeiträume“ wird ersetzt durch erlaubte Anlässe `initial`, `transfer_in`, `return` und Ende `transfer_out`.
2. **Wechselprotokoll** `player_team_transfers`: unveränderbar (Ändern/Löschen verboten, nur das Leeren von Verweisen bei Löschungen ist erlaubt). Lesen für beide beteiligten Mannschaften und den Vereinsadmin.
3. **Kennzeichen „Wechsel läuft“** (`e24_transfer_tx`): gilt nur innerhalb der Wechselfunktion und nur in deren Transaktion; Nutzer haben keine Rechte darauf.
4. **`protect_player_active_status`:** eine vorangestellte Ausnahme für den Wechselweg, sonst wortgleich DEV.
5. **`e05_assign_player_suspensions`:** Einem Eintrag ohne offenen Zeitraum in der Mannschaft wird kein Spieltag zugeordnet (V9), sonst wortgleich DEV.
6. **Schutzregeln:** Ein gewechselter Eintrag kann nicht über „Wieder aufnehmen“ aktiviert werden, solange der Nachfolgeeintrag existiert (E-08, T-08). Zu Terminen nach dem Wechsel kann die bisherige Mannschaft keine Anwesenheit und keine Rückmeldung mehr eintragen (R-17).
7. **Funktionen:** `e24_preview_transfer` (Vorschau), `e24_transfer_players` (Wechsel einzeln oder gesammelt, alle oder keiner), `e24_previous_team_open_suspension` (Sperrhinweis, nur ja/nein).

## Bewusst nicht enthalten

Oberfläche, Fotodatei im Speicher (`photo_path`, braucht einen Serverdienst; Paket 3), Vereinsliste `get_club_players` (Paket 3), Backup (Paket 4), Benachrichtigungen (Paket 5). In PROD werden Wechsel erst gemeinsam mit Paket 3 und 4 freigeschaltet (T-07).

## Hinweise für die PROD-Fassung

`protect_player_active_status` ist in PROD anders als in DEV (ohne Superadmin-Zweig). Für PROD wird die Funktion vor dem Release gelesen und eine eigene PROD-Migration mit wortgleichem PROD-Stand und gleicher Ausnahme vorbereitet; ebenso der Abgleich von `e05_assign_player_suspensions`.

## Nächste Schritte

1. CI grün (nach Push).
2. Ausführung in DEV nur nach gesonderter Freigabe; danach Nachkontrolle und Dokumentation (`DB_MIGRATION_LOG.md`, `DB_CHANGELOG.md`).
3. Paket 3 (Oberfläche) und Paket 4 (Backup).
