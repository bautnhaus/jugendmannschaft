# E04 Paket 2b – App: Termine nach Datum (Entwurf)

- **Status:** Entwurf mit Vorschau am 21.12.2026 freigegeben (Entscheidungen T-11, T-12; Technikkonzept Paket 2, Abschnitt 6.1). **Nicht umgesetzt**, `index.html` unverändert. Umsetzung in DEV und PROD je eigene Freigabe.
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

## Nächste Schritte (je eigene Freigabe)

1. Umsetzung in `index.html` (DEV, `develop`), Prüfliste Design System §10.
2. DEV-Praxistest mit einem **neuen** Testverein, der nur in DEV als überführt markiert wird.
3. PROD mit eigenem Release-Plan (2a vor 2b).
