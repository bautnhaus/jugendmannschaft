Entwurfsfassung 0.6 \| Stand: 25.12.2026 \| Grundlage: Entwurfsfassung 0.2 vom 17.11.2026 (`D03_Nutzungsbedingungen.md`)

> ***Entwurf:** Vor Einsatz sind insbesondere Vertragspartner, Einbeziehung im Einladungsprozess, Laufzeit, Haftung und die Einordnung als Verbrauchervertrag anwaltlich zu prüfen. Keine Rechtsberatung.*

## Arbeitshinweise zu Fassung 0.6 – nicht veröffentlichen

- Absätze, die gegenüber 0.2 neu oder geändert sind, beginnen mit **‹0.6›**. Ohne Markierung = Wortlaut aus 0.2.
- Name und Anschrift bleiben Platzhalter (B-F1).
- Rechtliche Wertungen aus 0.2 bleiben stehen. Neue Fragen sind als **„juristisch zu prüfen“** markiert.

| Abschnitt | Änderung gegenüber 0.2 | Beleg |
|---|---|---|
| 1, 3 | Vereine werden vom Betreiber angelegt; Konten entstehen nur per Einladung; keine Selbstregistrierung | `index.html` (Superadmin legt Verein an und lädt Vereinsadmin ein) |
| 2 | Funktionsumfang um Saisonverwaltung, Mannschaftswechsel, Benachrichtigungen, Sicherung/Wiederherstellung ergänzt | E04, E24, E22, AP-BR02 |
| 4 | Technische Administratorrolle des Betreibers (Superadmin) offengelegt | `PROJECT_CONTEXT.md` |
| 7 | Sicherung und Wiederherstellung statt JSON-Export; automatische Löschfristen nach D07; Kontolöschung | AP-BR02, L3, `docs/e21-loeschfristen/` |
| Kontakt | `kontakt@kadassist.de` | `../OFFENE_PUNKTE_RECHT.md` Abschnitt 1 |
| Anhang | „Technische Ergänzung 0.2“ durch „Technischer Stand 25.12.2026“ ersetzt (öffentliche Profilbilder und JSON-Export überholt) | T01, AP-BR02 |

---

## 1. Geltungsbereich und Anbieter

\(1\) Diese Nutzungsbedingungen regeln die Nutzung der Web-Anwendung KadAssist durch Vereine, ‹0.6› Vereinsadministratoren, Mannschaftsadministratoren und Trainer.

\(2\) Betreiber ist \[Vorname Nachname, ladungsfähige Anschrift\], ‹0.6› E-Mail: kontakt@kadassist.de („Betreiber“).

\(3\) Ein Verein kann KadAssist zur Verwaltung einer oder mehrerer Mannschaften nutzen. Die Nutzung setzt voraus, dass eine vertretungsberechtigte oder hierzu wirksam bevollmächtigte Person den Verein anmeldet und die erforderlichen Vereinbarungen abschließt. ‹0.6› Der Verein wird vom Betreiber in KadAssist angelegt; der Betreiber lädt anschließend die vom Verein benannte Person als Vereinsadministrator ein. \[PRÜFEN: Wie meldet sich ein Verein beim Betreiber an, und wer bestätigt die Vertretungsbefugnis?\]

\(4\) Für die Verarbeitung personenbezogener Daten im Auftrag eines Vereins wird vor Beginn der Verarbeitung eine gesonderte AVV abgeschlossen. Diese Nutzungsbedingungen ersetzen die AVV nicht.

## 2. Leistungsumfang und Kosten

\(1\) KadAssist wird im derzeitigen Angebotsmodell kostenlos und ohne Werbeeinblendungen bereitgestellt.

\(2\) ‹0.6› Der Funktionsumfang kann insbesondere die Verwaltung von Vereinen, Mannschaften, Saisons, Spielern und Trainern, den Wechsel von Spielern zwischen Mannschaften eines Vereins, Trainingsplanung, Rückmeldungen, Anwesenheit, Teameinteilung, Spieltagsorganisation, Kaderplanung, sportliche Auswertungen, Benachrichtigungen innerhalb der App, Sicherung und Wiederherstellung von Daten sowie Rollen- und Rechteverwaltung umfassen.

\(3\) Der konkrete Funktionsumfang ergibt sich aus der jeweils bereitgestellten Version. Funktionen, die lediglich geplant oder im Backlog enthalten sind, sind nicht geschuldet.

\(4\) Es wird keine dauerhafte Verfügbarkeit, bestimmte Reaktionszeit oder ein bestimmtes Service-Level zugesagt, sofern dies nicht ausdrücklich schriftlich vereinbart wird.

## 3. Einladung und Konten

\(1\) ‹0.6› Benutzerkonten werden ausschließlich durch Einladung eingerichtet: Der Betreiber lädt Vereinsadministratoren ein, Vereins- und Mannschaftsadministratoren laden im Rahmen ihrer Rolle weitere Personen ein. Eine freie Selbstregistrierung gibt es nicht. Der Verein ist dafür verantwortlich, nur Personen einzuladen oder freizuschalten, die eine entsprechende Aufgabe wahrnehmen dürfen.

\(2\) Nutzer müssen korrekte Angaben machen und Zugangsdaten vertraulich behandeln. Zugangsdaten dürfen nicht an unberechtigte Personen weitergegeben werden.

\(3\) Nutzer müssen den Betreiber und den Verein unverzüglich informieren, wenn sie eine missbräuchliche Nutzung oder einen Verlust ihrer Zugangsdaten vermuten.

\(4\) Der Verein verwaltet die Berechtigungen seiner Nutzer und entfernt bzw. deaktiviert Zugänge, sobald eine Person nicht mehr berechtigt ist.

\(5\) ‹0.6› Eine Einladung, die nicht innerhalb von 90 Tagen angenommen wird, wird automatisch gelöscht.

‹0.6› *Juristisch zu prüfen (B-F5):* ob und wie diese Nutzungsbedingungen beim Festlegen des Passworts einbezogen werden (nur Hinweis mit Link oder ausdrückliche Zustimmung mit Speicherung von Datum und Version).

## 4. Rollen und Verantwortlichkeiten

\(1\) Der Verein bestimmt, welche Mannschaften angelegt werden, welche Personen Zugriff erhalten und welche Daten für die Organisation seiner Mannschaften verarbeitet werden.

\(2\) Der Betreiber stellt die technische Plattform bereit und verarbeitet Vereins- und Mannschaftsdaten im Rahmen der gesonderten AVV grundsätzlich weisungsgebunden.

\(3\) ‹0.6› Der Betreiber verfügt über eine technische Administratorrolle („Superadmin“), mit der er Vereine anlegen, Vereinsadministratoren einladen und zur Unterstützung oder Fehlerbehebung Vereins- und Mannschaftsbereiche einsehen kann. Er nutzt diese Rolle nur im Rahmen der AVV. *Juristisch zu prüfen:* ob und wie dieser Zugriff in AVV und TOM (Anlage 2) zu beschreiben und zu begrenzen ist.

\(4\) Trainer und Mannschaftsadministratoren dürfen Daten nur im Rahmen ihrer vom Verein eingeräumten Aufgaben und Berechtigungen verarbeiten.

\(5\) Die Vergabe einer technischen Rolle begründet keine vereinsrechtliche Vertretungsmacht und ersetzt keine vereinsintern erforderliche Bevollmächtigung.

\(6\) Der Verein bleibt dafür verantwortlich, dass die Nutzung der Plattform mit seinen Satzungen, Verbandsregeln und datenschutzrechtlichen Pflichten vereinbar ist.

## 5. Spieler- und Minderjährigendaten

\(1\) Der Verein darf nur solche Spieler- und Trainerdaten eingeben, für deren Verarbeitung eine tragfähige Rechtsgrundlage besteht und die für die vorgesehenen Zwecke erforderlich sind.

\(2\) Bei minderjährigen Spielern stellt der Verein sicher, dass die erforderlichen Informationen altersgerecht bereitgestellt und – soweit rechtlich erforderlich – die gesetzlichen Vertreter einbezogen werden. ‹0.6› Vorlagen: D05 (Spieler- und Elterninformation), D06 (Einwilligungen).

\(3\) Die Eingabe von Gesundheitsdaten, Diagnosen, Verletzungsdetails, Medikamentenangaben oder sonstigen besonderen Kategorien personenbezogener Daten ist nicht zulässig, sofern nicht zuvor eine gesonderte rechtliche Prüfung und eine ausdrückliche schriftliche Freigabe des Betreibers erfolgt ist.

\(4\) Spielerfotos dürfen nur hochgeladen werden, wenn der Verein die erforderliche Rechtsgrundlage geprüft hat. Eine interne Anzeige in KadAssist erlaubt nicht automatisch eine Veröffentlichung außerhalb der Plattform.

\(5\) Der Verein informiert Spieler und gegebenenfalls Erziehungsberechtigte über die Verarbeitung und die Betroffenenrechte.

## 6. Zulässige Nutzung

Nutzer dürfen KadAssist insbesondere nicht verwenden, um:

- rechtswidrige, beleidigende, diskriminierende oder persönlichkeitsverletzende Inhalte einzustellen;

- Daten ohne Berechtigung zu erheben, einzusehen, zu exportieren oder weiterzugeben;

- Sicherheitsmechanismen, Rollen- oder Zugriffskontrollen zu umgehen;

- Schadsoftware einzuschleusen oder den Betrieb zu beeinträchtigen;

- die Plattform für Werbung, Profilbildung oder vereinsfremde Zwecke zu missbrauchen;

- Daten anderer Vereine oder Mannschaften zu suchen oder zu nutzen, wenn hierfür keine Berechtigung besteht.

## 7. Sicherung, Wiederherstellung, Aufbewahrung und Löschung

\(1\) ‹0.6› Berechtigte Administratoren können eine Sicherung der Daten ihres Bereichs als verschlüsselte Datei auf ihr Gerät herunterladen und Daten daraus wiederherstellen. Eine Wiederherstellung ergänzt fehlende Daten; Einträge, die nach den Löschfristen bereits gelöscht wurden, werden dabei nicht zurückgeholt.

\(2\) Der Verein ist für die sichere Aufbewahrung ‹0.6› heruntergeladener Sicherungsdateien und deren rechtmäßige Weitergabe verantwortlich. ‹0.6› Die Sicherungsdatei und ihr Passwort sind getrennt und vor Unbefugten geschützt aufzubewahren; nicht mehr benötigte Sicherungsdateien hat der Verein zu löschen.

\(3\) ‹0.6› Für alle Vereine gelten einheitliche Aufbewahrungs- und Löschfristen (Löschfristenmatrix D07; Übersicht in der Datenschutzerklärung D02, Abschnitt 11). Der Betreiber löscht Daten nach Ablauf dieser Fristen. Vereine können die Fristen in der Anwendung nicht ändern.

\(4\) Bei Beendigung der Nutzung stimmen Verein und Betreiber die Rückgabe bzw. Löschung der im Auftrag verarbeiteten Daten nach Maßgabe der AVV ab. Gesetzliche Aufbewahrungspflichten und technisch notwendige Sicherungskopien werden dabei berücksichtigt. \[PRÜFEN: Es gibt derzeit keine Funktion, mit der ein ganzer Verein samt Daten gelöscht wird; Ablauf festlegen.\]

\(5\) ‹0.6› Ein Benutzerkonto wird automatisch 30 Tage nach dem Ende der letzten Berechtigung gelöscht. Eine vorzeitige Löschung können die berechtigte Person oder der Verein über kontakt@kadassist.de verlangen; die Funktion „Konto löschen“ in der Anwendung ist derzeit nicht freigeschaltet. Die Löschung eines Kontos und die Löschung der zugehörigen Mannschaftshistorie sind getrennt zu prüfen.

## 8. Verfügbarkeit, Wartung und Änderungen

\(1\) Der Betreiber bemüht sich um einen zuverlässigen Betrieb, schuldet aber keine ununterbrochene Verfügbarkeit.

\(2\) Wartungsarbeiten, Sicherheitsupdates, Störungen bei Hosting- oder Backend-Dienstleistern sowie höhere Gewalt können die Nutzung vorübergehend einschränken.

\(3\) Der Betreiber kann Funktionen weiterentwickeln, ändern oder einstellen, soweit dies sachlich gerechtfertigt ist und berechtigte Interessen der Vereine angemessen berücksichtigt werden. Wesentliche Änderungen werden nach Möglichkeit rechtzeitig angekündigt.

\(4\) Gesetzliche Ansprüche wegen Mängeln digitaler Produkte oder Dienste bleiben unberührt, soweit sie anwendbar sind.

## 9. Sperrung und Beendigung

\(1\) Der Verein kann die Nutzung jederzeit mit Wirkung für die Zukunft beenden, soweit keine abweichende Vereinbarung besteht.

\(2\) Der Betreiber kann den Zugang vorübergehend beschränken, wenn konkrete Anhaltspunkte für Missbrauch, eine erhebliche Sicherheitsgefährdung, eine Rechtsverletzung oder eine Gefährdung anderer Nutzer vorliegen. Soweit möglich, wird der Verein vorher informiert und erhält Gelegenheit zur Stellungnahme.

\(3\) Eine endgültige Beendigung durch den Betreiber erfolgt nur aus sachlichem Grund, insbesondere bei schwerwiegenden oder wiederholten Verstößen, rechtlichen Hindernissen oder einer dauerhaften Einstellung des Dienstes. Gesetzliche Rechte bleiben unberührt.

\(4\) Die Folgen für Sicherung, Rückgabe und Löschung richten sich nach der AVV und den gesetzlichen Vorgaben.

## 10. Haftung

\(1\) Der Betreiber haftet unbeschränkt bei Vorsatz und grober Fahrlässigkeit sowie bei schuldhafter Verletzung des Lebens, des Körpers oder der Gesundheit.

\(2\) Bei leicht fahrlässiger Verletzung einer wesentlichen Vertragspflicht ist die Haftung auf den vertragstypischen, vorhersehbaren Schaden begrenzt. Wesentliche Vertragspflichten sind solche, deren Erfüllung die ordnungsgemäße Durchführung des Vertrags überhaupt erst ermöglicht und auf deren Einhaltung die andere Partei regelmäßig vertrauen darf.

\(3\) Im Übrigen ist die Haftung für leicht fahrlässig verursachte Schäden ausgeschlossen, soweit gesetzlich zulässig.

\(4\) Zwingende gesetzliche Haftung, insbesondere nach dem Produkthaftungsgesetz und zwingende datenschutzrechtliche Ansprüche, bleibt unberührt.

\(5\) Der Verein bleibt für die Rechtmäßigkeit der von ihm veranlassten Inhalte, Eingaben und Weisungen verantwortlich. Dies schließt eine Haftung des Betreibers für eigenes Fehlverhalten nicht aus.

## 11. Änderungen dieser Bedingungen

\(1\) Änderungen werden dem Verein in Textform oder innerhalb der Anwendung mitgeteilt.

\(2\) Änderungen des Vertrags dürfen nicht allein durch eine fingierte Zustimmung wirksam werden. Soweit eine Zustimmung erforderlich ist, wird sie ausdrücklich eingeholt. Gesetzliche Änderungsrechte bleiben unberührt.

\(3\) Widerspricht der Verein einer wesentlichen Änderung, können beide Parteien die Nutzung nach Maßgabe der gesetzlichen Vorschriften beenden.

## 12. Schlussbestimmungen

\(1\) Es gilt deutsches Recht unter Wahrung zwingender Verbraucherschutzvorschriften.

\(2\) Ist der Verein Kaufmann oder eine juristische Person des öffentlichen Rechts, kann – soweit gesetzlich zulässig – der Sitz des Betreibers als Gerichtsstand vereinbart werden. Für Verbraucher gelten die gesetzlichen Gerichtsstände.

\(3\) Sollten einzelne Bestimmungen unwirksam sein, bleiben die übrigen Bestimmungen im gesetzlich zulässigen Umfang unberührt.

‹0.6› **Kontakt:** kontakt@kadassist.de

## Interne Hinweise – nicht veröffentlichen

- Prüfen, ob Vertragspartner Verein, einzelner Nutzer oder beide sind. Empfohlen: Verein als Vertragspartner für Organisationskonto; Nutzer akzeptieren ergänzende Nutzungsregeln.

- Prüfen, ob die Anwendung als digitaler Dienst/digitales Produkt im Sinne der §§ 327 ff. BGB einzuordnen ist. Bei unentgeltlichen Diensten ist insbesondere die Daten-als-Gegenleistung-Regelung und deren Ausnahmen zu prüfen.

- AGB-rechtliche Kontrolle nach §§ 305 ff. BGB, insbesondere Transparenz und Haftungsbegrenzungen.

- Verbraucherstreitbeilegung und Widerrufs-/Kündigungsfragen prüfen.

- Kein automatischer Haftungsausschluss für Datenverlust oder Ausfall.

- ‹0.6› Einbeziehung beim Einladungsprozess (B-F5) klären; davon hängt ab, ob die App eine Zustimmung speichern muss.

- ‹0.6› Superadmin-Zugriff (Abschnitt 4 Abs. 3) mit AVV D04 und TOM abstimmen.

- ‹0.6› Ablauf für die Beendigung durch einen Verein und die Löschung aller Vereinsdaten festlegen (Abschnitt 7 Abs. 4).

# Anhang – Technischer Stand 25.12.2026 (nicht veröffentlichen)

‹0.6› Ersetzt die „Technische Ergänzung 0.2 – Datenexport und Kontolöschung“. Grundlage: Dokumentation im Repository und lesende Durchsicht von `index.html` auf `develop`.

| Thema | Stand 0.2 (17.11.2026) | Stand 25.12.2026 | Beleg |
|---|---|---|---|
| Export | JSON-Export der Mannschaftsdaten mit Fotos, Notizen u. a. | verschlüsselte Sicherungsdatei; Wiederherstellung ergänzt und überspringt fristgerecht Gelöschtes | AP-BR02, L3/T05 |
| Profilbilder | öffentlicher Bucket | privat, nur nach Anmeldung | T01, IMG-SEC-03 |
| Spieler entfernen | nur deaktivieren, nichts gelöscht | weiterhin Deaktivieren; Fotos und Notizen nach 30 Tagen gelöscht (L6a); Stammdaten nach 3 Jahren (L6b, noch nicht umgesetzt) | L6a, D07 |
| Kontolöschung | in der Oberfläche deaktiviert | weiterhin deaktiviert; automatische Löschung 30 Tage nach Ende der letzten Berechtigung (L7) | L7 |
| Einladungen | – | nur per Einladung; nicht angenommene Einladungen nach 90 Tagen gelöscht (L4) | L4 |
| Vereinsanlage | – | durch den Betreiber (Superadmin) mit Einladung des Vereinsadministrators | `index.html` |
