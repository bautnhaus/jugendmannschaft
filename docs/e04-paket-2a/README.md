# E04 Paket 2a – SQL-Entwurf „Termine nach Datum einer Saison zuordnen“

- **Status:** Entwurf. Lokal (PostgreSQL 16) grün am 21.12.2026 in beiden Varianten (`is_team_member` wie DEV und wie PROD): alle Ablaufschritte und 60 Einzelprüfungen. CI (PostgreSQL 17.6) grün am 21.12.2026 in beiden Varianten (Lauf 50727256686). **In DEV ausgeführt am 21.12.2026 (Ledger `20261221045658`, DB-MIG-2026-E04-2A). In PROD ausgeführt am 21.12.2026 (Ledger `20261221210045`, DB-MIG-2026-E04-2A-PROD).**
- **Grundlage:** `docs/E04_TECHNIKKONZEPT_PAKET_2_TERMINE_NACH_DATUM.md` (Abschnitte 3–6, 8.1; Entscheidungen T-06 bis T-10). Setzt Paket 1a voraus.
- **Wirkt nur in überführten Vereinen.** Nach der Migration ist kein Verein überführt (das geschieht erst in Paket 3): Für Nutzer ändert sich nichts. Verändert keine bestehende Zeile.

## Dateien

| Datei | md5 | Zweck |
|---|---|---|
| `migration_draft.sql` | `7ede44cce8c0855f1a60abcc9a587fb4` | Kennzeichen, Regeln, Schutz, Lesefunktionen, Mannschaftsformular-Funktionen, Pre-/Postflight |
| `rollback_draft.sql` | `41255b5a4fb6a64c178ae2c20b834fb9` | geschützter Rückweg (Funktionstexte DEV; PROD-Fassung mit PROD-Text) |
| `test/fixture_2a.sql` | `836adc696457b748971c041d4e5a05ca` | Ergänzung der Fixture aus 1a; Funktionstexte wörtlich DEV |
| `test/prod_is_team_member.sql` | `bfcb291b5856e53ab4a501f0cb6a72e7` | zweiter Lauf mit der PROD-Fassung von `is_team_member(uuid)` |
| `test/assertions.sql` | `a0d4f3d1bf52ef61cebda54f37101013` | 54 Prüfungen nach der Migration |
| `test/rollback_assertions.sql` | `210c03b44f5e50ec4bfaebfce91f390f` | 6 Prüfungen nach dem Rückweg |
| `test/run.sh` | `6468c25bd7f9c8f642d76ce4ca43191d` | Ablauf inkl. Parallel-Test und Rückweg |
| `.github/workflows/e04-paket-2a-ci.yml` | – | CI auf PostgreSQL 17.6, beide Varianten |

## Was die Migration anlegt

1. **Kennzeichen „Verein überführt“** (`club_season_migration`): leer; Lesen für Berechtigte, Schreiben nur über den Systemweg (Paket 3).
2. **Mannschaftssaison sicherstellen** (`e04_ensure_team_season`, intern): legt beim ersten Termin die Mannschaftssaison zur Vereinssaison an (Name, Start, Ende; aktiv nur, wenn sie heute läuft und keine andere aktiv ist), mit Sperre je Mannschaft. Gleichnamige, nicht zugeordnete Saison → Ablehnung EA405.
3. **Regel auf Trainings und Spieltagen** (`e04_trainings_season_guard`, `e04_matchdays_season_guard`, vor dem Schreiben), nur im überführten Verein: Saison aus dem Datum, mitgeschickte Saison zählt nicht. Ablehnungen: EA401 keine Saison, EA402 abgeschlossen, EA403 Verschieben über die Saisongrenze, EA404 Saison direkt geändert. Status, Uhrzeit usw. bleiben frei änderbar.
4. **Schutz der Mannschaftssaisons** (`e04_seasons_migrated_guard`), nur im überführten Verein: Anlegen, Umbenennen, Löschen nur über den Systemweg (EA406). „Aktiv“ (E05-Abschluss) und die Datumsmitführung aus Paket 1 bleiben möglich; Löschen einer ganzen Mannschaft nimmt ihre Saisons weiter mit.
5. **Lesefunktionen** `e04_team_season_calendar(team)` und `e04_club_season_calendar(club)`: überführt ja/nein, alle Vereinssaisons mit „abgeschlossen“, laufende Saison. Nur für Berechtigte.
6. **Mannschaftsformular-Funktionen** `admin_create_team`, `admin_update_team_details`: Text wie DEV; geändert ist nur, dass sie im überführten Verein keine Saison anlegen, umbenennen oder deaktivieren. Der Preflight prüft die Prüfsummen von DEV und PROD (DB-READ-2026-12-20-E04-07) und bricht bei unbekanntem Stand ab.

## Rückweg

`rollback_draft.sql` verweigert, sobald ein Verein überführt ist. Sonst entfernt er alle Objekte aus 2a und stellt die beiden Funktionen wörtlich wieder her (Prüfsumme im Postflight). Paket 1a bleibt.

## Nächste Schritte (je eigene Freigabe)

1. ~~CI-Lauf auf PostgreSQL 17.6 (beide Varianten)~~ – erledigt (50727256686).
2. ~~Ausführung in DEV mit lesender Nachkontrolle; Dokumentation~~ – erledigt (Ledger `20261221045658`).
3. App-Teil 2b (Entwurf mit Vorschau), danach DEV-Praxistest mit einem Testverein, der nur in DEV als überführt markiert wird.
4. ~~PROD mit eigenem Release-Plan~~ – 2a in PROD 21.12.2026 (`docs/prod-release/E04_PAKET_2_PROD_RELEASE_PLAN_2026-12-21.md`).
