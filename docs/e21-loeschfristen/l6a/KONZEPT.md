# E21 / D07 – Paket L6a: Spielerfotos und Notizen löschen (Konzept)

- **Stand:** 21.12.2026
- **Status:** Konzept **entschieden am 21.12.2026** („Ja“): L6a-F1 bis L6a-F6 wie vorgeschlagen; **L6a-F7 (Start des Fotolaufs) = A, GitHub-Ablauf** („Ich folge deiner Empfehlung“). Entwurf mit Tests: `README.md`.
- **Grundlage:** D07 Zeilen „Spielerfotos und Profilbilder“ (30 Tage nach Ausscheiden) und „Spieler- und Trainer-Notizen“ (12 Monate nach letzter relevanter Aktualisierung, spätestens 30 Tage nach Ausscheiden); T01 (private Bildspeicherung), T03 (Deaktivieren = Ausscheiden), T05 (keine Rückkehr durch Wiederherstellung); Zusatzregel 9 (Mannschaftswechsel ist kein Ausscheiden). Fristdaten aus L1: `e21_private.player_retention.deactivated_at` und `notes_updated_at`. Bausteine aus L2/L4: Trockenlauf (`foto_30t_nach_ausscheiden`, `notiz_faellig`), Sperren, echter Lauf nur mit freigegebenen Zahlen.
- **Reihenfolge:** vor L5 (Entscheidung L5-F0, 21.12.2026).

## 1. Was L6a löschen soll

| Kategorie | Was | Fällig, wenn |
|---|---|---|
| `foto_30t_nach_ausscheiden` | Spielerfoto: Datei im privaten Bucket `player-photos` **und** Verweis `players.photo_path`; Altspalte `players.photo_data` (in PROD laut T01 leer) | Spieler seit mehr als 30 Tagen inaktiv (`deactivated_at`), keine Sperre |
| `notiz_faellig` | Inhalt von `players.notes` (Feld wird geleert, der Spieler bleibt) | Spieler seit mehr als 30 Tagen inaktiv **oder** Notiz seit mehr als 12 Monaten unverändert (`notes_updated_at`), keine Sperre |
| `foto_verwaist` (neu) | Bilddateien in `player-photos`, auf die kein Spieler mehr verweist (L0: 2 in DEV) | älter als 30 Tage (Schutz vor gerade hochgeladenen Bildern) |

**Nicht in L6a:**
- Profilbilder von Konten (`profile-avatars`) gehören zum Konto → **L7**.
- Freitexte an Terminen (`trainings.note`, `matchdays.notes`) und Begründungen in der Historie gehen mit dem ganzen Termin bzw. Eintrag → **L5** (L5-F1).
- Spieler-Stammdaten (3 Kalenderjahre) → **L6b**.

## 2. Was die Umsetzung schwierig macht

1. **Dateien löschen.** Ein Foto besteht aus Datei und Verweis. Supabase erlaubt das Löschen von Dateien nur über die Speicher-Schnittstelle, nicht zuverlässig per SQL (in DEV zu prüfen). Dafür braucht L6a wahrscheinlich eine kleine **Edge Function**, die nur das System aufrufen kann: Datei löschen, danach Verweis leeren. Reihenfolge nach L6a-F3: erst die Datei, dann der Verweis. **Korrektur 21.12.2026:** Die frühere Formulierung („nie ein Verweis ohne Datei“) passte nicht zu L6a-F3. Richtig ist: Schlägt das Löschen einer Datei fehl, bleibt der Verweis stehen und der Spieler bleibt fällig. Schlägt erst das Leeren der Verweise fehl, bleibt kurz ein Verweis ohne Datei; der nächste Lauf erfasst den Spieler erneut und leert ihn.
2. **Wiederherstellung (T05).** Die Wiederherstellung schlägt eine Änderung nur vor, wenn die Zeile in der Sicherung **nachweislich neuer** ist (`updated_at`, Regel „neuer gewinnt“). Deshalb muss beim Leeren einer Notiz auch `players.updated_at` auf „jetzt“ gesetzt werden. Dann ist die Sicherung immer älter und bringt die Notiz nicht zurück. Fotos stehen nicht in der Liste der wiederherstellbaren Felder (laut `src/backup/*`); das ist in DEV zu bestätigen.
3. **Mannschaftswechsel.** Der durch Wechsel inaktive alte Eintrag hat absichtlich kein „inaktiv seit“ (L1, Zusatzregel 9). Ob sein Foto beim Wechsel verschoben wird (`e24-move-player-photo`) oder als Kopie bleibt, ist in DEV zu lesen. Bleibt eine Kopie, braucht sie eine Regel.
4. **Reaktivierung.** Wird ein Spieler innerhalb von 30 Tagen wieder aktiv, entfällt die Frist (L1 entfernt das Datum). Nach dem Löschen ist das Foto aber endgültig weg. Das ist gewollt und muss in der App nicht angezeigt werden.

## 3. Vorschlag

1. **Eine Löschfunktion in der Datenbank** `e21_private.retention_run_l6a(p_live, p_expected)` wie L4: Trockenlauf, echter Lauf nur mit genau den freigegebenen Zahlen. Sie leert fällige Notizen (mit `updated_at = jetzt`) und liefert die Liste fälliger Fotos.
2. **Fotos über eine Edge Function** `e21-retention-photos`, nur mit Systemschlüssel aufrufbar: holt die Liste, löscht die Dateien über die Speicher-Schnittstelle, leert danach die Verweise und schreibt die Anzahl ins Protokoll. Keine Namen, keine Dateipfade im Protokoll.
3. **Sperren gelten** (Spieler oder Mannschaft, wie in L2).
4. **Kein Zeitplan.** Läufe nur einzeln auf Freigabe; ein Zeitplan später gesondert.
5. **Keine sichtbare Änderung in der App**, außer dass Foto bzw. Notiz eines ausgeschiedenen Spielers nach der Frist fehlen.
6. **DEV-Praxistest:** In einer Test-Mannschaft (nicht G-Junioren) einen Test-Spieler mit Foto und Notiz deaktivieren, nach Freigabe sein „inaktiv seit“ um 31 Tage zurückstellen, Trockenlauf, Lauf, Kontrolle in der App; zusätzlich eine Sicherung von vorher in der Vorschau prüfen (Notiz darf nicht als Änderung vorgeschlagen werden).

## 4. Fragen an Dich (Entscheidung nötig)

| Nr. | Frage | Mein Vorschlag |
|---|---|---|
| L6a-F1 | Zählt als „Notiz“ in L6a nur die **Spielernotiz** (`players.notes`)? Freitexte an Terminen folgen mit L5. | Ja |
| L6a-F2 | Eine fällige Notiz wird **geleert**, der Spieler bleibt? | Ja |
| L6a-F3 | Fotos über eine **eigene Edge Function** löschen (Datei zuerst, dann Verweis)? | Ja |
| L6a-F4 | **Verwaiste Bilddateien** ohne Verweis nach 30 Tagen mit aufräumen? | Ja |
| L6a-F5 | Beim Leeren einer Notiz `updated_at` auf „jetzt“ setzen, damit keine Sicherung sie zurückbringt? | Ja |
| L6a-F6 | Läufe zunächst nur **auf Freigabe**, kein Zeitplan? | Ja; Zeitplan für alle Pakete später gemeinsam |

## 5. Juristisch zu prüfen

- Ob „12 Monate ab letzter Änderung“ für Notizen ausreicht, wenn die Notiz sensible Inhalte hat (D07 Hinweis: sensible Inhalte vermeiden).
- Ob Fotos in alten Sicherungsdateien auf Geräten (außerhalb von KadAssist) ausreichend durch Zusatzregel 7 (Information der Nutzer) abgedeckt sind.

## 6. Nächste Schritte nach Deiner Entscheidung

1. **DEV lesen (eigene Freigabe):** Anzahl fälliger und verwaister Fotos, ob `storage.objects` per SQL gelöscht werden darf, was beim Mannschaftswechsel mit dem Foto passiert, Trigger auf `players` (z. B. `updated_at`), Rechte der vorhandenen Edge Functions auf den Bucket.
2. Entwurf mit Rückweg und isolierten Tests (Datenbank lokal/CI, Edge Function mit Deno), dann DEV, Praxistest, PROD-Release.

## 7. Ergebnis DEV-Lesen 21.12.2026 (DB-READ-2026-12-21-01)

| Frage | Befund DEV | Folge |
|---|---|---|
| Fotos / fällig | 2 Spieler mit Foto (Altspalte 0); fällige Fotos 0, fällige Notizen 0 | Praxistest braucht einen Test-Spieler (§3 Nr. 6) |
| Mannschaftswechsel | 2 durch Wechsel inaktive Einträge, keiner mit Foto; kein Foto von zwei Spielern geteilt | Das Foto wandert mit (E24); §2 Nr. 3 erledigt |
| Verwaiste Dateien | 2 Dateien, alle mit Verweis; keine Verweise ohne Datei | `foto_verwaist` derzeit 0 (die 2 aus L0 sind inzwischen zugeordnet oder entfernt) |
| Direkt per SQL löschen? | Recht vorhanden, aber Supabase-Schutz `protect_objects_delete` | **Edge Function nötig** (L6a-F3 bestätigt) |
| Automatik auf `players` | `players_updated_at` setzt das Änderungsdatum; E22 meldet nur Änderungen von „aktiv“ | L6a-F5 wird durch die vorhandene Automatik erfüllt (im Test bestätigen); keine Meldung beim Leeren |
| Selbst aufrufen? | `pg_net` fehlt, `pg_cron` vorhanden | Die Edge Function muss von außen gestartet werden (offene Frage L6a-F7) |

**L6a-F7 – Wer startet den Fotolauf? Entschieden 21.12.2026: A, GitHub-Ablauf** „E21 Fotolauf“ (`.github/workflows/e21-retention-photos.yml`), nur von Hand nach Freigabe; geheimer Schlüssel als GitHub-Secret und Supabase-Secret, nie im Chat. Verworfen: B (`pg_net` einschalten), C (Knopf in der App).
