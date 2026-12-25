# E04 – Saisonverwaltung und Saisonübergänge – fachliche Spezifikation

- **Themenbereich:** Vereins- und Mannschaftsverwaltung
- **Epic:** E04 (eigenständiges Epic, siehe `docs/BACKLOG_STRUKTUR_UND_THEMENBEREICHE.md`)
- **Status:** Entscheidungen abgestimmt (20.12.2026); Regeln, Akzeptanzkriterien und Folgenabschätzung als Entwurf zur Abstimmung
- **Grenzen:** nur Fachspezifikation. Kein Code, keine Datenbankänderung, kein Wireframe. Die Folgenabschätzung ist keine technische Lösung.
- **Vorbild:** E24 (`docs/IDEE_MANNSCHAFTSWECHSEL_SPEZIFIKATION.md`)

## 0. Ziel

Ein Verein soll Saisons mit festen Zeiträumen verwalten und den Übergang von einer Saison zur nächsten kontrolliert durchführen können: Folgesaison vorbereiten, Termine im Voraus planen, Spieler zum Stichtag in andere Mannschaften übertragen und die alte Saison bewusst abschließen. Jeder Termin gehört dabei zuverlässig zu genau einer Saison; das ist auch Voraussetzung für die Löschfristen (D07, E21). Produktprinzip: Die App empfiehlt, der Mensch entscheidet. KADAssist bleibt sportartneutral und iPhone-first.

## 1. Ausgangslage (Abgleich 20.12.2026)

Quellen: Repository `develop` (`index.html`, Migrationen, Dokumentation) und eine freigegebene, nur lesende Abfrage in DEV (DB-READ-2026-12-20, Funktionstexte, Indizes und Trigger zu `seasons`, `trainings`, `matchdays`). Keine Änderung.

### 1.1 Wie Saisons heute funktionieren

| Thema | Heutiges Verhalten |
|---|---|
| Zugehörigkeit | Eine Saison gehört zu **einer Mannschaft** (`seasons.team_id`), nicht zum Verein. |
| Anlegen | Nur über das Feld „Saison (optional)“ beim Anlegen einer Mannschaft (`admin_create_team`). Gespeichert werden nur Name und „aktiv“; **Start- und Enddatum bleiben leer**. Ein eigenes Saison-Menü gibt es nicht. |
| Ändern | Über „Mannschaft bearbeiten“ (`admin_update_team_details`, Vereinsadmin/Superadmin): Ist eine aktive Saison vorhanden, wird sie bei neuem Namen nur **umbenannt** (die ganze bisherige Historie trägt dann den neuen Namen). Ohne aktive Saison wird eine neue angelegt (ohne Daten). Ein **leeres Feld setzt die Saison auf inaktiv**, ohne dass Sperren verfallen und ohne Protokoll. |
| Aktive Saison | Die App nimmt „die erste aktive Saison der Mannschaft“. Die Datenbank verhindert nicht, dass mehrere Saisons aktiv sind; eindeutig ist nur der Name je Mannschaft. |
| Saisonabschluss | E05 Paket 7 (`close_team_season`, in PROD): schließt genau eine aktive Saison einer Mannschaft, lässt deren offene Sperren ablaufen und protokolliert in `team_season_closure_audit`. Legt keine Folgesaison an. **Erlaubt nur Mannschaftsadmin und Superadmin im Mannschaftskontext, nicht Vereinsadmin.** In der App gibt es **keinen Knopf** dafür. Löst keine Benachrichtigung aus (E22 R7). |
| Zuordnung von Terminen | Trainings, Serientermine und Spieltage erhalten die **beim Anlegen aktive Saison**, unabhängig vom Datum des Termins. Ohne aktive Saison bleibt die Saison leer. Es gibt keine Automatik in der Datenbank, die das nachholt. |

### 1.2 Was an der Saison hängt

| Hängt an der Saison | Hängt nicht an der Saison |
|---|---|
| Karten, Sterne, Sperren, Sperrausnahmen, vorzeitiger Sperrausgleich (E05); gelbes Kartenkonto beginnt je Saison neu | Trainingsquote, Einsätze, Kaderempfehlung (zählen über die gesamte Zugehörigkeit, seit E24 über Zugehörigkeitszeiträume) |
| Ereignisübersicht (zählt je Saison) | Spielerliste, Positionen, Trainingsserien |
| Löschfristen D07 (Fristbeginn Saisonende, `seasons.end_date`) | Spielform je Spieltag (`game_type`); Altersklasse nur als Freitext „Jahrgänge“ an der Mannschaft |
| Backup-Bereich „Saison & Historie“ (`seasons`, `team_season_closure_audit`) | Sportart (gibt es in der App nicht) |

### 1.3 Befunde

1. Saisons haben in der App keine Daten. Seit dem E21-Trockenlauf (L2) gilt: Eine Saison ohne Enddatum wird nie fällig, Termine ohne Saison zählen nur als „unklar“. **Ohne E04 können die saisonbezogenen Löschfristen (E21 L5) praktisch nicht greifen.**
2. Bestand laut E21-Zählung L0 (19.12.2026): **PROD** 1 Saison (mit Enddatum), 5 Trainings und 1 Spieltag ohne Saison. **DEV** 5 Saisons, davon 2 ohne Enddatum (26 Trainings hängen daran), 4 Spieltage ohne Saison.
3. Das Umbenennen in „Mannschaft bearbeiten“ ist für einen Saisonwechsel ungeeignet: Es erzeugt keine neue Saison, sondern benennt die alte samt Historie um.
4. Das Leeren des Saisonfelds umgeht den kontrollierten Abschluss aus E05 Paket 7.
5. Ein E24-Wechsel wirkt sofort; intern sieht der Wechselweg bereits einen Zeitpunkt vor, nutzt aber immer „jetzt“. Ein Wechsel legt in der Zielmannschaft einen neuen Spielereintrag an (E24 T-04, Variante B).
6. Mannschaften lassen sich umbenennen und deaktivieren (`remove_team` setzt nur „inaktiv“, Daten bleiben).

## 2. Anwendungsfälle (bestätigt 20.12.2026)

### A1 – Normaler Saisonwechsel des Vereins
Der Verein legt im Frühjahr die Saison 2027/2028 (01.07.–30.06.) an. Trainer planen bereits Termine für Juli. Ab dem 01.07. läuft automatisch die neue Saison. Der Vereinsadmin schließt 2026/2027 für alle Mannschaften bewusst ab; offene Sperren verfallen, die Historie bleibt.

### A2 – Aufrücken eines Jahrgangs mit Aufteilung
Zum Saisonbeginn rückt der Jahrgang 2018 aus „F1“ und „F2“ in „E1“ und „E2“ auf. Existiert eine Zielmannschaft noch nicht, wird sie **vorher angelegt** (wie E24 E-10). Der Vereinsadmin plant die Wechsel zum Stichtag; sie werden über den E24-Mechanismus wirksam.

### A3 – Mannschaft endet oder entsteht zur neuen Saison
„B-Jugend II“ wird nicht mehr gemeldet: Spieler wechseln in andere Mannschaften oder scheiden aus, die Mannschaft wird stillgelegt. Gleichzeitig entsteht eine neue „G-Jugend“.

### A4 – Termine über die Saisongrenze
Eine Trainingsserie reicht über das Saisonende hinaus, oder ein Spieltag wird auf einen Tag nach Saisonende verschoben. Die App ordnet den Termin der Saison zu, in die sein Datum fällt, oder erklärt, warum er nicht angelegt werden kann.

### A5 – Altbestand überführen
Heute hat jede Mannschaft eigene Saisons, teils ohne Daten; einzelne Termine haben keine Saison. Dieser Bestand wird einmalig in die Vereinssaisons überführt. Das ist zugleich die Brücke zu E21 L5.

## 3. Entscheidungen

Alle Entscheidungen vom Product Owner am 20.12.2026.

| ID | Frage | Entscheidung |
|---|---|---|
| E-01 | Saison je Mannschaft oder je Verein | **Je Verein.** Start und Ende legt der Verein frei fest; kein fester Zeitraum (sportartneutral). |
| E-02 | Termine außerhalb einer Saison | Trainings und Spieltage können nur angelegt werden, wenn ihr Datum in einer Saison liegt. Sonst lehnt die App mit verständlichem Hinweis ab. |
| E-03 | Planung im Voraus | Termine dürfen in jeder bereits angelegten Saison liegen (laufend oder kommend). Die Saison eines Termins ergibt sich aus seinem Datum. |
| E-04 | Mehrsparten-Vereine | Erste Version: eine Saison je Verein. Saisons je Sportart/Abteilung sind eine spätere, eigene Erweiterung. |
| E-05 | Wer verwaltet Saisons | Vereinsadmin und Superadmin im Vereinskontext legen Saisons an, ändern sie, schließen sie ab und planen Wechsel. Trainer und Mannschaftsadmins sehen die Saison, ändern sie nicht. |
| E-06 | Übergang alte → neue Saison | Welche Saison **läuft**, ergibt sich automatisch aus dem heutigen Datum. Der **Abschluss** der alten Saison ist ein bewusster Schritt des Vereinsadmins für den ganzen Verein, mit Vorschau der Folgen. Ab Saisonende erinnert die App daran. |
| E-07 | Überschneidung und Lücken | Saisons eines Vereins dürfen sich nicht überschneiden. Lücken (z. B. Sommerpause) sind erlaubt, die App weist darauf hin; in einer Lücke können keine Termine angelegt werden. Beim Anlegen schlägt die App als Start den Tag nach dem Ende der vorigen Saison und eine Dauer von einem Jahr vor. |
| E-08 | Wechsel zum Saisonbeginn (A2) | Der Vereinsadmin erfasst vorab eine **Saisonplanung** (welcher Spieler ab welcher Saison in welche Mannschaft). Vorher ist nichts wirksam. Ab Saisonbeginn erinnert die App; per Bestätigung werden alle geplanten Wechsel als ein Sammelvorgang über den E24-Mechanismus durchgeführt, mit Vorschau der Folgen. Der normale E24-Wechsel bleibt jederzeit möglich. |
| E-09 | Aufrücken: umbenennen oder neu anlegen | Beides ist erlaubt. Bleibt das Team zusammen, wird es umbenannt; wird es aufgeteilt, wird eine Mannschaft neu angelegt (vorher, siehe A2) und Spieler wechseln. Name und Jahrgänge einer Mannschaft werden **je Saison** festgehalten, damit die Historie den damaligen Namen zeigt. |
| E-10 | Trainer und Rollen | Der Saisonwechsel ändert keine Rollen. Trainerwechsel laufen wie heute über die Mitglieder- und Rollenverwaltung. Die Abschluss-Vorschau weist auf Mannschaften ohne Trainer hin. |
| E-11 | Mannschaft stilllegen (A3) | Nur ohne aktive Spieler. Vorher werden alle Spieler gewechselt oder deaktiviert; die App zeigt, wer noch aktiv ist. |
| E-12 | Zeitpunkt des Abschlusses, offene Dinge | Abschluss frühestens am Tag nach Saisonende. Die Vorschau zeigt noch als „geplant“ markierte Spieltage der alten Saison und die verfallenden offenen Sperren. Sie blockieren nicht; die App empfiehlt, die Spieltage vorher zu erledigen. |
| E-13 | Korrekturen nach Abschluss | Anwesenheit, Rückmeldungen und Einsätze bleiben korrigierbar. Karten, Sterne und Sperren der abgeschlossenen Saison sind gesperrt. |
| E-14 | Abschluss rückgängig machen | Nicht in der ersten Version. Schutz durch Vorschau, Bestätigung und frühesten Zeitpunkt (E-12). |
| E-15 | Statistik und Kaderempfehlung | Die Kaderempfehlung bleibt saisonunabhängig (8-Wochen-Zeitraum läuft über die Saisongrenze). Die Statistik zeigt standardmäßig die laufende Saison; frühere Saisons sind auswählbar. Karten und Sperren beginnen wie bisher je Saison neu. |
| E-16 | Saisondaten ändern | Start und Ende sind bis zum Abschluss änderbar, solange alle Termine der Saison darin bleiben und sich nichts überschneidet. Nach dem Abschluss sind sie fest. |
| E-17 | Serien und Verschieben über die Saisongrenze (A4) | Eine Serie legt alle Termine an, die in eine angelegte Saison fallen, jeweils in der passenden Saison; Termine in keiner Saison werden nicht angelegt und mit Anzahl gemeldet. Verschieben nur innerhalb der Saison; über die Grenze: absagen und neu anlegen. |
| E-18 | Altbestand überführen (A5) | Einmalig je Verein: Der Vereinsadmin legt die Vereinssaison(s) mit Daten an, die App schlägt sie aus den vorhandenen Terminen vor. Danach werden alle Termine nach Datum zugeordnet, auch die bisher ohne Saison. Termine, die in keine Saison fallen, werden angezeigt; der Vereinsadmin legt dafür eine frühere Saison an. Bis zur Überführung arbeitet die App wie heute. |
| E-19 | Altersklasse und Spielform (E06) | Nicht Teil von E04. „Jahrgänge“ bleibt Freitext an der Mannschaft und wird je Saison festgehalten (E-09). Spielformen je Altersklasse bleiben ein späteres Thema für E06. |
| E-20 | Hinweise und Benachrichtigungen (E22) | Erste Version: nur Hinweise im Vereinsbereich für den Vereinsadmin („Saison endet in 30 Tagen, Folgesaison fehlt“, „Saison beendet, Abschluss offen“, „geplante Wechsel ausstehend“). Keine neuen E22-Benachrichtigungen; für Wechsel gelten die vorhandenen E24-Meldungen; der Abschluss bleibt ohne Meldung (E22 R7). |
| E-21 | Backup und Wiederherstellung (AP-BR02) | Vereinssaisons und Saisonplanung gehören zum Verein. Das Mannschafts-Backup enthält weiter die Saisonzuordnung der Termine. Eine Wiederherstellung legt keine Vereinssaison an und ändert keine; Termine, deren Saison im Verein nicht existiert, werden nicht wiederhergestellt (mit Hinweis). Abgeschlossene Saisons bleiben abgeschlossen. |
| E-22 | Protokoll | Saisonabschluss und Ausführung der Saisonplanung werden unveränderbar protokolliert: wer, wann, welche Saison, wie viele Sperren verfallen, welche Wechsel daraus entstanden (Muster wie E05/E24). |

## 4. Regeln

Die Regeln fassen die Entscheidungen verbindlich zusammen. „Laufende Saison“ ist die Saison des Vereins, deren Zeitraum das heutige Datum enthält.

| ID | Regel | Grundlage |
|---|---|---|
| R-01 | Eine Saison gehört zu einem Verein und hat Name, Start- und Enddatum (Start ≤ Ende). Der Name ist im Verein eindeutig. Saisons eines Vereins überschneiden sich nicht. | E-01, E-07 |
| R-02 | Es gibt höchstens eine laufende Saison je Verein. Sie ergibt sich allein aus dem Datum; liegt heute in einer Lücke, gibt es keine laufende Saison (Hinweis an den Vereinsadmin). | E-06, E-07 |
| R-03 | Jedes Training und jeder Spieltag gehört zu genau einer Saison, nämlich der, in deren Zeitraum sein Datum liegt. Ohne passende Saison kann er nicht angelegt werden. Die Prüfung erfolgt serverseitig. | E-02, E-03 |
| R-04 | In einer abgeschlossenen Saison können keine Termine angelegt werden. | E-12, E-13 (Folgerung) |
| R-05 | Eine Trainingsserie legt nur Termine in angelegten, nicht abgeschlossenen Saisons an, jeweils in der passenden Saison; übrige Termine werden nicht angelegt und mit Anzahl gemeldet. Ein Termin kann nur innerhalb seiner Saison verschoben werden. | E-17 |
| R-06 | Saisons anlegen, ändern, abschließen und Wechsel planen dürfen nur Vereinsadmins des Vereins und Superadmins im Vereinskontext; Prüfung serverseitig. Trainer und Mannschaftsadmins sehen Saisons, ändern sie nicht. | E-05 |
| R-07 | Start und Ende sind bis zum Abschluss änderbar, wenn danach alle Termine der Saison weiter darin liegen und R-01 erfüllt bleibt. Nach dem Abschluss sind sie unveränderlich. | E-16 |
| R-08 | Die Saison wird nicht mehr über die Mannschaftsformulare gepflegt. Das Feld „Saison“ bleibt zur Vollständigkeit sichtbar und zeigt die laufende Saison des Vereins, ist dort aber nicht mehr änderbar (heute: Umbenennen der aktiven Saison, Leeren = Beenden ohne Abschluss). Gibt es keine laufende Saison, zeigt es das an. | Befunde 3, 4; E-05, E-06; PO 20.12.2026 |
| R-09 | Der Abschluss ist frühestens am Tag nach Saisonende möglich und gilt für alle Mannschaften des Vereins in einem Vorgang, der ganz oder gar nicht gelingt. | E-06, E-12 |
| R-10 | Vor dem Abschluss zeigt die App je Mannschaft: verfallende offene Sperren, noch als „geplant“ markierte Spieltage, fehlende Trainer, ausstehende geplante Wechsel. Ohne Bestätigung ändert sich nichts. | E-06, E-10, E-12 |
| R-11 | Folgen des Abschlusses: offene Sperren der Saison verfallen („Saison beendet“), das gelbe Kartenkonto beginnt in der neuen Saison neu (bestehende E05-Regel), Name und Jahrgänge jeder Mannschaft werden für diese Saison festgehalten. Historie bleibt vollständig. | E-06, E-09, E05 |
| R-12 | Nach dem Abschluss bleiben Anwesenheit, Rückmeldungen und Einsätze der Saison korrigierbar; Karten, Sterne, Sperren, Sperrausnahmen und vorzeitiger Sperrausgleich der Saison sind gesperrt. | E-13 |
| R-13 | Ein Abschluss kann nicht rückgängig gemacht werden. | E-14 |
| R-14 | Die Saisonplanung ordnet einzelnen aktiven Spielern für eine kommende Saison eine Zielmannschaft desselben Vereins zu. Die Zielmannschaft muss angelegt und aktiv sein. Die Planung ändert nichts, bis sie ausgeführt wird. | E-08, A2, E24 E-10/E-19 |
| R-15 | Die Ausführung der Saisonplanung ist ab Saisonbeginn möglich, braucht Bestätigung nach Vorschau und überträgt alle geplanten Spieler in einem Vorgang, ganz oder gar nicht. Für jeden Wechsel gelten die E24-Regeln (Folgen, Rechte, Protokoll, Meldungen). Nicht mehr ausführbare Einträge (z. B. Spieler inzwischen ausgeschieden) zeigt die Vorschau; sie werden vorher bereinigt. | E-08, E24 R-05 bis R-16 |
| R-16 | Mannschaften dürfen umbenannt oder neu angelegt werden. Ein Umbenennen ändert die festgehaltenen Namen abgeschlossener Saisons nicht. | E-09 |
| R-17 | Der Saisonwechsel ändert keine Rollen. | E-10 |
| R-18 | Eine Mannschaft kann nur stillgelegt werden, wenn sie keine aktiven Spieler hat. | E-11 |
| R-19 | Die Kaderempfehlung rechnet saisonunabhängig. Die Statistik zeigt standardmäßig die laufende Saison; frühere Saisons sind auswählbar. Karten und Sperren zählen je Saison. | E-15 |
| R-20 | Der Altbestand wird einmalig je Verein überführt (E-18). Bis dahin gilt das heutige Verhalten; danach gelten R-01 bis R-19. Nach der Überführung hat jeder Termin des Vereins eine Saison mit Start- und Enddatum, oder er ist ausdrücklich als „ohne passende Saison“ angezeigt. | E-18, D07 Zusatzregel 1 |
| R-21 | Hinweise im Vereinsbereich gemäß E-20; keine neuen E22-Benachrichtigungen; der Abschluss erzeugt keine Meldung. | E-20, E22 R7 |
| R-22 | Eine Wiederherstellung legt keine Vereinssaison an und ändert keine; Termine, deren Saison im Verein fehlt, werden nicht wiederhergestellt (mit Hinweis); abgeschlossene Saisons bleiben abgeschlossen. | E-21 |
| R-23 | Abschluss und Ausführung der Saisonplanung werden unveränderbar protokolliert. | E-22 |
| R-24 | Das Saisonende ist Fristbeginn der saisonbezogenen Löschfristen (D07). E04 ändert keine Frist. | D07 Zusatzregel 1, E-16 |

## 5. Akzeptanzkriterien

Beispiel: Verein „SV Muster“ mit Saison 2026/2027 (01.07.2026–30.06.2027) und Mannschaften F1, F2, E1.

| ID | Kriterium |
|---|---|
| AK-01 | Der Vereinsadmin legt 2027/2028 an; die App schlägt 01.07.2027–30.06.2028 vor. Eine Saison ab 15.06.2027 (Überschneidung) oder mit Ende vor Start wird abgelehnt. |
| AK-02 | Trainer und Mannschaftsadmins können keine Saison anlegen, ändern, abschließen oder Wechsel planen, auch nicht durch direkten Serveraufruf. Ein Vereinsadmin eines anderen Vereins kann es nicht; ein Superadmin nur im Vereinskontext. |
| AK-03 | Ein im Juni 2027 angelegtes Training am 10.07.2027 gehört zu 2027/2028. Ein Training am 10.07.2028 (keine Saison) wird mit verständlichem Hinweis abgelehnt, auch bei direktem Serveraufruf. |
| AK-04 | Eine Serie 01.06.–31.08.2027 legt bei vorhandener 2027/2028 alle Termine an (Juni in 2026/2027, Juli/August in 2027/2028). Ohne 2027/2028 werden nur die Juni-Termine angelegt, und die App meldet die Anzahl der nicht angelegten. |
| AK-05 | Ein Spieltag am 26.06.2027 lässt sich auf den 29.06.2027 verschieben, nicht aber auf den 03.07.2027; die App erklärt „absagen und neu anlegen“. |
| AK-06 | Am 01.07.2027 zeigt die App ohne Zutun 2027/2028 als laufende Saison für alle Mannschaften. Eine neue gelbe Karte gehört zu 2027/2028; das gelbe Konto startet dort bei null. |
| AK-07 | Vor dem 01.07.2027 ist der Abschluss von 2026/2027 nicht möglich. Ab dem 01.07.2027 sieht der Vereinsadmin den Hinweis „Saison beendet, Abschluss offen“; ab dem 31.05.2027 ohne angelegte Folgesaison den Hinweis „Folgesaison fehlt“. |
| AK-08 | Die Vorschau zeigt je Mannschaft die verfallenden Sperren, noch geplante Spieltage, Mannschaften ohne Trainer und ausstehende geplante Wechsel. Bei „Abbrechen“ ändert sich nichts. |
| AK-09 | Nach Bestätigung sind alle Mannschaften für 2026/2027 abgeschlossen; offene Sperren stehen auf „Saison beendet“; die Historie ist unverändert sichtbar; ein unveränderbarer Protokolleintrag existiert. Schlägt der Abschluss für eine Mannschaft fehl, ist keine abgeschlossen. |
| AK-10 | Nach dem Abschluss kann der Trainer die Anwesenheit eines Trainings vom Mai 2027 nachtragen, aber keine Karte aus 2026/2027 stornieren und kein Training im Mai 2027 neu anlegen. |
| AK-11 | Vor dem Abschluss wird eine Änderung des Saisonendes abgelehnt, durch die ein vorhandener Termin aus der Saison fiele. Nach dem Abschluss sind Start und Ende nicht mehr änderbar; ein Rückgängig gibt es nicht. |
| AK-12 | Im Mai 2027 plant der Vereinsadmin 9 Spieler aus F1 und F2 nach E1. Bis zur Ausführung bleiben alle in F1/F2. Ab dem 01.07.2027 erscheint „geplante Wechsel ausstehend“; die Ausführung überträgt alle 9 in einem Vorgang mit E24-Vorschau; schlägt einer fehl, wird keiner gewechselt. Eine Planung in eine nicht angelegte oder stillgelegte Mannschaft ist nicht möglich. |
| AK-13 | Wird F2 nach dem Abschluss von 2026/2027 in „E2“ umbenannt, zeigt die Historie für 2026/2027 weiter „F2“ und für 2027/2028 „E2“. Die Trainer von F2 sind weiter Trainer von E2. |
| AK-14 | Das Stilllegen einer Mannschaft mit aktiven Spielern wird abgelehnt; die App zeigt die aktiven Spieler. |
| AK-15 | Die Spielerkarte zeigt standardmäßig die Trainingsquote der laufenden Saison; 2026/2027 ist auswählbar. Die Kaderempfehlung am 05.07.2027 berücksichtigt Trainings aus dem Juni 2027. |
| AK-16 | Vor der Überführung des Altbestands verhält sich die App wie heute. Nach der Überführung hat jedes Training und jeder Spieltag des Vereins eine Saison mit Start und Ende; Termine ohne passende Saison werden angezeigt und nicht stillschweigend zugeordnet. |
| AK-17 | Die Mannschaftsformulare zeigen im Feld „Saison“ die laufende Saison des Vereins (z. B. „2026/2027“) bzw. „keine laufende Saison“, nur zur Ansicht; eine Saison lässt sich dort weder anlegen, umbenennen noch beenden. |
| AK-18 | Eine Wiederherstellung legt keine Saison an und ändert keine; ein Termin, dessen Saison fehlt, wird nicht wiederhergestellt und gemeldet; eine abgeschlossene Saison bleibt abgeschlossen. |
| AK-19 | Der Abschluss erzeugt keine E22-Benachrichtigung; die Ausführung der Saisonplanung erzeugt die E24-Sammelmeldungen je Mannschaft, der Auslöser erhält keine. |
| AK-20 | Saisonverwaltung, Abschluss, Planung und Hinweise sind auf dem iPhone in Hell- und Dunkelmodus bedienbar und enthalten keine sportartspezifischen Begriffe. |

## 6. Grobe Folgenabschätzung

Einschätzung aus Dokumenten und Code, keine technische Lösung. Aufwand: klein / mittel / groß.

| Bereich | Was betroffen ist | Aufwand |
|---|---|---|
| Datenmodell | Saison wechselt von der Mannschaft zum Verein, mit Pflicht-Start/-Ende und Überschneidungsverbot. Heute verweisen Trainings, Spieltage und die E05-Historie (Karten, Sperren, Ausnahmen, Sperrausgleich, Saisonabschluss-Protokoll) auf Saisons je Mannschaft. Neu: Name/Jahrgänge je Saison, Saisonplanung, Abschlussprotokoll je Verein. Kern des Epics; die Überführung bestehender Verweise muss verlustfrei sein. | groß |
| Termin-Zuordnung | Anlegen, Serien, Nachtragen und Verschieben von Trainings und Spieltagen bestimmen die Saison künftig aus dem Datum und prüfen serverseitig (heute: aktive Saison aus der App, leer erlaubt). Mehrere Schreibwege in `index.html`. | mittel |
| E05 Sperren und Karten (abgeschlossen) | Mehrere E05-Serverfunktionen ermitteln „die aktive Saison“ über das Merkmal `is_active` (u. a. Pakete 3, 7, 8, 10). Künftig ergibt sich die laufende Saison aus dem Datum, der Abschluss ist getrennt davon. Vereinsweiter Abschluss statt `close_team_season`; Sperre von Karten/Sternen/Sperren nach Abschluss. Inhaltlich keine neue Sperrlogik, aber sicherheitskritische Anpassung bestehender Funktionen mit Regressionstests. | groß |
| E24 Wechsel (abgeschlossen) | Saisonplanung als neue Vorstufe; Ausführung braucht einen Sammelwechsel **in mehrere Zielmannschaften** in einem Vorgang (E24 kennt heute nur eine Zielmannschaft je Vorgang). Wechsellogik selbst bleibt. | mittel |
| Berechtigungen | Saisonverwaltung nur Vereinsadmin/Superadmin; Lesen für Mannschaftsmitglieder. Positiv-/Negativtests am Server. | mittel |
| Statistik (E17-Bezug) | Spielerkarte und Statistik mit Saisonauswahl, Standard laufende Saison; Kaderempfehlung unverändert. | mittel |
| E21 / D07 | E04 liefert Saisonende und vollständige Zuordnung (R-20, R-24) und ist damit Voraussetzung für E21 L5. Stilllegen nur ohne aktive Spieler (R-18) klärt den offenen L1-Punkt „Mannschaft stillgelegt, Spieler aktiv“. Wiederherstellung muss mit E21 L3 (gelöschte Kennungen) zusammenpassen. | klein (für E04), hoch wichtig für E21 |
| Backup/Wiederherstellung (AP-BR02) | Bereich „Saison & Historie“ und die vorhandene Saison-Prüfung der Wiederherstellung arbeiten je Mannschaft; Regeln R-22 absichern. | mittel |
| Benachrichtigungen (E22) | Keine neuen Ereignisse; nur Hinweise im Vereinsbereich. | klein |
| Oberfläche | Saisonverwaltung im Vereinsbereich (Liste, Anlegen, Ändern, Hinweise), Abschluss mit Vorschau, Saisonplanung, Überführung Altbestand, Meldung bei Serien, Saisonauswahl in der Statistik, Saisonfeld im Mannschaftsformular nur zur Ansicht. Nach Design-System (E10). | groß |
| Altbestand | Einmalige Überführung je Verein; in PROD heute 1 Saison, 5 Trainings und 1 Spieltag ohne Saison. Klein an Menge, aber PROD-Datenänderung mit Sicherung und Rückweg. | mittel |

**Gesamteindruck:** groß, vergleichbar mit E24 oder größer, weil Datenmodell, abgeschlossene E05-Funktionen und mehrere Schreibwege betroffen sind. Umsetzung in mehreren einzeln freizugebenden Paketen.

**Risikoarmer erster Schritt (Vorschlag):** *Vereinssaison als Grundlage, ohne sichtbare Änderung.* Saisons des Vereins mit Pflicht-Start/-Ende und Überschneidungsverbot einführen; bestehende Mannschaftssaisons können ihnen zugeordnet werden (die Zuordnung selbst erfolgt mit der Überführung in Paket 3, Technikkonzept T-02); eine nur lesende Serverfunktion „Saison zu Datum“ entsteht. Technikkonzept: `docs/E04_TECHNIKKONZEPT_PAKET_1_VEREINSSAISON.md`. Die App liest und schreibt weiter wie heute; E05-Funktionen bleiben unverändert. Wie E24 Paket 1 schafft der Schritt die Grundlage, ohne Verhalten zu ändern, und lässt sich ohne Datenverlust zurücknehmen.

**Unabhängig vorziehbar (klein):** R-18 „Stilllegen nur ohne aktive Spieler“ (hilft auch E21).

**Mögliche Paketfolge:**
1. Vereinssaison als Grundlage, ohne sichtbare Änderung (s. o.).
2. Termin-Zuordnung nach Datum am Server und in der App (R-03 bis R-05); Saisonfeld in den Mannschaftsformularen nur noch anzeigen (R-08).
3. Saisonverwaltung im Vereinsbereich mit Hinweisen (R-01, R-02, R-06, R-07, R-21) und Überführung des Altbestands (R-20). Danach kann E21 L5 auf verlässliche Saisonenden bauen.
4. Laufende Saison nach Datum in den E05-Funktionen; vereinsweiter Abschluss mit Vorschau, Protokoll, Name je Saison und Sperre nach Abschluss (R-09 bis R-13, R-23). Technikkonzept: `docs/E04_TECHNIKKONZEPT_PAKET_4_ABSCHLUSS.md` (25.12.2026).
5. Saisonplanung und Ausführung über E24 (R-14, R-15).
6. Statistik mit Saisonauswahl (R-19).
7. Backup/Wiederherstellung (R-22).

## 7. Abhängigkeiten

Diese Abhängigkeiten ändern nicht den Status der genannten Epics.

- **E05 (abgeschlossen):** Der vorhandene Saisonabschluss (`close_team_season`) gilt je Mannschaft und nur für Mannschaftsadmins; E04 braucht einen vereinsweiten Abschluss durch den Vereinsadmin (E-05, E-06). Mehrere E05-Funktionen ermitteln die aktive Saison über `is_active` und müssen auf „laufende Saison nach Datum“ umgestellt werden. Die E05-Regel „Saisonwechsel: gelbes Konto zurücksetzen, offene Sperren auslaufen lassen, Historie bleibt“ gilt unverändert. E05 wird nicht geöffnet; die Anpassungen sind Teil von E04.
- **E23 (abgeschlossen):** Vormerkungen setzen Spieltage derselben Mannschaft und Saison voraus; deshalb kein Verschieben über die Saisongrenze (E-17).
- **E24 (abgeschlossen):** Wechsel zum Stichtag nutzen den E24-Mechanismus (E24 E-05, E-16); E04 ergänzt Saisonplanung und Sammelwechsel in mehrere Zielmannschaften. E24 wird nicht geöffnet.
- **E21 / D07:** E04 → E21: E04 liefert Saisonende und vollständige Saisonzuordnung (D07 Zusatzregel 1); E21 L5 (saisonbezogene Daten) hängt davon ab. R-18 klärt den in E21 L1 offenen Punkt „Mannschaft stillgelegt, Spieler aktiv“. E21 → E04: Saisondaten sind nach Abschluss unveränderlich, damit Fristen nicht unbemerkt verschoben werden (E-16); die Wiederherstellung (R-22) muss mit E21 L3 (keine Rückkehr gelöschter Daten) zusammenpassen. An E21 wird hier nichts geändert.
- **E22:** keine neuen Ereignisse; E22 R7 (Saisonabschluss ohne Meldung) gilt; E24-Meldungen bei Ausführung der Saisonplanung.
- **AP-BR02:** Regeln gemäß E-21; die vorhandene Saison-Prüfung der Wiederherstellung arbeitet je Mannschaft und ist anzupassen.
- **E06:** Altersklasse und Spielform je Saison sind nicht Teil von E04 (E-19).
- **E17:** Statistik je Saison (E-15) ist eine Grundlage für spätere saisonübergreifende Auswertungen.
- **E10:** Oberfläche nach Design-System.

## 8. Noch offen

- Abstimmung von Regeln (Abschnitt 4), Akzeptanzkriterien (Abschnitt 5) und Folgenabschätzung (Abschnitt 6) durch den Product Owner.
- Technische Lösung, SQL und Wireframes sind nicht Bestandteil und brauchen je Paket eine eigene Freigabe.
- Für später: Saisons je Sportart/Abteilung (E-04), Rückgängig eines Abschlusses (E-14), E22-Meldungen an Trainer (E-20), Altersklassen/Spielformen (E-19).
