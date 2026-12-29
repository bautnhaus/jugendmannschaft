# KadAssist – Datenschutzkonzept: Aufbewahrungs- und Löschfristenmatrix

- **Dokument-ID:** D07
- **Version:** 1.0
- **Beschlussdatum:** 17.11.2026
- **Status:** Fachlich freigegeben; juristische Abschlussprüfung und technische Umsetzung ausstehend
- **Ergänzungen:** Zusatzregel 9 (13.12.2026, E24); Datenkategorie „In-App-Benachrichtigungen“ (19.12.2026, E22); Datenkategorien „Geplante Mannschaftswechsel“ und „Protokoll ausgeführter Sammelwechsel“ (27.12.2026, E04 Paket 5)
- **Geltungsbereich:** Alle KadAssist-Vereine

## 1. Verbindliche Produktentscheidung

Für alle KadAssist-Vereine gelten einheitliche, zentral vorgegebene Standard-Aufbewahrungs- und Löschfristen. Einzelne Vereine können diese Fristen innerhalb der Anwendung nicht individuell verlängern oder verkürzen.

Die Matrix konkretisiert den Grundsatz der Speicherbegrenzung aus Art. 5 Abs. 1 lit. e DSGVO. Die Fristen sind KadAssist-Produktstandards und keine Behauptung, dass das Gesetz für jede Datenkategorie eine feste Frist vorgibt.

## 2. Standardfristen

| Datenkategorie | Standardfrist | Fristbeginn / Auslöser | Umsetzungshinweis |
|---|---:|---|---|
| Spieler-Stammdaten | 3 volle Kalenderjahre nach Ausscheiden | Ende der Vereins-/Teamzugehörigkeit | Danach personenbezogene Daten löschen, soweit keine dokumentierte Ausnahme greift. |
| Trainingsanwesenheit und Rückmeldungen | 2 Jahre | Ende der jeweiligen Saison | Saisonbezogene Daten löschen oder irreversibel anonymisieren, sofern eine Statistik weiter benötigt wird. |
| Spieltage, Verfügbarkeit und Nominierungen | 3 Jahre | Ende der jeweiligen Saison | Personenbezug entfernen; bloßes Ausblenden des Namens reicht nicht. |
| Tatsächliche Einsätze und sportliche Historie | 3 Jahre | Ende der jeweiligen Saison | Personenbezug entfernen; nur echte Anonymisierung ist zulässig. Ohne Sterne, Karten und Sperren (eigene Zeile). |
| Sterne, Karten und Sperren mit Ausnahmen und Protokollen (geändert 27.12.2026, vorher 3 Jahre) | 3 Monate | Ende der jeweiligen Saison | Löschen, sobald die Saison abgeschlossen ist; höchstens 14 Tage nach Fristablauf. **Noch nicht umgesetzt** (`docs/e21-loeschfristen/l5c/`). |
| Protokolle zum Saisonabschluss (Ergänzung 27.12.2026) | 3 Jahre | Ende der jeweiligen Saison | Nur Anzahlen, keine Spielerdaten. |
| Spielerfotos und Profilbilder | 30 Tage | Ausscheiden; bei Widerruf/Löschanspruch gesondert unverzüglich prüfen | Bei Wegfall des Zwecks bzw. berechtigtem Löschverlangen früher löschen; alle Bildspeicherorte einbeziehen. |
| Spieler- und Trainer-Notizen | 12 Monate, spätestens 30 Tage nach Ausscheiden | Letzte relevante Aktualisierung bzw. Ausscheiden | Nur zweckbezogene Notizen; unnötige oder besonders sensible Inhalte vermeiden. |
| Trainer- und Mitgliederkonten | 30 Tage nach Ende der letzten Berechtigung | Ende der letzten Vereins-/Teamrolle | Berechtigungen sofort entziehen. Konto nur löschen, wenn keine weitere KadAssist-Mitgliedschaft oder legitime Kontonutzung besteht. |
| Einladungen | 90 Tage | Ablauf oder Abschluss der Einladung | Nicht mehr benötigte Einladungsdaten und Tokens löschen; Tokens bei Abschluss/Ablauf sofort ungültig machen. |
| Rollen- und Berechtigungsänderungen | 12 Monate | Zeitpunkt der Änderung | Nur erforderliche Nachweis- und Sicherheitsinformationen speichern. |
| Sicherheits- und Zugriffsprotokolle | 12 Monate | Zeitpunkt des Logeintrags | Zugriff beschränken; keine unnötigen Inhalts- oder Bewegungsprofile protokollieren. |
| Temporäre Exportdateien auf dem Server | 7 Tage | Erstellung des Exports | Automatisch löschen; heruntergeladene lokale Kopien müssen Nutzer eigenständig schützen und löschen. |
| In-App-Benachrichtigungen (Ergänzung 19.12.2026, E22) | gelesen: 30 Tage; ungelesen: 90 Tage | Zeitpunkt des Lesens bzw. der Erstellung; Entzug der Mannschaftsrolle des Empfängers | Täglicher automatischer Löschlauf; bei Entzug der Mannschaftsrolle sofort löschen; mit dem Benutzerkonto löschen. Benachrichtigungen werden nicht gesichert und nicht wiederhergestellt. **Technisch umgesetzt, in PROD seit 18.12.2026** (`e22_private.purge_notifications()`, siehe `docs/E22_TECHNISCHES_KONZEPT.md` §7). |
| Geplante Mannschaftswechsel (Ergänzung 27.12.2026, E04 Paket 5) | sofort nach der Ausführung; sonst mit dem Abschluss der geplanten Saison, spätestens 3 Monate nach deren Ende | Ausführung, Abschluss bzw. Ende der geplanten Saison | Mit dem Spieler löschen. Die Planung wird nicht gesichert und nicht wiederhergestellt. **Umgesetzt (E04 Paket 5c, seit 29.12.2026).** |
| Protokoll ausgeführter Sammelwechsel (Ergänzung 27.12.2026, E04 Paket 5) | 12 Monate | Zeitpunkt der Ausführung | Nur Anzahlen, keine Spielernamen; vor Änderungen geschützt, das Löschen nach Frist muss möglich sein. Die einzelnen Wechsel gehören zu den Spieler-Stammdaten. **Umgesetzt (E04 Paket 5c, seit 29.12.2026).** |
| Datenbank-Backups | maximal 35 Tage | Erstellung des Backups | Nach Ablauf überschreiben/löschen; gelöschte Daten dürfen aus Backups nicht regulär wieder verfügbar gemacht werden. |

## 3. Verbindliche Zusatzregeln

1. Fristen laufen ab dem genannten Auslöser. Für saisonbezogene Daten ist das Saisonende maßgeblich; der Saisonbezug muss zuverlässig gespeichert werden.
2. Beim Ausscheiden bzw. Ende einer Rolle werden nicht mehr benötigte Zugriffsrechte sofort entzogen. Die nachgelagerte Kontolöschfrist erlaubt keinen weiteren Zugriff.
3. Ein Benutzerkonto wird nur vollständig gelöscht, wenn keine weitere KadAssist-Mitgliedschaft, Rolle oder legitime Kontonutzung besteht. Vereins- und Teamzuordnungen sind getrennt vom globalen Benutzerkonto zu behandeln.
4. Ein Löschanspruch, wirksamer Widerruf oder Wegfall des Verarbeitungszwecks kann eine frühere Löschung erfordern. Die Standardfristen schränken Betroffenenrechte nach Art. 17 DSGVO nicht ein.
5. Eine längere Speicherung ist nur als eng begrenzte Ausnahme zulässig, wenn eine konkrete gesetzliche Aufbewahrungspflicht oder die notwendige Geltendmachung, Ausübung oder Verteidigung von Rechtsansprüchen dies rechtfertigt. Die Ausnahme ist zu dokumentieren; betroffene Daten sind zu sperren und vom normalen Sportbetrieb zu trennen.
6. Anonymisierung ist nur zulässig, wenn eine Re-Identifizierung mit vernünftigerweise verfügbaren Mitteln nicht mehr möglich ist. Pseudonymisierung oder das bloße Ausblenden eines Namens genügt nicht.
7. Für heruntergeladene JSON-Exporte auf privaten Geräten kann KadAssist die Löschung nicht technisch erzwingen. Nutzer und Vereine sind über sichere Ablage, Zweckbindung und eigenständige Löschung zu informieren.
8. Sicherungskopien dürfen nur innerhalb des festgelegten Backup-Zyklus fortbestehen. Nach einer Wiederherstellung ist ein Abgleich mit zwischenzeitlich wirksam gewordenen Löschungen vorzusehen.
9. **Mannschaftswechsel innerhalb desselben Vereins (Ergänzung 13.12.2026, E24):** Wechselt ein Spieler in eine andere Mannschaft desselben Vereins, ist das kein Ausscheiden. Die an das Ausscheiden geknüpften Fristen – Spieler-Stammdaten, Spielerfotos und Profilbilder sowie „spätestens 30 Tage nach Ausscheiden“ bei Notizen – beginnen durch den Wechsel nicht. Die saisonbezogenen Daten aus der Zeit in der bisherigen Mannschaft unterliegen weiterhin ihren saisonbezogenen Fristen. Notizen, die bei der bisherigen Mannschaft verbleiben, unterliegen weiterhin der Frist von 12 Monaten ab der letzten relevanten Aktualisierung.

## 4. Technische Abnahmekriterien

- Für jede Datenart existiert ein eindeutiger Fristauslöser und Zeitstempel (z. B. Austrittsdatum, Saisonende, letzte Aktualisierung, Ablaufdatum).
- Ein zentraler, regelmäßig ausgeführter Löschprozess ermittelt fällige Datensätze, berücksichtigt dokumentierte Ausnahmen und führt Löschungen sicher aus.
- Alle Speicherorte werden einbezogen: relationale Datensätze, Bildspeicher/Buckets, verknüpfte Dateien, Einladungs-Tokens, temporäre Exporte und Backups.
- Fremdschlüssel und abhängige Datensätze werden berücksichtigt; Löschungen dürfen keine ungewollten Datenreste oder inkonsistenten Verweise erzeugen.
- Löschläufe werden datensparsam protokolliert (z. B. Laufzeit, Kategorie, Anzahl, Ergebnis/Fehler), ohne gelöschte Inhalte erneut zu speichern.
- Fehlerfälle, Sperren/Legal Holds und Wiederherstellungen aus Backups erhalten einen dokumentierten Prozess.
- Vor PROD-Einsatz erfolgen DEV-Tests mit Testdaten: Frist noch nicht erreicht, Frist erreicht, frühzeitiger Löschanspruch, Ausnahme/Sperre, verknüpfte Fotos/Dateien, Backup-Wiederherstellung sowie Mehrfachvereins-/Teamkonstellationen.
- Die Umsetzung benötigt eine gesonderte Freigabe. Diese Matrix genehmigt weder SQL-Änderungen noch Migrationen oder PROD-Eingriffe.

## 5. Rechtliche und organisatorische Einordnung

Handels- und steuerrechtliche Aufbewahrungspflichten gelten nur für die jeweils erfassten Unterlagen und nicht pauschal für Trainingsanwesenheiten, Spielerfotos oder sportliche Historien. Die Verantwortlichkeit des jeweiligen Vereins und die Pflichten des Betreibers sind in Datenschutzerklärung und Auftragsverarbeitungsvertrag konsistent abzubilden.

## 6. Freigabestatus

Die fachlichen Standardfristen wurden am 17.11.2026 freigegeben. Die Matrix ist damit die fachliche Zielvorgabe für alle KadAssist-Vereine. Eine abschließende juristische Prüfung, technische Implementierung und DEV-Abnahme stehen noch aus. Bis dahin dürfen die Fristen nicht als automatisiert umgesetzt oder abschließend rechtlich geprüft dargestellt werden.

Zusatzregel 9 (Mannschaftswechsel innerhalb desselben Vereins) wurde am 13.12.2026 als fachliche Klarstellung ergänzt; sie ändert keine Standardfrist.

Am 19.12.2026 hat der Product Owner die Fristen für In-App-Benachrichtigungen aus E22 als Ergänzung der Matrix angenommen. Sie sind die bisher einzige technisch umgesetzte Frist dieser Matrix. Für alle übrigen Zeilen gilt weiterhin: nicht automatisiert umgesetzt. Die juristische Prüfung der Ergänzung steht wie für die übrigen Fristen aus.

Am 27.12.2026 hat der Product Owner die Fristen für geplante Mannschaftswechsel und das Protokoll ausgeführter Sammelwechsel (E04 Paket 5) angenommen („Ja, beide Fristen gelten so“). Technische Umsetzung und juristische Prüfung stehen aus.

Am 27.12.2026 hat der Product Owner außerdem K1 bis K5 angenommen: Sterne, Karten und Sperren samt Protokollen 3 Monate nach Saisonende (vorher 3 Jahre), Protokolle zum Saisonabschluss 3 Jahre. Juristische Prüfung steht aus.
