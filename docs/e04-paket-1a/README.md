# E04 Paket 1a – SQL-Entwurf Vereinssaison

- **Status:** Entwurf. Lokal (PostgreSQL 16) grün am 20.12.2026: alle Ablaufschritte und 69 Einzelprüfungen; nach Angleichung der Fixture an DEV (W1–W2) erneut grün. CI (PostgreSQL 17.6) grün am 20.12.2026 (Läufe 50661023726 und 50661542083). **In DEV ausgeführt am 20.12.2026 (Ledger `20261220184306`, DB-MIG-2026-E04-1A), lesend nachkontrolliert. In PROD ausgeführt am 20.12.2026 (Ledger `20261220195300`, DB-MIG-2026-E04-1A-PROD), nachkontrolliert und sichtgeprüft; Paket 1 abgeschlossen.** Abgelegt als `supabase/migrations/20261220184306_e04_paket_1a_club_seasons_dev.sql` und `supabase/rollback/20261220184306_e04_paket_1a_club_seasons_dev_rollback.sql`.
- **Grundlage:** `docs/E04_TECHNIKKONZEPT_PAKET_1_VEREINSSAISON.md` (Abschnitte 4–8, 11.1, 12–13; Entscheidungen T-01 bis T-05)
- **Löscht nichts, verändert keine bestehende Zeile, legt keine Vereinssaison an (T-02).** Für Nutzer ändert sich nichts.

## Dateien

| Datei | md5 | Zweck |
|---|---|---|
| `migration_draft.sql` | `f5872494535abe00b491241e79b444f8` | Tabellen, Regeln, Feld, Mitführung, Lesefunktionen, Rechte, Pre-/Postflight |
| `rollback_draft.sql` | `8bed6b0dc1f33b0447e6ae9f544623de` | geschützter Rückweg |
| `test/bootstrap.sql` | `d94490f782d8d7540971430ac455e486` | isolierte Fixture nach den lesend bestätigten DEV-Strukturen (V1–V3, W1–W2) |
| `test/assertions.sql` | `4f100b8e71c44c64fe7e00ed30bb41df` | Prüfungen nach der Migration |
| `test/rollback_assertions.sql` | `f8c526f9005d9a07e363bfc90058d969` | Prüfungen nach dem Rückweg |
| `test/run.sh` | `0bc1a33ef3e5308c6b280f0c5f687327` | Ablauf lokal und in der CI (inkl. Test gleichzeitiger Änderungen) |
| `.github/workflows/e04-paket-1a-ci.yml` | – | CI-Lauf auf PostgreSQL 17.6 |

## Was die Migration tut

1. **Preflight:** bricht ab, wenn Basistabellen oder Rechte-Helfer fehlen oder Objekte aus 1a schon (teilweise) existieren. Merkt sich den Stand aller bestehenden Saisons.
2. **Kennzeichen „Systemweg läuft“** (`e04_season_tx`, `e04_internal_in_progress()`), Muster wie E24 2a. Nur spätere Systemwege (Paket 2/3) setzen es; Nutzer haben keine Rechte.
3. **Tabelle `club_seasons`:** Verein, Name, Start, Ende (Pflicht), Abschlussfelder (in Paket 1 leer), Entstehung. Regeln: Name ohne Leerzeichen am Rand und nicht leer, je Verein eindeutig (ohne Groß-/Kleinschreibung); Start ≤ Ende; Verein unveränderlich; **keine Überschneidung** je Verein, geprüft beim Schreiben unter einer Sperre je Verein (T-03, ohne `btree_gist`). Beide Tage zählen zur Saison (Ende 30.06. und Start 01.07. grenzen an; Ende = Start überschneidet).
4. **Feld `seasons.club_season_id`** (leer = Altbestand) mit Löschschutz der Vereinssaison; höchstens eine Mannschaftssaison je Mannschaft und Vereinssaison.
5. **Schutz und Mitführung** (Trigger auf `seasons`): Verknüpfen oder Lösen nur im Systemweg (sonst Fehler 42501); Mannschaft und Vereinssaison müssen zum selben Verein gehören; beim Verknüpfen übernimmt die Mannschaftssaison Start und Ende; eine abweichende direkte Datumsänderung einer verknüpften Saison wird abgelehnt. Name und Aktivstatus bleiben änderbar (Mannschaftsformular, E05-Abschluss). Ändert sich die Vereinssaison, folgen alle verknüpften Mannschaftssaisons automatisch.
6. **Rechte:** RLS auf `club_seasons`; `authenticated` nur Lesen, über `e04_can_read_club_seasons`: Vereinsmitglied, Vereinsadmin/Superadmin mit Vereinskontext, Mitglied einer Mannschaft des Vereins, Superadmin/Vereinsadmin mit Mannschaftskontext. Keine Schreibrechte für Nutzer. Bestehende Policies und Rechte bleiben unverändert.
7. **Lesefunktionen** `e04_season_for_date(Mannschaft, Datum)` und `e04_current_season(Mannschaft)` (heutiges Datum, Berliner Zeit): Vereinssaison, Daten, abgeschlossen ja/nein, zugehörige Mannschaftssaison (oder leer). Nur für Berechtigte der Mannschaft bzw. des Vereins; nicht für `anon`.
8. **Postflight:** `club_seasons` leer, kein Verweis gesetzt, alle bestehenden Saisons unverändert (inkl. `updated_at`); sonst Abbruch der gesamten Transaktion.

## Geprüft (isoliert)

Zustand nach Migration (nichts verändert); Regeln (Start nach Ende, leerer Name, Leerzeichen, doppelter Name, Überschneidungen: am Grenztag, innen, außen, durch Änderung; angrenzend, Lücke und anderer Verein erlaubt; Verein unveränderlich); Verknüpfen nur im Systemweg, Datenübernahme, anderer Verein, Mannschaft ohne Verein, doppelte Zuordnung; Mitführung bei Änderung der Vereinssaison, abweichende Änderung abgelehnt, Name/Aktivstatus änderbar, Altbestand unverändert; Löschschutz; Lesen je Rolle (Trainer, Vereinsmitglied, Vereinsadmin, Superadmin mit Vereins-/Mannschafts-/ohne Kontext, fremder Verein, nicht angemeldet); Schreibschutz (Vereinsadmin, Mannschaftsadmin, Systemweg-Kennzeichen); heutige Wege unverändert (Saison anlegen/ändern/löschen ohne Verknüpfung, Termine mit und ohne Saison); „Saison zu Datum“ (erster/letzter Tag, Folgetag, Lücke, vor erster Saison, ohne Datum, ohne Mannschaftssaison, fremde Mannschaft, je Rolle, Mannschaft ohne Verein, laufende Saison); Rechte der Hilfsfunktionen, fester `search_path`; zwei gleichzeitige überschneidende Anlagen (die zweite wartet auf die Sperre und wird abgelehnt); zweite Ausführung abgebrochen; Rückweg vor 1a, mit Zuordnungen und mit Vereinssaisons abgelehnt; Rückweg entfernt 1a vollständig, bestehende Trigger/Policies bleiben; erneute Ausführung.

**Fehlerprüfungen prüfen Fehlercode und Fehlertext**, damit eine Ablehnung aus einem anderen Grund (z. B. fehlendes Leserecht) nicht als Erfolg zählt. Das hat in der ersten lokalen Ausführung eine Lücke der Fixture aufgedeckt (Leserecht auf `global_user_roles`), die behoben ist.

## Lesende Prüfung vor der DEV-Ausführung (W1–W3, 20.12.2026, DB-READ-2026-12-20-E04-03)

| ID | Ergebnis | Folge |
|---|---|---|
| W1 | `is_super_admin`, `is_team_admin(uuid)`, `is_club_member` gelesen; `is_club_member` = Mitglied in `club_members` (wie angenommen). | Fixture jetzt wortgleich DEV. |
| W2 | RLS auf allen sechs Rollen-/Kontexttabellen. `authenticated` darf `global_user_roles`, `team_member_roles`, `club_members`, `club_member_roles` lesen (eigene Zeilen bzw. als Admin), **`user_club_context` und `user_team_context` gar nicht**. | Fixture war großzügiger als DEV; angeglichen (Rechte und Leseregeln wörtlich). Die Migration liest diese Tabellen nur über `SECURITY DEFINER`-Helfer und ist nicht betroffen. Erneuter Lauf: alle 69 Prüfungen grün. |
| W3 | Keine Objekte aus 1a vorhanden; PostgreSQL 17.6; letzte Migration `20261220122447 e21_l3_restore_skip_deleted_dev`. **Neu seit E21 L3 (DEV):** Trigger `e21_guard_not_deleted` (vor dem Einfügen) auf `seasons`, `trainings`, `matchdays`. | Kein Konflikt: Er verhindert nur das erneute Einfügen gelöschter Kennungen und berührt keine Regel aus 1a. Hinweis für später: Nimmt E21 `club_seasons` in seine Listen auf, ist das ein E21-Schritt (Paket 7 / L-Pakete). |

## Rückweg

`rollback_draft.sql` entfernt nur die Objekte aus 1a. Er verweigert, solange eine Vereinssaison existiert oder eine Mannschaftssaison verknüpft ist. Nach Paket 1a allein ist beides leer; es gehen keine Daten verloren.

## Nächste Schritte (je eigene Freigabe)

1. ~~CI-Lauf auf PostgreSQL 17.6~~ – erledigt (50661023726, 50661542083).
2. ~~Lesende Prüfung der Annahmen in DEV~~ – erledigt (W1–W3).
3. ~~Ausführung in DEV mit lesender Nachkontrolle, Dokumentation~~ – erledigt 20.12.2026 (DB-MIG-2026-E04-1A).
4. ~~PROD mit eigenem Release-Plan~~ – erledigt 20.12.2026 (`docs/prod-release/E04_PAKET_1A_PROD_RELEASE_PLAN_2026-12-20.md`, Ledger `20261220195300`, DB-MIG-2026-E04-1A-PROD).
