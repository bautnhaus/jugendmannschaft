# E21 Löschfristen Paket L6a – PROD-Release-Plan

- **Stand:** 21.12.2026
- **Status:** **Abgeschlossen 21.12.2026.** R1 bestanden (DB-READ-2026-12-21-03), R2 Sicherung, R3/R4 (DB-MIG-2026-E21-L6a-PROD, Ledger `20261221175223`), R5 Edge Function (SUPA-2026-030), R6 Schlüssel durch den Product Owner, R7 Trockenläufe 0/0 und 0/0 (DB-PROD-2026-12-21-01); R8 entfällt, R9 nicht nötig. Weitere Läufe nur auf Freigabe.
- **PROD-Projekt:** `qdugtpzgefpswnnqbusd`. DEV: `pzazqvvoruqnqhcorbwx`.
- **Grundlage:** `docs/e21-loeschfristen/l6a/KONZEPT.md` (L6a-F1 bis L6a-F7), `docs/e21-loeschfristen/l6a/README.md`. Voraussetzung: L1 und L2 in PROD (vorhanden).
- **Wichtig:** Das Einspielen löscht nichts. Gelöscht wird nur bei einem echten Lauf, und der braucht vorher Trockenlauf, Deine Freigabe der Zahlen und eine eigene Freigabe.

## 1. Umfang

| Teil | Inhalt | Wirkung für Nutzer |
|---|---|---|
| Datenbank | `e21_private.retention_run_l6a`, `public.e21_l6a_photo_plan`, `public.e21_l6a_photo_finish`; nur für das System aufrufbar, kein Zeitplan | keine, solange kein Lauf aufgerufen wird |
| Edge Function | `e21-retention-photos` (ohne JWT-Prüfung, nur mit Schlüssel `E21_RETENTION_SECRET`) | keine |
| GitHub-Ablauf | „E21 Fotolauf“ ist schon auf `main` (Deploy PROD Lauf 50794279830); für PROD fehlt nur das Secret `E21_RETENTION_SECRET_PROD` | keine |
| App | keine Änderung | – |

## 2. DEV-Nachweise

| Nachweis | Ergebnis |
|---|---|
| Isolierte Tests | lokal PostgreSQL 16 + Deno grün (38 Datenbank-Prüfungen, 8 Deno-Tests); CI PostgreSQL 17.6 grün (Lauf 50747995405) |
| DEV Datenbank | DB-MIG-2026-E21-L6a, Ledger `20261221113229` |
| DEV Edge Function | SUPA-2026-029, Version 1, beide Dateien bytegleich mit Git |
| DEV-Praxistest | **bestanden 21.12.2026** (DB-DEV-2026-12-21-01 bis -03): Trockenläufe 1/0 und 1/0; echter Lauf: 1 Notiz geleert, 1 Datei gelöscht, 1 Verweis geleert, 0 Fehler; App: „Foto und Notiz sind weg“; Vorschau einer älteren Sicherung: „Weicht ab – bleibt wie heute“, Notiz wird nicht zurückgeholt |

## 3. Quellen für PROD

| Datei | md5 |
|---|---|
| `supabase/migrations/20261221110000_e21_l6a_photos_notes_prod.sql` | Datei `575f2170fb8d46b125349837f7c78461`; Rumpf ab Zeile 3 `e1f048f1e169aa167c7fc72f69a18ef0` = DEV-Datei |
| `supabase/rollback/20261221110000_e21_l6a_photos_notes_prod_rollback.sql` | Datei `f52f12d2b9c0dbe043f1d74b72998066`; Rumpf ab Zeile 2 `8b8b34f2840d6ca15d84b6fa725d6ca5` = DEV-Rückweg |
| `supabase/functions/e21-retention-photos/index.ts` | `314e634e…` (wie DEV) |
| `supabase/functions/e21-retention-photos/retention-photos-logic.ts` | `4dbdc0ab…` (wie DEV) |

Die Migration bricht selbst ab, wenn der Ausgangszustand nicht stimmt (L1/L2 fehlt, L6a schon da, Spalten oder Trigger `players_updated_at` fehlen).

## 4. Schritte

| Schritt | Inhalt | Art | Freigabe |
|---|---|---|---|
| R1 | Vorprüfung (Abschnitt 5) | nur lesen | eigene |
| R2 | Sicherung: Product Owner erstellt in der PROD-App eine Sicherung und bestätigt sie | App | – |
| R3 | `apply_migration`, Name `e21_l6a_photos_notes_prod` | Schreiben | eigene |
| R4 | Nachkontrolle (Abschnitt 6) | nur lesen | eigene (gemeinsam mit R3 möglich) |
| R5 | Edge Function in PROD bereitstellen (`verify_jwt=false`) und gelesene Fassung bytegenau mit Git vergleichen | Bereitstellen | eigene |
| R6 | Product Owner legt einen **neuen** Schlüssel an (nicht den aus DEV) und hinterlegt ihn als Supabase-Secret `E21_RETENTION_SECRET` in PROD und als GitHub-Secret `E21_RETENTION_SECRET_PROD`; nie im Chat | Einstellung | – |
| R7 | Trockenläufe: `select e21_private.retention_run_l6a();` und „E21 Fotolauf“ mit `prod` / `dry_run` – zählen nur, je eine Protokollzeile | zählen | eigene |
| R8 | Entscheidung über die Zahlen: Gehören Einträge des PROD-Testvereins dazu, die bleiben sollen, wird vorher eine Sperre gesetzt (eigener Schritt) | Entscheidung | Product Owner |
| R9 | Nur wenn R7 etwas Fälliges zeigt und R8 es freigibt: echte Läufe mit genau den Zahlen aus R7, vorher/nachher zählen | **Löschen** | eigene |

**Kein Praxistest mit erfundenen Daten in PROD:** Den Nachweis liefert DEV.

## 5. R1 – Vorprüfung (nur lesen)

Liest nur Aufbau und Anzahlen, keine Namen, Notiztexte oder Bilder. Erwartung: L1/L2 da (4), L6a nicht da (0), Spalten 6 und 3, Trigger `players_updated_at` und `protect_objects_delete` je 1, letzte Ledger-Version `20261220210846` (L4 PROD) oder eine bekannte spätere Migration.

```sql
select 'L1/L2 vorhanden (4 erwartet)' as pruefung,
       ((to_regclass('e21_private.player_retention') is not null)::int + (to_regclass('e21_private.retention_runs') is not null)::int
      + (to_regclass('e21_private.legal_holds') is not null)::int + (to_regprocedure('e21_private.player_held(uuid,uuid)') is not null)::int)::text as wert
union all select 'L6a schon vorhanden (0 erwartet)',
       ((to_regprocedure('e21_private.retention_run_l6a(boolean,jsonb)') is not null)::int
      + (to_regprocedure('public.e21_l6a_photo_plan(boolean,jsonb)') is not null)::int
      + (to_regprocedure('public.e21_l6a_photo_finish(jsonb,text[],jsonb,integer)') is not null)::int)::text
union all select 'Spalten players (6 erwartet)', count(*)::text from information_schema.columns
  where table_schema = 'public' and table_name = 'players'
    and column_name in ('id', 'team_id', 'notes', 'photo_path', 'photo_data', 'updated_at')
union all select 'Spalten storage.objects (3 erwartet)', count(*)::text from information_schema.columns
  where table_schema = 'storage' and table_name = 'objects' and column_name in ('bucket_id', 'name', 'created_at')
union all select 'Trigger players_updated_at (1 erwartet)', count(*)::text from pg_trigger
  where tgrelid = 'public.players'::regclass and tgname = 'players_updated_at' and not tgisinternal
union all select 'Trigger protect_objects_delete (1 erwartet)', count(*)::text from pg_trigger
  where tgrelid = 'storage.objects'::regclass and tgname = 'protect_objects_delete' and not tgisinternal
union all select 'Spieler gesamt', count(*)::text from public.players
union all select 'Spieler mit Notiz', count(*)::text from public.players where coalesce(btrim(notes), '') <> ''
union all select 'Spieler mit Foto-Datei', count(*)::text from public.players where photo_path is not null
union all select 'Spieler mit Foto Altspalte', count(*)::text from public.players where photo_data is not null
union all select 'Dateien in player-photos', count(*)::text from storage.objects where bucket_id = 'player-photos'
union all select 'fällig Notiz (Vorschau)', count(*)::text
   from public.players p join e21_private.player_retention r on r.player_id = p.id
  where coalesce(btrim(p.notes), '') <> ''
    and (r.deactivated_at < now() - interval '30 days' or r.notes_updated_at < now() - interval '12 months')
    and not e21_private.player_held(p.id, p.team_id)
union all select 'fällig Foto-Datei (Vorschau)', count(*)::text
   from public.players p join e21_private.player_retention r on r.player_id = p.id
  where p.photo_path is not null and r.deactivated_at < now() - interval '30 days'
    and not e21_private.player_held(p.id, p.team_id)
union all select 'fällig Foto Altspalte (Vorschau)', count(*)::text
   from public.players p join e21_private.player_retention r on r.player_id = p.id
  where p.photo_data is not null and r.deactivated_at < now() - interval '30 days'
    and not e21_private.player_held(p.id, p.team_id)
union all select 'Dateien ohne Verweis (gesamt)', count(*)::text from storage.objects o
  where o.bucket_id = 'player-photos' and not exists (select 1 from public.players p where p.photo_path = o.name)
union all select 'aktive Sperren', count(*)::text from e21_private.legal_holds where released_at is null
union all select 'letzte Ledger-Versionen', string_agg(version || ' ' || name, ', ' order by version desc)
   from (select version, name from supabase_migrations.schema_migrations order by version desc limit 3) m;
```

## 6. R4 – Nachkontrolle (nur lesen)

Erwartung: L6a-Funktionen 3; `authenticated` darf nichts aufrufen (`false/false/false`); `service_role` darf Foto-Plan und Foto-Abschluss (`true/true`), den Notiz-Lauf nicht (`false`); `anon` darf Foto-Plan nicht (`false`); neueste Ledger-Version = `e21_l6a_photos_notes_prod`.

```sql
select 'L6a-Funktionen (3 erwartet)' as pruefung,
       ((to_regprocedure('e21_private.retention_run_l6a(boolean,jsonb)') is not null)::int
      + (to_regprocedure('public.e21_l6a_photo_plan(boolean,jsonb)') is not null)::int
      + (to_regprocedure('public.e21_l6a_photo_finish(jsonb,text[],jsonb,integer)') is not null)::int)::text as wert
union all select 'authenticated darf Notiz-Lauf/Plan/Abschluss',
       has_function_privilege('authenticated', 'e21_private.retention_run_l6a(boolean,jsonb)', 'execute')::text || '/'
    || has_function_privilege('authenticated', 'public.e21_l6a_photo_plan(boolean,jsonb)', 'execute')::text || '/'
    || has_function_privilege('authenticated', 'public.e21_l6a_photo_finish(jsonb,text[],jsonb,integer)', 'execute')::text
union all select 'service_role darf Notiz-Lauf/Plan/Abschluss',
       has_function_privilege('service_role', 'e21_private.retention_run_l6a(boolean,jsonb)', 'execute')::text || '/'
    || has_function_privilege('service_role', 'public.e21_l6a_photo_plan(boolean,jsonb)', 'execute')::text || '/'
    || has_function_privilege('service_role', 'public.e21_l6a_photo_finish(jsonb,text[],jsonb,integer)', 'execute')::text
union all select 'anon darf Plan', has_function_privilege('anon', 'public.e21_l6a_photo_plan(boolean,jsonb)', 'execute')::text
union all select 'neueste Ledger-Version', (select version || ' ' || name from supabase_migrations.schema_migrations order by version desc limit 1);
```

## 7. Rückweg

`supabase/rollback/20261221110000_e21_l6a_photos_notes_prod_rollback.sql` entfernt die drei Funktionen (nur nach Freigabe). Die Edge Function kann in Supabase gelöscht oder durch Entfernen des Secrets stillgelegt werden. Bereits gelöschte Notizen und Fotos kommen dadurch **nicht** zurück.
