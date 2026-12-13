# E24 Paket 1 – PROD-Release-Vorbereitung (Zugehörigkeitszeiträume)

- **Stand:** 13.12.2026
- **Status:** P1–P3 erledigt (13.12.2026): 1a in PROD ausgeführt, Ledger `20261213144456`. P4 erledigt: „Deploy PROD“ Lauf 49123620650 erfolgreich, `main` = `develop` = `d221a3e`. P5 vom Product Owner bestätigt. **Paket 1 in PROD abgeschlossen.**
- **PROD-Projekt:** `qdugtpzgefpswnnqbusd` („Jugendmannschaft“). DEV: `pzazqvvoruqnqhcorbwx`.
- **Grundlage:** `docs/SUPABASE_CHANGE_CONTROL.md` Abschnitt 7; `docs/E24_TECHNIKKONZEPT_ZUGEHOERIGKEITSZEITRAEUME.md`.

## 1. Umfang

| Teil | Inhalt | Wirkung für Nutzer |
|---|---|---|
| 1a – Datenbank | neue Tabelle `player_team_memberships`, Befüllung je Spieler, Automatik bei Spieleranlage, Leserechte | keine |
| 1b – App | `index.html`: Eintrittsprüfung über Zeiträume, Sicherheitsnetz `created_at` | keine (Ergebnisse identisch) |

**Reihenfolge:** erst 1a, dann 1b. 1b ist auch ohne 1a unschädlich (Sicherheitsnetz), soll aber erst nach 1a live gehen, damit PROD wie DEV getestet läuft.

## 2. DEV-Nachweise

- 1a: DB-MIG-2026-E24-1A (Ledger DEV `20261213131307`), Postflight 46/46, Praxistest neuer Spieler bestanden (DB-READ-2026-12-13-02), isolierte CI PostgreSQL 17.6 Lauf 49113474974.
- 1b: Commit `0d4a094`, DEV-Deploy 49115820590, Vergleich alt/neu 14.594 Fälle ohne Abweichung, iPhone-Praxistest bestätigt.

## 3. Quellen für PROD

| Datei | md5 |
|---|---|
| `supabase/migrations/20261213160000_e24_paket_1a_player_team_memberships_prod.sql` | `a3dfb88d2b1e6bca64574a567477b695` |
| `supabase/rollback/20261213160000_e24_paket_1a_player_team_memberships_prod_rollback.sql` | `9c4600471139f34ad38749e1cfaa05c5` |

Rumpf ab Zeile 4 identisch mit der in DEV ausgeführten Datei `20261213140000_…_dev.sql`; nur die Statuszeilen unterscheiden sich.

**App-Abgleich `main` ↔ `develop` (13.12.2026):** `main` = `d7d36c8` (Design-System-Release). Einzige App-Änderung seitdem: `0d4a094` (E24 1b, `index.html` +19/−2). Alle übrigen Commits seitdem sind Dokumentation. Vor dem Deploy erneut prüfen, dass keine weitere App-Änderung hinzugekommen ist.

## 4. Schritt P1 – PROD-Vorprüfung (nur lesend)

Zweck: bestätigen, dass PROD dieselben Voraussetzungen wie DEV hat. Nur Systemkatalog und Anzahlen, keine Personendaten.

```sql
select
 to_regclass('public.player_team_memberships') as ptm_exists,                       -- erwartet: null
 (select count(*) from public.players) as players,
 (select count(*) from public.players where team_id is null or created_at is null) as players_incomplete,  -- erwartet: 0
 (select json_agg(t.tgname order by t.tgname) from pg_trigger t where t.tgrelid='public.players'::regclass and not t.tgisinternal) as player_triggers,  -- erwartet: die 4 aus DEV
 (select json_agg(json_build_object('f',p.proname,'md5',md5(pg_get_functiondef(p.oid))) order by p.proname, md5(pg_get_functiondef(p.oid)))
    from pg_proc p join pg_namespace n on n.oid=p.pronamespace
   where n.nspname='public' and p.proname in ('prevent_player_team_change','is_team_member','has_selected_team_context','protect_player_active_status','set_updated_at','cleanup_matchday_recommendations_before_player_delete')) as fn_md5,
 to_regprocedure('public.is_team_member(uuid)') is not null as has_is_team_member,
 to_regprocedure('public.has_selected_team_context(uuid)') is not null as has_ctx,
 to_regclass('auth.users') is not null as has_auth_users,
 (select json_agg(json_build_object('p',policyname,'cmd',cmd,'q',qual) order by policyname) from pg_policies where schemaname='public' and tablename='players') as player_policies,
 (select max(version) from supabase_migrations.schema_migrations) as last_ledger;
```

Vergleichswerte DEV (Funktions-md5, 13.12.2026): `prevent_player_team_change` `2a795fdf…`, `has_selected_team_context` `9670d25a…`, `is_team_member` `001e9061…` und `b5bacb86…` (zwei Signaturen), `protect_player_active_status` `3b060256…`, `set_updated_at` `4a0f39f0…`, `cleanup_matchday_recommendations_before_player_delete` `ed67a5d1…`. Abweichungen werden bewertet, bevor es weitergeht; sie sind kein automatischer Abbruch, aber ein Haltepunkt.

**Ergebnis P1 (13.12.2026): bestanden**, siehe `DB_MIGRATION_LOG.md` DB-READ-2026-12-13-03. Tabelle fehlt, 42 Spieler vollständig, gleiche Trigger und gleich aufgebaute Leserechte wie DEV, Ledger `20261210072722`. Einige Funktions-md5 weichen ab; das sind ältere, bekannte DEV/PROD-Unterschiede, die Paket 1a weder nutzt noch ändert. Die neuen Leserechte stützen sich auf dieselben PROD-Hilfsfunktionen wie die heutigen Leserechte auf `players`.

## 5. Schritt P2 – Sicherung

Supabase Free bietet keine bestätigte Point-in-Time-Wiederherstellung (dokumentierte Plan-Einschränkung). Empfehlung wie beim AP-BR02-Release (B3): vor P3 ein frisches Backup der PROD-Mannschaften über die App-Sicherung erstellen. Paket 1a verändert keine bestehenden Daten; die Sicherung ist reine Vorsicht.

## 6. Schritt P3 – 1a in PROD ausführen

- Supabase-MCP `apply_migration`, Name `e24_paket_1a_player_team_memberships_prod`, Inhalt = Datei aus Abschnitt 3 unverändert.
- Die Migration prüft sich selbst (Preflight und Postflight in derselben Transaktion; bei Abweichung wird nichts übernommen).
- **Nachkontrolle (lesend):**

```sql
select
 (select json_agg(json_build_object('v',version,'n',name)) from supabase_migrations.schema_migrations where name like 'e24_%') as ledger,
 (select count(*) from public.players) as players,
 (select count(*) from public.player_team_memberships) as memberships,
 (select count(*) from public.players p left join public.player_team_memberships m on m.player_id=p.id
   where m.id is null or m.team_id<>p.team_id or m.valid_from<>p.created_at or m.valid_to is not null or m.start_reason<>'initial') as deviations,  -- erwartet: 0
 (select json_agg(tgname order by tgname) from pg_trigger where tgrelid='public.players'::regclass and not tgisinternal) as player_triggers,  -- erwartet: 4 bisherige + 2 e24_
 (select json_build_object('rls',relrowsecurity,'force',relforcerowsecurity) from pg_class where oid='public.player_team_memberships'::regclass) as rls,
 (select json_agg(json_build_object('g',grantee,'p',privilege_type) order by grantee,privilege_type) from information_schema.role_table_grants
   where table_schema='public' and table_name='player_team_memberships' and grantee in ('anon','authenticated','PUBLIC')) as client_grants,  -- erwartet: nur authenticated SELECT
 (select json_agg(json_build_object('f',p.proname,'md5',md5(pg_get_functiondef(p.oid)),'acl',p.proacl::text)) from pg_proc p
   where p.proname in ('e24_create_initial_membership','e24_sync_initial_membership_start')) as functions;  -- md5 wie DEV: 7f145034… / 119260f1…
```

- Dokumentation: neuer Eintrag in `DB_MIGRATION_LOG.md` (PROD getrennt von DEV) und `DB_CHANGELOG.md`.

**Ergebnis P3 (13.12.2026): ausgeführt und nachkontrolliert**, siehe DB-MIG-2026-E24-1A-PROD. 42 Spieler = 42 Zeiträume, 0 Abweichungen; Rechte, Trigger und Funktions-md5 wie DEV.

## 7. Schritt P4 – 1b in PROD veröffentlichen

- Unmittelbar davor: `main..develop` erneut prüfen (nur erwartete App-Änderung `0d4a094`, keine Fremd-Commits an `index.html`).
- Ablauf „Deploy PROD“ (`workflow_dispatch`) auf dem geprüften `develop`-Stand starten; er stellt `main` per Fast-Forward nach und veröffentlicht.
- Rückweg vorher festhalten: „Rollback PROD“ mit Vorgabe `d7d36c8`.

**Ergebnis P4 (13.12.2026):** Freigabe „Ja“. Unmittelbar davor geprüft: einzige App-Änderung `main..develop` = `0d4a094`, Fast-Forward möglich. Lauf 49123620650 `success`; `main` per Fast-Forward von `d7d36c8` auf `d221a3e`. Rückweg: „Rollback PROD“ auf `d7d36c8`.

## 8. Schritt P5 – Sichtprüfung in PROD (iPhone)

1. Spielerliste „Anwesenheit“: Quoten wie vor dem Release.
2. Spieltag, Sortierung „Kaderempfehlung“: Reihenfolge wie vorher.
3. Spielerkarte → „Ereignisse“: Trainingsliste beginnt am selben Tag wie vorher.
4. Optional: neuen Testspieler anlegen → lesende Prüfung, dass sein Zeitraum entstanden ist (danach Testspieler wieder aus dem Kader nehmen).

Tipp: Vor dem Release von 1–3 je einen Wert notieren oder einen Bildschirmfoto machen, damit der Vergleich leicht fällt.

**Ergebnis P5 (13.12.2026):** Product Owner nach Vergleich mit Bildschirmfotos von vorher: „Sieht so aus“ (keine Abweichung festgestellt). Kein Rückweg nötig.

## 9. Rückweg

In umgekehrter Reihenfolge, jeweils nur nach Freigabe:
1. 1b: „Rollback PROD“ auf `d7d36c8` (veröffentlicht den früheren App-Stand, ohne `main`, `develop` oder Datenbank zu ändern).
2. 1a: `supabase/rollback/20261213160000_e24_paket_1a_player_team_memberships_prod_rollback.sql` (entfernt nur Tabelle, Trigger und Funktionen aus 1a; bricht ab, falls nicht ableitbare Zeiträume existieren).

## 10. Freigaben

| Schritt | Freigabe |
|---|---|
| P1 PROD-Vorprüfung (lesend) | erteilt und bestanden (13.12.2026) |
| P2 Sicherung erstellt | erledigt (Product Owner, 13.12.2026) |
| P3 1a in PROD | erteilt und ausgeführt (13.12.2026) |
| P4 1b Deploy PROD | erteilt und ausgeführt (13.12.2026, Lauf 49123620650) |
| P5 Sichtprüfung | bestätigt (Product Owner, 13.12.2026) |
