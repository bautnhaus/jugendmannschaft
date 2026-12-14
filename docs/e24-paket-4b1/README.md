# E24 Paket 4b-1 – Wiederherstellung bricht nach einem Mannschaftswechsel nicht mehr ab

**Status:** In DEV ausgeführt am 14.12.2026: Datenbank-Migration (Ledger `20261214052413`, DB-MIG-2026-E24-4B1) und Edge Function `ap-br02-restore-preview` Version 22 (SUPA-2026-019), zurückgelesen und byte-gleich. iPhone-Test am 14.12.2026 bestanden: Nach Spielerwechsel A→B und Löschen des Trainings am 25.12.2026 in A zeigte die Vorschau 4 Anwesenheiten unter „Wird ergänzt“ und Toms Anwesenheit unter „Wird nicht ergänzt“ mit „Spieler hat vor diesem Termin die Mannschaft gewechselt“; der Spieler blieb unter „Weicht ab – bleibt wie heute“ (Aktiv: nein). Beim Test gefundene Oberflächenfehler (Rückfrage hinter dem Fenster, Vorschau-Knopf nicht volle Breite, Wechsel-Liste sprang nach oben) mit Commit `cb8eaf4` behoben. PROD: nicht ausgeführt.
**Grundlage:** `docs/E24_TECHNIKKONZEPT_PAKET_4_BACKUP.md` (Lücke L3, Regel W4, Entscheidung P4-F1, Prüfung P4-V2).

## Problem
Ein Backup kann Anwesenheiten oder Zu-/Absagen eines Spielers für Termine **nach** seinem Mannschaftswechsel enthalten. Das passiert zum Beispiel bei einem A-Backup aus der Zeit vor dem Wechsel. Die Schutzregel `e24_guard_write_after_transfer` aus Paket 2a lehnt solche Einträge ab. Weil die Wiederherstellung in einem Schritt läuft, bricht sie dann ganz ab.

## Änderung

| Teil | Datei | Inhalt |
|---|---|---|
| Vorschau-Planung | `supabase/functions/ap-br02-restore-preview/restore-row-plan.js` (Kopie `src/backup/restore-row-plan.js`, byte-gleich) | Fehlende Anwesenheiten und Zu-/Absagen werden als `skip` mit Grund `PLAYER_TRANSFERRED_OUT` geplant, wenn der Spieler vor dem Termin aus dieser Mannschaft gewechselt ist und kein späterer Zeitraum (Rückkehr) den Termin abdeckt. Die Bedingung entspricht wörtlich dem Trigger aus Paket 2a. Für den Termin zählen Datum und Uhrzeit in Europe/Berlin, wie bei `e24_event_at`. |
| Vorschau-Daten | `supabase/functions/ap-br02-restore-preview/index.ts` | Liest dafür die Zeiträume der Mannschaft (`player_team_memberships`), nur wenn Anwesenheit oder Zu-/Absagen wiederhergestellt werden. Sie fließen in den Ziel-Fingerabdruck ein. Ändert sich ein Zeitraum zwischen Vorschau und Ausführung, wird abgebrochen. |
| Prüfregeln (JS-Spiegel) | `restore-apply-contract.ts` | `skip` mit `PLAYER_TRANSFERRED_OUT` ist für Anwesenheit und Zu-/Absagen zulässig. |
| Anzeige | `src/backup/restore-review-model.js` | Grund: „Spieler hat vor diesem Termin die Mannschaft gewechselt“. |
| Datenbank | `migration_draft.sql` | `ap_br02_private.apply_restore_preview_receipt_v1` ist wortgleich zu DEV (md5 `51f9ba26…`) und wird an drei Stellen ergänzt (siehe unten). Neue md5 `909eb5056d184df4107fb873310bff3d`. |

**Die drei Ergänzungen in der Datenbank-Funktion:**
1. **Planprüfung:** Erlaubt `skip` mit dem einzigen Grund `PLAYER_TRANSFERRED_OUT`.
2. **Ausführung:** Nimmt `skip` nur an, solange der Grund weiter besteht und kein Eintrag entstanden ist. Sonst bricht sie mit `RESTORE_APPLY_TARGET_CHANGED` ab, wie bei den Nominierungen.
3. **Variable:** Eine neue lokale Variable.

Unverändert bleiben Signatur, `SECURITY DEFINER`, `search_path`, Rechte (niemand außer dem Eigentümer darf ausführen), alle anderen Tabellen und ältere Pläne. Es gibt kein DELETE und keine Tabellen- oder RLS-Änderung.

## Reihenfolge beim Einspielen (wichtig)
1. **Zuerst die Datenbank-Migration.** Die alte Funktion kennt `skip` für Anwesenheit noch nicht. Eine neue Vorschau würde sonst bei der Ausführung mit `RESTORE_APPLY_PLAN_ROW_SCOPE_INVALID` abgelehnt.
2. **Dann die Edge Function `ap-br02-restore-preview` deployen.**
3. **`index.html` und `src/` kommen mit dem normalen DEV-Deploy.** Der Anzeigetext ist ohne Schritt 2 wirkungslos, aber unschädlich.

## Sicherheit
- **Preflight:**
  - Apply-Funktion md5 `51f9ba26e26fa5c47b20355d3b4a28c1` und Disziplin-Hilfsfunktion md5 `92b8cb6a6ceccbd66bd2960a55b26ca6`. Beide sind gleich dem DEV-Stand, lesend geprüft am 14.12.2026 (P4-V3). Die Repository-Fassung ergibt lokal dieselben md5-Werte.
  - `e24_event_at` und `player_team_memberships` sind vorhanden.
  - Für `anon`, `authenticated` und `service_role` gibt es keine Ausführungsrechte.
- **Postflight:** exakte neue md5, Rechte unverändert.
- **Rückweg** (`rollback_draft.sql`): läuft nur auf dem 4b-1-Stand und stellt die Funktion wortgleich wieder her. Danach bricht die Wiederherstellung in diesem Fall wieder ab, wie heute.

## Tests
- **Deno** (`restore-e24-transfer-skip_test.ts`, 7 Tests):
  - Zeitpunkt in Sommer- und Winterzeit, ohne Uhrzeit, bei der Zeitumstellung.
  - Überspringen nach dem Wechsel, Ergänzen davor, Rückkehr, fremde Mannschaft, keine Zeiträume.
  - Grenzfall genau zum Wechselzeitpunkt und „neuer gewinnt“-Datum.
  - Prüfregeln: gefälschte Einfügedaten und falscher Grund werden abgelehnt.
  - Anzeigetext.
- **Alle Wiederherstellungs-Tests:** 201 bestanden.
- **PostgreSQL** (`test/run.sh`, lokal PG 16, CI PG 17.6):
  - Ausgangsstand gleich DEV.
  - Rückweg vor 4b-1 abgelehnt.
  - Migration ausgeführt, zweiter Lauf abgelehnt.
  - Zeitpunkt und Bedingung der Datenbank stimmen mit der Vorschau überein (`test/skip_condition.sql`).
  - Rückweg wortgleich, danach erneut ausgeführt.
- **CI:** `.github/workflows/e24-paket-4b1-ci.yml` (SQL) und ein zusätzlicher Schritt in `.github/workflows/ap-br02-preview-handler-check.yml` (Deno).

## Nicht Teil von 4b-1
- Wechsel und Zeiträume im Backup (4a).
- Rückholen des Protokolls und der Zeiträume, gelöschter alter Eintrag inaktiv (4b-2).
- Hinweis für alte Backups (4b-2).
- Aufräumen (4c).
