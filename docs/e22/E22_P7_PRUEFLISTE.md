# E22 P7 · Prüfliste Praxistest (DEV, iPhone)

Stand: 16.12.2026. Alles nur in **DEV** (dev.kadassist.de), Mannschaft „DEV Mannschaft“.

**Vorbereitung:** Du brauchst zwei Konten in derselben Mannschaft:
- **Konto A** = BautNhaus (Mannschaftsadmin)
- **Konto B** = ein zweites Konto, z. B. SuperAdmin oder ein neu eingeladenes Konto als Trainer

Grundregel: **Wer etwas ändert, bekommt selbst keine Meldung.** Deshalb immer mit dem einen Konto ändern und mit dem anderen nachsehen. Das zweite Konto am besten in einem privaten Browserfenster oder auf einem zweiten Gerät öffnen.

✅ = schon geprüft · ☐ = noch offen

## 1. Glocke und Liste

| | Prüfung | AK |
|---|---|---|
| ✅ | Glocke zeigt die Anzahl ungelesener Meldungen, bei 0 keine Zahl | AK-01 |
| ✅ | Neueste Meldung oben, mit Text, Name und Uhrzeit | AK-02 |
| ✅ | Ungelesen und gelesen gut unterscheidbar, hell **und** dunkel | AK-03 |
| ➖ | Leere Liste: Hinweis „Keine Benachrichtigungen“ (z. B. bei einem frischen Konto) – nicht nachstellbar: Jede Einladung vergibt eine Rolle, darum hat ein neues Konto sofort die Rollen-Meldung (18.12. geprüft, so in Ordnung). Leere Liste wurde in der Testansicht geprüft. | AK-04 |
| ✅ | Antippen öffnet das Ziel und macht die Meldung gelesen | AK-05 |
| ✅ | „Alle als gelesen“: Zahl an der Glocke verschwindet sofort | AK-06 |
| ✅ | Kopfbereich mit Glocke bleibt beim Scrollen stehen | AK-19 |

## 2. Neue Meldungen auslösen (mit Konto B ändern, mit Konto A ansehen)

| | Schritt | Erwartung | AK |
|---|---|---|---|
| ✅ | Ein Mitglied in die Mannschaft einladen | „… wurde der Mannschaft als … hinzugefügt.“ Wer einlädt, bekommt nichts | Meldung 8, AK-11 |
|  | ↳ 16.12.: Meldung kam beim dritten Trainer an; Einladender und Eingeladener bekamen richtig keine | | |
| ✅ | Einem Mitglied eine Rolle geben oder wegnehmen | Nur die betroffene Person bekommt „… hat dir die Rolle … gegeben/entzogen.“ | Meldung 9 |
|  | ↳ 16.12.: Geben und Wegnehmen ohne Lesen dazwischen ergab „… hat deine Rollen … geändert.“ Behoben mit P4b (eine Meldung je Änderung). 17.12.: zwei klare Meldungen „gegeben“/„entzogen“ ✅ | | |
| ✅ | Kader eines Spieltags dreimal hintereinander ändern, ohne dazwischen zu lesen | **Eine** Meldung mit „zuletzt von …“ | AK-12 |
| ✅ | Mehrere Trainings einer Serie auf einmal absagen | **Eine** Sammelmeldung „… hat n Trainings der Serie … abgesagt.“ | AK-13 |
|  | ↳ 16.12.: vergangene Termine richtig ohne Meldung; Serie in der Zukunft ergab „… hat 2 Trainings einer Serie abgesagt.“ | | |
| ✅ | Datum eines **vergangenen** Trainings ändern | **Keine** Meldung | AK-14 |
| ✅ | Vergangenes Training als durchgeführt abschließen und eine Karte nachtragen | Zwei Meldungen | AK-14 |
| ✅ | Eine gelbe oder rote Karte mit Begründung erfassen | In der Meldung steht **keine** Begründung | AK-17 |
| ✅ | Einen Spieltag löschen, dann seine alte Meldung antippen | Hinweis „Dieser Eintrag ist nicht mehr vorhanden.“ | AK-18 |
|  | ↳ 16.12.: Hinweis kam. Nebenbefund: Löschen erzeugte zusätzlich „alle Spieler aus dem Kader entfernt“ (behoben, App löscht den Kader nicht mehr selbst). 17.12.: Löschen ohne Meldung ✅ (Löschen ist kein eigenes Ereignis) | | |

## 3. Wer sieht was

| | Schritt | Erwartung | AK |
|---|---|---|---|
| ✅ | Mit einem Trainer-Konto die Liste öffnen | Nur Meldungen der eigenen Mannschaft | AK-07 |
| ✅ | Als Vereinsadmin oder Superadmin in eine Mannschaft wechseln und dort etwas ändern lassen | Vereinsadmin/Superadmin bekommt nur Rollen-Meldungen (9) | AK-08 |
|  | ↳ 16.12.: Ohne gewählte Mannschaft fehlte die Zahl an der Glocke (behoben). Meldungen aus einer anderen Mannschaft stehen jetzt mit Mannschaftsnamen in der Liste und zeigen beim Antippen „Öffne zuerst die Mannschaft …“ (Variante A). 17.12.: Zahl ohne gewählte Mannschaft und Mannschaftsname in der Liste ✅ | | |
| ✅ | Einem Konto die Mannschaftsrolle wegnehmen, dann mit diesem Konto die Liste öffnen | Meldungen dieser Mannschaft sind sofort weg | AK-09 |

## 4. Automatische Vorgänge ohne Meldung

| | Schritt | Erwartung | AK |
|---|---|---|---|
| ✅ | Spieltag anlegen, wenn eine offene Sperre wartet (Sperre wird automatisch zugeordnet) | Keine zusätzliche Meldung für die Neuzuordnung | AK-15 |
| ✅ | Vorgemerkten Spieler nominieren (Vormerkung erfüllt) | Keine Meldung „Vormerkung zurückgenommen“ | AK-15 |
| ➖ | Backup einspielen (nur wenn ohnehin geplant) | Keine Meldungen durch die Wiederherstellung – nicht eigens getestet, kein Backup geplant | AK-15 |

## 5. Mannschaftswechsel (E24)

| | Prüfung | AK |
|---|---|---|
| ✅ | Einzelwechsel: abgebende und aufnehmende Mannschaft bekommen je eine Meldung | AK-20 |
| ✅ | Sammelwechsel (mehrere Spieler): je Mannschaft **eine** Sammelmeldung | AK-21 |
|  | ↳ 16.12.: aufnehmend „2 Spieler sind zurück in eurer Mannschaft.“, ohne Pfeil | |
| ✅ | Wer den Wechsel macht, bekommt keine Meldung | AK-22 |
| ✅ | Keine Extra-Meldungen durch den Wechsel (z. B. „auf inaktiv gesetzt“) | AK-23 |
| ☐ | Ältere Meldungen zum gewechselten Spieler bleiben bei der alten Mannschaft | AK-10 |

## 6. Löschfristen (nicht auf dem iPhone)

| | Prüfung | AK |
|---|---|---|
| ✅ | Nächtlicher Löschlauf ist gelaufen (Prüfung am 17.12. mit lesender Abfrage, nach Freigabe) | AK-16 |
|  | ↳ 17.12.: Lauf um 03:17 Uhr erfolgreich, 112 ms, 0 Meldungen gelöscht (alle jünger als 30 Tage) | |
| ☐ | Löschung nach 30/90 Tagen mit Testdaten (eigener DEV-Test mit SQL, nur nach Freigabe) | AK-16 |

**Rückmeldung:** Schreib einfach die Nummer der Zeile und „passt“ oder was anders war, gern mit Bildschirmfoto oder Video.

**Stand 17.12.2026:** Offen und derzeit nicht nachstellbar: AK-04 (leere Liste), Teil 4 (AK-15), AK-10, AK-16 mit Testdaten. Werden bei Gelegenheit bzw. vor dem PROD-Rollout nachgeholt.

**Stand 18.12.2026:** AK-15 (Sperre, Vormerkung) ✅. AK-04 nicht nachstellbar und akzeptiert. Weiter offen: AK-10, AK-16 mit Testdaten. Für den PROD-Test (R6) ist statt einer Testmannschaft im Produktivverein ein eigener Testverein gewünscht.
