# KadAssist – Entscheidungsregister Datenschutz

Stand: 19.12.2026 (T01-Status, E22-Ergänzung und Entscheidungen T03–T05 nachgetragen; ursprünglicher Stand 17.11.2026)

Dieses Register hält die fachlichen Datenschutzentscheidungen fest. Es ersetzt weder die vollständigen Rechtsdokumente noch eine juristische Prüfung.

## T01 – Einheitliche private Bildspeicherung

- **Entscheidung:** Alle relevanten Bilder in KadAssist sollen einheitlich in privaten Storage-Buckets gespeichert werden.
- **Zielverhalten:** Kein öffentlicher Dateizugriff; Zugriff nur nach Berechtigungsprüfung, Bildauslieferung bei Bedarf über zeitlich begrenzte signierte URLs.
- **Status:** Fachlich entschieden und **technisch umgesetzt, in PROD** (Abgleich vom 19.12.2026, vom Product Owner bestätigt):
  - IMG-SEC-01 bis -03 (privater Bucket `player-photos`, Spalte `players.photo_path`, Profilbilder und Vereinsassets privat, Auslieferung über signierte URLs): in PROD seit 20./21.11.2026, Bild-Praxistests in PROD bestanden (21.11.2026). Nachweis: `docs/IMG_SEC_PROD_RELEASE_PACKAGE_2026-11-19.md`, `DB_MIGRATION_LOG.md` „IMG SEC PROD – letzte Migration IMG-SEC-03“.
  - IMG-SEC-04 (Spielerfotos für Vereinsadmins im Mannschaftskontext): in PROD seit 15.12.2026. Nachweis: `DB_MIGRATION_LOG.md`, DB-MIG-2026-IMG-SEC-04-PROD; `docs/img-sec-04/README.md`.
  - Alte Spielerfotos als Daten-URL in `players.photo_data`: laut IMG-SEC-Vorprüfung in PROD 0 befüllte Zeilen.
- **Nicht Teil von T01:** Das fristgerechte Löschen von Bildern (30 Tage nach Ausscheiden, D07) ist noch nicht umgesetzt; es gehört zur technischen Umsetzung von D07.
- **Grenze:** Diese Dokumentation ändert keine Buckets, Policies, Storage-Inhalte oder Code.

## T02 – Einheitliche Standard-Aufbewahrungs- und Löschfristen

- **Entscheidung:** Für alle KadAssist-Vereine gelten einheitliche, zentral vorgegebene Standardfristen.
- **Konfiguration:** Keine vereinsindividuellen Fristabweichungen innerhalb der Anwendung.
- **Konkretisierung:** Die Standardfristen werden je Datenkategorie in D07 geführt.
- **Status:** Fachlich entschieden und durch Freigabe der Matrix Version 1.0 am 17.11.2026 konkretisiert.

## D07 – Löschfristenmatrix Version 1.0

- **Freigabe:** Nutzerfreigabe am 17.11.2026.
- **Geltung:** Einheitliche Zielvorgabe für alle KadAssist-Vereine.
- **Fristen:** Spieler-Stammdaten 3 volle Kalenderjahre nach Ausscheiden; Trainingsanwesenheit/Rückmeldungen 2 Jahre nach Saisonende; Spieltags-/Verfügbarkeits-/Nominierungs- und Einsatzhistorien 3 Jahre nach Saisonende; Fotos/Profilbilder 30 Tage nach Ausscheiden; Notizen 12 Monate seit letzter relevanter Aktualisierung, spätestens 30 Tage nach Ausscheiden; Konten 30 Tage nach Ende der letzten Berechtigung; Einladungen 90 Tage; Rollen-/Berechtigungs- und Sicherheitsprotokolle 12 Monate; temporäre Server-Exporte 7 Tage; Datenbank-Backups maximal 35 Tage.
- **Ausnahmen:** Früheres Löschen bei wirksamem Löschanspruch, Widerruf oder Wegfall des Zwecks; eng begrenzte dokumentierte und gesperrte Ausnahmen bei konkreten gesetzlichen Pflichten oder Rechtsansprüchen.
- **Status:** Fachlich freigegeben; juristische Abschlussprüfung und technische Umsetzung/DEV-Abnahme ausstehend.
- **Ergänzung 13.12.2026 (E24):** Zusatzregel 9 – Mannschaftswechsel im selben Verein ist kein Ausscheiden.
- **Ergänzung 19.12.2026 (E22):** Neue Datenkategorie „In-App-Benachrichtigungen“ (gelesene 30 Tage nach dem Lesen, ungelesene 90 Tage nach Erstellung, sofort bei Entzug der Mannschaftsrolle). Vom Product Owner am 19.12.2026 als D07-Ergänzung angenommen. Dies ist die bisher **einzige technisch umgesetzte** D07-Frist (in PROD seit 18.12.2026, erster Lauf 19.12.2026 geprüft).

## T03 – „Ausscheiden“ eines Spielers für die Löschfristen

- **Entscheidung (Product Owner, 19.12.2026):** Für die Löschfristen gilt das **Deaktivieren** eines Spielers als Ausscheiden. Beim Deaktivieren speichert das System automatisch das Datum; beim Wiederaktivieren wird es wieder entfernt. Ein Mannschaftswechsel im selben Verein ist kein Ausscheiden (D07 Zusatzregel 9).
- **Abgrenzung zu E24:** E24 T-01 („inaktiv heißt nicht ausgeschieden“) gilt weiterhin für die Zugehörigkeitszeiträume (der Zeitraum bleibt offen). Für die Löschfristen ist dagegen T03 maßgeblich.
- **Status:** Fachlich entschieden, technisch nicht umgesetzt.

## T04 – Löschen statt Anonymisieren bei saisonbezogenen Daten

- **Entscheidung (Product Owner, 19.12.2026):** Nach Ablauf der saisonbezogenen Fristen (D07: Training 2 Jahre, Spieltage/Einsätze/Historie 3 Jahre) werden die Daten **gelöscht**, nicht anonymisiert. Das schließt Namenskopien (`*_name_snapshot`) und Protokolle (`*_audit`) dieser Einträge ein.
- **Begründung:** Echte Anonymisierung (D07 Zusatzregel 6) ist schwer nachweisbar; Löschen ist einfacher und sicherer.
- **Juristisch zu prüfen:** ob Löschen in allen Fällen ausreicht bzw. angemessen ist.
- **Status:** Fachlich entschieden, technisch nicht umgesetzt.

## T05 – Keine Rückkehr gelöschter Daten durch Wiederherstellung

- **Entscheidung (Product Owner, 19.12.2026):** Der Server merkt sich, welche Einträge wegen Fristablauf gelöscht wurden – nur Tabelle, Kennung, Kategorie und Datum, keine Inhalte. Eine Wiederherstellung (AP-BR02) ergänzt diese Einträge nicht wieder. Das setzt D07 Zusatzregel 8 um.
- **Reihenfolge:** Muss umgesetzt sein, bevor die erste echte Löschung von Daten läuft, die eine Wiederherstellung zurückbringen könnte.
- **Status:** Fachlich entschieden, technisch nicht umgesetzt.

## Hinweis zu Kürzeln

Der technische Datenschutz-Prüfbericht vom 17.11.2026 (Rechtspaket 0.5) nummeriert seine **Befunde** ebenfalls mit T01–T12. Diese Befund-Nummern sind nicht identisch mit den **Entscheidungen** T01–T05 in diesem Register (z. B. Befund T02 = externe Ressourcen von Google Fonts/jsDelivr).

## Verbindliche Projektgrenzen

- Dokumentationspflege erfolgt zunächst ausschließlich auf develop.
- main/PROD wird erst nach regulärem, ausdrücklich freigegebenem Releaseprozess aktualisiert.
- Keine SQL-Ausführung, Migration, Supabase-Änderung oder Codeänderung durch die vorliegende Dokumentation.
- Automatische Löschung ist nicht als umgesetzt zu bezeichnen, bevor Implementierung und Tests abgeschlossen sind.