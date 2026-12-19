# E22 – Benachrichtigungen: Spezifikation

- **Themenbereich:** Benachrichtigungen
- **Epic:** E22
- **Stand:** 12.12.2026
- **Status:** Anforderungen fachlich abgeschlossen; Userflow/Wireframe und High-Fidelity-UI abgestimmt. Design-System-Eintrag und technisches Konzept stehen aus.
- **Grenzen:** Dieses Dokument genehmigt keine SQL-Ausführung, Migration, Supabase-Änderung, Codeänderung und keine Änderung an PROD oder `main`.

## 1. Ziel

Benutzer werden in der App über relevante Ereignisse und Änderungen in ihrer Mannschaft informiert, ohne dass sie selbst danach suchen müssen. Die App informiert, der Trainer entscheidet.

## 2. Umfang v1

- In-App-Übersicht, chronologisch sortiert (neueste zuerst).
- Jede Benachrichtigung zeigt Datum/Uhrzeit, Auslöser (Actor) und einen Link zum passenden Bereich der App.
- Anzahl ungelesener Benachrichtigungen als Badge.
- Einzelne oder alle Benachrichtigungen als gelesen markieren.
- Sichtbar ist nur, was zur eigenen Mannschaft, zum Verein, zur Rolle und zu den Berechtigungen passt.

**Nicht Teil von v1:** Push, E-Mail, Eltern-/Spieleraccounts (E12), Chat/Kommentare, Aufgabenverwaltung, komplexe Filter, individuelle Benachrichtigungseinstellungen.

## 3. Empfängergruppen

- **Team-Verantwortliche:** alle Personen mit Rolle Trainer oder Mannschaftsadmin in der betroffenen Mannschaft. Ein Mannschaftsadmin ohne Trainerrolle erhält dieselben Benachrichtigungen wie ein Trainer.
- **Vereinsadmin:** erhält in v1 nur Ereignis 9 (eigene Rolle). Keine Trainings-, Spieltags- oder Spielerereignisse aller Mannschaften. Lädt er selbst ein, ist er Auslöser von Ereignis 8 und erhält nach R1 keine Meldung.
- **Superadmin:** bleibt neutral; erhält in v1 nur Ereignis 9, wenn er persönlich betroffen ist.
- **Mannschaftsbezug:** Jede Benachrichtigung speichert die Mannschaft zum Zeitpunkt des Ereignisses. Ein späterer Spielerwechsel zwischen Mannschaften (E24, `docs/IDEE_MANNSCHAFTSWECHSEL_SPEZIFIKATION.md`) verändert bestehende Benachrichtigungen nicht (AK-10; in E24 als R-04 übernommen).

## 4. Ereignistypen

Die Nummern sind feste Kennungen und werden nicht neu vergeben.

| # | Ereignis | Auslöser | Empfänger | Text-Beispiel | Ziel-Link | Prio |
|---|---|---|---|---|---|---|
| 1 | Training abgesagt | Trainer / Mannschaftsadmin | Team-Verantwortliche | „Anna K. hat das Training am Di, 15.12., 18:00 abgesagt.“ | Training (Detail) | v1 |
| 2 | Training verschoben (Datum/Uhrzeit) | Trainer / Mannschaftsadmin | Team-Verantwortliche | „Anna K. hat das Training vom 15.12. auf Mi, 16.12., 17:30 verschoben.“ | Training (Detail) | v1 |
| 3 | Spieltag angelegt | Trainer / Mannschaftsadmin | Team-Verantwortliche | „Anna K. hat einen Spieltag am Sa, 19.12., 10:00 angelegt.“ | Spieltag (Detail) | v1 |
| 4 | Spieltag abgesagt oder verschoben | Trainer / Mannschaftsadmin | Team-Verantwortliche | „Anna K. hat den Spieltag am 19.12. abgesagt.“ | Spieltag (Detail) | v1 |
| 5 | Kader nominiert oder geändert | Trainer / Mannschaftsadmin | Team-Verantwortliche | „Anna K. hat den Kader für den Spieltag am 19.12. festgelegt (11 Spieler).“ | Spieltag → Kader | v1 |
| 6 | Spieler gesperrt (automatisch oder manuell) | Trainer, der Karte bzw. Sperre gesetzt hat | Team-Verantwortliche | „Max M. ist für den Spieltag am 19.12. gesperrt (5. gelbe Karte, vergeben von Anna K.).“ | Spielercard → Ereignisse | v1 |
| 7 | Spieler aufgenommen oder ausgeschieden/deaktiviert | Trainer / Mannschaftsadmin / Vereinsadmin | Team-Verantwortliche | „Anna K. hat Max M. in die Mannschaft aufgenommen.“ | Spieler | v1 |
| 8 | Neues Mitglied (beim Einladen/Hinzufügen) | einladende Person (Mannschafts-/Vereinsadmin) | Team-Verantwortliche | „Tom B. wurde der Mannschaft als Trainer hinzugefügt.“ | Einstellungen → Mitglieder | v1 |
| 9 | Eigene Rolle geändert | Mannschafts- oder Vereinsadmin | nur betroffene Person | „Anna K. hat dir die Rolle Mannschaftsadmin gegeben.“ | Einstellungen / Profil | v1 |
| 10 | Nominierung vorgemerkt / Vormerkung zurückgenommen (E23) | Trainer | Team-Verantwortliche | „Anna K. hat Max M. für den Spieltag am 26.12. vorgemerkt.“ | Spieltag → Kader | v1 |
| 11 | Hinweis: Spieltag naht, Kader noch nicht nominiert | System (zeitgesteuert) | Team-Verantwortliche | „Für den Spieltag am 19.12. ist noch kein Kader nominiert.“ | Spieltag → Kaderempfehlung | später |
| 12 | Training als durchgeführt abgeschlossen | Trainer / Mannschaftsadmin | Team-Verantwortliche | „Anna K. hat das Training am 15.12. als durchgeführt abgeschlossen (14 von 16 Spielern anwesend).“ | Training (Detail) | v1 |
| 13 | Vereinsereignisse (neue Mannschaft, neuer Vereinsadmin) | Vereinsadmin / Superadmin | Vereinsadmins | „Lisa S. hat die Mannschaft D2-Junioren angelegt.“ | Vereinsverwaltung | später |
| 14 | Spieltag als durchgeführt abgeschlossen | Trainer / Mannschaftsadmin | Team-Verantwortliche | „Anna K. hat den Spieltag am 19.12. als durchgeführt abgeschlossen.“ | Spieltag (Detail) | v1 |
| 15 | Ereignis erfasst (Karten und Sterne), auch nachträglich | Trainer / Mannschaftsadmin | Team-Verantwortliche | „Anna K. hat beim Training am 15.12. 3 Ereignisse erfasst (2 Sterne, 1 gelbe Karte).“ | Training bzw. Spielercard → Ereignisse | v1 |
| 16 | Spieler zu anderer Mannschaft gewechselt (E24) | Vereinsadmin / Superadmin | Team-Verantwortliche der abgebenden **und** der aufnehmenden Mannschaft | abgebend: „Lena S. ist zu U11 B gewechselt.“ · aufnehmend: „Lena S. ist neu in eurer Mannschaft (vorher U11 A).“ · Sammelwechsel: „12 Spieler sind gewechselt (8 zu U13 I, 4 zu U13 II).“ | abgebend: Spieler unter „Inaktive Spieler“ mit Vermerk; aufnehmend: Spieler im aktiven Kader | mit E24 |

**Hinweise:**
- Die reine Anwesenheitserfassung ohne Abschluss des Trainings wird nicht gemeldet (später).
- Führt ein Ereignis (15) zu einer Sperre, wird zusätzlich Ereignis 6 erzeugt.
- Ob jedes Ereignis technisch sauber erkannt werden kann, wird im technischen Konzept geprüft (Ergebnis der DEV-Prüfung: `docs/E22_TECHNISCHES_KONZEPT.md`, Abschnitt 1a).

## 5. Regeln gegen zu viele Benachrichtigungen

- **R1 – Eigene Aktionen:** Der Auslöser erhält keine Benachrichtigung über seine eigene Aktion.
- **R2 – Eine Aktion, eine Meldung:** Eine Aktion erzeugt pro Empfänger höchstens eine Benachrichtigung, nicht eine pro Spieler. Beispiel Sammelwechsel (E24): Die abgebende Mannschaft erhält eine Meldung, auch wenn Spieler in mehrere Mannschaften gehen; jede aufnehmende Mannschaft erhält ihre eigene Sammelmeldung.
- **R3 – Aktualisieren statt verdoppeln:** Besteht für denselben Gegenstand (Training, Spieltag, Kader) bereits eine ungelesene Benachrichtigung derselben Art, wird diese aktualisiert und rückt wieder nach oben. Angezeigt wird der letzte Auslöser („zuletzt von …“).
- **R4 – Serien:** Betrifft eine Aktion mehrere Trainings einer Serie, entsteht eine Sammelmeldung („… hat 6 Trainings der Serie ‚Dienstagstraining‘ abgesagt.“).
- **R5 – Terminkorrekturen in der Vergangenheit:** Nachträgliche Korrekturen von Datum, Uhrzeit oder Absage an bereits vergangenen Trainings oder Spieltagen erzeugen keine Benachrichtigung. Alle anderen Ereignisse werden auch für vergangene Termine gemeldet, insbesondere das Abschließen als durchgeführt (12, 14), nachgetragene Ereignisse (15) und daraus entstehende Sperren (6).
- **R6 – Automatische Folgeschritte:** Automatische Folgeschritte erzeugen keine eigene Benachrichtigung, z. B. die automatische Neuzuordnung einer Sperre zu einem anderen Spieltag oder die Erfüllung einer Vormerkung durch die tatsächliche Nominierung (abgedeckt durch Ereignis 5). Ebenso die Folgen eines Mannschaftswechsels (E24): umgewandelte Zusagen und Teilnahmen, entfernte Nominierungen, durch Wechsel beendete Vormerkungen; ein Wechsel erzeugt kein zusätzliches Ereignis 7.
- **R7 – Systemvorgänge:** Backup-Wiederherstellung, Saisonabschluss und Datenreparaturen erzeugen keine Benachrichtigungen.

## 6. Aufbewahrung und Datenschutz

- **Modell:** Dauerhafte persönliche Liste je Empfänger. Eine Benachrichtigung bleibt bestehen, bis sie gelesen ist, und wird danach fristgerecht gelöscht. Das Modell „nur seit letztem Login“ wird nicht verwendet.
- **Fristen:**
  - Gelesene Benachrichtigung: Löschung 30 Tage nach dem Lesen.
  - Ungelesene Benachrichtigung: Löschung spätestens 90 Tage nach Entstehung.
  - Verliert der Empfänger Rolle oder Mannschaftszugehörigkeit, sind die Benachrichtigungen dieser Mannschaft sofort nicht mehr sichtbar und werden gelöscht (D07, Zusatzregel 2).
  - Bei Löschung des Benutzerkontos werden seine Benachrichtigungen mitgelöscht.
- **Datensparsamkeit:** Benachrichtigungen enthalten nur Namen, Datum/Uhrzeit und Art des Ereignisses. Begründungen (z. B. zu Vormerkung, Ausnahme oder Sperrkorrektur) werden nie in den Benachrichtigungstext übernommen. Details sind nur über den Link und nur im Rahmen der bestehenden Berechtigungen sichtbar.
- **D07:** Die Kategorie „In-App-Benachrichtigungen“ mit diesen Fristen ist in `docs/legal/D07_LOESCHFRISTENMATRIX_V1_0.md` zu ergänzen. Diese Ergänzung erfolgt nur nach gesonderter ausdrücklicher Freigabe.

## 7. Verhalten und Akzeptanzkriterien

**Festgelegtes Verhalten:**
- **Ziel nicht mehr vorhanden:** Die Benachrichtigung bleibt in der Liste. Beim Antippen erscheint der Hinweis „Dieser Eintrag ist nicht mehr vorhanden“.
- **Aktualität:** Neue Benachrichtigungen werden beim Öffnen der App, beim Zurückwechseln in die App und beim Öffnen der Liste geladen. Echtzeit-Aktualisierung ist nicht Teil von v1.
- **Gelesen:** Das Öffnen der Liste markiert nichts als gelesen. Eine Benachrichtigung gilt erst als gelesen, wenn sie angetippt oder „Alle als gelesen markieren“ gewählt wird.

**Akzeptanzkriterien:**

| ID | Kriterium |
|---|---|
| AK-01 | Neben der Glocke steht die Anzahl ungelesener Benachrichtigungen; bei 0 kein Badge, ab 100 „99+“. |
| AK-02 | Die Liste zeigt die neueste Benachrichtigung oben; jede zeigt Datum/Uhrzeit, Auslöser, Text und führt zum passenden Bereich. |
| AK-03 | Ungelesene und gelesene Benachrichtigungen sind in Hell- und Dunkelmodus klar unterscheidbar. |
| AK-04 | Ohne Benachrichtigungen zeigt die Liste einen verständlichen Leerzustand. |
| AK-05 | Antippen öffnet den Zielbereich und markiert die Benachrichtigung als gelesen. |
| AK-06 | „Alle als gelesen markieren“ markiert alle Benachrichtigungen; das Badge verschwindet sofort. |
| AK-07 | Trainer und Mannschaftsadmins sehen nur Benachrichtigungen ihrer eigenen Mannschaft. |
| AK-08 | Vereinsadmin und Superadmin erhalten nur Ereignis 9 – auch im gewählten Mannschaftskontext. |
| AK-09 | Nach Verlust von Rolle oder Mannschaft sind die Benachrichtigungen dieser Mannschaft sofort nicht mehr sichtbar. |
| AK-10 | Nach einem späteren Mannschaftswechsel eines Spielers bleiben bestehende Benachrichtigungen der ursprünglichen Mannschaft zugeordnet. |
| AK-11 | R1: Eigene Aktionen erzeugen keine Benachrichtigung für den Auslöser. |
| AK-12 | R2/R3: Dreimalige Kaderänderung ergibt eine ungelesene Benachrichtigung mit „zuletzt von …“. |
| AK-13 | R4: Absage einer Trainingsserie ergibt eine Sammelmeldung. |
| AK-14 | R5: Terminkorrektur an vergangenem Training ohne Benachrichtigung; Abschluss als durchgeführt und nachgetragene Ereignisse mit Benachrichtigung. |
| AK-15 | R6/R7: Automatische Sperren-Neuzuordnung, erfüllte Vormerkung und Backup-Wiederherstellung erzeugen keine Benachrichtigung. |
| AK-16 | Gelesene Benachrichtigungen sind 30 Tage nach dem Lesen, ungelesene spätestens 90 Tage nach Entstehung gelöscht (DEV-Test mit Testdaten). |
| AK-17 | Keine Benachrichtigung enthält eine Begründung. |
| AK-18 | Ein Antippen einer Benachrichtigung, deren Ziel nicht mehr existiert, zeigt „Dieser Eintrag ist nicht mehr vorhanden“. |
| AK-19 | Der Kopfbereich mit der Glocke bleibt beim Scrollen auf allen Seiten sichtbar, auch auf dem iPhone. |
| AK-20 | (mit E24) Ein Einzelwechsel ergibt je eine Meldung bei der abgebenden und der aufnehmenden Mannschaft. |
| AK-21 | (mit E24) Ein Sammelwechsel ergibt je Mannschaft eine Sammelmeldung. |
| AK-22 | (mit E24) Der auslösende Vereinsadmin/Superadmin erhält keine Meldung. |
| AK-23 | (mit E24) Umgewandelte Absagen, entfernte Nominierungen und beendete Vormerkungen erzeugen keine Meldung; ein Wechsel erzeugt kein zusätzliches Ereignis 7. |

## 8. Userflow und Wireframe

Wireframe (schematisch, ohne Farben): [`docs/e22/E22_wireframe_v1.png`](e22/E22_wireframe_v1.png), Quelle [`docs/e22/E22_wireframe_v1.html`](e22/E22_wireframe_v1.html).

- **Glocke:** rechts im Kopfbereich neben „KADAssist“, auf allen Tabs sichtbar. Badge mit Anzahl ungelesener Benachrichtigungen. Die untere Navigation bleibt bei fünf Tabs.
- **Liste:** eigene Seite „Benachrichtigungen“ mit Zurück-Pfeil; neueste oben; gruppiert nach „Heute / Gestern / Älter“. Ungelesen: Punkt, fette Schrift und leichte Hinterlegung (nicht nur Farbe). Symbol links zeigt die Art, darunter Auslöser und Uhrzeit. „Alle als gelesen“ oben rechts, nur sichtbar, wenn Ungelesenes vorhanden ist.
- **Antippen:** öffnet den Zielbereich und markiert als gelesen. „Zurück“ soll vom Ziel möglichst zur Liste führen; die Machbarkeit mit der bestehenden Tab-Navigation wird bei der Umsetzung geprüft. Rückfallebene: „Zurück“ bleibt im jeweiligen Bereich, die Glocke führt jederzeit zur Liste.
- **Sonderfälle:** leere Liste mit kurzem Erklärtext; gelöschtes Ziel mit Hinweis „Dieser Eintrag ist nicht mehr vorhanden“.
- **Kopfbereich fixiert:** erledigt durch den Design-System-Chat am 12.12.2026 (`overflow-x: clip` an `html`/`body`, auf dem iPhone in DEV bestätigt, seit 13.12.2026 in PROD; Nachweis `docs/design-system/PRUEFUNG_APP_2026-12-11.md`). E22 ändert den Kopfbereich nicht, ergänzt dort nur die Glocke.
- **Icons:** siehe Abschnitt 9.

## 9. High-Fidelity-UI

Entwürfe (390 px, gerendert mit dem echten `index.html` und Testdaten-Ersatz, ohne Änderung an `index.html`): [hell](e22/E22_hifi_v1_light.png), [dunkel](e22/E22_hifi_v1_dark.png). Quellen: [`E22_hifi_v1.css`](e22/E22_hifi_v1.css) (nur Tokens), [`E22_hifi_v1_render.cjs`](e22/E22_hifi_v1_render.cjs).

- **Glocke:** Icon-Button (E-07) im Kopfbereich, Farbe `--header-fg`, Symbol `notifications`.
- **Zähler:** Pille 20 px, 12/600, `--accent-fill` / `--on-accent`, ab 100 „99+“. Bewusst Blau statt Rot, weil Rot im Design System „gesperrt/fehlgeschlagen“ bedeutet.
- **Liste:** Listengruppe (E-15), eine Karte je Tagesgruppe; Tagesüberschrift 16/600 `--text-soft`. Meldungstext 14 px (Abweichung von E-15-Titel 16/600 wegen längerer Sätze), Meta-Zeile 13 `--muted`, Pfeil `arrow_forward_ios` in `--chev`.
- **Ungelesen:** Punkt `--accent-fill`, Text 600, Zeilenfläche `--tone-info-bg`. Gelesen: Text 400, keine Fläche.
- **Symbolfarbe nach Ton:** Sperre und Absage `danger`, durchgeführt `success`, Vormerkung `info`, übrige `--text-soft`. Die Bedeutung steht immer zusätzlich im Text.
- **„Alle als gelesen“:** Button accent md mit `done_all`, daneben „n ungelesen“; beides nur sichtbar, wenn Ungelesenes vorhanden ist.
- **Leere Liste:** Hinweis `neutral` mit Symbol `notifications`.
- **Ziel nicht mehr vorhanden:** Toast (E-24) statt Dialog (Abweichung vom Wireframe, vom Product Owner bestätigt), schlicht ohne Symbol (`showStatus(msg)` ohne Typ; E-33).
- **Symbole je Ereignis:** Sperre `block`; abgesagt `event_busy`; verschoben `edit_calendar`; Spieltag angelegt `emoji_events`; Kader `apparel`; durchgeführt `check_circle`; Vormerkung angelegt `event_available`, Vormerkung zurückgenommen `undo` (E-33); Ereignisse erfasst `flag` (`star` ist für die Leistungsstufe vergeben); Spieler aufgenommen/ausgeschieden `person_add`/`person_remove`; Wechsel (16): aufnehmend `person_add`, abgebend `person_remove`; Mitglied und Rolle `manage_accounts`.
- **Design-System-Eintrag:** **E-33** in `docs/design-system/ENTSCHEIDUNGEN.md`, entschieden am 16.12.2026 (Antwort: `docs/design-system/ANTWORT_E22_P6_2026-12-16.md`). Ergänzungen gegenüber diesem Abschnitt: Glocke mit `aria-label` inkl. Anzahl („Benachrichtigungen, 3 ungelesen“), Zähler `aria-hidden`, ungelesene Zeilen mit verstecktem Text „Ungelesen:“; Zeilen als `<button class="rrRow notifRow">` in `.rrList`; keine eigene Dark-Regel nötig.

## 9a. Meldungstexte

„Anna K.“ steht für den Auslöser (`actor_name`). Datum kurz („Sa, 26.12.“), mit Uhrzeit, wenn vorhanden. Singular/Plural immer korrekt (E-25). Begründungen und Notizen erscheinen nie (§6).

| # | Text | Sonderfälle |
|---|---|---|
| 1 | „Anna K. hat das Training am Di, 15.12., 18:00 abgesagt.“ | Serie, mehrere: „… hat 3 Trainings der Serie ‚Dienstagstraining‘ abgesagt.“ Ohne Seriennamen: „… hat 3 Trainings einer Serie abgesagt.“ |
| 2 | „Anna K. hat das Training vom 15.12. auf Mi, 16.12., 17:30 verschoben.“ | Serie: „… hat 3 Trainings der Serie ‚…‘ verschoben.“ Nur Uhrzeit: „… hat das Training am 15.12. auf 17:30 verschoben.“ |
| 3 | „Anna K. hat einen Spieltag am Sa, 19.12., 10:00 angelegt.“ | Mit Gegner: „… gegen SV Muster angelegt.“ |
| 4 | „Anna K. hat den Spieltag am 19.12. abgesagt.“ / „… vom 19.12. auf So, 20.12., 11:00 verschoben.“ | Gegner wie bei 3 |
| 5 | „Anna K. hat den Kader für den Spieltag am 19.12. geändert (11 Spieler).“ | 0 Spieler: „… hat alle Spieler aus dem Kader für den Spieltag am 19.12. entfernt.“ |
| 6 | „Max M. ist für den Spieltag am 19.12. gesperrt (rote Karte).“ | Noch kein Spieltag zugeordnet: „Max M. ist für den nächsten Spieltag gesperrt (gelbe Karten).“ |
| 7 | „Anna K. hat Max M. in die Mannschaft aufgenommen.“ / „… hat Max M. auf inaktiv gesetzt.“ | Reaktiviert: „… hat Max M. wieder aktiviert.“ |
| 8 | „Tom B. wurde der Mannschaft als Trainer hinzugefügt.“ | Mehrere Rollen: „… als Mannschaftsadmin und Trainer …“. Ohne Namen: „Ein neues Mitglied wurde … hinzugefügt.“ |
| 9 | „Anna K. hat dir die Rolle Trainer in U11 A gegeben.“ / „… entzogen.“ | Verein: „… hat dich zum Vereinsadmin gemacht.“ / „… hat dir die Rolle Vereinsadmin entzogen.“ |
| 10 | „Anna K. hat Max M. für eine Nominierung vorgemerkt (fehlte am 26.12.).“ / „… hat die Vormerkung für Max M. zurückgenommen.“ | |
| 12 | „Anna K. hat das Training am 15.12. als durchgeführt abgeschlossen (14 von 16 anwesend).“ | Ohne Anwesenheit: ohne Klammer |
| 14 | „Anna K. hat den Spieltag am 19.12. als durchgeführt abgeschlossen.“ | |
| 15 | „Anna K. hat beim Training am 15.12. 3 Ereignisse erfasst (2 Sterne, 1 gelbe Karte).“ | Eines: „… einen Stern für Max M. erfasst.“ |
| 16 | Abgebend: „Lena S. ist zu U11 B gewechselt.“ Aufnehmend: „Lena S. ist neu in eurer Mannschaft (vorher U11 A).“ | Sammel: „12 Spieler sind gewechselt (8 zu U13 I, 4 zu U13 II).“ bzw. „3 Spieler sind neu in eurer Mannschaft (vorher U11 A).“ Rückkehr: „… ist zurück in eurer Mannschaft.“ |

Meta-Zeile: „vor 5 Min.“ bzw. Uhrzeit; bei zusammengefassten Meldungen „zuletzt von Anna K.“ (R3).

## 10. Offene Punkte

1. ~~Design-System-Eintrag `E-xx`~~ **Erledigt 16.12.2026:** E-33 entschieden.
2. ~~Technisches Konzept, lesende DEV-Prüfung~~ **Erledigt:** Konzept geprüft; Datenbankseite P1–P5b in DEV ausgeführt (16.12.2026, siehe `DB_MIGRATION_LOG.md`).
3. Ergänzung D07 (gesonderte Freigabe).
4. ~~Kopfbereich bleibt beim Scrollen nicht stehen~~ **Erledigt 12.12.2026** durch den Design-System-Chat (siehe §8).

## 11. Entscheidungsprotokoll

| Datum | Entscheidung |
|---|---|
| 12.12.2026 | Ereignisse 1–10, 12, 14, 15 in v1; 11 und 13 später. |
| 12.12.2026 | Empfängerregeln gemäß Abschnitt 3 (Mannschaftsadmin wie Trainer; Vereinsadmin nur 8/9; Superadmin nur 9). |
| 12.12.2026 | Regeln R1–R7; bei R3 wird nur der letzte Auslöser angezeigt; R5 nur für Terminkorrekturen. |
| 12.12.2026 | Nachgetragene und direkt erfasste Ereignisse (Karten und Sterne) werden gemeldet (Variante c). |
| 12.12.2026 | Aufbewahrung: dauerhafte persönliche Liste; gelesen 30 Tage, ungelesen max. 90 Tage; sofortiger Entzug bei Rollen-/Mannschaftsverlust; keine Begründungen im Text. |
| 12.12.2026 | Akzeptanzkriterien AK-01 bis AK-18; Verhalten bei fehlendem Ziel, Aktualität (keine Echtzeit in v1) und Gelesen-Logik (nur Antippen oder „Alle als gelesen“). |
| 12.12.2026 | Userflow/Wireframe v1 abgestimmt (Glocke im Kopfbereich, Liste als eigene Seite, Gruppierung Heute/Gestern/Älter). Kopfbereich soll beim Scrollen sichtbar bleiben (AK-19); Fehlerbehebung durch den Design-System-Chat. |
| 12.12.2026 | High-Fidelity-UI v1 freigegeben: blauer Zähler, Toast bei fehlendem Ziel, Symbolzuordnung gemäß Abschnitt 9. |
| 13.12.2026 | Ereignis 8 entsteht beim Einladen/Hinzufügen (die Datenbank kennt keinen Zeitpunkt „Einladung angenommen“); die einladende Person erhält nach R1 keine Meldung. Sonderregel „einladender Vereinsadmin erhält Ereignis 8“ entfällt; AK-08 angepasst. |
| 13.12.2026 | Übergabe aus E24 übernommen: eigenes Ereignis 16 „Spieler zu anderer Mannschaft gewechselt“ (Priorität „mit E24“); Sammelwechsel über R2; R6 um Wechselfolgen ergänzt; AK-20 bis AK-23; Verweis auf E24 in Abschnitt 3. |
| 16.12.2026 | Design-System-Antwort übernommen: E-33 entschieden (Vormerkung `event_available`/`undo`, Toast ohne Symbol, Barrierefreiheit), Kopfbereich (AK-19) bereits erledigt. Meldungstexte als Abschnitt 9a festgelegt. |
| 16.12.2026 | P6 in DEV umgesetzt und auf dem iPhone geprüft: Glocke mit Zähler, Seite „Benachrichtigungen“, Texte nach 9a. Antippen öffnet das Ziel, Zurück bzw. Schließen führt wieder zur Liste (nur wenn aus der Liste geöffnet). Ziele: Training/Spieltag als Detail; Ereignisse erfasst öffnet das Training im Bereich „Ereignisse“ (Ergänzung Product Owner); Vormerkung öffnet den nächsten geplanten Spieltag (Kader), sonst die Spielerkarte; Spieler-Ereignisse die Spielerkarte; Mitglied und Rolle die passende Seite in „Mehr“; Sammelwechsel ohne Ziel (nur gelesen, ohne Pfeil). Abweichungen zu 9a: Uhrzeiten mit „Uhr“ (Design System §9), Namen ungekürzt wie gespeichert. |
| 19.12.2026 | **E22 in PROD.** Datenbank-Pakete P1–P5b am 18.12.2026 in PROD ausgeführt (R3/R4), App am 18.12.2026 veröffentlicht (R5), Sichtprüfung R6 in PROD auf dem iPhone bestanden am 19.12.2026. Ablauf und Nachweise: `docs/prod-release/E22_BENACHRICHTIGUNGEN_PROD_RELEASE_PLAN_2026-12-17.md`. |
