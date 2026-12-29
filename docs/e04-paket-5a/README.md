# E04 Paket 5a – SQL-Entwurf „Saisonplanung und gesammelter Wechsel“

- **Status:** **In DEV ausgeführt am 27.12.2026 (Ledger `20261227125210`, DB-MIG-2026-E04-5A) und in PROD am 29.12.2026 (Ledger `20261229123232`, DB-MIG-2026-E04-5A-PROD).** Lokal (PostgreSQL 16) grün am 27.12.2026 in beiden Varianten (E05-Funktionen in DEV- und in PROD-Fassung): 73 Einzelprüfungen, 4 Gleichzeitigkeits- und Rückwegschritte, Bestandstests E04 4a (80) und E24 2a (69). CI (PostgreSQL 17.6) grün am 27.12.2026 in beiden Varianten (Lauf 52110036371).
- **Grundlage:** `docs/E04_TECHNIKKONZEPT_PAKET_5_SAISONPLANUNG.md` (T-25 bis T-34), Vorprüfung DB-READ-2026-12-27-E04-22. Setzt E24 2a, E04 1a–4a und E21 L7 voraus.

## Dateien

| Datei | md5 | Zweck |
|---|---|---|
| `migration_draft.sql` | `75a61ec29135f616f69b73ef4c0f9420` | Planung, Protokoll, Funktionen, Anpassungen, Pre-/Postflight |
| `rollback_draft.sql` | `ddd5740b9a1410e268a54f7e337bde12` | Rückweg; verweigert bei Planung oder protokollierter Ausführung |
| `vorpruefung.sql` | `9e848117055e3ad1b4562a483824c7ef` | lesende Vorprüfung vor der Ausführung |
| `test/fixture_e24.sql` | `6ddf10d47370775db9e90d285d66c5b1` | Tabellen aus E23/E24 für den Testaufbau |
| `test/fixture_5a.sql` | `82244614706ea282c53b205e2f10882f` | Testvereine P und Q |
| `test/assertions.sql` | `b620854fe89fbd48ab032e3f66dfd3a3` | 73 Prüfungen |
| `test/run.sh` | `17cead61921c70d4c21d113e659a10e8` | Ablauf inkl. Rückweg, Bestandstests 4a und Gleichzeitigkeit |
| `test/e24_regression.sh` | `e169a122d6154ae23bb3aa060df419f5` | E24-Bestandstests mit der angepassten Wechselfunktion |
| `.github/workflows/e04-paket-5a-ci.yml` | – | CI auf PostgreSQL 17.6 |

## Was die Migration ändert

| Teil | Inhalt |
|---|---|
| `e04_season_plan_entries` | geplante Wechsel: Saison, Spieler, Ziel, wer und wann. Keine Namen. Für Nutzer nicht direkt lesbar |
| `e04_season_plan_log` | unveränderbares Protokoll je Ausführung, nur Anzahlen je „von → nach“ |
| `e04_plan_get`, `_set`, `_remove`, `_preview`, `_execute` | nur Vereinsadmin bzw. Superadmin im Vereinskontext, nur überführte Vereine |
| `e04_plan_team` | nur lesen, Trainer und Mannschaftsadmins: Name und Mannschaft der eigenen Ab- und Zugänge (T-29) |
| `e24_transfer_players` | Ablauf wörtlich in die interne Funktion `e24_transfer_players_in_batch` übernommen; Vorgangsnummer von außen, Rückkehrer zuerst. Aufruf der App unverändert |
| `e04_close_preview` | zusätzlich `planned_transfers` je Mannschaft und `expiring_plan_entries`; nicht im Prüfwert |
| `e04_club_season_hints` | neuer Code `planned_transfers_due` |
| `e04_delete_club_season` | lehnt bei Planung (EA426) oder Ausführungsprotokoll (EA410) ab |
| Trigger an `club_seasons` | Abschluss der geplanten Saison löscht übrige Einträge (T-30) |
| Trigger an `teams` | Stilllegen nur ohne aktive Spieler (T-31) und nur durch die Vereinsverwaltung (T-35) |

Neue Fehlercodes: EA419 Saison nicht planbar, EA420 Spieler nicht möglich, EA421 Ziel nicht möglich, EA422 vor Saisonbeginn, EA423 Eintrag nicht ausführbar, EA424 nichts geplant, EA425 aktive Spieler beim Stilllegen, EA426 Saison mit Planung.

## Abweichungen vom Konzept

- **Verein und Ausgangsmannschaft** stehen nicht in der Planungstabelle. Beide ergeben sich aus Saison und Spielereintrag, denn ein Eintrag wechselt nie die Mannschaft.
- **T-30** wird durch einen Trigger erfüllt, `e04_close_club_season` bleibt unverändert.

## Entscheidung T-35 (PO, 27.12.2026: A)

„aktiv“ einer Mannschaft ändert nur, wer den Verein verwaltet (Vereinsadmin, Superadmin im Vereinskontext). Vorher konnte ein Mannschaftsadmin seine Mannschaft per direktem Serveraufruf stilllegen (V15). Andere Angaben ändert er weiter.

## Nicht geprüft

- Die Bestandstests von E04 3a wurden mit 5a nicht wiederholt. Hinweise und Löschen der Saison prüft `assertions.sql`.
- Die Meldungen (E22) prüft der Test mit der echten Wechselmeldung, aber mit einer Mitschrift statt des echten Versands.
- Die 200-Spieler-Messung gilt für die lokale Testdatenbank. In DEV kann es länger dauern.

## Lokal prüfen

Leere Datenbank, PG-Umgebungsvariablen mit Superuser: `E04_VARIANT=dev|prod bash docs/e04-paket-5a/test/run.sh`; zweite leere Datenbank: `bash docs/e04-paket-5a/test/e24_regression.sh`.

## Plan für DEV (je Schritt eigene Freigabe) – Schritte 1–3 und Nachkontrolle erledigt 27.12.2026

1. Entwurf auf `develop`, CI grün.
2. Lesende Vorprüfung mit `vorpruefung.sql`. Abbruch, wenn etwas abweicht.
3. Migration in DEV, Ablage unter `supabase/migrations` und `supabase/rollback`, Eintrag im `DB_MIGRATION_LOG.md`.
4. Lesende Nachkontrolle, dann 5b (Bilder, App).

## Rückweg

`rollback_draft.sql` stellt alle Funktionen wortgleich wieder her und entfernt alle Objekte aus 5a. Er verweigert, sobald Wechsel geplant oder ausgeführt sind.
