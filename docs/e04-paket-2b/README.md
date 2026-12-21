# E04 Paket 2b – App: Termine nach Datum (Entwurf)

- **Status:** Entwurf mit Vorschau am 21.12.2026 freigegeben (Entscheidungen T-11, T-12; Technikkonzept Paket 2, Abschnitt 6.1). **In `index.html` umgesetzt am 21.12.2026 (`develop` = DEV).** Ohne Wirkung, solange kein Verein überführt ist. **DEV-Praxistest bestanden am 21.12.2026** (Testverein IR, DB-DATA-2026-E04-2B-DEV). **In PROD seit 21.12.2026** (Deploy PROD Lauf 50898656463, `main` = `3d0d27c`), ohne Wirkung bis zur ersten Überführung (Paket 3).
- **Wirkung:** nur in Vereinen, die als überführt markiert sind (Paket 2a, `club_season_migration`). Alle anderen Vereine bleiben wie heute.

## Inhalt

| Stelle | Vorschlag |
|---|---|
| Training / Spieltag anlegen | Unter dem Datum immer „Saison · Name“ (T-12). Ohne passende oder mit abgeschlossener Saison: Hinweis `warning`, Speichern-Knopf gesperrt mit Grund darunter (T-11). |
| Serie anlegen, Serienzeitraum ändern | Vorschau zählt nur Tage in offenen Saisons; übrige Tage als Hinweis `warning` mit Anzahl (T-09). Liegt kein Tag in einer Saison: gesperrt. |
| Training / Spieltag bearbeiten | Datum in anderer Saison: Hinweis `warning`, Knopf gesperrt mit erlaubtem Zeitraum. |
| Mannschaft anlegen / bearbeiten | Eingabefeld „Saison (optional)“ entfällt; Schlüssel/Wert „Saison · Name“ bzw. „Keine laufende Saison“, Hilfetext „Die Saison ergibt sich aus der Vereinssaison.“ (T-10). |
| Ablehnung durch die Datenbank | EA401–EA406 werden in dieselben Texte übersetzt; unbekannte Fehler wie heute. |

Bausteine nur aus dem Design System: Hinweis (E-12), Schlüssel/Wert (E-22), Hilfetext unter gesperrtem Knopf (E-23). Keine neue Farbe, kein neues Symbol, keine neue Entscheidung `E-xx`. Texte siehe Technikkonzept Abschnitt 6.1.

## Vorschau (`vorschau/`)

Echte `index.html` mit Stub statt Supabase, Vorschlag per Einblendung; 390px und 360px, Hell und Dunkel, ohne Überlauf. Datumsfelder zeigen im Test-Browser das US-Format; auf dem Gerät erscheint `TT.MM.JJJJ`.

| Bild | Inhalt |
|---|---|
| `E04_2b_1_Training_anlegen_{hell,dunkel}.png` | heute · Saison sichtbar · keine Saison |
| `E04_2b_2_Serie_anlegen_{hell,dunkel}.png` | heute · Teil außerhalb der Saison |
| `E04_2b_3_Training_bearbeiten_{hell,dunkel}.png` | heute · andere Saison |
| `E04_2b_4_Mannschaft_anlegen_{hell,dunkel}.png` | heute · laufende Saison · keine laufende Saison |

## Umsetzung (21.12.2026)

- `index.html`: Helfer `e04*` (Kalender über `e04_team_season_calendar` beim Laden der Mannschaft, `e04_club_season_calendar` in den Mannschaftsformularen; fehlt die Funktion, z. B. in PROD vor 2a, gilt „nicht überführt“). Angepasst: Training anlegen (einzeln und Serie, Vorschau), Serienzeitraum ändern, Training bearbeiten, Spieltag anlegen und bearbeiten, Mannschaft anlegen und bearbeiten, Fehlermeldungen EA401–EA406. In überführten Vereinen wird `season_id` nicht mehr mitgeschickt (die Datenbank setzt sie).
- Prüfung `test/app.cjs` mit echter `index.html` und Stub: 19 Prüfungen bestanden, 360/390px, Hell und Dunkel, kein Überlauf, keine neuen Skriptfehler. Bilder: `umsetzung/`.
- Zusatztexte gegenüber dem Entwurf: Serienlücken mitten im Zeitraum („Für diese Tage gibt es noch keine Saison. Du kannst sie später ergänzen, wenn Dein Vereinsadmin die Saison angelegt hat.“ bzw. „Für diese Tage gibt es keine offene Saison.“); Meldung nach dem Speichern einer Serie („17 Trainingstermine erstellt. 8 Termine nicht angelegt, weil es für diese Tage keine offene Saison gibt.“); Datenbank-Meldungen in Du-Form.
- Bekannt und nicht Teil von 2b: Im Formular „Training anlegen“ rufen die Serien-Datumsfelder per `oninput` die nicht globale Funktion `refreshSeriesPreview` auf (Skriptfehler im Hintergrund, schon vorher vorhanden; die Vorschau aktualisiert sich über die gebundenen Listener trotzdem).
- Prüfliste Design System §10: nur Tokens, vorhandene Bausteine (E-12, E-22, E-23), Hell/Dunkel und 360px geprüft, Texte nach §9.

## Nächste Schritte (je eigene Freigabe)

1. ~~Umsetzung in `index.html` (DEV, `develop`)~~ – erledigt 21.12.2026.
2. ~~DEV-Praxistest mit einem neuen Testverein~~ – bestanden 21.12.2026 (IR).
3. PROD mit eigenem Release-Plan (2a vor 2b). Wirkt in PROD erst, wenn Paket 3 den ersten Verein überführt.
