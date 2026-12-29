Entwurfsfassung 0.7 \| Stand: 29.12.2026 \| Grundlage: Entwurfsfassung 0.6 vom 24.12.2026 (`D02_Datenschutzerklaerung_v0.6.md`)

> ***Veröffentlichungssperre:** Diese Erklärung ist ein Entwurf. Sie darf erst veröffentlicht werden, wenn die Platzhalter gefüllt, die Dienstleisterverträge geprüft und die juristische Prüfung abgeschlossen ist. Keine Rechtsberatung.*

## Arbeitshinweise zu Fassung 0.7 – nicht veröffentlichen

- **Ziel von 0.7:** Die Saisonplanung aus E04 Paket 5 (seit 29.12.2026 in PROD) und die D07-Ergänzungen vom 27.12.2026 aufnehmen. Absätze, die gegenüber 0.6 neu oder geändert sind, beginnen mit **‹0.7›**. Die Markierungen ‹0.6› bleiben stehen (Änderungen gegenüber 0.2).
- **Wichtig:** Laut Release-Plan E04 Paket 5 (Abschnitt 3, Punkt 1) sollten Vereine und Eltern diese Information vor dem Start haben. Der Product Owner hat am 29.12.2026 entschieden, unabhängig von den Texten zu starten. Die Information steht also noch aus.

| Abschnitt | Änderung gegenüber 0.6 | Beleg im Repository |
|---|---|---|
| 4.8 (neu) | Geplante Mannschaftswechsel und Protokoll der Sammelwechsel | `docs/E04_TECHNIKKONZEPT_PAKET_5_SAISONPLANUNG.md`; Migration `20261229180000_e04_paket_5a_season_plan_prod.sql` |
| 7 | Wer die Planung sieht: Vereinsadmin plant, Trainer und Mannschaftsadmins beider Mannschaften sehen sie vorab (T-29 B, T-34 A, T-40 A) | Technikkonzept Paket 5, Abschnitte 3 und 5 |
| 11 | Fristen der Planung und des Protokolls (umgesetzt, 5c); Sterne, Karten und Sperren 3 Monate nach Saisonende statt 3 Jahre; Protokolle zum Saisonabschluss 3 Jahre (K1–K5); L5 nicht mehr durch fehlende Saisonzuordnung blockiert | `D07_LOESCHFRISTENMATRIX_V1_0.md` (27.12.2026); `docs/e04-paket-5c/README.md`; `docs/e21-loeschfristen/l5c/` |
| 6 | Hinweis: Planung betrifft vor allem Kinder | – |

## Arbeitshinweise zu Fassung 0.6 – nicht veröffentlichen

- **Ziel von 0.6:** Die technischen Angaben auf den Stand vom 24.12.2026 bringen. Rechtliche Wertungen aus 0.2 bleiben stehen. Neue Wertungen werden nicht getroffen; was zu entscheiden ist, ist als **„juristisch zu prüfen“** gekennzeichnet.
- **Markierung:** Absätze, die gegenüber 0.2 neu oder inhaltlich geändert sind, beginnen mit **‹0.6›**. Ohne Markierung = Wortlaut aus 0.2.
- **Platzhalter** in eckigen Klammern bleiben, bis der Betreiber die Angaben liefert (`../OFFENE_PUNKTE_RECHT.md`, Abschnitte 1 und 2).
- **Nicht neu geprüft:** Die Supabase-Regionen wurden am 17.11.2026 festgestellt und seither nicht erneut gelesen. Auch die Supabase-Sicherungen auf dem Server (Free-Plan) sind nicht bestätigt.

| Abschnitt | Änderung gegenüber 0.2 | Beleg im Repository |
|---|---|---|
| 3 | Brevo (E-Mail-Versand) und Cloudflare (DNS) als Dienstleister ergänzt; Google Fonts und jsDelivr entfallen (B1, PROD seit 24.12.2026) | `PROJECT_CONTEXT.md` (Hosting, DNS, Brevo); `docs/e21-rechtstexte/b1-lokale-ressourcen/ANFORDERUNG.md` |
| 4 | Datenkategorien ergänzt: Mannschaftszugehörigkeit über Zeiträume und Wechsel (E24), Saisons (E04), In-App-Benachrichtigungen (E22), Sicherungs- und Wiederherstellungsprotokolle (AP-BR02), Löschprotokolle (E21) | `docs/legal/D07_BESTANDSAUFNAHME_2026-12-19.md`; `docs/E22_BENACHRICHTIGUNGEN_SPEZIFIKATION.md` |
| 8 | Alle Bilder liegen privat; Spielerfotos im privaten Speicher statt in der Datenbank | Entscheidungsregister T01; IMG-SEC-01 bis -04 |
| 9 | Speicher im Browser konkret benannt; kein Service Worker aktiv; keine Cookies der App | `index.html` (lesend, 24.12.2026) |
| 11 | Fristen aus D07 und Stand der automatischen Löschung (L0–L4, L6a, L7 in Betrieb; L5, L6b offen); wöchentliche Prüfung | `docs/e21-loeschfristen/`, `DB_MIGRATION_LOG.md` |
| 1, 11, 12 | Datenschutzkontakt `datenschutz@kadassist.de` eingesetzt (Freigabe Product Owner 25.12.2026, B-F10; Empfang und Versand getestet) | `../OFFENE_PUNKTE_RECHT.md` Abschnitt 1 |
| 14 | Sicherheitsangaben aktualisiert (private Bilder, verschlüsselte Sicherungsdateien) | T01; AP-BR02 |
| Anhang | „Technische Konkretisierung 0.2“ durch „Technischer Stand 24.12.2026“ ersetzt; überholte Befunde entfernt | `../OFFENE_PUNKTE_RECHT.md` Abschnitt 6 |

---

## 1. Verantwortlicher und Kontakt

Für den Betrieb der Plattform KadAssist und die nachfolgend ausdrücklich als eigene Verarbeitung beschriebenen Vorgänge ist verantwortlich:

\[Vorname Nachname\]

\[ladungsfähige Anschrift\]

‹0.6› E-Mail: datenschutz@kadassist.de

KadAssist wird zunächst von einer natürlichen Person betrieben. Die Anwendung wird kostenlos und ohne Werbung angeboten.

‹0.6› Internetadresse der Anwendung: https://kadassist.de

## 2. Welche Rolle hat der Verein?

Wenn ein Verein KadAssist zur Organisation seiner Mannschaften einsetzt, bestimmt der Verein grundsätzlich Zwecke und wesentliche Mittel der Verarbeitung der Spieler- und Mannschaftsdaten. Der jeweilige Verein ist insoweit regelmäßig Verantwortlicher im Sinne von Art. 4 Nr. 7 DSGVO.

Der Betreiber von KadAssist verarbeitet diese Daten im vereinbarten Umfang grundsätzlich als Auftragsverarbeiter nach Art. 4 Nr. 8 und Art. 28 DSGVO. Vor Beginn der Verarbeitung wird mit jedem nutzenden Verein eine gesonderte Auftragsverarbeitungsvereinbarung geschlossen.

Die Rollenverteilung ist für jeden Verarbeitungsvorgang zu prüfen. Für eigene Zwecke – beispielsweise die Verwaltung der eigenen Betreiberkontakte oder bestimmte eigene Sicherheits- und Missbrauchsvorgänge – kann der Betreiber selbst Verantwortlicher sein. Eine gemeinsame Verantwortlichkeit nach Art. 26 DSGVO wird nicht pauschal angenommen; sie kommt nur in Betracht, wenn die Beteiligten Zwecke und wesentliche Mittel tatsächlich gemeinsam festlegen.

‹0.6› **Juristisch zu prüfen:** Die Löschfristen sind für alle Vereine einheitlich vom Betreiber vorgegeben (Entscheidung T02) und werden vom Betreiber technisch ausgeführt. Ob das mit der Rolle als Auftragsverarbeiter vereinbar ist oder in der AVV als Weisung des Vereins abgebildet werden muss, ist zu prüfen.

Trainer und Mannschaftsadministratoren handeln bei der Nutzung der Vereinsbereiche grundsätzlich im Rahmen der vom Verein eingeräumten Befugnisse. Sie sind nicht allein deshalb selbst Verantwortliche, weil sie Daten in die App eingeben.

## 3. Technische Dienstleister

### 3.1 Supabase

Für Datenbank, Authentifizierung, Dateispeicher und Serverfunktionen wird Supabase eingesetzt. Nach dem Projektstand vom 17.11.2026 liegen die Supabase-Projekte in folgenden Regionen:

- PROD: EU West 1 (Irland)

- DEV: EU Central 1 (Frankfurt)

Diese Angaben beziehen sich auf die jeweilige Projektregion. Sie bedeuten nicht, dass sämtliche Support-, Telemetrie-, Abrechnungs- oder Unterauftragnehmerverarbeitungen ausschließlich in diesen Regionen stattfinden.

‹0.6› In der Testumgebung (DEV) werden nur synthetische Testdaten und Testkonten verwendet (bestätigt vom Product Owner am 24.12.2026, B-F8).

Supabase ist im Verhältnis zum Betreiber hinsichtlich der vom Betreiber bzw. Verein übermittelten Anwendungsdaten grundsätzlich als Auftragsverarbeiter einzuordnen, soweit Supabase diese Daten nach Weisung verarbeitet. Die konkrete Vertrags- und Unterauftragsverarbeiterkette einschließlich des jeweils geltenden Data Processing Addendum (DPA) ist vor Veröffentlichung zu verifizieren.

### 3.2 GitHub Pages und GitHub Actions

Die statischen Dateien der Web-Anwendung werden über GitHub Pages bereitgestellt. GitHub kann beim Abruf der Website technische Verbindungs- und Protokolldaten verarbeiten. Ob und in welchem Umfang GitHub dabei als Auftragsverarbeiter oder für bestimmte eigene Zwecke als eigenständig Verantwortlicher handelt, ist anhand der konkreten Vertragsbedingungen, Hosting-Konfiguration und Datenflüsse zu bestimmen.

‹0.6› Über GitHub Actions wird außerdem wöchentlich eine automatische Prüfung der Löschfristen angestoßen. Dabei werden keine Personendaten an GitHub übermittelt; das Protokoll enthält nur, ob etwas fällig oder unklar ist (ja/nein).

Es wird nicht behauptet, dass GitHub Zugriff auf die Supabase-Datenbank oder die darin gespeicherten Spielerprofile hat.

### 3.3 Brevo (E-Mail-Versand)

‹0.6› E-Mails zur Anmeldung und Einladung (z. B. Einladungslink, Passwort festlegen, Bestätigung einer neuen E-Mail-Adresse) werden über den E-Mail-Dienst Brevo versendet, den Supabase dafür als Versandweg (SMTP) nutzt. Dabei werden mindestens die E-Mail-Adresse der eingeladenen Person, der Inhalt der Mail mit dem persönlichen Link sowie Versand- und Zustellinformationen verarbeitet. Vertragsgesellschaft, AVV/DPA, Speicherdauer der Versandprotokolle und Unterauftragsverarbeiter von Brevo sind vor Veröffentlichung zu prüfen.

### 3.4 Cloudflare (DNS) und STRATO (Domain)

‹0.6› Die Domain kadassist.de ist bei STRATO registriert; die DNS-Einträge (Namensauflösung) werden bei Cloudflare verwaltet. Cloudflare leitet die Aufrufe der Website nicht über eigene Server, sondern verweist nur auf die Server von GitHub Pages; Cloudflare erhält daher keine Verbindungsdaten der Nutzer der Anwendung. E-Mails an Adressen unter kadassist.de werden bei STRATO empfangen.

### 3.5 Externe Schriften und Bibliotheken

‹0.6› Die Anwendung lädt keine Schriften oder Programmbibliotheken von fremden Servern nach; alle dafür nötigen Dateien werden von kadassist.de selbst ausgeliefert. Beim Öffnen der Anwendung entsteht daher keine Verbindung zu Google Fonts, jsDelivr oder ähnlichen Anbietern.

### 3.6 Weitere Empfänger

‹0.6› Weitere Dienstleister (Supportsystem, Fehlerüberwachung, Analyse, Werbung, CAPTCHA) werden nach dem Stand vom 24.12.2026 nicht eingesetzt.

## 4. Datenkategorien und Zwecke

Je nach Einrichtung durch den jeweiligen Verein und Nutzung der Funktionen können folgende Daten verarbeitet werden:

### 4.1 Benutzer- und Kontodaten

- Vor- und Nachname bzw. Anzeigename

- E-Mail-Adresse und Authentifizierungsdaten

- Profilbild/Avatar

- Benutzer-ID, Rollen und Berechtigungen

- Vereins- und Mannschaftszugehörigkeit

- ausgewählter Vereins- oder Mannschaftskontext

- ‹0.6› Datum, an dem die letzte Berechtigung endete (für die Kontolöschfrist)

Zwecke: Einrichtung und Verwaltung von Benutzerkonten, Authentifizierung, Zuordnung zu Vereinen und Mannschaften sowie Berechtigungsverwaltung.

‹0.6› Neue Nutzer erhalten ein Konto nur über eine Einladung durch einen berechtigten Administrator; eine freie Selbstregistrierung gibt es nicht.

### 4.2 Spieler-Stammdaten

- Name bzw. Vor- und Nachname

- Geburtsjahr

- Spielerfoto, sofern eingetragen

- Spielerpositionen

- bevorzugter Fuß

- sportliches Level

- Freitextnotizen, sofern der Verein diese Funktion nutzt

- Aktivitäts- bzw. Zuordnungsstatus

- ‹0.6› Datum der Deaktivierung (gilt als Ausscheiden für die Löschfristen) und Datum der letzten Änderung der Notiz

- ‹0.6› Zugehörigkeit zu Mannschaften über Zeiträume und Wechsel zwischen Mannschaften desselben Vereins

Zwecke: Mannschaftsverwaltung und sportliche Planung. Der Verein muss sicherstellen, dass nur erforderliche und zulässige Angaben eingetragen werden. Gesundheitsdaten, Diagnosen, Verletzungsdetails, Medikamentenangaben und sonstige besondere Kategorien personenbezogener Daten sollen nicht in Freitextfeldern erfasst werden.

### 4.3 Trainingsdaten

- Trainingsdatum, Uhrzeit, Dauer und Ort

- Trainingsserien und organisatorische Hinweise

- Zuordnung von Spielern und Trainern

- Rückmeldungen und Anwesenheitsstatus

- ‹0.6› Teameinteilungen im Training

- Trainingsbezogene Ereignisse (z. B. Verhalten, Sperren) und Korrektur-/Auditinformationen

Zwecke: Trainingsplanung, Rückmeldungsverwaltung, Anwesenheitsdokumentation und sportliche Organisation.

### 4.4 Spieltagsdaten

- Spieltermin, Anstoßzeit, Gegner, Ort und Spielart

- Verfügbarkeit und Rückmeldungen

- Kadernominierung und Zuordnung zu Teams

- Anwesenheitsstatus am Spieltag

- tatsächlicher Einsatzstatus

- Empfehlungsläufe und Rangfolgen der Kaderempfehlung

- organisatorische Begründungen und Änderungshistorien

Zwecke: Spieltagsorganisation, Kaderplanung, Nachvollziehbarkeit von Entscheidungen und sportliche Auswertung. Eine Kaderempfehlung ist eine Unterstützung der Trainerentscheidung und ersetzt diese nicht.

### 4.5 Vereins-, Rollen- und Protokolldaten

- Vereins- und Mannschaftszugehörigkeiten

- Vereins-, Mannschafts- und globale Rollen

- Berechtigungs- und Kontextwechsel

- Rollenänderungsprotokolle

- Auditdaten zu sportlichen Ereignissen, Sperren, Ausnahmen und Korrekturen

- ‹0.6› Saisons des Vereins und der Mannschaften sowie Saisonabschlüsse

Zwecke: Mandantentrennung, Zugriffskontrolle, Administration und Nachvollziehbarkeit sicherheits- bzw. organisationsrelevanter Änderungen.

### 4.6 In-App-Benachrichtigungen

‹0.6› Die Anwendung zeigt Benachrichtigungen innerhalb der App an, z. B. wenn ein Training abgesagt oder verschoben, ein Spieltag angelegt oder ein Kader festgelegt wurde, oder wenn sich die eigene Rolle geändert hat. Gespeichert werden Empfänger, Mannschaft, Ereignis, auslösende Person, Zeitpunkt und ob die Nachricht gelesen wurde. Es gibt keine Push-Nachrichten und keine Benachrichtigungen per E-Mail.

Zwecke: Information der Trainer und Administratoren über Änderungen in ihrer Mannschaft.

### 4.7 Sicherungen, Wiederherstellungen und Löschprotokolle

‹0.6› Berechtigte Administratoren können eine Sicherung der Mannschafts- bzw. Vereinsdaten als verschlüsselte Datei auf ihr Gerät herunterladen und daraus wiederherstellen. Zu Wiederherstellungen werden Protokolle (Zeitpunkt, auslösende Person, Ergebnis) gespeichert. Zu den automatischen Löschläufen werden nur Anzahlen und Zeitpunkte protokolliert; zusätzlich wird für fristgerecht gelöschte Einträge nur deren technische Kennung, Kategorie und das Löschdatum aufbewahrt, damit eine spätere Wiederherstellung gelöschte Daten nicht zurückbringt (Entscheidung T05).

Zwecke: Datensicherung, Nachvollziehbarkeit, Durchsetzung der Löschfristen.

### ‹0.7› 4.8 Geplante Mannschaftswechsel zur neuen Saison

Vereinsadministratoren können vor Beginn einer neuen Saison planen, welcher Spieler in welche Mannschaft des Vereins wechseln soll, und die Wechsel dann gesammelt ausführen.

- je geplantem Wechsel: Spieler, geplante neue Mannschaft, betroffene Saison, wer den Eintrag angelegt oder geändert hat und wann;

- Protokoll eines ausgeführten Sammelwechsels: Saison, Zeitpunkt, ausführende Person, Anzahl der Spieler je Wechsel „von Mannschaft → nach Mannschaft“; **keine Spielernamen**. Die einzelnen Wechsel stehen bei den Spielern (Abschnitt 4.2).

Zwecke: Planung der Mannschaften für die neue Saison und Nachvollziehbarkeit des Sammelwechsels. Die Planung wird nicht in Sicherungsdateien aufgenommen und nicht wiederhergestellt.

## 5. Rechtsgrundlagen

Die Rechtsgrundlage für die Verarbeitung von Spieler- und Mannschaftsdaten legt grundsätzlich der jeweilige Verein als Verantwortlicher fest. In Betracht kommen – abhängig von Satzung, Mitgliedschaftsverhältnis, konkretem Organisationszweck und tatsächlicher Erforderlichkeit – insbesondere:

- Art. 6 Abs. 1 lit. b DSGVO, soweit die Verarbeitung zur Erfüllung eines Vertrags mit der betroffenen Person erforderlich ist;

- Art. 6 Abs. 1 lit. f DSGVO, soweit ein berechtigtes Interesse des Vereins besteht und keine überwiegenden Interessen oder Grundrechte der betroffenen Person entgegenstehen;

- Art. 6 Abs. 1 lit. a DSGVO für freiwillige Zusatzfunktionen, sofern eine wirksame, informierte und freiwillige Einwilligung eingeholt wird;

- gegebenenfalls Art. 6 Abs. 1 lit. c DSGVO, soweit eine konkrete gesetzliche Pflicht besteht.

Keine dieser Rechtsgrundlagen gilt pauschal für sämtliche Datenfelder und Funktionen. Der Verein muss die Rechtsgrundlage je Verarbeitungsvorgang prüfen und dokumentieren.

Der Betreiber stützt eigene Verarbeitungsvorgänge – soweit einschlägig – auf Art. 6 Abs. 1 lit. b, lit. c oder lit. f DSGVO. Die konkrete Zuordnung ist in einem eigenen Verzeichnis der Verarbeitungstätigkeiten zu dokumentieren.

**Besondere Kategorien personenbezogener Daten nach Art. 9 DSGVO:** KadAssist ist nicht dafür vorgesehen, Gesundheitsdaten oder andere besondere Kategorien personenbezogener Daten zu verarbeiten. Werden solche Angaben dennoch in Freitextfeldern erfasst, ist dies zu unterlassen bzw. zu löschen und der Vorgang gesondert zu prüfen.

## 6. Kinder und Jugendliche

‹0.7› Auch die Saisonplanung (Abschnitt 4.8) betrifft überwiegend Kinder: Sie enthält vorläufige Entscheidungen darüber, in welcher Mannschaft ein Kind künftig spielen soll.

KadAssist wird auch zur Organisation von Jugendmannschaften eingesetzt. ‹0.6› Die Spielerdaten werden durch Trainer bzw. Administratoren verwaltet; Spieler und Eltern haben keine eigenen Konten.

Die Altersgrenze aus Art. 8 DSGVO betrifft bestimmte Einwilligungen bei direkt an Kinder angebotenen Diensten der Informationsgesellschaft. Sie ist keine pauschale Altersgrenze für jede Verarbeitung von Kinderdaten. Die jeweils verantwortliche Stelle muss die passende Rechtsgrundlage und gegebenenfalls die Vertretungsbefugnis der Erziehungsberechtigten prüfen.

Informationen müssen Kindern in einer verständlichen, altersgerechten Form zur Verfügung gestellt werden. Die Einbindung der Erziehungsberechtigten richtet sich nach der konkreten Verarbeitung und den gesetzlichen Vertretungsregeln. ‹0.6› Vorlagen für Vereine: D05 (Spieler- und Elterninformation), D06 (Einwilligungen).

## 7. Sichtbarkeit und Zugriff

Der Zugriff auf Vereins- und Mannschaftsdaten ist rollen- und kontextbezogen vorgesehen. Die Anwendung verwendet Rollen- und Rechteverwaltung sowie Row Level Security (RLS) in Supabase.

Der Verein muss die Berechtigungen seiner Trainer und Administratoren aktuell halten. Eine Vereins- oder Mannschaftszugehörigkeit soll keinen Zugriff auf Daten anderer Vereine oder Mannschaften eröffnen.

‹0.7› **Geplante Mannschaftswechsel:** Planen und ausführen können nur Vereinsadministratoren (und der Betreiber in seiner Administratorrolle). Trainer und Mannschaftsadministratoren der bisherigen **und** der geplanten neuen Mannschaft sehen schon vor dem Wechsel, welcher Spieler kommen bzw. gehen soll: nur den Namen und die jeweils andere Mannschaft. Die Anzeige ist als vorläufig gekennzeichnet und mit dem Hinweis „Bitte behandle diese Planung vertraulich.“ versehen. Es gibt dazu keine Benachrichtigung. Trainer können die Planung nicht ändern.

‹0.7› **Juristisch zu prüfen:** ob die Einsicht der Trainer der künftigen Mannschaft vor dem Wechsel von der Rechtsgrundlage des Vereins gedeckt ist (der Verein bestätigt sie), und ob Spieler bzw. Eltern vorher informiert werden müssen.

\[PRÜFEN: Welche konkreten Datenfelder sind für Trainer, Mannschaftsadministratoren, Vereinsadministratoren und Super-Administratoren sichtbar? Rollenmatrix als Anlage/Link ergänzen.\]

## 8. Fotos und Profilbilder

Spieler- und Profilbilder können personenbezogene Daten darstellen. Bei Kindern ist besonders sorgfältig zu prüfen, ob und auf welcher Grundlage ein Foto innerhalb eines begrenzten Mannschaftskreises angezeigt oder außerhalb der App veröffentlicht werden darf.

‹0.6› Spielerfotos, Profilbilder und Vereinslogos werden in nicht öffentlichen Speicherbereichen abgelegt. Sie sind nur nach Anmeldung und Berechtigungsprüfung abrufbar; die App zeigt sie über zeitlich begrenzte Links an. Spielerfotos werden vor dem Hochladen verkleinert. Ein Spielerfoto wird 30 Tage nach dem Ausscheiden des Spielers gelöscht, ein Profilbild mit dem Konto (siehe Abschnitt 11).

Eine interne Anzeige in KadAssist ist nicht automatisch eine Einwilligung zur Veröffentlichung auf Websites, Social Media, in Presse oder sonstigen öffentlichen Kanälen. Eine öffentliche Veröffentlichung benötigt eine gesonderte Prüfung und – soweit als Rechtsgrundlage gewählt – eine separate freiwillige Einwilligung.

\[PRÜFEN: Bildmetadaten (z. B. Standortdaten im Foto) beim Hochladen.\]

## 9. Cookies, Local Storage und Endgerätezugriffe

‹0.6› KadAssist setzt keine Cookies und keine Analyse-, Werbe- oder Trackingdienste ein. Im Speicher des Browsers (Local Storage) legt die Anwendung ab:

- ‹0.6› die Anmeldesitzung (damit man angemeldet bleibt; Standardverhalten der Supabase-Bibliothek);

- ‹0.6› das gewählte Farbschema (hell, dunkel oder wie das Gerät);

- ‹0.6› ob der Hinweis auf Neuigkeiten der App bereits gesehen wurde.

‹0.6› Ein Service Worker oder Offline-Speicher wird nicht verwendet.

Soweit Informationen auf dem Endgerät gespeichert oder ausgelesen werden, ist § 25 TDDDG zu beachten. Eine Einwilligung ist grundsätzlich erforderlich, es sei denn, der Vorgang ist für die Übertragung einer Nachricht oder für einen vom Nutzer ausdrücklich gewünschten digitalen Dienst unbedingt erforderlich.

‹0.6› **Juristisch zu prüfen:** ob die drei Einträge als unbedingt erforderlich gelten (Anmeldesitzung naheliegend; Farbschema und „Neuigkeiten gesehen“ als vom Nutzer gewünschte Funktionen).

## 10. Empfänger und Drittlandübermittlungen

Empfänger können – je nach konkreter Verarbeitung – der jeweilige Verein, berechtigte Trainer und Administratoren sowie technische Dienstleister sein (Abschnitt 3).

‹0.6› Bei Supabase, GitHub und Brevo sind die jeweils geltenden Vertragsbedingungen, Unterauftragsverarbeiterlisten, Speicherorte und Drittlandübermittlungsmechanismen zu prüfen. Eine Übermittlung in ein Drittland darf nur unter den Voraussetzungen der Art. 44 ff. DSGVO erfolgen, beispielsweise auf Grundlage eines Angemessenheitsbeschlusses oder geeigneter Garantien nach Art. 46 DSGVO.

\[PLATZHALTER: konkrete Unterauftragsverarbeiter, Länder, Übermittlungsmechanismen, DPA-Fassungen und ggf. ergänzende Maßnahmen eintragen.\]

## 11. Speicherdauer und Löschung

‹0.6› Für alle KadAssist-Vereine gelten einheitliche, zentral vorgegebene Aufbewahrungs- und Löschfristen (Löschfristenmatrix D07, Version 1.0 mit Ergänzungen). Einzelne Vereine können sie in der Anwendung nicht ändern.

| Daten | Frist | Automatische Löschung (‹0.7› Stand 29.12.2026) |
|---|---|---|
| ‹0.6› Spieler-Stammdaten | 3 volle Kalenderjahre nach Ausscheiden (Deaktivierung) | noch nicht umgesetzt (Paket L6b) |
| ‹0.6› Trainingsanwesenheit und Rückmeldungen | 2 Jahre nach Saisonende | noch nicht umgesetzt (Paket L5) |
| ‹0.6› Spieltage, Verfügbarkeit, Nominierungen, Einsätze und sportliche Historie ‹0.7› (ohne Sterne, Karten und Sperren) | 3 Jahre nach Saisonende | noch nicht umgesetzt (Paket L5) |
| ‹0.7› Sterne, Karten und Sperren mit Ausnahmen und Protokollen | 3 Monate nach Saisonende | noch nicht umgesetzt (Paket L5c; Entwurf) |
| ‹0.7› Protokolle zum Saisonabschluss (nur Anzahlen) | 3 Jahre nach Saisonende | noch nicht umgesetzt (Paket L5) |
| ‹0.7› Geplante Mannschaftswechsel | sofort nach der Ausführung bzw. mit dem Saisonabschluss; spätestens 3 Monate nach Ende der geplanten Saison | umgesetzt (E04 Paket 5a/5c) |
| ‹0.7› Protokoll der Sammelwechsel (nur Anzahlen) | 12 Monate nach der Ausführung | umgesetzt (E04 Paket 5c) |
| ‹0.6› Spielerfotos | 30 Tage nach Ausscheiden | umgesetzt (L6a) |
| ‹0.6› Notizen zum Spieler | 12 Monate nach letzter Änderung, spätestens 30 Tage nach Ausscheiden | umgesetzt (L6a) |
| ‹0.6› Benutzerkonten mit Profilbild | 30 Tage nach Ende der letzten Berechtigung | umgesetzt (L7) |
| ‹0.6› Nicht angenommene Einladungen | 90 Tage | umgesetzt (L4) |
| ‹0.6› Rollenänderungs-, Sicherheits- und Löschprotokolle | 12 Monate | umgesetzt (L4) |
| ‹0.6› In-App-Benachrichtigungen | gelesen: 30 Tage nach dem Lesen; ungelesen: 90 Tage; sofort bei Entzug der Mannschaftsrolle | umgesetzt (E22) |
| ‹0.6› Temporäre Exporte auf dem Server | 7 Tage | entfällt: Sicherungen werden direkt auf das Gerät geladen und nicht auf dem Server abgelegt |
| ‹0.6› Datenbank-Sicherungen beim Hoster | höchstens 35 Tage | \[PRÜFEN: tatsächlicher Sicherungszyklus bei Supabase\] |

‹0.6› Ob Daten fällig sind, wird wöchentlich automatisch geprüft. Die Löschläufe selbst werden derzeit vom Betreiber nach Prüfung des Ergebnisses ausgelöst; zwischen Fristablauf und Löschung können daher einige Tage liegen. **Juristisch zu prüfen:** ob diese Verzögerung mit der Frist vereinbar ist und hier genannt werden muss.

‹0.6› Sicherungsdateien, die ein Administrator auf sein Gerät heruntergeladen hat, liegen außerhalb von KadAssist; für ihre Aufbewahrung und Löschung ist der Verein verantwortlich. Wird aus einer älteren Sicherungsdatei wiederhergestellt, werden bereits fristgerecht gelöschte Einträge nicht zurückgeholt.

Die Standardfristen müssen den Grundsatz der Speicherbegrenzung nach Art. 5 Abs. 1 lit. e DSGVO umsetzen. Personenbezogene Daten dürfen nicht länger identifizierbar gespeichert werden, als es für die festgelegten Zwecke erforderlich ist, sofern keine gesetzliche Pflicht oder ein anderer tragfähiger Rechtsgrund eine weitere Speicherung verlangt. Betroffenenrechte, insbesondere das Recht auf Löschung nach Art. 17 DSGVO, bleiben unberührt.

Ein Löschanspruch, wirksamer Widerruf oder Wegfall des Zwecks kann eine frühere Löschung erfordern. Gesetzliche Aufbewahrungspflichten oder notwendige Rechtsverteidigung können im Einzelfall eine eng begrenzte, dokumentierte und gesperrte Ausnahme rechtfertigen.

Die einheitlichen Standardfristen sind eine KadAssist-weite organisatorische Vorgabe und keine Behauptung, dass das Gesetz für jede Datenkategorie eine feste Anzahl von Monaten oder Jahren vorschreibt.

‹0.6› Die Funktion „Konto löschen“ ist in der Anwendung derzeit nicht freigeschaltet. Wer sein Konto vorzeitig löschen lassen möchte, wendet sich an datenschutz@kadassist.de bzw. den zuständigen Verein.

Der Verein bleibt Verantwortlicher für die Verarbeitung seiner Vereinsdaten und muss die Rechtmäßigkeit der Zwecke und Datenkategorien sicherstellen. Der Betreiber setzt die für KadAssist festgelegten Standardfristen im Rahmen der AVV und der dokumentierten technischen Umsetzung um. Gesetzliche Pflichten des jeweiligen Vereins, die außerhalb von KadAssist entstehen, bleiben davon unberührt.

## 12. Betroffenenrechte

Betroffene Personen haben nach Maßgabe der DSGVO insbesondere Rechte auf:

- Auskunft (Art. 15);

- Berichtigung (Art. 16);

- Löschung (Art. 17);

- Einschränkung der Verarbeitung (Art. 18);

- Datenübertragbarkeit (Art. 20);

- Widerspruch (Art. 21);

- Beschwerde bei einer Datenschutzaufsichtsbehörde (Art. 77).

Soweit der Verein Verantwortlicher ist, sind Anfragen zu den Vereins- und Spielerdaten grundsätzlich an den Verein zu richten: \[Kontakt des jeweiligen Vereins ergänzen\]. Der Betreiber unterstützt den Verein im Rahmen der AVV.

Für eigene Verarbeitungsvorgänge des Betreibers können Betroffene sich an ‹0.6› datenschutz@kadassist.de wenden.

## 13. Datenschutzverletzungen

Der Betreiber informiert den jeweils betroffenen Verein im Rahmen der AVV unverzüglich über bekannt gewordene Verletzungen des Schutzes personenbezogener Daten, soweit diese vom Auftragsverarbeitungsverhältnis betroffen sind. Die gesetzliche Meldepflicht gegenüber der Aufsichtsbehörde liegt grundsätzlich beim Verantwortlichen.

## 14. Datensicherheit

KadAssist verwendet Supabase mit rollenbasierter Rechteverwaltung und Row Level Security (RLS). ‹0.6› Die Verbindung zur Anwendung und zum Backend ist verschlüsselt (HTTPS). Bilder liegen in nicht öffentlichen Speicherbereichen (Abschnitt 8). Sicherungsdateien werden verschlüsselt erstellt. Serverseitige Schlüssel werden nur in Serverfunktionen verwendet. Die konkrete Umsetzung der technischen und organisatorischen Maßnahmen wird in der AVV-Anlage beschrieben.

\[PRÜFEN: Verschlüsselung der gespeicherten Daten beim Hoster, Sicherungszyklus, MFA für administrative Zugänge, Protokollierung, Wiederherstellungstests, Berechtigungsreviews, Schutz vor bekannten kompromittierten Passwörtern, Sicherheitsupdates und Incident-Prozess. Keine Maßnahme behaupten, bevor sie belegt ist.\]

## 15. Änderungen dieser Datenschutzerklärung

Diese Datenschutzerklärung wird angepasst, wenn sich Funktionen, Datenverarbeitungen, Dienstleister oder rechtliche Anforderungen ändern. Die jeweils aktuelle Fassung ist unter \[URL Datenschutz, z. B. https://kadassist.de/datenschutz\] abrufbar.

## 16. Zuständige Datenschutzaufsichtsbehörde

Für Beschwerden ist die Aufsichtsbehörde zuständig, die sich nach dem Wohnsitz bzw. gewöhnlichen Aufenthaltsort der betroffenen Person, dem Arbeitsplatz oder dem Ort des mutmaßlichen Verstoßes richtet. Für den Betreiber ist – abhängig von seinem tatsächlichen Sitz – die zuständige Landesdatenschutzbehörde einzutragen.

\[PRÜFEN: Sitz des Betreibers und zuständige Aufsichtsbehörde.\]

## Interne Prüfliste zu D02 – nicht veröffentlichen

- Betreiberanschrift und Kontakt ergänzen; Kontakt-E-Mail einrichten und testen (`../OFFENE_PUNKTE_RECHT.md` Abschnitt 1).

- Verein als Verantwortlichen und Betreiber als Auftragsverarbeiter in jeder konkreten Konstellation verifizieren, auch für die zentral vorgegebenen Löschfristen (Abschnitt 2).

- Supabase: DPA, Unterauftragsverarbeiter, Region (neu lesen), Drittlandübermittlungen, Sicherungszyklus.

- GitHub Pages: Zugriffsdaten, Logs, Rollen und Vertragsgrundlage klären.

- ‹0.6› Brevo: Vertrag/AVV, Speicherdauer der Versandprotokolle, Unterauftragsverarbeiter.

- ‹0.6› Cloudflare: geklärt am 24.12.2026 – nur DNS, kein Proxy (alle 19 Einträge „DNS only“).

- ‹0.6› Abschnitt 3.5 nach Release B1 gekürzt (25.12.2026).

- Rollen-/Sichtbarkeitsmatrix erstellen.

- Zuständige Aufsichtsbehörde ergänzen.

- Verzeichnis der Verarbeitungstätigkeiten erstellen.

- Prüfen, ob eine Datenschutz-Folgenabschätzung nach Art. 35 DSGVO erforderlich ist.

- ‹0.6› Die Punkte „juristisch zu prüfen“ aus den Abschnitten 2, 9 und 11 klären.

# Anhang – Technischer Stand 24.12.2026 (nicht veröffentlichen)

‹0.6› Ersetzt die „Technische Konkretisierung – Prüfstand 17.11.2026“ aus Fassung 0.2. Grundlage: Dokumentation im Repository und lesende Durchsicht von `index.html` auf `develop`; keine neue Datenbank- oder Supabase-Abfrage für diese Fassung.

| Thema | Stand 17.11.2026 (Fassung 0.2) | Stand 24.12.2026 | Beleg |
|---|---|---|---|
| Profilbilder und Vereinslogos | öffentliche Buckets | privat, Auslieferung über zeitlich begrenzte Links (PROD seit 20./21.11.2026) | T01, IMG-SEC-01 bis -03 |
| Spielerfotos | in `players.photo_data` als Daten-URL | privater Bucket `player-photos`; in PROD 0 befüllte `photo_data`-Zeilen | T01, IMG-SEC-01/-04 |
| Einladungs-Weiterleitung | auf GitHub-Pages-Adresse | `https://kadassist.de/` | `../OFFENE_PUNKTE_RECHT.md` Abschnitt 6 (T08) |
| E-Mail-Versand | unbekannt | Brevo als SMTP für Supabase Auth | `PROJECT_CONTEXT.md` |
| Google Fonts / jsDelivr | eingebunden | entfernt (B1): DEV und PROD seit 24.12.2026 (Deploy PROD Lauf 51671136750) | B1-Anforderung |
| Service Worker | Datei vorhanden, Registrierung nicht gefunden | unverändert: nicht registriert, also nicht aktiv | `index.html` |
| Local Storage | Farbschema, Backup-Importdiagnose | Farbschema, „Neuigkeiten gesehen“, Anmeldesitzung (Supabase) | `index.html` |
| Löschfristen | nicht umgesetzt | L0–L4, L6a, L7 und E22 in PROD; wöchentliche Prüfung seit 24.12.2026; L5, L6b offen | `docs/e21-loeschfristen/`, `DB_MIGRATION_LOG.md` |
| Kontolöschung durch Nutzer | in der Oberfläche deaktiviert | unverändert deaktiviert; Konten werden nach L7 30 Tage nach Ende der letzten Berechtigung gelöscht | `index.html`, L7 |
| Sicherung/Export | JSON-Export mit Fotos und Notizen, Import ersetzt Daten | verschlüsselte Sicherungsdatei; Wiederherstellung ergänzt und überspringt fristgerecht Gelöschtes (T05/L3) | AP-BR02, L3 |
| Sicherheitsbefunde (SECURITY DEFINER, FORCE RLS, Leaked Password Protection) | offen | nicht neu geprüft, weiter offen | `../OFFENE_PUNKTE_RECHT.md` Abschnitt 6 |
