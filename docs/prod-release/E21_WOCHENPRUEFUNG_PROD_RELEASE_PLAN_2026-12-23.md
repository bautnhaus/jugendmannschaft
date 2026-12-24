# E21 Wochenprüfung der Löschfristen – PROD-Release-Plan

- **Stand:** 23.12.2026
- **Status:** R1 bestanden 24.12.2026 (DB-READ-2026-12-24-01). R2 Sicherung erstellt. R3/R4 bestanden 24.12.2026 (DB-MIG-2026-E21-WOCHE-PROD, Ledger `20261224191254`). **Abgeschlossen 24.12.2026.** R5 bestanden (SUPA-2026-034, bytegleich). R6: Schlüssel hinterlegt. R7 bestanden (DB-PROD-2026-12-24-01, Lauf 51652063834: fällig nein, unklar ja wegen 5 Trainings und 1 Spieltag ohne Saison). Ab Mo 28.12.2026 läuft die Prüfung wöchentlich. Jeder Schritt braucht eine eigene Freigabe des Product Owners.
- **PROD-Projekt:** `qdugtpzgefpswnnqbusd`. DEV: `pzazqvvoruqnqhcorbwx`.
- **Grundlage:** `docs/e21-loeschfristen/zeitplan/KONZEPT.md` (Z-F1 bis Z-F11), `docs/e21-loeschfristen/zeitplan/README.md`. Voraussetzung: L2, L4, L6a und L7 in PROD (vorhanden).
- **Wichtig:** Die Wochenprüfung **löscht nichts**. Sie zählt nur und schreibt je Lauf 6 Protokollzeilen mit Anzahlen.
- **Termin:** Der GitHub-Ablauf ist seit 23.12.2026 auf `main`. Der erste geplante Lauf gegen PROD ist am **Mo 28.12.2026 um 02:41 UTC**. Fehlt bis dahin ein Schritt, wird dieser Lauf rot und GitHub schickt eine Mail. Das ist unschädlich.

## 1. Umfang

| Teil | Inhalt | Wirkung für Nutzer |
|---|---|---|
| Datenbank | `public.e21_weekly_check()`, nur für das System aufrufbar | keine |
| Edge Function | `e21-weekly-check` (ohne JWT-Prüfung, nur mit Schlüssel `E21_WEEKLY_CHECK_SECRET`) | keine |
| GitHub-Ablauf | „E21 Wochenprüfung“ ist schon auf `main` (Deploy PROD 51392249895). Für PROD fehlt nur das Secret `E21_WEEKLY_CHECK_SECRET_PROD`. | keine |
| App | keine Änderung | – |

## 2. DEV-Nachweise

| Nachweis | Ergebnis |
|---|---|
| Isolierte Tests | lokal PostgreSQL 16 und Deno grün; CI PostgreSQL 17.6 grün (Lauf 51355484109) |
| DEV Datenbank | DB-MIG-2026-E21-WOCHE, Ledger `20261223145646`, Kontrolle bestanden |
| DEV Edge Function | SUPA-2026-033, Version 1, beide Dateien bytegleich mit Git |
| DEV-Test | SQL-Aufruf (DB-DEV-2026-12-23-01) und GitHub-Lauf 51393126609 (DB-DEV-2026-12-23-02): HTTP 200, fällig nein, unklar ja (4 Spieltage ohne Saison). Der Lauf war rot wie erwartet, die GitHub-Mail ist angekommen. |

## 3. Quellen für PROD

| Datei | md5 |
|---|---|
| `supabase/migrations/20261223200000_e21_weekly_check_prod.sql` | Datei `24770802d8617608bb6e3958aff742d6`; Rumpf ab Zeile 3 `ade54ab9a810c92ef0b144fe544e3bab` = DEV-Datei |
| `supabase/rollback/20261223200000_e21_weekly_check_prod_rollback.sql` | Datei `e0b4674173bf49afaffa2c04e152952d`; Rumpf ab Zeile 2 `ebe44ae81234867f828952031f770186` = DEV-Rückweg |
| `supabase/functions/e21-weekly-check/index.ts` | `fceba232…` (wie DEV) |
| `supabase/functions/e21-weekly-check/weekly-check-logic.ts` | `e992344a…` (wie DEV) |
| `docs/e21-loeschfristen/zeitplan/PROD_R1_VORPRUEFUNG.sql` | R1 |
| `docs/e21-loeschfristen/zeitplan/PROD_R4_NACHKONTROLLE.sql` | R4, gleiche Abfrage wie DEV |

Lokal geprüft am 23.12.2026: Der PROD-Rückweg und das erneute Einspielen der PROD-Datei laufen fehlerfrei. Die Migration bricht selbst ab, wenn ein Trockenlauf fehlt oder die Wochenprüfung schon da ist.

## 4. Schritte

| Schritt | Inhalt | Art | Freigabe |
|---|---|---|---|
| R1 | Vorprüfung: 5 Trockenläufe vorhanden (5), Wochenprüfung nicht vorhanden (false), letzte Ledger-Versionen | nur lesen | eigene |
| R2 | Sicherung: Der Product Owner erstellt in der PROD-App eine Sicherung und bestätigt sie. | App | – |
| R3 | `apply_migration`, Name `e21_weekly_check_prod`. Danach Byte-Abgleich des übergebenen Textes mit der Datei. | Schreiben | eigene |
| R4 | Nachkontrolle: Funktion true; `authenticated`/`anon` false/false; `service_role` true; neueste Ledger-Version `e21_weekly_check_prod` | nur lesen | eigene (gemeinsam mit R3 möglich) |
| R5 | Edge Function `e21-weekly-check` in PROD bereitstellen (`verify_jwt=false`), zurücklesen und bytegenau mit Git vergleichen | Bereitstellen | eigene |
| R6 | Der Product Owner legt einen **neuen** Schlüssel an und hinterlegt ihn als Supabase-Secret `E21_WEEKLY_CHECK_SECRET` (PROD → Edge Functions → Secrets) und als GitHub-Secret `E21_WEEKLY_CHECK_SECRET_PROD` (Settings → Secrets and variables → Actions). Der Schlüssel wird nie im Chat genannt. | Einstellung | – |
| R7 | Erster Lauf von Hand: „E21 Wochenprüfung“ mit `prod`. Danach werden die 6 neuen Protokollzeilen lesend angezeigt. Erwartet: HTTP 200 und ja/nein passend zu den Anzahlen. | zählen | eigene |

Danach läuft die Prüfung jeden Montag um 02:41 UTC von selbst. **Echte Löschläufe bleiben von Hand nach Freigabe.**

## 5. Rückweg

1. Zeitplan stoppen: den Ablauf „E21 Wochenprüfung“ in GitHub deaktivieren (Actions → Ablauf → „Disable workflow“).
2. Die Edge Function löschen oder ihren Schlüssel entfernen.
3. `supabase/rollback/20261223200000_e21_weekly_check_prod_rollback.sql` ausführen. Er entfernt nur die Funktion; nur nach Freigabe.

Protokollzeilen bisheriger Prüfungen bleiben bestehen. L4 räumt sie nach 12 Monaten ab.
