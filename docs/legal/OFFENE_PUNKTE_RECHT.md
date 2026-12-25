# KadAssist – Offene Punkte Recht und Datenschutz (E21)

Stand: 19.12.2026

Quelle: Übergabepaket vom 12.12.2026 (`00_UEBERGABE_KADASSIST_2026-12-12`, Abschnitte 6–9). Die Inhalte wurden am 19.12.2026 mit Freigabe des Product Owners inhaltlich unverändert übernommen. Ergänzungen aus dem Abgleich vom 19.12.2026 sind als solche gekennzeichnet.

**Wichtig:** Diese Liste ist keine Rechtsberatung und keine juristische Freigabe. Punkte mit dem Hinweis „juristisch zu prüfen“ entscheidet nicht das Projektteam, sondern eine qualifizierte juristische Stelle.

## 1. Kontakt-E-Mail (Entscheidung des Product Owners vom 12.12.2026)

- Anbieter/Paket: STRATO „Domain“ / Domain-Paket.
- Gewünschte öffentliche Kontaktadresse: `kontakt@kadassist.de`.
- Gewünschte Datenschutzadresse: `datenschutz@kadassist.de`.
- Falls nur eine Adresse möglich ist: `kontakt@kadassist.de` für allgemeine Anfragen und Datenschutzanfragen.
- **Status: nicht eingerichtet, nicht getestet.** Ob das Paket Postfach und Alias enthält, ist im STRATO-Kundenkonto zu prüfen. Die frühere Annahme, dass Aliase verfügbar sind, ist nicht bestätigt.
- **Ergänzung 24.12.2026 (Product Owner):**
  - `kontakt@kadassist.de` und `datenschutz@kadassist.de` sind als **Aliasse** des Hauptpostfachs `webmaster@kadassist.de` eingerichtet. **Der Empfang über beide Aliasse funktioniert.**
  - **Senden geht bisher nicht, auch nicht über das Hauptpostfach.** Die Ursache ist unklar.
  - **Vermutung (nicht geprüft):** Die DNS liegt bei Cloudflare. Dort gibt es einen DMARC-Eintrag mit `p=reject`, aber **keinen SPF-Eintrag** für `kadassist.de` und **keinen DKIM-Schlüssel von STRATO** (Lesung vom 24.12.2026, siehe `STRANG_B_BESTANDSAUFNAHME_2026-12-24.md` Abschnitt 8). Empfänger könnten Mails von `@kadassist.de` deshalb abweisen.
  - Eine Änderung an der DNS braucht eine ausdrückliche Freigabe.
  - **Bestätigt am 24.12.2026:** Beim Senden über das STRATO-Webmail an eine Gmail-Adresse kommt die Meldung „550 5.7.26 Empfang abgelehnt wegen DMARC Policy von kadassist.de“ (Bildschirmfoto des Product Owners). Damit ist das fehlende SPF die Ursache.
  - **Lösung:** ein TXT-Eintrag in Cloudflare für `kadassist.de` mit `v=spf1 redirect=_spf.strato.com`. Das ist der STRATO-Standard für eigene Nameserver.
  - **Stand:** Der Product Owner hat Claude den Eintrag freigegeben („Versuche du es“). Der Versuch über die Cloudflare-Schnittstelle schlug fehl: Die Verbindung hat keine Schreibrechte. **Angelegt wurde nichts.** Den Eintrag legt jetzt der Product Owner im Cloudflare-Dashboard an.
  - **Erledigt 25.12.2026:** Der Product Owner hat den TXT-Eintrag `@` = `v=spf1 redirect=_spf.strato.com` (DNS only, TTL Auto) im Cloudflare-Dashboard selbst angelegt (Bildschirmfoto: 20 Einträge, davon der neue SPF-Eintrag). **Der Versand aus dem STRATO-Webmail über `webmaster@kadassist.de` funktioniert jetzt.** **Ergänzung 25.12.2026:** Der Versand aus der iPhone-Mail mit `kontakt@` und mit `datenschutz@` als Absender funktioniert ebenfalls (Product Owner). **Damit sind beide Adressen eingerichtet und in beide Richtungen getestet (B-F2 erledigt).** Optional später: DKIM von STRATO.
  - **Davon getrennt:** Die iPhone-Mail meldet „Verbindung zu smtp.strato.de fehlgeschlagen“. Das liegt an den SMTP-Einstellungen im iPhone (ganze Adresse als Benutzername, SSL, Port 465), nicht an der DNS.

Vorgehen:
1. Vorläufig beide Adressen als Wunschadressen führen.
2. Im STRATO-Kundenkonto prüfen, ob `kontakt@kadassist.de` als Postfach und `datenschutz@kadassist.de` als Alias oder zusätzliche Adresse eingerichtet werden kann.
3. Wenn nur eine Adresse möglich ist: `kontakt@kadassist.de` in Impressum und Datenschutzerklärung verwenden.
4. Keine Adresse als erreichbar darstellen, bevor Einrichtung und Empfang getestet sind.

## 2. Fehlende Betreiberangaben (nur durch den Betreiber zu liefern)

Diese Angaben dürfen nicht erfunden werden:
- Vollständiger Name des Betreibers.
- Ladungsfähige Anschrift.
- Bestätigte, erreichbare öffentliche Kontakt-E-Mail (siehe Abschnitt 1).
- Optional Telefonnummer oder weiterer direkter Kontaktweg.
- Rechtsform/Betreiberstatus endgültig bestätigen (bisherige Arbeitsannahme: natürliche Person/Privatperson, keine Gesellschaft).
- Ob ein Gewerbe angemeldet ist bzw. eine selbständige/geschäftliche Tätigkeit vorliegt.
- Umsatzsteuer-/Steuernummer nur, falls rechtlich erforderlich bzw. vorhanden; nicht unnötig öffentlich angeben.
- Registereintrag nur, falls vorhanden.
- Verbraucherstreitbeilegung: Teilnahme-/Pflichtstatus klären (juristisch zu prüfen).

## 3. Durch Recherche oder technische Prüfung klärbar

- Aktuelle Gesetzeslage und Hinweise der Aufsichtsbehörden.
- Aktuelle Vertragsbedingungen, AVV/DPA und Unterauftragsverarbeiter von Supabase und GitHub.
- **Ergänzung 19.12.2026:** Brevo ist laut `PROJECT_CONTEXT.md` als SMTP-Dienst für Auth-Mails eingerichtet und damit in Datenschutzerklärung (D02) und AVV (D04) als Empfänger/Unterauftragsverarbeiter zu prüfen.
- STRATO-Leistungsumfang anhand des konkreten Tarifs und des Kundenkontos.
- Aktueller Repository-Stand und technische Konfigurationen (nur lesend).
- **Ergänzung 19.12.2026:** Backup-/PITR-Stand der Supabase-Projekte (laut `PROJECT_CONTEXT.md` Free-Plan, nicht unabhängig bestätigt) – relevant für die D07-Zeile „Datenbank-Backups maximal 35 Tage“.

## 4. Vom Betreiber einzuholen oder zu bestätigen

- Name und ladungsfähige Anschrift.
- Tatsächlich eingerichtete und getestete E-Mail-Adresse(n).
- Betreiber-, Gewerbe- bzw. Unternehmerstatus.
- Tatsächliche Organisation und Kontaktperson für Datenschutzanfragen.
- Falls erforderlich: Verträge/Bestellübersichten aus STRATO- und Supabase-Konto, gebuchte Pläne, abgeschlossene Vertragsunterlagen.
- Bestätigung der tatsächlichen Produktnutzung und der verantwortlichen Vereine.

## 5. Juristisch zu prüfen

- Rollenverteilung: Verein als Verantwortlicher, KadAssist-Betreiber als Auftragsverarbeiter (gewähltes Zielmodell); konkrete Datenflüsse und Ausnahmen prüfen.
- Rechtsgrundlagen je Verarbeitung und Altersgruppe.
- Speicherfristen und deren Begründung; D07 insgesamt, insbesondere die mehrjährige Speicherung nach Ausscheiden. Dazu gehört auch die Ergänzung „In-App-Benachrichtigungen“ vom 19.12.2026.
- Impressumspflicht nach DDG § 5 im konkreten (kostenlosen, werbefreien) Angebotsmodell.
- Informationspflichten nach VSBG § 36 und mögliche Ausnahmen.
- Benennung eines Datenschutzbeauftragten (BDSG § 38) anhand der tatsächlichen Verarbeitung.
- Einordnung von Local Storage und anderen Zugriffen auf Endgeräte (TDDDG § 25).
- Datenschutz-Folgenabschätzung: dokumentierte Risikoprüfung.
- AVV-Anlagen, TOM und Unterauftragsverarbeiter.
- Foto- und Einwilligungsprozesse und tatsächliche Löschbarkeit.
- GitHub: Vertrags-/DPA-Abdeckung abhängig vom gebuchten Plan.
- Supabase: DPA, Unterauftragsverarbeiter und internationale Verarbeitung.
- **Ergänzung 19.12.2026:** Einbindung von Google Fonts und jsDelivr in `index.html` (Befund T02 des Prüfberichts vom 17.11.2026; Stand 19.12.2026 weiterhin eingebunden) – lokal ausliefern oder Übermittlung rechtlich bewerten. **Erledigt 24.12.2026 (E21 B1):** Beide werden selbst ausgeliefert, in DEV und PROD (Deploy PROD Lauf 51671136750); keine Übermittlung mehr an diese Anbieter.
- **Ergänzung 19.12.2026:** Wiederherstellung aus Sicherungsdateien (AP-BR02): Die Wiederherstellung ergänzt Daten aus einer Datei auf dem Gerät des Nutzers. Eine ältere Datei könnte Daten zurückbringen, die nach D07 bereits gelöscht wurden. D07 Zusatzregel 8 verlangt einen Abgleich. Die technische Lösung gehört zur Umsetzung von D07; die Einordnung heruntergeladener Sicherungsdateien (D07 Zusatzregel 7 oder Zeile „Datenbank-Backups“) ist mit zu prüfen.
- **Ergänzung 22.12.2026:** Superadmin-Sicherungstabelle `ap02_release_private.superadmin_membership_backup` (AP02, PROD seit 20.11.2026): eine Kopie der früheren Vereins- und Mannschaftsrollen des Superadmins, nur als technischer Rückweg für AP02, ohne festes Löschdatum. Entscheidung des Product Owners (L7-F8): bleibt vorerst. Juristisch zu prüfen: ob die Aufbewahrung ohne festes Ende zulässig ist oder eine Frist gesetzt werden muss.

## 6. Überholte Befunde des technischen Prüfberichts vom 17.11.2026

Die folgenden Befunde aus `07_Technischer_Datenschutz_Pruefbericht.docx` (Rechtspaket 0.5) gelten laut Repository nicht mehr (Abgleich vom 19.12.2026, vom Product Owner bestätigt):

| Befund | Damals | Stand laut Repository |
|---|---|---|
| T01 | Buckets `profile-avatars` und `club-assets` öffentlich | privat seit IMG-SEC-03 (PROD 20.11.2026) |
| T04 | Spielerfotos als Daten-URL in `players.photo_data` | neue Fotos über privaten Bucket `player-photos`; in PROD 0 befüllte `photo_data`-Zeilen |
| T08 | Einladungs-Redirect auf GitHub Pages | Site- und Redirect-URL auf `https://kadassist.de/` gesetzt und bestätigt |
| 4.5 | Mailanbieter nicht feststellbar | Brevo als SMTP eingerichtet |

Nicht neu geprüft und daher weiter offen: T09 (SECURITY-DEFINER-Funktionen), T10 (Leaked Password Protection), T11 (FORCE RLS), T12 (Service Worker), T05/T06 (keine echte Löschung von Spielern/Konten – Teil der D07-Umsetzung), T07 (personenbezogene Daten in Sicherungsdateien).

## 7. Rechtsdokumente (Rechtspaket 0.5, nicht im Repository)

Die Word-Entwürfe D01–D06, das Quellen- und Prüfregister und der Gesamtentwurf liegen im ZIP-Rechtspaket 0.5 (Übergabepaket vom 12.12.2026). Sie sind Entwürfe und nicht veröffentlichungsreif. Für Version 0.6 sind mindestens die Punkte aus Abschnitt 6, Brevo, die Kontakt-E-Mail, D07 Zusatzregel 9 und die E22-Ergänzung einzuarbeiten sowie die Versionsnummern zu vereinheitlichen (ZIP 0.5 enthält Gesamtentwurf 0.4).
