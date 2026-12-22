# E21 Löschfristen Paket L7 – PROD-Release-Plan

- **Stand:** 22.12.2026
- **Status:** **Abgeschlossen 22.12.2026.** Die Schritte im Einzelnen:
  - R1 bestanden (DB-READ-2026-12-22-02).
  - R2 Sicherung erstellt.
  - R3/R4 bestanden (DB-MIG-2026-E21-L7-PROD, Ledger `20261222205322`).
  - R5 Edge Function bereitgestellt (SUPA-2026-032).
  - R6 Schlüssel durch den Product Owner hinterlegt.
  - R7 Trockenläufe 0/0/0/0 (DB-PROD-2026-12-22-01).
  - R8 entfällt, R9 nicht nötig. Weitere Läufe nur auf Freigabe.
- **PROD-Projekt:** `qdugtpzgefpswnnqbusd`. DEV: `pzazqvvoruqnqhcorbwx`.
- **Grundlage:** `docs/e21-loeschfristen/l7/KONZEPT.md` (L7-F1 bis L7-F10, L7-F8 geklärt 22.12.2026: Superadmin-Sicherung bleibt vorerst), `docs/e21-loeschfristen/l7/README.md`. Voraussetzung: L1, L2 und L4a in PROD (vorhanden).
- **Wichtig:** Das Einspielen löscht nichts. Gelöscht wird nur bei einem echten Lauf. Dafür braucht es vorher einen Trockenlauf, Deine Freigabe der Zahlen und eine eigene Freigabe für den Lauf.

## 1. Umfang

| Teil | Inhalt | Wirkung für Nutzer |
|---|---|---|
| Datenbank | Ausnahmeweg für 5 schreibgeschützte Protokolle (nur für die L7-Löschfunktion), `actor_user_id` der Wiederherstellungs-Protokolle darf leer sein, `e21_private.l7_deleting`, `e21_private.l7_null_allowed`, `e21_private.l7_account_due`, `public.e21_l7_plan`, `public.e21_l7_finish`. Die beiden Lauf-Funktionen kann nur das System aufrufen. Es gibt keinen Zeitplan. | keine, solange kein Lauf aufgerufen wird. Die Protokolle bleiben für Nutzer schreibgeschützt, mit denselben Fehlermeldungen wie bisher. |
| Edge Function | `e21-retention-accounts` (ohne JWT-Prüfung, nur mit dem eigenen Schlüssel `E21_RETENTION_ACCOUNTS_SECRET`) | keine |
| GitHub-Ablauf | „E21 Kontolauf“ ist schon auf `main` (E04-Release, main `3d0d27c`). Für PROD fehlt nur das Secret `E21_RETENTION_ACCOUNTS_SECRET_PROD`. | keine |
| App | keine Änderung | – |

## 2. DEV-Nachweise

| Nachweis | Ergebnis |
|---|---|
| Isolierte Tests | lokal PostgreSQL 16 und Deno grün (47 Datenbank-Prüfungen, 8 Deno-Tests); CI PostgreSQL 17.6 grün (Lauf 50887684335) |
| DEV Datenbank | DB-MIG-2026-E21-L7, Ledger `20261221201312`, Kontrolle bestanden |
| DEV Edge Function | SUPA-2026-031, Version 1, Dateien bytegleich mit Git |
| DEV-Praxistest | **bestanden 22.12.2026** (DB-READ-2026-12-21-05 bis DB-READ-2026-12-21-06): Test-Konto „Bauhuistest“. Trockenläufe per SQL und über GitHub ergaben 1/0/1/2. Der echte Lauf (GitHub 50900630837) hat 1 Konto, 1 Profilbild und 2 ersetzte Profilbilder gelöscht, 0 Fehler. Die Datenbank-Kontrolle ist ohne Rest, alle aktuellen Profilbilder sind erhalten. In der App klappt die Anmeldung des Test-Kontos nicht mehr, das eigene Profilbild ist da. |

## 3. Quellen für PROD

| Datei | md5 |
|---|---|
| `supabase/migrations/20261222100000_e21_l7_accounts_prod.sql` | Datei `2d4208d363f7ea5a983e3cd268cd6613`; Rumpf ab Zeile 3 `f9e2296aa8f6d72c6b2a0809bc2bbfaa` = DEV-Datei |
| `supabase/rollback/20261222100000_e21_l7_accounts_prod_rollback.sql` | Datei `6df51c7ba32db4cbcc5de451b634e28e`; Rumpf ab Zeile 2 `d9e1761f3ef36ce39c9c95078864eab9` = DEV-Rückweg |
| `supabase/functions/e21-retention-accounts/index.ts` | `175c9c66…` (wie DEV) |
| `supabase/functions/e21-retention-accounts/retention-accounts-logic.ts` | `5330cc65…` (wie DEV) |
| `docs/e21-loeschfristen/l7/PROD_R1_VORPRUEFUNG.sql` | R1 (Abschnitt 5) |
| `docs/e21-loeschfristen/l7/PROD_R4_NACHKONTROLLE.sql` | R4 (Abschnitt 6), gleiche Abfrage wie in DEV |

Lokal geprüft am 22.12.2026: Die PROD-Datei lässt sich nach dem Rückweg wieder einspielen. Der PROD-Rückweg funktioniert, und R1 zeigt danach den Ausgangszustand A1 bis A7 = 4/0/4/2/3/true/5/5/2. Die Migration bricht selbst ab, wenn der Ausgangszustand nicht stimmt: wenn L1 oder L2 fehlt, wenn L7 schon da ist, wenn Spalten fehlen, wenn die Superadmin-Sicherung fehlt oder wenn Schutz und Verknüpfungen der Protokolle nicht in der erwarteten Form sind.

## 4. Schritte

| Schritt | Inhalt | Art | Freigabe |
|---|---|---|---|
| R1 | Vorprüfung (Abschnitt 5) | nur lesen | eigene |
| R2 | Sicherung: Der Product Owner erstellt in der PROD-App eine Sicherung und bestätigt sie. | App | – |
| R3 | `apply_migration`, Name `e21_l7_accounts_prod`. Danach Byte-Abgleich des übergebenen Textes mit der Datei. | Schreiben | eigene |
| R4 | Nachkontrolle (Abschnitt 6) | nur lesen | eigene (gemeinsam mit R3 möglich) |
| R5 | Edge Function `e21-retention-accounts` in PROD bereitstellen (`verify_jwt=false`) und die gelesene Fassung bytegenau mit Git vergleichen | Bereitstellen | eigene |
| R6 | Der Product Owner legt einen **neuen** Schlüssel an, nicht den aus DEV und nicht den des Fotolaufs. Er hinterlegt ihn als Supabase-Secret `E21_RETENTION_ACCOUNTS_SECRET` in PROD (Supabase → PROD-Projekt → Edge Functions → Secrets) und als GitHub-Secret `E21_RETENTION_ACCOUNTS_SECRET_PROD` (GitHub → Repository → Settings → Secrets and variables → Actions). Der Schlüssel wird nie im Chat genannt. | Einstellung | – |
| R7 | Trockenläufe: `select public.e21_l7_plan();` und „E21 Kontolauf“ mit `prod` / `dry_run`. Sie zählen nur und schreiben je eine Protokollzeile. | zählen | eigene |
| R8 | Entscheidung über die Zahlen (L7-F9): Gehört ein fälliges Konto zum PROD-Testverein oder zu Deinen eigenen Konten und soll bleiben, wird vorher eine Sperre gesetzt (eigener Schritt). Unklare Konten (`konto_unklar`) werden nie gelöscht, sie werden einzeln geklärt. | Entscheidung | Product Owner |
| R9 | Nur wenn R7 etwas Fälliges zeigt und R8 es freigibt: echter Lauf „E21 Kontolauf“ `prod` / `live` mit genau den Zahlen aus R7, danach Kontrolle | **Löschen** | eigene |

**Kein Praxistest mit erfundenen Daten in PROD:** Den Nachweis liefert DEV.

## 5. R1 – Vorprüfung (nur lesen)

Die Abfrage steht in `docs/e21-loeschfristen/l7/PROD_R1_VORPRUEFUNG.sql`. Sie liest nur Aufbau und Anzahlen, keine Namen, E-Mail-Adressen oder Bilder.

**Erwartung:**

| Zeile | erwartet |
|---|---|
| A1 L1/L2 vorhanden | 4 |
| A2 L7 schon vorhanden | 0 |
| A3 Spalten | 4/2/3 |
| A4 Superadmin-Sicherung | true |
| A5 Schutz der 5 Protokolle in erwarteter Form | 5 |
| A6 Verweis „leeren“ der 5 Protokolle | 5 |
| A7 Wiederherstellungs-Protokolle RESTRICT | 2 |
| B1 Konto-Verweise | wie DEV (DB-READ-2026-12-21-04): mitlöschen 11, leeren 24, verweigern 2. Bei einer Abweichung Stopp und Prüfung. |
| B2 Schreibschutz bei Ändern | genau die 6 Tabellen aus DEV. 5 davon deckt der Ausnahmeweg ab, `player_team_transfers` erlaubt das Leeren selbst. Dazu kommen die als unschädlich bewerteten Trigger aus DB-READ-2026-12-21-04. **Jede weitere Tabelle führt zu einem Stopp.** |
| B3 Trigger bei Löschen auf „mitlöschen“-Tabellen | nur die L1-Trigger, die das Fristdatum führen (`e21_…_track_access…`). Jeder andere Trigger wird vor R3 geprüft. |
| C1–C8 | Information für R8 (fällig, davon in Superadmin-Sicherung oder mit Wiederherstellungs-Protokoll, unklar, Superadmins, Sperren) |
| D1–D4 | Information zu den Profilbildern; D4 = 1 |
| E1 | neueste Version = E04 Paket 2a PROD (`20261221210045`) oder eine bekannte spätere Migration |

## 6. R4 – Nachkontrolle (nur lesen)

Die Abfrage steht in `docs/e21-loeschfristen/l7/PROD_R4_NACHKONTROLLE.sql` und ist dieselbe wie in DEV.

**Erwartung:**
- Funktionen und Löschliste: 5
- neue Schutzregeln: 10, alte Form: 0
- `actor_user_id` darf leer sein: `YES/YES`
- `authenticated`/`anon` dürfen Plan, `authenticated` Abschluss: `false/false/false`
- `service_role` darf Plan/Abschluss/Löschliste schreiben: `true/true/false`
- `authenticated` darf Schema `e21_private` nutzen: `false`
- neueste Ledger-Version = `e21_l7_accounts_prod`

## 7. Rückweg

`supabase/rollback/20261222100000_e21_l7_accounts_prod_rollback.sql` läuft nur nach Freigabe und macht Folgendes:
- Er entfernt Plan, Abschluss und Ausnahmeweg.
- Er stellt den Schutz der 5 Protokolle wie vor L7 her.
- Er setzt `actor_user_id` nur dann wieder auf Pflicht, wenn noch kein Verweis geleert wurde.

Vorher die Edge Function in Supabase löschen oder ihren Schlüssel entfernen. **Gelöschte Konten und Profilbilder kommen dadurch nicht zurück.**
