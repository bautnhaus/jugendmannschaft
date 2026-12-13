# E24 Paket 3a – Vereinsliste ohne doppelte Personen

**Status:** In DEV ausgeführt am 13.12.2026 (Ledger `20261213201243`, DB-MIG-2026-E24-3A). CI PostgreSQL 17.6 grün (Lauf 49156394819). PROD: nicht ausgeführt.

## Worum es geht
Nach einem Wechsel gibt es für eine Person zwei Spielereinträge (Variante B, T-04). Die Liste „Spieler nach Mannschaft“ in der Vereinsverwaltung (`get_club_players`) würde sie doppelt zeigen. 3a blendet den abgelösten Eintrag aus: inaktiv **und** sein letzter Wechsel führt zu einem noch vorhandenen Eintrag. Jede Person erscheint damit genau einmal, in ihrer aktuellen Mannschaft.

- Rückgabe, Rechteprüfung (`is_club_admin`), Sortierung und Ausführungsrechte bleiben unverändert.
- Inaktive Spieler ohne Wechsel bleiben sichtbar.
- Ist der neue Eintrag gelöscht (T-08), erscheint der alte wieder wie jeder inaktive Spieler.
- Die Zählung aktiver Spieler je Mannschaft (Vereinsübersicht) war schon richtig und ändert sich nicht.
- Der Vermerk „seit … vorher …“ in der Liste kommt in 3c aus dem Wechselprotokoll (Vereinsadmins dürfen es lesen); dafür ist keine weitere SQL-Änderung nötig.

## Dateien
| Datei | Inhalt |
|---|---|
| `migration_draft.sql` | Preflight (2a vorhanden, `get_club_players` md5 `ab1052095f5e26d4b9e43d85693b25e0` = DEV-Stand), neue Fassung, Postflight |
| `rollback_draft.sql` | Stellt den DEV-Stand wortgleich wieder her (nur wenn md5 = Stand nach 3a `ba3efda7966ff55a2945e14ac1ceb3e3`); auch nach echten Wechseln möglich |
| `test/bootstrap_3a.sql` | Ergänzt die Testumgebung aus 2a um `is_club_admin` und `get_club_players` (wortgleich DEV) |
| `test/assertions.sql` | Liste ohne Wechsel, Wechsel, Rückkehr, erneuter Wechsel, gelöschter neuer Eintrag, Rechte (19 Prüfungen) |
| `test/rollback_assertions.sql` | Originalfassung wiederhergestellt |
| `.github/workflows/e24-paket-3a-ci.yml` | Ablauf in PostgreSQL 17.6 |

## Herkunft der Originalfassung
`pg_get_functiondef` aus DEV, gelesen mit Freigabe am 13.12.2026 (DB-READ-2026-12-13-04, V12). md5 der wiederhergestellten Fassung geprüft.

## Lokaler Test (13.12.2026, PostgreSQL 16)
Fixture → 1a → 2a → 3a → Rückweg → Rückweg-Prüfung → 3a erneut → 19 Prüfungen OK → zweite Ausführung abgebrochen → Rückweg nach echten Wechseln OK.
