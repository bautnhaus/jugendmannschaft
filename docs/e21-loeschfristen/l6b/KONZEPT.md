# E21 / D07 – Paket L6b: Spieler-Stammdaten löschen (Konzept)

- **Stand:** 29.12.2026
- **Status:** **Entwurf zur Entscheidung.** Nichts umgesetzt, keine Datenbankabfrage. Grundlage ist nur das Repository auf `develop`.
- **Grundlage:** D07 Zeile „Spieler-Stammdaten“ (3 volle Kalenderjahre nach Ausscheiden), Zusatzregeln 4, 5, 8, 9; Entscheidungen T03 (Deaktivieren = Ausscheiden), T04 (Löschen statt Anonymisieren), T05 (keine Rückkehr durch Wiederherstellung); Pakete L1 (`deactivated_at`), L2 (`legal_holds`, `deleted_records`), L3, L4, L5, L6a.
- **Wichtig:** L6b löscht ganze Spieler. Löschen ist nicht umkehrbar.

## 1. Wann wird L6b überhaupt wirksam?

L1 hat am 19./20.12.2026 für alle schon inaktiven Spieler „inaktiv seit = Einführungsdatum“ gesetzt. Bei „3 volle Kalenderjahre“ (Vorschlag L6b-F1) ist der früheste Fälligkeitstag damit der **01.01.2030**. Bis dahin zählt L6b nur.

## 2. Was zu L6b gehört (laut Repository, vor Umsetzung in DEV zu bestätigen)

| Bereich | Tabellen | Verhalten beim Löschen des Spielers |
|---|---|---|
| Spieler selbst | `players` (Name, Vor-/Nachname, Jahrgang, Fuß, Level, Status, Notiz, Foto-Verweis) | – |
| Positionen | `player_positions` | Basistabelle, älter als die Migrationen → **in DEV lesen** |
| Zugehörigkeitszeiträume (E24) | `player_team_memberships` | wird mitgelöscht (`cascade`) |
| Wechselprotokoll (E24) | `player_team_transfers` mit `player_name`, Mannschaftsnamen | Verweis wird geleert (`set null`), **Namenskopie bliebe**; Tabelle ist schreibgeschützt |
| Fristdaten (L1) | `e21_private.player_retention` | wird mitgelöscht (`cascade`) |
| Saisonplanung (E04 5) | `e04_season_plan_entries` | wird mitgelöscht (`cascade`) |
| Saisondaten | `attendance`, `training_responses`, `training_players`, `matchday_players`, `matchday_attendance`, Historien-Tabellen | teils `set null` (Sperren, Ausnahmen, Rücksetzungen, Vormerkungen), teils Basistabellen → **in DEV lesen** |

Laut D07 gehören die einzelnen Wechsel zu den Spieler-Stammdaten (Ergänzung 27.12.2026).

## 3. Was die Umsetzung schwierig macht

1. **Fristen überkreuzen sich.** Beispiel: Ein Kind scheidet im Dezember 2026 aus. Die Stammdaten sind am 01.01.2030 fällig. Seine Spieltage aus der Saison 2026/27 sind erst am 30.06.2030 fällig (3 Jahre nach Saisonende). Wird der Spieler zuerst gelöscht, blieben Spieltagszeilen ohne Spieler oder sie müssten mit.
2. **Eine Person, mehrere Spielereinträge.** Ein Wechsel im Verein legt in der neuen Mannschaft einen neuen Eintrag an. Der alte bleibt inaktiv, aber **ohne** „inaktiv seit“ (Zusatzregel 9). Er hat also nie eine eigene Frist. Die Einträge sind nur über das Wechselprotokoll verbunden.
3. **Namenskopien in schreibgeschützten Protokollen.** `player_team_transfers.player_name` und Namenskopien in Historien-Protokollen würden das Löschen des Spielers überleben. Für das Wechselprotokoll braucht es einen Ausnahmeweg nur für die Löschfunktion (wie in L5 und E04 5c).
4. **Spieler aktiv in stillgelegter Mannschaft** (offen aus L1). Sie gelten nie als ausgeschieden und würden nie gelöscht. Neue Fälle verhindert E04 Paket 5 (R-18); alte Fälle bleiben.
5. **Wiederherstellung.** Spieler gehören zum Kern der Wiederherstellung. Ohne Eintrag in `deleted_records` käme ein gelöschter Spieler aus einer älteren Sicherung zurück.

## 4. Vorschlag

1. **Fälligkeit:** Spieler inaktiv, `deactivated_at` gesetzt, und der **01.01. des vierten Jahres** nach dem Ausscheiden ist erreicht (Ausscheiden 2026 → fällig 01.01.2030). Wird der Spieler vorher wieder aktiviert, entfällt die Frist (L1 leert das Datum).
2. **Ganze Person löschen:** Mit dem fälligen Eintrag werden auch seine früheren Einträge aus Wechseln im selben Verein gelöscht (über das Wechselprotokoll verbunden), samt Wechselprotokoll-Zeilen dieser Person.
3. **Restliche Saisondaten des Spielers mitlöschen:** Nur **seine** Zeilen (Anwesenheit, Zu-/Absagen, Kader, Einsätze, Ereignisse, Sperren mit Protokollen). Die Termine selbst und die Daten anderer Spieler bleiben. Das verkürzt einzelne Saisonfristen; frühere Löschung ist nach D07 Zusatzregel 4 zulässig. Alternative: warten, bis die letzte Saisonfrist abgelaufen ist (Stammdaten blieben dann bis zu etwa einem halben Jahr länger).
4. **Kein Rest mit Personenbezug:** Namenskopien dieses Spielers in Protokollen gehen mit (T04). Für schreibgeschützte Tabellen ein **Ausnahmeweg nur für die Löschfunktion, nur für die Zeilen des Laufs** (Muster E04 5c).
5. **Sperren gelten:** Eine Sperre (`legal_holds`) für den Spieler, eine seiner früheren Einträge oder seine Mannschaft schützt die ganze Person.
6. **Keine Rückkehr (T05):** Alle gelöschten Spieler-Kennungen kommen in `deleted_records`. Die Wiederherstellung (L3) überspringt sie und alles, was an ihnen hängt.
7. **Foto:** Muss zu diesem Zeitpunkt schon durch L6a gelöscht sein (30 Tage). Steht noch ein Foto-Verweis, wird der Spieler **nur gezählt** (`unklar_foto`) und nicht gelöscht – L6b löscht keine Dateien.
8. **Spieler aktiv in stillgelegter Mannschaft:** nur zählen (`unklar_aktiv_in_inaktiver_mannschaft`), nicht löschen. Klärung durch den Verein.
9. **Ablauf wie L4:** Trockenlauf → Deine Freigabe der Zahlen → echter Lauf nur mit genau diesen Zahlen, sonst Abbruch ohne Löschung. Die Wochenprüfung zählt L6b mit.
10. **Protokoll:** nur Anzahlen je Kategorie, keine Namen.

## 5. Fragen an Dich (Entscheidung nötig)

| Nr. | Frage | Mein Vorschlag |
|---|---|---|
| L6b-F0 | **Wann umsetzen?** Fällig frühestens 01.01.2030 | **Konzept jetzt entscheiden, Umsetzung nach L5** (L5 räumt Saisondaten zuerst auf und baut den Ausnahmeweg für Protokolle, den L6b wiederverwenden kann). Spätestens im Jahr 2029 in PROD |
| L6b-F1 | „3 volle Kalenderjahre“ = ab dem **01.01. des vierten Jahres** nach dem Ausscheiden? | Ja. Alternative: genau 3 Jahre ab Datum (früher, aber nicht „volle Kalenderjahre“) |
| L6b-F2 | **Frühere Einträge** aus Wechseln im Verein mitlöschen (ganze Person)? | Ja |
| L6b-F3 | **Restliche Saisondaten** des Spielers mitlöschen (A) oder warten, bis die letzte Saisonfrist abläuft (B)? | **A**: datensparsam, keine Reste ohne Spieler |
| L6b-F4 | **Wechselprotokoll-Zeilen** der Person über einen Ausnahmeweg löschen? | Ja; sonst bliebe der Name |
| L6b-F5 | Spieler mit **Foto-Rest** nur zählen statt löschen? | Ja; L6a ist für Dateien zuständig |
| L6b-F6 | Spieler **aktiv in stillgelegter Mannschaft** nur zählen? | Ja |
| L6b-F7 | Schützt eine **Sperre** auf einem Eintrag die ganze Person? | Ja |

## 6. Juristisch zu prüfen

- Ob „3 volle Kalenderjahre“ wie in L6b-F1 zu lesen ist.
- Ob das vorzeitige Löschen restlicher Saisondaten mit dem Spieler (L6b-F3 A) zulässig ist oder ob die Saisonfristen für den Verein Vorrang haben.
- Ob Spieler, die nie deaktiviert wurden, aber nicht mehr spielen, eine eigene Regel brauchen (heute nur Pflicht des Vereins, sie zu deaktivieren).
- Löschen statt Anonymisieren (T04, schon offen).

## 7. Nächste Schritte nach Deiner Entscheidung

1. **DEV lesen (eigene Freigabe, vollständiges SQL vorher):** alle Verweise auf `players` mit ihrem Verhalten beim Löschen (auch Basistabellen), Schreibschutz-Trigger, Anzahl inaktiver Spieler ohne `deactivated_at`, aktive Spieler in stillgelegten Mannschaften.
2. Entwurf mit Rückweg und isolierten Tests (lokal und CI), dann DEV, Praxistest mit einem zurückdatierten Test-Spieler (nicht G-Junioren), dann PROD-Release mit eigenem Plan.
