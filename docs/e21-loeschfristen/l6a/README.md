# E21 / D07 – Paket L6a: Spielerfotos und Notizen löschen

- **Status:** Entwurf. Lokal (PostgreSQL 16, Deno 2) grün; CI (PostgreSQL 17.6, Deno) grün (Lauf 50747995405). **Datenbankteil in DEV seit 21.12.2026** (DB-MIG-2026-E21-L6a, Ledger `20261221113229`); Edge Function in DEV seit 21.12.2026 (SUPA-2026-029, Version 1, Schlüssel in DEV hinterlegt); **DEV-Praxistest bestanden 21.12.2026** (DB-DEV-2026-12-21-01 bis -03). **PROD: Datenbankteil seit 21.12.2026** (DB-MIG-2026-E21-L6a-PROD, Ledger `20261221175223`), Edge Function seit 21.12.2026 (SUPA-2026-030, Version 1, Schlüssel hinterlegt); erster PROD-Trockenlauf: nichts fällig (DB-PROD-2026-12-21-01); Plan: `docs/prod-release/E21_L6A_PROD_RELEASE_PLAN_2026-12-21.md` (PROD-Dateien `20261221110000_e21_l6a_photos_notes_prod.sql`, md5 `575f2170…`, Rumpf = DEV).
- **Konzept und Entscheidungen:** `KONZEPT.md` (L6a-F1 bis L6a-F7, DEV-Lesen DB-READ-2026-12-21-01).
- **Löscht erst bei einem echten Lauf**, der nur mit den freigegebenen Zahlen aus dem Trockenlauf arbeitet.

## Inhalt

| Teil | Was | Aufruf |
|---|---|---|
| `e21_private.retention_run_l6a(p_live, p_expected)` | Notizen leeren (`notiz_faellig`) und alte eingebettete Fotos leeren (`foto_altspalte_faellig`) | per SQL nach Freigabe, wie L4 |
| `public.e21_l6a_photo_plan(p_live, p_expected)` | zählt fällige (`foto_datei_faellig`) und verwaiste (`foto_verwaist`) Fotodateien; im echten Lauf Liste für die Edge Function | nur `service_role` |
| `public.e21_l6a_photo_finish(...)` | leert Verweise auf gelöschte Dateien (nur bei unverändertem Pfad), protokolliert Anzahlen | nur `service_role` |
| Edge Function `e21-retention-photos` | löscht die Dateien über die Speicher-Schnittstelle (Datei zuerst, dann Verweis) | nur mit Schlüssel `E21_RETENTION_SECRET`, ohne JWT-Prüfung |
| GitHub-Ablauf „E21 Fotolauf“ | startet die Edge Function in DEV oder PROD, `dry_run` oder `live` | nur von Hand nach Freigabe |

Fristen (je ohne Sperre von Spieler oder Mannschaft): Notiz nicht leer und inaktiv seit > 30 Tagen oder seit > 12 Monaten unverändert; Foto bei inaktiv seit > 30 Tagen; verwaiste Datei älter als 30 Tage ohne Verweis und nicht im Pfad einer gesperrten Mannschaft bzw. eines gesperrten Spielers. Das Leeren setzt `players.updated_at` (vorhandener Trigger), eine ältere Sicherung bringt die Notiz deshalb nicht zurück. Protokoll in `e21_private.retention_runs` nur mit Anzahlen (`paket` `L6a` bzw. `L6a-Fotos`).

## Dateien

| Datei | md5 |
|---|---|
| `migration_draft.sql` (= `supabase/migrations/20261221100000_e21_l6a_photos_notes_dev.sql`) | `e1f048f1e169aa167c7fc72f69a18ef0` |
| `rollback_draft.sql` (= `supabase/rollback/20261221100000_e21_l6a_photos_notes_dev_rollback.sql`) | `8b8b34f2840d6ca15d84b6fa725d6ca5` |
| `supabase/functions/e21-retention-photos/index.ts` | `314e634ea7cb4d21619671950a25a0b2` |
| `supabase/functions/e21-retention-photos/retention-photos-logic.ts` | `4dbdc0aba4fd1c63329f1215ce3c8453` |
| `.github/workflows/e21-retention-photos.yml` | `d3646e97adb36dceaed9618e69318314` |
| `test/run.sh`, `test/bootstrap.sql`, `test/testdata.sql`, `test/assertions.sql`, `retention-photos-logic_test.ts` | isolierte Prüfung (CI: `.github/workflows/e21-l6a-ci.yml`) |

## Geprüft (isoliert)

Datenbank (38 Prüfungen): Rechte (Nutzer und `anon` dürfen nichts, nur `service_role` Plan/Abschluss); Dateien lassen sich wie in DEV nicht per SQL löschen; Trockenläufe zählen richtig und ändern nichts; echter Lauf ohne oder mit abweichenden Zahlen bricht ab; fällig/nicht fällig für Notizen (inaktiv 40 vs. 29 Tage, 13 vs. 11 Monate, nur Leerzeichen), Sperre von Spieler und Mannschaft; eingebettetes Foto nur beim Ausgeschiedenen; Änderungsdatum nur bei geleerten Spielern neu; Fristdatum der Notiz entfernt; Plan nennt genau die fälligen und verwaisten Dateien (nicht: zu jung, gesperrt, anderer Speicher); neu hochgeladenes Foto zwischen Plan und Abschluss bleibt; Protokoll ohne Kennungen und Pfade; Fehler werden vermerkt; zweiter Lauf findet nichts; Rückweg vor und nach L6a, erneute Ausführung.
Edge Function (8 Tests): Schlüsselprüfung, nur gültige Anfragen, Blöcke zu 100, Trockenlauf löscht nichts, abweichende Zahl löscht nichts, Reihenfolge Datei vor Abschluss, Antwort ohne Pfade, fehlgeschlagener Block bleibt fällig.

## Einrichtung vor dem ersten Lauf (Product Owner, je Umgebung)

1. Einen zufälligen Schlüssel mit mindestens 32 Zeichen erzeugen (z. B. Passwort-Manager).
2. In Supabase (Projekt → Edge Functions → Secrets) als `E21_RETENTION_SECRET` hinterlegen.
3. In GitHub (Repository → Settings → Secrets and variables → Actions) als `E21_RETENTION_SECRET_DEV` bzw. `_PROD` hinterlegen.
Den Schlüssel nie in den Chat, in Git oder in Protokolle schreiben.

## Rückweg

`rollback_draft.sql` entfernt nur die drei Funktionen (vorher Edge Function entfernen oder ihren Schlüssel löschen). Geleerte Notizen und gelöschte Fotos kommen nicht zurück.

## Bereitstellung des GitHub-Ablaufs

GitHub startet Abläufe von Hand nur, wenn sie auf dem Hauptzweig liegen. Deshalb am 21.12.2026 nach Freigabe („Ja“) „Deploy PROD“ gestartet (Lauf 50794279830, erfolgreich): `main` von `507b592` auf `ada86e3`. Zwischen beiden Ständen nur Dokumentation, Supabase-Dateien und GitHub-Abläufe, **keine App-Änderung** (unmittelbar vor dem Start geprüft). Seitdem ist „E21 Fotolauf“ in GitHub aktiv. Rückweg: „Rollback PROD“ auf `507b592`.

## Ergänzung 25.12.2026: Spielerfotos beim Entfernen und Ersetzen sofort löschen (DEV)

- **Status:** in der App umgesetzt (`index.html`), isolierte Browsertests mit nachgebautem Speicher bestanden. **DEV-Praxistest vom Product Owner am 26.12.2026 als bestanden gemeldet.** Freigabe für PROD am 26.12.2026 („Ja“), gemeinsam mit E04 Paket 4b; Übernahme nach PROD noch offen.
- **Entfernen:** Nachfrage „Foto endgültig löschen?“, danach löscht die App alle Fotodateien des Spielers im Ordner seiner Mannschaft, prüft nach und leert erst dann den Verweis.
- **Ersetzen:** Nach dem Speichern des neuen Fotos löscht die App die bisherige Datei und prüft nach. Scheitert das Speichern, bleibt das alte Foto.
- **Keine Änderung** an Datenbank, Rechten oder Serverdiensten; genutzt wird die vorhandene Regel `player_photos_delete_team`.
- **Nicht enthalten:** früher zurückgebliebene Dateien (Fotolauf), Spieler im inaktiven Kader, Profilbilder von Konten, heruntergeladene Backups. Löschsperren (L2) wirken nicht auf das Löschen von Hand.
- **Vereinsadmin:** Über die Vereinsansicht ist eine Mannschaft in der App nur ansehbar; Fotos lassen sich dort nicht ändern (DEV 26.12.2026, Bildschirmfoto). Die Datenbank erlaubt es laut IMG-SEC-04. Welche Regel gelten soll, ist später zu entscheiden.
