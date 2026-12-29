# E04 Technikkonzept Paket 5: Saisonplanung und gesammelter Wechsel zum Saisonbeginn

- **Stand:** 27.12.2026
- **Status:** Konzept, Entscheidungen T-25 bis T-38 am 27.12.2026 getroffen (T-29: B, sonst A; Abschnitt 5). **5a in DEV ausgeführt am 27.12.2026** (`docs/e04-paket-5a/README.md`), 5b in DEV ausgeliefert, Praxistest am 29.12.2026 bestanden (`docs/e04-paket-5b/README.md`). **Löschfristen und Vertraulichkeitshinweis (Abschnitt 4) fehlten in 5a und 5b;** ergänzt mit 5c, **in DEV seit 29.12.2026** (`docs/e04-paket-5c/README.md`, T-39, T-40). PROD offen: `docs/prod-release/E04_PAKET_5_PROD_RELEASE_PLAN_2026-12-29.md`; vorher die ergänzten Datenschutztexte. Jede Umsetzung braucht eine eigene Freigabe.
- **Grundlage:** `docs/E04_SAISONVERWALTUNG_SPEZIFIKATION.md` (A2, A3; E-08, E-11, E-20 bis E-22; R-06, R-10, R-14, R-15, R-18, R-21, R-23; AK-02, AK-08, AK-12, AK-14, AK-19, AK-20), `docs/IDEE_MANNSCHAFTSWECHSEL_SPEZIFIKATION.md` (E24), `docs/E24_TECHNIKKONZEPT_PAKET_2_WECHSELVORGANG.md`, `docs/E24_TECHNIKKONZEPT_PAKET_4_BACKUP.md`, `docs/E04_TECHNIKKONZEPT_PAKET_4_ABSCHLUSS.md`.
- **Geprüft wurde** der Code auf `develop` (`29104c0`): `index.html`, Migrationen, Edge Functions. Was nur in der Datenbank steht, ist als offen markiert (Abschnitt 7).
- **Abhängigkeiten:** E24, E05 und E23 bleiben abgeschlossen; die Ergänzung am Wechsel ist Teil von E04. An E21 und E22 wird nichts geändert.
- **Zeitziel:** bis Ende April 2027 in PROD. Planung ab Frühjahr 2027, Ausführung ab 01.07.2027.

## 1. Ziel

1. Der Vereinsadmin plant vorab, welcher Spieler zur neuen Saison in welche Mannschaft wechselt. Die Planung ändert nichts.
2. Ab Saisonbeginn erinnert die App. Nach Vorschau und Bestätigung wechseln alle geplanten Spieler in **einem** Vorgang, auch in **mehrere** Zielmannschaften, ganz oder gar nicht.
3. Die Vorschau des Saisonabschlusses zeigt ausstehende geplante Wechsel (R-10, AK-08).
4. Eine Mannschaft kann nur ohne aktive Spieler stillgelegt werden (R-18, AK-14; T-31).

**Nicht Teil:** Statistik mit Saisonauswahl (Paket 6), Rollen- und Trainerwechsel (E-10), neue Benachrichtigungsarten (E-20), automatische Ausführung ohne Bestätigung.

## 2. Befund heute

### 2.1 Mannschaftswechsel (E24)

| Stelle | Heute | Folge für Paket 5 |
|---|---|---|
| `e24_transfer_players(Spieler[], Zielmannschaft)` | genau **eine** Zielmannschaft; die Vorgangsnummer (`batch_id`) entsteht in der Funktion | Für mehrere Ziele muss die Vorgangsnummer von außen kommen (T-32) |
| Ausgangsmannschaften | Der Server erlaubt schon heute Spieler aus verschiedenen Mannschaften; nur der Dialog der App beschränkt auf eine | keine Änderung nötig |
| Protokoll `player_team_transfers` | eine Zeile je Spieler, mit `batch_id` und eigener Zielmannschaft | passt ohne Änderung |
| Meldungen (E22) | werden je Vorgang und Mannschaft zusammengefasst. Text für mehrere Ziele ist vorhanden („5 Spieler sind gewechselt (3 zu E1, 2 zu E2)“) | keine Änderung an E22, **wenn** alle Wechsel dieselbe Vorgangsnummer haben. Sonst bekäme F1 je Ziel eine eigene Meldung (gegen AK-19) |
| Meldungstext bei gemischten Vorgängen | Kommen in einem Vorgang Neue **und** Rückkehrer in dieselbe Mannschaft, bestimmt die zuletzt geschriebene Zeile den Text. Es könnte „8 Spieler sind zurück“ heißen, obwohl nur einer zurückkehrt | Der Sammelwechsel verarbeitet Rückkehrer zuerst; dann heißt es „neu in eurer Mannschaft“. E22 bleibt unverändert |
| Fotos (`e24-move-player-photo`) | arbeitet je Vorgang und liest das Ziel je Spieler; Wiederholen ist unschädlich | keine Änderung; bei vielen Fotos muss die App den Aufruf wiederholen können (Risiko 4) |
| Hindernis | Hat ein Spieler eine offene Sperre an einem schon durchgeführten Spieltag, lehnt E24 den **ganzen** Vorgang ab | Die Vorschau nennt den Spieler. Der Vereinsadmin klärt die Sperre oder nimmt ihn aus der Planung |

### 2.2 Saisonabschluss (Paket 4)

- `e04_close_preview` zeigt keine geplanten Wechsel, weil es noch keine Planung gibt. **R-10 und AK-08 sind an dieser Stelle noch offen und gehören zu Paket 5.**
- `e04_delete_club_season` lehnt nur ab, wenn eine Mannschaft die Saison schon benutzt. Eine nur geplante Saison ließe sich also samt Planung löschen. Das muss Paket 5 verhindern.
- `e04_club_season_hints` ist erweiterbar. Unbekannte Hinweise übergeht die heutige App, die Datenbank kann deshalb vor der App live gehen.

### 2.3 Mannschaft stilllegen (R-18, AK-14)

**Nicht umgesetzt.** Die App fragt nur „Mannschaft deaktivieren?“ und ruft `remove_team` auf, ohne aktive Spieler zu prüfen oder zu zeigen. Laut früherer Lesung in DEV (20.12.2026) setzt `remove_team` nur „inaktiv“. Der Funktionstext liegt nicht im Repository, eine spätere Änderung ist nicht dokumentiert (Prüfung V15).

Dazu kommt: **Ein Vereinsadmin, der nicht zugleich Mannschaftsadmin ist, kann Spieler nicht aus dem Kader nehmen.** Das dürfen nur der Mannschaftsadmin und der Superadmin im Mannschaftskontext. Verlassen Spieler den Verein, braucht das Stilllegen also die Mithilfe des Mannschaftsadmins (T-27).

### 2.4 Backup und Wiederherstellung

- Das Backup sichert nur ausdrücklich aufgezählte Tabellen je Mannschaft. Eine neue Planungstabelle kommt nicht automatisch hinein. Das entspricht E-21.
- Die Wiederherstellung ändert bei vorhandenen Spielern weder Mannschaft noch „aktiv“ und bei Mannschaften nicht „aktiv“. Sie kann eine Planung also weder ausführen noch rückgängig machen.

## 3. Lösung

### 3.1 Daten

**Planung `e04_season_plan_entries`** (eine Zeile je Spieler und Saison)

| Feld | Bedeutung |
|---|---|
| Vereinssaison | wofür geplant ist; der Verein ergibt sich daraus |
| Spieler | Verweis auf den heutigen Spielereintrag; je Saison höchstens einmal. Die Ausgangsmannschaft ergibt sich daraus, denn ein Eintrag wechselt nie die Mannschaft |
| Zielmannschaft | wohin |
| angelegt/geändert von und am | Nachvollziehbarkeit |

- **Keine Namen** in der Tabelle; sie werden beim Anzeigen gelesen.
- Ob ein Eintrag noch ausführbar ist, wird **immer frisch berechnet**, nie gespeichert.
- Kein direkter Zugriff für Nutzer, nur über die Funktionen in 3.2.

**Protokoll `e04_season_plan_log`** (eine Zeile je Ausführung, unveränderbar): Verein, Saison, wann, wer, Vorgangsnummer, Prüfwert, Anzahl je „von → nach“. Keine Spielernamen; die einzelnen Wechsel stehen über dieselbe Vorgangsnummer im Wechselprotokoll von E24. Schutz wie beim Abschlussprotokoll aus 4a, einschließlich der Ausnahme für die Kontolöschung (E21 L7).

### 3.2 Serverfunktionen

Planen und Ausführen nur für Vereinsadmins des Vereins und Superadmins im Vereinskontext (R-06, AK-02), nur in überführten Vereinen. Trainer und Mannschaftsadmins dürfen nur lesen, und nur über `e04_plan_team` (T-29).

| Funktion (Arbeitsname) | Zweck |
|---|---|
| `e04_plan_get` | Planung einer Saison lesen, mit Zustand je Eintrag |
| `e04_plan_set` | mehrere Spieler einer Zielmannschaft zuordnen oder umplanen |
| `e04_plan_remove` | Einträge entfernen |
| `e04_plan_preview` | Vorschau: je Zielmannschaft und Spieler die E24-Folgen, Hindernisse, Prüfwert, frühester Tag |
| `e04_plan_execute` | alle Wechsel ausführen, ganz oder gar nicht |
| `e04_plan_team` | nur lesen, für Trainer und Mannschaftsadmins einer Mannschaft: geplante Abgänge (Name, wohin) und Zugänge (Name, woher) der eigenen Mannschaft. Nur ausführbare Einträge, keine weiteren Spielerdaten, keine Gründe für Hindernisse, keine Planung anderer Mannschaften |

**Beim Planen geprüft (R-14):** Spieler aktiv und im Verein, Zielmannschaft im Verein, angelegt und aktiv, nicht die eigene Mannschaft, Saison nicht abgeschlossen und nicht beendet.

**Ablauf der Ausführung:**
1. Rechte prüfen, Verein sperren (dieselbe Sperre wie beim Abschluss; beides läuft nie gleichzeitig), alle Spieler sperren.
2. Frühestens am ersten Tag der Saison (Europe/Berlin).
3. Prüfwert mit der Vorschau vergleichen; bei Abweichung Abbruch mit „Seit der Vorschau hat sich etwas geändert“.
4. Jeden Eintrag prüfen. Ist einer nicht ausführbar, wechselt niemand (R-15).
5. Je Zielmannschaft den E24-Wechsel mit **einer gemeinsamen Vorgangsnummer** ausführen.
6. Protokoll schreiben, ausgeführte Einträge aus der Planung nehmen (T-30).

**Prüfwert:** Er enthält, wer von wo nach wo wechselt und ob es geht. Er enthält **nicht** die Zahl der Zusagen und Nominierungen. Rund um den Saisonstart ändern Eltern laufend Rückmeldungen; sonst würde die Bestätigung ständig abgelehnt.

**Wechselzeitpunkt** ist wie bei E24 der Moment der Bestätigung, nicht rückwirkend der 01.07. Erst danach gehören die Spieler zur neuen Mannschaft. Die Ausführung sollte deshalb möglichst am ersten Tag der Saison erfolgen.

### 3.3 Anpassungen an vorhandenen Funktionen

| Funktion | Änderung |
|---|---|
| `e24_transfer_players` | Der vorhandene Ablauf wandert unverändert in eine interne Funktion, die zusätzlich eine Vorgangsnummer annimmt und Rückkehrer zuerst verarbeitet. Der bisherige Aufruf bleibt für die App gleich (T-32) |
| `e04_close_preview` | zusätzlich je Mannschaft die Zahl ausstehender geplanter Wechsel (R-10). Nur Hinweis: nicht Teil des Prüfwerts, blockiert nicht. `e04_close_club_season` bleibt unverändert |
| `e04_club_season_hints` | neuer Hinweis „geplante Wechsel ausstehend“ ab Saisonbeginn (AK-12, R-21) |
| `e04_delete_club_season` | lehnt ab, solange es für die Saison eine Planung oder ein Ausführungsprotokoll gibt |
| Mannschaft stilllegen | neue Regel direkt an der Mannschaft: „aktiv → inaktiv“ nur ohne aktive Spieler. Sie gilt für jeden Weg, `remove_team` muss nicht umgeschrieben werden (T-31) |

Technik wie in 4a: Vor der Änderung wird geprüft, ob die Funktion dem erwarteten Stand entspricht, sonst bricht die Migration ab. Neue Fehlercodes ab EA419.

### 3.4 App (Bereich „Saisons“)

- **Planen:** in einer kommenden Saison „Wechsel planen“ → Ausgangsmannschaft → Spieler ankreuzen → Zielmannschaft. Übersicht je Zielmannschaft, umplanen und entfernen. Spieler ohne Eintrag bleiben, wo sie sind.
- **Trainer und Mannschaftsadmins (T-29):** sehen in ihrer Mannschaft „Geplante Wechsel zur neuen Saison“, nur zur Ansicht und als vorläufig gekennzeichnet. Keine Meldung über die Planung (E-20). Den genauen Ort zeigen die Vorschaubilder; der Bereich „Saisons“ bleibt dem Vereinsadmin vorbehalten.
- **Ab Saisonbeginn:** Hinweis „9 geplante Wechsel stehen aus“ → Vorschau → Bestätigung → Ergebnis. Danach übernimmt die App die Fotos.
- **Nicht ausführbare Einträge** stehen oben mit Grund und Lösung (3.6).
- **Saison abschließen:** zusätzliche Zeile je Mannschaft, z. B. „5 geplante Wechsel stehen noch aus“.
- **Mannschaft stilllegen:** Gibt es aktive Spieler, zeigt der Dialog ihre Namen und erklärt den nächsten Schritt. Er nennt auch geplante Wechsel in diese Mannschaft.
- Vorhandene Bausteine (Ablauf-Dialog, Listengruppe, Hinweis, Ergebnis) und Symbol `sync_alt`. **Vorher/Nachher-Bilder vor dem Code**, 360 und 390 px, Hell und Dunkel, ohne sportartspezifische Begriffe (AK-20).

### 3.5 Zusammenspiel mit offenen Sperren der alten Saison

| Reihenfolge | Was passiert |
|---|---|
| **Erst Abschluss, dann Wechsel** (empfohlen) | Offene Sperren der alten Saison sind schon verfallen. Kein Hindernis und kein Sperrhinweis in der neuen Mannschaft |
| **Erst Wechsel, dann Abschluss** | Die Sperre bleibt am alten Eintrag offen, ihre Spieltagszuordnung wird gelöst (E24). In der neuen Mannschaft gilt sie nicht; dort steht bis zum Abschluss der Hinweis „In der vorherigen Mannschaft ist noch eine Sperre offen“. Der spätere Abschluss lässt sie verfallen, auch bei gewechselten Spielern |
| **Wechsel vor Saisonende** (normaler E24-Wechsel) | wie heute; der Abschluss lässt die Sperre später verfallen |

**Wichtig beim Wechsel vor dem Abschluss:** Neue Karten und Sterne gibt es nur für aktive Spieler. Nach dem Wechsel ist der alte Eintrag inaktiv, der bisherige Trainer kann also **keine Karte aus dem Juni mehr nachtragen**. Anwesenheit nachtragen und Karten stornieren geht bis zum Abschluss weiter. Daraus folgt die empfohlene Reihenfolge: nachtragen → Saison abschließen → Wechsel ausführen (T-25).

### 3.6 Was mit geplanten Einträgen passiert

| Ereignis vor der Ausführung | Folge (T-26) |
|---|---|
| Spieler scheidet aus (inaktiv) | Eintrag bleibt, ist aber „nicht möglich: nicht mehr im Kader“. Wird der Spieler wieder aufgenommen, gilt er wieder |
| Spieler wechselt normal in eine **andere** Mannschaft | Durch E24 entsteht dort ein neuer Spielereintrag. Die App zeigt „inzwischen in F2“ und bietet „Planung übernehmen“ oder „Entfernen“ |
| Spieler wechselt normal schon in die **Zielmannschaft** | „bereits in E1“, nur noch „Entfernen“ |
| Spieler wird gelöscht (auch durch E21-Löschfristen) | Der Eintrag verschwindet automatisch mit. Die Planung verhindert nie eine Löschung |
| Zielmannschaft wird stillgelegt | „nicht möglich: Mannschaft ist nicht aktiv“; umplanen oder entfernen |
| Start der Saison wird verschoben | Der früheste Tag wandert mit |
| Konto des planenden Vereinsadmins wird gelöscht (E21 L7) | Planung und Protokoll bleiben, der Verweis auf das Konto wird geleert |

Ein Knopf „Alle nicht möglichen entfernen“ macht das Bereinigen (R-15) einfach.

## 4. Abhängigkeiten zu E21 (nur festgehalten, keine Änderung)

- Die Planung enthält einen Bezug zu Spielern. Sie braucht in D07 eine Zeile mit Aufbewahrung; Vorschlag nach T-30. Bitte im E21-Chat aufnehmen. **Erledigt am 27.12.2026** (Entscheidung des Product Owners im E21-Chat, D07 ergänzt). Paket 5a muss dafür zusätzlich umsetzen:
  - **Planung:** Einträge wie in T-30 löschen, aber **spätestens 3 Monate nach dem Ende der geplanten Saison**, auch wenn sie nie abgeschlossen wird.
  - **Protokoll `e04_season_plan_log`:** Einträge **12 Monate nach der Ausführung** löschen. Der Schutz vor Änderungen (3.1) braucht dafür eine eng begrenzte Ausnahme. Zu klären in 5a: `e04_delete_club_season` und der Rückweg stützen sich auf dieses Protokoll und müssen auch nach dessen Löschung richtig entscheiden.
  - Beides in Trockenlauf und Wochenprüfung (E21) aufnehmen; echte Löschläufe nur nach Freigabe. Löschsperren gelten auch hier.
- Durch T-29 sehen Trainer der Zielmannschaft Name und bisherige Mannschaft eines Kindes schon vor dem Wechsel. Bitte im E21-Chat prüfen, ob die Datenschutztexte das abdecken. **Geprüft am 27.12.2026:** Die Texte deckten es nicht ausreichend ab; die Entwürfe 0.7 (noch nicht veröffentlicht) sind ergänzt. Vor dem Start in PROD müssen Vereine und Eltern die ergänzte Information haben. In der App nur Name und jeweils andere Mannschaft zeigen, als vorläufig und vertraulich gekennzeichnet. Keine Rechtsberatung; die Rechtsgrundlage bestätigt der Verein.
- L6b (Stammdaten löschen) hat noch kein Konzept. Der Verweis „Spieler gelöscht → Eintrag gelöscht“ passt dazu.
- Verweise auf Konten kommen neu dazu. L4 und L7 erkennen sie über die Datenbankverknüpfung automatisch; das wird mitgetestet.
- R-18 klärt den in E21 L1 offenen Punkt „Mannschaft deaktiviert, Spieler aktiv“ für die Zukunft. Bestehende Fälle bleiben unverändert (Zählung V17).

## 5. Entscheidungen

| Nr. | Frage | Optionen | Empfehlung und Grund | Entscheidung |
|---|---|---|---|---|
| T-25 | Reihenfolge von Abschluss und Wechsel | **A** frei; die App empfiehlt, erst abzuschließen, und erklärt warum. **B** Wechsel erst nach dem Abschluss möglich. **C** frei, ohne Hinweis | **A**: Beide Wege sind sicher. B könnte die Wechsel verzögern, wenn beim Abschluss noch etwas nachzutragen ist, während in der neuen Mannschaft schon trainiert wird | **A** (27.12.2026) |
| T-26 | Einträge, die nicht mehr passen | **A** anzeigen, der Vereinsadmin übernimmt oder entfernt. **B** automatisch anpassen. **C** automatisch entfernen | **A**: „Die App empfiehlt, der Mensch entscheidet.“ Bei B und C ändert sich die Planung unbemerkt | **A** (27.12.2026) |
| T-27 | Spieler, die den Verein verlassen | **A** nicht Teil der Planung; der Mannschaftsadmin nimmt sie wie heute aus dem Kader. **B** zusätzlich „scheidet aus“ planen | **A**: So steht es in R-14. B gäbe dem Vereinsadmin ein neues Recht und startet Löschfristen (E21). Später ergänzbar | **A** (27.12.2026) |
| T-28 | Welche Saison ist planbar, wie oft ausführen? | **A** die nächste und die laufende Saison bis zu ihrem Abschluss; mehrmals ausführbar. **B** nur vor Saisonbeginn, einmal ausführbar | **A**: Nachzügler lassen sich auch im Juli noch planen. Jede Ausführung wird einzeln protokolliert | **A** (27.12.2026) |
| T-29 | Wer sieht die Planung? | **A** nur Vereinsadmin (und Superadmin im Vereinskontext). **B** auch Trainer und Mannschaftsadmins der beteiligten Mannschaften | **A**: Es sind vorläufige Entscheidungen über Kinder. Nach der Ausführung informieren die vorhandenen Meldungen. B wäre später ergänzbar | **B** (27.12.2026) |
| T-30 | Wie lange bleibt die Planung gespeichert? | **A** ausgeführte Einträge sofort löschen; übrige beim Abschluss der geplanten Saison. **B** dauerhaft behalten | **A**: datensparsam. Was passiert ist, steht in den Protokollen | **A** (27.12.2026); Höchstfristen ergänzt, siehe Abschnitt 4 |
| T-31 | Stilllegen nur ohne aktive Spieler (R-18) | **A** in Paket 5, Regel am Server und Anzeige in der App. **B** als eigenes kleines Paket vorab. **C** später | **A**: Nach dem Sammelwechsel ist Stilllegen der nächste Schritt (A3). Kleiner Zusatz, gemeinsamer Test | **A** (27.12.2026) |
| T-32 | Ein Vorgang mit mehreren Zielmannschaften | **A** E24-Ablauf intern um die gemeinsame Vorgangsnummer ergänzen. **B** je Ziel einen eigenen E24-Vorgang aufrufen. **C** eigene, zweite Wechselfunktion | **A**: eine Wechsellogik, eine Sammelmeldung je Mannschaft (AK-19). B erzeugt mehrere Meldungen. C müsste doppelt gepflegt werden | **A** (27.12.2026) |
| T-33 | Paketschnitt | **A** 5a Datenbank, 5b App, zusammen nach PROD. **B** zuerst nur Planung, Ausführung später | **A**: Der Knopf zum Ausführen erscheint ohnehin erst ab Saisonbeginn. B bräuchte zwei PROD-Termine und lässt weniger Zeit zum Testen der Ausführung | **A** (27.12.2026) |
| T-34 | Ab wann sehen Trainer und Mannschaftsadmins die Planung? (Folge aus T-29) | **A** sofort, als „vorläufig“ gekennzeichnet. **B** erst, wenn der Vereinsadmin sie für die Mannschaften freigibt | **A**: einfacher, kein zusätzlicher Schritt, den man vergessen kann. B schützt Zwischenstände, braucht aber einen Freigabe-Schalter | **A** (27.12.2026) |
| T-35 | Wer darf eine Mannschaft stilllegen? (Folge aus V15) | **A** nur, wer den Verein verwaltet, auch bei direktem Serveraufruf. **B** wie bisher auch der Mannschaftsadmin per direktem Serveraufruf | **A**: Am Server gilt dasselbe wie in der App | **A** (27.12.2026) |
| T-36 | Häkchen vor dem gesammelten Wechsel | **A** mit Häkchen wie beim Abschluss. **B** ohne wie beim normalen Wechsel | **A**: viele Spieler auf einmal; Zusagen und Nominierungen kommen nicht zurück | **A** (27.12.2026) |
| T-37 | Ort der Karte „Geplante Wechsel“ für Trainer | **A** oben unter „Spieler“, zugeklappt, nur wenn etwas geplant ist. **B** unter der Spielerliste | **A**: unten wird sie leicht übersehen | **A** (27.12.2026) |
| T-38 | Hinweise zum Umbenennen (Mannschaft bleibt zusammen, E-09) | **A** Hinweis beim Start der Planung und bei der neuen Mannschaft. **B** weglassen | **A**: verhindert unnötige Wechsel. Ein geplanter Wechsel hängt an der Mannschaft, nicht an ihrem Namen | **A** (27.12.2026) |
| T-39 | Löschfristen aus D07 (Abschnitt 4), in 5a übersehen | **A** jetzt als Paket 5c, zusammen mit 5a und 5b nach PROD. **B** später, das erste Protokoll wäre frühestens im Juli 2028 fällig | **A**: vom Konzept verlangt, bis Mitte April ist Zeit | **A** (29.12.2026) |
| T-40 | Hinweis „vertraulich“ auf der Trainer-Karte | **A** Satz unten: „Bitte behandle diese Planung vertraulich.“ **B** Etikett „vorläufig, vertraulich“ | **A**: neben dem Titel ist auf dem iPhone wenig Platz | **A** (29.12.2026) |

## 6. Teilpakete und Zeitplan

| Schritt | Inhalt | spätestens |
|---|---|---|
| Konzept | Entscheidungen T-25 bis T-34, Dokument auf `develop` | Mitte Januar 2027 |
| Vorprüfung | lesende Abfragen V15 bis V17, nach Freigabe | Mitte Januar |
| **5a Datenbank** | 3.1 bis 3.3: SQL-Entwurf, Rückweg, Tests, CI, dann DEV | Mitte Februar |
| **5b Bilder** | Vorher/Nachher-Bilder, Freigabe | Ende Februar |
| **5b App** | 3.4 in `index.html`, DEV, iPhone-Praxistest | Ende März |
| **5c** | Löschfristen, Wochenprüfung, Satz auf der Trainer-Karte (T-39, T-40); lokal, CI, DEV | Ende Februar |
| **PROD** | eigener Release-Plan wie bei Paket 4: Vorprüfung, Sicherung, 5a, 5c, Nachkontrolle, 5b, Sichtprüfung | Mitte April (Puffer bis Ende April) |
| Erste echte Ausführung | durch die Vereinsadmins, vorher Sicherung von PROD | ab 01.07.2027 |

Voraussetzung für die Planung: Die Vereinsadmins legen die Saison 2027/2028 und neue Zielmannschaften vorher an.

## 7. Nötige lesende Vorprüfungen (SQL wird vorher gezeigt)

| Nr. | Prüfung (DEV und PROD) | Zweck |
|---|---|---|
| V15 | Text und Rechte von `remove_team`; Regeln und Schreibrechte an `teams` | R-18 an der richtigen Stelle absichern |
| V16 | Stand der Funktionen, die 5a anpasst; Zeitlimit für Anfragen angemeldeter Nutzer | sicherer Umbau, Größe des Sammelwechsels |
| V17 | Anzahl inaktiver Mannschaften mit aktiven Spielern (nur Zahlen) | Altfälle zu R-18 |

## 8. Tests

**Datenbank (isoliert, wie 4a, in DEV- und PROD-Fassung):**
- 9 Spieler aus F1 und F2 nach E1 und E2 in einem Vorgang: eine Vorgangsnummer, je Mannschaft **eine** Meldung, keine für den Auslöser (AK-12, AK-19).
- Ein Spieler nicht ausführbar oder ein Fehler mitten im Vorgang → keiner gewechselt, Planung unverändert.
- Einen Tag vor Saisonbeginn abgelehnt, am ersten Tag möglich.
- Rechte: Trainer, Mannschaftsadmin, fremder Vereinsadmin, Superadmin ohne Kontext und nicht angemeldet beim Planen und Ausführen abgelehnt (AK-02). Lesen: Trainer und Mannschaftsadmins sehen nur Abgänge und Zugänge der eigenen Mannschaft, auch bei direktem Serveraufruf.
- Jeder Fall aus 3.6; Rückkehrer; gemischter Vorgang mit richtigem Meldungstext; Tausch F1 ↔ F2.
- Sperren in beiden Reihenfolgen aus 3.5.
- Neue Zusage nach der Vorschau: Ausführung gelingt. Geänderte Planung nach der Vorschau: abgelehnt.
- Gleichzeitig: zwei Ausführungen, Ausführung und Abschluss, Ausführung und normaler Wechsel.
- Abschluss-Vorschau mit geplanten Wechseln (AK-08); Saison mit Planung nicht löschbar.
- Stilllegen mit und ohne aktive Spieler, auch bei direktem Serveraufruf (AK-14).
- Protokoll unveränderbar, Kontolöschung (E21 L7) weiter möglich.
- Großer Vorgang mit 200 Spielern innerhalb des Zeitlimits.
- Bestandstests E24 2a, E22 (Wechselmeldungen), E04 3a und 4a, E05 unverändert grün.

**App:** alle Zustände bei 360/390 px, Hell und Dunkel, mit erfundenen Daten.

**Wiederherstellung:** Backup von vor dem Sammelwechsel einspielen → niemand kommt zurück, die Planung bleibt unverändert, das Backup enthält keine Planung (E-21).

**DEV-Praxistest:** Testverein mit einer schon begonnenen Saison. So lässt sich die Ausführung vor dem 01.07.2027 echt testen.

## 9. Rückweg

- **5b:** App auf den vorherigen Stand zurücksetzen. Die Planung bleibt gespeichert, normale E24-Wechsel funktionieren weiter.
- **5a:** Rückweg-Datei stellt die angepassten Funktionen wieder her und entfernt die neuen Objekte. Sie verweigert, sobald eine Ausführung protokolliert ist oder noch Planungseinträge vorhanden sind.
- **Nach einer Ausführung:** kein automatisches Zurück. Spieler werden über den normalen Wechsel zurückgeholt; ihre Historie ist dann wieder da. **Nicht** zurück kommen umgewandelte Zusagen, entfernte Nominierungen und beendete Vormerkungen.
- **Notfall:** Klappt die Ausführung am 01.07. nicht, kann der Vereinsadmin jede Zielmannschaft einzeln über „Spieler wechseln“ abarbeiten.

## 10. Risiken

| Nr. | Risiko | Umgang |
|---|---|---|
| 1 | Änderung an der E24-Wechselfunktion, die in PROD genutzt wird | Ablauf wörtlich übernehmen, Prüfung des erwarteten Stands, E24-Bestandstests |
| 2 | Ein einzelner Spieler blockiert alle | Vorschau nennt Spieler, Grund und Lösung; Eintrag entfernen und später nachholen (T-28) |
| 3 | Viele Spieler auf einmal dauern zu lange | Test mit 200 Spielern; Abbruch ändert nichts |
| 4 | Fotos werden nach dem Wechsel übertragen, das kann teilweise scheitern | Wechsel bleibt gültig; die App wiederholt den Schritt und bietet „Fotos erneut übernehmen“ an |
| 5 | Verbindung bricht bei der Ausführung ab | Wie beim Abschluss: „Keine Antwort erhalten“, danach neu laden. Ausgeführte Einträge sind weg, ein zweiter Lauf wechselt niemanden doppelt |
| 6 | Späte Ausführung | Hinweis ab dem ersten Tag; bis dahin können neue Trainer die Spieler nicht einplanen |
| 7 | Trainer sehen vorläufige Planungen und geben sie zu früh weiter | Kennzeichnung „vorläufig“, nur eigene Mannschaft, T-34 |
| 8 | Andere Chats ändern dieselben Dateien (E21, E06) | vor jedem Push aktuellen Stand holen; PROD-Umfang direkt vor dem Deploy prüfen |
