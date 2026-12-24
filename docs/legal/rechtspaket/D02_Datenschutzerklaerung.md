Entwurfsfassung 0.2 \| Stand: 17.11.2026

> *\*\*Veröffentlichungssperre:\*\* Diese Erklärung enthält gekennzeichnete offene technische und rechtliche Punkte. Sie darf erst nach Prüfung der Platzhalter, Dienstleisterverträge, Speicherfristen, tatsächlichen Datenflüsse und der Rollenverteilung veröffentlicht werden.*

## 1. Verantwortlicher und Kontakt

Für den Betrieb der Plattform KadAssist und die nachfolgend ausdrücklich als eigene Verarbeitung beschriebenen Vorgänge ist verantwortlich:

\[Vorname Nachname\]

\[ladungsfähige Anschrift\]

E-Mail: \[Datenschutz-Kontaktadresse\]

KadAssist wird zunächst von einer natürlichen Person betrieben. Die Anwendung wird kostenlos und ohne Werbung angeboten.

## 2. Welche Rolle hat der Verein?

Wenn ein Verein KadAssist zur Organisation seiner Mannschaften einsetzt, bestimmt der Verein grundsätzlich Zwecke und wesentliche Mittel der Verarbeitung der Spieler- und Mannschaftsdaten. Der jeweilige Verein ist insoweit regelmäßig Verantwortlicher im Sinne von Art. 4 Nr. 7 DSGVO.

Der Betreiber von KadAssist verarbeitet diese Daten im vereinbarten Umfang grundsätzlich als Auftragsverarbeiter nach Art. 4 Nr. 8 und Art. 28 DSGVO. Vor Beginn der Verarbeitung wird mit jedem nutzenden Verein eine gesonderte Auftragsverarbeitungsvereinbarung geschlossen.

Die Rollenverteilung ist für jeden Verarbeitungsvorgang zu prüfen. Für eigene Zwecke – beispielsweise die Verwaltung der eigenen Betreiberkontakte oder bestimmte eigene Sicherheits- und Missbrauchsvorgänge – kann der Betreiber selbst Verantwortlicher sein. Eine gemeinsame Verantwortlichkeit nach Art. 26 DSGVO wird nicht pauschal angenommen; sie kommt nur in Betracht, wenn die Beteiligten Zwecke und wesentliche Mittel tatsächlich gemeinsam festlegen.

Trainer und Mannschaftsadministratoren handeln bei der Nutzung der Vereinsbereiche grundsätzlich im Rahmen der vom Verein eingeräumten Befugnisse. Sie sind nicht allein deshalb selbst Verantwortliche, weil sie Daten in die App eingeben.

## 3. Technische Dienstleister

### 3.1 Supabase

Für Datenbank, Authentifizierung und Backend-Funktionen wird Supabase eingesetzt. Nach dem derzeitigen Projektstand liegen die Supabase-Projekte in folgenden Regionen:

- PROD: EU West 1 (Irland)

- DEV: EU Central 1 (Frankfurt)

Diese Angaben beziehen sich auf die jeweilige Projektregion. Sie bedeuten nicht, dass sämtliche Support-, Telemetrie-, Abrechnungs- oder Unterauftragnehmerverarbeitungen ausschließlich in diesen Regionen stattfinden.

Supabase ist im Verhältnis zum Betreiber hinsichtlich der vom Betreiber bzw. Verein übermittelten Anwendungsdaten grundsätzlich als Auftragsverarbeiter einzuordnen, soweit Supabase diese Daten nach Weisung verarbeitet. Die konkrete Vertrags- und Unterauftragsverarbeiterkette einschließlich des jeweils geltenden Data Processing Addendum (DPA) ist vor Veröffentlichung zu verifizieren.

### 3.2 GitHub Pages

Die statischen Dateien der Web-Anwendung werden über GitHub Pages bereitgestellt. GitHub kann beim Abruf der Website technische Verbindungs- und Protokolldaten verarbeiten. Ob und in welchem Umfang GitHub dabei als Auftragsverarbeiter oder für bestimmte eigene Zwecke als eigenständig Verantwortlicher handelt, ist anhand der konkreten Vertragsbedingungen, Hosting-Konfiguration und Datenflüsse zu bestimmen.

Es wird nicht behauptet, dass GitHub Zugriff auf die Supabase-Datenbank oder die darin gespeicherten Spielerprofile hat. Die konkrete Architektur und etwaige Protokollverarbeitung sind zu verifizieren.

### 3.3 Weitere Empfänger

\[Vor Veröffentlichung prüfen: E-Mail-Versanddienst, Domain-/DNS-Anbieter, Supportsystem, Fehlerüberwachung, CDN, CAPTCHA, externe Schriftarten, sonstige APIs oder eingebundene Drittanbieter. Nur tatsächlich genutzte Anbieter aufführen.\]

## 4. Datenkategorien und Zwecke

Je nach Einrichtung durch den jeweiligen Verein und Nutzung der Funktionen können folgende Daten verarbeitet werden:

### 4.1 Benutzer- und Kontodaten

- Vor- und Nachname bzw. Anzeigename

- E-Mail-Adresse und Authentifizierungsdaten

- Profilbild/Avatar

- Benutzer-ID, Rollen und Berechtigungen

- Vereins- und Mannschaftszugehörigkeit

- ausgewählter Vereins- oder Mannschaftskontext

Zwecke: Einrichtung und Verwaltung von Benutzerkonten, Authentifizierung, Zuordnung zu Vereinen und Mannschaften sowie Berechtigungsverwaltung.

### 4.2 Spieler-Stammdaten

- Name bzw. Vor- und Nachname

- Geburtsjahr

- Profil-/Spielerfoto, sofern eingetragen

- Spielerpositionen

- bevorzugter Fuß

- sportliches Level

- Freitextnotizen, sofern der Verein diese Funktion nutzt

- Aktivitäts- bzw. Zuordnungsstatus

Zwecke: Mannschaftsverwaltung und sportliche Planung. Der Verein muss sicherstellen, dass nur erforderliche und zulässige Angaben eingetragen werden. Gesundheitsdaten, Diagnosen, Verletzungsdetails, Medikamentenangaben und sonstige besondere Kategorien personenbezogener Daten sollen nicht in Freitextfeldern erfasst werden.

### 4.3 Trainingsdaten

- Trainingsdatum, Uhrzeit, Dauer und Ort

- Trainingsserien und organisatorische Hinweise

- Zuordnung von Spielern und Trainern

- Rückmeldungen und Anwesenheitsstatus

- Trainingsbezogene Ereignisse und Korrektur-/Auditinformationen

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

Zwecke: Mandantentrennung, Zugriffskontrolle, Administration und Nachvollziehbarkeit sicherheits- bzw. organisationsrelevanter Änderungen.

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

KadAssist wird auch zur Organisation von Jugendmannschaften eingesetzt. Die Spieler-Stammdaten werden im derzeit dokumentierten Stand durch Trainer bzw. Administratoren verwaltet; eine eigenständige Registrierung von Spielern oder Eltern ist nicht als bestehende Funktion vorausgesetzt.

Die Altersgrenze aus Art. 8 DSGVO betrifft bestimmte Einwilligungen bei direkt an Kinder angebotenen Diensten der Informationsgesellschaft. Sie ist keine pauschale Altersgrenze für jede Verarbeitung von Kinderdaten. Die jeweils verantwortliche Stelle muss die passende Rechtsgrundlage und gegebenenfalls die Vertretungsbefugnis der Erziehungsberechtigten prüfen.

Informationen müssen Kindern in einer verständlichen, altersgerechten Form zur Verfügung gestellt werden. Die Einbindung der Erziehungsberechtigten richtet sich nach der konkreten Verarbeitung und den gesetzlichen Vertretungsregeln.

## 7. Sichtbarkeit und Zugriff

Der Zugriff auf Vereins- und Mannschaftsdaten ist rollen- und kontextbezogen vorgesehen. Die Anwendung verwendet Rollen- und Rechteverwaltung sowie Row Level Security (RLS) in Supabase.

Der Verein muss die Berechtigungen seiner Trainer und Administratoren aktuell halten. Eine Vereins- oder Mannschaftszugehörigkeit soll keinen Zugriff auf Daten anderer Vereine oder Mannschaften eröffnen. Die tatsächliche Wirksamkeit sämtlicher RLS-Policies, Datenbankfunktionen, Speicherregeln und administrativer Sonderrechte muss vor Veröffentlichung technisch geprüft werden.

\[PRÜFEN: Welche konkreten Datenfelder sind für Trainer, Mannschaftsadministratoren, Vereinsadministratoren und Super-Administratoren sichtbar? Rollenmatrix als Anlage/Link ergänzen.\]

## 8. Fotos und Profilbilder

Spieler- und Profilbilder können personenbezogene Daten darstellen. Bei Kindern ist besonders sorgfältig zu prüfen, ob und auf welcher Grundlage ein Foto innerhalb eines begrenzten Mannschaftskreises angezeigt oder außerhalb der App veröffentlicht werden darf.

Eine interne Anzeige in KadAssist ist nicht automatisch eine Einwilligung zur Veröffentlichung auf Websites, Social Media, in Presse oder sonstigen öffentlichen Kanälen. Eine öffentliche Veröffentlichung benötigt eine gesonderte Prüfung und – soweit als Rechtsgrundlage gewählt – eine separate freiwillige Einwilligung.

\[PRÜFEN: Speicherort, Bucket-Sichtbarkeit, URL-Typ, Zugriffskontrolle, Löschverhalten, Bildmetadaten und tatsächlicher Empfängerkreis.\]

## 9. Cookies, Local Storage und Endgerätezugriffe

\[PRÜFEN VOR VERÖFFENTLICHUNG: tatsächliche Verwendung von Cookies, Local Storage, Session Storage, IndexedDB, Service Worker, Web Push und sonstigen Endgerätezugriffen.\]

Soweit Informationen auf dem Endgerät gespeichert oder ausgelesen werden, ist § 25 TDDDG zu beachten. Eine Einwilligung ist grundsätzlich erforderlich, es sei denn, der Vorgang ist für die Übertragung einer Nachricht oder für einen vom Nutzer ausdrücklich gewünschten digitalen Dienst unbedingt erforderlich.

Es werden keine Analyse-, Werbe- oder Trackingdienste behauptet, solange deren tatsächlicher Einsatz nicht festgestellt wurde.

## 10. Empfänger und Drittlandübermittlungen

Empfänger können – je nach konkreter Verarbeitung – der jeweilige Verein, berechtigte Trainer und Administratoren sowie technische Dienstleister sein.

Bei Supabase und GitHub sind die jeweils geltenden Vertragsbedingungen, Unterauftragsverarbeiterlisten, Speicherorte und Drittlandübermittlungsmechanismen zu prüfen. Eine Übermittlung in ein Drittland darf nur unter den Voraussetzungen der Art. 44 ff. DSGVO erfolgen, beispielsweise auf Grundlage eines Angemessenheitsbeschlusses oder geeigneter Garantien nach Art. 46 DSGVO.

\[PLATZHALTER: konkrete Unterauftragsverarbeiter, Länder, Übermittlungsmechanismen, DPA-Fassungen und ggf. ergänzende Maßnahmen eintragen.\]

## 11. Speicherdauer und Löschung

KadAssist verfolgt für alle angeschlossenen Vereine einheitliche, zentral vorgegebene Standard-Aufbewahrungs- und Löschfristen. Die Fristen werden nach Datenkategorien und Verarbeitungszwecken festgelegt und gelten gleichermaßen für alle KadAssist-Vereine. Eine individuelle Verlängerung oder Verkürzung durch einzelne Vereine innerhalb der Anwendung ist nach dem derzeitigen Produkt- und Datenschutzkonzept nicht vorgesehen.

Die Standardfristen müssen den Grundsatz der Speicherbegrenzung nach Art. 5 Abs. 1 lit. e DSGVO umsetzen. Personenbezogene Daten dürfen nicht länger identifizierbar gespeichert werden, als es für die festgelegten Zwecke erforderlich ist, sofern keine gesetzliche Pflicht oder ein anderer tragfähiger Rechtsgrund eine weitere Speicherung verlangt. Betroffenenrechte, insbesondere das Recht auf Löschung nach Art. 17 DSGVO, bleiben unberührt.

Die konkreten Fristwerte sind in einer verbindlichen, versionierten Aufbewahrungs- und Löschfristenmatrix für mindestens folgende Datenkategorien festzulegen: Benutzer- und Kontodaten, Spieler-Stammdaten, Spielerfotos und Profilbilder, Trainingsrückmeldungen und Anwesenheiten, Spieltagsverfügbarkeiten, Nominierungen und tatsächliche Einsätze, Notizen, Rollen- und Berechtigungsdaten, Sicherheits-/Änderungsprotokolle sowie Exporte und Sicherungskopien. Die Fristenmatrix ist Bestandteil des Datenschutz- und Löschkonzepts und muss vor einer Veröffentlichung bzw. produktiven Einführung der automatisierten Löschregeln finalisiert werden.

Gesetzliche Aufbewahrungspflichten sind gesondert zu berücksichtigen. Insbesondere handels- und steuerrechtliche Aufbewahrungsfristen können für bestimmte Buchungs- und Geschäftsunterlagen gelten. Sie begründen jedoch keine pauschale Pflicht, Trainingsanwesenheiten, Spielerfotos, Kadernominierungen oder sportliche Historien über dieselben Zeiträume aufzubewahren. Soweit eine gesetzliche Pflicht ausnahmsweise eine längere Aufbewahrung erfordert, ist der betreffende Datensatz bzw. Datenbestand auf diesen Zweck zu beschränken und nach Wegfall der Pflicht zu löschen.

Die einheitlichen Standardfristen sind eine KadAssist-weite organisatorische Vorgabe und keine Behauptung, dass das Gesetz für jede Datenkategorie eine feste Anzahl von Monaten oder Jahren vorschreibt. Die Fristwerte müssen anhand der Zwecke, Erforderlichkeit und einschlägigen gesetzlichen Pflichten festgelegt und regelmäßig überprüft werden.

Bis die Fristenmatrix beschlossen, technisch umgesetzt und verifiziert ist, dürfen die Standardfristen nicht als bereits automatisiert umgesetzt dargestellt werden. Die derzeitige technische Prüfung hat keine verbindlichen, im Code implementierten Aufbewahrungsfristen nachgewiesen. Die bloße Deaktivierung eines Spielers (active = false) ist keine Löschung. Exporte und Sicherungskopien sind in das Löschkonzept einzubeziehen; für Sicherungskopien ist ein dokumentierter Ablauf festzulegen, nach dem sie spätestens mit Ablauf ihres vorgesehenen Sicherungszyklus überschrieben oder gelöscht werden.

Der Verein bleibt Verantwortlicher für die Verarbeitung seiner Vereinsdaten und muss die Rechtmäßigkeit der Zwecke und Datenkategorien sicherstellen. Der Betreiber setzt die für KadAssist festgelegten Standardfristen im Rahmen der AVV und der dokumentierten technischen Umsetzung um. Gesetzliche Pflichten des jeweiligen Vereins, die außerhalb von KadAssist entstehen, bleiben davon unberührt.

Ergänzung Entwurfsfassung 0.3 – Beschluss T02: Einheitliche Standard-Aufbewahrungs- und Löschfristen für alle KadAssist-Vereine; konkrete Fristwerte und technische Umsetzung bleiben als Folgearbeit offen.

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

Für eigene Verarbeitungsvorgänge des Betreibers können Betroffene sich an \[Datenschutz-Kontaktadresse des Betreibers\] wenden.

## 13. Datenschutzverletzungen

Der Betreiber informiert den jeweils betroffenen Verein im Rahmen der AVV unverzüglich über bekannt gewordene Verletzungen des Schutzes personenbezogener Daten, soweit diese vom Auftragsverarbeitungsverhältnis betroffen sind. Die gesetzliche Meldepflicht gegenüber der Aufsichtsbehörde liegt grundsätzlich beim Verantwortlichen.

## 14. Datensicherheit

KadAssist verwendet Supabase mit rollenbasierter Rechteverwaltung und Row Level Security (RLS). Die konkrete Umsetzung der technischen und organisatorischen Maßnahmen wird in der AVV-Anlage beschrieben.

\[PRÜFEN: Verschlüsselung bei Übertragung und Speicherung, Backups, MFA für administrative Zugänge, Schlüsselverwaltung, Protokollierung, Wiederherstellungstests, Berechtigungsreviews, Löschkonzept, Sicherheitsupdates und Incident-Prozess. Keine Maßnahme behaupten, bevor sie belegt ist.\]

## 15. Änderungen dieser Datenschutzerklärung

Diese Datenschutzerklärung wird angepasst, wenn sich Funktionen, Datenverarbeitungen, Dienstleister oder rechtliche Anforderungen ändern. Die jeweils aktuelle Fassung ist unter \[URL Datenschutz\] abrufbar.

## 16. Zuständige Datenschutzaufsichtsbehörde

Für Beschwerden ist die Aufsichtsbehörde zuständig, die sich nach dem Wohnsitz bzw. gewöhnlichen Aufenthaltsort der betroffenen Person, dem Arbeitsplatz oder dem Ort des mutmaßlichen Verstoßes richtet. Für den Betreiber ist – abhängig von seinem tatsächlichen Sitz – die zuständige Landesdatenschutzbehörde einzutragen.

\[PRÜFEN: Sitz des Betreibers und zuständige Aufsichtsbehörde.\]

## Interne Prüfliste zu D02 – nicht veröffentlichen

- Betreiberanschrift, Kontakt und Domain ergänzen.

- Verein als Verantwortlichen und Betreiber als Auftragsverarbeiter in jeder konkreten Konstellation verifizieren.

- Supabase DPA, Unterauftragsverarbeiter, Region, Drittlandübermittlungen und Sicherheitsmaßnahmen dokumentieren.

- GitHub Pages: Zugriffsdaten, Logs, Rollen und Vertragsgrundlage klären.

- Authentifizierungs- und Einladungs-E-Mail-Dienst identifizieren.

- Foto-Speicherung und tatsächliche RLS-/Storage-Policies prüfen.

- Alle Browser-Speicher-/Cookie-/Service-Worker-Verwendungen technisch erfassen.

- Lösch- und Aufbewahrungsfristen festlegen.

- Rollen-/Sichtbarkeitsmatrix prüfen.

- Zuständige Aufsichtsbehörde ergänzen.

- Verzeichnis der Verarbeitungstätigkeiten erstellen.

- Prüfen, ob eine Datenschutz-Folgenabschätzung nach Art. 35 DSGVO erforderlich ist.

# Technische Konkretisierung – Prüfstand 17.11.2026 (Version 0.2)

Die nachfolgenden Angaben beruhen auf einer lesenden Prüfung des Frontend-Codes im GitHub-Branch develop, der Supabase-Projektmetadaten, der Datenbankschemata, ausgewählter RLS-Policies, Storage-Konfigurationen, Edge Functions und Supabase-Security-Advisors. Sie ersetzen keine vollständige Penetrationsprüfung oder einen Test mit unterschiedlichen realen Benutzerrollen.

## Hosting, externe Ressourcen und Browserdaten

Die Web-Anwendung wird als statische Website über GitHub Pages bereitgestellt. Die Datei CNAME im Branch develop weist kadassist.de als Domain aus. Der PROD-Deployment-Workflow konfiguriert vor dem Pages-Upload die PROD-Supabase-Projektadresse und den zugehörigen Publishable Key. Der Quellstand auf develop enthält dagegen die DEV-Projektadresse.

Der untersuchte Frontend-Code lädt die JavaScript-Bibliothek @supabase/supabase-js über jsDelivr und Material Symbols über Google Fonts. Beim Abruf dieser externen Ressourcen wird eine Verbindung zu den jeweiligen Anbietern hergestellt. Dabei können technische Verbindungsdaten wie IP-Adresse, Zeitpunkt, User-Agent und angeforderte Ressource verarbeitet werden. Die konkreten Anbieterbedingungen, Empfängerrollen und etwaige Drittlandübermittlungen sind vor Veröffentlichung zu prüfen. Eine lokale Bereitstellung dieser Ressourcen sollte als datenschutzfreundliche Alternative geprüft werden.

Im untersuchten index.html-Code wurde kein direkter Zugriff auf document.cookie, sessionStorage oder IndexedDB gefunden. Local Storage wird nachweislich für die Farbschema-Präferenz und für die lokale Backup-Importdiagnose verwendet. Das ist keine vollständige Aussage über das Verhalten externer Bibliotheken oder Browserfunktionen.

Eine Datei sw.js ist im Repository vorhanden und enthält Cache-/Offline-Logik. In der untersuchten index.html wurde jedoch keine Registrierung über navigator.serviceWorker.register gefunden. Deshalb wird in dieser Fassung nicht behauptet, dass ein Service Worker im Produktivbetrieb tatsächlich aktiv ist. Das muss bei der nächsten technischen Prüfung im Browser bestätigt werden.

## Supabase-Projekte und Datenregionen

| Umgebung | Supabase-Region                         | Projektstatus |
|----------|-----------------------------------------|---------------|
| PROD     | EU West 1 – Irland (eu-west-1)          | Aktiv         |
| DEV      | EU Central 1 – Frankfurt (eu-central-1) | Aktiv         |

Die Regionen bezeichnen die jeweilige Supabase-Projektregion. Daraus folgt keine Zusicherung, dass sämtliche Support-, Telemetrie-, Abrechnungs- oder Unterauftragnehmerverarbeitungen ausschließlich in dieser Region stattfinden. DPA, Unterauftragnehmerliste und Drittlandübermittlungen bleiben gesondert zu prüfen.

## Datenbank, RLS und Rollen

Zum Prüfzeitpunkt waren in PROD 38 von 38 Tabellen und in DEV 40 von 40 Tabellen des Schemas public mit Row Level Security (RLS) aktiviert. Keine dieser Tabellen hatte FORCE ROW LEVEL SECURITY aktiviert. Die Aktivierung von RLS ist ein positiver Basisschutz, beweist aber nicht die Fehlerfreiheit sämtlicher Policies, Funktionen, Grants oder privilegierter Zugriffe.

Für die Tabelle players erlauben die ausgelesenen Policies SELECT sowie INSERT/UPDATE für authentifizierte Teammitglieder; DELETE ist auf Mannschaftsadministratoren begrenzt. Ein zusätzlicher Trigger schützt den Aktivstatus: Nur Teamadministratoren dürfen einen Spieler deaktivieren oder reaktivieren; in DEV ist dies außerdem für Super-Administratoren im ausgewählten Mannschaftskontext vorgesehen. Die Zuordnung eines Spielers zu einer anderen Mannschaft wird durch einen Trigger verhindert.

Für profiles ist das Lesen auf das eigene Profil und – nach der ausgelesenen Policy – auf Profile von Personen begrenzt, deren Mannschaft durch den jeweiligen Teamadministrator verwaltet wird. Profiländerungen sind auf das eigene Profil beschränkt. Eine vollständige Rollenmatrix einschließlich aller RPC-/Super-Admin-Sonderpfade ist noch separat zu testen.

## Storage und Fotos

| Bucket          | Öffentlich | Maximale Dateigröße | Zulässige Bildtypen |
|-----------------|------------|---------------------|---------------------|
| profile-avatars | Ja         | 2 MB                | JPEG, PNG, WebP     |
| club-assets     | Ja         | 2 MB                | PNG, JPEG, WebP     |

Beide Buckets sind in PROD und DEV als public konfiguriert. Bei öffentlichen Buckets ist das Abrufen einer Datei nicht durch die Storage-RLS-Policies geschützt; jede Person, die die konkrete Asset-URL besitzt, kann die Datei abrufen. Die Policies beschränken weiterhin Upload, Änderung und Löschung. Bei profile-avatars bestehen Self-/Admin-Policies für INSERT, UPDATE und DELETE; bei club-assets bestehen kontextbezogene CRUD-Policies.

Spielerfotos werden davon getrennt im Textfeld players.photo_data in der Datenbank gespeichert. Der Frontend-Code skaliert das Bild auf maximal 600 Pixel und übermittelt es als JPEG-Data-URL an die Datenbankfunktion save_player_with_positions. Für diese Spielerfotos gelten die Datenbank-RLS-Regeln. Profilbilder von Benutzerkonten und Vereinswappen werden dagegen in den öffentlichen Storage-Buckets abgelegt.

Die öffentliche Abrufbarkeit von Profilbildern ist ein Datenschutzrisiko, wenn diese Bilder nur innerhalb eines geschlossenen Nutzerkreises sichtbar sein sollen. Vor Veröffentlichung ist zu entscheiden, ob profile-avatars auf einen privaten Bucket mit zeitlich begrenzten signierten URLs und geeigneten RLS-Regeln umgestellt werden soll. Dafür ist eine technische Umsetzung erforderlich; in diesem Auftrag wurde nichts geändert.

## Authentifizierung und Einladungen

Die Anwendung verwendet Supabase Auth für E-Mail-/Passwort-Anmeldung und Änderungen von E-Mail-Adresse und Passwort. Die zentrale Edge Function invite-member verwendet Supabase Auth admin.inviteUserByEmail. Der tatsächliche SMTP-/E-Mail-Zustellungsanbieter und dessen Unterauftragnehmerkonstellation konnten aus dem ausgelesenen Code nicht bestimmt werden und sind in Supabase Auth zu prüfen.

Die alte Edge Function invite-trainer ist zwar als aktiv gelistet, antwortet laut Code jedoch mit HTTP 410 und verweist auf invite-member. Die zentrale invite-member-Funktion verlangt ein gültiges JWT (verify_jwt=true).

Auffälligkeit: Die PROD-Edge-Function ordnet dem PROD-Projekt derzeit als redirectTo https://bautnhaus.github.io/jugendmannschaft/ zu. Die CNAME-Datei und Projektunterlagen weisen dagegen kadassist.de als PROD-Domain aus. Diese Abweichung ist vor dem nächsten Einladungsversand zu klären. Die DEV-Funktion enthält dev.kadassist.de als DEV-Weiterleitung.

## Speicherung, Export und Löschung

Das Entfernen eines Spielers aus dem aktiven Kader setzt players.active auf false. Der Spielerdatensatz und historische Trainings- und Spieltagsdaten bleiben bestehen. Eine Reaktivierung ist vorgesehen. Dies ist keine vollständige Löschung.

Die Kontolöschung ist in der Benutzeroberfläche derzeit ausdrücklich deaktiviert. Ein Datenbank-RPC namens delete_my_account ist vorhanden; er wird von der untersuchten Oberfläche nicht aufgerufen. Die Funktion und ihre Berechtigungen müssen vor einer späteren Aktivierung gesondert geprüft werden.

Die JSON-Exportfunktion erstellt eine lokale Datei mit Spieler-Stammdaten einschließlich photo_data und Notizen, Trainings, Rückmeldungen, Anwesenheiten, Spieltagen, Kaderzuordnungen und Empfehlungsergebnissen. Beim Import wird der bestehende Mannschaftsdatenbestand ersetzt; vorher wird ein Sicherheits-Backup heruntergeladen. Exportdateien liegen außerhalb der Plattform und müssen vom Verein gegen unberechtigten Zugriff geschützt und nach Ablauf des Zwecks gelöscht werden.

Konkrete, verbindliche Aufbewahrungsfristen sind im Code nicht implementiert bzw. konnten durch die Schema-/Codeprüfung nicht nachgewiesen werden. Für die Veröffentlichung müssen Fristen je Datenkategorie festgelegt werden. Bis dahin darf keine konkrete kurze Löschfrist behauptet werden.

## Security-Advisors und offene Sicherheitsprüfungen

Die Supabase-Security-Advisors meldeten in PROD 55 und in DEV 56 SECURITY DEFINER-Funktionen, die für authentifizierte Benutzer ausführbar sind. Es wurden keine SECURITY DEFINER-Funktionen mit EXECUTE-Recht für anon gefunden. Für alle gezählten SECURITY DEFINER-Funktionen ist ein search_path gesetzt. Die Advisor-Meldung ist eine Warnung und nicht automatisch der Nachweis einer ausnutzbaren Schwachstelle; jede Funktion muss jedoch auf eine ausreichende interne Berechtigungsprüfung und notwendige EXECUTE-Grants geprüft werden.

Zusätzlich meldeten die Advisors in beiden Umgebungen deaktivierten Schutz vor kompromittierten/leaked Passwörtern. Die Oberfläche prüft beim Passwortwechsel mindestens sechs Zeichen; die serverseitige Auth-Passwortrichtlinie wurde mit den verfügbaren Prüfmitteln nicht vollständig ausgelesen.

Die oben genannten Prüfungen waren lesend. Es wurden keine Tests mit fremden Benutzerkonten, keine tatsächlichen Storage-Downloads über öffentliche URLs, keine Penetrationstests und keine Prüfung sämtlicher 55/56 SECURITY DEFINER-Funktionen durchgeführt.

## Vor Veröffentlichung noch zu erledigen

- Entscheidung über private Speicherung der profile-avatars und ggf. Migration bestehender Profilbilder.

- PROD-Einladungs-Redirect auf die verbindliche Domain prüfen und korrigieren; keine Änderung im Rahmen dieser Prüfung.

- Supabase DPA, konkrete Vertragspartnergesellschaft, Unterauftragnehmer, Drittlandzugriffe und Auth-Mailzustellung prüfen.

- GitHub Pages Vertragsbedingungen, Protokolldaten und rechtliche Rolle prüfen; GitHub DPA gilt nicht automatisch für jedes GitHub-Konto bzw. jeden Tarif.

- Google Fonts und jsDelivr rechtlich bewerten oder lokal hosten.

- RLS-/RPC-/SECURITY DEFINER-Funktionen vollständig prüfen und Berechtigungstests mit Testkonten durchführen.

- Leaked Password Protection und serverseitige Passwortregeln bewerten.

- Löschfristen, Backup-Zyklen und Kontolöschprozess festlegen.

- Service-Worker-Registrierung im echten Browser bestätigen oder die Aussage zum Offline-Verhalten weglassen.

# Ergänzung: Verbindliche KadAssist-Standardfristen (Beschluss 17.11.2026)

Für alle KadAssist-Vereine gelten einheitliche Standard-Aufbewahrungs- und Löschfristen. Die Fristen können innerhalb der Anwendung nicht vereinsindividuell geändert werden. Die beschlossene Fristenmatrix Version 1.0 unterscheidet insbesondere zwischen Spieler-Stammdaten (drei volle Kalenderjahre nach Ausscheiden), Trainingsanwesenheit und Rückmeldungen (zwei Jahre nach Saisonende), Spieltags-/Nominierungs- und Einsatzhistorien (drei Jahre nach Saisonende), Fotos (30 Tage nach Ausscheiden), Notizen (12 Monate seit letzter relevanter Aktualisierung, spätestens 30 Tage nach Ausscheiden), Konten (30 Tage nach Ende der letzten Berechtigung), Einladungen (90 Tage), Rollen-/Sicherheitsprotokollen (12 Monate), temporären Server-Exporten (7 Tage) und Datenbank-Backups (maximal 35 Tage).

Ein Löschanspruch, wirksamer Widerruf oder Wegfall des Zwecks kann eine frühere Löschung erfordern. Gesetzliche Aufbewahrungspflichten oder notwendige Rechtsverteidigung können im Einzelfall eine eng begrenzte, dokumentierte und gesperrte Ausnahme rechtfertigen. Die vollständigen Auslöser und technischen Anforderungen sind in der KadAssist-Aufbewahrungs- und Löschfristenmatrix Version 1.0 beschrieben.

Umsetzungsstand: Die fachlichen Fristen wurden beschlossen. Die automatisierte technische Umsetzung ist noch nicht nachgewiesen und wird erst nach gesonderter Freigabe implementiert.
