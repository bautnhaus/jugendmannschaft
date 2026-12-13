# Idee: Spielerwechsel zwischen Mannschaften innerhalb eines Vereins – fachliche Spezifikation

- **Themenbereich:** Vereins- und Mannschaftsverwaltung
- **Status:** Idee – in fachlicher Konkretisierung (keine Epic-ID; „E24“ ist nicht beschlossen)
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
6. Löschfristen (D07) beginnen mit dem „Ende der Vereins-/Teamzugehörigkeit“. Ein Wechsel innerhalb des Vereins muss ausdrücklich davon abgegrenzt werden.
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
| E-13 | Datenschutz und Löschfristen | Ein Wechsel innerhalb des Vereins ist kein Ausscheiden; die an das Ausscheiden geknüpften Fristen (Foto, Notizen, Stammdaten) starten nicht. Für die Daten der bisherigen Mannschaft laufen die normalen Fristen weiter (z. B. Anwesenheit 2 Jahre nach Saisonende). Für die bei der bisherigen Mannschaft verbleibenden Notizen läuft die Frist „12 Monate seit letzter Aktualisierung“ normal weiter. D07 erhält später einen klarstellenden Satz. |

## 4. Abhängigkeiten (vorläufig)

- **E04 (Saisonverwaltung und Saisonübergänge):** Ein Wechsel zu einem geplanten späteren Stichtag gehört zum Saisonübergang (E-05).
- **E05 / E23:** Wechselregeln müssen zu „Sperren an ursprüngliche Mannschaft und Saison gebunden“ und zur Mannschaftsgleichheit der Vormerkungen passen.
- **E22 (Benachrichtigungen):** Information der Trainer über einen Wechsel (noch zu klären); AK-10 gilt bereits.
- **D07 (Löschfristen):** Klarstellung gemäß E-13.

Diese Abhängigkeiten ändern nicht den Status der genannten Epics.

## 5. Noch offen

- Benachrichtigungen (E22) beim Wechsel.
- Backup/Wiederherstellung (AP-BR02): Verhalten bei Backups aus der Zeit vor einem Wechsel.
- Abgrenzung zu E04 und E17 abschließend formulieren.
- Regeln und Akzeptanzkriterien.
- Grobe Folgenabschätzung und möglicher risikoarmer erster Schritt.
