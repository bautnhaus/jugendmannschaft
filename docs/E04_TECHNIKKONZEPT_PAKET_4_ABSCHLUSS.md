# E04 Technikkonzept Paket 4: Laufende Saison nach Datum und Saisonabschluss im Verein

- **Stand:** 26.12.2026
- **Status:** Konzept, Entscheidungen T-18 bis T-24 am 25.12.2026 getroffen (alle Option A bzw. wie vorgeschlagen). Paket 4a (Datenbank) am 26.12.2026 in DEV ausgeführt (DB-MIG-2026-E04-4A, `docs/e04-paket-4a/`), 4b (App) am 26.12.2026 in DEV, Praxistest bestanden (DB-DATA-2026-E04-4B-DEV, `docs/e04-paket-4b/`); 4a am 26.12.2026 in PROD (DB-MIG-2026-E04-4A-PROD), 4b am 26.12.2026 in PROD (Deploy PROD Lauf 52014406220, `main` = `b8ac9eb`), Sichtprüfung bestanden (`docs/prod-release/E04_PAKET_4_PROD_RELEASE_PLAN_2026-12-26.md`). Offene vorzeitige Sperrausgleiche werden beim Abschluss automatisch storniert (PO, 25.12.2026). Umsetzung je Teilpaket mit eigener Freigabe.
- **Grundlage:** `docs/E04_SAISONVERWALTUNG_SPEZIFIKATION.md` (E-05, E-06, E-09, E-10, E-12 bis E-14, E-16, E-20; R-02, R-07, R-09 bis R-13, R-21, R-23; AK-06 bis AK-11, AK-19, AK-20), `docs/E04_TECHNIKKONZEPT_PAKET_3_UEBERFUEHRUNG.md` (Abschnitt 3.5 „Aktiv bis Paket 4“).
- **Ausgangslage:** Seit 25.12.2026 sind alle Vereine in PROD überführt (Hoberge, TV). Beide Vereinssaisons 2026/2027 enden am 30.06.2027.
- **Abhängigkeiten:** E05 (abgeschlossen) wird nicht geöffnet; die Anpassungen an E05-Funktionen sind Teil von E04. E21 wird nicht geändert. E22: kein neues Ereignis (R7).

## 1. Ziel

1. Welche Saison **läuft**, ergibt sich in überführten Vereinen nur aus dem Datum, in der App und in den Funktionen für Karten und Sperren (E05).
2. Der Vereinsadmin **schließt** eine beendete Saison für den ganzen Verein in einem Vorgang ab, mit Vorschau, Bestätigung und unveränderbarem Protokoll.
3. Nach dem Abschluss sind Karten, Sterne, Sperren, Sperrausnahmen und vorzeitiger Sperrausgleich dieser Saison gesperrt; Anwesenheit, Rückmeldungen und Einsätze bleiben korrigierbar.

**Nicht Teil:** Saisonplanung und Sammelwechsel (Paket 5), Statistik mit Saisonauswahl (Paket 6), Rücknahme eines Abschlusses (E-14, später).

## 2. Befund heute (aus dem Code auf `develop`)

### 2.1 Wo „aktiv“ (`seasons.is_active`) heute zählt

| Stelle | Heutiges Verhalten | Problem ab der Saisongrenze |
|---|---|---|
| `award_training_behavior_event` (E05 Karten/Sterne) | Training muss zu einer **aktiven** Mannschaftssaison gehören; ohne Saison: genau eine aktive Saison nötig | Ein Training im Juli 2027 gehört nach Datum zu 2027/2028. Diese Mannschaftssaison entsteht beim ersten Termin automatisch (Paket 2), aber **nicht aktiv**, solange 2026/2027 aktiv ist. Karten auf Juli-Trainings würden abgelehnt. |
| `schedule_early_suspension_reset` (E05 vorzeitiger Sperrausgleich) | Spieltag muss zu einer aktiven Saison gehören | wie oben |
| `close_team_season` (E05 Paket 7) | Abschluss **je Mannschaft** durch den Mannschaftsadmin, setzt „aktiv“ auf nein, lässt offene Sperren auslaufen, schreibt `team_season_closure_audit` | Widerspricht E-05/E-06 (Abschluss nur vereinsweit durch den Vereinsadmin). |
| `admin_update_team_details`, `admin_create_team` | Saisonfeld im Mannschaftsformular | in überführten Vereinen seit Paket 2 nur Anzeige (R-08) |
| App `index.html` (5 Stellen) | liest „die aktive Saison“ der Mannschaft: Startseite/Trainingsbereich, Mannschaftsübersicht, Mannschaftsformular, Admin-Zusammenfassung, Karten | zeigt nach dem 30.06.2027 weiter 2026/2027 |

Andere E05-Funktionen (`correct_suspension`, `grant_suspension_exception`, `revoke_suspension_exception`, `correct_training_behavior_event`, `cancel_early_suspension_reset`, `serve_matchday_suspensions`) prüfen nur „gleiche Saison“, nicht „aktiv“, und kennen keinen Abschluss.

### 2.2 Was schon da ist

- `club_seasons.closed_at`, `closed_by` (Paket 1); Paket 2 lehnt neue Termine in einer abgeschlossenen Vereinssaison ab; Paket 3 sperrt Ändern und Löschen abgeschlossener Vereinssaisons.
- `e04_club_season_hints` (Paket 3): „endet in … Tagen“, „keine laufende Saison“.
- E05 Paket 7: Ablauf „offene Sperren → abgelaufen“ und `team_season_closure_audit`, unverändert wiederverwendbar.

**Folge:** Paket 4 muss **vor dem 01.07.2027** in PROD sein (Umsetzung ab Januar 2027). Empfohlen: deutlich früher (z. B. bis April 2027), damit Zeit für den Praxistest bleibt.

## 3. Lösung (Vorschlag)

### 3.1 Laufende Saison nach Datum (T-18)

- Neue Hilfsfunktion `e04_team_season_open(season_id)`: in überführten Vereinen „gehört zu einer Vereinssaison, die nicht abgeschlossen ist“; in nicht überführten Vereinen wie heute „aktiv“.
- `award_training_behavior_event` und `schedule_early_suspension_reset` prüfen künftig diese Hilfsfunktion statt „aktiv“. Damit gehen Karten auf Juni-Trainings bis zum Abschluss weiter (E-13 vor dem Abschluss), Karten auf Juli-Trainings sofort (AK-06); das gelbe Konto beginnt in 2027/2028 bei null, weil die Karte die Saison ihres Trainings bekommt (unverändert).
- Die übrigen E05-Funktionen aus 2.1 bekommen dieselbe Prüfung zusätzlich (Sperre nach Abschluss, R-12).
- App: Die 5 Stellen lesen die laufende Saison über die vorhandene Funktion `e04_club_season_calendar` (laufende Vereinssaison) und die zugehörige Mannschaftssaison; in nicht überführten Vereinen wie heute.
- `is_active` bleibt als Altfeld bestehen (nicht überführte Vereine, Wiederherstellung, E21). In überführten Vereinen setzt der Abschluss es auf nein; neue Mannschaftssaisons entstehen wie heute.

### 3.2 Abschluss je Mannschaft in überführten Vereinen (T-19)

`close_team_season` lehnt in überführten Vereinen mit neuem Fehlercode (EA415, „Saisons schließt der Vereinsadmin im Vereinsbereich ab“) ab. In nicht überführten Vereinen unverändert.

### 3.3 Vereinsweiter Abschluss

- `e04_close_preview(p_club_season_id)`: nur Vereinsadmin des Vereins oder Superadmin im Vereinskontext. Liefert je Mannschaft: verfallende offene Sperren, noch „geplante“ Spieltage, ob ein Trainer fehlt; dazu „frühestens am …“ und einen Fingerabdruck (wie Paket 3). Ausstehende geplante Wechsel kommen mit Paket 5 dazu.
- `e04_close_club_season(p_club_season_id, p_fingerprint)`: ganz oder gar nicht (R-09, AK-09):
  1. frühestens am Tag nach Saisonende (Datum in Europe/Berlin), sonst Ablehnung (AK-07);
  2. Fingerabdruck gleich der Vorschau, sonst Ablehnung (wie EA412);
  3. je Mannschaftssaison: offene Sperren auf „abgelaufen“ und Eintrag in `team_season_closure_audit` wie E05 Paket 7 (Historie bleibt), „aktiv“ auf nein;
  4. Name und Jahrgänge jeder Mannschaft für diese Saison festhalten (T-20);
  5. `club_seasons.closed_at/closed_by` setzen;
  6. Protokolleintrag (T-21).
- Keine Rücknahme (R-13). Kein E22-Ereignis (AK-19).

### 3.4 Hinweise im Vereinsbereich

`e04_club_season_hints` ergänzt um „Saison beendet, Abschluss offen“ (ab dem Tag nach Saisonende, AK-07) und „Folgesaison fehlt“ (ab 30 Tage vor Ende, wenn keine Folgesaison angelegt ist; heute schon als „endet in … Tagen“ vorhanden, wird präzisiert).

### 3.5 App (Bereich „Saisons“)

- Bei einer beendeten, offenen Saison: Knopf „Saison abschließen“ → Vorschau je Mannschaft → Bestätigung (Häkchen wie bei der Überführung) → Ergebnis.
- Abgeschlossene Saison: Badge „abgeschlossen“ (gibt es schon), Start und Ende fest.
- Fehlertexte für die neuen Codes; Design-System, Hell/Dunkel, iPhone (AK-20).

## 4. Entscheidungen

| Nr. | Frage | Optionen | Empfehlung | Entscheidung (25.12.2026) |
|---|---|---|---|---|
| T-18 | Wie wird „laufend nach Datum“ umgesetzt? | **A** Prüfungen auf „Saison offen“ umstellen, App liest nach Datum (3.1). **B** „aktiv“ täglich per Zeitplan (pg_cron) nachziehen. | **A**: B bräuchte einen neuen Zeitplan in PROD und könnte nur eine Saison „aktiv“ führen; Karten auf Juni-Trainings nach dem 01.07. gingen dann nicht mehr, obwohl die Saison noch nicht abgeschlossen ist. | **A** |
| T-19 | Abschluss je Mannschaft in überführten Vereinen? | **A** sperren (EA415). **B** weiter erlauben. | **A**: Spezifikation E-05/E-06; sonst wären Mannschaften einer Vereinssaison teils abgeschlossen. | **A** |
| T-20 | Wo werden Name und Jahrgänge je Saison festgehalten? | **A** zwei neue Spalten an der Mannschaftssaison (`team_name_snapshot`, `birth_cohorts_snapshot`). **B** nur im Protokolleintrag. | **A**: Die Historie (Paket 6) liest es direkt an der Saison; das Protokoll enthält es zusätzlich. | **A** |
| T-21 | Protokoll | **A** eigene Tabelle `e04_club_season_closure_log` (ohne Änderungs- und Löschrecht, mit Schutz-Trigger). **B** Erweiterung von `e04_club_migration_log`. | **A**: anderer Zweck, klarer für E21-Fristen (Saisonende als Fristbeginn, R-24). | **A** |
| T-22 | Was blockiert den Abschluss? | **A** nur Zeitpunkt und Fingerabdruck; geplante Spieltage, Sperren und fehlende Trainer nur als Hinweis (E-12). **B** geplante Spieltage blockieren. | **A**: so in der Spezifikation (E-12); die App empfiehlt, Spieltage vorher zu erledigen. | **A** |
| T-23 | Paketschnitt | **4a** Datenbank (3.1–3.4), **4b** App (3.1 App-Teil, 3.5); je DEV-Test, dann PROD mit eigenem Plan. 4a und 4b gehen zusammen nach PROD. | wie vorgeschlagen; 4a allein ändert für Nutzer nichts Sichtbares: Die App ruft `close_team_season` heute nirgends auf (geprüft in `index.html`), die Sperre trifft nur direkte Serveraufrufe. | wie vorgeschlagen (4a/4b) |
| T-24 | Neue Vereine, die nach dem 25.12.2026 entstehen | **A** beim Anlegen sofort als überführt kennzeichnen (leerer Verein, nichts zu überführen). **B** wie heute über den Assistenten. | **A**: sonst gelten für neue Vereine dauerhaft die alten Regeln. Klein, kann in 4a mit. | **A** |

## 5. Tests (lokal, wie Paket 3)

- Datumsgrenze: Karte auf Training 30.06. und 01.07. vor dem Abschluss möglich; nach dem Abschluss nur noch 01.07. (AK-06, AK-10).
- Abschluss vor dem Tag nach Saisonende abgelehnt (AK-07); Vorschau ändert nichts (AK-08); Fehler in einer Mannschaft → keine abgeschlossen (AK-09).
- Nach dem Abschluss: Anwesenheit nachtragbar; Karte, Sperrausnahme, vorzeitiger Ausgleich der alten Saison abgelehnt; neues Training im Mai abgelehnt (AK-10); Start/Ende fest (AK-11).
- Rechte: Trainer, Mannschaftsadmin, fremder Vereinsadmin abgelehnt (AK-02).
- Nicht überführter Verein: alles wie heute (Altverhalten).
- E05-Bestandstests laufen unverändert grün.

## 6. Risiken

| Risiko | Umgang |
|---|---|
| Änderung abgeschlossener E05-Funktionen | nur die Prüfung „aktiv“ wird ersetzt bzw. „offen“ ergänzt; Körper sonst wörtlich übernommen; E05-Bestandstests |
| Frist 01.07.2027 | Umsetzung ab Januar 2027, PROD deutlich vorher |
| Abschluss ist endgültig | Vorschau, Häkchen, frühester Zeitpunkt; Sicherung von PROD vor dem ersten echten Abschluss |
| E21 L5 zählt Fristen ab Saisonende | E04 ändert keine Frist (R-24); das Protokoll liefert den Zeitpunkt des Abschlusses |
