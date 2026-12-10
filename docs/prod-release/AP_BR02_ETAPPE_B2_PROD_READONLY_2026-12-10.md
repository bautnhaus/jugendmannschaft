# AP-BR02 Etappe B2 – PROD nur lesen: Voraussetzungen der 9 Migrationen (10.12.2026)

**Freigabe:** Nutzer am 10.12.2026: „Freigabe erteilt“ (B2: PROD lesen, dazu dieselben Vergleichswerte in DEV lesen).
**Art:** nur SELECT auf Systemkatalog, Storage-Policies und Migrations-Ledger in PROD `qdugtpzgefpswnnqbusd` und DEV `pzazqvvoruqnqhcorbwx`. Keine Änderung.
**Abfrage:** `tools/ap-br02-local-sql/b2-prerequisites.sql` (plus gezielte Nachlesung der abweichenden Funktionskörper).

## Ergebnis

| Prüfung | PROD | Bewertung |
|---|---|---|
| Bausteine der Wiederherstellung (Schema `ap_br02_private`, Funktionen `ap_br02_*`, Tabellen `restore_*`) | keine vorhanden | ok, keine Namenskonflikte |
| `auth.users`, `public.clubs`, `public.teams`, `gen_random_uuid()` | vorhanden | ok (Vorabprüfung Migration 1) |
| 26 genutzte Tabellen: Spalten (Name, Typ, NOT NULL, Default) | alle 26 gleich DEV | ok |
| Prüfregeln/Fremdschlüssel | gleich DEV bis auf `clubs` (DEV hat zusätzlich eine Prüfregel für den Trainingsort), `club_members.club_id` und `teams.club_id` (PROD: Löschweitergabe CASCADE/SET NULL, DEV: RESTRICT) | ohne Einfluss: die Wiederherstellung löscht nie und schreibt nicht in `clubs`/`club_members`/`teams` |
| Trigger (Namen und Definition) | auf allen 26 Tabellen gleich DEV | ok |
| Trigger an `matchday_players` beim Einfügen: `prevent_suspended_matchday_nomination`, `require_active_player_for_new_assignment`, `epic23_fulfill_nomination_reminder`, `e05_cancel_early_reset_on_nomination` | gleiche Logik; zwei davon wörtlich gleich, zwei nur andere Formatierung/Kommentare (Körper gelesen) | ok – Vorschau-Planer und Apply-RPC bilden genau diese Logik nach |
| Trigger mit echter Logik-Abweichung | `protect_player_active_status` (PROD ohne Superadmin-Zweig), `epic23_reopen_nomination_reminder_on_delete`, `enforce_single_team_membership`, `log_team_role_change`, `prevent_last_team_admin_removal` | ohne Einfluss: greifen bei Ändern von `players.active`, beim Löschen von Nominierungen bzw. bei Mannschaftsrollen – nichts davon macht die Wiederherstellung |
| Berechtigungs-Hilfen `is_team_admin(uuid)`, `can_manage_club_context(uuid)`, `is_club_admin(uuid)` | inhaltlich gleich DEV (nur Zeilenenden/Leerraum) | ok (von der Vorschau genutzt) |
| `is_super_admin()`, `is_club_member(uuid)`, `is_team_admin(uuid,uuid)` | gleiche Logik, andere Schreibweise (Körper gelesen) | ok |
| Wappenregel: Policy `club_assets_select_scoped` nutzt `private.can_view_club_asset` | vorhanden | ok (Vorabprüfung Wappen-Migration) |
| Ledger PROD, letzter Eintrag | `20261120230220 img_sec_03_private_profile_and_club_asset_buckets_prod` | keine AP-BR02-Einträge |
| PostgreSQL | PROD 17.0.11, DEV 17.0.6 | ok |

## Wichtiger Befund: Wappenregel in PROD heute anders als der DEV-Altstand

PROD heute (`private.can_view_club_asset`):

```sql
select auth.uid() is not null and p_club_id is not null and (
  (not public.is_super_admin() and public.is_club_member(p_club_id))
  or public.is_club_admin(p_club_id)
);
```

Der Superadmin sieht Wappen in PROD heute also nur bei Vereinen, in denen er Vereinsadmin ist. Die Wappen-Migration (B4) ersetzt das durch: Mitglied **oder** Vereinsadmin **oder** Superadmin. Die bisherige DEV-Rückbaudatei würde PROD daher nicht in den heutigen Stand zurückversetzen. Neu angelegt: `supabase/rollback/20261209210000_img_sec_03_superadmin_view_club_assets_prod_rollback.sql` mit dem wörtlichen PROD-Stand.

**Bewertung:** B2 bestanden. Keine Abweichung, die die 9 Migrationen oder die Wiederherstellung in PROD beeinflusst. Die Abweichungen zwischen PROD und DEV außerhalb von AP-BR02 sind älter und gehören nicht zu diesem Arbeitspaket.
