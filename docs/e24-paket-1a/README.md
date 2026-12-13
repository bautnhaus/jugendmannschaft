# E24 Paket 1a – SQL-Entwurf Zugehörigkeitszeiträume

- **Status:** CI grün (Lauf 49113474974, PostgreSQL 17.6, 13.12.2026). **In Supabase DEV ausgeführt am 13.12.2026** als `supabase/migrations/20261213140000_e24_paket_1a_player_team_memberships_dev.sql` (Ledger-Version `20261213131307`), Nachweis DB-MIG-2026-E24-1A. **In PROD ausgeführt am 13.12.2026** als `supabase/migrations/20261213160000_e24_paket_1a_player_team_memberships_prod.sql` (Ledger-Version `20261213144456`), Nachweis DB-MIG-2026-E24-1A-PROD.
- **Grundlage:** `docs/E24_TECHNIKKONZEPT_ZUGEHOERIGKEITSZEITRAEUME.md` (Abschnitte 4–8, 11.1, 12–13, Entscheidungen T-01 bis T-03)
- **Stand:** 13.12.2026

## Dateien

| Datei | Zweck |
|---|---|
| `migration_draft.sql` | Tabelle `player_team_memberships`, Integritätsregeln, Befüllung, Automatik (Trigger auf `players`), RLS/Rechte, Postflight |
| `rollback_draft.sql` | geschützter Rückweg; entfernt nur die Objekte aus 1a und bricht ab, falls nicht ableitbare Zeiträume existieren |
| `test/bootstrap.sql` | isolierte Fixture nach den lesend bestätigten DEV-Strukturen (V1–V6) |
| `test/assertions.sql` | 22 Prüfungen nach der Migration |
| `test/rollback_assertions.sql` | 6 Prüfungen nach dem Rückweg |
| `.github/workflows/e24-paket-1a-ci.yml` | CI-Lauf; zusätzlich Prüfung, dass eine zweite Ausführung abgebrochen wird |

## Was die Migration tut

1. **Preflight:** bricht ab, wenn benötigte Objekte fehlen, die Tabelle schon existiert, die Schutzregel `prevent_player_team_change` fehlt oder Spieler ohne `team_id`/`created_at` existieren.
2. **Tabelle** mit den Feldern aus Konzept Abschnitt 4. Regeln: Ende nach Beginn; Ende und Endgrund nur gemeinsam; höchstens ein offener Zeitraum je Spieler; **nur Paket 1:** ausschließlich offene `initial`-Zeiträume (`ptm_paket1_initial_open`).
3. **Befüllung:** je Spieler (aktiv und inaktiv, T-01) ein offener Zeitraum ab `players.created_at` in `players.team_id`. In DEV laut V5: 46 Zeiträume.
4. **Automatik:** `AFTER INSERT` auf `players` legt den ersten Zeitraum an; `AFTER UPDATE OF created_at` zieht den Beginn nach. Beide Funktionen `SECURITY DEFINER` mit festem `search_path`, nicht für `anon`/`authenticated` ausführbar.
5. **Rechte:** RLS aktiv (nicht erzwungen, wie E23); `authenticated` nur `SELECT`; Leseregeln wie `players`: `is_team_member(team_id)` oder `has_selected_team_context(team_id)`. Keine Schreibrechte für Nutzer.
6. **Postflight:** Anzahl Spieler = Anzahl Zeiträume, 0 Abweichungen bei Mannschaft und Beginn; sonst Abbruch der gesamten Transaktion.

## Bewusst nicht enthalten

- Änderungen an `players`, an `prevent_player_team_change`, an E05/E23 oder an bestehenden Policies.
- Backup-Aufnahme (T-03: erst Paket 2). Eine spätere AP-BR02-Abdeckungsprüfung wird die neue Tabelle als „ableitbar, nicht gesichert“ führen müssen.
- Erweiterung `btree_gist` (V4: in Paket 1 nicht nötig).

## Nächste Schritte (je eigene Freigabe)

1. ~~CI-Lauf grün~~ – erledigt (49113474974).
2. ~~DEV-Ausführung~~ – erledigt 13.12.2026 (DB-MIG-2026-E24-1A).
3. ~~Paket 1b (App)~~ – erledigt 13.12.2026 in DEV (Commit `0d4a094`, iPhone-Praxistest bestätigt).
4. PROD: 1a erledigt (13.12.2026); 1b nur nach gesonderter Freigabe.
