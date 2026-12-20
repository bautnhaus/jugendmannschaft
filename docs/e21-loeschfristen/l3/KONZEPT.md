# E21 / D07 – Paket L3: Wiederherstellung bringt Gelöschtes nicht zurück (Konzept)

- **Stand:** 20.12.2026
- **Status:** Weg „Überspringen“ freigegeben am 20.12.2026 („Ja“). Umgesetzt als Entwurf, einfacher als hier beschrieben: Filter in der Vorschau + Sicherheitsnetz in der Datenbank, die Ausführungsfunktion bleibt unverändert. Siehe `README.md`.
- **Grundlage:** Entscheidung T05 (`docs/legal/KADASSIST_DATENSCHUTZ_ENTSCHEIDUNGEN.md`), L2 (`e21_private.deleted_records`), Muster E24 Paket 4b-1 (`docs/e24-paket-4b1/README.md`).

## 1. Problem

Eine Sicherung liegt beim Nutzer auf dem Gerät. Die Wiederherstellung ergänzt fehlende Einträge und löscht nie. Ist ein Eintrag nach Ablauf der Frist gelöscht worden, fehlt er in der Datenbank. Eine ältere Sicherung würde ihn deshalb als „fehlt, wird ergänzt“ zurückbringen. Damit wäre die Löschung unterlaufen.

## 2. Was die Wiederherstellung heute schreibt

| Gruppe | Tabellen | Schlüssel |
|---|---|---|
| Kern | `positions`, `players`, `seasons`, `training_series`, `trainings`, `matchdays` | `id` |
| Verknüpfungen | `attendance`, `training_responses`, `matchday_players` | Termin + Spieler |
| Disziplin | `training_behavior_events`, `training_suspensions`, `training_suspension_exceptions`, `matchday_early_suspension_resets`, `matchday_nomination_reminders` (+ Protokolle) | `id` |
| Wechsel (E24) | `player_team_memberships`, `player_team_transfers` | Spieler |

Fotos, Profilbilder und Wappen stellt die Wiederherstellung nicht wieder her. Notizen kommen nur mit einem fehlenden Spieler zurück. Bei vorhandenen Spielern gilt „neuer gewinnt“.

## 3. Vorschlag (Empfehlung)

Das funktioniert wie beim Mannschaftswechsel (4b-1): **Der Eintrag wird übersprungen, die Wiederherstellung läuft weiter.**

1. **Merken beim Löschen (ab L4):** Jeder Löschlauf trägt die Kennung jedes gelöschten Spielers, Trainings, Spieltags und Disziplin-Eintrags in `deleted_records` ein. Für Anwesenheiten, Zu-/Absagen und Nominierungen reicht der übergeordnete Eintrag, also Termin oder Spieler.
2. **Vorschau:** Die Vorschau fragt die Liste ab. Gelöschte Einträge und alles, was an ihnen hängt, werden als „Wird nicht ergänzt“ geplant, mit dem Grund **„Nach Ablauf der Löschfrist gelöscht“**.
   - Dafür gibt es eine neue Lesefunktion. Nur der Server (`service_role`) darf sie aufrufen.
   - Die Liste fließt in den Ziel-Fingerabdruck ein. Ändert sie sich zwischen Vorschau und Ausführung, bricht die Wiederherstellung sauber ab.
3. **Ausführung (Sicherheitsnetz in der Datenbank):**
   - Die Datenbank nimmt das Überspringen nur an, wenn die Kennung wirklich auf der Liste steht.
   - Will ein Plan einen gelöschten Eintrag dennoch einfügen, bricht sie ab. Das schützt auch gegen eine veraltete Vorschau.

**Wirkung für Nutzer:** Ältere Sicherungen bleiben nutzbar. Sie bringen nur die gelöschten Einträge nicht zurück, und die Vorschau sagt das offen.

## 4. Umfang und Reihenfolge

| Teil | Inhalt |
|---|---|
| Datenbank | Lesefunktion für die Vorschau; Ergänzung der Ausführungsfunktion `apply_restore_preview_receipt_v1` (Prüfung „skip nur, wenn auf der Liste“, Abbruch bei „insert“ einer gelöschten Kennung) |
| Edge Function `ap-br02-restore-preview` | Liste lesen, Zeilen als „skip“ planen, Fingerabdruck |
| App | Anzeigetext „Nach Ablauf der Löschfrist gelöscht“ |
| Tests | Deno (Planung, Prüfregeln, Anzeige), PostgreSQL (lokal und CI), alle bestehenden Wiederherstellungs-Tests |

Die Reihenfolge ist wie bei 4b-1: zuerst die Datenbank, dann die Edge Function, dann die App. Weil die Liste bis L4 leer ist, ändert sich in der App bis dahin nichts.

**Praxistest in DEV (Vorschlag, eigene Freigabe):**
1. Der Product Owner erstellt in DEV eine Sicherung.
2. Er löscht in der App ein selbst angelegtes Test-Training. Ich lösche nichts.
3. Nach Freigabe trage ich die Kennung dieses Trainings in DEV in `deleted_records` ein. Das stellt einen echten Löschlauf nach.
4. Der Product Owner öffnet die Vorschau der Wiederherstellung. Erwartet wird: Das Training steht unter „Wird nicht ergänzt“ mit dem Grund „Nach Ablauf der Löschfrist gelöscht“.
5. Danach entferne ich den Test-Eintrag wieder, ebenfalls nach Freigabe.

## 5. Alternative (nicht empfohlen)

**Wiederherstellung ganz ablehnen**, sobald die Sicherung gelöschte Einträge enthält. Das wäre einfacher, weil nur die Datenbank geändert wird. Aber nach dem ersten echten Löschlauf wäre praktisch jede ältere Sicherung unbrauchbar.

## 6. Offene Punkte

- **Juristisch zu prüfen:** Das Gerät des Nutzers enthält weiter gelöschte Daten in seinen Sicherungsdateien. Wir verhindern nur das Zurückspielen. Ein Hinweis in den Datenschutzhinweisen (Strang B) wäre sinnvoll.
- Für L6a (Notizen leeren) muss beim Leeren der Notiz auch `updated_at` gesetzt werden. Sonst könnte „neuer gewinnt“ eine alte Notiz zurückbringen. Das wird bei L6a umgesetzt und getestet.
