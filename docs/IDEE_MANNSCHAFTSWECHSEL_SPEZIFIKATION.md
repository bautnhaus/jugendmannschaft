# E24 – Spielerwechsel zwischen Mannschaften innerhalb eines Vereins – fachliche Spezifikation

- **Themenbereich:** Vereins- und Mannschaftsverwaltung
- **Epic:** E24 (beschlossen am 13.12.2026)
- **Status:** fachlich spezifiziert, nicht umgesetzt
- **Abgrenzung:** kein Unterpunkt von E04 (Saisonverwaltung)
- **Aufgenommen:** 10.12.2026 · dieses Dokument: ab 13.12.2026
- **Grenzen:** nur Fachspezifikation. Kein Code, keine Datenbankänderung, kein Wireframe. Die Folgenabschätzung ist keine technische Lösung.

## 0. Ziel der Idee

Spieler sollen unabhängig von einem Saisonwechsel von Mannschaft A zu Mannschaft B desselben Vereins wechseln können: einzeln während der Saison oder gesammelt bei einer Teamaufteilung. Frühere Zugehörigkeit und sportliche Historie bleiben erhalten; die aktuelle Zuordnung ist eindeutig. Produktprinzip: Die App empfiehlt, der Trainer entscheidet.

## 1. Ausgangslage (Abgleich mit Repo-Stand `develop`, 12./13.12.2026)

### 1.1 Wie die Zugehörigkeit heute funktioniert

- Ein Spieler gehört über ein einzelnes Feld (`players.team_id`) genau einer Mannschaft. Eine Zugehörigkeitshistorie gibt es nicht.
- Als Eintrittsdatum für Statistiken gilt das Anlagedatum des Spielers (`players.created_at`, Hotfix 09.11.2026).
- Ausscheiden bedeutet Deaktivieren (Liste „Inaktive Spieler“); die Historie bleibt erhalten.
- Die App lädt Spielerliste, Trainings, Anwesenheit, Spieltage und Nominierungen über die ausgewählte Mannschaft. Karten, Sterne und Sperren lädt die Spielerkarte über den Spieler.

### 1.2 Was an der Mannschaft hängt

| Verbindung | Daten |
|---|---|
| über Training/Spieltag der Mannschaft | Anwesenheit, Zu-/Absagen, Trainingsgruppen, Nominierungen, Einsätze, Spieltags-Rückmeldungen, gespeicherte Kaderempfehlungen |
| eigene Mannschaftsangabe | Karten/Sterne, Sperren, Sperrausnahmen, vorzeitiger Sperrausgleich (E05), Vormerkungen (E23) |
| gehört der Mannschaft selbst | Positionen, Saisons, Trainingsserien, Sperrregel-Einstellungen, empfohlene Kadergröße |

### 1.3 Wichtige Befunde

1. Ein Mannschaftswechsel ist heute in der Datenbank bewusst gesperrt (Schutzregel `prevent_player_team_change`, belegt durch lesende DEV-Prüfung vom 06.12.2026; der SQL-Text liegt nicht im Repo).
2. Saisons gehören zur Mannschaft, nicht zum Verein. Ein Wechsel bedeutet technisch immer auch einen anderen Saisonbezug.
3. Ein bloßes Umstellen der Mannschaft würde falsch rechnen: In B zählten alle Trainings seit dem Anlagedatum als verpasst. Für A wäre der Spieler weder im aktiven noch im inaktiven Kader sichtbar.
4. Die App ist heute uneinheitlich: Anwesenheit wird nach Mannschaft geladen, Karten und Sperren nach Spieler.
5. Backup/Wiederherstellung (AP-BR02) arbeitet strikt je Mannschaft. Eine Wiederherstellung in eine andere Mannschaft und eine Änderung der Mannschaft eines Spielers sind ausgeschlossen.
6. Löschfristen (D07) beginnen mit dem „Ende der Vereins-/Teamzugehörigkeit“. Ein Wechsel innerhalb des Vereins muss ausdrücklich davon abgegrenzt werden (erledigt: D07, Zusatzregel 9, 13.12.2026).
7. Die Ein-Mannschaft-Regel für Trainer und Benutzer (04.11.2026, zweistufiger Wechsel) betrifft nur Benutzer, nicht Spieler.
8. Vermutung „Zugehörigkeit mit Zeiträumen nötig“: durch die Punkte 1–5 gestützt; die technische Lösung ist nicht Teil dieses Dokuments.

### 1.4 Bestehende Festlegungen, an die diese Idee gebunden ist

- AP05.3 / E05: „Sperren sind an ursprüngliche Mannschaft und Saison gebunden.“ Karten, Sterne und Sperren behalten ihren ursprünglichen Mannschaftsbezug.
- E22 AK-10: Bestehende Benachrichtigungen bleiben bei der ursprünglichen Mannschaft.
- E23: Vormerkung, Spieler und Spieltage müssen zur selben Mannschaft gehören.
- Ein eigenes AP05.2-Dokument existiert im Repo nicht (geprüft: `develop`, `main`, Doku-Branches). Die zusammengefassten AP05.2-Regeln (E05-Zieldatenmodell, Abschnitt 5) regeln den Saisonwechsel, aber keinen Mannschaftswechsel.
- Klarstellung: Der in E05 Phase 3 (14.11.2026) „getestete Mannschaftswechsel“ war das Umschalten der angezeigten Mannschaft, kein Spielerwechsel.

### 1.5 Behelf ohne neue Funktion

Spieler in A deaktivieren und in B neu anlegen. Die Historie in A bleibt, aber ohne Verbindung zum neuen Datensatz; Foto, Positionen und Notizen müssen neu erfasst werden.

## 2. Anwendungsfälle

### A1 – Einzelwechsel mitten in der Saison

Lena wechselt von „U11 A“ zu „U11 B“. Ab dem Wechseltag gehört sie zu B; ihre Quote in B zählt erst ab dann. In A bleibt sie mit ihrer Historie sichtbar (z. B. „gewechselt zu U11 B“).

### A2 – Teamaufteilung

„U13“ (28 Spieler) gibt 12 Spieler an die neue „U13 II“ ab. Mehrere Spieler werden in einem Vorgang zum selben Zeitpunkt übertragen; für jeden gilt A1.

### A3 – Wechsel mit laufender Sperre

Tim hat in A eine offene Sperre und aktive gelbe Karten und wechselt zu B.

**Entschieden (13.12.2026):** Sperren und Karten bleiben bei A. In B startet Tim ohne Karten und ohne Sperre (siehe E-01, E-02).

### A4 – Wechsel mit offenen Terminen

Mia ist in A für Samstag nominiert, hat eine Vormerkung (E23) und Zusagen für kommende A-Trainings; sie wechselt am Mittwoch.

**Entschieden (13.12.2026):** Vormerkungen bleiben bei A. Zusagen zu kommenden A-Trainings werden zu Absagen. Mia steht B ab dem Wechseltag zur Verfügung (siehe E-03, E-04).

### A5 – Versehentlicher Wechsel und Rückkehr

Ein Wechsel war falsch oder der Spieler kehrt später zurück.

**Entschieden (13.12.2026):** Ein Wechsel kann durch Zurückwechseln rückgängig gemacht werden. Inzwischen erfasste Anwesenheit bleibt bei B gespeichert. Das Zurückwechseln wirkt wie ein Reaktivieren: Der Spieler hat in A wieder Zugriff auf seine bisherige Historie. Rückgängigmachen und Rückkehr sind derselbe Vorgang.

Folge: Zeiten außerhalb der Zugehörigkeit zu einer Mannschaft zählen dort nicht als verpasste Termine.

### Abgrenzung – Aushilfe ohne Wechsel

Jonas aus B hilft einmal in A aus und bleibt in B. Das ist kein Wechsel und gehört zu E17 (teamübergreifende Einsätze).

## 3. Entscheidungen

| ID | Frage | Entscheidung (13.12.2026) |
|---|---|---|
| E-01 | Karten und Sperren beim Wechsel | Bleiben bei der bisherigen Mannschaft. In der neuen Mannschaft startet der Spieler ohne Karten und ohne Sperre. |
| E-02 | Offene Sperre in der bisherigen Mannschaft | Bleibt offen und verfällt nach der bestehenden E05-Regel beim Saisonwechsel. Kehrt der Spieler in derselben Saison zurück, gilt sie dort wieder. Der Trainer der neuen Mannschaft sieht einen Hinweis „hat in der vorherigen Mannschaft eine offene Sperre“ – nur als Information, ohne Sperrwirkung. |
| E-03 | Offene Termine der bisherigen Mannschaft ab dem Wechseltag | Zusagen zu kommenden Trainings werden zu Absagen; „Nimmt teil“ zu kommenden Spieltagen wird zu „Nimmt nicht teil“; Nominierungen für kommende Spieltage werden entfernt. Vergangene Termine bleiben unverändert. |
| E-04 | Offene Vormerkungen (E23) | Bleiben bei der bisherigen Mannschaft und werden als „durch Wechsel beendet“ markiert. Bei einer Rückkehr leben sie nicht wieder auf. |
| E-05 | Wirksamkeit | Erste Version: Ein Wechsel wirkt sofort am Wechseltag. Ein Wechsel zu einem geplanten späteren Stichtag ist Teil des geplanten Saisonübergangs (E04) und wird dort betrachtet. |
| E-06 | Rückgängig und Rückkehr | Ein Wechsel wird durch Zurückwechseln rückgängig gemacht; das wirkt wie ein Reaktivieren mit Zugriff auf die bisherige Historie. In der Zwischenzeit erfasste Daten bleiben bei der Mannschaft, in der sie entstanden sind. |
| E-07 | Einzel- und Sammelwechsel | Beides ist Teil der ersten Version. Ein Sammelwechsel ist derselbe Wechsel für mehrere Spieler in einem Vorgang; er gelingt für alle gemeinsam oder für keinen. |
| E-08 | Sichtbarkeit | Bisherige Mannschaft: Der Spieler erscheint unter „Inaktive Spieler“ mit Vermerk „gewechselt zu … am …“; seine Historie dort bleibt vollständig sichtbar; „Wieder aufnehmen“ ist dort nicht möglich (nur per Rückwechsel). Neue Mannschaft: sieht nur die eigene Zeit; für Statistik und Kaderempfehlung gilt der Spieler wie ein Neuzugang ab dem Wechseltag. Zusätzlich sichtbar sind nur ein Vermerk „seit … in der Mannschaft, vorher …“ und der Sperrhinweis aus E-02. |
| E-09 | Wer darf wechseln | Vereinsadmin und Superadmin im Vereinskontext. Kein Zustimmungsschritt der beteiligten Mannschaften; die Information der Trainer wird bei den Benachrichtigungen (E22) geklärt. |
| E-10 | Zielmannschaft noch nicht angelegt | Sie wird vorher über die bestehende Funktion „Mannschaft anlegen“ angelegt. Der Wechsel legt keine Mannschaften an. |
| E-11 | Was der Spieler mitnimmt | Name, Jahrgang, starker Fuß, Leistungsstufe und Foto gehen mit. Positionen werden übernommen, wenn es in der neuen Mannschaft eine Position mit gleichem Namen gibt; die übrigen entfallen dort, bleiben in der bisherigen Historie und können vom neuen Trainer neu gesetzt werden. Notizen bleiben bei der bisherigen Mannschaft und gehen nicht mit. |
| E-12 | Bestätigung und Protokoll | Vor dem Wechsel zeigt die App die Folgen (z. B. Anzahl umgewandelter Zusagen, entfernter Nominierungen, beendeter Vormerkungen, Hinweis auf offene Sperre); erst nach Bestätigung wird gewechselt. Jeder Wechsel wird unveränderbar protokolliert: wer, wann, welcher Spieler, von welcher zu welcher Mannschaft. |
| E-13 | Datenschutz und Löschfristen | Ein Wechsel innerhalb des Vereins ist kein Ausscheiden; die an das Ausscheiden geknüpften Fristen (Foto, Notizen, Stammdaten) starten nicht. Für die Daten der bisherigen Mannschaft laufen die normalen Fristen weiter (z. B. Anwesenheit 2 Jahre nach Saisonende). Für die bei der bisherigen Mannschaft verbleibenden Notizen läuft die Frist „12 Monate seit letzter Aktualisierung“ normal weiter. In D07 am 13.12.2026 als Zusatzregel 9 ergänzt (`docs/legal/D07_LOESCHFRISTENMATRIX_V1_0.md`). |
| E-14 | Benachrichtigungen (E22) | Trainer und Mannschaftsadmins beider Mannschaften werden informiert („… ist zu … gewechselt“ / „… ist neu in eurer Mannschaft (vorher …)“). Ein Sammelwechsel ergibt eine Sammelmeldung je Mannschaft. Der Auslöser selbst erhält keine Meldung. Für automatisch umgewandelte Absagen, entfernte Nominierungen und beendete Vormerkungen gibt es keine eigene Meldung. Der Mannschaftswechsel wartet nicht auf E22; die Meldungen werden dort ergänzt, sobald E22 verfügbar ist. |
| E-15 | Backup und Wiederherstellung | Eine Wiederherstellung ändert nie die aktuelle Mannschaftszugehörigkeit eines Spielers und macht keinen Wechsel rückgängig. Wechsel und Protokoll sind Bestandteil des Backups, damit Historie und Statistik nach einer Wiederherstellung stimmen. Die technische Umsetzung wird später geklärt. |
| E-16 | Abgrenzung E04 und E17 | Ein Wechsel zum geplanten Stichtag (z. B. Aufrücken eines Jahrgangs) gehört zu E04; E04 soll dafür später denselben Wechsel-Mechanismus nutzen. Eine Aushilfe ohne Wechsel gehört zu E17; der Spieler bleibt in seiner Mannschaft, E-01 bis E-15 werden nicht ausgelöst. |
| E-17 | Korrekturen der bisherigen Mannschaft | Die bisherige Mannschaft darf Daten aus der Zeit vor dem Wechsel weiterhin korrigieren (z. B. Anwesenheit nachtragen, Karte stornieren), aber nur für Termine vor dem Wechselzeitpunkt. |
| E-18 | Inaktive Spieler | Nur aktive Spieler können gewechselt werden. Ein inaktiver Spieler wird zuerst in seiner Mannschaft wieder aufgenommen. |
| E-19 | Inaktive Zielmannschaft | Eine inaktive (stillgelegte) Mannschaft ist als Ziel nicht zulässig. |

## 4. Regeln

Die Regeln fassen die Entscheidungen verbindlich zusammen. „Wechselzeitpunkt“ ist der Zeitpunkt (Datum und Uhrzeit) der Bestätigung.

| ID | Regel | Grundlage |
|---|---|---|
| R-01 | Ein Spieler gehört zu jedem Zeitpunkt genau einer Mannschaft seines Vereins. Ein Wechsel ist nur zwischen Mannschaften desselben Vereins möglich; Ziel- und bisherige Mannschaft sind verschieden. | Leitplanken |
| R-02 | Ein Wechsel wirkt sofort zum Wechselzeitpunkt. Geplante Stichtagswechsel gehören zu E04. | E-05 |
| R-03 | Die Zugehörigkeit wird mit Zeiträumen festgehalten. In jeder Mannschaft zählen für Statistik und Kaderempfehlung nur Termine innerhalb der Zeiträume, in denen der Spieler dort war. Die heutige Regel „erst ab Mannschaftsbeitritt“ gilt sinngemäß für jeden Zeitraum. | E-06, E-08, Hotfix 09.11.2026 |
| R-04 | Daten bleiben bei der Mannschaft, in der sie entstanden sind: Anwesenheit, Rückmeldungen, Nominierungen, Einsätze, Karten, Sterne, Sperren, Vormerkungen, Notizen, gespeicherte Empfehlungen, Benachrichtigungen. | E-01, E-04, E-06, E-11, E22 AK-10 |
| R-05 | Ab dem Wechselzeitpunkt werden in der bisherigen Mannschaft Zusagen zu kommenden Trainings zu Absagen, „Nimmt teil“ zu kommenden Spieltagen zu „Nimmt nicht teil“, Nominierungen für kommende Spieltage entfernt und offene Vormerkungen als „durch Wechsel beendet“ markiert. Vergangene Termine bleiben unverändert. | E-03, E-04 |
| R-06 | Karten und Sperren bleiben bei der bisherigen Mannschaft; in der neuen startet der Spieler ohne Karten und Sperre. Eine offene Sperre bleibt offen, verfällt nach E05-Regel beim Saisonwechsel und gilt bei Rückkehr in derselben Saison wieder. Die neue Mannschaft sieht nur einen Hinweis ohne Sperrwirkung. | E-01, E-02 |
| R-07 | Die bisherige Mannschaft zeigt den Spieler unter „Inaktive Spieler“ mit Vermerk „gewechselt zu … am …“ und mit vollständiger Historie aus ihrer Zeit. Die neue Mannschaft sieht nur ihre eigene Zeit, den Vermerk „seit … in der Mannschaft, vorher …“ und den Sperrhinweis. | E-08 |
| R-08 | Wechseln dürfen nur Vereinsadmins des betreffenden Vereins und Superadmins im Vereinskontext. Die Prüfung erfolgt serverseitig. Trainer und Mannschaftsadmins können keinen Wechsel auslösen. Eine Zustimmung der Mannschaften ist nicht erforderlich. | E-09 |
| R-09 | Ein Sammelwechsel überträgt mehrere Spieler in einem Vorgang zum selben Zeitpunkt in dieselbe Zielmannschaft; er gelingt für alle oder für keinen. | E-07 |
| R-10 | Vor dem Wechsel zeigt die App die Folgen; ohne Bestätigung ändert sich nichts. Jeder Wechsel wird unveränderbar protokolliert (wer, wann, welcher Spieler, von – nach). | E-12 |
| R-11 | Rückgängigmachen und Rückkehr sind ein normaler Wechsel zurück. Der Spieler hat danach wieder Zugriff auf seine bisherige Historie; beendete Vormerkungen leben nicht wieder auf. | E-06, E-04 |
| R-12 | Name, Jahrgang, starker Fuß, Leistungsstufe und Foto gehen mit. Positionen gehen mit, wenn es sie in der Zielmannschaft unter gleichem Namen gibt. Notizen bleiben bei der bisherigen Mannschaft. | E-11 |
| R-13 | Die Zielmannschaft muss bereits angelegt und aktiv sein; der Wechsel legt keine Mannschaften an. Nur aktive Spieler können gewechselt werden. | E-10, E-18, E-19 |
| R-14 | Ein Wechsel innerhalb des Vereins ist kein Ausscheiden im Sinne der Löschfristen. | E-13 |
| R-15 | Benachrichtigungen gemäß E-14, sobald E22 verfügbar ist. | E-14 |
| R-16 | Eine Wiederherstellung ändert nie die aktuelle Mannschaftszugehörigkeit; Wechsel und Protokoll sind im Backup enthalten. | E-15 |
| R-17 | Die bisherige Mannschaft darf Daten aus der Zeit vor dem Wechselzeitpunkt weiterhin korrigieren; für Termine danach hat sie keine Rechte an den Daten des Spielers. | E-17 |

## 5. Akzeptanzkriterien

Beispiel: Lena wechselt am Mittwoch von „U11 A“ (A) zu „U11 B“ (B).

| ID | Kriterium |
|---|---|
| AK-01 | Nach dem Wechsel steht Lena im aktiven Kader von B und in A unter „Inaktive Spieler“ mit „gewechselt zu U11 B am …“. |
| AK-02 | Lenas Trainingsquote in B berücksichtigt nur B-Trainings ab dem Wechselzeitpunkt; frühere B-Trainings erscheinen nicht als verpasst. |
| AK-03 | In A sind Lenas Quote, Einsätze, Karten, Sterne, Sperren und Notizen aus ihrer A-Zeit unverändert sichtbar. |
| AK-04 | In B sind keine A-Anwesenheiten, -Einsätze, -Karten, -Sterne oder -Notizen sichtbar; sichtbar sind nur „seit … in der Mannschaft, vorher U11 A“ und gegebenenfalls der Sperrhinweis. Das gilt auch bei direktem Datenabruf am Server vorbei an der Oberfläche. |
| AK-05 | Lenas Zusagen zu kommenden A-Trainings sind Absagen; „Nimmt teil“ zu kommenden A-Spieltagen ist „Nimmt nicht teil“; ihre Nominierung für einen kommenden A-Spieltag ist entfernt. Vergangene A-Termine sind unverändert. |
| AK-06 | Lenas offene Vormerkung in A hat den Status „durch Wechsel beendet“ und erscheint nicht mehr als offen. |
| AK-07 | Hat Lena in A eine offene Sperre, bleibt sie dort offen; in B ist Lena ohne Einschränkung nominierbar, und der B-Trainer sieht den Hinweis. Ihr gelbes Kartenkonto in B steht bei null. |
| AK-08 | Die Kaderempfehlung in B behandelt Lena wie einen Neuzugang ab dem Wechselzeitpunkt; die Kaderempfehlung in A enthält Lena nicht mehr. |
| AK-09 | Wechselt Lena in derselben Saison zurück zu A, ist ihre A-Historie wieder Teil ihrer Statistik in A, die Zeit in B zählt in A nicht als verpasst, eine offene A-Sperre gilt wieder und die in B erfassten Daten bleiben bei B. Beendete Vormerkungen bleiben beendet. |
| AK-10 | Ein Sammelwechsel von 12 Spielern überträgt alle 12; schlägt der Wechsel für einen Spieler fehl, wird keiner gewechselt. |
| AK-11 | Vor dem Wechsel zeigt die App die Folgen (Anzahl umgewandelter Zusagen, entfernter Nominierungen, beendeter Vormerkungen, Hinweis auf offene Sperre). Bei „Abbrechen“ ändert sich nichts. |
| AK-12 | Jeder Wechsel erzeugt einen Protokolleintrag (wer, wann, Spieler, von – nach), der nicht geändert oder gelöscht werden kann. |
| AK-13 | Trainer und Mannschaftsadmins von A oder B können keinen Wechsel auslösen, auch nicht durch direkten Serveraufruf. Ein Vereinsadmin eines anderen Vereins kann es nicht. Ein Superadmin kann es nur im Vereinskontext. |
| AK-14 | Ein Wechsel in eine Mannschaft eines anderen Vereins, in dieselbe Mannschaft, in eine nicht angelegte oder in eine inaktive Mannschaft ist nicht möglich. Ein inaktiver Spieler kann nicht gewechselt werden. |
| AK-15 | In B sind Name, Jahrgang, starker Fuß, Leistungsstufe und Foto vorhanden; Positionen mit gleichem Namen sind übernommen; A-Notizen sind in B nicht sichtbar. |
| AK-16 | Durch den Wechsel startet keine an das Ausscheiden geknüpfte Löschfrist (Foto, Notizen, Stammdaten). |
| AK-17 | Die Wiederherstellung eines A-Backups aus der Zeit vor dem Wechsel holt Lena nicht nach A zurück. Wechsel und Protokoll sind im Backup enthalten. |
| AK-18 | Sobald E22 verfügbar ist: A und B erhalten je eine Meldung, ein Sammelwechsel je Mannschaft eine Sammelmeldung, der Auslöser keine; für die automatischen Folgen aus R-05 gibt es keine eigene Meldung. |
| AK-19 | Der gesamte Ablauf (Auswahl, Bestätigung, Ergebnis) ist auf dem iPhone in Hell- und Dunkelmodus bedienbar und enthält keine sportartspezifischen Begriffe. |
| AK-20 | Nach dem Wechsel kann der A-Trainer für ein A-Training vor dem Wechselzeitpunkt Lenas Anwesenheit nachtragen oder eine Karte stornieren; für A-Termine danach ist das nicht möglich. |

## 6. Grobe Folgenabschätzung

Einschätzung aus Dokumenten und Code, keine technische Lösung. Aufwand: klein / mittel / groß.

| Bereich | Was betroffen ist | Aufwand |
|---|---|---|
| Datenmodell | Zugehörigkeitszeiträume und Wechselprotokoll neu; die heutige Schutzregel gegen Teamwechsel muss durch einen kontrollierten Wechselweg ersetzt werden. Kern der Idee. | groß |
| Berechtigungen | Heute sieht eine Mannschaft alle Daten ihrer aktuellen Spieler. Künftig muss die Sicht zeitlich begrenzt sein (A nur A-Zeit, B nur B-Zeit), auch serverseitig. Sicherheitskritisch, braucht Positiv-/Negativtests. | groß |
| Statistik und Kaderempfehlung (E05) | Eintrittsregel auf Zeiträume umstellen; Liste „Inaktive Spieler“ mit Wechselvermerk; Empfehlung in B ab Wechselzeitpunkt. | mittel |
| Sperren und Karten (E05) | Inhaltlich keine Änderung der Sperrlogik; neu sind der Hinweis in B und das Wiederaufleben bei Rückkehr. Serverfunktionen, die „Spieler gehört zur Mannschaft“ prüfen, müssen für gewechselte Spieler angepasst werden, damit Korrekturen der A-Zeit möglich bleiben (E-17). | mittel |
| Termine und Vormerkungen (E23) | Automatische Umwandlung von Zusagen/Rückmeldungen und Entfernen von Nominierungen; dabei laufen bestehende Sperren- und Vormerkungs-Automatiken mit. Neuer Vormerkungsstatus „durch Wechsel beendet“ – als Teil der neuen Idee, E23 bleibt abgeschlossen. | mittel |
| Oberfläche | Wechsel-Dialog (einzeln und gesammelt) im Vereinsbereich, Folgen-Bestätigung, Vermerke in beiden Mannschaften, Sperrhinweis. Abstimmung mit dem Design-System (E10) nötig. | mittel |
| Backup/Wiederherstellung (AP-BR02) | Neue Daten ins Backup; Regel „Wiederherstellung ändert keine Zugehörigkeit“ absichern. | mittel |
| Benachrichtigungen (E22) | Zwei Meldungsarten plus Sammelmeldung, sobald E22 verfügbar. | klein |
| Datenschutz (D07) | Klarstellender Satz in der Löschfristenmatrix – erledigt am 13.12.2026 (Zusatzregel 9). Bei der technischen Umsetzung der Löschfristen muss der Fristauslöser „Ausscheiden“ Mannschaftswechsel im Verein ausnehmen. | klein |

**Gesamteindruck:** groß. Mindestens so umfangreich wie E23, eher größer, weil Datenmodell und Berechtigungen im Kern betroffen sind. Umsetzung in mehreren einzeln freizugebenden Paketen.

**Risikoarmer erster Schritt (Vorschlag):** Zugehörigkeitszeiträume einführen, ohne schon einen Wechsel zu ermöglichen. Jeder bestehende Spieler erhält genau einen Zeitraum ab seinem heutigen Eintrittsdatum; Statistik und Empfehlung rechnen danach mit diesem Zeitraum. Für Nutzer ändert sich nichts Sichtbares, die Schutzregel gegen Teamwechsel bleibt bestehen. Der Schritt schafft die Grundlage für den Wechsel und später für E04.

**Mögliche Paketfolge:** (1) Zugehörigkeitszeiträume ohne sichtbare Änderung · (2) Wechselvorgang am Server mit Rechten, Folgen und Protokoll · (3) Oberfläche Einzel- und Sammelwechsel · (4) Backup/Wiederherstellung · (5) Benachrichtigungen mit E22.

## 7. Abhängigkeiten (vorläufig)

- **E04 (Saisonverwaltung und Saisonübergänge):** Ein Wechsel zu einem geplanten Stichtag gehört zu E04, das denselben Mechanismus nutzen soll (E-05, E-16).
- **E05 / E23:** Wechselregeln müssen zu „Sperren an ursprüngliche Mannschaft und Saison gebunden“ und zur Mannschaftsgleichheit der Vormerkungen passen.
- **E17:** Aushilfe ohne Wechsel ist abgegrenzt (E-16).
- **E22 (Benachrichtigungen):** Meldungen gemäß E-14; der Wechsel wartet nicht auf E22. AK-10 aus E22 gilt bereits.
- **E10 (Design-System):** Oberfläche des Wechsels nach Design-System.
- **AP-BR02:** Backup und Wiederherstellung gemäß E-15.
- **D07 (Löschfristen):** Klarstellung gemäß E-13, ergänzt am 13.12.2026 als Zusatzregel 9.

Diese Abhängigkeiten ändern nicht den Status der genannten Epics.

## 8. Noch offen

- Epic-ID E24 am 13.12.2026 durch den Product Owner vergeben.
- Regeln, Akzeptanzkriterien und Folgenabschätzung sind fachlich abgestimmt (13.12.2026); technische Lösung, SQL und Wireframes sind nicht Bestandteil und benötigen eine eigene Freigabe.
