# E-34 Hinweis „Neu in KADAssist“ mit Tour Teambildung – PROD-Release-Plan

- **Stand:** 19.12.2026
- **Status:** abgeschlossen 19.12.2026. Veröffentlicht zusammen mit Level „Herausragend“ (Variante A): „Deploy PROD“ #36, Stand `e49eb97`, Tour-Bilder vorher mit 5 Sternen neu erzeugt (`e49eb97`, e34-check 56/56 OK). Sichtprüfung in PROD bestanden (Product Owner: „R5 bestanden“). Ablauf und Nachweise: `LEVEL_HERAUSRAGEND_PROD_RELEASE_PLAN_2026-12-19.md`. Rückweg: „Rollback PROD“ auf `0c3dd02`.
- **Grundlage:** `docs/design-system/ENTSCHEIDUNGEN.md` (E-34), `docs/prod-release/RELEASE_NOTES_E06_TEAMBILDUNG_2026-12-19.md` (Abschnitt „Tour für Trainer“).

## 1. Umfang

| Teil | Inhalt | Wirkung für Nutzer |
|---|---|---|
| App | `index.html` (Commit `736f461`): Hinweis „Neu: Teams nach Stärke“ auf der Startseite mit „Tour ansehen“ und ✕, je Gerät gemerkt, sichtbar bis 31.03.2027 | einmaliger Hinweis für alle mit geöffneter Mannschaft |
| Tour | `neu/teambildung.html` und `neu/teambildung/*.webp` (Commit `c84eaec`): 7 Bilder mit Hervorhebung und Sprechblase | Tour unter kadassist.de/neu/teambildung.html |
| Datenbank | **keine Änderung** | – |

Kein Cache-Wechsel nötig (`sw.js` lädt immer zuerst aus dem Netz).

## 2. DEV-Nachweise

| Nachweis | Ergebnis |
|---|---|
| Vorschlag E-34 | freigegeben 19.12.2026 („E-34 freigegeben“) |
| Automatische Prüfung `tools/e34-check/check.cjs` | 56/56 OK (Hinweis, ✕, Tour, Zielgruppe, Zeitraum, Tour-Seite 360/390 px hell und dunkel, keine fremden Server) |
| E06-Prüfung `tools/e06-frontend-check/check.cjs` | bestanden |
| DEV-Praxistest iPhone | Hinweis: „Ja“ (19.12.2026); Tour in Bildform: „Passt“ (19.12.2026) |

## 3. Haltepunkt H1 – fremde App-Änderung auf `develop`

„Deploy PROD“ veröffentlicht immer den **ganzen** Stand von `develop`. `main..develop` (Stand 19.12.2026, `main` = `0c3dd02`) enthält außer E-34 auch die Arbeit aus einem anderen Chat:

| Commit | Inhalt | PROD-Stand |
|---|---|---|
| `23c8176` | App: Level-Stufe „Herausragend“ (5 Sterne) in `index.html` | nicht freigegeben |
| `cf54a32`, `827ef60`, `33a18c3`, `74cc551`, `fb5f6e9` | Datenbank DB-MIG-2026-LVL5 / LVL5B: nur in **DEV** ausgeführt | in PROD **nicht** ausgeführt |

**Folge bei Deploy jetzt:** Die App in PROD böte „Herausragend“ an, die PROD-Datenbank lehnt den Wert ab (`players_level_check`, `save_player_with_positions`). Speichern eines Spielers mit „Herausragend“ schlüge fehl. Darum **kein Deploy PROD, solange H1 offen ist.**

Auflösung (entschieden 19.12.2026: **A**):
- **A (empfohlen):** E-34 zusammen mit „Herausragend“ veröffentlichen, sobald dort DEV-Test und die PROD-Datenbankschritte (LVL5, LVL5B) erledigt sind. Ein Deploy für beides.
- B: E-34 vorziehen. Geht nur, wenn „Herausragend“ vorübergehend von `develop` genommen wird oder der Deploy-Ablauf einen bestimmten Stand veröffentlichen kann. Beides greift in den anderen Chat bzw. den PROD-Ablauf ein und braucht eine eigene Freigabe.

**Hinweis zur Tour:** Die Tour-Bilder zeigen 4 Sterne je Spieler. Mit „Herausragend“ zeigt die App 5 Sterne. Bei Variante A die Bilder vor dem Deploy neu erzeugen (`node docs/prod-release/e06-tour/coach.cjs`, dann `build_tour.py`; keine Textänderung).

## 4. Schritt R1 – Vorprüfung (ohne Datenbank)

Unmittelbar vor R2:
1. `main..develop` prüfen: nur freigegebene App-Commits; „Herausragend“ in DEV getestet, LVL5 und LVL5B in PROD ausgeführt und nachkontrolliert.
2. Tour-Bilder mit 5 Sternen neu erzeugen (`coach.cjs`, `build_tour.py`), ansehen, auf `develop` legen.
3. `tools/e34-check/check.cjs` und `tools/e06-frontend-check/check.cjs` auf dem Stand laufen lassen.
4. Rückweg festhalten: „Rollback PROD“ mit dem dann aktuellen `main` (heute `0c3dd02`).

## 5. Schritt R2 – App in PROD veröffentlichen

Ein gemeinsamer Ablauf „Deploy PROD“ (`workflow_dispatch`) für E-34 und „Herausragend“ auf dem geprüften `develop`-Stand; `main` wird per Fast-Forward nachgestellt.

## 6. Schritt R3 – Sichtprüfung in PROD (iPhone)

1. kadassist.de öffnen, Mannschaft öffnen: Hinweis „Neu: Teams nach Stärke“ unter der Begrüßung.
2. „Tour ansehen“: Tour öffnet sich, 7 Bilder, „Fertig“/„Schließen“ führt zurück. Hinweis ist danach weg.
3. Hell und dunkel ansehen.

## 7. Rückweg

„Rollback PROD“ auf den in R1 festgehaltenen `main`-Stand. Keine Datenbank betroffen. Die Merkung „gesehen“ auf den Geräten ist unschädlich.
