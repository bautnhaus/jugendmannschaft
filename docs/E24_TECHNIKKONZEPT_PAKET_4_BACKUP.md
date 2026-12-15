# E24 Paket 4 – Wechsel in Sicherung und Wiederherstellung (Technikkonzept, Entwurf)

**Stand:** 14.12.2026, Konzept abgestimmt (Fragen P4-F1 bis P4-F3 entschieden, siehe §5). Weder SQL noch Funktionen sind geändert. Grundlage ist nur das Lesen von Code und Doku im Repository, es gab keinen Datenbankzugriff.
**Bezug:** `docs/IDEE_MANNSCHAFTSWECHSEL_SPEZIFIKATION.md` (R-16, AK-17), `docs/E24_TECHNIKKONZEPT_PAKET_2_WECHSELVORGANG.md` §8 (T-07: PROD-Freischaltung erst mit Paket 4), AP-BR02.

## 1. Ziel
- **R-16:** Eine Wiederherstellung ändert nie die aktuelle Mannschaftszugehörigkeit. Wechsel und Protokoll sind im Backup enthalten.
- **AK-17:** Wird ein A-Backup aus der Zeit vor dem Wechsel wiederhergestellt, kommt Lena dadurch nicht nach A zurück.

## 2. Heutiger Stand (aus dem Code)

### 2.1 Sicherung (`supabase/functions/create-backup-package`, `format_version: 1`)
- Sie sichert eine oder mehrere Mannschaften nach Kategorien (`team_core`, `training`, `matchday`, …).
- `players` wird mit `team_id`, `active` und `created_at` gesichert.
- **Nicht** gesichert werden `player_team_memberships` (Zeiträume, Paket 1) und `player_team_transfers` (Wechselprotokoll, Paket 2a).

### 2.2 Wiederherstellung (AP-BR02: `ap-br02-restore-preview` und `ap-br02-restore-apply` mit SQL-RPC)
- **Löscht nie.** Aktuelle Einträge, die im Backup fehlen, bleiben erhalten (`neverDelete`).
- **Vorhandene Spieler:**
  - Nur `name`, `first_name`, `last_name`, `birth_year`, `preferred_foot`, `level` und `notes` dürfen per „Neuer gewinnt“ aktualisiert werden.
  - **`active` und `team_id` werden nie geändert.** Es gibt keine Rückkehr nach A über einen vorhandenen Eintrag.
- **Fehlende Spieler** werden eingefügt, auch mit `active` aus dem Backup. Der Trigger aus Paket 1 legt dann einen offenen `initial`-Zeitraum ab `created_at` an.
- **Nominierungen** (`matchday_players`) für inaktive Spieler werden übersprungen (`MATCHDAY_PLAYER_INACTIVE`).
- **Trainingsrückmeldungen** (`training_responses`), Trainingseinteilungen (`training_players`) und Anwesenheiten werden **ohne** diese Prüfung eingefügt, wenn sie fehlen.

### 2.3 Alter Wiederherstellungsweg in `index.html`
`replaceTeamDataWithBackup` löscht alle Spieler der Mannschaft und fügt sie neu ein. Die Funktion wird **nirgends mehr aufgerufen**, sie ist toter Code. Sie würde Zeiträume löschen und die Verweise im Wechselprotokoll auf `null` setzen.

## 3. Lücken mit Wechseln

| Nr. | Fall | Folge heute | Verstößt gegen |
|---|---|---|---|
| L1 | Totalverlust oder Wiederherstellung in leere Datenbank | Zeiträume entstehen neu als „offen ab Anlage“. Der A-Eintrag bekommt einen offenen statt geschlossenen Zeitraum. Das Wechselprotokoll fehlt ganz („Gewechselt zu …“, „Vorher …“ und der Sperrhinweis gehen verloren). | R-16 |
| L2 | A-Backup aus der Zeit vor dem Wechsel, der A-Eintrag fehlt inzwischen in der Datenbank | Der Eintrag wird als **aktiv** eingefügt. Lena ist dann in A und B aktiv. | R-16, AK-17 |
| L3 | A-Backup aus der Zeit vor dem Wechsel, der A-Eintrag ist vorhanden | Lena bleibt inaktiv (korrekt). Das Backup enthält aber Rückmeldungen, Anwesenheiten oder Trainingseinteilungen für Termine **nach** dem Wechsel, die der Wechsel entfernt hatte. Die Datenbank-Schutzregeln aus Paket 2a lehnen diese Einträge ab, und **die ganze Wiederherstellung bricht ab** (siehe §6, P4-V2). | Nutzbarkeit der Wiederherstellung |
| L4 | Backup von B, der B-Eintrag fehlt inzwischen | Der Eintrag wird mit einem offenen `initial`-Zeitraum ab `created_at` (= Wechselzeitpunkt) eingefügt. Der Anlass „Wechsel“ und der Bezug zum Protokoll fehlen. | Historie unvollständig |

## 4. Vorschlag

### 4a · Sicherung (Edge Function `create-backup-package`)
- Kategorie `team_core` um zwei Tabellen erweitern:
  - `player_team_memberships`: alle Zeiträume mit `team_id` im Sicherungsumfang.
  - `player_team_transfers`: alle Wechsel mit `from_team_id` **oder** `to_team_id` im Umfang. Darin stehen nur Verweise, Mannschaftsnamen, Zeitpunkt und Zahlen (Datenschutz siehe Paket-2-Konzept §7).
- `format_version` von 1 auf 2 erhöhen.
- Backups mit `format_version: 1` bleiben weiter verwendbar (siehe 4b, Fall „altes Backup“).

### 4b · Wiederherstellung (Preview-Planung und SQL-RPC)

| Regel | Inhalt |
|---|---|
| W1 | **Wechselprotokoll nur ergänzen:** Fehlende Protokolleinträge werden eingefügt, vorhandene nie geändert. Ein Verweis auf einen Spieler, der nicht existiert, wird `null`. |
| W2 | **Zeiträume nie ändern:** Vorhandene Zeiträume bleiben unverändert. Nur für einen **neu eingefügten** Spieler werden die Zeiträume aus dem Backup übernommen und ersetzen den vom Trigger angelegten `initial`-Zeitraum. |
| W3 | **Kein Rückweg in die alte Mannschaft (L2):** Ein neu eingefügter Spieler wird **inaktiv** eingefügt, wenn das Backup oder die Datenbank einen späteren Wechsel aus dieser Mannschaft heraus zeigt. Sein Zeitraum wird dann geschlossen eingefügt. |
| W4 | **Keine Rückmeldungen nach dem Wechsel (L3):** Rückmeldungen, Trainingseinteilungen und Nominierungen eines Spielers werden für Termine **nach** dem Ende seiner Zugehörigkeit nicht wiederhergestellt. In der Vorschau steht dann „übersprungen: Spieler gewechselt“, nach dem Muster von `MATCHDAY_PLAYER_INACTIVE`. |
| W5 | **Altes Backup (Format 1) bei einer Mannschaft mit Wechseln:** Die Wiederherstellung bleibt möglich, W3 und W4 gelten über das Protokoll in der Datenbank. Die Vorschau zeigt den Hinweis: „Dieses Backup enthält noch keine Wechsel. Die aktuelle Mannschaftszugehörigkeit bleibt unverändert.“ |

### 4c · Aufräumen
Den toten Code `replaceTeamDataWithBackup` aus `index.html` entfernen. So kann er nicht versehentlich wieder angeschlossen werden.

**Umgesetzt am 15.12.2026 (nur `index.html`, keine Datenbank, keine Edge Function):** Entfernt wurden `replaceTeamDataWithBackup` und die Teile, die nur von ihr oder vom alten JSON-Import genutzt wurden: `validateBackup`, `normalizeLevelValue`, die Arbeitsschritt-Anzeige `setBackupRestorePhase` und die Import-Diagnose (`renderBackupDiagnostic`, `saveBackupDiagnostic`, `clearBackupDiagnostic`, `backupRestoreErrorInfo`, Verweis auf die nicht mehr vorhandene Karte `backupDiagnosticCard`). Keiner dieser Teile wurde noch aufgerufen. Backup erstellen und die neue Wiederherstellung (Vorschau, Bestätigung) sind unverändert.

## 5. Fragen an den Product Owner (entschieden am 14.12.2026)

Entscheidung laut Rückmeldung: „Ich folge deinen Empfehlungen.“

| Nr. | Frage | Empfehlung = Entscheidung |
|---|---|---|
| P4-F1 | W4: Sollen Rückmeldungen und Einteilungen nach dem Wechsel automatisch übersprungen werden, mit Hinweis in der Vorschau, statt einzeln nachzufragen? | Ja, automatisch. Der Wechsel hat sie bewusst entfernt, eine Nachfrage würde nur verwirren. |
| P4-F2 | W5: Alte Backups (vor Paket 4) bei Mannschaften mit Wechseln weiter erlauben, mit Hinweis? | Ja. W3 und W4 schützen die Zugehörigkeit auch ohne Wechseldaten im Backup. |
| P4-F3 | 4c: Toten alten Wiederherstellungsweg entfernen? | Ja, er ist ein Risiko ohne Nutzen. |

## 6. Nötige lesende Prüfungen in DEV (erst nach Freigabe, SQL wird vorher gezeigt)

| ID | Prüfung | Zweck |
|---|---|---|
| P4-V1 | Welche Funktionen oder Regeln löschen Spieler endgültig (`delete from public.players`)? | Wie oft L2 und L4 überhaupt vorkommen können |
| P4-V2 | Trigger und Regeln an `training_responses`, `training_players` und `attendance` für inaktive Spieler | Ob die Datenbank L3 schon heute teilweise verhindert |
| P4-V3 | Aktuelle Definition der Restore-RPC (md5) und Rechte | Wortgleicher Ausgangsstand für die Änderung |
| P4-V4 | Regeln an `player_team_memberships` (Paket 2a), damit geschlossene Zeiträume eingefügt werden dürfen | Ob W2 und W3 ohne Regeländerung gehen |

## 6a. Ergebnisse der lesenden Prüfungen (DEV, 14.12.2026, mit Freigabe)

- **P4-V1 Spieler löschen:**
  - Keine Serverfunktion löscht Spieler.
  - Die Policies `players_delete` (`is_team_admin(team_id)`) und `players_super_admin_context_delete` erlauben Mannschaftsadmins und Superadmins im Kontext aber das direkte Löschen. `authenticated` hat dafür das Recht `DELETE`.
  - In der App gibt es dafür nur noch toten Code (§2.3).
  - **Folge:** L2 und L4 sind selten, aber möglich. W3 bleibt nötig.
- **P4-V2 Schutzregeln:**
  - `attendance` und `training_responses` haben den Trigger `e24_guard_write_after_transfer` aus Paket 2a.
  - `training_players` hat `require_active_player_for_new_assignment`.
  - Beide **lösen einen Fehler aus**, statt den Eintrag zu überspringen.
  - **Folge:** L3 verfälscht heute keine Daten, bricht aber die Wiederherstellung ab. W4 muss diese Einträge deshalb schon in der Vorschau-Planung überspringen, nach dem Muster von `MATCHDAY_PLAYER_INACTIVE`.
- **P4-V3 Ausgangsstand (`ap_br02_private`):**

  | Funktion | md5 | `authenticated` | `service_role` |
  |---|---|---|---|
  | `apply_restore_discipline_rows_v1` | `92b8cb6a6ceccbd66bd2960a55b26ca6` | nein | nein |
  | `apply_restore_preview_receipt_v1` | `51f9ba26e26fa5c47b20355d3b4a28c1` | nein | nein |
  | `get_restore_attempt_result_v1` | `bc0141ce22a04a9e41194c6ac8694767` | nein | ja |
  | `issue_restore_preview_receipt_v1` | `5da91314a033f2208a0efc7d28e51465` | nein | nein |
  | `issue_restore_preview_receipt_v2` | `02b60b703c0ae8fda3a00f6d4c64a72a` | nein | ja |

- **P4-V4 Zeiträume:**
  - `player_team_memberships` hat keine eigenen Trigger.
  - Die Regeln erlauben geschlossene Zeiträume (`end_reason = 'transfer_out'`, `valid_to > valid_from`) und die Anlässe `initial`, `transfer_in` und `return`.
  - Es gibt keine Regel gegen Überschneidungen.
  - **Folge:** W2 und W3 brauchen keine Regeländerung. Die Wiederherstellung muss Überschneidungen selbst ausschließen.

## 7. Pakete und Reihenfolge
1. **4a** Sicherung erweitern: Edge Function mit Tests, Deploy DEV.
2. **4b** Wiederherstellung: Preview-Planung (JS-Tests), SQL-RPC als Migration mit Rückweg und CI, Deploy DEV.
3. **4c** Aufräumen in `index.html`.
4. iPhone-Test in DEV: Sicherung → Wechsel → Wiederherstellung des alten A-Backups. Lena bleibt in B, A zeigt sie inaktiv, keine Rückmeldungen nach dem Wechsel.
5. Danach erfolgt die gemeinsame PROD-Freigabe von 2a, 3, 4 und IMG-SEC-04 (T-07).
