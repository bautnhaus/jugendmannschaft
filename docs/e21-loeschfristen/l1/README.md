# E21 / D07 – Paket L1: Zeitstempel für die Löschfristen

- **Status:** Entwurf. Lokal (PostgreSQL 16) grün; CI (PostgreSQL 17.6) grün (Lauf 50542324913). **In DEV ausgeführt am 19.12.2026** (Ledger `20261219214221`, DB-MIG-2026-E21-L1). DEV-Praxistest bestanden am 19.12.2026 (DB-READ-2026-12-19-06). **In PROD ausgeführt am 19.12.2026** (Ledger `20261219215932`, DB-MIG-2026-E21-L1-PROD); Sichtprüfung R5 bestanden (DB-READ-2026-12-19-08). **L1 abgeschlossen.**
- **Löscht nichts.** Legt nur fest, ab wann Fristen laufen (D07 §4: „eindeutiger Fristauslöser und Zeitstempel“).
- **Grundlage:** Entscheidung T03 (Deaktivieren = Ausscheiden), D07 Zusatzregeln 2, 3 und 9; Bestandsaufnahme `docs/legal/D07_BESTANDSAUFNAHME_2026-12-19.md`.

## Inhalt

| Neu | Wofür (D07) | Wann gesetzt / entfernt |
|---|---|---|
| `e21_private.player_retention.deactivated_at` | Stammdaten, Fotos, Notizen „nach Ausscheiden“ | gesetzt beim Deaktivieren und beim Anlegen eines inaktiven Spielers (auch Wiederherstellung); **nicht** bei Mannschaftswechsel; entfernt beim Reaktivieren |
| `e21_private.player_retention.notes_updated_at` | Notizen „12 Monate nach letzter Aktualisierung“ | gesetzt, wenn sich der Notiztext ändert; entfernt, wenn die Notiz geleert wird |
| `e21_private.account_access_end.access_ended_at` | Konten „30 Tage nach Ende der letzten Berechtigung“ | gesetzt, wenn ein Konto die letzte Zeile in `club_members`, `club_member_roles`, `team_members`, `team_member_roles` oder `global_user_roles` verliert; entfernt bei neuer Berechtigung; früheres Datum bleibt |

**Startwerte:** bereits inaktive Spieler (ohne die durch Wechsel inaktiven), vorhandene Notizen und Konten ohne Berechtigung erhalten das Einführungsdatum. Fristen beginnen dadurch eher später, nie früher.

**Warum eigene Tabellen:** Nutzer dürfen `players` per API ändern; `e21_private` kann nur das System schreiben. `players`, `updated_at`, Sicherung und Wiederherstellung bleiben unverändert. Keine sichtbare Änderung in der App.

## Dateien

| Datei | md5 |
|---|---|
| `migration_draft.sql` | `c8f5bc1baeb1c99b6821a0be0d5817bf` |
| `rollback_draft.sql` | `d2ac3d53335480de958530d6842080ae` |
| `test/run.sh`, `test/bootstrap.sql`, `test/before.sql`, `test/assertions.sql` | isolierte Prüfung auf Basis der E24-Testumgebung (1a + 2a) |

## Geprüft (isoliert, 44 Prüfschritte)

Startwerte (inkl. Wechsel-Ausnahme); keine Rechte für Nutzer; deaktivieren, bearbeiten, reaktivieren; Notiz anlegen, unverändert, ändern, leeren; neue Spieler aktiv/inaktiv/mit Notiz; Nutzer kann Fristdaten nicht ändern; Wechsel und Rückkehr ohne Datum (Zusatzregel 9); Löschen eines Spielers; Konten mit mehreren Rollen, letzte Rolle weg, neue Berechtigung, früheres Datum bleibt, Superadmin, unbekanntes Konto, Konto gelöscht; Rückweg vor und nach L1; zweite Ausführung abgebrochen; erneute Ausführung nach Rückweg.

## Rückweg

`rollback_draft.sql` entfernt Trigger, Funktionen und Schema `e21_private`. App-Daten bleiben unverändert; verloren gehen nur die seit L1 gesammelten Fristdaten.

## Offen / Hinweise für spätere Pakete

- Konten, die ohne jede Berechtigung neu entstehen (kein Eintrag in den fünf Tabellen), erhalten kein Datum; L7 behandelt sie über `auth.users.created_at`.
- Der durch Wechsel inaktive alte Eintrag hat kein „inaktiv seit“. Seine Stammdaten-Frist richtet sich nach dem Nachfolger (L6b).
- Mannschaft deaktiviert, Spieler aber aktiv: kein Ausscheiden im Sinne von T03 (ggf. später fachlich klären).
