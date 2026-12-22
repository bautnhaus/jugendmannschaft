# D07 – Bestandsaufnahme Löschfristen (technisch)

- **Stand:** 19.12.2026
- **Grundlage:** nur Repository `develop` gelesen (Migrationen, `index.html`, Edge Functions, Dokumentation). **Keine Datenbankabfrage**, keine Änderung.
- **Grenze:** Basistabellen wie `players`, `trainings` oder `matchdays` sind älter als die versionierten Migrationen. Ihre Spalten sind hier aus dem Exportvertrag `supabase/functions/create-backup-package/index.ts` und den App-Zugriffen abgeleitet. Mengen, NULL-Anteile und der echte Zustand in DEV/PROD sind erst mit einer freigegebenen lesenden Abfrage belegbar.
- **Entscheidungen dazu:** T03–T05 im Register `KADASSIST_DATENSCHUTZ_ENTSCHEIDUNGEN.md` (19.12.2026).

## 1. Zentrale Befunde

1. **Kein Austrittsdatum für Spieler.** `players.active` hat keinen Zeitstempel. Die Zugehörigkeitszeiträume (`player_team_memberships`) bleiben beim Deaktivieren offen (E24 T-01); `end_reason` kennt nur `transfer_out`. → Entscheidung T03: Deaktivieren = Ausscheiden, Datum wird künftig gespeichert.
2. **Kein Datum für das Ende der letzten Berechtigung.** `admin_remove_team_role` und `admin_remove_club_member` löschen Rollen- und Mitgliedszeilen sofort und ohne Protokoll. Rechte werden damit sofort entzogen (D07 Zusatzregel 2 erfüllt), der Fristbeginn für die Kontolöschung ist aber nicht mehr bestimmbar.
3. **Saisonbezug lückenhaft.** `trainings.season_id` und `matchdays.season_id` dürfen NULL sein; es gibt keinen Trigger zur automatischen Zuordnung. In DEV waren am 12.11.2026 20 Einträge ohne Saison (nachträglich korrigiert, `docs/E05_DATA_REPAIR_SEASON_ASSIGNMENT_DEV_2026-11-12.md`). PROD-Zustand unbekannt.
4. **Namenskopien in vielen Tabellen.** `*_name_snapshot` in `training_behavior_events`, `training_suspensions`, `training_suspension_exceptions`, `matchday_early_suspension_resets`, `matchday_nomination_reminders` und deren `*_audit`-Tabellen (dort zusätzlich `old_values`/`new_values` als JSON und `changed_by_snapshot`). Löschen des Spielers allein entfernt diese nicht. Mehrere Protokolle sind per Trigger append-only.
5. **Wiederherstellung kann Gelöschtes zurückbringen.** AP-BR02 ergänzt aus einer Sicherungsdatei u. a. `players`, `trainings`, `matchdays`, `seasons` und löscht nie. Ein Abgleich nach D07 Zusatzregel 8 fehlt. → Entscheidung T05.
6. **Kein eigenes Änderungsdatum für Notizen.** `players.notes` ist ein einzelnes Textfeld; `players.updated_at` ändert sich bei jeder Bearbeitung des Spielers.

## 2. Je D07-Zeile

| D07-Zeile | Datenorte | Fristbeginn technisch | Löschung heute | Was fehlt |
|---|---|---|---|---|
| Spieler-Stammdaten (3 volle Kalenderjahre nach Ausscheiden) | `players`, `player_positions`, `player_team_memberships`, `player_team_transfers`; Namenskopien siehe Befund 4 | nicht vorhanden | nein (App kann nur deaktivieren) | Austrittsdatum (T03); Löschweg inkl. Namenskopien |
| Trainingsanwesenheit und Rückmeldungen (2 Jahre nach Saisonende) | `attendance`, `training_responses`, `training_players`, `training_trainers` | `trainings.season_id` → `seasons.end_date`; Saison kann fehlen | nein | Regel für Einträge ohne Saison |
| Spieltage, Verfügbarkeit, Nominierungen (3 Jahre) | `matchdays`, `matchday_players`, `matchday_attendance`, `matchday_trainers`, `matchday_recommendation_runs/_players`, `matchday_nomination_reminders` (+ Audit) | `matchdays.season_id` → `seasons.end_date`; Saison kann fehlen | nein | wie oben |
| Einsätze und sportliche Historie (3 Jahre) | `matchday_players.played`, `training_behavior_events`, `training_suspensions`, `training_suspension_exceptions`, `matchday_early_suspension_resets`, `team_season_closure_audit` und zugehörige `*_audit` | über `season_id` | nein | Löschen trotz append-only-Triggern in einem kontrollierten Weg (T04) |
| Spielerfotos und Profilbilder (30 Tage) | Bucket `player-photos` (`players.photo_path`), Altspalte `players.photo_data`, Bucket `profile-avatars` (`profiles.avatar_url`) | Ausscheiden (T03) bzw. Kontoende | nein | Datei im Bucket **und** Verweis löschen |
| Notizen (12 Monate nach letzter Aktualisierung, spätestens 30 Tage nach Ausscheiden) | `players.notes`; Freitexte in `trainings.note`, `matchdays.notes`, Begründungen (`reason`) | kein eigenes Datum | nein | festlegen, welche Felder „Notizen“ sind; eigenes Änderungsdatum |
| Trainer- und Mitgliederkonten (30 Tage nach Ende der letzten Berechtigung) | `auth.users`, `profiles`, `club_members`, `team_members`, `team_member_roles`, `global_user_roles` | nicht vorhanden (Befund 2) | nein; „Konto löschen“ in der App deaktiviert | Datum „letzte Berechtigung beendet“; Löschweg nach Zusatzregel 3 |
| Einladungen (90 Tage) | keine eigene Tabelle; Supabase Auth (`invited_at`, unbestätigte Konten), dazu bei der Einladung angelegte Mitglieds-/Rollenzeilen | `auth.users.invited_at` | nein | nie angenommene Einladungen aufräumen; Ablaufzeit des Einladungslinks in Supabase prüfen |
| Rollen- und Berechtigungsänderungen (12 Monate) | **Korrektur 20.12.2026:** Protokoll vorhanden: `public.team_role_change_log` (Mannschaftsrollen; gefunden bei L4, DB-READ-2026-12-20-04). Vereinsrollen (`club_member_roles`) ohne Protokoll; E22-Rollenmeldungen sind flüchtig | Zeitstempel noch zu lesen | nein | Aufräumen nach 12 Monaten in L4 (Entscheidung L4-F5) |
| Sicherheits- und Zugriffsprotokolle (12 Monate) | Supabase-Logs (Frist durch Supabase); `ap_br02_private.restore_attempts`, `ap_br02_private.restore_receipts`, `e22_private.purge_runs` | Zeitstempel vorhanden | nein (kein Aufräumen gefunden) | eigene Protokolle aufräumen; Supabase-Fristen nachlesen |
| Temporäre Exportdateien auf dem Server (7 Tage) | keine gefunden: `create-backup-package` liefert die Sicherung direkt an das Gerät | – | – | lesend bestätigen, dass kein Bucket Exporte enthält |
| Datenbank-Backups (max. 35 Tage) | Supabase-Server: unbestätigt (Free-Plan, `PROJECT_CONTEXT.md`); verschlüsselte Sicherungsdateien auf Geräten | – | Dateien auf Geräten nicht steuerbar (Zusatzregel 7) | Abgleich bei Wiederherstellung (T05) |
| In-App-Benachrichtigungen (30/90 Tage) | `user_notifications` | `read_at` / `created_at` | **ja, in PROD seit 18.12.2026** | – |

## 3. Paketfolge (vom Product Owner freigegeben am 19.12.2026)

Jedes Paket braucht vor der Ausführung eine eigene Freigabe. Bis einschließlich L3 wird nichts gelöscht.

| Paket | Inhalt |
|---|---|
| L0 | Nur lesende Zählung (DEV, danach PROD), `docs/e21-loeschfristen/L0_NUR_LESEN_ZAEHLUNG.sql` |
| L1 ✅ in PROD 19.12.2026 | Zeitstempel: Deaktivierungsdatum (T03), Änderungsdatum Spielernotiz, Ende der letzten Berechtigung; bestehende Inaktive erhalten das Einführungsdatum |
| L2 | Trockenlauf-Zählfunktion, datensparsames Protokoll, Sperr-/Ausnahmeliste, Liste gelöschter Kennungen (T05) – ✅ in PROD 20.12.2026 |
| L3 | Wiederherstellung überspringt nach Frist gelöschte Einträge (T05) – ✅ in PROD 20.12.2026 |
| L4 | Erste echte Löschung: nie angenommene Einladungen (90 Tage), eigene Protokolle (12 Monate), inkl. L4a (Schreibschutz dreier Protokolle je Zeile, damit Konten löschbar sind) – ✅ in PROD 20.12.2026; erster PROD-Trockenlauf: nichts fällig; Läufe nur auf Freigabe, noch kein Zeitplan |
| L5 | Saisonbezogene Daten inkl. Namenskopien und Protokollen (T04) – Konzept entschieden 21.12.2026 (`docs/e21-loeschfristen/l5/KONZEPT.md`); zurückgestellt, weil in PROD frühestens 2029 fällig; **Beginn erst nach E04 Paket 3** (Saisonzuordnung erzwungen), Entscheidung 22.12.2026. Vorher: Zeitplan der Löschläufe (`docs/e21-loeschfristen/zeitplan/KONZEPT.md`, Entwurf) |
| L6a / L6b | Fotos und Notizen / Spieler-Stammdaten – L6a-Konzept entschieden 21.12.2026 (`docs/e21-loeschfristen/l6a/KONZEPT.md`); L6a ✅ in PROD 21.12.2026 (DEV-Praxistest bestanden; erster PROD-Trockenlauf: nichts fällig; Läufe nur auf Freigabe, noch kein Zeitplan; Plan `docs/prod-release/E21_L6A_PROD_RELEASE_PLAN_2026-12-21.md`) |
| L7 | Konten – Konzept entschieden 21.12.2026 (`docs/e21-loeschfristen/l7/KONZEPT.md`); in DEV, Praxistest bestanden 22.12.2026; ✅ **PROD 22.12.2026** (L7-F8 geklärt: Superadmin-Sicherung bleibt vorerst) |
| PROD | je Paket eigener Release-Plan (Vorprüfung, Sicherung, Einzelschritte, Nachkontrolle) |

Nicht in den Paketen: eigene Funktion „Konto löschen“ für Nutzer; Entscheidung über ein Protokoll für Rollenänderungen.

**Hinweis für L7:** `ap_br02_private.restore_attempts` und `restore_receipts` verweisen mit `ON DELETE RESTRICT` auf `auth.users`. Solange dort Zeilen eines Nutzers liegen, kann sein Konto nicht gelöscht werden; L4 (Protokolle aufräumen) muss das berücksichtigen.
