# E04 Paket 3c – Plan erste echte Überführung in PROD

- **Stand:** 25.12.2026
- **Status:** **Abgeschlossen 25.12.2026: Hoberge und TV überführt** (DB-DATA-2026-E04-3C-PROD, DB-DATA-2026-E04-3C-PROD-TV). Alle Vereine in PROD überführt.
- **PROD-Projekt:** `qdugtpzgefpswnnqbusd`.
- **Grundlage:** `docs/E04_TECHNIKKONZEPT_PAKET_3_UEBERFUEHRUNG.md` (Abschnitte 3 und 8, T-14 bis T-16), `docs/prod-release/E04_PAKET_3_PROD_RELEASE_PLAN_2026-12-24.md` (3a und 3b in PROD seit 24.12.2026).
- **Ziel:** Der erste echte Verein in PROD wird überführt. Danach gehört jeder seiner Termine zu einer Saison mit Start und Ende, und Saisons legt nur noch der Vereinsadmin im Vereinsbereich an.

## 1. Ausgangslage

- In PROD gibt es 2 Vereine (TV, Hoberge), je 1 Vereinsadmin (der Product Owner), 1 Mannschaftssaison, 29 Trainings, 8 Spieltage, 0 Vereinssaisons, 0 überführte Vereine (DB-READ-2026-12-24-E04-16, DB-MIG-2026-E04-3A-PROD).
- Der Ablauf ist in DEV mit TuS Hoberge erprobt (DB-DATA-2026-E04-3B-DEV, DB-READ-2026-12-24-E04-15).

## 2. Ablauf

| Schritt | Inhalt | Wer | Stand |
|---|---|---|---|
| C1 | Lesend in PROD (V11–V14 je Verein): Kennzeichen überführt, Mannschaften, Mannschaftssaisons mit Start/Ende und Abschluss, Termine je Saison, Termine ohne Saison oder außerhalb ihrer Saison, Karten/Sperren/Früh-Abbauten, und die Vorschau des Assistenten über `e04_migration_plan` (Vorschlag, Termine ohne Vereinssaison, Konflikte). Keine Personendaten | Claude | **erledigt 25.12.2026** (DB-READ-2026-12-25-E04-17): Hoberge 1 Mannschaft, Saison 2026/2027 (01.07.2026–30.06.2027), 24 Trainings, 8 Spieltage (1 ohne Saison), 2 Karten, Vorschlag 2026/2027 mit 32 Terminen, 0 Konflikte; TV 1 Mannschaft ohne Saison, 5 Trainings ohne Saison, kein Vorschlag, 0 Konflikte |
| C2 | Entscheidung: welcher Verein zuerst, welche Vereinssaison(en) mit welchem Start und Ende. Claude empfiehlt auf Grundlage von C1 | Product Owner | **entschieden 25.12.2026: A** – Hoberge zuerst, „Vorschlag übernehmen“ (2026/2027, 01.07.2026–30.06.2027); erwartet in Schritt 3: 1 Saison, 24 Trainings, 8 Spieltage, 1 Mannschaft. TV danach mit eigener Freigabe |
| C3 | Sicherung von PROD unmittelbar vor der Überführung | Product Owner | **erledigt 25.12.2026** (Sicherung durch den Product Owner) |
| C4 | Überführung im Assistenten auf kadassist.de: Saison(en) wie in C2 anlegen, Schritt 3 prüfen, bestätigen, überführen. Bei einer Abweichung von C1 (andere Zahlen, Konflikt, Hinweis „geändert seit der Vorschau“) anhalten und Bildschirmfoto an Claude | Product Owner (Claude begleitet) | **erledigt 25.12.2026, 10:30 Uhr**: Hoberge überführt, ohne Abweichung von C1 (DB-DATA-2026-E04-3C-PROD) |
| C5 | Lesende Nachkontrolle wie in DEV: Kennzeichen, Vereinssaison(en), Mannschaftssaisons zugeordnet, 0 Termine ohne oder außerhalb ihrer Saison, Protokoll 1 Eintrag; dazu Gegenprobe in der App (neues Training zeigt die Saison) | Claude, Product Owner | **erledigt 25.12.2026** (DB-READ-2026-12-25-E04-18): alles wie erwartet; Gegenprobe in der App bestanden |
| C6 | Dokumentation: DB-DATA-2026-E04-3C-PROD, DB-READ-Einträge, Stand Backlog und Technikkonzept | Claude | **erledigt 25.12.2026** für Hoberge |
| TV | Vorgehen A (C1 vom selben Tag gilt weiter): neue Sicherung durch den Product Owner, Überführung im Assistenten („Saison anlegen“ 2026/2027), lesende Nachkontrolle, Gegenprobe in der App | Product Owner, Claude | **erledigt 25.12.2026, 16:04 Uhr** (DB-DATA-2026-E04-3C-PROD-TV, DB-READ-2026-12-25-E04-19): wie erwartet |

Der zweite Verein folgt danach auf demselben Weg (C1 kann dann knapp ausfallen); eigene Freigabe.

## 3. Rückwege

- **Rücknahme der Überführung:** `e04_revert_club_migration(<Verein>)` nur über freigegebenes SQL. Möglich, solange in Saisons, die erst mit oder nach der Überführung entstanden sind, keine neuen Termine, Karten, Sperren oder Abschlüsse hängen. Stellt Termine, Mannschaftssaisons und Kennzeichen wörtlich aus dem Protokoll wieder her.
- **Sicherung aus C3:** nur, wenn die Rücknahme nicht greift; eigene Entscheidung, weil eine Wiederherstellung auch spätere Änderungen anderer Vereine zurücksetzt.

## 4. Risiken

| Risiko | Gegenmaßnahme |
|---|---|
| Zwischen C1 und C4 ändern sich Termine oder Saisons | Der Assistent zeigt die aktuelle Vorschau; „Jetzt überführen“ lehnt ab, wenn sich seit der Vorschau etwas geändert hat (EA412). Bei deutlicher Abweichung von C1 anhalten |
| Termine mit Karten oder Sperren würden die Saison wechseln | Die Überführung lehnt ab (EA414); Start oder Ende der Vereinssaison anpassen. C1 zeigt das vorher |
| Termine liegen außerhalb jeder angelegten Saison | „Weiter“ bleibt gesperrt, bis jeder Termin eine Saison hat; C1 zeigt den frühesten und spätesten Termin |
| Trainer legen nach der Überführung Termine an, für deren Datum es keine Saison gibt | Die App sperrt mit Hinweis (EA401); Hinweis „endet in … Tagen“ im Vereinsbereich erinnert rechtzeitig an die nächste Saison |
