# KADAssist – Backlog-Struktur und Themenbereiche

**Beschlossen am 17.11.2026.** Diese Systematik gilt für die weitere Pflege des Produkt-Backlogs. Bestehende Epic-IDs und bereits getroffene fachliche Entscheidungen bleiben erhalten.

## 1. Verbindliche Backlog-Ebenen

1. **Themenbereich:** Langfristiges fachliches Produktgebiet. Themenbereiche bleiben bestehen und werden nicht abgeschlossen.
2. **Epic:** Eigenständiges, fachlich abgegrenztes Vorhaben mit konkretem Ziel und Abnahmekriterien. Ein Epic kann abgeschlossen werden.
3. **Anforderung / Feature:** Fachliche Beschreibung einer oder mehrerer konkreter Funktionen innerhalb eines Epics.
4. **Arbeitspaket:** Konkrete technische Umsetzung, Prüfung und Tests.

## 2. Regeln für Ideen und Epics

- Neue Ideen dürfen zunächst nur einem Themenbereich zugeordnet und dort ohne Epic-ID gesammelt werden.
- Eine Epic-ID wird erst vergeben, wenn die Idee ausreichend konkretisiert und als eigenständiges Vorhaben abgegrenzt ist.
- Jedes Epic erhält ein eigenes Ziel und überprüfbare Abnahmekriterien.
- Abgeschlossene Epics bleiben abgeschlossen. Neue Ideen oder spätere Erweiterungen werden grundsätzlich als neue Epics im passenden Themenbereich geführt; abgeschlossene Epics werden deswegen nicht wieder geöffnet.
- Bestehende Epic-Nummern und fachliche Entscheidungen werden durch die neue Struktur nicht umnummeriert oder aufgehoben.
- Abhängigkeiten zwischen Epics werden separat dokumentiert und ändern nicht automatisch deren Status.
- Themenbereich und Epic-Zuordnung sind fachliche Backlog-Metadaten; sie behaupten nicht, dass eine Funktion bereits umgesetzt oder getestet ist.

## 3. Themenbereiche und Zuordnung des bestehenden Backlogs

| Themenbereich | Zugeordnete Epics | Schwerpunkt |
|---|---|---|
| Vereins- und Mannschaftsverwaltung | E04a, E04, E24 | Vereinsstruktur, Mannschaften, Saisonverwaltung und Saisonübergänge, Spielerwechsel zwischen Mannschaften |
| Benutzer-, Trainer- und Rechteverwaltung | E02, E16, E12 | Benutzer, Trainer, Rollen, Berechtigungen; perspektivisch Elternkonten |
| Spielerverwaltung | E03, E20 | Spielerstammdaten, Profile und perspektivisch Spielerentwicklung |
| Kaderplanung und Kaderempfehlung | E05, E23 | Kaderauswahl, Empfehlungen und Vormerkung für kommende Spieltage |
| Mannschaftsbildung und Spielformen | E06 | Ausgewogene Teams, Altersklassen, Spielformen und Formationen |
| Trainingsverwaltung | E07 | Trainingsplanung und Trainingsdurchführung |
| Verfügbarkeit und Rückmeldungen | E11 | Zu-/Absagen und Rückmeldungen zu Trainings und Spieltagen |
| Spieltagsorganisation und Einsätze | E08, E18, E19 | Spieltagsplanung, tatsächliche Einsätze und Spieltagsabschluss |
| Historie und Auswertungen | E17 | Mannschaftshistorie und mannschaftsübergreifende Einsätze |
| Dashboard und Benutzerorientierung | E09, E14, E15 | Dashboard, Navigation und FAQ/Hilfebereich |
| Benutzeroberfläche und Designsystem | E10, E13 | UI-Konsistenz, Bedienbarkeit und Icon-Bibliothek |
| Benachrichtigungen | E22 | In-App-Information über relevante Ereignisse und Änderungen |
| Rechtliches und Datenschutz | E21 | Rechtliche Grundlagen und Datenschutz |
| Entwicklung und Releaseverwaltung | E01 | DEV-/PROD-Prozess und Releases |

**Hinweise zur Einordnung:**
- E04a (Vereins- und Mannschaftsmodell) ist bereits in PROD; E04 (Saisonverwaltung und Saisonübergänge) bleibt ein eigenständiges Epic. **E04 ist als nächster Schwerpunkt nach E21 beschlossen (20.12.2026)** und wird parallel zu E21 zunächst rein fachlich vorbereitet (Spezifikation siehe nächster Punkt). Gründe: Viele D07-Löschfristen beginnen am Saisonende (Bezug E21); der Wechsel zum Stichtag (z. B. Jahrgangs-Aufrücken) soll den E24-Mechanismus nutzen; der Saisonwechsel steht im Sommer an. Vorhanden ist bereits der kontrollierte Saisonabschluss je Mannschaft aus E05 Paket 7 (ohne Folgesaison).
- E04 „Saisonverwaltung und Saisonübergänge“: **fachlich spezifiziert am 20.12.2026; Paket 1 (Vereinssaison als Grundlage, ohne sichtbare Änderung) seit 20.12.2026 in DEV und PROD** (Release-Plan `docs/prod-release/E04_PAKET_1A_PROD_RELEASE_PLAN_2026-12-20.md`). Kern: Die Saison gilt je Verein und hat einen frei wählbaren Zeitraum. Jeder Termin gehört nach seinem Datum zu genau einer Saison. Die laufende Saison ergibt sich aus dem Datum, der Abschluss ist ein bewusster Schritt des Vereinsadmins für den ganzen Verein. Das Aufrücken wird per Saisonplanung über den E24-Mechanismus durchgeführt. Spezifikation: `docs/E04_SAISONVERWALTUNG_SPEZIFIKATION.md` (E-01 bis E-22, R-01 bis R-24, AK-01 bis AK-20). Abhängigkeiten: E05- und E24-Funktionen werden im Rahmen von E04 angepasst, ohne diese Epics zu öffnen. **E21 L5 (Löschen saisonbezogener Daten) setzt E04 Paket 3 voraus**, also verlässliche Saisonenden und eine vollständige Zuordnung. Weitere Abhängigkeiten zu E22, AP-BR02, E06 und E17 stehen in der Spezifikation, Abschnitt 7. **Paket 2 (Termine nach Datum einer Saison zuordnen) seit 21.12.2026 in DEV und PROD** (2a Datenbank, 2b App; ohne Wirkung bis zur ersten Überführung; `docs/E04_TECHNIKKONZEPT_PAKET_2_TERMINE_NACH_DATUM.md`, Release-Plan `docs/prod-release/E04_PAKET_2_PROD_RELEASE_PLAN_2026-12-21.md`). Technikkonzept Paket 3 erstellt (`docs/E04_TECHNIKKONZEPT_PAKET_3_UEBERFUEHRUNG.md`, T-13 bis T-17, 21.12.2026); Paket 7a seit 22.12.2026 in DEV und PROD (Release-Plan `docs/prod-release/E04_PAKET_7A_PROD_RELEASE_PLAN_2026-12-22.md`). Paket 3a (Datenbank: Saisonverwaltung, Überführung, Protokoll, Hinweise) seit 23.12.2026 in DEV (Ledger `20261223153513`, DB-MIG-2026-E04-3A; `docs/e04-paket-3a/README.md`), ohne Wirkung für Nutzer bis zur App. Paket 3b (App: Bereich „Saisons“ im Vereinsbereich) seit 24.12.2026 in DEV (Commit `ff018ef`); Praxistest in DEV mit TuS Hoberge bestanden (DB-DATA-2026-E04-3B-DEV, DB-READ-2026-12-24-E04-15). Paket 3a und 3b seit 24.12.2026 in PROD (Release-Plan `docs/prod-release/E04_PAKET_3_PROD_RELEASE_PLAN_2026-12-24.md`). erste echte Überführung in PROD am 25.12.2026 (Hoberge, DB-DATA-2026-E04-3C-PROD; Plan `docs/prod-release/E04_PAKET_3C_PROD_PLAN_2026-12-25.md`). Überführung TV am 25.12.2026 (DB-DATA-2026-E04-3C-PROD-TV). Paket 3 abgeschlossen: alle Vereine in PROD überführt (Hoberge und TV, 25.12.2026). Technikkonzept Paket 4 erstellt (`docs/E04_TECHNIKKONZEPT_PAKET_4_ABSCHLUSS.md`, T-18 bis T-24 entschieden am 25.12.2026). Paket 4 (Saisonabschluss, laufende Saison nach Datum) seit 26.12.2026 in PROD (`docs/prod-release/E04_PAKET_4_PROD_RELEASE_PLAN_2026-12-26.md`). **Paket 5 (Saisonplanung und gesammelter Wechsel, mit Löschfristen) seit 29.12.2026 in PROD** (`docs/prod-release/E04_PAKET_5_PROD_RELEASE_PLAN_2026-12-29.md`); offen: Information der Vereine und Eltern vor der ersten Planung. Offen in E04: Paket 6 (Statistik mit Saisonauswahl).
- E24 „Spielerwechsel zwischen Mannschaften innerhalb eines Vereins“ ist am 13.12.2026 als eigenständiges Epic beschlossen (kein Unterpunkt von E04). **Status: umgesetzt und in PROD** (Release 15./16.12.2026, `main` = `68d3463`, Mannschaftswechsel in PROD eingeschaltet). Offen: ersten echten Wechsel in PROD gemeinsam beobachten; ab dann ist der Rückweg „Schalter aus“, nicht „Datenbank zurück“. Spezifikation: `docs/IDEE_MANNSCHAFTSWECHSEL_SPEZIFIKATION.md`; Release: `docs/prod-release/E24_PAKET_2_BIS_4_UND_IMG_SEC_04_PROD_RELEASE_PREPARATION_2026-12-15.md`. Abhängigkeit: Ein Wechsel zu einem geplanten Stichtag gehört zu E04, das dafür den E24-Mechanismus nutzen soll; weitere Abhängigkeiten (E05/E23, E10, E17, E22, AP-BR02, D07) sind in der Spezifikation, Abschnitt 7, dokumentiert.
- E12 (Elternkonten) ist eine perspektivische Idee und nicht Bestandteil der aktuellen ersten Benachrichtigungs- oder Funktionsiteration.
- E22 „Benachrichtigungen“ (erste Iteration, nur In-App) ist **umgesetzt und in PROD** (Datenbank 18.12.2026, PROD-Prüfung R6 bestanden 19.12.2026). Offen: AK-10 und AK-16 laufen mit Testdaten nach (Erinnerungen 18.01. und 17.03.2027); Ergänzung D07 (gesonderte Freigabe). Für später: Ereignisse 11 und 13, Meldung beim Löschen eines Spieltags. Nicht Teil von v1: Push, E-Mail, Eltern-/Spieleraccounts. Spezifikation: `docs/E22_BENACHRICHTIGUNGEN_SPEZIFIKATION.md`; Release: `docs/prod-release/E22_BENACHRICHTIGUNGEN_PROD_RELEASE_PLAN_2026-12-17.md`.
- E23 „Nominierung für einen kommenden Spieltag vormerken“ ist **abgeschlossen**: umgesetzt, in DEV vollständig abgenommen (12.12.2026) und seit 18.11.2026 in PROD (PROD-Sichtprüfung 12.12.2026). Details: `docs/prod-release/E23_PROD_RELEASE_PREPARATION_2026-11-18.md`, Abschnitt 7.
- E10 „Benutzeroberfläche und Designsystem“: Das verbindliche Design System (`docs/design-system/`) ist umgesetzt, die ganze App wurde dagegen geprüft und bereinigt (Teile A–C); **in PROD seit 13.12.2026**. Übersicht: `docs/prod-release/DESIGN_SYSTEM_PROD_UEBERSICHT_2026-12-13.md`. Neue UI-Entscheidungen werden in `docs/design-system/ENTSCHEIDUNGEN.md` fortgeführt.
- AP-BR02 „Backup und Wiederherstellung“ (Arbeitspaket ohne Epic-ID): neues Backup und Wiederherstellung **in PROD seit 09./10.12.2026**. Offen: Wappen-Sichtprüfung in PROD mit zweitem Verein, große Backups. Themenbereich-Zuordnung noch nicht entschieden.
- E21 „Rechtliches und Datenschutz“: Entscheidungen T01/T02 und Löschfristenmatrix D07 v1.0 fachlich freigegeben (17.11.2026, Zusatzregel 9 am 13.12.2026). Juristische Abschlussprüfung und technische Umsetzung der Löschfristen offen. Der Stand der privaten Bildspeicherung (T01, IMG-SEC-01 bis -04) ist gegen das Entscheidungsregister abzugleichen. Quellen: `docs/legal/`.
- E06 „Mannschaftsbildung und Spielformen“ (offen): Anforderung „Teambildung gleich stark oder nach Stärke“ am 19.12.2026 fachlich geklärt, Spezifikation `docs/E06_ANFORDERUNG_TEAMBILDUNG_NACH_STAERKE.md`; **in PROD seit 19.12.2026** (Release Notes `docs/prod-release/RELEASE_NOTES_E06_TEAMBILDUNG_2026-12-19.md`). Offen für später: Einteilungsart in Backup/Wiederherstellung (AP-BR02). Vorgemerkt für E06: „möglichst ein Torwart je Team“ bei der Teambildung, für beide Varianten.
- Die Zuordnung ist keine neue Statusabnahme. Statusangaben bleiben in den jeweiligen Epic-Dokumentationen maßgeblich.

## 4. Neue Idee ohne Epic-ID erfassen

Für eine neue Idee genügt zunächst:
- Titel / Kurzbeschreibung
- zugeordneter Themenbereich
- optionaler Nutzen oder Anlass
- Status „Idee – noch nicht konkretisiert“

Erst nach fachlicher Klärung wird entschieden, ob daraus ein eigenständiges Epic, eine Anforderung innerhalb eines bestehenden offenen Epics oder eine bewusst zurückgestellte Idee wird.

## 5. Beispiel

Themenbereich **Kaderplanung und Kaderempfehlung** bleibt dauerhaft bestehen. E05 kann seinen eigenen Abschlussstatus behalten. Die später ergänzte Funktion „Nominierung für einen kommenden Spieltag vormerken“ wird als eigenständiges E23 geführt und öffnet E05 nicht erneut.

## 6. Gesamtstand (19.12.2026)

PROD (`main`) entspricht DEV (`develop`); `develop` enthält nur zusätzliche Dokumentation.

| Epic / Paket | Stand | Offene Restpunkte |
|---|---|---|
| E10 Design System | in PROD (13.12.2026) | – |
| E23 Vormerkung | abgeschlossen, in PROD (18.11.2026) | – |
| E24 Mannschaftswechsel | in PROD (16.12.2026) | ersten echten Wechsel beobachten |
| E22 Benachrichtigungen v1 | in PROD (18./19.12.2026) | AK-10, AK-16 (Jan./März 2027), Ereignisse 11/13 (D07-Ergänzung erledigt 19.12.2026) |
| AP-BR02 Backup/Wiederherstellung | in PROD (10.12.2026) | Wappen-Prüfung mit zweitem Verein, große Backups |
| E21 Datenschutz | D07 fachlich freigegeben; T01 in PROD (Abgleich 19.12.2026) | juristische Prüfung; Löschfristen: L0 und L1 (Zeitstempel) in PROD 19.12.2026, L2 (Trockenlauf, Protokoll, Sperren) und L3 (Wiederherstellung überspringt Gelöschtes) in PROD 20.12.2026, L4 (erste echte Löschung, Läufe auf Freigabe) in PROD 20.12.2026, L6a (Fotos und Notizen) in PROD 21.12.2026; L7 (Konten) in PROD 22.12.2026; L5, L6b offen; offene Punkte: `docs/legal/OFFENE_PUNKTE_RECHT.md` |
| E04 Saisonverwaltung | nächster Schwerpunkt (beschlossen 20.12.2026); fachlich spezifiziert (20.12.2026); Paket 1 in DEV und PROD (20.12.2026); Paket 2 in DEV und PROD (21.12.2026) | Technikkonzept Paket 3 erstellt (`docs/E04_TECHNIKKONZEPT_PAKET_3_UEBERFUEHRUNG.md`); Paket 7a seit 22.12.2026 in DEV und PROD (`docs/prod-release/E04_PAKET_7A_PROD_RELEASE_PLAN_2026-12-22.md`); Paket 3a seit 23.12.2026 in DEV (DB-MIG-2026-E04-3A); Paket 3b (App: Bereich „Saisons“ im Vereinsbereich) seit 24.12.2026 in DEV (Commit `ff018ef`); Praxistest in DEV mit TuS Hoberge bestanden (DB-DATA-2026-E04-3B-DEV, DB-READ-2026-12-24-E04-15). Paket 3a und 3b seit 24.12.2026 in PROD (Release-Plan `docs/prod-release/E04_PAKET_3_PROD_RELEASE_PLAN_2026-12-24.md`). erste echte Überführung in PROD am 25.12.2026 (Hoberge, DB-DATA-2026-E04-3C-PROD; Plan `docs/prod-release/E04_PAKET_3C_PROD_PLAN_2026-12-25.md`). Überführung TV am 25.12.2026 (DB-DATA-2026-E04-3C-PROD-TV). Paket 3 abgeschlossen: alle Vereine in PROD überführt (Hoberge und TV, 25.12.2026); Technikkonzept Paket 4 erstellt (`docs/E04_TECHNIKKONZEPT_PAKET_4_ABSCHLUSS.md`, T-18 bis T-24 entschieden am 25.12.2026). Paket 4 (Saisonabschluss, laufende Saison nach Datum) seit 26.12.2026 in PROD (`docs/prod-release/E04_PAKET_4_PROD_RELEASE_PLAN_2026-12-26.md`). **Paket 5 (Saisonplanung und gesammelter Wechsel, mit Löschfristen) seit 29.12.2026 in PROD** (`docs/prod-release/E04_PAKET_5_PROD_RELEASE_PLAN_2026-12-29.md`); offen: Information der Vereine und Eltern vor der ersten Planung. Offen in E04: Paket 6 (Statistik mit Saisonauswahl); Voraussetzung für E21 L5 (ab Paket 3) |

**Nächste Schwerpunkte (beschlossen 20.12.2026):** 1. E21 technische Umsetzung der Löschfristen (läuft). 2. **E04 Saisonverwaltung und Saisonübergänge** als nächster Schwerpunkt; fachliche Vorbereitung parallel zu E21. Weitere Kandidaten (nicht beschlossen): E02/E16 Randfälle und serverseitige Negativtests, E11 Verfügbarkeit am Spieltag, E15 FAQ, E14 Navigation, E19 Spieltagsabschluss. In Arbeit außerhalb dieser Reihenfolge: E06-Anforderung Teambildung nach Stärke.

## 7. Ideen ohne Epic-ID

| Idee | Themenbereich | Beschreibung | Status |
|---|---|---|---|
| Teambildung: gleich stark oder nach Stärke | Mannschaftsbildung und Spielformen | Am 19.12.2026 fachlich geklärt und als **Anforderung in E06** übernommen (siehe Hinweise in Abschnitt 3). | in PROD seit 19.12.2026 (E06) |
