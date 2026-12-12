# E22 – Benachrichtigungen: Technisches Konzept (Entwurf)

- **Stand:** 12.12.2026
- **Status:** Entwurf, nur aus dem Repository abgeleitet (Migrationen in `supabase/migrations/`, Frontend `index.html`). **Noch nicht gegen die Datenbank geprüft.** Offene Prüfpunkte siehe Abschnitt 9.
- **Fachliche Grundlage:** `docs/E22_BENACHRICHTIGUNGEN_SPEZIFIKATION.md`
- **Grenzen:** Dieses Dokument genehmigt keine SQL-Ausführung, Migration, Supabase-Änderung, Codeänderung und keine Änderung an PROD oder `main`.

## 1. Befund aus dem Repository

- **Basistabellen nicht im Repo:** `trainings`, `matchdays`, `matchday_players`, `players`, `team_members`, `team_member_roles`, `club_members`, `training_behavior_events` und die Helfer `is_team_member`, `has_selected_team_context`, `is_team_admin`, `is_club_admin`, `is_super_admin` stammen aus der Zeit vor den versionierten Migrationen. Spalten, Trigger, Policies und Rollenwerte müssen deshalb in DEV gelesen werden (Arbeitsregel: keine Definitionen aus dem Gedächtnis).
- **Direkte Tabellenschreibzugriffe im Frontend:** Trainings (`status`, `training_date`, …), Spieltage, Kader (`matchday_players` per Insert/Delete/Upsert) und Spieler (`active`) werden direkt per `insert/update/delete` geschrieben, nicht über RPCs. Sperren, Ereignisse und Vormerkungen laufen über RPCs (`award_training_behavior_event`, `assign_next_suspension_matchday`, `create_matchday_nomination_reminder` …).
- **Audit-Tabellen** (`training_behavior_event_audit`, `training_suspension_audit`, `matchday_nomination_reminder_audit` …) decken nur Sperren, Ereignisse und Vormerkungen ab, nicht Trainings, Spieltage, Kader, Spieler oder Rollen. Sie reichen als alleinige Quelle nicht aus.
- **Kein `pg_cron`** im Repository erkennbar.
- **Rollenwerte uneinheitlich im Repo:** sowohl `('team_admin','trainer')` als auch `('trainer','admin')` kommen vor. Muss in DEV geklärt werden.

## 2. Grundsatzentscheidung: Wie entstehen Benachrichtigungen?

**Empfehlung: Datenbank-Trigger.** An den betroffenen Tabellen erzeugen `AFTER`-Trigger die Benachrichtigungen über eine zentrale `SECURITY DEFINER`-Funktion.

| Variante | Bewertung |
|---|---|
| **A · Trigger in der Datenbank** (empfohlen) | Zuverlässig: jede Änderung wird erfasst, egal von welcher Stelle der App. Nicht fälschbar, weil Benutzer selbst keine Benachrichtigungen schreiben dürfen. Keine Änderung an bestehenden Speicherwegen im Frontend nötig. |
| B · Frontend ruft nach jeder Aktion eine RPC auf | Vergessene Aufrufe oder Abbrüche führen zu fehlenden Meldungen; Meldungen wären fälschbar. Nicht empfohlen. |
| C · Nur aus Audit-Tabellen ableiten | Deckt nur einen Teil der Ereignisse ab (siehe 1). Nicht ausreichend. |

## 3. Datenmodell

Eine Tabelle, **eine Zeile je Empfänger** (Teams haben wenige Verantwortliche; das vereinfacht Lesestatus, Zusammenfassen nach R3, RLS und Löschen).

`public.user_notifications`

| Spalte | Typ | Zweck |
|---|---|---|
| `id` | uuid PK | |
| `recipient_id` | uuid → `auth.users` (on delete cascade) | Empfänger; Kontolöschung löscht mit |
| `club_id` | uuid | Verein zum Zeitpunkt des Ereignisses |
| `team_id` | uuid, null bei reinen Personen-/Vereinsereignissen | **Mannschaft zum Zeitpunkt des Ereignisses** (Snapshot, kein Nachschlagen über `players.team_id`) |
| `event_type` | text, Check-Liste | z. B. `training_cancelled`, `training_rescheduled`, `training_done`, `matchday_created`, `matchday_cancelled`, `matchday_rescheduled`, `matchday_done`, `squad_changed`, `player_suspended`, `player_joined`, `player_left`, `member_joined`, `role_changed`, `nomination_reminder_created`, `nomination_reminder_cancelled`, `behavior_events_recorded` |
| `target_type`, `target_id` | text, uuid | Ziel für den Link (Training, Spieltag, Spieler, Mitglied) |
| `group_key` | text | Schlüssel für R3/R4 (z. B. `squad_changed:<matchday_id>`, Serie) |
| `actor_id` | uuid, on delete set null | Auslöser |
| `actor_name` | text | Snapshot des Anzeigenamens (bleibt lesbar, auch wenn das Konto später fehlt) |
| `params` | jsonb | Nur Anzeigedaten: Datum/Uhrzeit, Anzahl, Spielername-Snapshot, Rolle. **Niemals Begründungen oder Notizen.** |
| `created_at`, `updated_at` | timestamptz | `updated_at` steuert die Sortierung („rückt nach oben“ bei R3) |
| `read_at` | timestamptz, null = ungelesen | |

- **Indizes:** `(recipient_id, read_at, updated_at desc)`; eindeutiger Teilindex `(recipient_id, group_key) where read_at is null` für das Zusammenfassen nach R3.
- **Text wird im Frontend aus `event_type` + `params` gebaut.** So bleiben Formulierungen änderbar und die Datenbank enthält keinen Fließtext.

## 4. Zentrale Funktion und Trigger

`private.e22_notify(event_type, club_id, team_id, target_type, target_id, group_key, params)` (SECURITY DEFINER, fester `search_path`, für `authenticated` nicht direkt aufrufbar):

1. Auslöser = `auth.uid()`. **Ist `auth.uid()` leer** (Service-Rolle, Edge Function, Backup-Wiederherstellung, Wartungs-SQL), wird nichts erzeugt (**R7**). Zusätzlich respektiert die Funktion eine Transaktions-Einstellung `kadassist.suppress_notifications = on` für Systemvorgänge, die mit Benutzerkonto laufen (z. B. Saisonabschluss).
2. Empfänger ermitteln (Abschnitt 5) und den Auslöser entfernen (**R1**).
3. Je Empfänger: Gibt es eine ungelesene Zeile mit gleichem `group_key`, wird sie aktualisiert (`params`, `actor_id/actor_name`, `updated_at`) (**R2/R3/R4**); sonst wird eine neue Zeile angelegt.

| # | Ereignis | Quelle (Trigger) | Hinweise |
|---|---|---|---|
| 1 | Training abgesagt | `trainings` UPDATE `status` → `cancelled` | R5: nicht, wenn das Training in der Vergangenheit liegt |
| 2 | Training verschoben | `trainings` UPDATE `training_date`/`start_time` geändert | R5 wie 1; Serienänderungen über `group_key` je Serie zusammenfassen (R4) |
| 12 | Training durchgeführt | `trainings` UPDATE `status` → `done` | auch für vergangene Trainings; Anwesenheitszahl aus `attendance` |
| 3 | Spieltag angelegt | `matchdays` INSERT | |
| 4 | Spieltag abgesagt/verschoben | `matchdays` UPDATE `status`/`match_date`/Uhrzeit | R5 |
| 14 | Spieltag durchgeführt | `matchdays` UPDATE `status` → `done` | |
| 5 | Kader geändert | `matchday_players` INSERT/DELETE (Statement-Trigger) | Nur Nominierung; `played`/`goalkeeper`-Updates lösen nichts aus. Anzahl = aktuelle Kadergröße. `group_key` je Spieltag → viele Zeilenänderungen ergeben eine Meldung |
| 6 | Spieler gesperrt | `training_suspensions` INSERT | R6: spätere Neuzuordnungen (UPDATE) lösen nichts aus |
| 7 | Spieler aufgenommen/ausgeschieden | `players` INSERT, UPDATE `active`, DELETE | |
| 8 | Neues Mitglied | `team_member_roles` INSERT bei neuer Teamzugehörigkeit | Zeitpunkt der Einladungsannahme in DEV prüfen |
| 9 | Eigene Rolle geändert | `team_member_roles` / `club_members` Rollenänderung | Empfänger = betroffene Person |
| 10 | Vormerkung angelegt/zurückgenommen | `matchday_nomination_reminders` INSERT bzw. UPDATE auf zurückgenommen | R6: „erfüllt“ löst nichts aus |
| 15 | Ereignisse erfasst | `training_behavior_events` INSERT | `group_key` je Training → Sammelmeldung mit Zählung nach Art |

Die genauen Spalten- und Statuswerte werden vor dem SQL-Entwurf in DEV gelesen.

## 5. Empfänger

- **Team-Verantwortliche:** alle Benutzer mit Rolle Trainer oder Mannschaftsadmin in `team_member_roles` der betroffenen Mannschaft zum Ereigniszeitpunkt.
- **Ereignis 8:** zusätzlich der einladende Vereinsadmin (Quelle in DEV klären).
- **Ereignis 9:** nur die betroffene Person, auch wenn sie Vereinsadmin oder Superadmin ist.
- **Superadmin im gewählten Mannschaftskontext** ist kein Empfänger von Mannschaftsereignissen (kein Mitglied, neutral).

## 6. Berechtigungen (RLS)

- `revoke all` für `anon`/`authenticated`; nur `select` für `authenticated`.
- **SELECT-Policy:** `recipient_id = auth.uid()` **und** (Ereignis ohne Mannschaft **oder** der Empfänger hat aktuell noch eine Rolle in `team_id`). Damit sind Meldungen nach Rollen- oder Mannschaftsverlust **sofort** unsichtbar (AK-09), auch bevor sie gelöscht sind.
- **Kein direktes INSERT/UPDATE/DELETE.** Lesestatus nur über RPCs:
  - `mark_notifications_read(p_ids uuid[])`: setzt `read_at` nur für eigene Zeilen.
  - `mark_all_notifications_read()`.
- Zähler: `select count(*) … where read_at is null` über RLS (oder RPC `get_unread_notification_count()`).

## 7. Aufbewahrung und Löschen

- Funktion `private.e22_purge_notifications()`: löscht gelesene Zeilen 30 Tage nach `read_at`, ungelesene 90 Tage nach `created_at` und Zeilen, deren Empfänger keine Rolle mehr in `team_id` hat. Datensparsames Protokoll (Laufzeit, Anzahl).
- **Ausführung:** täglich per `pg_cron`, falls in Supabase verfügbar und freigegeben. Rückfallebene: Aufruf beim Laden der Liste (nur eigene Zeilen) plus manueller Lauf; dann ist die Frist nicht garantiert und D07 entsprechend zu beschreiben.
- Zusätzlich sofortiges Löschen per Trigger, wenn eine Teamrolle entfernt wird.
- Kontolöschung: `on delete cascade` über `recipient_id`.
- **Backup/Restore:** Benachrichtigungen werden **nicht** gesichert und nicht wiederhergestellt (flüchtige Hinweise, D07-Zweck). Die Backup-Inventarliste ist entsprechend zu ergänzen.

## 8. Frontend (eigenes Paket, nach Abstimmung mit dem Design-System-Chat)

- Glocke und Zähler im Kopfbereich gemäß High-Fidelity-Entwurf; Liste als eigene Ansicht.
- Laden beim App-Start, bei `visibilitychange` (zurück in die App) und beim Öffnen der Liste; keine Echtzeit.
- Antippen: `mark_notifications_read`, dann Navigation zum Ziel; fehlt das Ziel, Toast „Dieser Eintrag ist nicht mehr vorhanden“.

## 9. Offene Prüfpunkte (lesend in DEV, jeweils nach Freigabe)

1. Spalten, Statuswerte, bestehende Trigger und Policies von `trainings`, `matchdays`, `matchday_players`, `players`, `attendance`, `training_behavior_events`, `training_suspensions`, `matchday_nomination_reminders`.
2. `team_members`, `team_member_roles`, `club_members`: Spalten und tatsächliche Rollenwerte (`team_admin` oder `admin`).
3. Definitionen von `is_team_member`, `has_selected_team_context`, `is_team_admin`, `is_super_admin`.
4. Wann bei einer Einladung die Teamrolle entsteht (Ereignis 8) und wer als Einladender erkennbar ist.
5. Wie Trainingsserien gespeichert und abgesagt werden (R4).
6. Ob `pg_cron` verfügbar ist.
7. Welche Systemvorgänge mit Benutzerkonto laufen (Saisonabschluss, Restore-RPCs), damit R7 sicher greift.
8. Wo ein Anzeigename des Auslösers liegt (`profiles`).

## 10. Vorgeschlagene Umsetzungspakete (je eigene Freigabe)

| Paket | Inhalt |
|---|---|
| P1 | Tabelle, RLS, Lese-/Markier-RPCs, zentrale `e22_notify`-Funktion (DEV-Migration + Rollback) |
| P2 | Trigger Trainings und Spieltage (1–4, 12, 14) |
| P3 | Trigger Kader, Vormerkung, Sperre, Ereignisse (5, 6, 10, 15) |
| P4 | Trigger Spieler, Mitglieder, Rollen (7–9) |
| P5 | Löschprozess (Aufbewahrung) |
| P6 | Frontend: Glocke, Liste, Lesestatus (nach Design-System-Eintrag) |
| P7 | DEV-Praxistest iPhone gegen AK-01 bis AK-19 |
