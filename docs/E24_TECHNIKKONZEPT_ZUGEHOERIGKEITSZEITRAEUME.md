# E24 – Technikkonzept Paket 1: Zugehörigkeitszeiträume (ohne sichtbare Änderung)

- **Epic:** E24 – Spielerwechsel zwischen Mannschaften innerhalb eines Vereins
- **Fachliche Grundlage:** `docs/IDEE_MANNSCHAFTSWECHSEL_SPEZIFIKATION.md` (insbesondere R-01, R-03, Abschnitt 6 „Risikoarmer erster Schritt“)
- **Stand:** 13.12.2026
- **Status:** Paket 1 umgesetzt und in DEV und PROD abgeschlossen (13.12.2026; Entscheidungen T-01 bis T-03). Stand je Teilpaket: Abschnitt 16.
- **Zielumgebung später:** zuerst ausschließlich Supabase DEV; PROD nur nach gesonderter Freigabe.

## 1. Ziel und Abgrenzung

**Ziel:** KADAssist hält fest, *von wann bis wann* ein Spieler zu einer Mannschaft gehört (Zugehörigkeitszeitraum). Statistik und Kaderempfehlung prüfen danach „War der Spieler zum Zeitpunkt des Termins in dieser Mannschaft?“ anhand dieser Zeiträume statt anhand des Anlagedatums.

**Für Nutzer ändert sich nichts.** Jeder heutige Spieler erhält genau einen offenen Zeitraum ab seinem heutigen Eintrittsdatum (`players.created_at`) in seiner heutigen Mannschaft. Damit liefern alle Berechnungen exakt dieselben Ergebnisse wie bisher.

**Nicht Teil von Paket 1:**
- kein Mannschaftswechsel; die Schutzregel `prevent_player_team_change` bleibt unverändert aktiv,
- keine Änderung an Berechtigungen bestehender Tabellen, an E05 (Karten, Sperren) oder E23 (Vormerkungen),
- keine neue Oberfläche, keine Texte, keine Benachrichtigungen,
- keine Änderung am Backup-Format (siehe Abschnitt 8).

## 2. Technische Ausgangslage (Repo `develop`, 13.12.2026)

| Thema | Befund | Quelle |
|---|---|---|
| Eintrittsprüfung | Eine zentrale Funktion `playerJoinedBeforeEvent` prüft „Termin ≥ `players.created_at`“; darauf bauen Trainings-, Spieltags-, Statistik-, Fairness- und Empfehlungsberechnungen auf. Zusätzlich lädt die Ereignishistorie der Spielerkarte Trainings „ab `created_at`“. | `index.html` (`playerJoinedBeforeEvent`, `playerEligibleForTraining`, `playerEligibleForMatchday`, Ereignishistorie) |
| Spieleranlage in der App | über die Serverfunktion `save_player_with_positions` | `index.html` (`saveNewPlayer`) |
| Weitere Anlagewege | (a) Backup-Wiederherstellung AP-BR02 (Apply V1 fügt Spieler mit Original-`created_at` ein); (b) älterer Wiederherstellungsweg in der App, der Spieler löscht und neu einfügt | `supabase/migrations/20261208090000_…preserve_timestamps.sql`; `index.html` (Restore-Funktion) |
| Teamwechsel | durch `prevent_player_team_change` gesperrt | AP-BR02 RS06-Audit 06.12.2026 |
| Backup | Edge Function `create-backup` exportiert `players` u. a. mit `team_id`, `active`, `created_at` | `supabase/functions/create-backup/index.ts` |
| Nicht im Repo | Grundschema der Altabellen, ihre Berechtigungsregeln (RLS), `save_player_with_positions`, `prevent_player_team_change` | → lesende Vorabprüfung, Abschnitt 11 |

## 3. Fachliches Modell

- Ein **Zugehörigkeitszeitraum** = Spieler + Mannschaft + Beginn + Ende (Ende leer = „gehört aktuell dazu“).
- **Zeitregel:** Ein Termin zählt für eine Mannschaft, wenn Beginn ≤ Terminzeitpunkt und (kein Ende oder Terminzeitpunkt < Ende). Der Beginn zählt also mit, das Ende nicht. Das entspricht der heutigen Regel „Termin ≥ Eintritt“.
- Der Terminzeitpunkt wird wie heute aus Datum und Startzeit bzw. Anstoß gebildet (fehlende Zeit = 00:00). Diese Regel wird nicht verändert.
- **Aktiv/inaktiv bleibt getrennt:** Ein deaktivierter Spieler gehört weiterhin zu seiner Mannschaft (er steht dort unter „Inaktive Spieler“). Er behält deshalb seinen offenen Zeitraum. Aktiv/inaktiv bleibt wie heute im Feld `players.active`.
- **Eindeutigkeit (R-01):** Ein Spieler hat höchstens einen offenen Zeitraum; seine Zeiträume überschneiden sich nie.

## 4. Datenstruktur (Beschreibung, kein SQL)

Neue Tabelle, Arbeitsname `player_team_memberships`:

| Feld | Bedeutung | Regel |
|---|---|---|
| `id` | eindeutige Kennung | Pflicht |
| `player_id` | Spieler | Pflicht; Verweis auf `players`; wird ein Spieler physisch gelöscht, entfallen seine Zeiträume mit (wie bei den übrigen Teamdaten) |
| `team_id` | Mannschaft | Pflicht; Verweis auf `teams`; wird eine Mannschaft gelöscht, entfallen ihre Zeiträume mit (wie bei den übrigen Teamdaten) |
| `valid_from` | Beginn (Datum + Uhrzeit mit Zeitzone) | Pflicht |
| `valid_to` | Ende | leer = offen; wenn gesetzt, muss es nach dem Beginn liegen |
| `start_reason` | Anlass des Beginns | in Paket 1 nur `initial`; später z. B. `transfer`, `return` |
| `end_reason` | Anlass des Endes | in Paket 1 immer leer; später z. B. `transfer` |
| `created_at`, `created_by` | Entstehung, Auslöser | `created_by` optional; Verweis auf das Benutzerkonto wird bei Kontolöschung geleert |

**Integritätsregeln in der Datenbank:**
1. höchstens ein offener Zeitraum je Spieler,
2. keine Überschneidung von Zeiträumen desselben Spielers. In Paket 1 ist das durch Regel 1 und Regel 3 bereits gesichert (nur ein Zeitraum je Spieler). Die eigene Überschneidungsprüfung wird in Paket 2 eingeführt (siehe 11.1, V4),
3. **nur in Paket 1:** Der offene Zeitraum gehört zur Mannschaft in `players.team_id`, und sein Beginn entspricht `players.created_at`. Diese Kopplung wird in Paket 2 durch den kontrollierten Wechselweg abgelöst.

Die Felder `end_reason` und die späteren Werte von `start_reason` sind bewusst schon vorgesehen, damit Paket 2 die Tabelle nicht umbauen muss.

## 5. Befüllung der bestehenden Daten

- Für **jeden** vorhandenen Spieler (aktiv und inaktiv) wird genau ein Zeitraum angelegt: Mannschaft = `players.team_id`, Beginn = `players.created_at`, Ende leer, Anlass `initial`.
- Die Befüllung läuft in derselben Migration wie die Tabelle und ist wiederholbar, ohne Doppelungen zu erzeugen.
- **Nachkontrolle (lesend):** Anzahl Spieler = Anzahl Zeiträume; 0 Spieler ohne oder mit mehr als einem Zeitraum; 0 Zeiträume mit abweichender Mannschaft oder abweichendem Beginn.

## 6. Automatik für neue Spieler

Alle Wege, auf denen ein Spieler entsteht (App-Anlage, AP-BR02-Wiederherstellung, älterer Wiederherstellungsweg, mögliche weitere), sollen ohne eigene Änderung korrekt bleiben. Deshalb legt die **Datenbank selbst** beim Einfügen eines Spielers automatisch dessen ersten Zeitraum an (Beginn = `created_at` des neuen Spielers, Anlass `initial`).

- Wird ein Spieler mit einem früheren Original-`created_at` wiederhergestellt, beginnt sein Zeitraum ebenfalls zu diesem Original-Zeitpunkt; die Statistik nach einer Wiederherstellung bleibt dadurch unverändert.
- Löscht der ältere Wiederherstellungsweg Spieler und fügt sie neu ein, entfallen die alten Zeiträume mit dem Spieler und entstehen beim Einfügen neu.
- Falls `players.created_at` nachträglich geändert werden kann (Vorabprüfung V6), folgt in Paket 1 der Beginn des einzigen `initial`-Zeitraums dieser Änderung automatisch, damit Regel 3 aus Abschnitt 4 gilt.

## 7. Berechtigungen

- Lesen: wie bei den übrigen Mannschaftsdaten – Mitglieder der Mannschaft sowie Superadmin und Vereinsadmin im ausgewählten Kontext. Das genaue Muster wird aus den bestehenden `players`-Regeln übernommen (Vorabprüfung V2), nicht neu erfunden.
- Schreiben: **keine direkten Schreibrechte für Nutzer** (kein Anlegen, Ändern oder Löschen aus der App). Zeiträume entstehen in Paket 1 ausschließlich durch Befüllung und Automatik; in Paket 2 ausschließlich über den kontrollierten Wechselweg.
- Die Berechtigungsregeln bestehender Tabellen bleiben unverändert. Die zeitlich begrenzte Sicht (A sieht nur A-Zeit, B nur B-Zeit, R-07) ist Teil von Paket 2.

## 8. Backup und Wiederherstellung

**Vorschlag für Paket 1:** Die Zeiträume werden **noch nicht** ins Backup aufgenommen.

Begründung: In Paket 1 lassen sich die Zeiträume vollständig aus `players.team_id` und `players.created_at` ableiten, und beide Werte sind bereits im Backup enthalten. Bei einer Wiederherstellung erzeugt die Automatik aus Abschnitt 6 dieselben Zeiträume neu. Ein geändertes Backup-Format würde ohne Nutzen Arbeit an AP-BR02 (Formatversion, Prüfungen, Tests) auslösen.

**Pflicht für Paket 2:** Sobald es Wechsel gibt, sind Zeiträume nicht mehr ableitbar. Dann müssen Zeiträume und Wechselprotokoll ins Backup (E-15/R-16), und die Wiederherstellung darf keine Zugehörigkeit ändern.

## 9. Nutzung in der App (Paket 1b)

- Die App lädt die Zeiträume der Spieler der ausgewählten Mannschaft (eine zusätzliche Abfrage beim Laden der Mannschaft).
- Die zentrale Eintrittsprüfung `playerJoinedBeforeEvent` wird durch „War der Spieler zum Terminzeitpunkt in dieser Mannschaft?“ (Abschnitt 3) ersetzt. Weil darauf alle Statistik-, Fairness- und Empfehlungsberechnungen aufbauen, ist es im Kern eine Änderung an einer Stelle.
- Die Ereignishistorie der Spielerkarte lädt Trainings ab dem frühesten Beginn eines Zeitraums des Spielers in dieser Mannschaft statt ab `created_at`.
- **Sicherheitsnetz:** Liefert die Datenbank (noch) keine Zeiträume, rechnet die App wie bisher mit `created_at`. Damit führt auch eine falsche Reihenfolge bei der Veröffentlichung nicht zu Fehlern.
- Die Änderung betrifft nur JavaScript in `index.html`, kein Markup, kein CSS und keine Texte. Sie wird mit dem Design-System-Chat (E10) abgestimmt, damit sich die Arbeiten an `index.html` nicht überschneiden.

## 10. Was unverändert bleibt

- `players.team_id`, `players.active`, `players.created_at` und die Schutzregel gegen Teamwechsel,
- alle Serverfunktionen von E05 und E23, Sperrlogik, Vormerkungen, gespeicherte Empfehlungen,
- Berechtigungsregeln aller bestehenden Tabellen,
- Backup-Format und Wiederherstellungsablauf,
- Oberfläche und Texte.

## 11. Nötige lesende Vorabprüfungen in DEV

Vor dem SQL-Entwurf sind diese lesenden Prüfungen in Supabase DEV nötig. Das vollständige SQL wird dem Product Owner vorher mit Zweck und Zielumgebung vorgelegt; ohne Zustimmung wird nichts abgefragt.

| ID | Prüfung | Zweck |
|---|---|---|
| V1 | Definition von `prevent_player_team_change` und aller übrigen Trigger auf `players` | Zusammenspiel mit der neuen Automatik klären |
| V2 | Berechtigungsregeln (RLS) auf `players` | Lesemuster für die neue Tabelle übernehmen |
| V3 | Definition von `save_player_with_positions` | Anlageweg bestätigen; prüfen, ob `created_at` gesetzt wird |
| V4 | Verfügbarkeit der Datenbankerweiterung für Zeitbereichsregeln (`btree_gist`) | Wahl der Überschneidungsprüfung |
| V5 | Anzahl Spieler je Mannschaft; Spieler mit `created_at` in der Zukunft | Plausibilität der Befüllung |
| V6 | Spaltenrechte auf `players.created_at` (kann die App es ändern?) | Notwendigkeit der Mitführung aus Abschnitt 6 |

### 11.1 Ergebnisse der Vorabprüfung (13.12.2026, Supabase DEV `pzazqvvoruqnqhcorbwx`, nur lesend)

Ausgeführt nach Freigabe durch den Product Owner; ausschließlich `SELECT` auf Systemkatalog und `players`. Keine Schreibaktion, PROD nicht berührt.

| ID | Ergebnis | Folge für Paket 1a |
|---|---|---|
| V1 | Trigger auf `players`: `players_updated_at` (setzt `updated_at`), `prevent_player_team_change` (bricht jede Änderung von `team_id` ab, ohne Ausnahme), `protect_player_active_status` (Aktivstatus nur Teamadmin bzw. Superadmin im Kontext), `trg_cleanup_matchday_recommendations_before_player_delete`. **Kein Trigger beim Einfügen.** | Die neue Automatik beim Einfügen kollidiert mit keinem bestehenden Trigger. Die Schutzregel bleibt in Paket 1 unverändert; Paket 2 braucht einen kontrollierten Ausnahmeweg. |
| V2 | Lesen: `is_team_member(team_id)` oder `has_selected_team_context(team_id)`. Einfügen/Ändern: Teammitglieder sowie Superadmin im ausgewählten Kontext. Löschen: Teamadmin sowie Superadmin im Kontext. | Die neue Tabelle übernimmt die beiden Leseregeln; Schreibregeln entfallen (keine direkten Schreibrechte). |
| V3 | `save_player_with_positions` (SECURITY DEFINER) legt Spieler per `INSERT` an, **ohne** `created_at` zu setzen (Datenbank-Standard „jetzt“). Teammitglieder dürfen laut V2 zusätzlich direkt einfügen. | Bestätigt: Die Automatik muss in der Datenbank sitzen, nicht in einer Funktion, damit auch direkte Einfügungen erfasst werden. |
| V4 | Erweiterung `btree_gist` ist verfügbar, aber **nicht installiert**. | Paket 1 kommt ohne sie aus: „höchstens ein offener Zeitraum“ genügt, weil jeder Spieler nur einen Zeitraum hat. Die Überschneidungsprüfung wird in Paket 2 entschieden (Erweiterung installieren oder Prüfung beim Schreiben). |
| V5 | 46 Spieler (45 aktiv, 1 inaktiv) in 6 Mannschaften; 0 mit `created_at` in der Zukunft, 0 ohne `created_at`. | Befüllung erzeugt 46 Zeiträume; keine Sonderfälle. |
| V6 | Angemeldete Nutzer haben Spaltenrechte zum Ändern von `created_at` (und `team_id`, dort durch V1 blockiert). Die App nutzt das nicht, es ist aber technisch möglich. | Die Mitführung aus Abschnitt 6 ist nötig: Ändert sich `created_at`, folgt der Beginn des `initial`-Zeitraums. |

## 12. Tests

Wie bei den E05-Paketen zuerst in einer isolierten PostgreSQL-17.6-Testumgebung (CI), ohne DEV- oder PROD-Daten:

- Befüllung: jeder Spieler genau ein Zeitraum, korrekt nach Mannschaft und Beginn; erneuter Lauf erzeugt keine Doppelungen.
- Automatik: neuer Spieler über App-Anlage, über AP-BR02-Wiederherstellung mit Original-`created_at` und über direktes Einfügen erhält genau einen passenden Zeitraum.
- Regeln: zweiter offener Zeitraum, Überschneidung, Ende vor Beginn werden abgelehnt.
- Berechtigungen: Mitglied liest eigene Mannschaft, nicht fremde; Superadmin/Vereinsadmin nur im ausgewählten Kontext; nicht angemeldete Nutzer nichts; niemand kann aus der App schreiben oder löschen.
- Unverändert: Teamwechsel bleibt gesperrt; bestehende Spielerfunktionen (anlegen, bearbeiten, deaktivieren, reaktivieren) laufen wie bisher.
- Rückweg: vollständige Entfernung lässt keine Reste und verändert keine anderen Daten.

**App (Paket 1b):** Vergleich alt/neu in DEV für alle Spieler, Trainings und Spieltage – Anwesenheitsquote, Empfehlungsrangfolge, Fairnesswerte und Ereignishistorie müssen identisch sein; zusätzlich Praxistest auf dem iPhone.

## 13. Rückweg (Rollback)

- Paket 1a: Automatik und Tabelle entfernen. Andere Tabellen werden nicht verändert; es gehen keine anderen Daten verloren.
- Paket 1b: frühere `index.html` wiederherstellen; dank Sicherheitsnetz läuft die App auch ohne Tabelle weiter.
- Ein guarded Rollback-Skript wird wie bei den E05-Paketen mit dem SQL-Entwurf vorbereitet.

## 14. Datenschutz

Zeiträume sind Teil der Spieler-Stammdaten (wer war wann in welcher Mannschaft). Sie unterliegen der Frist für Spieler-Stammdaten (D07) und entfallen mit dem Spieler. Ein Mannschaftswechsel startet keine Ausscheiden-Frist (D07 Zusatzregel 9).

## 15. Risiken

| Risiko | Gegenmaßnahme |
|---|---|
| Ein unbekannter Anlageweg erzeugt Spieler ohne Zeitraum | Automatik in der Datenbank statt in jedem Anlageweg; Nachkontrolle „0 Spieler ohne Zeitraum“; Sicherheitsnetz in der App |
| Zeiträume und `created_at` laufen auseinander | Kopplungsregel in Paket 1 (Abschnitt 4, Regel 3) und Mitführung (Abschnitt 6) |
| Statistik ändert sich unbemerkt | Vergleich alt/neu für alle Spieler vor Abnahme |
| Überschneidung mit Arbeiten an `index.html` | Paket 1b getrennt und mit E10 abgestimmt |
| Zusätzliche Ladezeit | eine Abfrage je Mannschaft, Index auf Spieler und Mannschaft |

## 16. Paketschnitt und Freigaben

| Schritt | Inhalt | Freigabe |
|---|---|---|
| 0 | lesende Vorabprüfungen V1–V6 in DEV | erledigt 13.12.2026 (Abschnitt 11.1) |
| 1a | SQL-Entwurf: Tabelle, Regeln, Befüllung, Automatik, Lesebefugnis; Rollback; isolierte CI-Tests | erledigt 13.12.2026 (`docs/e24-paket-1a/`, CI-Lauf 49113474974) |
| 1a-DEV | Ausführung in DEV, lesende Nachkontrolle, Dokumentation in `DB_MIGRATION_LOG.md` / `DB_CHANGELOG.md` | erledigt 13.12.2026 (DB-MIG-2026-E24-1A) |
| 1b | App-Umstellung mit Sicherheitsnetz, Vergleich alt/neu, iPhone-Praxistest in DEV | erledigt 13.12.2026: Commit `0d4a094` (nur JavaScript in `index.html`), DEV-Deploy-Lauf 49115820590 erfolgreich; Vergleich alt/neu 14.594 Fälle, 0 Abweichungen; iPhone-Praxistest in DEV vom Product Owner bestätigt („alles passt“: Anwesenheitsquoten, Kaderempfehlungs-Reihenfolge, Ereignishistorie, neu angelegter Spieler). Begonnen nach Abschluss des Design-System-Umbaus (E10 in PROD). |
| PROD | 1a und danach 1b nach PROD | 1a erledigt 13.12.2026 (Ledger `20261213144456`, DB-MIG-2026-E24-1A-PROD, 42 = 42 Zeiträume); 1b erledigt 13.12.2026 (Deploy PROD Lauf 49123620650, `main` = `d221a3e`, Sichtprüfung vom Product Owner bestätigt). **Paket 1 abgeschlossen.** Ablauf: `docs/prod-release/E24_PAKET_1_PROD_RELEASE_PREPARATION_2026-12-13.md`. Jeweils gesonderte Freigabe. 1b ist dank Sicherheitsnetz auch ohne 1a in PROD unschädlich, rechnet dort aber weiter mit `created_at`. |

**Aufwand grob:** 1a klein bis mittel, 1b klein.

## 17. Entscheidungen

| ID | Frage | Entscheidung (13.12.2026) |
|---|---|---|
| T-01 | Behalten inaktive Spieler ihren offenen Zeitraum? | Ja. Inaktiv heißt nicht ausgeschieden aus der Mannschaft; aktiv/inaktiv bleibt getrennt. |
| T-02 | Paket 1 in 1a (Datenbank) und 1b (App) teilen? | Ja. Kleinere, einzeln prüfbare Schritte; 1b kann warten, bis `index.html` frei ist. |
| T-03 | Zeiträume in Paket 1 schon ins Backup? | Nein, erst in Paket 2 (Abschnitt 8). |
