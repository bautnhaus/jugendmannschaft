# E04 – Saisonverwaltung und Saisonübergänge – fachliche Spezifikation

- **Themenbereich:** Vereins- und Mannschaftsverwaltung
- **Epic:** E04 (eigenständiges Epic, siehe `docs/BACKLOG_STRUKTUR_UND_THEMENBEREICHE.md`)
- **Status:** in fachlicher Klärung (Entwurf, Stand 20.12.2026)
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

| ID | Frage | Entscheidung (20.12.2026) |
|---|---|---|
| E-01 | Saison je Mannschaft oder je Verein | **Je Verein.** Start und Ende legt der Verein frei fest; kein fester Zeitraum (sportartneutral). |
| E-02 | Termine außerhalb einer Saison | Trainings und Spieltage können nur angelegt werden, wenn ihr Datum in einer Saison liegt. Sonst lehnt die App mit verständlichem Hinweis ab. |
| E-03 | Planung im Voraus | Termine dürfen in jeder bereits angelegten Saison liegen (laufend oder kommend). Die Saison eines Termins ergibt sich aus seinem Datum. |
| E-04 | Mehrsparten-Vereine | Erste Version: eine Saison je Verein. Saisons je Sportart/Abteilung sind eine spätere, eigene Erweiterung. |
| E-05 | Wer verwaltet Saisons | Vereinsadmin und Superadmin im Vereinskontext legen Saisons an, ändern und schließen sie ab. Trainer und Mannschaftsadmins sehen die Saison, ändern sie nicht. |
| E-06 | Übergang alte → neue Saison | Welche Saison **läuft**, ergibt sich automatisch aus dem heutigen Datum. Der **Abschluss** der alten Saison ist ein bewusster Schritt des Vereinsadmins für den ganzen Verein, mit Vorschau der Folgen (z. B. „3 offene Sperren verfallen“). Ab Saisonende erinnert die App daran. |
| E-07 | Überschneidung und Lücken | Saisons eines Vereins dürfen sich nicht überschneiden. Lücken (z. B. Sommerpause) sind erlaubt, die App weist darauf hin; in einer Lücke können keine Termine angelegt werden. Beim Anlegen schlägt die App als Start den Tag nach dem Ende der vorigen Saison und eine Dauer von einem Jahr vor. |

## 4. Regeln

*Folgt nach Klärung der offenen Fragen.*

## 5. Akzeptanzkriterien

*Folgt.*

## 6. Grobe Folgenabschätzung und risikoarmer erster Schritt

*Folgt.*

## 7. Abhängigkeiten (vorläufig)

- **E05 (abgeschlossen):** Der vorhandene Saisonabschluss (`close_team_season`) gilt je Mannschaft und nur für Mannschaftsadmins. E04 braucht einen Abschluss für den ganzen Verein durch den Vereinsadmin (E-05, E-06). E05 wird dafür nicht geöffnet; die E05-Regel „Saisonwechsel: gelbes Konto zurücksetzen, offene Sperren auslaufen lassen, Historie bleibt“ gilt unverändert.
- **E24 (abgeschlossen):** Wechsel zum Stichtag (A2, A3) nutzen den E24-Mechanismus (E24 E-05, E-16). Der heutige Wechsel wirkt sofort; ein geplanter Wechsel ist eine Erweiterung in E04.
- **E21 / D07:** D07 Zusatzregel 1 verlangt einen zuverlässig gespeicherten Saisonbezug. E04 liefert Saisonende und Zuordnung jedes Termins (E-01 bis E-03, A5). E21 L5 hängt davon ab. Umgekehrt muss E04 die D07-Fristen beachten (z. B. kein nachträgliches Verschieben des Saisonendes, das Fristen ungewollt verkürzt). An E21 wird hier nichts geändert.
- **E22:** Ein Saisonabschluss löst nach E22 R7 keine Benachrichtigung aus; ob E04 eigene Meldungen braucht, ist offen.
- **AP-BR02:** Saisons und Saisonabschlüsse sind im Backup enthalten; Auswirkungen der Vereinssaison sind offen.
- **E06, E17:** offen (siehe Abschnitt 8).

## 8. Noch offen

- Jahrgangs-Aufrücken: geplanter Sammelwechsel zum Stichtag; Mannschaft umbenennen oder neu anlegen; Mannschaft stilllegen (A2, A3).
- Trainer und Rollen über den Saisonwechsel.
- Offene Termine, Nominierungen, Vormerkungen, Sperren und Verhaltensereignisse rund um den Stichtag.
- Statistik, Kaderempfehlung und Trainingsbeteiligung nach dem Wechsel.
- Rückgängigmachen eines Abschlusses; Korrektur von Saisondaten; Protokoll.
- Überführung des Altbestands (A5).
- Altersklasse und Spielform je Saison (E06); Benachrichtigungen (E22); Backup/Wiederherstellung (AP-BR02).
