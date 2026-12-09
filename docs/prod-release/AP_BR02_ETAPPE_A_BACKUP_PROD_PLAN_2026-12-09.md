# AP-BR02 Etappe A – neues Backup nach PROD (Plan, 09.12.2026)

**Status:** A0 abgeschlossen (09.12.2026, siehe Abschnitt 5; Kurztest in DEV laut Rückmeldung des Nutzers ok). A1 abgeschlossen (PROD nur gelesen, keine Abweichung, `AP_BR02_ETAPPE_A1_PROD_READONLY_2026-12-09.md`). A2 erledigt (altes PROD-Backup vom Nutzer gesichert). A3 erledigt (`create-backup-package` PROD Version 1, SUPA-2026-014). A4 ausgeführt und laut Rückmeldung des Nutzers ok. A5 laut Rückmeldung des Nutzers ok (neues Backup in PROD erstellt und geprüft). A6 erledigt. **Etappe A abgeschlossen.** Jeder Schritt mit Supabase, GitHub-Workflow oder PROD nur nach ausdrücklicher Freigabe des Nutzers.

**Ziel:** Die eine PROD-Mannschaft kann mit dem **neuen Backup** gesichert werden: serverseitig erstellt, vollständig (Kern, Training, Spieltage, Saison, Karten/Sperren, Protokolle, Bilder), im Browser verschlüsselt. Die **Wiederherstellung** kommt erst in Etappe B und bleibt in PROD bis dahin ausgeblendet.

## 1. Ausgangslage (aus dem Repository geprüft, ohne Supabase)

1. **Die PROD-App ist der Stand von `main`.** `main` zweigt bei `5c726c2` ab und hat danach drei eigene Commits, die nicht auf `develop` liegen:
   - `844536a` Hotfix Teambildung nach Anwesenheit: inhaltlich schon auf `develop`.
   - `6d88818` Workflow `deploy-main.yml` („Main Deploy“, deployt `main` unverändert).
   - `80b0e3c` nur die Datei `supabase/migrations/20261204160000_ap_br02_restore_receipt_issue_rpc_v1.sql`; sie liegt auf `develop` bereits mit gleichem Namen.
2. **Der Workflow „Deploy PROD“** schiebt `develop` per Fast-Forward nach `main` und bricht ab, wenn `main` eigene Commits hat. Heute würde er also **abbrechen**.
3. **Die App kommt nur als Ganzes nach PROD.** Unterschiede `main` → `develop` in `index.html` (42 Commits): fast ausschließlich AP-BR02 (Backup-Dialog, Verschlüsselung, Backup prüfen, Restore-Vorschau/-Ansicht) und eine kleine Überschriften-Korrektur in den Einstellungen. Dazu kommen neue Dateien: `src/backup/*.js` und `vendor/zipjs/2.25.0/`.
4. **Das neue Backup braucht in PROD:**
   - Edge Function **`create-backup-package`** (liest mit Service-Rolle, prüft vorher die Berechtigung über `is_team_admin` bzw. `can_manage_club_context`).
   - **Keine neue Datenbank-Migration.** Alle neuen Migrationen seit `5c726c2` betreffen nur die Wiederherstellung bzw. die Wappen-Leseregel.
   - Keine eigenen Secrets; die Funktion nutzt nur die Standard-Umgebung von Supabase.
5. **Zwei Code-Anpassungen sind vorher nötig:**
   - `create-backup-package` erlaubt heute nur `https://dev.kadassist.de` (CORS). `https://kadassist.de` muss ergänzt werden, sonst blockiert der Browser in PROD.
   - Die Restore-Vorschau und -Ausführung rufen Funktionen auf, die es in PROD noch nicht gibt. Sie müssen in PROD **ausgeblendet** werden, bis Etappe B fertig ist. Das lokale „Backup prüfen“ (ohne Server) darf bleiben.

## 2. Schritte

| Nr. | Schritt | Wo | Freigabe nötig |
|---|---|---|---|
| A0 | Code vorbereiten (siehe 2.1) und in DEV testen | `develop`, DEV | nein (nur Code und DEV-App); Deploy der Funktion in DEV: ja |
| A1 | PROD nur lesen: Vergleich und Sicherung des Ist-Stands | PROD, read-only | **ja** |
| A2 | Altes JSON-Backup in der heutigen PROD-App ziehen (zusätzliche Kopie) | Nutzer | – |
| A3 | `create-backup-package` in PROD deployen | PROD | **ja** |
| A4 | App nach PROD (Workflow „Deploy PROD“) | GitHub → PROD | **ja** |
| A5 | Test in PROD: neues Backup erstellen und lokal prüfen | Nutzer | – |
| A6 | Dokumentation abschließen | `develop` | nein |

### 2.1 A0 – Code vorbereiten (nur `develop`)

1. **CORS:** `https://kadassist.de` in `create-backup-package` ergänzen. Danach in DEV neu deployen (Freigabe), damit DEV und PROD denselben Code haben.
2. **Schalter „Wiederherstellung in PROD aus“:** Ist die App mit der PROD-Supabase verbunden, werden die Restore-Vorschau und alles danach nicht angeboten. Stattdessen steht nach „Backup prüfen“ der Hinweis „Wiederherstellung folgt in Kürze“. In DEV ändert sich nichts. Der Schalter wird in Etappe B entfernt.
3. **`main` in `develop` zusammenführen** (Merge von `origin/main`, Konflikt beim Hotfix nach `develop`-Stand lösen). Danach enthält `develop` die drei `main`-Commits und „Deploy PROD“ kann vorspulen. Kein Push auf `main` in diesem Schritt.
4. **Tests:** CI lokal, Browser-Tests, Backup-Export-Check, ein Test, dass der Schalter in PROD-Konfiguration greift und in DEV nicht.
5. **Kurztest in DEV durch den Nutzer:** Backup erstellen und prüfen funktioniert unverändert; Wiederherstellung in DEV weiterhin möglich.

### 2.2 A1 – PROD nur lesen (Freigabe)

Nur lesende Abfragen und Listen, keine Änderung:
- Gibt es alle Tabellen und Spalten, die `create-backup-package` liest (32 Tabellen, Spaltenlisten aus `TEAM_TABLES`)?
- Gibt es `is_team_admin(uuid)` und `can_manage_club_context(uuid)` mit EXECUTE für `authenticated`?
- Welche Edge Functions sind in PROD aktiv (Name, Version, `verify_jwt`)? Existiert `create-backup-package` schon?
- Storage-Buckets für Spielerfotos und Wappen vorhanden?
- Migrations-Ledger: welche AP-BR02-Einträge existieren bereits (für Etappe B)?
- Ergebnis wird im Repository abgelegt (`docs/prod-release/`), ohne personenbezogene Daten.

Weicht etwas ab, stoppe ich und melde mich, bevor es weitergeht.

### 2.3 A3 – Edge Function in PROD (Freigabe)

- Deploy `create-backup-package` (Dateien `index.ts`, `audit-export-contract.ts`; nicht die Testdatei), `verify_jwt` wie in DEV.
- Nachprüfung: Dateien bytegleich mit `develop`; OPTIONS von `https://kadassist.de` → 200 mit CORS-Kopf; POST ohne Anmeldung → 401.
- Eintrag in `SUPABASE_CHANGELOG.md`.
- **Rückbau:** Funktion in PROD löschen oder vorherige Version erneut deployen (falls es eine gab). Die heutige App nutzt sie nicht, also ohne Auswirkung.

### 2.4 A4 – App nach PROD (Freigabe)

- Workflow „Deploy PROD“ auf dem geprüften `develop`-Commit starten. Er setzt PROD-URL und -Schlüssel ein, schiebt `main` vor und veröffentlicht kadassist.de.
- Nachprüfung: kadassist.de lädt, Anmeldung klappt, App spricht mit PROD (nicht DEV), Backup-Dialog sichtbar, Wiederherstellung ausgeblendet, Spieltag/Training normal bedienbar.
- **Rückbau:** Revert-Commit auf `develop`, erneut „Deploy PROD“. Notfalls „Main Deploy“ auf einem Rückbau-Stand. Daten sind nicht betroffen, weil die App-Änderung keine Daten schreibt.

### 2.5 A5 – Test in PROD (Nutzer)

1. In PROD als Mannschafts-Admin: „JSON sichern“ → Umfang Mannschaft, **alle Bereiche** → Passwort vergeben → Datei speichern.
2. „Backup prüfen“ mit dieser Datei und dem Passwort → Ergebnis vollständig, ohne Fehler.
3. Datei **und** Passwort sicher aufbewahren (getrennt). Ohne Passwort ist das Backup nicht lesbar.

## 3. Was Etappe A ausdrücklich nicht macht

- Keine Datenbank-Migration in PROD, keine Daten-, Tabellen-, RLS- oder Storage-Änderung.
- Keine Wiederherstellung in PROD (Funktionen `ap-br02-restore-preview`/`-apply` und Restore-Migrationen folgen in Etappe B).
- Die Wappen-Leseregel für den Superadmin (DB-MIG-2026-IMGSEC03-SA) ist nicht Teil von Etappe A; sie kann separat freigegeben werden.
- Nichts an „TEST G1–G5“, „KADAssist E05 TESTDATEN“ oder TuS Hoberge.

## 4. Risiken

| Risiko | Gegenmaßnahme |
|---|---|
| App-Stand `develop` enthält mehr als nur das Backup | Unterschied geprüft: fast nur AP-BR02; Restore in PROD per Schalter aus; Nachprüfung nach A4 |
| PROD-Datenbank weicht von DEV ab (fehlende Spalte) | A1 vor jedem Deploy; Abbruch bei Abweichung |
| Backup bricht in PROD ab (CORS, Rechte, Größe) | CORS-Anpassung in A0; Test A5; App bleibt sonst voll nutzbar |
| Passwort geht verloren | Hinweis im Dialog; Nutzer bewahrt Passwort getrennt auf |

## 5. Stand A0 (09.12.2026)

- `origin/main` in `develop` zusammengeführt (Merge-Commit; Konflikt in `20261204160000_ap_br02_restore_receipt_issue_rpc_v1.sql` nach `develop`-Fassung gelöst, `index.html` ohne Unterschied, `deploy-main.yml` übernommen). Geprüft: `main` ist jetzt Vorfahr von `develop`, „Deploy PROD“ kann vorspulen.
- `index.html`: Schalter `RESTORE_ENABLED` (aus, wenn die App mit der PROD-Projektkennung läuft). In PROD zeigt „Backup prüfen“ statt der Vorschau den Hinweis „Die Wiederherstellung wird in Kürze freigeschaltet“; `openRestoreReview` bricht ab. In DEV unverändert.
- `index.html`: alter Knopf „JSON wiederherstellen“, die alte Funktion `importJSON` (war in `develop` bereits gesperrt, in PROD heute noch aktiv und ersetzend) und die Karte „Backup-Diagnose“ entfernt. Kartentext: „Backup der Mannschaftsdaten erstellen, prüfen und daraus wiederherstellen.“
- `create-backup-package`: CORS um `https://kadassist.de` ergänzt.
- Tests: CI lokal grün, Browser-Tests grün, Start der App mit DEV- und simulierter PROD-Konfiguration geprüft (Schalter DEV an, PROD aus; alter Knopf nicht mehr vorhanden; keine Startfehler außer durch die Test-Attrappe).
- `create-backup-package` in DEV als Version 7 deployt (SUPA-2026-013), CORS geprüft: kadassist.de und dev.kadassist.de erlaubt, fremde Herkunft nicht; ohne Anmeldung 401.
- Kurztest in DEV (09.12.2026, laut Rückmeldung des Nutzers **ok**): nur noch „JSON sichern“ und „Backup prüfen“, Backup erstellen und prüfen funktioniert, Vorschau in DEV weiterhin angeboten.

## 6. Stand A4 (09.12.2026)

- Freigabe des Nutzers: „Freigabe erteilt“.
- Workflow „Deploy PROD“ manuell auf `develop` gestartet: Run `48403618824`, Job `deploy-prod` erfolgreich (19 s). PROD-URL und -Schlüssel per Workflow eingesetzt, `main` per Fast-Forward von `80b0e3c` auf `7380704` (= `develop`), GitHub Pages veröffentlicht.
- Prüfung der Live-Seite aus dieser Arbeitsumgebung nicht möglich (Netzwerkfreigabe erlaubt kadassist.de nicht); Sichtprüfung durch den Nutzer.
- Rückbau: Revert-Commit auf `develop` und erneut „Deploy PROD“.

## 7. Abschluss (09.12.2026)

- A4 Sichtprüfung laut Rückmeldung des Nutzers **ok** (App lädt, Daten unverändert, nur „JSON sichern“ und „Backup prüfen“).
- A5 laut Rückmeldung des Nutzers **ok**: neues Backup in PROD erstellt und mit „Backup prüfen“ geprüft. Damit ist auch `create-backup-package` in PROD praktisch nachgewiesen (SUPA-2026-014, offener HTTP-Nachweis erledigt).
- Offen für Etappe B (Wiederherstellung in PROD): Restore-Migrationen ab `20261204063000`, Funktionen `ap-br02-restore-preview` (V20) und `ap-br02-restore-apply`, Entfernen des Schalters `RESTORE_ENABLED`; optional Wappen-Leseregel (DB-MIG-2026-IMGSEC03-SA). Jeweils nur mit Freigabe.
