# E21 / D07 – Paket L5: Saisonbezogene Daten löschen (Konzept)

- **Stand:** 21.12.2026
- **Status:** Konzept **entschieden am 21.12.2026** („Ich folge deiner Empfehlung“): L5-F0 bis L5-F6 wie vorgeschlagen. **L5 wird zurückgestellt**, zuerst L6a und L7 (L5-F0). Nichts umgesetzt, keine Datenbankabfrage. **Ergänzung 22.12.2026** (Entscheidung Product Owner: „Ich folge deiner Empfehlung“): L6a und L7 sind in PROD. L5 beginnt **erst, wenn E04 die Saisonzuordnung in der Datenbank erzwingt (nach E04 Paket 3)**. Vorher kommt der Zeitplan der Löschläufe (`docs/e21-loeschfristen/zeitplan/KONZEPT.md`).
- **Nachtrag 25.12.2026:** E04 Paket 3 ist abgeschlossen (einschließlich 3c; DB-DATA-2026-E04-3C-PROD-TV, DB-READ-2026-12-25-E04-19: in PROD keine Trainings und Spieltage ohne Saison). L5 ist damit **nicht mehr durch E04 blockiert**. Vor der Umsetzung mit dem Technikkonzept E04 Paket 4 (Saisonabschluss) abgleichen.
- **Nachtrag 27.12.2026:** Karten, Sterne und Sperren samt Protokollen haben jetzt eine eigene Frist von **3 Monaten** (K1–K5) und das eigene Paket **`docs/e21-loeschfristen/l5c/`**. Von L5c in diesem Konzept bleiben nur die Saisonabschluss-Protokolle (3 Jahre).
- **Grundlage:** D07 Zeilen „Trainingsanwesenheit und Rückmeldungen“ (2 Jahre nach Saisonende), „Spieltage, Verfügbarkeit und Nominierungen“ und „Tatsächliche Einsätze und sportliche Historie“ (je 3 Jahre nach Saisonende), Zusatzregeln 1, 5, 8 und 9; Entscheidung **T04** (löschen statt anonymisieren, einschließlich Namenskopien und Protokolle); **T05** (keine Rückkehr durch Wiederherstellung, L3). Bausteine aus L2/L4: Trockenlauf, `legal_holds`, `deleted_records`, echter Lauf nur mit den freigegebenen Zahlen.
- **Wichtig:** L5 löscht Vereinsdaten aus dem Sportbetrieb. Löschen ist nicht umkehrbar.

## 1. Wann wird L5 überhaupt wirksam?

Die Fristen beginnen erst mit dem **Ende einer Saison**. In PROD gibt es eine Saison (2026/2027, laut Release-Protokoll E05). Endet sie Mitte 2027, sind die ersten Trainingsdaten frühestens **Mitte 2029** fällig, Spieltage und Historie frühestens **Mitte 2030**. Der PROD-Trockenlauf aus L2 zeigt entsprechend 0 fällige Einträge.

Zum Vergleich: Fotos (30 Tage nach Ausscheiden), Notizen (12 Monate bzw. 30 Tage nach Ausscheiden) und Konten (30 Tage nach Ende der Berechtigung) können **schon jetzt** fällig werden (L6a, L7).

## 2. Was zu L5 gehört (laut Repository, vor Umsetzung in DEV zu bestätigen)

| Bereich | Frist | Tabellen |
|---|---|---|
| **Training** | 2 Jahre nach Saisonende | `trainings` mit `attendance`, `training_responses`, `training_players`, `training_trainers`, `team_formation_modes` (E06) |
| **Spieltage** | 3 Jahre | `matchdays` mit `matchday_players` (Kader und Einsatz), `matchday_attendance`, `matchday_trainers`, `matchday_recommendation_runs`/`_players`, `team_formation_modes`; `matchday_nomination_reminders` + `matchday_nomination_reminder_audit` |
| **Sportliche Historie** | 3 Jahre | `training_behavior_events` (+ `_audit`), `training_suspensions` (+ `_audit`), `training_suspension_exceptions`, `matchday_early_suspension_resets` (+ `_audit`), `team_season_closure_audit` |

Alle Historien-Tabellen enthalten **Namenskopien** (`*_name_snapshot`, `*_by_snapshot`, Termin-/Gegnerkopien) und teilweise JSON-Kopien (`old_values`/`new_values`). Nach T04 werden sie **mit** dem Eintrag gelöscht, nicht geschwärzt.

## 3. Was die Umsetzung schwierig macht

1. **Termine ohne Saison und Saisons ohne Enddatum.** `trainings.season_id` und `matchdays.season_id` dürfen leer sein; in DEV hatten 2 von 5 Saisons kein Enddatum (E04, V5); in PROD gibt es Spieltage ohne Saison (L2: 4). Ohne Saisonende gibt es keinen Fristbeginn. E04 Paket 2/3 soll das künftig in der Datenbank erzwingen (D07 Zusatzregel 1: „Saisonbezug muss zuverlässig gespeichert werden“).
2. **Schreibgeschützte Protokolle.** Mehrere Historien-Tabellen lassen sich absichtlich weder ändern noch löschen (seit L4a je Eintrag). Zum fristgerechten Löschen braucht es einen **kontrollierten Ausnahmeweg**, den nur die Löschfunktion nutzen kann.
3. **Verweise mit „Löschen verweigert“.** Z. B. Sperre → Ereignis, Sperr-Ausnahme → Sperre, Protokoll → Eintrag, Saisonabschluss → Saison (`on delete restrict`). Die Reihenfolge beim Löschen muss stimmen.
4. **Unterschiedliche Fristen am selben Termin.** Ein Training ist nach 2 Jahren fällig, ein Verhaltens-Ereignis aus diesem Training (Historie) erst nach 3 Jahren. Wie das Ereignis auf das Training verweist (mitlöschen, leeren oder verweigern), ist in DEV zu lesen. Die Ereignisse tragen eigene Kopien von Datum und Name, brauchen das Training also nicht.
5. **Nominierungs-Vormerkungen** haben keine eigene Saison, nur den Ausgangs-Spieltag (Verweis wird beim Löschen des Spieltags geleert) und eine Datumskopie.

## 4. Vorschlag

1. **Drei Teilpakete** mit je eigenem Test, DEV-Praxistest und PROD-Release:
   - **L5a Training (2 Jahre):** das ganze Training mit allen Zeilen aus §2.
   - **L5b Spieltage (3 Jahre):** der ganze Spieltag mit allen Zeilen aus §2, dazu die Nominierungs-Vormerkungen samt Protokoll, deren Ausgangs-Spieltag in einer fälligen Saison liegt.
   - **L5c Historie (3 Jahre):** Ereignisse, Sperren, Ausnahmen, Rücksetzungen, Saisonabschluss, jeweils mit Protokoll; über den kontrollierten Ausnahmeweg (§3 Nr. 2).
2. **Nur mit eindeutigem Saisonende.** Gelöscht wird nur, was einer Saison mit Enddatum zugeordnet ist. Termine ohne Saison und Saisons ohne Enddatum werden **nur gezählt** (`unklar_*`, wie in L2) und bleiben, bis E04 die Zuordnung zuverlässig macht.
3. **Ganze Termine löschen**, nicht nur die Personenzeilen: Datum, Ort und Freitext (`trainings.note`, `matchdays.notes`) gehen mit. Das ist einfacher und lässt keine Reste mit Personenbezug in Freitexten.
4. **Die Saison selbst bleibt** (Name und Zeitraum, kein Personenbezug). Ein Verweis „abgeschlossen von“ verschwindet mit dem Saisonabschluss-Protokoll in L5c.
5. **Sperren gelten:** Eine Sperre der **Mannschaft** schützt alle ihre Termine und die Historie. Eine Sperre eines **Spielers** schützt jeden Termin und jeden Historien-Eintrag, in dem er vorkommt (ganz, nicht nur seine Zeile).
6. **Keine Rückkehr durch Wiederherstellung (T05):** Kennungen gelöschter Saisoneinträge kommen in `deleted_records`. Die Wiederherstellung (L3) überspringt sie dann. Ab dann verweigert der Rückweg von L2 (gewollt).
7. **Ablauf wie L4:** Trockenlauf, Deine Freigabe der Zahlen, echter Lauf nur mit genau diesen Zahlen, sonst Abbruch ohne Löschung. Kein Zeitplan, nur einzeln auf Freigabe.
8. **DEV-Praxistest:** In einer Test-Mannschaft (nicht G-Junioren) nach Freigabe eine Test-Saison mit Enddatum vor mehr als 3 Jahren anlegen bzw. zurückdatieren, mit Training, Spieltag und Historie; dann Trockenlauf, Lauf, Kontrolle, Sichtprüfung in der App.

## 5. Fragen an Dich (Entscheidung nötig)

| Nr. | Frage | Mein Vorschlag |
|---|---|---|
| L5-F0 | **Reihenfolge:** L5 vor oder nach L6a (Fotos/Notizen) und L7 (Konten)? | **L6a und L7 zuerst.** Deren Fristen sind kurz und können schon jetzt greifen; L5 wird in PROD frühestens 2029 wirksam. Das L5-Konzept bleibt entschieden liegen. |
| L5-F1 | **Ganze Termine** löschen (mit Datum, Ort, Freitext) statt nur der Personenzeilen? | Ja |
| L5-F2 | Termine **ohne Saison** und Saisons **ohne Enddatum** nur zählen, bis E04 die Zuordnung erzwingt? | Ja; Alternative wäre eine Zuordnung über das Datum, die aber raten müsste |
| L5-F3 | Den **Saison-Datensatz** (Name, Zeitraum) behalten? | Ja |
| L5-F4 | Für die schreibgeschützten Protokolle einen **Ausnahmeweg nur für die Löschfunktion** bauen? | Ja; sonst wäre T04 für diese Protokolle nicht umsetzbar |
| L5-F5 | Schützt die **Sperre eines Spielers** den ganzen Termin bzw. Historien-Eintrag? | Ja (sicherer als ein Teil-Löschen) |
| L5-F6 | **Drei Teilpakete** L5a/L5b/L5c mit je eigener Freigabe? | Ja |

## 6. Juristisch zu prüfen

- Ob Löschen statt Anonymisieren in allen Fällen genügt (T04, schon offen).
- Ob Saisonabschluss- und Sperr-Protokolle (Nachweis für Sperren) nach 3 Jahren gelöscht werden dürfen oder für Rechtsansprüche länger gebraucht werden könnten (dann nur über eine Sperre, Zusatzregel 5).
- Ob die Frist für Termine ohne Saison anders beginnen muss (z. B. ab Termindatum), solange E04 die Zuordnung nicht erzwingt.

## 7. Nächste Schritte nach Deiner Entscheidung

1. **DEV lesen (eigene Freigabe):** alle Verweise auf `trainings`, `matchdays`, `seasons` und die Historien-Tabellen mit ihrem Verhalten beim Löschen, alle Schreibschutz-Trigger dieser Tabellen, Anzahl der Termine ohne Saison und der Saisons ohne Enddatum. Daraus folgt die genaue Löschreihenfolge.
2. Entwurf L5a mit Rückweg und isolierten Tests (lokal und CI), dann DEV, Praxistest, PROD-Release.
