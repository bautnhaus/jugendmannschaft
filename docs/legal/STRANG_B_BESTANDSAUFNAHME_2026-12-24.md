# E21 Strang B – Bestandsaufnahme Rechtstexte

- **Stand:** 24.12.2026
- **Status:** Entwurf. Entschieden am 24.12.2026: B-F3 A und B-F6 A (siehe Abschnitt 6). Keine Änderung an App, Datenbank, DNS oder PROD.
- **Grundlage:**
  - `OFFENE_PUNKTE_RECHT.md`
  - `KADASSIST_DATENSCHUTZ_ENTSCHEIDUNGEN.md`
  - `D07_LOESCHFRISTENMATRIX_V1_0.md`
  - `PROJECT_CONTEXT.md` (Hosting, Domain, Brevo)
  - lesende Durchsicht von `index.html` und `sw.js` auf `develop` (24.12.2026)

**Wichtig:** Dieses Dokument ist keine Rechtsberatung. Es sammelt, was da ist, was fehlt und was zu entscheiden ist. Punkte mit „juristisch zu prüfen“ entscheidet eine qualifizierte juristische Stelle, nicht das Projektteam.

## 1. Ziel

Die App soll am Ende die nötigen Rechtstexte enthalten: Impressum, Datenschutzhinweise, Nutzungsbedingungen und, wo nötig, Unterlagen für die Vereine. Strang B klärt dafür:
1. welche Texte gebraucht werden,
2. welche Angaben dafür fehlen,
3. wo die Texte in der App erscheinen,
4. was vorher juristisch zu prüfen ist.

## 2. Ist-Stand in der App (develop, 24.12.2026)

| Thema | Befund |
|---|---|
| Impressum, Datenschutz, Nutzungsbedingungen | **Kein Text und kein Link in der App.** Weder auf der Anmeldeseite noch auf der Seite „Deine Einladung“ noch unter „Mehr“ / „Einstellungen“. |
| Anmeldeseite | Logo, kurzer Werbetext, E-Mail, Passwort, „Anmelden“. Keine Links. Eine Selbstregistrierung gibt es nicht; neue Nutzer kommen nur per Einladung. |
| Seite „Deine Einladung“ | Passwort festlegen. Es gibt keinen Hinweis auf Nutzungsbedingungen oder Datenschutz und keine Zustimmung. |
| Speicher im Browser (`localStorage`) | 2 Einträge: Farbschema (`kaderkompass-theme-preference`) und „Neuigkeiten gesehen“ (`kadassist-news-seen`). Dazu kommt die Anmeldung von Supabase im Browser. |
| Offline-Speicher (`sw.js`) | Ein Service Worker speichert App-Dateien (`index.html`, `manifest.json`) im Browser-Cache. |
| Externe Abrufe beim Öffnen der App | **Google Fonts** (`fonts.googleapis.com`, 2 Einbindungen, u. a. Symbolschrift) und **jsDelivr** (`cdn.jsdelivr.net`, Supabase-Bibliothek). Dabei geht die IP-Adresse der Nutzer an diese Anbieter. Das ist seit dem Prüfbericht vom 17.11.2026 (Befund T02) offen. |
| Bilder | Spielerfotos, Profilbilder und Vereinslogos liegen privat (T01, in PROD). Zum Hochladen von Spielerfotos gibt es keinen Hinweis auf eine Einwilligung. |

## 3. Beteiligte Dienste (Empfänger von Daten)

| Dienst | Wofür | Ort/Vertrag | Status |
|---|---|---|---|
| Supabase | Datenbank, Anmeldung, Dateien, Edge Functions | DPA, Unterauftragsverarbeiter, Region | juristisch zu prüfen (offener Punkt 5) |
| GitHub Pages | Auslieferung der App unter `kadassist.de` (Server-Protokolle mit IP-Adresse) | Plan und DPA-Abdeckung | juristisch zu prüfen (offener Punkt 5) |
| Brevo | Versand der Mails zur Anmeldung und Einladung | AVV/Empfänger | zu prüfen (Ergänzung 19.12.2026) |
| Cloudflare | DNS der Domain (Free Plan) | Ob Cloudflare nur DNS macht oder auch Zugriffe weiterleitet, ist hier nicht geprüft. Dafür wäre ein lesender Blick in Cloudflare nötig, nur nach Freigabe. | offen |
| STRATO | Domain-Vertrag `kadassist.de`, ggf. Postfach für Kontakt-E-Mail | – | E-Mail nicht eingerichtet (offener Punkt 1) |
| Google Fonts, jsDelivr | Schriften und Programmbibliothek (siehe Abschnitt 2) | – | lokal ausliefern oder juristisch bewerten |
| GitHub Actions | Wöchentliche Prüfung und Löschläufe (nur Ja/Nein in den Protokollen) | – | Einordnung öffentliche Protokolle: juristisch zu prüfen (Zeitplan-Konzept) |

## 4. Welche Texte gebraucht werden

Die Rollen folgen dem gewählten Zielmodell aus den offenen Punkten:
- Der **Verein** ist verantwortlich für die Daten seiner Spieler und Mitglieder.
- Der **Betreiber von KADAssist** arbeitet für den Verein (Auftragsverarbeiter).
- Für den eigenen Webauftritt und die Konten ist der Betreiber selbst verantwortlich.

Das ganze Modell ist **juristisch zu prüfen**.

| Nr. | Text | Für wen | Vorlage vorhanden? | Abhängig von |
|---|---|---|---|---|
| B1 | **Impressum** | alle Besucher | Entwurf im Rechtspaket 0.5 (nicht im Repository) | Betreiberangaben (B-F1), Kontakt-E-Mail (B-F2). Pflicht im kostenlosen Modell: juristisch zu prüfen (DDG § 5) |
| B2 | **Datenschutzhinweise** (D02) für Nutzer der App: Konto, Anmeldung, Hosting, Mails, Speicher im Browser, Löschfristen aus D07 | Nutzer mit Konto | Entwurf im Rechtspaket 0.5 | Dienste (Abschnitt 3), Rollenmodell, D07, Google Fonts/jsDelivr |
| B3 | **Nutzungsbedingungen** | Vereine und Nutzer | im Rechtspaket 0.5? **bitte bestätigen** | Rollenmodell, Haftung, Kündigung/Löschung. Ob eine Zustimmung nötig ist: juristisch zu prüfen |
| B4 | **Vertrag zur Auftragsverarbeitung (AVV, D04)** mit Anlagen (TOM, Unterauftragsverarbeiter) | Vereine | Entwurf im Rechtspaket 0.5 | Dienste (Abschnitt 3), TOM. Juristisch zu prüfen |
| B5 | **Vorlage für Vereine:** Information der Spieler und Eltern, Einwilligung für Fotos | Vereine (geben sie weiter) | unklar | Rollenmodell, Altersgruppen. Juristisch zu prüfen |
| B6 | **Hinweis Streitbeilegung** (VSBG § 36) | alle | – | ob nötig: juristisch zu prüfen |

Die Word-Entwürfe D01–D06 liegen nur im ZIP des Rechtspakets 0.5 (Übergabe 12.12.2026). Welche Nummer zu welchem Text gehört, ist hier nur für D02 (Datenschutzerklärung) und D04 (AVV) belegt. Für D01, D03, D05 und D06 bitte bestätigen.

## 5. Wo die Texte in der App erscheinen könnten (Vorschlag, noch keine Oberfläche)

Die Oberfläche folgt später dem Design System (`docs/design-system/DESIGN_SYSTEM.md`), mit Vorschau und eigener Freigabe.

| Ort | Vorschlag |
|---|---|
| Anmeldeseite | Kleine Links „Impressum“ und „Datenschutz“ unten, ohne Anmeldung erreichbar |
| Seite „Deine Einladung“ | dieselben Links; dazu je nach B-F5 ein Hinweis oder eine Zustimmung zu den Nutzungsbedingungen |
| „Mehr“ → „Einstellungen“ | neuer Bereich „Rechtliches“ mit allen Texten und der Kontakt-E-Mail |
| Form der Texte | eigene, einfache Seiten (z. B. `kadassist.de/impressum`), ohne Anmeldung erreichbar. So sind sie auch aus Mails verlinkbar |

Ob „leicht erkennbar und unmittelbar erreichbar“ damit erfüllt ist, ist juristisch zu prüfen.

## 6. Offene Fragen an den Product Owner

| Nr. | Frage | Optionen | Empfehlung |
|---|---|---|---|
| B-F1 | **Betreiberangaben:** Name, ladungsfähige Anschrift, Betreiberstatus (Privatperson? Gewerbe?) | nur Du kannst sie liefern; sie werden nicht erfunden | Du lieferst sie, wenn die Texte geschrieben werden, nicht im Chat, wenn Du das nicht möchtest. Sie können auch erst direkt in den Text kommen. |
| B-F2 | **Kontakt-E-Mail:** Ist `kontakt@kadassist.de` (und ggf. `datenschutz@kadassist.de`) bei STRATO eingerichtet und getestet? | A einrichten und testen; B andere Adresse | A. Keine Adresse veröffentlichen, bevor der Empfang getestet ist. |
| B-F3 | **Grundlage der Texte:** Entwürfe aus dem Rechtspaket 0.5 übernehmen oder neu schreiben? | A Rechtspaket 0.5 als Grundlage (Du lädst die Dateien hoch, ich übertrage sie als Markdown nach `docs/legal/` und arbeite die bekannten Änderungen ein = Version 0.6); B neu schreiben | A. Es gibt schon geprüfte Arbeit; die Liste der nötigen Änderungen steht in `OFFENE_PUNKTE_RECHT.md` Abschnitt 7. **Entscheidung Product Owner 24.12.2026: A.** Dateien am 24.12.2026 unverändert übernommen: `docs/legal/rechtspaket/`. Damit ist auch belegt: D01 Impressum, D02 Datenschutzerklärung, D03 Nutzungsbedingungen, D04 AVV, D05 Spieler-/Elterninformation, D06 Einwilligungen. |
| B-F4 | **Form:** eigene Seiten ohne Anmeldung | A eigene Seiten; B nur in der App nach Anmeldung | A. Impressum und Datenschutz müssen auch ohne Konto erreichbar sein (juristisch zu prüfen). |
| B-F5 | **Zustimmung beim Einladen:** Sollen neue Nutzer beim Passwortfestlegen den Nutzungsbedingungen zustimmen? | A nur Hinweis mit Link; B Zustimmung mit Speicherung (Datum und Version) | offen, juristisch zu prüfen. B bräuchte eine Datenbankänderung. |
| B-F6 | **Google Fonts und jsDelivr** lokal ausliefern | A lokal ausliefern (eigenes technisches Paket); B so lassen und im Datenschutztext erklären | A. Dann fällt eine Übermittlung an Dritte weg und der Datenschutztext wird einfacher. **Entscheidung Product Owner 24.12.2026: A.** Anforderung: `docs/e21-rechtstexte/b1-lokale-ressourcen/ANFORDERUNG.md`. |
| B-F7 | **Juristische Prüfung:** Wer prüft die Texte vor der Veröffentlichung, und wann? | z. B. Anwalt, Verband (DFB/Landesverband), Datenschutzberatung | Bitte festlegen; ohne Prüfung keine Veröffentlichung. |

## 7. Vorgeschlagene Reihenfolge

1. **B0 Eingaben sammeln:** B-F1 bis B-F3 und B-F7 klären, Rechtspaket 0.5 bereitstellen.
2. **B1 Technik vorab (falls B-F6 A):** Schriften und Supabase-Bibliothek lokal ausliefern. Eigenes Paket: DEV, Praxistest, PROD.
3. **B2 Texte Version 0.6** als Markdown in `docs/legal/`, mit allen bekannten Änderungen (Abschnitt 3, D07, Brevo, E22, Löschfristen L0–L7, Wochenprüfung).
4. **B3 Juristische Prüfung** der Texte (außerhalb des Projekts).
5. **B4 Oberfläche in DEV:** Seiten und Links nach Design System, DEV-Praxistest.
6. **B5 PROD** nach Freigabe.

Die Texte werden erst veröffentlicht, wenn Betreiberangaben und Kontakt-E-Mail bestätigt sind und die juristische Prüfung abgeschlossen ist.

## 8. Nachträge

- **B-F8 (24.12.2026):** In DEV liegen nur synthetische Testdaten und Testkonten. Der Product Owner hat das bestätigt.
- **B-F9 (24.12.2026):** Der Product Owner hat erlaubt, die DNS-Einträge von `kadassist.de` in Cloudflare nur lesend anzusehen. Der Abruf über die Cloudflare-Schnittstelle wurde aber von einer Sperrregel der Sitzung abgelehnt. Nach Einzelfreigabe dieses einen Aufrufs durch den Product Owner wurden die Einträge am 24.12.2026 doch noch gelesen (`dns_records`, Zone `kadassist.de`, nur lesen, nichts geändert).
  - **Befund:** 19 Einträge, **alle „DNS only“, keiner über Cloudflare geleitet (Proxy 0)**.
  - `kadassist.de` (A/AAAA) zeigt auf GitHub Pages (185.199.108–111.153, 2606:50c0:8000–8003::153). `www` ist ein CNAME auf `kadassist.de`, `dev` ein CNAME auf GitHub Pages.
  - Mail: Die MX-Einträge zeigen auf STRATO (`smtpin.rzone.de`). Dazu gibt es Autoconfig/Autodiscover von STRATO, DKIM für Brevo unter `mail.kadassist.de` und DMARC `p=reject`.
  - **Folge für D02:** Cloudflare erhält keine Verbindungsdaten der Nutzer, ein kurzer Satz reicht (eingetragen in D02 0.6, Abschnitt 3.4).
  - **Hinweis zu B-F2:** Der Empfang von Mails für `kadassist.de` ist auf STRATO eingerichtet. Ob die Postfächer `kontakt@` und `datenschutz@` existieren und Mails ankommen, zeigt das nicht. Das muss noch getestet werden.

- **B-F2 (25.12.2026):** erledigt. `kontakt@kadassist.de` und `datenschutz@kadassist.de` sind Aliasse von `webmaster@`. Empfang und Versand sind getestet; dafür war der SPF-Eintrag in Cloudflare nötig, den der Product Owner angelegt hat.
