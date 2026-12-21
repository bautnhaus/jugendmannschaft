# E04 – Technikkonzept Paket 2: Termine nach Datum einer Saison zuordnen

- **Epic:** E04 – Saisonverwaltung und Saisonübergänge
- **Fachliche Grundlage:** `docs/E04_SAISONVERWALTUNG_SPEZIFIKATION.md` (E-02, E-03, E-05, E-07, E-16, E-17, E-18, R-03 bis R-05, R-08, R-20; AK-03 bis AK-05, AK-16, AK-17)
- **Baut auf:** `docs/E04_TECHNIKKONZEPT_PAKET_1_VEREINSSAISON.md` (Paket 1 in DEV und PROD seit 20.12.2026)
- **Stand:** 20.12.2026
- **Status:** **Paket 2 abgeschlossen: 2a und 2b in DEV und PROD (21.12.2026)**, Release-Plan `docs/prod-release/E04_PAKET_2_PROD_RELEASE_PLAN_2026-12-21.md`. Verlauf: Entscheidungen T-06 bis T-10 am 20.12.2026 getroffen. Lesende Vorabprüfung V7–V10 in DEV erledigt (Abschnitt 8.1). SQL-Entwurf 2a in `docs/e04-paket-2a/` (21.12.2026), lokal und in der CI grün, in DEV ausgeführt am 21.12.2026 (Ledger `20261221045658`, DB-MIG-2026-E04-2A), in PROD ausgeführt am 21.12.2026 (Ledger `20261221210045`, DB-MIG-2026-E04-2A-PROD). Entwurf 2b mit Vorschau am 21.12.2026 freigegeben (T-11, T-12, Abschnitt 6.1) und in `index.html` umgesetzt (DEV, ohne Wirkung bis zur Überführung). DEV-Praxistest mit Testverein IR bestanden am 21.12.2026 (DB-DATA-2026-E04-2B-DEV). PROD-Release-Plan: `docs/prod-release/E04_PAKET_2_PROD_RELEASE_PLAN_2026-12-21.md` (R0 erledigt). Jeder weitere Schritt braucht eine eigene Freigabe.
- **Zielumgebung später:** zuerst ausschließlich Supabase DEV; PROD nur nach gesonderter Freigabe.

## 1. Ziel und Abgrenzung

**Ziel:** In einem **überführten** Verein gehört jedes Training und jeder Spieltag zu genau der Saison, in deren Zeitraum sein Datum liegt. Die Datenbank bestimmt die Saison selbst und lehnt ab, was nicht passt: Termin ohne Saison, Termin in einer abgeschlossenen Saison, Verschieben über die Saisongrenze (R-03 bis R-05). Serien legen nur Termine in offenen Saisons an und melden den Rest (R-05). Das Feld „Saison“ in den Mannschaftsformularen zeigt die laufende Vereinssaison nur an (R-08).

**Nicht Teil von Paket 2:**
- Saisons anlegen und ändern, Hinweise, Überführung des Altbestands (Paket 3). Paket 2 legt nur das Kennzeichen „überführt“ an; gesetzt wird es erst in Paket 3.
- Laufende Saison nach Datum in den E05-Funktionen, Abschluss (Paket 4).
- Saisonplanung (Paket 5), Statistik (Paket 6), Wiederherstellung (Paket 7).

**Wirkung für Nutzer:** keine, solange kein Verein überführt ist (T-06). In PROD ist das bis Paket 3 der Fall.

## 2. Technische Ausgangslage (Repo `develop`, Code gelesen 20.12.2026)

- **Anlegen:** Die App schreibt Trainings (`saveTraining`), Serien (`saveTraining` mit Serie, `saveTrainingSeriesRange`) und Spieltage (`saveMatchday`) direkt in die Tabellen. Sie gibt `season_id: season?.id||null` mit, also die beim Laden gefundene aktive Saison (`is_active`) oder nichts. Das Datum spielt keine Rolle.
- **Serien:** Jeder Termin wird einzeln angelegt (Schleife). Bricht ein Termin ab, bleiben die vorherigen bestehen.
- **Verschieben:** `saveTrainingEdit` und `saveMatchdayEdit` ändern nur das Datum, die Saison bleibt.
- **Mannschaftsformulare:** Feld „Aktive Saison (optional)“ beim Anlegen (`newTeamSeason` → `admin_create_team`) und Bearbeiten (`editTeamSeason` → `admin_update_team_details`). Bearbeiten benennt die aktive Saison um; ein leeres Feld setzt sie auf inaktiv (DB-READ-2026-12-20-E04-01).
- **Weitere Schreibwege:** Die Wiederherstellung (`ap_br02_private.apply_restore_preview_receipt_v1`) schreibt Trainings und Spieltage mit der Saison aus der Sicherung. Mannschaftsadmins dürfen `seasons` direkt schreiben, Mannschaftsmitglieder Trainings und Spieltage (V1).
- **Vorhandene Trigger:** auf `trainings` und `matchdays` unter anderem E22-Benachrichtigungen (`e22_trainings_notify`, `e22_matchdays_notify`), E05-Ausgleich (`matchdays_reconcile_early_resets`) und E21 L3 (`e21_guard_not_deleted`). Vollständige Liste: Vorabprüfung V7.

## 3. Kennzeichen „Verein überführt“ (T-06)

**Neue Tabelle**, Arbeitsname `club_season_migration`, eine Zeile je überführtem Verein:

| Feld | Bedeutung |
|---|---|
| `club_id` | Verein (Primärschlüssel) |
| `migrated_at`, `migrated_by` | wann und von wem überführt |

- Leer nach Paket 2. Eine Zeile entsteht nur über den Überführungsweg in Paket 3 (Systemweg wie in Paket 1). Kein Nutzer darf sie direkt schreiben.
- Eine eigene Tabelle statt einer Spalte an `clubs`, damit das Kennzeichen nicht über bestehende Schreibrechte am Verein geändert werden kann.
- Lesefunktion `e04_club_is_migrated(club_id)` für Regeln und App. Lesen dürfen alle, die die Vereinssaisons lesen dürfen.

## 4. Feste Regel auf Trainings und Spieltagen (T-07, T-08)

Je ein Trigger auf `trainings` und `matchdays`, vor dem Schreiben (`BEFORE INSERT OR UPDATE OF` Datum und Saison):

1. **Verein nicht überführt** oder Mannschaft ohne Verein: nichts tun, heutiges Verhalten.
2. **Anlegen:** Die Regel sucht die Vereinssaison zum Datum.
   - Keine Saison: Ablehnung mit „Für dieses Datum gibt es keine Saison. Bitte wende dich an deinen Vereinsadmin.“
   - Saison abgeschlossen: Ablehnung mit „Diese Saison ist abgeschlossen. Hier können keine Termine mehr angelegt werden.“
   - Sonst: Die Regel setzt `season_id` auf die Mannschaftssaison dieser Vereinssaison. Was die App mitschickt, zählt nicht.
3. **Fehlt die Mannschaftssaison** (neue Mannschaft, neue Saison): Die Regel legt sie über den Systemweg an, mit Name, Start und Ende der Vereinssaison (T-08). Aktiv wird sie nur, wenn sie heute läuft und die Mannschaft keine andere aktive Saison hat; die Pflege von „aktiv“ nach Datum folgt in Paket 4.
4. **Verschieben:** Das neue Datum muss in derselben Saison liegen, sonst Ablehnung mit „Ein Termin kann nur innerhalb seiner Saison verschoben werden. Sage ihn ab und lege ihn in der neuen Saison neu an.“ (R-05, AK-05).
5. **Saison direkt ändern** (`season_id` ohne Datumsänderung): nur über den Systemweg.

Die Ablehnungen haben eigene Fehlercodes, damit die App sie erkennt und den Text verständlich zeigt.

**Schutz der Mannschaftssaisons in überführten Vereinen:** Direktes Anlegen, Umbenennen und Löschen von Mannschaftssaisons ist nur über den Systemweg möglich. Sonst könnte eine Löschung die Saison vorhandener Termine leeren (`on delete set null`) oder eine Saison ohne Vereinssaison entstehen. „Aktiv“ bleibt änderbar, weil der heutige E05-Abschluss es nutzt.

## 5. Lesefunktion für die App

`e04_team_season_calendar(team_id)`, nur lesend, mit derselben Rechteprüfung wie in Paket 1. Sie liefert:
- ob der Verein überführt ist,
- alle Vereinssaisons des Vereins mit Name, Start, Ende und „abgeschlossen“,
- die laufende Vereinssaison.

Die App lädt das einmal mit der Mannschaft und prüft damit **vorher**, ohne einzelne Abfragen je Datum.

## 6. App (Paket 2b)

Nur für überführte Vereine; sonst bleibt alles wie heute.

| Stelle | Änderung |
|---|---|
| Training anlegen, Spieltag anlegen | Vorabprüfung des Datums; bei Ablehnung der Hinweis aus Abschnitt 4, Formular bleibt offen. `season_id` wird nicht mehr mitgeschickt. |
| Serie anlegen, Serienzeitraum ändern (T-09) | Die App legt nur Tage in offenen Saisons an und meldet danach z. B. „12 Termine angelegt. 4 Termine nicht angelegt, weil für diese Tage keine Saison angelegt ist.“ Liegt kein Tag in einer Saison, wird die Serie nicht angelegt. |
| Training und Spieltag bearbeiten | Vorabprüfung „gleiche Saison“; Hinweis aus Abschnitt 4. |
| Mannschaft anlegen und bearbeiten (T-10) | Feld „Saison“ zeigt die laufende Vereinssaison oder „Keine laufende Saison“, nur zur Ansicht. Beim Speichern wird keine Saison mitgeschickt. |
| Fehlertexte | Die Fehlercodes aus Abschnitt 4 werden in verständliche Hinweise übersetzt (Design-System §9, Du-Form). |

Darstellung nach `docs/design-system/DESIGN_SYSTEM.md`: vorhandene Hinweis- und Formularkomponenten, für das Ansichtsfeld eine vorhandene Darstellung für nicht änderbare Werte. Fehlt eine, folgt erst ein Vorschlag mit Vorher/Nachher-Bildern.

### 6.1 Freigegebener Entwurf (21.12.2026)

Vorschau: `docs/e04-paket-2b/` (Vorher/Nachher bei 390px, Hell und Dunkel). Nur vorhandene Bausteine: Hinweis `warning` (E-12), Schlüssel/Wert (E-22), Hilfetext unter gesperrtem Knopf (E-23). Keine neue Farbe, kein neues Symbol, keine neue Entscheidung `E-xx`; ergänzt wird nur ein Abstand mit vorhandenen Tokens.

| Fall | Titel | Text | Unter dem Knopf |
|---|---|---|---|
| Keine Saison | Keine Saison für dieses Datum | Für dieses Datum gibt es noch keine Saison. Wende Dich an Deinen Vereinsadmin. | Wähle ein Datum, das in einer Saison liegt. |
| Saison abgeschlossen | Saison abgeschlossen | Diese Saison ist abgeschlossen. Hier kannst Du keine Termine mehr anlegen. | Wähle ein Datum in einer offenen Saison. |
| Verschieben in andere Saison | Anderes Datum, andere Saison | Ein Termin kann nur innerhalb seiner Saison verschoben werden. Sage ihn ab und lege ihn in der neuen Saison neu an. | Wähle ein Datum zwischen [Start] und [Ende]. |
| Serie teilweise außerhalb | [n] Tage werden nicht angelegt | Ab [Datum] gibt es noch keine Saison. Diese Tage kannst Du später ergänzen, wenn Dein Vereinsadmin die Saison angelegt hat. | (Knopf bleibt aktiv) |
| Serie ganz außerhalb | wie „Keine Saison“ | | gesperrt |
| Mannschaftsformular | Saison · [Name] bzw. „Keine laufende Saison“ | Die Saison ergibt sich aus der Vereinssaison. | |

**Technik:** Die App liest beim Öffnen der Mannschaft einmal `e04_team_season_calendar`, in den Vereinsformularen `e04_club_season_calendar`. Nicht überführt: alles wie heute. EA401–EA406 werden in diese Texte übersetzt; unbekannte Fehler wie heute.

**Zusatztexte bei der Umsetzung (21.12.2026):** Serienlücken mitten im Zeitraum „Für diese Tage gibt es noch keine Saison. Du kannst sie später ergänzen, wenn Dein Vereinsadmin die Saison angelegt hat.“ bzw. „Für diese Tage gibt es keine offene Saison.“; nach dem Speichern einer Serie „[n] Trainingstermine erstellt. [m] Termine nicht angelegt, weil es für diese Tage keine offene Saison gibt.“

**DEV-Praxistest:** mit einem **neuen** Testverein. Ein bestehender Verein mit Terminen aus der Zeit vor der Überführung würde beim Verschieben fälschlich abgelehnt (EA403), weil seine Mannschaftssaisons erst in Paket 3 mit Vereinssaisons verknüpft werden.

**Serverfunktionen der Mannschaftsformulare:** `admin_create_team` und `admin_update_team_details` lassen in überführten Vereinen den Saisonteil aus. Sie legen dort keine Saison an, benennen keine um und setzen keine auf inaktiv, auch bei direktem Aufruf (R-08). In anderen Vereinen bleibt ihr Verhalten unverändert.

## 7. Was unverändert bleibt

- Alle Vereine ohne Überführung, also bis Paket 3 alle: keine Änderung.
- E05-Funktionen, Karten, Sperren und Abschluss arbeiten weiter mit `is_active` (Paket 4).
- Statistik, Kaderempfehlung, Benachrichtigungen (E22), Wechsel (E24).
- Sicherung und Wiederherstellung (Paket 7; Abhängigkeit siehe Abschnitt 11).

## 8. Nötige lesende Vorabprüfungen in DEV

Mit vollständigem SQL und eigener Freigabe vor dem SQL-Entwurf:

| ID | Frage |
|---|---|
| V7 | Welche Trigger gibt es auf `trainings`, `matchdays` und `seasons`, mit welchem Zeitpunkt und welcher Reihenfolge? |
| V8 | Welche Schreib- und Löschregeln (Policies, Tabellenrechte) gelten heute auf `seasons`, `trainings` und `matchdays`? |
| V9 | Welche Serverfunktionen schreiben `training_date`, `match_date` oder `season_id`, und welche gehören dem Wiederherstellungsweg? |
| V10 | Gibt es Termine mit `season_id` einer anderen Mannschaft (Datenfehler, die der Trigger nicht kennt)? Nur Anzahl. |

### 8.1 Ergebnisse der Vorabprüfung (20.12.2026, Supabase DEV `pzazqvvoruqnqhcorbwx`, nur lesend, DB-READ-2026-12-20-E04-06)

| ID | Ergebnis | Folge für Paket 2 |
|---|---|---|
| V7 | `trainings`: `e21_guard_not_deleted` (BEFORE INSERT), `e22_trainings_notify` (AFTER UPDATE von Status, Datum, Beginn), `trainings_updated_at` (BEFORE UPDATE). `matchdays`: `e21_guard_not_deleted` (BEFORE INSERT), `e22_matchdays_notify` (AFTER INSERT/UPDATE von Status, Datum, Anstoß), `matchdays_reconcile_early_resets` (AFTER UPDATE von Status), `matchdays_updated_at` (BEFORE UPDATE). `seasons`: `e04_seasons_guard`, `e21_guard_not_deleted`, `seasons_updated_at`. Alle aktiv. | Die neuen Trigger laufen vor dem Schreiben; bei Ablehnung entsteht keine E22-Meldung. Namen mit `e04_` laufen vor `e21_`. |
| V8 | `trainings`/`matchdays`: Anlegen, Ändern, Löschen für Mannschaftsmitglieder (`is_team_member`) und Superadmin mit ausgewählter Mannschaft; Vereinsadmins lesen Trainings nur. `seasons`: Anlegen, Ändern, Löschen für Mannschaftsadmins (`is_team_admin`) und Superadmin mit ausgewählter Mannschaft. `authenticated` hat auf allen drei Tabellen Schreibrechte, `anon` keine. | Schutz der Mannschaftssaisons in überführten Vereinen (Abschnitt 4) ist nötig; die Regel muss unabhängig von der Rolle greifen. |
| V9 | Keine Serverfunktion schreibt `trainings` oder `matchdays` mit festem SQL. Termine schreiben nur die App (direkt) und die Wiederherstellung (`ap_br02_private.apply_restore_preview_receipt_v1`, `apply_restore_discipline_rows_v1`, dynamisches SQL). `seasons` schreiben `admin_create_team`, `admin_update_team_details`, `close_team_season` (aktiv/inaktiv) und `e04_club_seasons_propagate_dates` (Paket 1). Erster Lauf mit falschem Wortgrenzen-Zeichen (`\b` statt `\y`), daher wiederholt. | Abschnitt 6 deckt alle App-Wege ab; Anpassung der beiden Mannschaftsformular-Funktionen bestätigt; `close_team_season` darf „aktiv“ weiter ändern; Abhängigkeit Wiederherstellung (Abschnitt 11) bestätigt. |
| V10 | `trainings`: 39, alle mit Saison, keine mit Saison einer anderen Mannschaft. `matchdays`: 27, davon 4 ohne Saison, keiner mit Saison einer anderen Mannschaft. | Keine Datenfehler; Termine ohne Saison betreffen die Überführung (Paket 3). |

## 9. Tests

- Isolierte Tests wie in Paket 1 (lokal und CI auf PostgreSQL 17.6), mit der Fixture aus Paket 1 plus der PROD-Fassung von `is_team_member(uuid)` als zweitem Lauf.
- Fälle: nicht überführter Verein unverändert; Anlegen in laufender, kommender, abgeschlossener Saison und in einer Lücke; automatische Mannschaftssaison; Verschieben innerhalb und über die Grenze; direkter Saisonwechsel abgelehnt; Löschen und Umbenennen von Mannschaftssaisons im überführten Verein abgelehnt, „aktiv“ erlaubt; Mannschaftsformular-Funktionen im überführten und nicht überführten Verein; Rechte je Rolle; gleichzeitiges Anlegen zweier Termine, wenn die Mannschaftssaison noch fehlt.
- DEV-Praxistest mit einem Testverein, der nur in DEV per Systemweg als überführt markiert wird (eigene Freigabe, mit Rückweg).

## 10. Rückweg

- 2a: Trigger, Funktionen und Tabelle entfernen, solange kein Verein überführt ist; danach verweigert der Rückweg.
- 2b: App über „Rollback PROD“ auf den vorherigen Stand.

## 11. Risiken und Abhängigkeiten

| Risiko | Umgang |
|---|---|
| **Wiederherstellung in überführten Vereinen:** Sie schreibt Termine mit der Saison aus der Sicherung. Die neue Regel würde Termine ohne passende Saison ablehnen und damit die ganze Wiederherstellung (alles oder nichts) scheitern lassen. | Paket 7 (R-22: solche Termine überspringen und melden) muss **vor der ersten Überführung in PROD** umgesetzt sein, oder beide gehen gemeinsam in PROD. Wird im Paketschnitt für Paket 3 festgehalten. |
| Serien mit vielen Terminen: viele einzelne Schreibvorgänge | unverändert wie heute; die Vorabprüfung verhindert halb angelegte Serien. |
| Zwei Termine gleichzeitig, Mannschaftssaison fehlt | Sperre je Mannschaft beim automatischen Anlegen; Test. |
| E05 nutzt bis Paket 4 weiter `is_active` | Paket 3 setzt bei der Überführung „aktiv“ passend zur laufenden Saison; Paket 4 stellt um. |

## 12. Paketschnitt und Freigaben

| Schritt | Inhalt | Freigabe |
|---|---|---|
| 0 | Vorabprüfung V7–V10 in DEV (nur lesen) | erledigt 20.12.2026 (Abschnitt 8.1) |
| 2a | SQL: Kennzeichen-Tabelle, Trigger, Schutz der Mannschaftssaisons, Lesefunktion, Anpassung der Mannschaftsformular-Funktionen; Rückweg; isolierte Tests | Entwurf 21.12.2026 (`docs/e04-paket-2a/`), lokal grün in beiden Varianten (60 Prüfungen); CI grün (PostgreSQL 17.6, beide Varianten, Lauf 50727256686); DEV ausgeführt 21.12.2026 (Ledger `20261221045658`); PROD ausgeführt 21.12.2026 (Ledger `20261221210045`) |
| 2b | App: Vorabprüfungen, Serienmeldung, Ansichtsfeld, Fehlertexte | Entwurf mit Vorschau freigegeben 21.12.2026 (`docs/e04-paket-2b/`); in DEV umgesetzt 21.12.2026 (19 Prüfungen); PROD 21.12.2026 (Deploy PROD Lauf 50898656463) |
| DEV-Praxistest | Testverein in DEV als überführt markieren und alle Wege durchspielen | bestanden 21.12.2026 (Testverein IR, DB-DATA-2026-E04-2B-DEV) |

Reihenfolge in PROD: erst 2a, dann 2b. Beides ohne Wirkung, bis Paket 3 den ersten Verein überführt.

## 13. Entscheidungen

| ID | Frage | Entscheidung (20.12.2026) |
|---|---|---|
| T-06 | Ab wann gelten die neuen Regeln für einen Verein? | **Ab der Überführung** (Paket 3), über ein Kennzeichen je Verein; bis dahin wie heute. |
| T-07 | Wo wird „Termin nur in einer Saison“ geprüft? | **Feste Regel in der Datenbank** (bestimmt die Saison selbst, lehnt ab), die App prüft zusätzlich vorher. |
| T-08 | Mannschaftssaison fehlt für eine Vereinssaison | **Die Datenbank legt sie beim ersten Termin automatisch an** (Name und Daten der Vereinssaison). |
| T-09 | Serien über Saisongrenze oder Lücke | **Nur Termine in offenen Saisons anlegen, Rest mit Anzahl melden**; die Datenbank-Regel ist Sicherheitsnetz. |
| T-10 | Saisonfeld nur zur Ansicht (R-08) für wen? | **Nur in überführten Vereinen**, auch serverseitig; andere Vereine wie heute. |
| T-11 | Datum ohne passende Saison (anlegen oder verschieben) | **Hinweis sofort unter dem Datum, Speichern-Knopf gesperrt mit Grund darunter**, bis das Datum passt. Die Datenbank-Regel bleibt Sicherheitsnetz; ihre Meldung zeigt die App mit demselben Text. (21.12.2026) |
| T-12 | Wann wird die Saison unter dem Datum angezeigt? | **Immer** (nur in überführten Vereinen), als Schlüssel/Wert „Saison · 2026/2027“. (21.12.2026) |
