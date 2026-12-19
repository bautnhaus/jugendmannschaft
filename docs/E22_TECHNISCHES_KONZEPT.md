# E22 – Benachrichtigungen: Technisches Konzept (Entwurf)

- **Stand:** 12.12.2026
- **Status:** Entwurf. Aus dem Repository abgeleitet und am 12.12.2026 durch eine **lesende** Strukturprüfung in Supabase DEV (`pzazqvvoruqnqhcorbwx`) ergänzt (Abfragen A0–A7: Tabellen, Spalten, Check-Constraints, Trigger, Policies, Funktionsdefinitionen, Erweiterungen; keine personenbezogenen Daten, keine Änderung). Ergebnisse in Abschnitt 1a.
- **Fachliche Grundlage:** `docs/E22_BENACHRICHTIGUNGEN_SPEZIFIKATION.md`
- **Grenzen:** Dieses Dokument genehmigt keine SQL-Ausführung, Migration, Supabase-Änderung, Codeänderung und keine Änderung an PROD oder `main`.

## 1. Befund aus dem Repository

- **Basistabellen nicht im Repo:** `trainings`, `matchdays`, `matchday_players`, `players`, `team_members`, `team_member_roles`, `club_members`, `training_behavior_events` und die Helfer `is_team_member`, `has_selected_team_context`, `is_team_admin`, `is_club_admin`, `is_super_admin` stammen aus der Zeit vor den versionierten Migrationen. Spalten, Trigger, Policies und Rollenwerte müssen deshalb in DEV gelesen werden (Arbeitsregel: keine Definitionen aus dem Gedächtnis).
- **Direkte Tabellenschreibzugriffe im Frontend:** Trainings (`status`, `training_date`, …), Spieltage, Kader (`matchday_players` per Insert/Delete/Upsert) und Spieler (`active`) werden direkt per `insert/update/delete` geschrieben, nicht über RPCs. Sperren, Ereignisse und Vormerkungen laufen über RPCs (`award_training_behavior_event`, `assign_next_suspension_matchday`, `create_matchday_nomination_reminder` …).
- **Audit-Tabellen** (`training_behavior_event_audit`, `training_suspension_audit`, `matchday_nomination_reminder_audit` …) decken nur Sperren, Ereignisse und Vormerkungen ab, nicht Trainings, Spieltage, Kader, Spieler oder Rollen. Sie reichen als alleinige Quelle nicht aus.
- **Kein `pg_cron`** im Repository erkennbar.
- **Rollenwerte uneinheitlich im Repo:** sowohl `('team_admin','trainer')` als auch `('trainer','admin')` kommen vor. Muss in DEV geklärt werden.

## 1a. Ergebnis der lesenden DEV-Prüfung (12.12.2026)

| Prüfpunkt | Ergebnis | Folge für E22 |
|---|---|---|
| Rollenwerte | `team_member_roles.role` ∈ {`trainer`, `admin`} (Mannschaftsadmin = `admin`). Vereinsadmin über `club_member_roles.role = 'club_admin'`, Superadmin über `global_user_roles.role = 'super_admin'`. | Team-Verantwortliche = alle Zeilen in `team_member_roles` der Mannschaft. |
| Statuswerte | `trainings.status` und `matchdays.status` ∈ {`planned`, `done`, `cancelled`}; Zeit: `trainings.start_time`, `matchdays.kickoff_time`; Datum `training_date` / `match_date`. `training_behavior_events.event_type` ∈ {`yellow_card`, `red_card`, `positive_star`}, Storno über `status = 'voided'`. `training_suspensions.status` ∈ {`open`, `served`, `expired`, `voided`}. Vormerkung `status` ∈ {`pending`, `fulfilled`, `cancelled`}. | Trigger-Bedingungen gemäß Abschnitt 4 sind umsetzbar. |
| Kader | Nominierung = Zeile in `matchday_players`; Updates betreffen `played`, `goalkeeper`, `team_number`, `available`. Bestehende Trigger (Sperrprüfung, Vormerkung erfüllen/wieder öffnen, Frühausgleich) bleiben unberührt. | Ereignis 5 nur bei INSERT/DELETE, als Statement-Trigger. |
| Spieler | `players.team_id` kann nicht geändert werden (`prevent_player_team_change`); `active` ist geschützt (`protect_player_active_status`). | Mannschafts-Snapshot bleibt trotzdem nötig (späterer Spielerwechsel). |
| Einladung (Ereignis 8) | `admin_complete_member_invitation` legt `club_members`, `team_members` und `team_member_roles` **bereits beim Einladen** an, mit der einladenden Person als `auth.uid()`. Ein eigener Zeitpunkt „Einladung angenommen“ existiert in der Datenbank nicht. | Ereignis 8 entsteht beim Hinzufügen/Einladen. **Fachliche Entscheidung nötig** (siehe Abschnitt 9). |
| Rollen (Ereignis 9) | Teamrollen über `admin_add_team_role` / `admin_remove_team_role` (Einträge in `team_member_roles`, bereits protokolliert in `team_role_change_log`); Vereinsadmin über `admin_set_club_member_role` (`club_member_roles`). Eigene Rollen können nicht selbst geändert werden. | Trigger an `team_member_roles` und `club_member_roles`. |
| Wiederherstellung (R7) | Restore-Funktionen laufen als `service_role`, setzen aber `request.jwt.claim.sub` auf den auslösenden Benutzer. `auth.uid()` ist dabei **nicht leer**. | R7 wird über die JWT-Rolle erkannt: kein Eintrag, wenn `service_role`. Die Prüfung „`auth.uid()` leer“ allein reicht nicht. |
| Saisonabschluss | `close_team_season` ändert nur Sperren (`expired`) und Saisonstatus. | Löst keine E22-Ereignisse aus; kein Unterdrücken nötig. |
| Profile | Anzeigename in `profiles.display_name`. | Quelle für `actor_name`. |
| `pg_cron` | in DEV **verfügbar, aber nicht installiert** (Version 1.6.4). | Installation wäre eine Supabase-Änderung und braucht eine eigene Freigabe (Paket P5). |
| Altpfad Backup-Import | `index.html` enthält noch Code, der `matchday_players` aus einem Backup per Insert schreibt. Ob er erreichbar ist, wird vor P3 geprüft. | Falls erreichbar: würde Kader-Meldungen erzeugen. |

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

`e22_private.notify(event_type, club_id, team_id, target_type, target_id, group_key, params, recipients, force)` (SECURITY DEFINER, fester `search_path`, eigenes Schema `e22_private`, für `authenticated` nicht aufrufbar; siehe P1-Migration):

1. Auslöser = `auth.uid()`. **Es wird nichts erzeugt (R7), wenn** `auth.uid()` leer ist **oder** die JWT-Rolle `service_role` ist (Backup-Wiederherstellung, Edge Functions, Wartungs-SQL). Außerdem erzeugt sie nichts (**R6**), solange die Transaktions-Einstellung `kadassist.suppress_notifications = on` gesetzt ist **oder** ein Mannschaftswechsel aus E24 läuft (`public.e24_transfer_in_progress()`; fehlt die Funktion, wird die Prüfung übersprungen). Nur `force = true` hebt R6 auf, nicht R7 – genutzt ausschließlich für Ereignis 16.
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
| 8 | Neues Mitglied | `team_member_roles` INSERT bei neuer Teamzugehörigkeit | entsteht beim Einladen/Hinzufügen (siehe 1a) |
| 9 | Eigene Rolle geändert | `team_member_roles` INSERT/DELETE, `club_member_roles` INSERT/DELETE | Empfänger = betroffene Person |
| 10 | Vormerkung angelegt/zurückgenommen | `matchday_nomination_reminders` INSERT bzw. UPDATE auf zurückgenommen | R6: „erfüllt“ löst nichts aus |
| 15 | Ereignisse erfasst | `training_behavior_events` INSERT | `group_key` je Training → Sammelmeldung mit Zählung nach Art |
| 16 | Mannschaftswechsel (E24) | `player_team_transfers` INSERT (E22-Trigger, `force = true`) | Sammelmeldung je Wechselvorgang und Mannschaft; siehe Abschnitt 4a |

Die genauen Spalten- und Statuswerte werden vor dem SQL-Entwurf in DEV gelesen.

## 4a. Zusammenspiel mit E24 (Mannschaftswechsel)

Stand 16.12.2026: E24 ist in PROD. Die Wechselfunktion `public.e24_transfer_players` bleibt **unverändert**; E22 erledigt E24-Paket 5 vollständig selbst.

- **Folgeschritte bleiben stumm (R6):** Ein Wechsel löst Folgeschritte aus, die sonst E22-Trigger treffen würden: entfernte Nominierungen (Ereignis 5), beendete Vormerkungen (Ereignis 10), Deaktivierung bzw. Anlage des Spielers (Ereignis 7). E24 markiert den laufenden Wechsel in `public.e24_transfer_tx`; `e22_private.notify` fragt `public.e24_transfer_in_progress()` ab und erzeugt während des gesamten Wechsels nichts. Die Abfrage ist dynamisch: Ohne E24 (z. B. leere Testumgebung) wird sie übersprungen.
- **Ereignis 16 entsteht aus dem Wechselprotokoll:** Ein E22-Trigger `AFTER INSERT` auf `public.player_team_transfers` (Paket P4) ruft `notify` mit `force = true` auf – je Zeile, aber mit `group_key` je Vorgang und Mannschaft (`transfer:<batch_id>:<team_id>`). Dadurch ergibt ein Sammelwechsel **eine Meldung je Mannschaft** (R2): abgebende Mannschaft (`from_team_id`) und aufnehmende Mannschaft (`to_team_id`) getrennt. Anzahl und Namen werden aus den Zeilen derselben `batch_id` berechnet; `kind` (`transfer`/`return`) bestimmt den Text.
- **Wiederherstellung:** Ein Restore des Wechselprotokolls läuft als `service_role` → keine Meldung (R7).
- **Backup:** `user_notifications` steht nicht in der Allowlist von `create-backup-package` und wird bewusst weder gesichert noch wiederhergestellt; Vermerk in `docs/AP_BR02_BACKUP_EXPORT_INVENTORY_REVIEW_2026-11-21.md`. Keine Codeänderung.
- **Lokal getestet (16.12.2026, PostgreSQL 16, Nachbau der E24-Markierung):** während Wechsel 0 Meldungen; mit `force` 1; Markierung einer fremden Transaktion stört nicht; ohne E24-Funktion normale Erzeugung.

## 5. Empfänger

- **Team-Verantwortliche:** alle Benutzer mit Rolle Trainer oder Mannschaftsadmin in `team_member_roles` der betroffenen Mannschaft zum Ereigniszeitpunkt.
- **Ereignis 8:** Die einladende Person ist der Auslöser und erhält nach R1 keine Meldung (siehe Abschnitt 9).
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

- Funktion `e22_private.purge_notifications()`: löscht gelesene Zeilen 30 Tage nach `read_at`, ungelesene 90 Tage nach `created_at` und Zeilen, deren Empfänger keine Rolle mehr in `team_id` hat. Datensparsames Protokoll (Laufzeit, Anzahl).
- **Ausführung:** täglich per `pg_cron`, falls in Supabase verfügbar und freigegeben. Rückfallebene: Aufruf beim Laden der Liste (nur eigene Zeilen) plus manueller Lauf; dann ist die Frist nicht garantiert und D07 entsprechend zu beschreiben.
- Zusätzlich sofortiges Löschen per Trigger, wenn eine Teamrolle entfernt wird.
- Kontolöschung: `on delete cascade` über `recipient_id`.
- **Backup/Restore:** Benachrichtigungen werden **nicht** gesichert und nicht wiederhergestellt (flüchtige Hinweise, D07-Zweck). Die Backup-Inventarliste ist entsprechend zu ergänzen.

## 8. Frontend (eigenes Paket, nach Abstimmung mit dem Design-System-Chat)

- Glocke und Zähler im Kopfbereich gemäß High-Fidelity-Entwurf; Liste als eigene Ansicht.
- Laden beim App-Start, bei `visibilitychange` (zurück in die App) und beim Öffnen der Liste; keine Echtzeit.
- Antippen: `mark_notifications_read`, dann Navigation zum Ziel; fehlt das Ziel, Toast „Dieser Eintrag ist nicht mehr vorhanden“.

## 9. Offene Punkte nach der DEV-Prüfung

1. **Ereignis 8 (fachlich):** Da es keinen Zeitpunkt „Einladung angenommen“ gibt, entsteht die Meldung beim Einladen/Hinzufügen. Die einladende Person ist Auslöser und erhält keine Meldung (R1). Bestätigung durch den Product Owner ausstehend.
2. **`pg_cron`:** ~~Installation in DEV gesondert freigeben~~ **in DEV eingeschaltet am 16.12.2026** (DB-MIG-2026-E22-P5B). Für PROD weiterhin gesonderte Freigabe nötig.
3. ~~**Altpfad Backup-Import im Frontend:** Erreichbarkeit vor Paket P3 prüfen.~~ **Erledigt 16.12.2026:** existiert nicht mehr (entfernt mit E24 Paket 4c, Commit `845f4d5`).

## 10. Vorgeschlagene Umsetzungspakete (je eigene Freigabe)

| Paket | Inhalt |
|---|---|
| P1 | Tabelle, RLS, Lese-/Markier-RPCs, zentrale Funktion `e22_private.notify` inkl. E24-Wechselprüfung (DEV-Migration + Rollback) – **in DEV ausgeführt 16.12.2026** (DB-MIG-2026-E22-P1) |
| P2 | Trigger Trainings und Spieltage (1–4, 12, 14) – **in DEV ausgeführt 16.12.2026** (DB-MIG-2026-E22-P2) |
| P3 | Trigger Kader, Vormerkung, Sperre, Ereignisse (5, 6, 10, 15) – **in DEV ausgeführt 16.12.2026** (DB-MIG-2026-E22-P3) |
| P4 | Trigger Spieler, Mitglieder, Rollen (7–9) und Mannschaftswechsel (16, auf `player_team_transfers`) – **in DEV ausgeführt 16.12.2026** (DB-MIG-2026-E22-P4) |
| P4b | Rollen-Meldungen (9) je Vorgang statt Sammelmeldung – **in DEV ausgeführt 16.12.2026** (DB-MIG-2026-E22-P4B) |
| P5 | Löschprozess (Aufbewahrung) – **in DEV ausgeführt 16.12.2026** (DB-MIG-2026-E22-P5; P5b: `pg_cron` und täglicher Lauf, DB-MIG-2026-E22-P5B) |
| P6 | Frontend: Glocke, Liste, Lesestatus (nach Design-System-Eintrag) – **in DEV umgesetzt und auf dem iPhone geprüft 16.12.2026** (Commits `b7ca300`, `b4a07d9`; E-33) |
| P7 | DEV-Praxistest iPhone gegen AK-01 bis AK-19 |
| PROD | **In PROD seit 18.12.2026:** P1–P5 und P4b (R3), P5b mit täglichem Löschlauf (R4), App mit Glocke und Liste (R5). Sichtprüfung R6 bestanden am 19.12.2026. Nachweise: `DB_MIGRATION_LOG.md` (DB-MIG-2026-E22-R3-PROD, DB-MIG-2026-E22-P5B-PROD) und PROD-Release-Plan. |
