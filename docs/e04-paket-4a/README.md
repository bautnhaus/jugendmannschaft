# E04 Paket 4a – SQL-Entwurf „Laufende Saison nach Datum und Saisonabschluss“

- **Status:** Entwurf, wartet auf Freigabe. Lokal (PostgreSQL 16) grün am 25.12.2026 in beiden Varianten (E05-Funktionen in DEV- und in PROD-Fassung): alle Ablaufschritte, 77 Einzelprüfungen, E05-Bestandstests 01–11. CI (PostgreSQL 17.6) noch nicht gelaufen. **Weder in DEV noch in PROD ausgeführt.**
- **Grundlage:** `docs/E04_TECHNIKKONZEPT_PAKET_4_ABSCHLUSS.md` (T-18 bis T-24). Setzt 1a, 2a, 3a und E21 L7 (`e21_private.l7_null_allowed`, nur benutzt) voraus. E21 wird nicht geändert.
- **Frist:** vor dem 01.07.2027 in PROD.

## Dateien

| Datei | md5 | Zweck |
|---|---|---|
| `migration_draft.sql` | `1185011528725cbb80959dcb18a31382` | Spalten, Protokoll, Funktionsanpassungen, Vorschau, Abschluss, Pre-/Postflight |
| `rollback_draft.sql` | `62392e775d8cc90c5790c034b24084d9` | Rückweg; verweigert, sobald ein Abschluss protokolliert ist |
| `vorpruefung.sql` | `e9aebc0742502341ca08ff4b6acbb3f6` | lesende Vorprüfung vor der Ausführung |
| `test/fixture_e05.sql` | `018484e6175ae51f3316a6bab12712e1` | Tabellen, auf denen die echten E05-Migrationen aufbauen |
| `test/fixture_nachbarn.sql` | `0690d658fb23969e34250a18435a0d80` | Stand nach E21/E22, soweit 4a ihn berührt |
| `test/fixture_4a.sql` | `740e512192f1b3aef5aa2e0de8c63bfa` | Testvereine M, N und B |
| `test/dev_fassungen.py` | `f63d1f8521ba53cf0e686e9a10c89e9c` | E05-Funktionen in DEV-Fassung |
| `test/assertions.sql` | `842c1e4782ad69647b23a449f87cf5fa` | 77 Prüfungen |
| `test/run.sh` | `4bf377579aeeb006a3a074c2cc4a7d74` | Ablauf inkl. Rückweg und Gleichzeitigkeit |
| `test/e05_regression.sh` | `6e3911a96e574c18584979d1cb43e210` | E05-Bestandstests im Original und mit 4a |
| `.github/workflows/e04-paket-4a-ci.yml` | – | CI auf PostgreSQL 17.6 |

## Was die Migration ändert

| Teil | Inhalt |
|---|---|
| `e04_close_preview(saison)` | Vereinsadmin, Superadmin im Vereinskontext; nur lesend: je Mannschaft verfallende Sperren, offene Sperrausgleiche, geplante Spieltage, fehlender Trainer; frühester Tag; Prüfwert |
| `e04_close_club_season(saison, prüfwert)` | ebenso; ganz oder gar nicht; ab dem Tag nach Saisonende (EA417), EA412 bei Änderung seit der Vorschau, EA409 schon abgeschlossen, EA418 Verein nicht überführt |
| `seasons.team_name_snapshot`, `birth_cohorts_snapshot` | Name und Jahrgänge beim Abschluss (T-20), danach nicht änderbar |
| `e04_club_season_closure_log` | unveränderbares Protokoll ohne Spielernamen (T-21) |
| `award_training_behavior_event`, `schedule_early_suspension_reset` | „Saison offen“ statt „aktiv“ in überführten Vereinen (T-18) |
| sechs weitere E05-Funktionen (Karte korrigieren, Sperre umlegen, Ausnahme erteilen/zurücknehmen, Sperrausgleich stornieren, Sperren ableisten) | nach dem Vereinsabschluss gesperrt (R-12, EA416) |
| `close_team_season` | in überführten Vereinen gesperrt (T-19, EA415) |
| `e04_revert_club_migration` | nicht mehr nach einem Abschluss (R-13) |
| `e04_club_season_hints` | neuer Code `closure_due` |
| Trigger `e04_clubs_mark_migrated` | neue Vereine sofort überführt (T-24) |

Die 11 vorhandenen Funktionen werden nicht neu geschrieben: Je Funktion wird genau eine Textstelle ersetzt. Kommt sie nicht genau einmal vor oder ändern sich Rechte, bricht die ganze Migration ab.

## Bekannte Punkte

- Die sechs weiteren E05-Funktionen prüfen „Vereinssaison nicht abgeschlossen“ statt „aktiv“, damit nicht überführte Vereine sich wie heute verhalten.
- **Offen (Entscheidung PO):** Ein beim Abschluss noch offener vorzeitiger Sperrausgleich bleibt im Entwurf offen und wird angewendet, wenn der alte Spieltag später auf „durchgeführt“ gesetzt wird. Das passt nicht ganz zu R-12.
- Im neu angelegten Verein sind Termine erst möglich, wenn der Vereinsadmin eine Saison angelegt hat (EA401).
- E05-Regression: Die Pakete 01–03 enthalten nur Vorstufen der angepassten Funktionen und laufen deshalb nur im Original. `award_training_behavior_event` trägt die passende Textstelle erst ab Paket 10; sein Verhalten nach der Anpassung prüft `assertions.sql`.

## Lokal prüfen

Leere Datenbank, PG-Umgebungsvariablen mit Superuser: `E04_VARIANT=dev|prod bash docs/e04-paket-4a/test/run.sh` und `bash docs/e04-paket-4a/test/e05_regression.sh` (legt eigene Datenbanken `e05r_*` an und löscht sie wieder).

## Plan für DEV (je Schritt eigene Freigabe)

1. **Lesende Vorprüfung** mit `vorpruefung.sql`. Abbruch, wenn etwas abweicht.
2. **Migration in DEV**, Name `e04_paket_4a_season_closure_dev`, Inhalt unverändert; Ablage unter `supabase/migrations` und `supabase/rollback`, Eintrag im `DB_MIGRATION_LOG.md`.
3. **Lesende Nachkontrolle:** Objekte und Rechte, Protokoll leer, Zahlen wie in Schritt 1.
4. **Dokumentation.** Danach 4b (App), dann PROD mit eigener Freigabe.

## Rückweg

`rollback_draft.sql` stellt die Funktionstexte exakt wieder her und entfernt alle Objekte aus 4a. Er verweigert, sobald ein Abschluss protokolliert ist. Vereine, die seit 4a neu angelegt wurden, bleiben als überführt markiert.
