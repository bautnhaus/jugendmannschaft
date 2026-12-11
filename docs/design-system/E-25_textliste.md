# E-25 · Textliste „heute → neu“ (Vorschlag, 11.12.2026)

> **Status: ✅ Umgesetzt, auf DEV geprüft laut Deiner Rückmeldung.** Freigegeben am 11.12.2026 („Ja, setz die Liste so um“), alle Texte in `index.html` umgesetzt.
> Regeln aus `DESIGN_SYSTEM.md` §9: Du-Form, kurze Sätze, keine Technikbegriffe für normale Nutzer, Buttons nennen die Aktion, bei Abbruch, Sperre und Vorschau steht „Es wurde nichts geändert.“
> Fachbegriffe, Fehlercodes und technische Meldungen bleiben erhalten, sind aber nur noch für Superadmins in den technischen Details sichtbar.

## A · Verwaltung → Daten

| # | Heute | Neu |
|---|---|---|
| A1 | Button **„JSON sichern“** | **„Backup erstellen“** |
| A2 | „Für Verein oder Mannschaft den konkreten Datensatz auswählen. Das Plattformbackup benötigt keinen einzelnen Kontext.“ | „Wähle den Verein oder die Mannschaft aus, die Du sichern willst. Für das Backup der ganzen App musst Du nichts auswählen.“ |
| A3 | „Für diesen Backup-Umfang fehlt die erforderliche Rolle oder der Kontext.“ | „Für dieses Backup fehlen Dir die Rechte, oder es ist keine Mannschaft ausgewählt. Es wurde nichts geändert.“ |
| A4 | „Das Backup wird im Browser verschlüsselt. Das Passwort wird nicht an den Server übertragen.“ | „Das Backup wird auf Deinem Gerät verschlüsselt. Dein Passwort verlässt Dein Gerät nicht.“ |
| A5 | „Passwort nicht gültig: mindestens 12 Zeichen, maximal 1.024 UTF-8-Bytes.“ | „Das Passwort muss mindestens 12 Zeichen lang sein.“ (Die Obergrenze erreicht praktisch niemand. Sie wird weiter geprüft, aber nicht mehr genannt.) |
| A6 | „Serverexport fehlgeschlagen (…)“ / „Der Server hat ein leeres Paket zurückgegeben.“ / „Backup fehlgeschlagen: …“ | „Das Backup konnte nicht erstellt werden. Bitte versuche es später noch einmal. Es wurde nichts geändert.“ Der technische Grund steht nur für Superadmins dahinter. |

## B · „Backup prüfen“

| # | Heute | Neu |
|---|---|---|
| B1 | „Die Prüfung entschlüsselt das Backup nur lokal in diesem Browser. Sie validiert das Paketmanifest, die ZIP-Einträge und die tatsächlichen Größen der enthaltenen Asset-Dateien. Es werden keine Daten importiert oder an Supabase übertragen.“ | „Die App öffnet das Backup nur auf Deinem Gerät und prüft, ob es vollständig und unbeschädigt ist. Dabei wird nichts geändert und nichts hochgeladen.“ |
| B2 | Feldname „Verschlüsselte Backup-Datei (.kadbackup)“ | „Backup-Datei“ |
| B3 | Button **„Paket prüfen“** | **„Backup prüfen“** |
| B4 | Fortschritt „Backup wird lokal entschlüsselt und ZIP-Paket geprüft…“ | „Backup wird geprüft …“ |
| B5 | „Backup entschlüsselt und AP-BR02-Paketprüfung bestanden – es wurde nichts wiederhergestellt.“ | „Das Backup ist in Ordnung. Es wurde nichts geändert.“ |
| B6 | „Schema, ausgewählte Tabellen, Datensatz-IDs, interne Referenzen, ZIP-Einträge, Asset-Manifest und tatsächliche Asset-Bytegrößen geprüft. … Datentabellen, … Assets und … Asset-Daten geprüft.“ | Für alle: „Geprüft: {n} Bereiche, {n} Dateien und Bilder ({Größe}).“ mit richtiger Einzahl/Mehrzahl („1 Datei“, „2 Dateien“). Der heutige Satz bleibt nur in den technischen Details. |
| B7 | „Keine Dateien oder Bilder im Paketmanifest aufgeführt“ | „Keine Dateien oder Bilder im Backup“ |
| B8 | „Datenbereich ausgewählt; keine Tabellenwerte im Manifest“ | „Bereich ist im Backup, aber leer“ |
| B9 | „Prüfung fehlgeschlagen: Passwort falsch oder Datei beschädigt.“ | „Das Backup lässt sich nicht öffnen. Prüfe das Passwort. Wenn es stimmt, ist die Datei vielleicht beschädigt. Es wurde nichts geändert.“ |
| B10 | „Prüfung fehlgeschlagen: {technische Meldung}“ | „Das Backup konnte nicht geprüft werden. Es wurde nichts geändert.“ Die Meldung steht nur für Superadmins dahinter. |

## C · Vorschau der Wiederherstellung

| # | Heute | Neu |
|---|---|---|
| C1 | Überschrift „Zielbestand abgleichen“ | „Mit den aktuellen Daten vergleichen“ |
| C2 | Button **„Wiederherstellung prüfen (Vorschau)“** | **„Vorschau anzeigen“** |
| C3 | „Der sichere Zielabgleich ist für Restore V1 nur bei einem Mannschaftsbackup oder einem Vereinsbackup mit exakt einer ausgewählten, hier aktiven Mannschaft verfügbar. Mehrteam- und Plattformpakete bleiben gesperrt. Es wurde nichts geändert.“ | „Wiederherstellen geht nur mit dem Backup einer einzelnen Mannschaft. Diese Mannschaft muss hier gerade ausgewählt sein. Es wurde nichts geändert.“ |
| C4 | „Zielabgleich fehlgeschlagen; keine Änderungen ausgeführt. Fehlercode: … · Mannschafts- und Referenzprüfung · HTTP 500.“ | „Die Vorschau konnte nicht erstellt werden. Bitte versuche es später noch einmal. Es wurde nichts geändert.“ Fehlercode, Prüfschritt und HTTP-Status stehen nur für Superadmins dahinter. |
| C5 | „Der konsolidierte Restore-Vorschlag fehlt in der Preview-Antwort.“ | Fällt unter C4 (gleicher Text für alle, Detail nur für Superadmins). |
| C6 | „Die Vorschau ist vollständig, aber der Server hat keinen Prüfnachweis ausgestellt. Es wurde nichts geändert. Bitte versuche es später erneut.“ | „Die Vorschau ist fertig, aber die Wiederherstellung kann gerade nicht freigegeben werden. Bitte versuche es später noch einmal. Es wurde nichts geändert.“ |

## D · Kleinigkeiten an anderen Stellen

| # | Heute | Neu |
|---|---|---|
| D1 | „E-Mail-Änderung gestartet. Bitte die Bestätigungs-E-Mail(s) beachten.“ | „Fast geschafft: Bestätige die Änderung über den Link in der E-Mail, die wir Dir geschickt haben.“ |
| D2 | „Aktion gespeichert; Aktualisierung der Anzeige fehlgeschlagen: …“ | „Gespeichert. Die Anzeige ist noch nicht aktuell. Lade die Seite bitte neu.“ |
| D3 | „Sperraktion konnte nicht ausgeführt werden: …“ | „Das hat nicht geklappt. Es wurde nichts geändert. Bitte versuche es noch einmal.“ |
| D4 | „Verein und Datei wurden angelegt, aber die Wappenverknüpfung ist fehlgeschlagen: …“ | „Der Verein ist angelegt, aber das Wappen fehlt noch. Lade es bitte in den Vereinsdaten noch einmal hoch.“ |
| D5 | Bestätigungsdialog: Ersatz-Beschriftung „OK“, falls ein Aufruf keinen Text mitgibt | „Bestätigen“ (heute gibt jeder Aufruf einen eigenen Text mit, sichtbar ändert sich also nichts) |

## Bewusst nicht geändert

- **Technische Details** im Wiederherstellen-Ablauf (nur Superadmin): Fachbegriffe bleiben, so wie in E-21 entschieden.
- **„Anmeldung fehlgeschlagen: …“**: Die Meldungen kommen vom Anmeldedienst. Das wäre ein eigener Schritt, weil dafür die möglichen Meldungen übersetzt werden müssten.
- **Allgemeine Fehlermeldungen in anderen Bereichen**, die heute nur den technischen Grund zeigen (rund 30 Stellen wie Spieler speichern oder Foto hochladen): Diese würde ich gesammelt in einem zweiten Schritt angehen, mit dem Muster „Was ist passiert, was kannst Du tun“.
