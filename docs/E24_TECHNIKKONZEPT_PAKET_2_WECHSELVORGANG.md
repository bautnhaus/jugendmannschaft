# E24 – Technikkonzept Paket 2: Wechselvorgang am Server

- **Epic:** E24 – Spielerwechsel zwischen Mannschaften innerhalb eines Vereins
- **Fachliche Grundlage:** `docs/IDEE_MANNSCHAFTSWECHSEL_SPEZIFIKATION.md` (E-01 bis E-19, R-01 bis R-17, AK-01 bis AK-20)
- **Baut auf:** `docs/E24_TECHNIKKONZEPT_ZUGEHOERIGKEITSZEITRAEUME.md` (Paket 1, in DEV und PROD abgeschlossen am 13.12.2026)
- **Stand:** 13.12.2026
- **Status:** Konzept abgestimmt (Entscheidungen T-04 bis T-08 am 13.12.2026). Kein SQL, keine Migration, keine Datenbankabfrage, keine Änderung an `index.html`. Jede Umsetzung braucht eine eigene Freigabe.

## 1. Ziel und Abgrenzung

**Ziel:** Ein Vereinsadmin (oder Superadmin im Vereinskontext) kann einen oder mehrere aktive Spieler in eine andere aktive Mannschaft desselben Vereins wechseln. Der Server erledigt alles in einem Schritt, der ganz oder gar nicht gelingt: Zugehörigkeit umstellen, Folgen in der bisherigen Mannschaft (R-05), Übernahme der Stammdaten (R-12), Protokoll (R-10). Vorher liefert der Server eine Vorschau der Folgen (AK-11).

**Nicht Teil von Paket 2:**
- Oberfläche (Wechsel-Dialog, Vermerke, Sperrhinweis) → Paket 3,
- Backup und Wiederherstellung → Paket 4,
- Benachrichtigungen → Paket 5 mit E22,
- Fotoübernahme (braucht Speicher-Schnittstelle, nicht SQL) → Paket 3, siehe Abschnitt 6.4.

## 2. Kernentscheidung: Wie bildet die Datenbank einen Wechsel ab?

### Variante A – „Der Spieler wandert“
Derselbe Spielereintrag bekommt eine neue Mannschaft (`players.team_id` ändert sich).

Folgen nach Code- und Dokumentenstand:
- Alle Daten des Spielers (Anwesenheit, Karten, Sperren, Notizen …) hängen am selben Eintrag. Damit B nichts aus der A-Zeit sieht (AK-04, „auch bei direktem Datenabruf“), müssten die Leserechte von rund 20 Tabellen auf „nur innerhalb der Zugehörigkeitszeit“ umgebaut werden – sicherheitskritisch und groß.
- Notizen sind ein Feld am Spieler (`players.notes`) und würden mitwandern – widerspricht E-11.
- Aktiv/inaktiv ist ein Feld am Spieler. Ein Eintrag kann nicht gleichzeitig „in A inaktiv mit Vermerk“ und „in B aktiv“ sein (E-08).
- A müsste einen Spieler sehen, der nicht mehr zu A gehört → auch die Leserechte auf `players` müssten umgebaut werden.
- Die Schutzregel gegen Teamwechsel (`prevent_player_team_change`) müsste geöffnet werden.

### Variante B – „Ein Eintrag je Mannschaft, verbunden über das Wechselprotokoll“ (Empfehlung)
Beim ersten Wechsel nach B legt der Server in B einen **neuen Spielereintrag** an (Stammdaten kopiert) und stellt den A-Eintrag auf „inaktiv, gewechselt“. Das Protokoll verbindet beide Einträge als dieselbe Person. Kehrt der Spieler zurück, wird **sein alter A-Eintrag wieder aktiv** – genau wie ein Reaktivieren (E-06).

Folgen:
- **Daten bleiben automatisch bei der Mannschaft, in der sie entstanden sind** (R-04): Sie hängen am A-Eintrag. B hat einen eigenen, leeren Eintrag – Karten- und Sperrkonto starten bei null (R-06), keine A-Notizen in B (R-12).
- **Keine Änderung an den Leserechten bestehender Tabellen.** AK-04 gilt auch bei direktem Datenabruf, weil B den A-Eintrag gar nicht lesen darf.
- A zeigt den Spieler mit den heutigen Mitteln unter „Inaktive Spieler“ (E-08); die Historie bleibt vollständig.
- Rückkehr = A-Eintrag wieder aktiv: Historie, offene Sperre (E-02, AK-09) und alles andere sind sofort wieder da; die B-Zeit zählt in A dank der Zeiträume aus Paket 1 nicht als verpasst.
- `prevent_player_team_change` bleibt **unverändert**.
- Neuer Bedarf: Die Sicht „dieselbe Person“ entsteht über das Protokoll (z. B. für den Vermerk „vorher U11 A“, den Sperrhinweis und Vereinslisten).

**Entschieden: Variante B** (T-04). Sie erfüllt die Spezifikation fast vollständig mit vorhandenen Mitteln, ist deutlich sicherer und kleiner und lässt bestehende Regeln unangetastet. → Entscheidung T-04.

## 3. Datenmodell (Beschreibung, kein SQL)

### 3.1 Zugehörigkeitszeiträume (`player_team_memberships`, aus Paket 1)
Bleibt pro Spielereintrag. Erweiterung:
- Die Paket-1-Regel `ptm_paket1_initial_open` (nur offene `initial`-Zeiträume) wird ersetzt durch:
  - `start_reason`: `initial` (Neuanlage), `transfer_in` (neuer Eintrag durch Wechsel), `return` (Rückkehr auf alten Eintrag),
  - `end_reason`: leer oder `transfer_out`.
- Keine Überschneidung der Zeiträume eines Eintrags: Prüfung im Wechselweg (ein Eintrag bekommt nur dann einen neuen Zeitraum, wenn sein letzter geschlossen ist und vor „jetzt“ endet). Die Datenbankerweiterung `btree_gist` ist damit nicht nötig.
- Schreibrechte für Nutzer bleiben ausgeschlossen; Zeiträume ändert nur der Wechselweg (und die Automatik aus Paket 1 bei Neuanlage).

### 3.2 Wechselprotokoll (neu, Arbeitsname `player_team_transfers`)

| Feld | Bedeutung |
|---|---|
| `id` | Kennung |
| `batch_id` | gemeinsame Kennung eines Sammelwechsels (R-09) |
| `club_id` | Verein |
| `from_player_id`, `from_team_id`, `from_team_name` | bisheriger Eintrag und Mannschaft (Name als Momentaufnahme, weil A die Mannschaft B sonst nicht lesen darf und umgekehrt) |
| `to_player_id`, `to_team_id`, `to_team_name` | neuer bzw. reaktivierter Eintrag und Zielmannschaft |
| `kind` | `transfer` (neuer Eintrag) oder `return` (alter Eintrag reaktiviert) |
| `transferred_at` | Wechselzeitpunkt |
| `transferred_by` | Auslöser |
| `effects` | Zahlen der Folgen (umgewandelte Zusagen, Rückmeldungen, entfernte Nominierungen, beendete Vormerkungen, offene Sperre ja/nein, übernommene/entfallene Positionen) |

- **Unveränderbar** (AK-12): keine Änderungs- oder Löschrechte für Nutzer; zusätzlich eine Schutzregel gegen Ändern und Löschen.
- Wird ein Spielereintrag oder eine Mannschaft gelöscht, bleibt die Protokollzeile erhalten; der Verweis wird geleert (Namen bleiben als Momentaufnahme).
- **Lesen:** Mitglieder von A und B sehen die Zeilen, die ihre Mannschaft betreffen; Vereinsadmin und Superadmin im Kontext alle des Vereins.

### 3.3 Person über mehrere Einträge
Alle Einträge, die über das Protokoll verbunden sind, gehören zu einer Person. Daraus folgt:
- **Rückkehr erkennen:** Wechselt ein Spieler in eine Mannschaft, in der seine Person schon einen Eintrag hat, wird dieser Eintrag reaktiviert statt ein neuer angelegt (A → B → A; auch A → B → C → A).
- **R-01:** Je Person ist höchstens ein Eintrag aktiv und hat einen offenen Zeitraum. Der Wechselweg prüft das.

## 4. Serverfunktionen

| Funktion | Zweck | Wer |
|---|---|---|
| Vorschau `e24_preview_transfer(Spieler[], Zielmannschaft)` | nur lesen: prüft alle Regeln und liefert je Spieler die Folgen-Zahlen (AK-11) und mögliche Ablehnungsgründe | Vereinsadmin, Superadmin im Vereinskontext |
| Wechsel `e24_transfer_players(Spieler[], Zielmannschaft)` | führt den Wechsel für alle Spieler in einer Transaktion aus (R-09, AK-10) | wie oben |
| Sperrhinweis `e24_previous_team_open_suspension(Spieler)` | liefert für einen B-Eintrag nur „ja/nein“: hat die Person in einer früheren Mannschaft eine offene Sperre (E-02). Keine Details | Mitglieder der Mannschaft des Eintrags |

Alle drei laufen mit erhöhten Rechten (SECURITY DEFINER), festem Suchpfad und prüfen die Berechtigung selbst (R-08, AK-13) über die vorhandene Vereinskontext-Prüfung (`can_manage_club_context`). Trainer und Mannschaftsadmins erhalten keinen Zugriff auf Vorschau und Wechsel.

## 5. Ablauf eines Wechsels (je Spieler, alles in einer Transaktion)

1. **Prüfen** (sonst Abbruch für alle, R-09):
   - Aufrufer ist Vereinsadmin des Vereins oder Superadmin im Vereinskontext,
   - Spieler aktiv (R-13), gehört zu einer Mannschaft desselben Vereins wie die Zielmannschaft (R-01),
   - Zielmannschaft existiert, ist aktiv (E-19) und ist nicht die aktuelle,
   - Spieler nicht doppelt in der Liste; kein gleichzeitiger zweiter Wechsel desselben Spielers (Sperre auf die Einträge).
2. **Folgen in der bisherigen Mannschaft (R-05)**, nur für Termine **nach** dem Wechselzeitpunkt:
   - Trainingsrückmeldungen `yes` → `no` (Zusage → Absage),
   - Spieltags-Rückmeldungen „nimmt teil“ → „nimmt nicht teil“,
   - Nominierungen und Trainingszuordnungen für kommende Termine entfernen,
   - offene und dadurch wiedereröffnete Vormerkungen (E23) → „durch Wechsel beendet“ (vorhandener Status `cancelled` mit festem Grund, im E23-Protokoll vermerkt; V8),
   - Spieltagszuordnung offener Sperren lösen; die Sperre selbst bleibt offen (V9). Reihenfolge so, dass die E23-Automatik „Wiedereröffnen nach Entfernen der Nominierung“ die Vormerkung nicht wieder offen lässt.
   - Bestehende Automatiken (z. B. Sperren- und Vormerkungsregeln) laufen dabei normal mit.
3. **Bisheriger Eintrag:** wird inaktiv; offener Zeitraum wird zum Wechselzeitpunkt mit `transfer_out` geschlossen. Karten, Sperren, Notizen und Positionen bleiben unverändert am Eintrag (R-04, R-06).
4. **Zieleintrag:**
   - **Erster Wechsel in diese Mannschaft:** neuer Eintrag mit Name, Vorname, Nachname, Jahrgang, starkem Fuß, Leistungsstufe (R-12); Notizen leer; Zeitraum ab Wechselzeitpunkt mit `transfer_in` (die Automatik aus Paket 1 legt ihn an, der Wechselweg setzt den Anlass).
   - **Rückkehr:** vorhandener Eintrag wird wieder aktiv; neuer Zeitraum ab Wechselzeitpunkt mit `return`; Stammdaten werden auf den aktuellen Stand der Person gebracht (T-05). Notizen bleiben, wie sie in dieser Mannschaft waren.
   - **Positionen:** Positionen mit gleichem Namen in der Zielmannschaft werden zugeordnet; die übrigen entfallen dort (bleiben am bisherigen Eintrag).
5. **Protokollzeile** schreiben (Abschnitt 3.2).

Ergebnis: Liste der Zieleinträge und Folgen-Zahlen für die Ergebnisanzeige.

## 6. Berührungspunkte mit bestehenden Regeln

### 6.1 Schutz des Aktiv-Status (`protect_player_active_status`)
Heute dürfen nur Teamadmin bzw. Superadmin im Kontext aktiv/inaktiv ändern. Ein Vereinsadmin ist nicht unbedingt Teamadmin. Der Wechselweg braucht deshalb eine **eng begrenzte Ausnahme**, die nur innerhalb der Wechselfunktion gilt (z. B. ein transaktionslokales Kennzeichen, das nur diese Funktion setzt). Zusätzlich: Ein durch Wechsel inaktiver Eintrag darf **nicht** über „Wieder aufnehmen“ reaktiviert werden (E-08), nur per Rückwechsel. Wichtig: Diese Funktion ist in DEV und PROD unterschiedlich (bekannt aus AP-BR02 B2); die Anpassung wird für beide Stände getrennt vorbereitet.

### 6.2 Korrekturen der bisherigen Mannschaft (E-17, AK-20)
A darf für Termine **vor** dem Wechselzeitpunkt weiter nachtragen und korrigieren; für Termine **danach** nicht. Weil der A-Eintrag inaktiv ist, gelten zunächst die heutigen Regeln für inaktive Spieler. Vorabprüfung V11 klärt, welche Serverfunktionen „aktiv“ verlangen. Neu: Eine Schutzregel verhindert für Einträge mit geschlossenem Zeitraum Neueinträge (Anwesenheit, Rückmeldung, Nominierung, Karte) zu Terminen nach dem Zeitraumende.

### 6.3 Vereinsweite Spielerlisten
`get_club_players` würde nach einem Wechsel beide Einträge der Person zeigen. Anpassung in Paket 3: nur den aktuellen Eintrag je Person zeigen (mit Mannschaft), frühere Einträge nicht doppelt.

### 6.4 Foto
Fotos liegen im geschützten Speicher unter einem Pfad je Spielereintrag. Ein Kopieren ist mit SQL nicht möglich. Vorschlag: Die App kopiert das Foto nach erfolgreichem Wechsel über die Speicher-Schnittstelle in den Pfad des Zieleintrags und entfernt es beim bisherigen Eintrag (Foto „geht mit“, R-12; keine Doppelablage). Ältere Inline-Fotos (`photo_data`) kopiert der Server direkt. → Entscheidung T-06, Umsetzung Paket 3.

### 6.5 Sperren mit zugewiesenem künftigem Spieltag (E05)
Ist eine offene A-Sperre bereits einem künftigen A-Spieltag zugeordnet, darf sie nicht dadurch als „abgeleistet“ gelten, dass A diesen Spieltag ohne den Spieler spielt. Vorabprüfung V9 klärt die heutige Ableistungslogik; ggf. wird die Zuordnung beim Wechsel gelöst (Sperre bleibt offen, R-06).

### 6.6 Löschen von Mannschaften oder Einträgen
- Wird B gelöscht, entfällt der B-Eintrag mit seinen Daten (wie heute). Der A-Eintrag bleibt inaktiv „gewechselt“. Vorschlag: Ist der Nachfolgeeintrag nicht mehr vorhanden, ist „Wieder aufnehmen“ in A wieder normal möglich. → Entscheidung T-08.
- Das Protokoll bleibt erhalten (Abschnitt 3.2).

## 7. Datenschutz
- Wechsel ist kein Ausscheiden (D07 Zusatzregel 9); die Stammdaten-Kopie in B ist Teil derselben Zugehörigkeit zum Verein.
- B erhält nur Stammdaten, Foto und passende Positionen – keine Notizen, keine Historie, beim Sperrhinweis nur „ja/nein“.
- Das Protokoll enthält nur Verweise, Mannschaftsnamen, Zeitpunkt, Auslöser und Zahlen.

## 8. Backup und Wiederherstellung (Paket 4, Voraussetzung für PROD)
Mit Wechseln sind Zeiträume nicht mehr aus `players` ableitbar. Ohne Paket 4 würde z. B. eine Wiederherstellung des A-Eintrags einen offenen statt geschlossenen Zeitraum erzeugen. Deshalb gilt: **Wechsel werden in PROD erst freigeschaltet, wenn Paket 4 (Zeiträume und Protokoll im Backup; Wiederherstellung ändert keine Zugehörigkeit, R-16/AK-17) fertig ist.** → Entscheidung T-07.

## 9. Nötige lesende Vorabprüfungen in DEV

Nur `SELECT` auf Systemkatalog (Definitionen, Regeln, Rechte), keine Personendaten. Ausführung erst nach Freigabe.

| ID | Prüfung | Zweck |
|---|---|---|
| V7 | Definition von `protect_player_active_status` (DEV und PROD) | Ausnahme für den Wechselweg und Sperre „Wieder aufnehmen“ (6.1) |
| V8 | E23-Tabellen: Statusregeln, Trigger `matchday_players_reopen_nomination_reminder` u. a., Audit-Aktionen | neuer Endstatus und richtige Reihenfolge (5.2) |
| V9 | E05: Trigger und Funktionen an `matchday_players`, `training_suspensions` (Ableistung, Zuordnung zu Spieltagen) | Folgen der Nominierungsentfernung, Sperren mit künftigem Spieltag (6.5) |
| V10 | Regeln (Constraints, Trigger, Rechte) an `training_responses`, `matchday_attendance`, `training_players`, `player_positions`, `positions` | sichere Umwandlung der Rückmeldungen und Positionsübernahme |
| V11 | Serverfunktionen, die „Spieler aktiv“ oder „Spieler gehört zur Mannschaft“ prüfen (E05-Funktionen, Anwesenheitsregeln) | Korrekturen vor dem Wechsel (6.2) |
| V12 | `get_club_players`, `can_manage_club_context`, Spalten von `teams` (gibt es „inaktiv“?) | Berechtigung, Zielprüfung (E-19), Vereinsliste (6.3) |
| V13 | Speicherregeln des Foto-Buckets | Fotoübernahme (6.4) |

### 9.1 Ergebnisse der Vorabprüfung (13.12.2026, Supabase DEV `pzazqvvoruqnqhcorbwx`, nur lesend)

Ausgeführt nach Freigabe („Ja darfst du“); nur `SELECT` auf Systemkatalog (Funktions-, Trigger-, Regel- und Speicherdefinitionen). Keine Personendaten, keine Schreibaktion, PROD nicht berührt.

| ID | Ergebnis | Folge für Paket 2a |
|---|---|---|
| V7 | `protect_player_active_status` (DEV, md5 `3b060256…`): Aktivstatus nur durch Teamadmin der Mannschaft oder Superadmin im Mannschaftskontext; keine Ausnahme. In PROD abweichend (ohne Superadmin-Zweig, AP-BR02 B2). | Wie 6.1: eng begrenzte Ausnahme für den Wechselweg plus Sperre für „Wieder aufnehmen“ gewechselter Einträge. Für PROD wird die Funktion vor dem Release gesondert gelesen und eine eigene PROD-Fassung vorbereitet. |
| V8 | Vormerkungen: Status nur `pending`/`fulfilled`/`cancelled`; `cancelled` verlangt Zeitpunkt und Grund. Audit-Aktionen `created`/`fulfilled`/`cancelled`/`reopened`, Audit unveränderbar. Trigger `matchday_players_reopen_nomination_reminder` öffnet eine erfüllte Vormerkung wieder, wenn die erfüllende Nominierung entfernt wird und keine spätere Nominierung des Spielers mehr besteht. | „Durch Wechsel beendet“ = vorhandener Status `cancelled` mit festem Grund „Durch Mannschaftswechsel beendet“ und Audit `cancelled`. **Keine Änderung an E23-Regeln nötig.** Reihenfolge: erst Nominierungen entfernen (Automatik öffnet ggf. wieder), danach alle offenen Vormerkungen des Eintrags beenden. |
| V9 | Sperren: `serve_matchday_suspensions` setzt eine offene Sperre auf „abgeleistet“, wenn ihr zugeordneter Spieltag durchgeführt wurde – unabhängig davon, ob der Spieler noch zur Mannschaft gehört. Die App ordnet bei jeder Spieltagsänderung alle offenen Sperren der Mannschaft neu zu (`assign_next_suspension_matchday` → `e05_assign_player_suspensions`), also auch die eines gewechselten Eintrags. Nominierungs-Trigger: Sperrprüfung, E23-Erfüllung, Stornierung Sperrausgleich, „nur aktive Spieler“. | **Wichtig:** Ohne Anpassung würde A die offene Sperre eines gewechselten Spielers „absitzen“, sobald A spielt – entgegen R-06/E-02. Lösung: (1) Der Wechsel löst die Spieltagszuordnung offener Sperren des bisherigen Eintrags (mit Audit „target_changed“); (2) `e05_assign_player_suspensions` ordnet einem Eintrag ohne offenen Zeitraum in der Mannschaft keinen Spieltag mehr zu. Das ist eine kleine, gezielte E05-Änderung; bei Rückkehr greift die Zuordnung wieder normal. |
| V10 | `training_responses.status` ∈ `open`/`yes`/`no`; `matchday_attendance.present` (ja/nein) mit Schlüssel Spieltag+Spieler; `training_players` und `matchday_players` nur für aktive Spieler neu belegbar; `positions` eindeutig je Mannschaft und Name; `player_positions` Spieler+Position. Alle Spielerverweise mit Löschweitergabe. | Umwandlung: `yes` → `no`; `present = true` → `false`; künftige Trainingszuordnungen (`training_players`) werden ebenfalls entfernt. Positionsübernahme per Name eindeutig möglich. |
| V11 | `award_training_behavior_event` (Karte/Stern vergeben) verlangt aktiven Spieler; Stornieren (`correct_training_behavior_event`) nicht. Anwesenheit und Rückmeldungen werden direkt in die Tabellen geschrieben, ohne Aktiv-Prüfung. | AK-20: Anwesenheit nachtragen und Karte stornieren für die Zeit vor dem Wechsel funktionieren mit dem inaktiven A-Eintrag bereits. Neu vergeben lässt sich in A – wie heute bei jedem inaktiven Spieler – nichts. Neue Schutzregel: kein Eintrag von Anwesenheit/Rückmeldung zu Terminen nach dem Zeitraumende eines gewechselten Eintrags. |
| V12 | `teams.active` vorhanden (E-19 prüfbar). `can_manage_club_context` und `is_club_admin` sind gleichwertig (Vereinsadmin oder Superadmin mit gewähltem Vereinskontext). `get_club_players` listet alle Einträge des Vereins mit Mannschaft und Aktivstatus. | Berechtigung über `can_manage_club_context`. Vereinsliste: Anpassung in Paket 3 (6.3). |
| V13 | Foto-Speicher `player-photos`: Pfad `<Mannschaft>/<Spieler>/…`; Lesen und Schreiben nur für Mitglieder dieser Mannschaft (`private.can_manage_player_photo`). | Ein Vereinsadmin, der nicht Mitglied beider Mannschaften ist, kann das Foto aus der App nicht verschieben. Die Fotoübernahme (T-06) braucht deshalb einen kleinen Serverdienst (Edge Function) mit eigener Rechteprüfung → Paket 3. |

Funktions-md5 in DEV für den späteren PROD-Abgleich: `e05_assign_player_suspensions` `33a6bf56b47a10858b9bae7e0cc1d08a`, `serve_matchday_suspensions` `e1b88f6ebce88a99d033abbc995902d0`, `epic23_reopen_nomination_reminder_on_delete` `7e1e00c4dfd83440911828871d3864ff`, `get_club_players` `ab1052095f5e26d4b9e43d85693b25e0`, `can_manage_club_context` `634c6b4c0437e3b78ee202aeaf6ae83f`, `require_active_player_for_new_assignment` `70a6775a943b0a7cb5016426fde4ba31`, `save_player_with_positions` `1da9ffc003b209b73da61f8f8c9a5c5b`, `protect_player_active_status` `3b060256789f531df83310e5afc7c360`.

## 10. Tests (isolierte PostgreSQL-17.6-CI wie Paket 1, danach DEV)
- Einzelwechsel A → B: alle Folgen aus R-05, nichts an vergangenen Terminen geändert; A-Eintrag inaktiv, Zeitraum geschlossen; B-Eintrag mit Stammdaten, passenden Positionen, ohne Notizen, Zeitraum ab Wechsel.
- Rückkehr A → B → A: alter Eintrag aktiv, Zeiträume mit Lücke, offene Sperre wieder wirksam, B-Daten bleiben bei B, beendete Vormerkungen bleiben beendet (AK-09).
- Sammelwechsel 12 Spieler, einer ungültig → keiner gewechselt (AK-10).
- Rechte: Trainer, Mannschaftsadmin, Vereinsadmin eines anderen Vereins, Superadmin ohne Kontext, nicht angemeldet → abgelehnt; Vereinsadmin und Superadmin im Kontext → erlaubt (AK-13).
- Ablehnungen: anderer Verein, gleiche Mannschaft, inaktive Mannschaft, inaktiver Spieler (AK-14).
- Sicht: B-Mitglied kann keinen A-Eintrag, keine A-Daten und keine A-Notizen lesen (AK-04); Sperrhinweis liefert nur ja/nein.
- Protokoll: nicht änderbar, nicht löschbar (AK-12).
- „Wieder aufnehmen“ eines gewechselten Eintrags abgelehnt; Korrektur vor dem Wechsel erlaubt, nach dem Wechsel abgelehnt (AK-20).
- Unverändert: Spieler anlegen, bearbeiten, deaktivieren, reaktivieren ohne Wechsel wie bisher; Teamwechsel per direktem Ändern weiterhin gesperrt.
- Rückweg (Rollback) lässt keine Reste; vorher prüft er, dass noch kein Wechsel stattgefunden hat.

## 11. Rückweg
Solange kein Wechsel stattgefunden hat, entfernt der Rückweg Funktionen, Protokoll, Schutzregeln und stellt die Paket-1-Regel wieder her. Nach echten Wechseln ist ein automatischer Rückweg nicht sinnvoll (Daten wurden umgewandelt); dann wird der Wechsel fachlich per Rückwechsel korrigiert.

## 12. Paketschnitt und Freigaben

| Schritt | Inhalt | Freigabe |
|---|---|---|
| 2.0 | lesende Vorabprüfungen V7–V13 in DEV | erledigt 13.12.2026 (Abschnitt 9.1) |
| 2a | SQL-Entwurf: Modell, Protokoll, Funktionen, Schutzregeln; Rollback; isolierte CI | erledigt 13.12.2026 (`docs/e24-paket-2a/`, CI-Lauf 49135536016 grün, 76 Prüfungen) |
| 2a-DEV | Ausführung in DEV, Nachkontrolle, Dokumentation | erledigt 13.12.2026 (DB-MIG-2026-E24-2A, Ledger `20261213172520`) |
| 3 | Oberfläche (Wechsel-Dialog einzeln/gesammelt, Vorschau, Vermerke, Sperrhinweis, Foto, Vereinsliste) nach Design-System; iPhone-Test in DEV | in DEV erledigt (13.12.2026): Ansichtsbilder freigegeben (`docs/design-system/bilder/E24_P3_*`, Commit ef59083, Bild 1 korrigiert); 3a Vereinsliste in DEV (Ledger 20261213201243); 3b Foto-Funktion `e24-move-player-photo` in DEV (SUPA-2026-018); 3c Oberfläche in DEV, nur dort sichtbar (`TRANSFER_ENABLED`); iPhone-Test bestanden; dazu IMG-SEC-04 (Fotos für Vereinsadmins). PROD offen, gemeinsam mit 2a und 4 |
| 4 | Backup und Wiederherstellung (AP-BR02) | offen |
| PROD | 2a, 3 und 4 gemeinsam nach PROD | offen; erst wenn 2a, 3 und 4 in DEV abgenommen sind |
| 5 | Benachrichtigungen mit E22 | offen |

**Aufwand grob:** 2a mittel bis groß, 3 mittel, 4 mittel.

## 13. Entscheidungen

Am 13.12.2026 vom Product Owner entschieden („Ich folge deiner Empfehlung“).

| ID | Frage | Entscheidung |
|---|---|---|
| T-04 | Modell: eigener Spielereintrag je Mannschaft (B) oder ein wandernder Eintrag (A)? | Variante B: eigener Eintrag je Mannschaft, verbunden über das Wechselprotokoll (Abschnitt 2) |
| T-05 | Stammdaten bei Rückkehr | Der reaktivierte Eintrag übernimmt den aktuellen Stand (Name, Jahrgang, Fuß, Leistungsstufe) aus der letzten Mannschaft. Ein inaktiver, gewechselter Eintrag behält bis dahin den Stand vom Wechseltag. |
| T-06 | Foto | wird zum Zieleintrag verschoben (nicht verdoppelt); bei Rückkehr zurück |
| T-07 | Freischaltung in PROD | erst gemeinsam mit Oberfläche (3) und Backup (4) |
| T-08 | Nachfolgeeintrag gelöscht (z. B. Mannschaft B gelöscht) | „Wieder aufnehmen“ in A ist dann wieder normal möglich |
