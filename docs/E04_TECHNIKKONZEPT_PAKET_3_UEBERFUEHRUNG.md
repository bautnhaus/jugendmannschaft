# E04 Technikkonzept Paket 3: Saisonverwaltung im Verein und Überführung des Altbestands

- **Status:** Technikkonzept mit Entscheidungen T-13 bis T-17 (21.12.2026). Vorabprüfung V11–V14 in DEV erledigt (Abschnitt 8.1). Paket 7a seit 22.12.2026 in DEV und PROD (Release-Plan `docs/prod-release/E04_PAKET_7A_PROD_RELEASE_PLAN_2026-12-22.md`). Paket 3a (Datenbank: Saisonverwaltung, Überführung, Protokoll, Hinweise) seit 23.12.2026 in DEV (Ledger `20261223153513`, DB-MIG-2026-E04-3A; `docs/e04-paket-3a/README.md`), ohne Wirkung für Nutzer bis zur App. Paket 3b (App: Bereich „Saisons“ im Vereinsbereich) seit 24.12.2026 in DEV (Commit `ff018ef`); Praxistest in DEV mit TuS Hoberge bestanden (DB-DATA-2026-E04-3B-DEV, DB-READ-2026-12-24-E04-15). Paket 3a und 3b seit 24.12.2026 in PROD (Release-Plan `docs/prod-release/E04_PAKET_3_PROD_RELEASE_PLAN_2026-12-24.md`). erste echte Überführung in PROD am 25.12.2026 (Hoberge, DB-DATA-2026-E04-3C-PROD; Plan `docs/prod-release/E04_PAKET_3C_PROD_PLAN_2026-12-25.md`). Überführung TV am 25.12.2026 (DB-DATA-2026-E04-3C-PROD-TV). Paket 3 abgeschlossen: alle Vereine in PROD überführt (Hoberge und TV, 25.12.2026). Jeder weitere Schritt braucht eine eigene Freigabe.
- **Spezifikation:** `docs/E04_SAISONVERWALTUNG_SPEZIFIKATION.md` (E-05, E-07, E-16, E-18, E-20, E-21; R-01, R-02, R-06, R-07, R-20, R-21, R-22; AK-16, AK-18)
- **Vorgänger:** Paket 1 (`docs/E04_TECHNIKKONZEPT_PAKET_1_VEREINSSAISON.md`), Paket 2 (`docs/E04_TECHNIKKONZEPT_PAKET_2_TERMINE_NACH_DATUM.md`), beide in DEV und PROD.

## 1. Ziel und Umfang

Paket 3 macht die Vereinssaison für echte Vereine nutzbar:

1. **Saisonverwaltung im Vereinsbereich:** Der Vereinsadmin sieht die Saisons seines Vereins, legt neue an (mit Vorschlag) und ändert Name, Start und Ende nach R-07.
2. **Hinweise im Vereinsbereich (R-21, E-20):** „Saison endet in 30 Tagen, Folgesaison fehlt“ und „Heute läuft keine Saison“.
3. **Überführung des Altbestands (R-20, E-18):** einmalig je Verein, per Assistent in der App. Danach gelten für den Verein die Regeln aus Paket 2.

**Vorbedingung (Paket 7a, Abschnitt 2):** Die Wiederherstellung aus Sicherungen muss in überführten Vereinen funktionieren, **bevor** in PROD der erste Verein überführt wird (Paket 2, Abschnitt 11).

**Nicht in Paket 3:**
- Abschluss einer Saison, Sperre nach Abschluss, „aktiv“ nach Datum in E05 (Paket 4). Der Hinweis „Saison beendet, Abschluss offen“ kommt mit Paket 4.
- Saisonplanung und Wechsel (Paket 5), Statistik (Paket 6).
- Vereinssaisons im Backup (T-04 bleibt: sie gehören zum Verein, nicht zur Mannschaft).
- E21: keine Änderung, nur Abhängigkeiten (Abschnitt 9).

## 2. Vorbedingung Paket 7a: Wiederherstellung in überführten Vereinen (R-22)

### 2.1 Heutiges Verhalten (gelesen im Code)

Die Wiederherstellung läuft in zwei Schritten:
- **Vorschau** (Edge Function `ap-br02-restore-preview`): liest die Mannschaft, filtert gelöschte Daten heraus (E21 L3, `restore-retention-filter.js`), prüft Saisons je Mannschaft (`restore-season-guard.js`: einfügen, behalten, Konflikt) und baut den Zeilenplan (`restore-row-plan.js`).
- **Ausführen** (`ap_br02_private.apply_restore_preview_receipt_v1`): schreibt den Plan **alles oder nichts**.

Trainings und Spieltage werden mit der Saison aus der Sicherung geschrieben (`season_id` im Einfügen und im Aktualisieren). Saisons aus der Sicherung werden neu angelegt, wenn sie fehlen.

### 2.2 Was in einem überführten Verein heute passieren würde

| Fall | Datenbank-Regel aus Paket 2 | Folge |
|---|---|---|
| Saison aus der Sicherung fehlt und soll angelegt werden | EA406 | ganze Wiederherstellung scheitert |
| Termin, dessen Datum in keiner Vereinssaison liegt | EA401 | ganze Wiederherstellung scheitert |
| Termin in einer abgeschlossenen Saison neu anlegen | EA402 | ganze Wiederherstellung scheitert |
| Termin wird über eine Saisongrenze verschoben | EA403 | ganze Wiederherstellung scheitert |
| Saison eines Termins wird direkt geändert | EA404 | ganze Wiederherstellung scheitert |

Es gehen also keine Daten kaputt, aber die Wiederherstellung wäre praktisch nicht nutzbar.

### 2.3 Lösung: neuer Filter in der Vorschau (wie E21 L3)

Nur für Mannschaften in überführten Vereinen. Für alle anderen bleibt alles wie heute.

1. Die Vorschau liest zusätzlich den Saisonkalender des Vereins (Vereinssaisons mit Start, Ende, abgeschlossen) und das Kennzeichen „überführt“.
2. **Saisons aus der Sicherung** werden nie angelegt oder geändert. Vorhandene bleiben unverändert. Die Saison-Prüfung je Mannschaft entfällt für diese Vereine.
3. **Termine** werden nach ihrem Datum geprüft:
   - Datum liegt in einer **offenen** Vereinssaison: wird wiederhergestellt. Die Saison bestimmt die Datenbank nach dem Datum (Paket 2); die Saison aus der Sicherung wird nicht mitgeschickt.
   - Datum liegt in **keiner** Vereinssaison oder in einer **abgeschlossenen**: wird **nicht** wiederhergestellt, mit Hinweis.
   - Bei einem **vorhandenen** Termin, dessen Datum in der Sicherung in einer anderen Saison liegt: das Datum wird nicht zurückgesetzt, der Termin bleibt wie er ist, mit Hinweis.
4. **Abhängige Daten** übersprungener Termine (Anwesenheit, Rückmeldungen, Spieltag-Aufstellung, Karten) werden ebenfalls übersprungen, genau wie beim E21-L3-Filter.
5. Die Vorschau zeigt z. B.: „3 Termine werden nicht wiederhergestellt, weil es für ihr Datum keine offene Saison gibt.“ und „Saisons werden im Vereinsbereich verwaltet und nicht aus der Sicherung übernommen.“

**Sicherheitsnetz:** Ändert sich zwischen Vorschau und Ausführen der Saisonkalender (z. B. Saison abgeschlossen), lehnt die Datenbank-Regel ab und die Ausführung schreibt nichts (alles oder nichts). Die App bittet dann, die Vorschau neu zu starten.

**Umfang:** voraussichtlich nur die Edge Function (neuer Baustein `restore-e04-season-filter.js` mit Tests); die Ausführung in der Datenbank bleibt unverändert, weil die Vorschau `season_id` gar nicht erst in den Plan schreibt. Das wird beim Umsetzen im lokalen Test bestätigt. Falls doch eine Änderung an der Ausführung nötig wird, kommt sie als eigene Migration mit Freigabe.

**Test in DEV:** mit dem überführten Testverein IR (Sicherung erstellen, Termin außerhalb jeder Saison und in der abgeschlossenen Saison 2025/2026 vorbereiten, Vorschau und Ausführen).

## 3. Datenbank (Paket 3a)

### 3.1 Saisons verwalten (R-01, R-06, R-07)

Neue Serverfunktionen, nur für Vereinsadmins des Vereins und Superadmins im Vereinskontext; geprüft am Server:

| Funktion | Zweck | Regeln |
|---|---|---|
| `e04_create_club_season(club, name, start, end)` | Saison anlegen | Name im Verein eindeutig, Start ≤ Ende, keine Überschneidung (vorhandene Prüfung aus Paket 1) |
| `e04_update_club_season(id, name, start, end)` | Name und Daten ändern | nur offene Saisons; alle Termine der Saison bleiben darin (R-07); Name und Daten werden an die zugeordneten Mannschaftssaisons weitergegeben (T-17) |
| `e04_delete_club_season(id)` | Saison löschen | nur wenn sie nie benutzt wurde (T-17) |
| `e04_club_season_hints(club)` | Hinweise lesen | Abschnitt 5 |

Direktes Schreiben in `club_seasons` bleibt für Nutzer gesperrt (wie Paket 1).

### 3.2 Überführung (R-20, E-18)

Zwei Serverfunktionen, gleiche Berechtigung wie oben:

**`e04_migration_preview(club)`** (nur lesend) liefert:
- alle Mannschaftssaisons des Vereins mit Name, Start, Ende, Mannschaft, Anzahl Termine, frühester und spätester Termin;
- einen **Vorschlag** für Vereinssaisons (Abschnitt 3.3);
- für die bereits angelegten Vereinssaisons: welche Termine wohin fallen;
- **Termine ohne passende Saison** (Datum, Mannschaft, Art);
- **Termine, die ihre Mannschaftssaison wechseln würden** und dabei an Sperren oder Karten hängen (Abschnitt 3.4).

**`e04_migrate_club(club, preview_fingerprint)`** führt aus, in einem Schritt (alles oder nichts), unter Sperre je Verein, über den Systemweg:
1. prüft, dass sich seit der Vorschau nichts geändert hat (Fingerabdruck), dass keine Termine ohne Saison übrig sind (T-14) und keine Konflikte nach 3.4 bestehen;
2. ordnet jede Mannschaftssaison einer Vereinssaison zu (gleicher Name; sonst die Vereinssaison, in die ihre Termine fallen); Start und Ende folgen dann der Vereinssaison (Mitführung aus Paket 1);
3. ordnet jeden Termin nach Datum zu; fehlt die Mannschaftssaison, entsteht sie wie in Paket 2 (T-08);
4. setzt „aktiv“ je Mannschaft passend zur laufenden Saison (Abschnitt 3.5);
5. schreibt das Protokoll (T-16) und setzt das Kennzeichen „überführt“.

**Protokoll (T-16):** neue Tabelle `e04_club_migration_log` (nur Systemweg, für Nutzer nicht lesbar und nicht schreibbar). Sie hält je Verein den Stand vor der Überführung fest: bisherige Saison jedes Termins, bisherige Zuordnung und „aktiv“ jeder Mannschaftssaison sowie die neu entstandenen Mannschaftssaisons. Ein Rücknahme-Skript stellt diesen Stand wieder her und entfernt das Kennzeichen „überführt“. Es wird nur von uns ausgeführt, mit Deiner ausdrücklichen Freigabe; in der App gibt es keinen Knopf. Das Skript verweigert, wenn seit der Überführung Termine in neuen Saisons angelegt wurden, die es nicht sauber zurückführen kann, und nennt sie.

Mannschaften ohne Verein sind nicht betroffen (heutiges Verhalten, Paket 1 V5). Stillgelegte Mannschaften des Vereins werden mit überführt, damit jeder Termin des Vereins eine Saison hat (R-20).

### 3.3 Vorschlag der Saisons

Sportartneutral, ohne festen Saisonbeginn:
- Gruppiert nach Saisonname der Mannschaften (z. B. alle „2025/2026“).
- Start = frühester Start, Ende = spätestes Ende dieser Mannschaftssaisons; fehlt ein Datum, frühester bzw. spätester Termin.
- Termine ohne Saison werden der vorgeschlagenen Saison zugeordnet, in deren Zeitraum sie fallen; sonst erscheinen sie als „ohne passende Saison“.
- Wird eine Mannschaftssaison einer Vereinssaison mit anderem Namen zugeordnet, übernimmt sie deren Namen (T-17). Die Vorschau zeigt jede solche Umbenennung an. E05-Protokolle behalten den alten Namen (`season_name_snapshot`).
- Überschneiden sich Vorschläge, zeigt die App das an; der Vereinsadmin passt die Daten an. Die App empfiehlt, der Vereinsadmin entscheidet und legt die Saisons selbst an (E-18).

### 3.4 Schutz der E05-Daten

Sperren und Karten aus E05 speichern die Mannschaftssaison (z. B. `training_suspensions.season_id`, `matchday_early_suspension_resets.season_id`, `team_season_closure_audit`). Würde ein Termin mit solchen Daten bei der Überführung in eine **andere** Mannschaftssaison wandern, passten Termin und Sperre nicht mehr zusammen.

Regel: Die Überführung **verschiebt keinen Termin mit E05-Daten in eine andere Mannschaftssaison**. Solche Fälle zeigt die Vorschau; der Vereinsadmin passt die Saisondaten so an, dass der Termin in seiner bisherigen Saison bleibt. Nach den Zahlen aus Paket 1 und 2 (PROD: 1 Saison, 29 Trainings, 8 Spieltage) erwarten wir das selten; die lesende Vorabprüfung (Abschnitt 8) klärt es.

Mannschaftssaisons werden bei der Überführung **nicht gelöscht**. Eine leer gewordene Mannschaftssaison ohne passende Vereinssaison bleibt als Altsaison erhalten (nicht aktiv, nicht zugeordnet); sie stört nicht, weil Paket 2 nur mit zugeordneten Saisons arbeitet. Gibt es eine gleichnamige Vereinssaison, wird sie ihr zugeordnet (dann kein EA405).

### 3.5 „Aktiv“ bis Paket 4

E05 nutzt bis Paket 4 weiter „aktiv“ (Paket 2, Abschnitt 11). Die Überführung setzt einmalig:
- Mannschaftssaison der laufenden Vereinssaison: aktiv; alle anderen: nicht aktiv.
- Liegt heute **in einer Lücke** (keine laufende Saison): bleibt „aktiv“ bei der bisher aktiven Mannschaftssaison, wenn sie zur zuletzt beendeten Vereinssaison gehört; sonst keine aktive. So arbeitet E05 (Karten nachtragen) wie heute weiter.
- Eine in E05 abgeschlossene Mannschaftssaison (Eintrag in `team_season_closure_audit`) wird nie wieder aktiv.

Die tägliche Pflege nach Datum kommt mit Paket 4.

### 3.6 Rechte aufräumen (Hinweis aus Paket 1)

Mannschaftsadmins dürfen heute Saisons direkt anlegen, ändern und löschen (Paket 1, V1). Die App nutzt das nicht. In überführten Vereinen sperrt Paket 2 Anlegen, Umbenennen und Löschen bereits (EA406), die Daten zugeordneter Saisons schützt Paket 1. Paket 3 entzieht zusätzlich das direkte Löschen zugeordneter Mannschaftssaisons für alle Vereine (sonst verlieren Termine ihre Saison, V2). Weitere Rechte bleiben, damit nicht überführte Vereine wie heute arbeiten.

## 4. App (Paket 3b)

Im Vereinsbereich (für Vereinsadmin und Superadmin im Vereinskontext) ein neuer Abschnitt **„Saisons“**. Bauteile nur aus dem Design System; Entwurf mit Vorschaubildern vor der Umsetzung.

**Vor der Überführung:**
- Hinweis: „Die Saisons Deines Vereins sind noch nicht eingerichtet. Die App arbeitet bis dahin wie bisher.“ Knopf „Saisons einrichten“.
- Assistent in drei Schritten:
  1. **Vorschlag ansehen:** Liste der vorgeschlagenen Saisons mit Zeitraum und Anzahl Termine.
  2. **Saisons anlegen und anpassen:** jede Saison übernehmen oder Daten ändern; Termine ohne passende Saison werden mit Datum und Mannschaft gezeigt, mit Hilfe „Lege dafür eine frühere Saison an.“
  3. **Überführen:** Zusammenfassung („28 Trainings und 8 Spieltage werden der Saison 2026/2027 zugeordnet.“), Bestätigung, Ausführen.

**Nach der Überführung:**
- Liste der Saisons (neueste oben) mit Zeitraum und Kennzeichen „läuft“ bzw. „abgeschlossen“.
- „Saison anlegen“: schlägt als Start den Tag nach dem Ende der letzten Saison und eine Dauer von einem Jahr vor (E-07); Name als Vorschlag „2027/2028“ bzw. „2027“, frei änderbar.
- Saison antippen: Name, Start, Ende ändern (offen), Löschen (nur ungenutzt). Ablehnungen mit verständlichem Text (z. B. „Das neue Ende würde 3 Trainings aus der Saison nehmen.“).
- Hinweise oben im Abschnitt (Abschnitt 5).

Trainer und Mannschaftsadmins sehen die Saisons weiterhin nur in ihren Formularen (Paket 2), ändern nichts.

## 5. Hinweise (R-21, E-20)

Nur im Vereinsbereich, nur für den Vereinsadmin, keine E22-Benachrichtigung:
- „Die Saison 2026/2027 endet in 30 Tagen. Lege die nächste Saison an.“ (ab 30 Tage vor Ende, wenn keine Folgesaison existiert)
- „Heute läuft keine Saison. In dieser Zeit können keine Termine angelegt werden.“ (Lücke, R-02)
- vor der Überführung: „Saisons noch nicht eingerichtet.“

## 6. Fehlermeldungen (neu, Fortsetzung von EA401–EA406)

| Code | Text für Nutzer |
|---|---|
| EA407 | Diese Saison überschneidet sich mit einer anderen Saison des Vereins. |
| EA408 | Ein Termin läge danach außerhalb der Saison. Passe Start oder Ende an. |
| EA409 | Diese Saison ist abgeschlossen und kann nicht mehr geändert werden. |
| EA410 | Diese Saison wird schon verwendet und kann nicht gelöscht werden. |
| EA411 | Es gibt noch Termine ohne passende Saison. Lege dafür zuerst eine Saison an. |
| EA412 | Seit der Vorschau hat sich etwas geändert. Bitte sieh Dir die Vorschau noch einmal an. |

Die genauen Codes werden beim SQL-Entwurf festgelegt.

## 7. Paketschnitt und Reihenfolge

| Schritt | Inhalt | DEV | PROD |
|---|---|---|---|
| 7a | Wiederherstellung in überführten Vereinen (Abschnitt 2) | Edge Function, Test mit IR | **vor** dem ersten überführten Verein |
| 3a | Datenbank: Saisonverwaltung, Überführung, Protokoll, Hinweise | Migration mit Rückweg | ohne Wirkung, bis ein Verein überführt |
| 3b | App: Abschnitt „Saisons“ und Assistent | Praxistest mit einem Kopie-Verein | danach |
| 3c | Erste Überführung eines echten Vereins | – | nur mit Deiner ausdrücklichen Freigabe, mit Sicherung vorher |

## 8. Lesende Vorabprüfung (vor dem SQL-Entwurf, mit Freigabe)

In DEV und später PROD, nur Anzahlen:
- V11: Termine, deren Datum außerhalb von Start/Ende ihrer Mannschaftssaison liegt.
- V12: Termine mit E05-Daten (Sperren, Karten) je Mannschaftssaison.
- V13: Mannschaftssaisons ohne Start oder Ende, mit Abschluss-Eintrag, je Verein.
- V14: Spannweite der Termindaten je Verein und Saisonname (für den Vorschlag).

Die SQL-Texte zeige ich Dir vorher vollständig.

### 8.1 Ergebnis DEV (21.12.2026, DB-READ-2026-12-21-E04-12)

| Verein | überführt | Mannschaften | Saisons | Saisonnamen | Termine | ohne Saison / außerhalb | Karten / Sperren / Früh-Abbauten |
|---|---|---|---|---|---|---|---|
| IR (Testverein) | ja | 1 | 1 | 2026/2027 | 18 Trainings, 1 Spieltag | 0 / 0 | 0 / 0 / 0 |
| `7f0e09be…` | nein | 3 | 3, davon 2 ohne Start/Ende | „2026/2027“, „TEST-Saison Kaderlogik 2026“ | 37 Trainings, 21 Spieltage (10.09.2026–09.01.2027) | 0 / 0 | 80 / 11 / 10 |
| `a9b20000…` | nein | 2 | 2 | „AP-BR02 Test 2026/27“ | 2 Trainings, 2 Spieltage | 0 / 0 | 2 / 2 / 2 |
| ohne Verein | – | 3 | 0 | – | 4 Spieltage | 4 / 0 | 0 |

Keine Saison in E05 abgeschlossen; je Mannschaft genau eine aktive Saison; keine Karte an einem Termin ohne Saison oder außerhalb seiner Saison.

Folgerungen:
1. In DEV blockiert nichts die Überführung (T-14, Abschnitt 3.4).
2. Unterschiedliche Saisonnamen im selben Zeitraum (`7f0e09be…`) führen bei der Zuordnung zu einer Umbenennung der Mannschaftssaison; die Vorschau zeigt sie an (Abschnitt 3.3).
3. Die 4 Spieltage ohne Saison gehören zu Mannschaften ohne Verein und sind nicht betroffen.

Die gleiche Prüfung in PROD erfolgt kurz vor Schritt 3c, damit die Zahlen aktuell sind.

## 9. Abhängigkeiten

- **E21:** Nach der Überführung hat jeder Termin eine Saison mit Ende (R-20); E21 L5 kann darauf aufbauen. Der Filter in 7a arbeitet nach dem E21-L3-Filter und passt dazu. An E21 wird nichts geändert.
- **E05:** nutzt „aktiv“ bis Paket 4 (Abschnitt 3.5); E05-Daten werden bei der Überführung nicht verschoben (3.4).
- **E24:** keine Berührung.

## 10. Risiken

| Risiko | Gegenmaßnahme |
|---|---|
| Wiederherstellung scheitert in überführten Vereinen | 7a vor der ersten Überführung in PROD |
| Überführung ordnet falsch zu | Vorschau mit Zahlen, Bestätigung, Fingerabdruck, alles oder nichts, Protokoll für den Rückweg (T-16) |
| E05-Sperren passen nicht mehr zu Terminen | 3.4: solche Termine wandern nicht |
| Unterschiedliche Saisonnamen in einem Verein | Vorschlag gruppiert nach Name, Vereinsadmin passt an |
| Parallele Chats ändern `index.html` | Umsetzung in kleinen Schritten, frisch von `develop` |

## 11. Entscheidungen

| Nr. | Frage | Entscheidung |
|---|---|---|
| T-13 | Reihenfolge Wiederherstellung und Überführung | **7a geht allein und vor der ersten Überführung nach PROD.** Klein, ohne Wirkung für nicht überführte Vereine, mit IR testbar. (21.12.2026) |
| T-14 | Termine ohne passende Saison bei der Überführung | **Überführung erst, wenn alle Termine passen.** Die App zeigt die übrigen, der Vereinsadmin legt eine frühere Saison an. Danach hat jeder Termin eine Saison (R-20, E21 L5). (21.12.2026) |
| T-15 | Wer überführt | **Vereinsadmin und Superadmin im Vereinskontext (E-18).** Die erste echte Überführung in PROD macht der Product Owner bzw. ein Superadmin gemeinsam mit Claude, mit Sicherung vorher (Schritt 3c). (21.12.2026) |
| T-16 | Rückweg nach einer Überführung | **Protokoll des vorherigen Stands; Rücknahme nur durch uns per freigegebenem SQL, kein Knopf in der App.** (21.12.2026) |
| T-17 | Saison umbenennen und löschen | **Name bis zum Abschluss änderbar, Mannschaftssaisons übernehmen ihn; Löschen nur, solange die Saison nie benutzt wurde.** (21.12.2026) |
