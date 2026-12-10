# KADAssist – Hinweise für Claude

## Oberfläche: Design System ist verbindlich
- Vor jeder Änderung an der Oberfläche (`index.html`, CSS, Markup, Texte) **`docs/design-system/DESIGN_SYSTEM.md` lesen** und danach arbeiten.
- Nur Tokens aus `docs/design-system/tokens/tokens.css`: keine neuen Hex-Werte, kein `!important`, keine Inline-Farben oder -Größen.
- Vorhandene Komponenten nutzen. Fehlt eine, erst einen Vorschlag `E-xx` mit Vorher/Nachher-Bildern machen (`docs/design-system/mockup/`) und freigeben lassen, dann in `ENTSCHEIDUNGEN.md` eintragen.
- Dark-Regeln nur als `html[data-theme="dark"]` (das Attribut ist immer `light` oder `dark`).
- Prüfliste aus `DESIGN_SYSTEM.md` §10 vor jedem Commit. Stand des Umbaus: Status in `docs/design-system/ENTSCHEIDUNGEN.md`.
- Texte: Du-Form, einfache Sprache, keine Technikbegriffe für normale Nutzer (§9).

## Arbeitsregeln
- Nur auf Branch `develop` arbeiten, immer zuerst DEV. PROD nur nach ausdrücklicher Freigabe.
- Keine SQL- oder PROD-Änderung, kein Restore und kein Löschen ohne ausdrückliche Freigabe. Auch lesende Datenbankabfragen erst nach Freigabe.
- Keine Passwörter oder Schlüssel in Chat, Git oder Logs.
- Jede Supabase-Änderung in `SUPABASE_CHANGELOG.md` bzw. `DB_MIGRATION_LOG.md` dokumentieren.
- Mit dem Product Owner auf Deutsch, einfach und mit „Du“ schreiben.
