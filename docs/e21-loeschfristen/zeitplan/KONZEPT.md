# E21 / D07 – Zeitplan für die Löschläufe (Konzept)

- **Stand:** 22.12.2026
- **Status:** Konzept **entschieden am 23.12.2026** („Passt“): Z-F1 bis Z-F10 wie empfohlen. Das heißt: nur automatische Trockenläufe, wöchentlich nachts, ein GitHub-Ablauf „E21 Wochenprüfung“, „rot“ mit Mail bei Fälligem, Unklarem oder Fehler, öffentlich nur ja/nein, nur PROD, Protokollzeilen nach 24 Monaten löschen. Noch nichts umgesetzt.
- **Grundlage:**
  - D07 Löschfristenmatrix: Fristen 30 Tage (Konten, Fotos und Profilbilder, Notizen nach Ausscheiden) und 12 Monate (Notizen, Einladungen, Protokolle).
  - Entscheidung zur Reihenfolge vom 22.12.2026: zuerst der Zeitplan, L5 erst nach E04 Paket 3.
  - Vorgaben aus den Paketen: L4-F2 („Zeitplan später gesondert“), L6a-F7 und L7-F7 („nur von Hand nach Freigabe“).
- **Wichtig:** Löschen ist nicht umkehrbar. Heute läuft **kein** Löschlauf von selbst. Gelöscht wird nur, wenn der Product Owner einen Lauf freigibt.

## 1. Warum ein Zeitplan?

Die Fristen sind technisch umgesetzt (L2 bis L7), aber nur „auf Knopfdruck“. Solange niemand einen Lauf startet, bleibt auch Fälliges liegen. Die D07-Matrix verlangt, dass Daten **nach** Ablauf der Frist gelöscht werden. Ohne regelmäßige Läufe hängt das allein davon ab, dass jemand daran denkt.

## 2. Welche Läufe gibt es heute?

| Lauf | Was | Wie gestartet | Löscht Dateien? |
|---|---|---|---|
| L2 Trockenlauf | zählt alles Fällige (alle Fristen, auch L5) | SQL `e21_private.retention_dry_run()` | nein |
| L4 | Einladungen, eigene Protokolle | SQL `e21_private.retention_run_l4(...)` | nein |
| L6a Notizen | Spieler-Notizen leeren, alte Foto-Spalte | SQL `e21_private.retention_run_l6a(...)` | nein |
| L6a Fotos | Spielerfotos | GitHub „E21 Fotolauf“ → Edge Function | ja (Speicher) |
| L7 Konten | Konten und Profilbilder | GitHub „E21 Kontolauf“ → Edge Function | ja (Speicher) |
| E22 (nur zur Einordnung) | In-App-Benachrichtigungen | **schon automatisch**, täglich per `pg_cron` (DEV und PROD) | nein |

Jeder echte Lauf braucht heute die **Zahlen aus dem freigegebenen Trockenlauf**. Weicht eine Zahl ab, bricht die Datenbank ab und löscht nichts.

## 3. Was wir vorher geprüft haben (nur im Repository gelesen)

1. **`pg_cron` ist in DEV und PROD eingeschaltet** (E22 P5b). Damit kann die Datenbank SQL-Läufe selbst zu festen Zeiten starten.
2. **Die Datenbank kann die Edge Functions nicht selbst aufrufen** (`pg_net` fehlt; L6a-F7 hat das bewusst so entschieden). Foto- und Kontolauf müssen deshalb von außen kommen, zum Beispiel per Zeitplan im GitHub-Ablauf.
3. **Das GitHub-Repository ist öffentlich.** Die Protokolle der GitHub-Läufe kann jeder lesen. Sie enthalten heute nur Anzahlen, keine Namen oder Kennungen, aber eben öffentlich, zum Beispiel „1 Konto gelöscht“. Außerdem schaltet GitHub Zeitpläne in öffentlichen Repositories ab, wenn 60 Tage lang nichts im Repository passiert.
4. **Zeitpläne in GitHub laufen nur von `main` aus.** Eine Änderung am Ablauf kommt also erst mit einem PROD-Release an.
5. **In DEV liegen die G-Junioren-Testdaten.** Ein automatischer echter Lauf in DEV könnte sie treffen, sobald dort etwas „altert“.

## 4. Entscheidungsfragen

| Nr. | Frage | Möglichkeiten | Empfehlung |
|---|---|---|---|
| Z-F1 | **Wie viel Automatik?** | **A** nur automatische Trockenläufe mit Hinweis an Dich, echte Läufe weiter von Hand nach Freigabe. **B** automatische echte Läufe mit Obergrenze: bis zu einer festen Anzahl je Kategorie wird selbst gelöscht, darüber stoppt der Lauf, und Du entscheidest. **C** gemischt: die SQL-Läufe L4 und L6a Notizen automatisch, Fotos und Konten nur Trockenlauf. | **A als erster Schritt.** Wir sehen ein paar Monate lang, was regelmäßig fällig wird, ohne dass etwas ungefragt verschwindet. B oder C entscheiden wir danach mit echten Zahlen. |
| Z-F2 | **Wie oft?** | täglich, wöchentlich, monatlich | **Wöchentlich**, nachts. Die kürzeste Frist ist 30 Tage, eine Woche Verzug ist dagegen klein. Ob dieser Verzug zulässig ist, ist juristisch zu prüfen (§5). |
| Z-F3 | **Wo startet der Zeitplan?** | **A** alles über einen neuen GitHub-Ablauf „E21 Wochenprüfung“. **B** SQL-Läufe per `pg_cron` in der Datenbank, Foto- und Kontolauf per GitHub. | **A.** Ein Ort, ein Bericht, und nur dort bekommst Du eine Nachricht. Für die SQL-Trockenläufe braucht es dafür einen kleinen, nur zählenden Zugang über eine Edge Function (Umsetzung im Entwurf). |
| Z-F4 | **Wie erfährst Du, dass etwas fällig ist?** | **A** Der GitHub-Lauf endet „rot“, sobald etwas fällig oder unklar ist; GitHub schickt Dir dann eine E-Mail. **B** Nachricht in der App an den Superadmin (E22). **C** nur im Protokoll nachsehen. | **A.** Ist ohne App-Änderung machbar. „Rot“ heißt hier nicht kaputt, sondern: Bitte anschauen. GitHub schickt die Mail bei Zeitplänen an das Konto, das den Zeitplan zuletzt geändert hat. Das prüfen wir im DEV-Schritt. |
| Z-F5 | **Öffentliches Repository:** Was steht im Protokoll der GitHub-Läufe? | **A** nur „etwas fällig: ja/nein“ je Lauf, die Anzahlen nur in der Datenbank. **B** Anzahlen wie heute. **C** Repository privat schalten (eigene Entscheidung, betrifft auch GitHub Pages und den Plan). | **A** für die Wochenprüfung. Die Zahlen liest Du dann wie bisher mit mir aus der Datenbank. Ob die heutigen Anzahlen in den Protokollen unkritisch sind, ist juristisch zu prüfen (§5). |
| Z-F6 | **Welche Umgebung?** | nur PROD; PROD und DEV | **Nur PROD.** DEV bleibt beim Start von Hand, damit die G-Junioren-Testdaten sicher bleiben. |
| Z-F7 | **Was passiert bei einem Fehler?** (Schlüssel falsch, Datenbank nicht erreichbar) | erneut versuchen; abbrechen und melden | **Abbrechen und melden** (ebenfalls „rot“). Kein automatischer zweiter Versuch. |
| Z-F8 | **60-Tage-Abschaltung bei GitHub** | hinnehmen und beobachten; zusätzlich einmal im Monat einen Lauf von Hand | **Zusätzlich ein Monats-Hinweis:** Fällt die Wochenprüfung aus, merkst Du es spätestens daran, dass keine Mail mehr kommt. Das dokumentieren wir im Plan. |
| Z-F9 | **Protokollzeilen der Läufe** (`e21_private.retention_runs`): Sie enthalten nur Anzahlen. Durch wöchentliche Läufe werden es mehr. | unbegrenzt behalten; nach 24 Monaten löschen | **Nach 24 Monaten löschen**, im nächsten Paket mit erledigen. Die Anzahlen sind keine personenbezogenen Daten, aber nichts soll ohne Ende wachsen. **Korrektur 23.12.2026 beim Bau des Entwurfs:** Das ist schon erledigt, und zwar strenger. L4 löscht diese Zeilen wie alle eigenen Protokolle nach **12 Monaten** (D07 „Sicherheits- und Zugriffsprotokolle“), und die Wochenprüfung meldet sie dann als fällig. Der Entwurf baut deshalb kein eigenes Löschen nach 24 Monaten. |
| Z-F10 | **L5 später** | – | Die Wochenprüfung zählt L5 schon heute über den L2-Trockenlauf mit. Ein L5-Lauf kommt nach E04 Paket 3 dazu. |
| Z-F11 | **Termine ohne Saison** (L2 `unklar_*_ohne_saison`) machen die Prüfung „unklar“. In DEV sind es 4 Spieltage, in PROD laut L5-Konzept ebenfalls 4 (*korrigiert 24.12.2026 nach dem ersten PROD-Lauf DB-PROD-2026-12-24-01: in PROD 5 Trainings und 1 Spieltag, wie seit L0/L2 bekannt*). Ergänzt am 23.12.2026 nach dem ersten DEV-Aufruf (DB-DEV-2026-12-23-01). | A so lassen (jede Woche rot bis E04 Paket 3); B vorerst nicht werten; C nur bei Zunahme melden | Empfehlung war B. **Entscheidung Product Owner 23.12.2026: A**, weil E04 Paket 3 bald kommen soll. Die Funktion bleibt unverändert. Wird E04 Paket 3 später als gedacht umgesetzt, kann B nachgezogen werden. |

## 5. Juristisch zu prüfen

- Ob bei einer Frist von 30 Tagen ein Verzug bis zur nächsten Wochenprüfung, plus Deiner Freigabe (Z-F1 A), noch als fristgerechte Löschung gilt, und wie D07 das beschreiben muss.
- Ob Anzahlen gelöschter Einträge in öffentlichen GitHub-Protokollen unbedenklich sind (Z-F5). Bei sehr kleinen Vereinen könnte eine Zahl Rückschlüsse erlauben.
- Die D07-Matrix sagt heute: „nicht automatisiert umgesetzt“. Mit Z-F1 A bleibt das für das eigentliche Löschen so, nur die Prüfung läuft automatisch. Die Formulierung in D07 und später in den Datenschutzhinweisen (Strang B) ist entsprechend zu wählen.

## 6. Ablauf nach der Entscheidung (jeder Schritt mit eigener Freigabe)

1. **Entwurf:**
   - neuer GitHub-Ablauf „E21 Wochenprüfung“ (nur Trockenläufe, nur PROD);
   - ein nur zählender Zugang für die SQL-Trockenläufe (Edge Function mit eigenem Schlüssel);
   - Tests lokal und in der CI.
2. **DEV:** Edge Function bereitstellen und die Wochenprüfung einmal von Hand gegen DEV starten. Erwartet ist „rot“, weil in DEV Daten ohne Datum oder unklare Fälle liegen können. Das prüfen wir gegen die Zahlen aus der Datenbank.
3. **PROD:** mit dem nächsten PROD-Release kommt der Ablauf auf `main`; Edge Function in PROD; neuer Schlüssel durch Dich. Erster Lauf von Hand, danach läuft der Zeitplan.
4. **Doku:** D07-Bestandsaufnahme, Protokolle, Hinweis in `docs/legal/OFFENE_PUNKTE_RECHT.md`.
