# AP-BR02 – Datenabdeckung der Kaderempfehlung in Backup und Restore (08.12.2026)

**Art:** Read-only-Analyse von Code und Doku (`index.html`, `supabase/functions/create-backup-package/index.ts`, Restore-V1-Planer, Handoff RS05.48 ff.). Keine Supabase-Abfrage, keine Änderung.
**Anlass:** Nutzer: „Da die Ereignisse einen relevanten Einfluss auf die Kaderempfehlung haben, ist es notwendig, dass diese bei einem Backup auch wiederhergestellt werden können.“

## 1. Eingaben der Kaderempfehlung (Code `index.html`)

Berechnung im Browser (`recommendationScore`, `top16Ranking`):
- Score = 70 % Anwesenheit + 30 % positive Sterne (gewichtet nach besuchten Einheiten) − Gelbkartenabzug; Zeitraum 56 Tage.
- Gleichwertige Spieler (≤ 2 Punkte): weniger tatsächliche Einsätze (`played`), dann Nominierungshistorie, dann Trainings-Aktualität, dann Zufall.
- Offene Sperre schließt aus, gültige Ausnahme hebt das für einen Spieltag auf; Vormerkungen werden vorgezogen; Kadergröße begrenzt die Empfehlung.

## 2. Abgleich

| # | Daten (Tabelle) | Wirkung auf die Empfehlung | Im Backup | Restore V1 schreibt zurück |
|---|---|---|---|---|
| 1 | Spieler inkl. Eintrittsdatum (`players.created_at`) | wer ab wann zählt | ja (Mannschaft & Stammdaten) | **ja** (seit F-RS07-02 mit Originaldatum) |
| 2 | Trainings (Datum, Uhrzeit, Status) | Basis der 70 % | ja (Training) | **ja** |
| 3 | Anwesenheit (`attendance`) | **70 % des Scores** | ja (Training) | **nein** |
| 4 | Ereignisse: Sterne, gelbe/rote Karten inkl. Storno-Status (`training_behavior_events`) | 30 % + Abzug | ja, nur wenn „Sperren & Disziplin“ gewählt | **nein** |
| 5 | Saisons | Ereignisse zählen nur in der aktiven Saison | ja | **ja** |
| 6 | Spieltage | Zeitraum für Fairness | ja | **ja** |
| 7 | Nominierung und Einsatz (`matchday_players`: Auswahl, `played`) | Fairness bei Gleichstand | ja (Spieltage) | **nein** |
| 8 | Sperren, Ausnahmen, vorzeitige Rücksetzungen | Ausschluss / Freigabe | ja (Sperren & Disziplin) | **nein** |
| 9 | Nominierungs-Vormerkungen | Vorrang | ja (Sperren & Disziplin) | **nein** |
| 10 | Kadergröße (`teams.recommended_squad_size`) | Anzahl empfohlener Spieler | ja | **nein** (`teams` außerhalb V1) |
| 11 | Spielarten-Einstellungen der Mannschaft | indirekt: Zuordnung von Sperren | ja (Sperren & Disziplin) | **nein** |
| 12 | Vereinsvorgabe Spielarten (`club_suspension_settings`) | indirekt: Fallback für Sperrzuordnung | **nein** (vereinsweit, bewusst, RS05.54) | nein |
| 13 | Gespeicherte Empfehlungen (`matchday_recommendation_runs/players`) | nur gespeicherte Reihenfolge, neu berechenbar | ja | nein |

**Ergebnis:**
- **Backup:** vollständig für die Kaderempfehlung, sofern die Kategorien „Training“, „Spieltage & Kader“ und **„Sperren & Disziplin“** gewählt werden. Einzige Lücke: die vereinsweite Spielarten-Vorgabe (indirekt, nur Sperrzuordnung).
- **Restore V1:** stellt nur das Gerüst wieder her (Spieler, Trainings, Spieltage, Saisons, Serien, Positionen). Die Daten, aus denen der Score tatsächlich berechnet wird (Nr. 3, 4, 7, 8, 9, 10), werden **nicht** zurückgeschrieben.

## 3. Risiken und Befunde

- **R1 – Wiederhergestelltes Training ohne Anwesenheit verfälscht die Empfehlung.** Wird ein vergangenes, durchgeführtes Training gelöscht und per V1 zurückgeholt, zählt es wieder als relevante Einheit, aber ohne Anwesenheiten (die V1 nicht zurückschreibt). Für alle Spieler sinkt dann die Anwesenheitsquote. Ob Anwesenheiten beim Löschen eines Trainings mitgelöscht werden (Fremdschlüssel mit Kaskade), ist noch per Schema-Lesung zu bestätigen; `deleteTraining` in der App löscht ausdrücklich nur `training_players` und das Training.
- **R2 – Ursache F-RS08-02 eingegrenzt.** `training_behavior_events.training_id` ist laut Paket-01-DDL absichtlich **ohne** Fremdschlüssel (Historien-/Snapshot-Referenz, RS05.48). Ereignisse bleiben beim Löschen eines Trainings daher bewusst erhalten und zählen über `training_date_snapshot` weiter für die Empfehlung. Die Restore-Vorschau behandelt `training_id` jedoch als harte Referenz (`PREVIEW_PARENT_REFS`) und bricht mit `TARGET_FOREIGN_KEY_SCOPE_INVALID` ab. Widerspruch zwischen Datenmodell und Vorschau-Vertrag; Korrektur gehört in die Vorschau (Edge Function), nicht in die Daten.
- **R3 – Gelöschter Spieler verliert seine Ereignisse.** `training_behavior_events.player_id` hat `ON DELETE SET NULL`. Wird ein Spieler gelöscht und per V1 zurückgeholt, bleiben seine Sterne/Karten ohne Spielerbezug (nur Namens-Snapshot) und zählen nicht mehr für ihn.
- Ereignisse dürfen nicht über die Vergabe-RPC und nicht als Einzeltabelle importiert werden (Sperren würden neu ausgelöst bzw. inkonsistent, RS05.48–RS05.52). Sie brauchen einen eigenen, serverseitigen Importvertrag für den gesamten Disziplin-Verbund.

## 4. Vorschlag „Restore V2 – Kaderempfehlung“ (jeweils nur mit Freigabe)

1. **Vorschau korrigieren (F-RS08-02):** `training_id` der Ereignisse als Historienreferenz behandeln (fehlendes Training erlaubt). Edge-Function-Änderung, kein SQL. **Erledigt 08.12.2026** (Version 16, SUPA-2026-007, Commit `2981d10`; alle Verweise ohne Fremdschlüssel aus Abschnitt 5 einbezogen).
2. **Anwesenheit (`attendance`) wiederherstellen:** größter Hebel (70 %), einfache Zuordnungstabelle; nur ergänzen, nie löschen. Behebt R1. SQL-Erweiterung der Apply-RPC. **Erledigt 08.12.2026** zusammen mit Zu-/Absagen (`training_responses`): DB-MIG-2026-APBR02-V2S2, Vorschau Version 17 (SUPA-2026-008). Abweichende aktuelle Werte bleiben erhalten.
3. **Kadergröße** (`teams.recommended_squad_size`) als einzelnes, erlaubtes Feld. **Entschieden 08.12.2026: „Nur anzeigen“.** Ein Backup ist immer älter als der aktuelle Stand, die Kadergröße hat immer einen Wert, und wegen „alles oder nichts“ wäre ein Zurücksetzen nicht abwählbar. Die Vorschau zeigt daher bei Abweichung „Kadergröße: aktuell X, im Backup Y – bleibt X“; es wird nichts geschrieben. Nur App-Änderung (`src/backup/restore-review-model.js`, `index.html`), kein SQL, keine neue Vorschau-Version.
4. **Nominierung/Einsatz (`matchday_players`):** INSERT-Trigger (Sperren/Vormerkungen) vorher live prüfen; eigener Importpfad. **Vorbereitet 08.12.2026** (Schema-Lesung mit Freigabe „Ja“, siehe Abschnitt 6). Entscheidungen des Nutzers: (a) heute inaktive Spieler → weglassen mit Hinweis; (b) für den Spieltag gesperrte Spieler (offene Sperre ohne Ausnahme) → weglassen mit Hinweis; (c) automatische Folgen der Trigger (offene Vormerkung erledigt, offene vorzeitige Sperr-Aufhebung storniert) → zulassen und in der Vorschau vorher anzeigen. Abweichender aktueller Eintrag bleibt (wie Schritt 2). **Erledigt 08.12.2026:** DB-MIG-2026-APBR02-V2S4, Vorschau Version 18 (SUPA-2026-009).
5. **Disziplin-Verbund** (Ereignisse, Sperren, Ausnahmen, Rücksetzungen, Vormerkungen, Audit) als zusammenhängender Import ohne Neuberechnung; inklusive Wiederverknüpfung von Ereignissen mit wiederhergestellten Spielern (R3). Größter und riskantester Schritt. **Erledigt 08.12.2026:** DB-MIG-2026-APBR02-V2S5, Vorschau Version 19 (SUPA-2026-010) (Schema-Lesung Abschnitt 7; Umsetzung siehe `docs/AP_BR02_RESTORE_STATUS_HANDOFF_2026-11-28.md`, „Restore V2 Schritt 5“).

Vor 2.–5.: Schema in DEV live lesen (nur Struktur: Fremdschlüssel, Kaskaden, Trigger), keine Inhalte.

## 5. Schema-Lesung DEV (08.12.2026, nur Struktur, Freigabe „Ja“)

Gelesen: Fremdschlüssel (`pg_constraint`) und Trigger (`pg_trigger`) der betroffenen Tabellen in `pzazqvvoruqnqhcorbwx`. Keine Inhalte, keine Änderung.

**Löschen eines Trainings** (`trainings.id`):
- `attendance`, `training_responses`, `training_players`, `training_trainers` → `ON DELETE CASCADE` (werden mitgelöscht).
- `training_behavior_events.training_id` → **kein Fremdschlüssel** (bleibt stehen, zeigt ins Leere).
- **R1 bestätigt:** Anwesenheiten und Zu-/Absagen gehen beim Löschen verloren; Restore V1 holt nur das Training zurück.

**Löschen eines Spieltags** (`matchdays.id`):
- `matchday_players` (Nominierung, `played`), `matchday_attendance`, `matchday_trainers`, `matchday_recommendation_runs` → `CASCADE`.
- `matchday_nomination_reminders.source/fulfilled_matchday_id` → `SET NULL`.
- `training_suspensions.intended_/served_matchday_id`, `training_suspension_exceptions.matchday_id`, `matchday_early_suspension_resets.matchday_id` → **kein Fremdschlüssel**. Die Vorschau prüft diese als harte Referenz (`PREVIEW_PARENT_REFS`) → **dieselbe Blockade wie F-RS08-02** ist auch nach dem Löschen eines Spieltags mit Sperrbezug zu erwarten.

**Löschen eines Spielers** (`players.id`):
- `attendance`, `training_responses`, `training_players`, `matchday_players`, `matchday_attendance`, `matchday_recommendation_players`, `player_positions` → `CASCADE`.
- `training_behavior_events`, `training_suspensions`, `training_suspension_exceptions`, `matchday_early_suspension_resets`, `matchday_nomination_reminders` → `SET NULL` (**R3 bestätigt**).

**Weitere Regeln:** `training_suspensions.source_event_id` → `RESTRICT` (Ereignis mit Sperre nicht löschbar); `training_suspension_exceptions.suspension_id` → `RESTRICT`.

**Trigger:**
- `attendance`, `training_responses`: **keine** → Wiederherstellung (nur ergänzen) technisch einfach (Schritt 2).
- `matchday_players`: BEFORE INSERT/UPDATE `prevent_suspended_matchday_nomination`, `require_active_player_for_new_assignment`; AFTER INSERT/UPDATE `e05_cancel_early_reset_on_nomination`, `epic23_fulfill_nomination_reminder`; AFTER DELETE `epic23_reopen_nomination_reminder_on_delete` → Import würde Sperr-/Vormerkungslogik auslösen (Schritt 4 braucht eigenen Pfad).
- `training_behavior_events`, `training_suspensions`, Ausnahmen, Rücksetzungen, Vormerkungen: keine Tabellen-Trigger; die Geschäftslogik liegt in den RPCs (RS05.48). Direkter Import technisch möglich, fachliche Konsistenz muss der Importvertrag sichern (Schritt 5).
- `players`: BEFORE DELETE `cleanup_matchday_recommendations_before_player_delete`; `matchdays`: AFTER UPDATE `e05_reconcile_early_resets_on_matchday_status`.

**Folge für Schritt 1 (Vorschau-Korrektur):** Alle Verweise ohne Fremdschlüssel als Historienreferenz behandeln: `training_behavior_events.training_id/season_id`, `training_suspensions.intended_matchday_id/served_matchday_id/season_id`, `training_suspension_exceptions.matchday_id`, `matchday_early_suspension_resets.matchday_id/season_id`. Für `season_id` noch zu prüfen, ob ein Fremdschlüssel besteht (nicht in dieser Abfrage enthalten: Tabelle `seasons` nicht abgefragt; bei den Disziplin-Tabellen kein `season_id`-FK gelistet → ebenfalls ohne FK).

## 6. Schema-Lesung DEV für Schritt 4 (08.12.2026, nur Struktur, Freigabe „Ja“)

- `matchday_players(matchday_id uuid NOT NULL, player_id uuid NOT NULL, available boolean NOT NULL DEFAULT true, team_number integer CHECK 1–4 oder NULL, goalkeeper boolean NOT NULL DEFAULT false, played boolean NULL)`, PK `(matchday_id, player_id)`, beide FKs `ON DELETE CASCADE`.
- Trigger: BEFORE INSERT `require_active_player_for_new_assignment` (nur aktive Spieler, 23514) und `prevent_suspended_matchday_nomination` (offene Sperre für genau diesen Spieltag ohne nicht widerrufene Ausnahme, 23514); AFTER INSERT `epic23_fulfill_nomination_reminder` (offene Vormerkungen desselben Spielers/derselben Mannschaft mit früherem Quell-Spieltag → `fulfilled` + Audit) und `e05_cancel_early_reset_on_nomination` (offene vorzeitige Rücksetzung für Spieltag+Spieler → `cancelled` über `e05_transition_early_reset` + Audit). Beide AFTER-Trigger nutzen `auth.uid()`; Audit-Spalten `changed_by`/`cancelled_by` sind nullable.
- Audit-Tabellen sind gegen UPDATE/DELETE gesperrt (Statement-Trigger).
- Die vier Trigger-Funktionen sind wörtlich in `tools/ap-br02-local-sql/schema-matchday.sql` für den lokalen Test übernommen.

## 7. Schema-Lesung DEV für Schritt 5 (08.12.2026, nur Struktur, Freigabe „Vorschlag ok, Struktur lesen ja“)

Gelesen: Spalten, Constraints, Indizes und Trigger der 11 Disziplin-/Protokolltabellen in `pzazqvvoruqnqhcorbwx`. Keine Inhalte, keine Änderung.

**Entscheidungen des Nutzers (Vorschlag ok):** (1) neu verknüpfen + Fehlendes als ganze Kette ergänzen, nichts neu berechnen, nichts Vorhandenes ändern; (2) Benutzer-Verweise bleiben, wenn das Konto noch existiert, sonst leer (Name-Snapshot bleibt); (3) Widersprüche zum heutigen Stand werden weggelassen und angezeigt; (4) offene Sperren mit fehlendem/vergangenem Spieltag kommen unverändert zurück, mit Hinweis.

**Trigger:** Nur Schreibschutz der vier Protokolltabellen (UPDATE/DELETE/TRUNCATE blockiert). Auf `training_behavior_events`, `training_suspensions`, `training_suspension_exceptions`, `matchday_early_suspension_resets`, `matchday_nomination_reminders` und den beiden Spielarten-Tabellen gibt es **keine** Trigger. Einfügen oder das Füllen eines leeren `player_id` löst dort keine Neuberechnung aus.

**Eindeutigkeitsregeln (für „Widerspruch → weglassen“):**
- Ereignisse: höchstens eine aktive Karte (gelb/rot) und ein aktiver Stern je Training und Spieler (nur bei gesetztem `player_id`).
- Sperren: höchstens eine je auslösendem Ereignis (`source_event_id`).
- Ausnahmen: höchstens eine nicht widerrufene je Sperre und Spieltag.
- Vorzeitige Rücksetzungen: höchstens eine `pending`/`applied` je Spieltag und Spieler.
- Vormerkungen: höchstens eine `pending` je Mannschaft und Spieler.

**Fremdschlüssel:** `player_id` überall `SET NULL`; Sperre→Ereignis, Ausnahme→Sperre und alle Protokolle→Eltern `RESTRICT`; Vormerkung→Spieltag (Quelle/Erfüllung) `SET NULL`, Vormerkung→Mannschaft `CASCADE`; Benutzer-Verweise auf `auth.users` `SET NULL`; Spielarten-Typen→Einstellung `CASCADE`. Ereignis→Training/Saison, Sperre/Ausnahme/Rücksetzung→Spieltag/Saison ohne Fremdschlüssel (Historienverweise).

**Prüfregeln (CHECK):** Status und Begleitfelder müssen zusammenpassen (z. B. `served` braucht Spieltag und Zeitpunkt, `fulfilled` braucht Erfüllungs-Spieltag, Storno/Widerruf braucht Begründung); Namens-Snapshots und Begründungen nicht leer; Protokoll-Aktionen aus fester Liste; Sperr-Protokoll nennt genau eine Sperre **oder** eine Ausnahme.

**Folgen für den Entwurf:**
- Ergänzen nur als Kette: Ereignis → Sperre → Ausnahmen; Protokolle nur, wenn ihr Eintrag nach dem Restore existiert.
- Eine fehlende Sperre/Ausnahme, deren Eltern heute noch existieren, wird nicht ergänzt (Widerspruch, Hinweis). Ereignisse und Protokolle werden im normalen Betrieb nie gelöscht; der Hauptfall ist das Neu-Verknüpfen nach Löschen und Wiederherstellen eines Spielers.
- Vormerkungen brauchen ihren Quell- bzw. Erfüllungs-Spieltag (Erfüllt erfordert ihn zwingend), sonst weglassen.
- Disziplin-Schritte laufen in der Apply-Funktion **nach** den Nominierungen (Schritt 4), damit die angezeigten automatischen Folgen der Nominierungen gleich bleiben.
- Spielarten-Einstellungen der Mannschaft verändern die künftige Sperrzuordnung; sie werden wie die Kadergröße (Schritt 3) nicht geschrieben. Die Vorschau führt sie unter „Nicht Teil dieser Wiederherstellung“.
