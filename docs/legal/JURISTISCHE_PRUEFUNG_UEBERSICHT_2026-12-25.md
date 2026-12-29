# KadAssist – Übersicht für die juristische Prüfung

- **Stand:** 25.12.2026
- **Zweck:** Alle offenen rechtlichen Fragen aus den Textentwürfen D01–D06 (Fassung 0.6), der Löschfristenmatrix D07 und der technischen Umsetzung an einer Stelle. Das Dokument soll der prüfenden Stelle übergeben werden (B-F7: wer prüft, ist noch festzulegen).
- **Wichtig:** Das Projektteam hat diese Fragen **nicht** entschieden. Wo eine Arbeitsannahme besteht, ist sie genannt. Keine Rechtsberatung.

## 1. Was KadAssist ist (Kurzbeschreibung)

- Web-Anwendung (`https://kadassist.de`) zur Organisation von Fußballmannschaften: Spieler, Training, Spieltage, Kader, Saisons. Auch für Jugend- und Kindermannschaften.
- Kostenlos, ohne Werbung, ohne Tracking, ohne Cookies. Betrieben von einer natürlichen Person.
- Nutzer sind nur Trainer und Administratoren mit Konto. Konten entstehen nur per Einladung; Spieler und Eltern haben keine Konten.
- Dienstleister: Supabase (Datenbank, Anmeldung, Dateien; PROD-Region Irland), GitHub Pages (Auslieferung der App), Brevo (Einladungs- und Anmeldemails), Cloudflare (nur DNS), STRATO (Domain, Postfach).
- **Arbeitsannahme Rollen:** Der Verein ist Verantwortlicher für die Spieler- und Mannschaftsdaten, der Betreiber Auftragsverarbeiter (AVV D04). Für den Webauftritt und eigene Zwecke ist der Betreiber selbst Verantwortlicher.

## 2. Unterlagen

| Nr. | Dokument | Datei |
|---|---|---|
| D01 | Impressum | `rechtspaket/D01_Impressum_v0.6.md` |
| D02 | Datenschutzerklärung | `rechtspaket/D02_Datenschutzerklaerung_v0.7.md` |
| D03 | Nutzungsbedingungen | `rechtspaket/D03_Nutzungsbedingungen_v0.6.md` |
| D04 | Auftragsverarbeitungsvertrag mit Anlagen | `rechtspaket/D04_AVV_v0.6.md` |
| D05 | Spieler- und Elterninformation (Vorlage für Vereine) | `rechtspaket/D05_Spieler_Elterninformation_v0.7.md` |
| D06 | Einwilligungen (Vorlage für Vereine) | `rechtspaket/D06_Einwilligungen_v0.6.md` |
| D07 | Aufbewahrungs- und Löschfristenmatrix 1.0 | `D07_LOESCHFRISTENMATRIX_V1_0.md` |
| – | Entscheidungen T01–T05 | `KADASSIST_DATENSCHUTZ_ENTSCHEIDUNGEN.md` |

Die Fassungen 0.2 (17.11.2026) liegen zum Vergleich daneben; Änderungen in 0.6 sind mit ‹0.6› markiert.

## 3. Offene Fragen

### A. Grundmodell und Pflichten

| Nr. | Frage | Fundstelle |
|---|---|---|
| J-01 | Trägt das Rollenmodell (Verein Verantwortlicher, Betreiber Auftragsverarbeiter) für alle Datenflüsse? Ausnahmen? | D02 Abschn. 2; D04; Offene Punkte 5 |
| J-02 | Der Betreiber gibt die Löschfristen für alle Vereine einheitlich vor und führt sie aus (T02). Ist das mit der Rolle als Auftragsverarbeiter vereinbar, und reicht die AVV-Klausel „Abschluss = Weisung, diese Fristen anzuwenden“? | D02 Abschn. 2; D04 Ziff. 12 |
| J-03 | Betreiber-Zugriff über die Rolle „Superadmin“ (Vereine anlegen, einladen, Bereiche einsehen): Genügt die Beschreibung, oder muss der Zugriff eingeschränkt, protokolliert oder je Fall angekündigt werden? | D03 Abschn. 4 Abs. 3; D04 Ziff. 3 |
| J-04 | Rechtsgrundlagen je Verarbeitung und Altersgruppe (Verein), Rolle von Art. 8 DSGVO | D02 Abschn. 5–6; D05; D06 |
| J-05 | Ist ein Datenschutzbeauftragter zu benennen (§ 38 BDSG)? | Offene Punkte 5 |
| J-06 | Ist eine Datenschutz-Folgenabschätzung nötig (Kinderdaten, Fotos)? | D02 Prüfliste; Offene Punkte 5 |
| J-07 | Verzeichnis der Verarbeitungstätigkeiten des Betreibers (Inhalt) | D02 Abschn. 5 |

### B. Impressum und Verbraucherrecht

| Nr. | Frage | Fundstelle |
|---|---|---|
| J-08 | Gilt die Impressumspflicht nach § 5 DDG für ein kostenloses, werbefreies Angebot einer Privatperson? | D01 |
| J-09 | Muss neben der E-Mail ein zweiter schneller Kontaktweg angegeben werden? | D01 |
| J-10 | Reicht eine eigene Seite ohne Anmeldung, verlinkt auf Anmelde- und Einladungsseite und im Menü, für „leicht erkennbar, unmittelbar erreichbar“? | D01 Hinweis 6 |
| J-11 | Verbraucherstreitbeilegung (§ 36 VSBG): Angabe nötig? | D01; D03 |
| J-12 | § 18 Abs. 2 MStV einschlägig? (Arbeitsannahme: nein) | D01 |

### C. Nutzungsbedingungen

| Nr. | Frage | Fundstelle |
|---|---|---|
| J-13 | Vertragspartner: Verein, einzelner Nutzer oder beide? | D03 Interne Hinweise |
| J-14 | Einbeziehung beim Einladen: genügt ein Hinweis mit Link, oder ist eine Zustimmung mit Speicherung (Datum, Version) nötig? (B-F5; bestimmt, ob die App erweitert werden muss) | D03 Abschn. 3 |
| J-15 | Einordnung nach §§ 327 ff. BGB (digitale Dienste, unentgeltlich), AGB-Kontrolle §§ 305 ff. BGB, Haftungsregelung | D03 Abschn. 10; Interne Hinweise |
| J-16 | Beendigung durch einen Verein: Ablauf der Rückgabe/Löschung aller Vereinsdaten (technisch noch keine Funktion) | D03 Abschn. 7 Abs. 4; D04 Anlage 4 |

### D. Endgerät, Dienstleister, Übermittlungen

| Nr. | Frage | Fundstelle |
|---|---|---|
| J-17 | Browser-Speicher (Anmeldesitzung, Farbschema, „Neuigkeiten gesehen“): ohne Einwilligung zulässig nach § 25 TDDDG? | D02 Abschn. 9 |
| J-18 | Supabase, GitHub, Brevo: Verträge/DPA, Unterauftragsverarbeiter, Drittlandübermittlungen; GitHub-DPA abhängig vom Tarif | D02 Abschn. 3, 10; D04 Anlage 3 |
| J-19 | STRATO-Postfach für Betroffenenanfragen: Einordnung | D04 Anlage 3 |

### E. Löschfristen und ihre Umsetzung

| Nr. | Frage | Fundstelle |
|---|---|---|
| J-20 | D07 insgesamt, insbesondere mehrjährige Speicherung nach Ausscheiden (3 Kalenderjahre Stammdaten, 2/3 Jahre Saisondaten) | D07; Offene Punkte 5 |
| J-21 | Löschen statt Anonymisieren bei Saisondaten (T04) | Entscheidungen T04; L5 |
| J-22 | Wöchentliche Prüfung, Löschung erst nach Freigabe: Ist der Verzug von bis zu gut einer Woche nach Fristende noch fristgerecht, und muss er im Text stehen? | D02 Abschn. 11; Zeitplan-Konzept |
| J-23 | Öffentliche GitHub-Protokolle der Prüfläufe (nur ja/nein) – unbedenklich? | Zeitplan-Konzept Z-F5 |
| J-24 | Sicherungsdateien auf Geräten der Administratoren enthalten ggf. gelöschte Daten (z. B. Fotos, Namen); KadAssist verhindert nur das Zurückspielen. Genügt die Information (D07 Zusatzregel 7)? *Technisch geklärt 29.12.2026:* Ein Foto kommt über die Wiederherstellung nie zurück, auch nicht nach Entfernen von Hand (`docs/e21-rechtstexte/j24-foto-wiederherstellung/ERGEBNIS.md`); offen bleibt nur die Kopie in der Sicherungsdatei selbst. | D02 Abschn. 11; D06 interner Hinweis; L3, L6a, L7 |
| J-25 | Einladungen: „90 Tage ab Einladung“ statt „ab Ablauf“ | L4 |
| J-26 | Wiederherstellungs- und Rollenprotokolle nach 12 Monaten löschen – genügt das der Nachweispflicht des Vereins? | L4 |
| J-27 | Saisonabschluss- und Sperrprotokolle nach 3 Jahren löschen oder länger für Rechtsansprüche? Fristbeginn für Termine ohne Saison | L5 |
| J-28 | Notizen: 12 Monate ab letzter Änderung ausreichend bei sensiblen Inhalten? | L6a |
| J-29 | Konten: Fristbeginn „Ende der letzten Berechtigung“; Namenskopien in Protokollen bis zu deren Frist; Trainerangaben früher entfernt; Hinweis an die Person vor der Löschung? | L7 |
| J-30 | Superadmin-Sicherungstabelle ohne festes Löschdatum (Entscheidung L7-F8: bleibt vorerst) | Offene Punkte 5 |
| J-31 | In-App-Benachrichtigungen (Fristen 30/90 Tage, sofort bei Rollenentzug) | D07 Ergänzung 19.12.2026 |

### F. Fotos und Kinder

| Nr. | Frage | Fundstelle |
|---|---|---|
| J-32 | Interne Spielerfotos: Einwilligung oder andere Rechtsgrundlage? Altersgrenzen und Einbeziehung der Kinder (Versionen A/B/C) | D05; D06 |
| J-33 | Bildmetadaten (z. B. Standort) beim Hochladen – technisch zu prüfen, ggf. entfernen | D02 Abschn. 8 |

### G. Nachtrag 29.12.2026 – Saisonplanung (E04 Paket 5)

| Nr. | Frage | Fundstelle |
|---|---|---|
| J-34 | Trainer der künftigen Mannschaft sehen einen geplanten Wechsel (Name, bisherige Mannschaft) schon vor dem Wechsel. Von der Rechtsgrundlage des Vereins gedeckt? Müssen Spieler/Eltern **vor** der ersten Planung informiert sein? (Die Funktion ist seit 29.12.2026 in PROD.) | D02 0.7 Abschn. 4.8, 7; D05 0.7 |
| J-35 | Sterne, Karten und Sperren nach 3 Monaten statt 3 Jahren löschen – ausreichend für Nachweise bei Sperren? | D07 (27.12.2026); D02 0.7 Abschn. 11 |

## 4. Was noch vom Betreiber kommt (keine Rechtsfrage)

- Name und ladungsfähige Anschrift (B-F1); Betreiber- und Gewerbestatus.
- Wer prüft juristisch, bis wann (B-F7).
- Wie sich ein Verein anmeldet und wer die Vertretungsbefugnis bestätigt (D03 Abschn. 1).
- Technische Nachweise für die TOM (D04 Anlage 2), u. a. Sicherungszyklus bei Supabase, erneute Sicherheitsprüfung.

## 5. Bereits geklärt (zur Information)

- Kontakt-E-Mails `kontakt@kadassist.de` und `datenschutz@kadassist.de`: eingerichtet, Empfang und Versand getestet (25.12.2026).
- Keine Übermittlung an Google Fonts oder jsDelivr mehr (seit 24.12.2026).
- Alle Bilder privat (seit November 2026).
- Cloudflare: nur DNS, kein Proxy (24.12.2026).
- Testumgebung enthält nur synthetische Daten (25.12.2026).
