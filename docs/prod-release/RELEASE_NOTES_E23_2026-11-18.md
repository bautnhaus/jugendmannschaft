# KADAssist – Release Notes E23: Nominierungsvormerkung

**Release-Status:** veröffentlicht – in PROD seit 18.11.2026 (Deploy-Commit `f4a84b7`)  
**Ziel:** PROD  
**Feature:** E23 – Nominierung für einen kommenden Spieltag vormerken

## Neu in KADAssist

Trainer können Spieler, die an einem Spieltag verfügbar waren, aber aufgrund der Kadergröße nicht berücksichtigt werden konnten, für einen späteren Spieltag vormerken.

- Offene Vormerkungen werden auf dem Ausgangsspieltag sichtbar angezeigt.
- Am späteren Zielspieltag werden vorgemerkte Spieler bei einer ausdrücklichen Neuberechnung der Kaderempfehlung priorisiert.
- Die konfigurierte Kadergröße bleibt unverändert; Vormerkungen erzeugen keine zusätzlichen Plätze.
- Eine tatsächliche Nominierung für einen späteren Spieltag erfüllt die Vormerkung automatisch.
- Wird die erfüllende Nominierung wieder entfernt, wird die Vormerkung erneut geöffnet, sofern keine andere spätere Nominierung besteht.
- Vormerkungen können mit verpflichtender Begründung zurückgenommen werden.
- Statusänderungen bleiben in einer unveränderlichen Audit-Historie nachvollziehbar.
- Sperr-/Ausnahmehinweise und Nominierungsvormerkungen können gleichzeitig angezeigt werden.

## Darstellung und Bedienung

- Vormerkungskennzeichnung mit Unterstützung aller vier Theme-Kombinationen (System-Hell/Dunkel und manuell Hell/Dunkel).
- Dialogdarstellung auf dem iPhone geprüft.
- Anzeige beim Wechsel zwischen Spieltagen geprüft.
- Vollständige Abnahme in DEV (zuletzt 12.12.2026) und Sichtprüfung in PROD (12.12.2026).

## Hinweise

- Die Vormerkung ist keine automatische Nominierung.
- Die Kaderempfehlung des Ausgangsspieltags wird durch das Erstellen einer Vormerkung nicht verändert.
- Die allgemeine Überarbeitung von App-Backup/Restore ist nicht Bestandteil dieses Releases und wird separat behandelt.

## Veröffentlichung

- **Datenbank PROD:** sechs Migrationen am 18.11.2026 ausgeführt, Preflight bestanden.
- **Frontend PROD:** Deploy am 18.11.2026 (GitHub „Deploy PROD“, Run `44300010235`, Commit `f4a84b7`).
- **PROD-Sichtprüfung:** 12.12.2026 bestanden.

Diese Release Notes sind final (Stand 12.12.2026).
