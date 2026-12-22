# E21 / D07 – Paket L7: Konten löschen

- **Status:** Entwurf. Lokal (PostgreSQL 16, Deno 2) grün; CI (PostgreSQL 17.6, Deno) grün (Lauf 50887684335). DEV-Datei `supabase/migrations/20261221200000_e21_l7_accounts_dev.sql` (= `migration_draft.sql`), Rückweg `supabase/rollback/20261221200000_e21_l7_accounts_dev_rollback.sql`. **Datenbankteil in DEV seit 21.12.2026** (DB-MIG-2026-E21-L7, Ledger `20261221201312`); Edge Function in DEV seit 21.12.2026 (SUPA-2026-031, Version 1, Schlüssel in DEV hinterlegt); GitHub-Ablauf „E21 Kontolauf“ mit dem E04-Release auf `main`. **DEV-Praxistest bestanden 22.12.2026** (Test-Konto „Bauhuistest“: Trockenläufe 1/0/1/2, echter Lauf GitHub 50900630837 – 1 Konto, 1 Profilbild, 2 ersetzte Profilbilder gelöscht, 0 Fehler; Kontrolle DB-READ-2026-12-21-06; App: Anmeldung des Test-Kontos klappt nicht mehr, eigenes Profilbild unverändert). **In PROD seit 22.12.2026** (DB-MIG-2026-E21-L7-PROD, Ledger `20261222205322`; SUPA-2026-032; Trockenläufe 0/0/0/0, DB-PROD-2026-12-22-01). PROD-Plan: `docs/prod-release/E21_L7_PROD_RELEASE_PLAN_2026-12-22.md` (PROD-Datei `supabase/migrations/20261222100000_e21_l7_accounts_prod.sql`, Rückweg `supabase/rollback/20261222100000_e21_l7_accounts_prod_rollback.sql`).
- **Konzept und Entscheidungen:** `KONZEPT.md` (L7-F1 bis L7-F10, DEV-Lesen DB-READ-2026-12-21-04).
- **Löscht erst bei einem echten Lauf**, der nur mit den freigegebenen Zahlen aus dem Trockenlauf arbeitet.

## Inhalt

| Teil | Was | Aufruf |
|---|---|---|
| Ausnahmeweg (L7-F4) | Fünf schreibgeschützte Protokolle (`team_season_closure_audit`, `matchday_early_suspension_reset_audit`, `matchday_nomination_reminder_audit`, `training_behavior_event_audit`, `training_suspension_audit`) erlauben beim Ändern nur noch eine Ausnahme: den Verweis auf ein Konto leeren, das die L7-Löschfunktion **in derselben Transaktion** löscht (Liste `e21_private.l7_deleting`). Jede andere Änderung, Löschen und Leeren bleiben verboten; Schutzfunktionen und Fehlermeldungen unverändert. `player_team_transfers` erlaubt das schon selbst (E24). | automatisch beim Löschen |
| Wiederherstellungs-Protokolle (L7-F5) | `actor_user_id` darf leer sein. Die L7-Löschfunktion leert den Verweis vor dem Löschen (erst Versuche, dann Belege). Die Verknüpfung bleibt `RESTRICT`: jeder andere Löschweg wird weiter verweigert. | automatisch beim Löschen |
| `public.e21_l7_plan(p_live, p_expected)` | zählt `konto_faellig`, `konto_unklar`, `profilbild_konto`, `profilbild_verwaist`; im echten Lauf Liste für die Edge Function | nur `service_role` |
| `public.e21_l7_finish(...)` | prüft jedes Konto erneut, löscht nur noch fällige Konten (mit Ausnahmeweg), leert bei übersprungenen den Bild-Verweis, protokolliert Anzahlen | nur `service_role` |
| Edge Function `e21-retention-accounts` | löscht je Konto erst alle Profilbilder, dann ruft sie den Abschluss; ersetzte Bilder in Blöcken zu 100 | nur mit eigenem Schlüssel `E21_RETENTION_ACCOUNTS_SECRET`, ohne JWT-Prüfung |
| GitHub-Ablauf „E21 Kontolauf“ | startet die Edge Function in DEV oder PROD, `dry_run` oder `live` | nur von Hand nach Freigabe |

**Fällig:** ohne Berechtigung seit mehr als 30 Tagen, heute ohne jede Berechtigung, keine Sperre, nicht in der Superadmin-Sicherung. **Nur gezählt (`konto_unklar`):** ohne Fristdatum, ohne Berechtigung und keine offene Einladung (L7-F1); fällig, aber in der Superadmin-Sicherung (L7-F8). Superadmins haben eine Berechtigung und sind nie fällig. **Ersetzte Bilder:** älter als 30 Tage, ohne Verweis aus einem Profil, nicht im Ordner eines gesperrten Kontos.

## Dateien

| Datei | md5 |
|---|---|
| `migration_draft.sql` | `f9e2296aa8f6d72c6b2a0809bc2bbfaa` |
| `rollback_draft.sql` | `d9e1761f3ef36ce39c9c95078864eab9` |
| `supabase/functions/e21-retention-accounts/index.ts` | `175c9c66861b593821029a2f23e9b409` |
| `supabase/functions/e21-retention-accounts/retention-accounts-logic.ts` | `5330cc6523f6edb170c20f94e99f4fbc` |
| `.github/workflows/e21-retention-accounts.yml` | `a4caf5d3b90de1059934e56f427c9958` |
| `test/run.sh`, `test/bootstrap.sql`, `test/testdata.sql`, `test/assertions.sql` | isolierte Prüfung (E24 1a/2a + L1 + L2 + L4a + L4 + Dateispeicher) |
| `DEV_LESEN_2026-12-21.sql` | Abfrage DB-READ-2026-12-21-04 |

## Geprüft

Ablauf (`test/run.sh`): ohne L7 lässt sich ein Konto mit Spuren nicht löschen (nichts gelöscht); Rückweg vor L7 abgelehnt; Migration; zweite Ausführung abgebrochen; **auch mit L7 bleibt direktes Löschen am L7-Weg vorbei verweigert**; 47 Prüfungen; Rückweg (Schutz wie vorher, leere Verweise bleiben erlaubt); erneute Ausführung.

Datenbank (47 Prüfungen):
- **Rechte:** Nutzer und `anon` dürfen nichts; nur `service_role` darf Plan und Abschluss; Löschliste nur für das System; kein Schemarecht für Nutzer.
- **Schutz unverändert außerhalb der Löschung:** Verweis leeren, Inhalt ändern, Löschen, alles leeren verboten. Auch mit Eintrag in der Löschliste keine weitere Änderung im selben Schritt und nur in der eigenen Transaktion. Nutzer sehen weiter die Meldung der Schutzfunktion. Ein geleerter Verweis kann nicht neu gesetzt werden.
- **Zählen:** Trockenlauf zählt richtig und ändert nichts. Fällig/nicht fällig: 31 vs. 29 Tage, gesperrt, Superadmin-Sicherung, ohne Datum, offene Einladung, aktiv, Superadmin.
- **Echter Lauf:**
  - bricht ohne oder mit abweichenden Zahlen ab;
  - nennt alle Bilder im Ordner des Kontos; ersetzte Bilder nur älter als 30 Tage, ohne Verweis, nicht gesperrt, nicht aus anderem Speicher;
  - wird ein Konto zwischen Plan und Abschluss wieder Mitglied, bleibt es (Bild-Verweis leer).
- **Spuren nach dem Löschen:**
  - Saisonabschluss-, Sperr-, Rücksetzungs-, Vormerkungs-, Ereignis- und Wechselprotokolle bleiben, nur der Verweis ist leer; Namenskopien bleiben bis zur eigenen Frist;
  - Sperre und Benachrichtigung bleiben ohne „angelegt von“ bzw. Auslöser;
  - das Training bleibt, der Trainer-Eintrag entfällt;
  - Wiederherstellungs-Protokolle bleiben ohne Verweis;
  - das Rollenprotokoll bleibt (läuft mit 12 Monaten ab).
- **Danach:** Protokoll nur mit Anzahlen; zweiter Lauf findet nichts; Fehler werden vermerkt; der L4-Trockenlauf läuft mit leeren Verweisen weiter.

Edge Function (8 Tests): Schlüsselprüfung, nur gültige Anfragen, Blöcke zu 100, Trockenlauf löscht nichts, abweichende Zahl löscht nichts, erst Bilder dann Abschluss, Antwort ohne Kennungen/Pfade, Bild-Fehler lässt das Konto stehen.

## Einrichtung des Schlüssels (je Umgebung, durch den Product Owner)

1. Einen **neuen** zufälligen Schlüssel mit mindestens 32 Zeichen erzeugen (nicht den des Fotolaufs).
2. In Supabase (Projekt → Edge Functions → Secrets) als `E21_RETENTION_ACCOUNTS_SECRET` hinterlegen.
3. In GitHub (Repository → Settings → Secrets and variables → Actions → Repository secret) als `E21_RETENTION_ACCOUNTS_SECRET_DEV` bzw. `_PROD` hinterlegen.

Den Schlüssel nie in den Chat, in Git oder in Protokolle schreiben. Der GitHub-Ablauf muss vor dem ersten Start auf `main` liegen (wie beim Fotolauf über „Deploy PROD“, eigene Freigabe).

## Rückweg

`rollback_draft.sql` entfernt Plan, Abschluss und Ausnahmeweg und stellt den Schutz der fünf Protokolle wie vorher her (vorher Edge Function entfernen oder ihren Schlüssel löschen). Gelöschte Konten und Bilder kommen nicht zurück; geleerte Verweise bleiben leer.
