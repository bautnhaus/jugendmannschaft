# E04 Paket 7a: Wiederherstellung in überführten Vereinen (R-22)

- **Status:** umgesetzt auf `develop` (22.12.2026), noch nicht in Supabase veröffentlicht. Nächste Schritte mit eigener Freigabe: Vorschau der Wiederherstellung in DEV veröffentlichen, Praxistest mit Testverein IR, danach PROD vor der ersten Überführung (Entscheidung T-13).
- **Konzept:** `docs/E04_TECHNIKKONZEPT_PAKET_3_UEBERFUEHRUNG.md`, Abschnitt 2.

## Umsetzung

| Datei | Inhalt |
|---|---|
| `supabase/functions/ap-br02-restore-preview/restore-e04-season-filter.js` | Reiner Filter nach dem E21-L3-Filter. Nur in überführten Vereinen: Saisons und `team_season_closure_audit` aus dem Backup werden nie angelegt; neue Termine nur, wenn ihr Datum in einer offenen Vereinssaison liegt (ohne `season_id`, die Datenbank ordnet nach Datum zu); vorhandene Termine behalten ihre heutige Saison und werden übersprungen, wenn ihr Backup-Datum in einer anderen Saison läge; Termine ohne Saison oder in abgeschlossener Saison werden samt Anhang übersprungen. Gründe: `E04_NO_CLUB_SEASON`, `E04_CLUB_SEASON_CLOSED`, `E04_OTHER_CLUB_SEASON`. |
| `supabase/functions/ap-br02-restore-preview/index.ts` | Schritt `e04_season_filter`: liest `club_season_migration` und `club_seasons` des Vereins (Dienstkonto), wendet den Filter an; Saison-Prüfung je Mannschaft entfällt in überführten Vereinen; Ergebnis als `e04_season_filter` in der Vorschau. Lesefehler: `E04_CALENDAR_READ_FAILED`, ungültiger Kalender: `E04_CALENDAR_INVALID`. |
| `src/backup/restore-review-model.js` | `e04SkippedEvents`, `e04SeasonsNotRestored` |
| `index.html` | Zwei Hinweiskästen in der Vorschau (`rrBox rrNeutral`, Symbole `do_not_disturb_on` und `lock` wie die vorhandenen Kästen dort). |
| `supabase/functions/ap-br02-restore-preview/restore-e04-season-filter_test.ts` | 5 Tests; in der CI „AP-BR02 Preview Handler Check“. |

**Keine SQL-Änderung:** Die Ausführung (`apply_restore_preview_receipt_v1`) erhält keine Saisonänderung mehr; die Datenbank-Regel aus Paket 2 bleibt Sicherheitsnetz (alles oder nichts). Bestätigung im DEV-Praxistest.

## Texte

- „3 Termine werden nicht übernommen – Für ihr Datum gibt es in Deinem Verein keine offene Saison, oder sie lägen in einer anderen Saison als heute. Was an diesen Terminen hängt, z. B. die Anwesenheit, wird ebenfalls nicht übernommen. Alles andere wird trotzdem wiederhergestellt.“
- „Saisons bleiben, wie sie sind – Die Saisons Deines Vereins werden im Vereinsbereich verwaltet. Eine Wiederherstellung legt keine Saison an und ändert keine.“

## Prüfung lokal (22.12.2026)

- Vorschau-Tests 199/199 grün (194 bisherige + 5 neue), Ausführungs-Tests 28/28, `deno check index.ts` grün.
- Vorschaubild: `vorschau/E04_7a_mockup.cjs` (echtes `index.html` mit Stub), 360 und 390 px, hell und dunkel, ohne Seitenfehler und ohne Überlauf.
