# E21 / D07 – Paket L3: Wiederherstellung bringt Gelöschtes nicht zurück

**Status:** Entwurf. Lokal getestet (PostgreSQL 16, Deno); CI grün: PostgreSQL 17.6 Lauf 50624277009, Deno Lauf 50624276912. Die Anzeige ist auf dev.kadassist.de aktiv. **Datenbankteil in DEV seit 20.12.2026 (Ledger `20261220122447`), Vorschau-Funktion in DEV seit 20.12.2026 (Version 25, SUPA-2026-027), DEV-Praxistest am 20.12.2026 bestanden (Vorschau zeigte „1 Eintrag wird nicht ergänzt“, Trainings ohne „neu“; Test-Eintrag danach entfernt, Löschliste leer). PROD: Datenbankteil seit 20.12.2026 (Ledger `20261220175144`), Vorschau-Funktion seit 20.12.2026 (Version 4, SUPA-2026-028); App in PROD seit 20.12.2026 (R6, Lauf 50661099052); Sichtprüfung R7 am 20.12.2026 bestanden. L3 vollständig in PROD.**
**Grundlage:** Entscheidung T05, Konzept `KONZEPT.md` (Weg „Überspringen“, freigegeben 20.12.2026), L2 (`e21_private.deleted_records`).

## Problem
Eine Sicherung liegt auf dem Gerät. Die Wiederherstellung ergänzt fehlende Einträge. Wurde ein Eintrag nach Ablauf der Löschfrist gelöscht, würde eine ältere Sicherung ihn sonst wieder ergänzen.

## Umsetzung

Die Umsetzung ist einfacher als im Konzept beschrieben. Die große Ausführungsfunktion `apply_restore_preview_receipt_v1` bleibt **unverändert** (md5 `2fe31766…`, wie DEV und PROD).

| Teil | Datei | Inhalt |
|---|---|---|
| Vorschau-Filter | `supabase/functions/ap-br02-restore-preview/restore-retention-filter.js` (neu) | Entfernt vor der Planung jeden gelöschten Eintrag aus dem Backup. Dazu kommt alles, was daran hängt, auch über mehrere Stufen: Anwesenheiten, Zu- und Absagen, Nominierungen, Ereignis → Sperre → Ausnahme → Protokoll, Zeiträume und Wechsel eines gelöschten Spielers. Gezählt wird je Tabelle. |
| Vorschau | `supabase/functions/ap-br02-restore-preview/index.ts` | Fragt die Datenbank, welche Kennungen aus diesem Backup gelöscht sind, in Paketen zu 5000. Danach plant sie mit dem gefilterten Backup. Neues Feld `retention_excluded` (Anzahl) nur für die Anzeige. Schlägt die Abfrage fehl, bricht die Vorschau ab (`RETENTION_LOOKUP_FAILED`), es entsteht kein Beleg. |
| Datenbank | `migration_draft.sql` | (1) `public.e21_restore_deleted_ids(uuid[])`: nennt nur Treffer, höchstens 5000 Kennungen je Aufruf, nur `service_role`. (2) Sicherheitsnetz: Trigger `e21_guard_not_deleted` (BEFORE INSERT) auf den 18 Tabellen mit eigener Kennung, die die Wiederherstellung schreibt. Eine gelöschte Kennung kann dort nie wieder eingefügt werden, egal auf welchem Weg. (3) Index auf `deleted_records(record_id)`. |
| Anzeige | `src/backup/restore-review-model.js`, `index.html` | Neuer Kasten in der Vorschau, nur wenn mindestens 1 Eintrag betroffen ist: „8 Einträge werden nicht ergänzt – Sie wurden nach Ablauf der Löschfrist gelöscht und kommen auch mit einer Wiederherstellung nicht zurück. Alles andere wird trotzdem wiederhergestellt.“ Er nutzt vorhandene Bausteine (`rrBox rrNeutral`) und das Symbol `delete` aus dem Icon-Katalog (Bedeutung „Löschen“). Bilder: `vorschau-loeschfrist-hell.png`, `vorschau-loeschfrist-dunkel.png` (360 px). |

**Abweichung vom Konzept:** Die Vorschau nennt die gelöschten Einträge nicht einzeln, sondern nur ihre Anzahl. Das ist datensparsam. Eine Liste würde Namen gelöschter Personen wieder anzeigen.

**Die 18 Tabellen mit Sicherheitsnetz:** `positions`, `players`, `seasons`, `training_series`, `trainings`, `matchdays`, `training_behavior_events`, `training_suspensions`, `training_suspension_exceptions`, `matchday_early_suspension_resets`, `matchday_nomination_reminders`, `training_behavior_event_audit`, `training_suspension_audit`, `matchday_early_suspension_reset_audit`, `matchday_nomination_reminder_audit`, `team_season_closure_audit`, `player_team_memberships`, `player_team_transfers`.
Einträge ohne eigene Kennung (Anwesenheit, Zu-/Absagen, Nominierungen) hängen an Training, Spieltag oder Spieler. Sie können ohne diese gar nicht eingefügt werden.

**Wirkung heute:** keine. Die Liste gelöschter Kennungen ist leer, bis L4 das erste Mal löscht.

## Reihenfolge beim Einspielen (wichtig)
1. **Datenbank-Migration.** Ohne sie schlägt jede neue Vorschau fehl, weil die Abfrage-Funktion fehlt.
2. **Edge Function `ap-br02-restore-preview` deployen** und zurücklesen.
3. **`index.html` und `src/`** kommen mit dem normalen DEV-Deploy. Der Kasten erscheint nur bei einer Anzahl über 0 und ist bis Schritt 2 wirkungslos.

## Sicherheit
- **Vorprüfung:** L2 vorhanden; L3 noch nicht vorhanden; alle 18 Tabellen vorhanden, jeweils mit uuid-Kennung `id`.
- **Nachprüfung:** 18 aktive Trigger; nur `service_role` darf die Abfrage aufrufen; App-Nutzer dürfen keine der beiden Funktionen ausführen.
- **App-Nutzer:** Der Trigger läuft mit den Rechten des Eigentümers. App-Nutzer brauchen keinen Zugriff auf `e21_private` und bekommen keinen (Test 4).
- **Rückbau von L2:** Fehlt die Liste, prüft das Sicherheitsnetz nichts und blockiert nichts.
- **Rückweg** (`rollback_draft.sql`): **Vorher** die Edge Function auf den Stand vor L3 zurücksetzen. Danach entfernt der Rückweg Trigger, beide Funktionen und den Index. Die Liste bleibt.

## Tests
- **PostgreSQL** (`test/run.sh`, lokal PG 16; CI PG 17.6 `.github/workflows/e21-l3-ci.yml`):
  - Ausgangsstand: Wiederherstellung auf dem Stand E24 4b-2 (md5 `2fe31766…`), L1, L2.
  - Rückweg vor L3 abgelehnt. Migration ausgeführt, zweiter Lauf abgelehnt.
  - 5 Prüfungen (`test/assertions.sql`):
    1. Die Abfrage nennt nur Treffer, leer bleibt leer, mehr als 5000 Kennungen werden abgelehnt.
    2. Rechte.
    3. 18 Trigger aktiv. Eine gelöschte Kennung wird abgelehnt; dieselbe Kennung in einer anderen Tabelle und neue Kennungen gehen.
    4. Als App-Nutzer: neu erlaubt, gelöscht abgelehnt.
    5. Ein veralteter Plan mit gelöschtem Spieler bricht ab, nichts wird geschrieben; ein normaler Plan läuft.
  - Die Ausführungsfunktion ist unverändert.
  - Ohne Liste gibt es keinen Abbruch.
  - Der Rückweg entfernt alles außer der Liste. Danach wird die Migration erneut ausgeführt.
- **Deno** (`restore-e21-retention-filter_test.ts`, 6 Tests):
  - Kandidaten-Kennungen.
  - Ohne Treffer bleibt das Backup unverändert.
  - Kette ab einem gelöschten Training.
  - Gelöschter Spieler samt Wechsel; Groß-/Kleinschreibung der Kennung spielt keine Rolle.
  - Eine Kennung aus einer anderen Tabelle trifft nicht.
  - Plan ohne die gelöschten Einträge ist gültig (JS-Spiegel der Ausführung); die Vorschau nennt die Anzahl; ungültige Anzahl wird 0.
- **Alle bisherigen Wiederherstellungs-Tests:** 22 CI-Schritte lokal bestanden, dazu `deno check` der Vorschau.

## Praxistest in DEV (Vorschlag, jeder Schritt mit eigener Freigabe)
1. Der Product Owner erstellt in DEV eine Sicherung des G-Junioren-Testteams.
2. Er legt ein Test-Training an, erstellt **danach** noch eine Sicherung und löscht dann das Test-Training in der App.
3. Ich trage die Kennung dieses Trainings in DEV in `e21_private.deleted_records` ein (Kategorie `praxistest`). Das stellt einen Löschlauf nach.
4. Der Product Owner prüft die zweite Sicherung in der Vorschau. Erwartet wird: Kasten „1 Eintrag wird nicht ergänzt …“ (oder mehr, wenn Anwesenheiten dazugehören), und das Training steht nicht unter „wird ergänzt“.
5. Ich entferne den Test-Eintrag wieder aus der Liste.

## Nicht Teil von L3
- Das echte Löschen und das Eintragen in die Liste (L4 und folgende).
- Bilder: Die Wiederherstellung stellt keine Bilder wieder her.
- Notizen bei vorhandenen Spielern („neuer gewinnt“): wird bei L6a gelöst (Leeren der Notiz setzt `updated_at`).
