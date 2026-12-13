# E24 Paket 3b – Foto geht beim Wechsel mit

**Status:** In DEV bereitgestellt am 13.12.2026 (Version 1, `verify_jwt=true`, SUPA-2026-018). CI grün (Lauf 49158857362). PROD: nicht bereitgestellt.

## Worum es geht
Fotos liegen im geschützten Speicher `player-photos` unter `<Mannschaft>/<Spielereintrag>/<Datei>`. Lesen und Schreiben dürfen nur Mitglieder dieser Mannschaft (V13). Ein Vereinsadmin, der nicht Mitglied beider Mannschaften ist, kann das Foto deshalb nicht selbst verschieben. Der Wechsel (Paket 2a) übernimmt nur ältere Inline-Fotos (`photo_data`); Fotos im Speicher (`photo_path`) bleiben beim bisherigen Eintrag. Entscheidung T-06: Das Foto geht mit, ohne Doppelablage.

## Lösung: Serverdienst `e24-move-player-photo`
- Die App ruft ihn direkt nach einem erfolgreichen Wechsel mit `{ batch_id }` auf.
- **Rechte:** Anmeldung nötig (`verify_jwt=true`); danach mit den Rechten des Aufrufers `can_manage_club_context(Verein des Wechsels)` – dieselbe Regel wie beim Wechsel. Sonst Antwort „nicht gefunden“ (keine Auskunft über fremde Vereine).
- **Je Spieler eines Wechsels** (Entscheidung in `photo-move-plan.ts`):
  - nur wenn es der jüngste Wechsel vom bisherigen Eintrag ist und der heutige Stand noch passt (bisheriger Eintrag inaktiv, neuer aktiv, Mannschaften wie im Protokoll). Ein alter Auftrag nach einer Rückkehr verschiebt also nichts.
  - nur Pfade im eigenen Ordner des bisherigen Eintrags; ein einzelner Dateiname ohne `..` oder Unterordner.
  - Ablauf: Foto kopieren → neuer Eintrag zeigt darauf → bisheriger Eintrag gibt es ab → Original löschen. Bei einer Rückkehr wird ein älteres Foto des Zieleintrags (nur im eigenen Ordner) ersetzt und gelöscht.
  - Wiederholbar: Bricht ein Schritt ab, holt ein erneuter Aufruf den Rest nach; „Ziel existiert schon“ gilt als erledigt.
- **Antwort:** `moved`, `skipped` (mit Grund), `failed`. Ist etwas fehlgeschlagen: Status 207. Der Wechsel selbst bleibt in jedem Fall gültig; die App zeigt dann einen Hinweis, dass das Foto nicht übernommen wurde.

## Dateien
| Datei | Inhalt |
|---|---|
| `supabase/functions/e24-move-player-photo/index.ts` | Dienst |
| `supabase/functions/e24-move-player-photo/photo-move-plan.ts` | Entscheidungslogik ohne Netzwerk |
| `supabase/functions/e24-move-player-photo/photo-move-plan_test.ts` | 12 Tests |
| `.github/workflows/e24-paket-3b-check.yml` | Typprüfung und Tests in CI |

## Bereitstellung (später, gesondert freizugeben)
DEV: Supabase-MCP `deploy_edge_function`, `verify_jwt=true`, danach Quelltext und Status zurücklesen, Eintrag in `SUPABASE_CHANGELOG.md`. Rückweg: Dienst löschen bzw. deaktivieren; Daten sind dadurch nicht betroffen. Ein Ende-zu-Ende-Test mit echtem Foto folgt mit der Oberfläche (3c) in DEV.
