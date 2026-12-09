# AP-BR02 Etappe A1 – PROD nur lesen (09.12.2026)

- **Umgebung:** PROD `qdugtpzgefpswnnqbusd`. **Nur lesende Abfragen** (`information_schema`, `pg_proc`, `storage.buckets`, Migrations-Ledger, Liste der Edge Functions). Keine Inhalte aus Mannschaftstabellen gelesen, nichts geändert.
- **Freigabe:** Nutzer am 09.12.2026: „Freigabe erteilt“.
- **Plan:** `AP_BR02_ETAPPE_A_BACKUP_PROD_PLAN_2026-12-09.md`, Abschnitt 2.2.

## Ergebnis

| Prüfung | Ergebnis |
|---|---|
| Tabellen und Spalten, die `create-backup-package` liest (29 Backup-Tabellen + `clubs`, `global_user_roles`, `team_members`, `club_members`, `profiles`; 274 Spalten) | **alle vorhanden** (0 fehlend) |
| `public.is_team_admin(uuid)` | vorhanden, SECURITY DEFINER, EXECUTE `authenticated` ja, `anon` nein, md5 `f983aaebc7db5fcbb9284ffacc280b2c` |
| `public.can_manage_club_context(uuid)` | vorhanden, SECURITY DEFINER, EXECUTE `authenticated` ja, `anon` nein, md5 `1f58aea2abfa37123ebcbf2002339b33` |
| `public.is_super_admin()`, `is_club_admin(uuid)`, `is_club_member(uuid)` | vorhanden, SECURITY DEFINER, `authenticated` ja, `anon` nein |
| `private.can_view_club_asset(uuid)` (Wappen-Leseregel, alter Stand) | vorhanden, md5 `9e2568446385d6c6b3b20a1fb86f142a` (ohne Superadmin-Zweig; DB-MIG-2026-IMGSEC03-SA nicht in PROD) |
| Storage-Buckets `player-photos`, `profile-avatars`, `club-assets` | vorhanden, alle privat |
| Edge Functions in PROD | nur `invite-member` (v1) und `invite-trainer` (v3). **`create-backup-package` existiert nicht** → A3 legt sie neu an. Auch `ap-br02-restore-preview`/`-apply` fehlen (Etappe B). |
| Schema `ap_br02_private` | **nicht vorhanden** → keine Restore-Migration in PROD (Etappe B: alle AP-BR02-Migrationen ab `20261204063000` nötig) |
| Migrations-Ledger | 31 Einträge; letzte: AP02-Superadmin-Kontext und IMG-SEC-01/02/03 PROD (20.11.2026); keine AP-BR02-Einträge |

## Weitere Prüfung im Code

- Neue Backend-Aufrufe der App seit `main`: `create-backup-package` (A3), `ap-br02-restore-preview`/`-apply` (in PROD per `RESTORE_ENABLED` aus), Lesezugriffe auf vorhandene Tabellen. `get_super_admin_clubs` nutzt `main` bereits.

## Bewertung

Keine Abweichung, die Etappe A verhindert. A3 (Funktion neu anlegen) und A4 (App) können nach Freigabe folgen.
