# E21 / D07 – Wochenprüfung der Löschfristen (Zeitplan)

- **Status:** Entwurf, 23.12.2026. Lokal (PostgreSQL 16, Deno 2) grün; CI (PostgreSQL 17.6, Deno) grün (Lauf 51355484109). **Datenbankteil in DEV seit 23.12.2026** (DB-MIG-2026-E21-WOCHE, Ledger `20261223145646`). Edge Function in DEV seit 23.12.2026 (SUPA-2026-033, Version 1); Schlüssel in DEV hinterlegt am 23.12.2026 durch den Product Owner (Supabase `E21_WEEKLY_CHECK_SECRET`, GitHub `E21_WEEKLY_CHECK_SECRET_DEV`). Ablauf „E21 Wochenprüfung“ seit 23.12.2026 auf `main` (Deploy PROD Lauf 51392249895, `main` = `2b9a0a0`, ohne App-Änderung; Freigabe „Ja“); **Zeitplan damit aktiv, erster geplanter Lauf Mo 28.12.2026 02:41 UTC gegen PROD**. **DEV-Test über GitHub bestanden 23.12.2026** (Lauf 51393126609: HTTP 200, fällig nein, unklar ja, rot wie erwartet; DB-DEV-2026-12-23-02). **In PROD seit 24.12.2026** (DB-MIG-2026-E21-WOCHE-PROD, SUPA-2026-034, erster Lauf DB-PROD-2026-12-24-01). In PROD ist die Prüfung bis E04 Paket 3 wöchentlich rot, wegen 5 Trainings und 1 Spieltag ohne Saison (Z-F11 A). PROD-Plan: `docs/prod-release/E21_WOCHENPRUEFUNG_PROD_RELEASE_PLAN_2026-12-23.md`.
- **Konzept und Entscheidungen:** `KONZEPT.md` (Z-F1 bis Z-F10, entschieden 23.12.2026).
- **Löscht nichts.** Echte Löschläufe bleiben von Hand nach Freigabe.

## Inhalt

| Teil | Datei | Zweck |
|---|---|---|
| Datenbank | `migration_draft.sql` = `supabase/migrations/20261223100000_e21_weekly_check_dev.sql`; Rückweg `rollback_draft.sql` = `supabase/rollback/20261223100000_e21_weekly_check_dev_rollback.sql` | `public.e21_weekly_check()` (nur `service_role`): startet die Trockenläufe L2, L4, L6a Notizen, L6a Fotos und L7. Gibt nur `{faellig, unklar}` zurück. Die Anzahlen stehen wie bisher je Lauf in `e21_private.retention_runs`, dazu kommt eine Zeile `Wochenpruefung` mit den beiden Ja/Nein-Werten. |
| Edge Function | `supabase/functions/e21-weekly-check/` | ohne JWT-Prüfung, nur mit eigenem Schlüssel `E21_WEEKLY_CHECK_SECRET` (Kopf `x-e21-retention-secret`); Anfrage nur `{}`; Antwort nur ja/nein |
| GitHub-Ablauf | `.github/workflows/e21-weekly-check.yml` „E21 Wochenprüfung“ | montags 02:41 UTC, nur PROD; von Hand auch für DEV. **Rot** heißt: etwas fällig oder unklar, oder Fehler → GitHub-Mail. Die Ausgabe enthält nur ja/nein (Repository öffentlich). Secrets `E21_WEEKLY_CHECK_SECRET_DEV` / `_PROD`. Läuft erst, wenn die Datei auf `main` ist. |
| CI | `.github/workflows/e21-zeitplan-ci.yml` | PostgreSQL 17.6 und Deno, ohne Zugriff auf DEV/PROD |

**Regel für „fällig“ und „unklar“:**
- **Unklar** sind Anzahlen über 0 bei Schlüsseln, die mit `unklar` beginnen oder auf `_unklar` enden (L2 `unklar_*`, L4 `einladung_unklar`, L7 `konto_unklar`).
- **Nicht gewertet** werden `paket`, `sperren_aktiv` und `geloeschte_kennungen`.
- **Fällig** ist jede andere Anzahl über 0. Dazu gehören auch Kategorien ohne eigenen Löschlauf, zum Beispiel L5-Daten ab 2029 und Spieler-Stammdaten (L6b). Rot heißt dann: Bitte anschauen und entscheiden.

**Hinweis:** Nach 12 Monaten meldet die Wochenprüfung die eigenen alten Protokollzeilen als fällig (L2/L4 `protokoll_12m_e21_laeufe`). Das ist gewollt, denn dann ist ein L4-Lauf fällig.

## Tests (`test/run.sh`, `test/assertions.sql`, Deno-Tests)

- **Ausgangsstand:** L1 bis L7 wie DEV/PROD.
- **Migration:** Der Rückweg vorher wird abgelehnt, die Migration läuft, eine zweite Ausführung wird abgelehnt.
- **T1 leerer Stand:** nicht fällig, nicht unklar; 6 Protokollzeilen, nur Trockenläufe.
- **T2:** nur unklar.
- **T3:** fällig und unklar.
- **T4:** Es wird nichts gelöscht.
- **T5:** nur fällig, eine Sperre zählt nicht als unklar.
- **T6/T7:** Nur `service_role` darf aufrufen.
- **Rückweg:** entfernt nur die Wochenprüfung; danach erneut ausgeführt.
- **Deno:** 6 Tests (Schlüssel, Anfrage, Ergebnis, Fehler ohne Details).

## Nächste Schritte (jeder mit eigener Freigabe)

1. DEV: Datenbankteil einspielen und kontrollieren, Edge Function bereitstellen, Schlüssel durch den Product Owner.
2. DEV-Test von Hand. Er geht erst, wenn der Ablauf auf `main` ist, also mit dem nächsten PROD-Release.
3. PROD: Release-Plan wie bei L7.
