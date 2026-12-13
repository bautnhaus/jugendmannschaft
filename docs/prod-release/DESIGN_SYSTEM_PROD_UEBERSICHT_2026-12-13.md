# Übersicht: Design System nach PROD (13.12.2026)

Stand: **Abgeschlossen am 13.12.2026** (Lauf 49085935164, PROD geprüft laut Deiner Rückmeldung „Passt“). Ursprünglich: Übersicht zur Entscheidung.

## 1 · Ausgangslage

| | Stand |
|---|---|
| PROD (`main`) | Commit `2a6758b` vom 10.12.2026 (AP-BR02 B6, Wiederherstellung freigeschaltet), Lauf „Deploy PROD“ 48530712487 |
| DEV (`develop`) | 151 Commits weiter (alle aus Claude-Sitzungen) |
| Geänderte Programmdateien | nur `index.html` und `manifest.json` |
| Sonst geändert | nur Dokumentation (`docs/`, `CLAUDE.md`, `README.md`, `PROJECT_CONTEXT.md`, `DB_MIGRATION_LOG.md`) |

## 2 · Datenbank und Server-Funktionen

- **Keine Änderung nötig.** Seit dem 10.12.2026 gibt es keine neuen Migrationen und keine geänderten Edge Functions (`supabase/` unverändert).
- `index.html` nutzt in DEV genau dieselben Datenbank-Funktionen, Tabellen und Server-Funktionen wie in PROD (Abgleich aller `rpc(…)`, `from(…)` und Funktionsaufrufe: gleich).
- `DB_MIGRATION_LOG.md` enthält seit dem 10.12. nur drei Lesezugriffe auf DEV (12.12.2026), keine Änderung.
- Die Wappenregel für Superadmins (IMG-SEC-03) und die Wiederherstellung sind seit Etappe B schon in PROD.

## 3 · Was nach PROD käme

**Aussehen (Design System, alles auf DEV geprüft):**
- Grundlagen: Farben, Abstände, Radien und Schriftgrößen aus einer Quelle (Tokens), Dunkelmodus unabhängig von der Handy-Einstellung (E-01, E-02, T-01/T-02, E-11).
- Bausteine einheitlich: Knöpfe, Tab-Leisten, Chips und Badges, Icon-Knöpfe, Eingabefelder, Checkboxen, Datei-Auswahl, Karten, Hinweise, Kennzahl-Kacheln, Listen (E-03 bis E-10, E-12 bis E-19, E-22, E-23).
- Dialoge mit ✕ und einheitlichem Fuß, Ablauf-Dialoge, Ergebnis-Ansicht, Fortschritt und Toast (E-08, E-14, E-20, E-21, E-24).
- Texte in einfacher Sprache im Backup-Bereich (E-25), Icons und Pfeile einheitlich (E-27, E-28), Auswahl „Wie viele Teams?“ als Karten (E-29).
- Bereich „Mehr“ und Verwaltung neu geordnet: ein Seitenkopf, ein Zurück-Pfeil, kürzere Wege und Texte, Konto löschen als eigener (deaktivierter) Abschnitt (E-30, E-31a–d, E-32).
- Anmeldeseite mit Namen „KADAssist“ (C5-7).
- Aufräumen ohne sichtbare Änderung: `!important` entfernt, Inline-Stile entfernt, Gestaltungsregeln zusammengelegt, tote Regeln entfernt, feste Farbwerte ersetzt (C1 bis C7).

**Fehlerkorrekturen (auf DEV geprüft):**
- Kopfbereich bleibt beim Scrollen stehen (Voraussetzung für die Glocke aus E22).
- Kein Aufblitzen der Verwaltung beim Öffnen einer Mannschaft.
- Mitgliederliste lädt im Superadmin-Mannschaftskontext auch, wenn der Superadmin dort Trainer ist.
- Spielerkarte: Kacheln oben ausgerichtet. Training/Spieltag: Level unter den Positionen, Sterne mittig.
- Zusage/Absage-Feld: „g“ nicht mehr abgeschnitten. Positions-Chips: helle Schrift auf dunkler Farbe.
- Gesperrter und zugleich nominierter Spieler (hell) wieder lesbar. Vergangene Karten im Dunkelmodus wieder dunkel.

**App-Name:** `manifest.json` heißt „KADAssist“ statt „Jugendmannschaft“. Wer die App schon auf dem Home-Bildschirm hat, behält dort vermutlich den alten Namen, bis die App neu hinzugefügt wird (iPhone merkt sich den Namen beim Hinzufügen).

**Nicht dabei:** E22 Benachrichtigungen (kein Code in `index.html`, eigene Spezifikation, eigener Chat).

## 4 · Was vorher zu klären ist

1. **Großer sichtbarer Sprung.** Die Nutzer in PROD sehen das neue Aussehen auf einmal. Vorschlag: kurze Info an die Trainer („neues Aussehen, Funktionen gleich“).
2. **„Deploy PROD“ nimmt den Stand von `develop` zum Zeitpunkt des Starts.** Wenn ein anderer Chat in der Zwischenzeit etwas nach `develop` schiebt, käme das mit. Vorschlag: unmittelbar vor dem Start prüfen, dass `develop` noch auf dem freigegebenen Commit steht.
3. **Gesamtprüfung in DEV.** Alle Schritte wurden einzeln geprüft. Vorschlag: einmal die wichtigsten Abläufe am Stück auf dem iPhone durchgehen (Anmelden, Training anlegen und Zusagen, Spieltag mit Kader und Teams, Spielerkarte, Ereignis eintragen, Backup erstellen, Mehr → Verwaltung), hell und dunkel.
4. **Backup vor dem Schritt.** Die Datenbank ändert sich nicht. Trotzdem empfehle ich vorher ein frisches PROD-Backup über die App, wie bei Etappe A und B.
5. **Rückweg.** Falls etwas nicht passt: `main` zeigt auf den alten Stand `2a6758b`. Ein Zurück wäre ein erneutes Veröffentlichen dieses Stands. Dafür gibt es heute keinen fertigen Ablauf (der Workflow nimmt immer `develop`). Vorschlag: vor dem Start klären, wie wir im Notfall zurückgehen (z. B. Workflow „Main Deploy“, der `main` veröffentlicht, mit vorher zurückgesetztem `main`). Das wäre eine eigene Freigabe.

## 5 · Ablauf, wenn Du freigibst

| Schritt | Was | Wer |
|---|---|---|
| P1 | Gesamtprüfung in DEV (Punkt 4.3) | Du |
| P2 | Frisches PROD-Backup über die App | Du |
| P3 | Commit von `develop` festhalten, Rückweg festlegen | Claude |
| P4 | „Deploy PROD“ starten, nur nach Deinem ausdrücklichen „Freigabe PROD“ | Claude |
| P5 | Kurzprüfung in PROD: Anmelden, Training, Spieltag, Spielerkarte, Mehr, hell und dunkel | Du |
| P6 | Dokumentation (`ENTSCHEIDUNGEN.md` Status, diese Datei) | Claude |

## 6 · Rückweg (13.12.2026, freigegeben laut Deiner Rückmeldung „Ja“, Ablauf in `develop`)

**Problem heute:** „Deploy PROD“ veröffentlicht immer den aktuellen `develop`, „Main Deploy“ immer `main`. Nach dem Schritt zeigt `main` auf den neuen Stand. Ein Zurück ginge nur, wenn man `main` gewaltsam zurücksetzt. Das ist riskant und wird von GitHub vermutlich abgelehnt (nur Vorspulen erlaubt).

**Vorschlag:**
1. **Merkzeichen (Tag) `prod-2026-12-10`** auf den heutigen PROD-Stand `2a6758b` setzen. Damit ist der alte Stand dauerhaft auffindbar.
2. **Neuer Ablauf „Rollback PROD“** (`.github/workflows/rollback-prod.yml`):
   - startet nur von Hand, mit dem Merkzeichen als Vorgabe;
   - holt genau diesen früheren Stand, setzt die PROD-Verbindung (gleiche Prüfung wie „Deploy PROD“) und veröffentlicht ihn;
   - **ändert weder `main` noch `develop` noch die Datenbank**;
   - Schutz: lehnt jeden Stand ab, der nie in PROD war (nicht in `main` enthalten), und prüft, dass die Adresse `kadassist.de` ist.
3. GitHub startet einen Ablauf von Hand nur, wenn er auf `main` liegt. Der neue Ablauf kommt deshalb über `develop` zusammen mit „Deploy PROD“ nach `main` und ist genau dann verfügbar, wenn er gebraucht werden könnte.

**Was ein Rückweg bedeutet:** Die App sieht wieder aus wie am 10.12. Alle Daten bleiben, weil sich die Datenbank nicht ändert. Was in der Zwischenzeit eingetragen wurde, bleibt erhalten. Das alte Aussehen nutzt dieselben Datenbank-Funktionen.

**Geprüft (lokal, ohne GitHub-Lauf):** Datei ist gültiges YAML. Auf `2a6758b`: Stand liegt in `main`, `CNAME` = `kadassist.de`, DEV-Verbindung vorhanden und damit ersetzbar. `develop` würde (richtig) abgelehnt, weil er nicht in `main` liegt. Ein echter Probelauf ist vorher nicht möglich, ohne PROD zu berühren. Er würde aber heute genau den laufenden PROD-Stand neu veröffentlichen.

**Freigabe nötig für:** Merkzeichen setzen und pushen; Ablaufdatei nach `develop` (löst nur „Deploy DEV“ aus, ohne Wirkung auf die App).

**Umsetzung (13.12.2026):**
- Merkzeichen `prod-2026-12-10`: Hochladen von GitHub hier abgelehnt (HTTP 403, Tags dürfen aus dieser Arbeitsumgebung nicht gepusht werden). Nicht erneut versucht. Stattdessen ist die feste Commit-Kennung `2a6758bbdf5189c0bf21c17158255c432403f97c` die Vorgabe im Ablauf. Das Merkzeichen kannst Du bei Bedarf selbst auf GitHub anlegen (Releases → Tag), nötig ist es nicht.
- `.github/workflows/rollback-prod.yml` liegt in `develop`. Er wird mit „Deploy PROD“ nach `main` übernommen und ist ab dann in GitHub unter Actions → „Rollback PROD“ startbar.

## 7 · Durchführung (13.12.2026)

| Schritt | Ergebnis |
|---|---|
| P1 Gesamtprüfung in DEV | erledigt laut Deiner Rückmeldung „Gesamtprüfung und Backup erledigt, Freigabe PROD“ |
| P2 Frisches PROD-Backup | erledigt laut derselben Rückmeldung |
| P3 Stand festgehalten, Rückweg | `develop` = `d7d36c8` (unverändert seit Deiner Prüfung, keine Fremd-Commits); Rückweg „Rollback PROD“ mit Vorgabe `2a6758b` |
| P4 „Deploy PROD“ | Freigabe: „Freigabe PROD“ (13.12.2026). Lauf 49085935164 auf `d7d36c8`: alle Schritte erfolgreich. `main` = `d7d36c8`. Ablauf „Rollback PROD“ ist in GitHub aktiv. Keine Änderung an Datenbank oder Server-Funktionen. |
| P5 Kurzprüfung in PROD | bestanden laut Deiner Rückmeldung „Passt“ (13.12.2026) |
| P6 Dokumentation | erledigt (diese Tabelle, `ENTSCHEIDUNGEN.md`). Umzug abgeschlossen. |
