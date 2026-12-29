# J-24 – Kann ein von Hand entferntes Foto über eine ältere Sicherungsdatei zurückkommen?

- **Stand:** 29.12.2026
- **Ergebnis:** **Nein.** Die Wiederherstellung schreibt nie ein Spielerfoto – weder in die Datenbank noch in den Dateispeicher. Das gilt für von Hand entfernte Fotos ebenso wie für fristgerecht gelöschte.
- **Methode:** nur Code auf `develop` gelesen und lokal getestet. Keine Datenbankabfrage, nichts in DEV oder PROD geändert.

## Belege im Code

| Stelle | Befund |
|---|---|
| `supabase/functions/ap-br02-restore-preview/restore-row-plan.js` | Felder beim Einfügen eines fehlenden Spielers: `id, name, first_name, last_name, birth_year, preferred_foot, level, notes, active, created_at, updated_at`. Felder beim Aktualisieren: `name, first_name, last_name, birth_year, preferred_foot, level, notes`. **Kein `photo_path`, kein `photo_data`.** |
| `supabase/functions/ap-br02-restore-preview/restore-planner.js` | Unterschiede nur im Foto führen zu „bleibt wie es ist“ (Kommentar Zeile 337). |
| `supabase/functions/ap-br02-restore-apply/index.ts` | „No Storage writes“: Die Ausführung legt keine Dateien im Speicher ab. |
| Datenbank, Ausführungsfunktion (zuletzt `20261215100400_e24_paket_4b2_restore_transfer_history_prod.sql`, Zeile 617) | Erlaubte Spalten für `players` ohne Foto. Selbst ein veränderter Plan könnte kein Foto schreiben. L3 hat diese Funktion nicht geändert. |
| `index.html`, `deletePlayerPhotoFiles` | Beim Entfernen von Hand wird die Datei sofort gelöscht und der Pfad am Spieler geleert. |

## Lokaler Test

`j24_test.ts` (Deno, 3 Prüfungen, alle bestanden am 29.12.2026):

1. Spieler vorhanden, Foto entfernt, Sicherung neuer → Aktualisierung enthält nur den Namen, kein Foto.
2. Spieler vorhanden, nur das Foto unterscheidet sich → nichts zu ändern.
3. Spieler fehlt, Sicherung mit Foto → Spieler wird ohne Foto eingefügt.

Aufruf: `cd docs/e21-rechtstexte/j24-foto-wiederherstellung && deno test -A j24_test.ts`

## Was bleibt

- Die **Sicherungsdatei selbst** enthält weiter die Fotodatei (sie wird beim Erstellen mit eingepackt). Wer die Datei entschlüsselt, kann das Foto sehen oder von Hand neu hochladen. Das ist kein Weg der App, sondern liegt beim Verein (D07 Zusatzregel 7). **Juristisch zu prüfen** bleibt nur, ob die Information darüber genügt (J-24, Rest).
- Nach einer Wiederherstellung ist ein früher entferntes Foto nicht zu sehen; der Trainer müsste es bewusst neu hochladen.
