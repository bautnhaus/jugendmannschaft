# E04 – Technikkonzept Paket 1: Vereinssaison als Grundlage (ohne sichtbare Änderung)

- **Epic:** E04 – Saisonverwaltung und Saisonübergänge
- **Fachliche Grundlage:** `docs/E04_SAISONVERWALTUNG_SPEZIFIKATION.md` (insbesondere E-01, E-03, E-07, E-09, E-16, E-18, R-01, R-02, R-24; Abschnitt 6 „Risikoarmer erster Schritt“)
- **Vorbild:** `docs/E24_TECHNIKKONZEPT_ZUGEHOERIGKEITSZEITRAEUME.md`
- **Stand:** 20.12.2026
- **Status:** Konzept abgestimmt (Entscheidungen T-01 bis T-05 am 20.12.2026); lesende Vorabprüfung V1–V6 in DEV erledigt (Abschnitt 11.1). Paket 1a in DEV ausgeführt am 20.12.2026 (Ledger `20261220184306`, DB-MIG-2026-E04-1A), lesend nachkontrolliert; in PROD ausgeführt am 20.12.2026 (Ledger `20261220195300`, DB-MIG-2026-E04-1A-PROD), nachkontrolliert und sichtgeprüft. **Paket 1 abgeschlossen.** Keine Änderung an `index.html`. Jeder weitere Schritt braucht eine eigene Freigabe.
- **Zielumgebung später:** zuerst ausschließlich Supabase DEV; PROD nur nach gesonderter Freigabe.

## 1. Ziel und Abgrenzung

**Ziel:** Die Datenbank kennt Saisons **des Vereins** mit festem Zeitraum (Name, Start, Ende) und erzwingt deren Grundregeln selbst: Start ≤ Ende, Name im Verein eindeutig, keine Überschneidung (R-01). Bestehende Saisons der Mannschaften können einer Vereinssaison zugeordnet werden. Eine nur lesende Serverfunktion beantwortet „In welche Saison fällt dieses Datum für diese Mannschaft?“. Damit steht die Grundlage für die Pakete 2 bis 7.

**Für Nutzer ändert sich nichts.** Die App liest und schreibt weiter wie heute; alle bestehenden Saisons, Termine und E05-Daten bleiben unverändert.

**Nicht Teil von Paket 1:**
- keine Zuordnung von Terminen nach Datum, keine neue Prüfung beim Anlegen von Trainings oder Spieltagen (Paket 2),
- keine Saisonverwaltung in der App, keine Schreibfunktionen für Nutzer, keine Überführung des Altbestands (Paket 3; E-18: der Vereinsadmin legt die Daten fest),
- keine Änderung an E05-Funktionen, am Merkmal `seasons.is_active` oder am Saisonabschluss (Paket 4),
- keine Saisonplanung (Paket 5), keine Statistik je Saison (Paket 6), keine Änderung am Backup (Paket 7),
- keine Oberfläche, keine Texte, keine Benachrichtigungen.

## 2. Technische Ausgangslage (Repo `develop` und DB-READ-2026-12-20-E04-01)

| Thema | Befund | Quelle |
|---|---|---|
| Tabelle `seasons` | `id`, `team_id`, `name`, `start_date`, `end_date`, `is_active`, `created_at`, `updated_at`; eindeutig `(team_id, name)`; Trigger nur `updated_at` | DB-READ-2026-12-20-E04-01; `tools/ap-br02-local-sql/schema.sql` |
| Anlage/Änderung | `admin_create_team` (Name, aktiv, ohne Daten), `admin_update_team_details` (umbenennen / neu / inaktiv); beide Vereinsadmin oder Superadmin im Vereinskontext | DB-READ-2026-12-20-E04-01 |
| Verweise auf `seasons` | `trainings.season_id`, `matchdays.season_id` (leer erlaubt); E05-Historie (`training_behavior_events`, `training_suspensions`, `matchday_early_suspension_resets`) **ohne** Fremdschlüssel, als Historienverweis; `team_season_closure_audit.season_id` **mit** Fremdschlüssel (`on delete restrict`) und nur anhängbar | Migrationen E05, `SUPABASE_CHANGELOG.md` (F-RS08-02) |
| Aktive Saison | Die App und mehrere E05-Funktionen (Pakete 3, 7, 8, 10) ermitteln sie über `is_active` | `index.html`; `supabase/migrations/*e05_prod*` |
| E21 | Trockenlauf L2 rechnet mit `seasons.end_date` (fehlt = nie fällig) | `docs/e21-loeschfristen/l2/migration_draft.sql` |
| Backup | Bereich „Saison & Historie“ sichert `seasons` und `team_season_closure_audit` je Mannschaft; die Wiederherstellung schreibt `seasons` mit fester Spaltenliste | `index.html`; AP-BR02 Apply V1 |
| Rechte, Verweise, Lesemuster | Mannschaftsadmins dürfen `seasons` heute direkt anlegen, ändern und löschen; jedes Mannschaftsmitglied darf Trainings und Spieltage samt `season_id` direkt schreiben; Lösch-Verweise und Lesemuster siehe 11.1 | Vorabprüfung V1–V3 (Abschnitt 11.1) |

## 3. Kernentscheidung: Wie wird aus der Mannschaftssaison eine Vereinssaison?

### Variante A – „Vereinssaison darüber, Mannschaftssaison bleibt“ (Empfehlung)
Neue Tabelle für Vereinssaisons. Die bestehende Tabelle `seasons` bleibt und bekommt einen Verweis auf ihre Vereinssaison. Eine Zeile in `seasons` bedeutet dann fachlich „**diese Mannschaft in dieser Vereinssaison**“.

Folgen:
- **Alle bestehenden Verweise bleiben gültig:** Trainings, Spieltage, Karten, Sperren und das nur anhängbare Saisonabschluss-Protokoll zeigen weiter auf dieselben Zeilen. Keine einzige bestehende Historie muss umgeschrieben werden.
- E05-Funktionen arbeiten unverändert weiter; ihre Umstellung (Paket 4) betrifft nur, *wie* die laufende Saison ermittelt wird.
- Die Mannschaftssaison ist der natürliche Ort für **Name und Jahrgänge je Saison** (E-09, Paket 4).
- Backup je Mannschaft bleibt in sich schlüssig (Paket 7 ergänzt nur den Verweis).
- E21 L2 rechnet weiter mit `seasons.end_date`, wenn das Datum dort mitgeführt wird (Abschnitt 6).

### Variante B – „Saisons werden zum Verein umgebaut“
`seasons` gehört künftig dem Verein; alle Verweise werden auf die neuen Vereinssaisons umgestellt.

Folgen: Umschreiben von Trainings, Spieltagen und der E05-Historie; das Saisonabschluss-Protokoll ist nur anhängbar und könnte nicht umgestellt werden; Datenschutzprotokolle (`*_audit`, JSON mit Saison-Kennung) würden widersprüchlich. Hohe Fehler- und Rückweg-Risiken.

**Empfehlung: Variante A** (→ T-01).

## 4. Datenstruktur (Beschreibung, kein SQL)

### 4.1 Neue Tabelle, Arbeitsname `club_seasons`

| Feld | Bedeutung | Regel |
|---|---|---|
| `id` | Kennung | Pflicht |
| `club_id` | Verein | Pflicht; Verweis auf `clubs` |
| `name` | z. B. „2027/2028“ | Pflicht, nicht leer; je Verein eindeutig (R-01) |
| `start_date`, `end_date` | Zeitraum (Kalendertage, beide einschließlich) | Pflicht; `start_date ≤ end_date` (R-01) |
| `closed_at`, `closed_by` | Abschluss | in Paket 1 immer leer; vorgesehen für Paket 4, damit die Tabelle dann nicht umgebaut werden muss |
| `created_at`, `created_by`, `updated_at` | Entstehung, Auslöser, letzte Änderung | `created_by` wird bei Kontolöschung geleert |

**Integritätsregeln in der Datenbank:**
1. Start ≤ Ende; Name nicht leer und je Verein eindeutig.
2. **Keine Überschneidung** der Saisons eines Vereins (R-01, E-07). Umsetzung → T-03.
3. Eine Vereinssaison kann nicht gelöscht werden, solange eine Mannschaftssaison auf sie verweist.

### 4.2 Erweiterung der bestehenden Tabelle `seasons`

| Neues Feld | Bedeutung | Regel |
|---|---|---|
| `club_season_id` | zugehörige Vereinssaison | leer = noch nicht überführt (Altbestand, heutiges Verhalten); wenn gesetzt: Verein der Vereinssaison = Verein der Mannschaft |

**Regeln:**
4. Je Mannschaft höchstens eine Mannschaftssaison je Vereinssaison.
5. Ist `club_season_id` gesetzt, sind `start_date` und `end_date` der Mannschaftssaison **gleich** denen der Vereinssaison (Mitführung, Abschnitt 6).
6. Bestehende Felder (`name`, `is_active`, Daten bei leerem Verweis) und alle bestehenden Regeln bleiben unverändert.
7. **Schutz gegen direktes Schreiben:** Mannschaftsadmins dürfen `seasons` heute direkt ändern (V1). Eine Automatik in der Datenbank lehnt deshalb ab, dass Nutzer `club_season_id` setzen oder ändern oder die Daten einer zugeordneten Mannschaftssaison abweichend ändern. Die bestehenden Tabellenrechte werden in Paket 1 nicht verändert.

Name und Jahrgänge je Saison (E-09) und der Abschlussvermerk je Mannschaft kommen erst mit Paket 4 hinzu.

## 5. Befüllung der bestehenden Daten

**Vorschlag: keine automatische Befüllung in Paket 1** (→ T-02). Nach E-18 legt der Vereinsadmin Start und Ende selbst fest (Vorschlag der App); das geschieht in Paket 3. Nach Paket 1 ist `club_seasons` leer und jeder Verweis in `seasons` leer. Damit ist ausgeschlossen, dass Paket 1 bestehende Daten verändert.

Hinweis zur Spezifikation: Abschnitt 6 dort nennt für den ersten Schritt „jede bestehende Mannschaftssaison wird einer Vereinssaison zugeordnet“. Mit T-02 wandert diese Zuordnung in die Überführung (Paket 3). Die Spezifikation wird nach Entscheidung T-02 entsprechend präzisiert.

**Nachkontrolle (lesend):** Tabelle leer; alle bisherigen `seasons`-Zeilen unverändert (Anzahl, `is_active`, Daten); 0 Verweise gesetzt.

## 6. Mitführung der Daten in der Mannschaftssaison

Damit E21 (Trockenlauf L2, später L5) und die App ohne Änderung weiter mit `seasons.start_date` und `seasons.end_date` rechnen können, hält die **Datenbank selbst** diese Felder gleich:
- Wird eine Mannschaftssaison einer Vereinssaison zugeordnet, übernimmt sie deren Start und Ende.
- Ändern sich Start oder Ende der Vereinssaison (später nur bis zum Abschluss, R-07), folgen alle zugeordneten Mannschaftssaisons automatisch.
- Eine direkte abweichende Änderung der Daten einer zugeordneten Mannschaftssaison wird abgelehnt.

Für nicht zugeordnete Mannschaftssaisons (Altbestand) gilt das heutige Verhalten.

## 7. Serverfunktion „Saison zu Datum“ (nur lesend)

Arbeitsname `e04_season_for_date(Mannschaft, Datum)`. Liefert für eine Mannschaft und ein Datum:
- die Vereinssaison, deren Zeitraum das Datum enthält (oder keine),
- die zugehörige Mannschaftssaison, falls schon vorhanden (oder keine),
- ob die Vereinssaison abgeschlossen ist (in Paket 1 immer nein).

Regeln:
- Liest nur; ändert nichts und legt nichts an. Das Anlegen einer fehlenden Mannschaftssaison beim ersten Termin gehört zu Paket 2.
- Prüft die Leseberechtigung für die Mannschaft wie die übrigen Mannschaftsdaten; Fremde erhalten nichts.
- Eine zweite Variante „laufende Saison des Vereins“ (= Saison zum heutigen Datum, Berliner Zeit) ist eine dünne Hülle darum (R-02).
- In Paket 1 nutzt die App die Funktion noch nicht.

## 8. Berechtigungen

- **Lesen `club_seasons`:** wie die Tabelle `clubs` (V3): Vereinsmitglieder (`is_club_member`) sowie Vereinsadmins und Superadmins im ausgewählten Vereinskontext (`is_club_admin`). Zusätzlich, damit Trainer und Superadmins im Mannschaftskontext die Saison ihrer Mannschaft sehen: Mitglieder einer Mannschaft des Vereins (`is_team_member`) und `has_selected_team_context` für eine Mannschaft des Vereins. Kein neues Muster.
- **Schreiben:** in Paket 1 **keine Schreibrechte für Nutzer** (kein Anlegen, Ändern, Löschen aus der App). Die Schreibwege für Vereinsadmins (R-06) kommen in Paket 3 als eng begrenzte Serverfunktionen.
- **`seasons.club_season_id`:** Nutzer dürfen das Feld nicht setzen oder ändern, auch wenn Mannschaftsadmins heute andere Felder von `seasons` direkt schreiben dürfen (V1). Gesetzt wird es nur durch die Überführung (Paket 3) bzw. die Automatik aus Paket 2. Umsetzung als Automatik in der Datenbank (Abschnitt 4.2, Regel 7).
- **Hinweis für Paket 3:** Nach E-05 verwalten nur Vereinsadmins Saisons. Die heutigen direkten Schreibrechte der Mannschaftsadmins auf `seasons` (V1) werden dort entzogen; die App nutzt sie nicht (Saisons entstehen nur über `admin_create_team` / `admin_update_team_details`). Ebenso wird das Löschen zugeordneter Mannschaftssaisons verboten, weil sonst Trainings und Spieltage ihre Saison verlieren (`on delete set null`, V2).
- Berechtigungsregeln bestehender Tabellen bleiben sonst unverändert.

## 9. Backup und Wiederherstellung

**Vorschlag für Paket 1:** keine Änderung (→ T-04). Die neue Tabelle ist nach Paket 1 leer, und kein Verweis ist gesetzt. Die Wiederherstellung schreibt `seasons` mit fester Spaltenliste; das neue Feld bleibt dabei leer, was dem Zustand nach Paket 1 entspricht. Die Regeln aus E-21/R-22 (Wiederherstellung legt keine Vereinssaison an, Termine ohne vorhandene Saison werden nicht wiederhergestellt) folgen in Paket 7, **vor** der ersten echten Überführung in PROD oder gemeinsam mit ihr.

## 10. Was unverändert bleibt

- alle Zeilen von `seasons`, `trainings`, `matchdays` und der E05-Historie,
- `seasons.is_active`, `close_team_season`, `admin_create_team`, `admin_update_team_details`,
- alle Serverfunktionen von E05, E23, E24, E21 und E22,
- Berechtigungsregeln aller bestehenden Tabellen (außer dem Schreibschutz für das neue Feld),
- Backup-Format und Wiederherstellung,
- `index.html`, Oberfläche und Texte.

## 11. Nötige lesende Vorabprüfungen in DEV

Vor dem SQL-Entwurf sind diese lesenden Prüfungen in Supabase DEV (`pzazqvvoruqnqhcorbwx`) nötig. Nur Systemkatalog und Anzahlen, keine Personendaten. Ohne Zustimmung des Product Owners wird nichts abgefragt.

| ID | Prüfung | Zweck |
|---|---|---|
| V1 | Berechtigungsregeln (RLS) und Tabellenrechte auf `seasons`, `trainings`, `matchdays` | Schreibschutz für `club_season_id`; wer darf heute Saisons direkt schreiben? (Grundlage für Paket 2/3) |
| V2 | Fremdschlüssel von und nach `seasons` | Lösch- und Verweisverhalten; bestätigen, dass Variante A keinen Verweis bricht |
| V3 | Definition der Helfer `is_club_admin`, `can_manage_club_context`, `is_team_member`, `has_selected_team_context`; Leseregeln auf `clubs` und `teams` | Lesemuster für `club_seasons` übernehmen |
| V4 | Erweiterung `btree_gist` installiert? | Wahl der Überschneidungsprüfung (T-03) |
| V5 | Anzahlen: Saisons je Mannschaft, ohne Start/Ende, Mannschaften mit mehr als einer aktiven Saison, Mannschaften ohne Verein, Vereine mit Saisons unterschiedlicher Namen | Plausibilität und Vorbereitung der Überführung (Paket 3) |
| V6 | Namen aller Serverfunktionen, deren Text `seasons` oder `is_active` enthält | Umfang der späteren Umstellung (Paket 4) belegen |

Vollständiges SQL der Vorabprüfung (nur lesend):

```sql
-- V1: Berechtigungsregeln und Rechte
select tablename, policyname, cmd, roles, qual, with_check
from pg_policies where schemaname = 'public' and tablename in ('seasons', 'trainings', 'matchdays')
order by tablename, policyname;
select table_name, grantee, string_agg(privilege_type, ', ' order by privilege_type) as rechte
from information_schema.role_table_grants
where table_schema = 'public' and table_name in ('seasons', 'trainings', 'matchdays')
  and grantee in ('anon', 'authenticated', 'service_role')
group by table_name, grantee order by table_name, grantee;

-- V2: Fremdschlüssel von und nach seasons
select conrelid::regclass as tabelle, conname, pg_get_constraintdef(oid) as definition
from pg_constraint
where contype = 'f' and (confrelid = 'public.seasons'::regclass or conrelid = 'public.seasons'::regclass)
order by 1, 2;

-- V3: Helfer und Leseregeln für Vereinsdaten
select p.oid::regprocedure as funktion, pg_get_functiondef(p.oid) as definition
from pg_proc p join pg_namespace n on n.oid = p.pronamespace
where n.nspname = 'public'
  and p.proname in ('is_club_admin', 'can_manage_club_context', 'is_team_member', 'has_selected_team_context');
select tablename, policyname, cmd, roles, qual
from pg_policies where schemaname = 'public' and tablename in ('clubs', 'teams')
order by tablename, policyname;

-- V4: Erweiterung btree_gist
select name, default_version, installed_version
from pg_available_extensions where name = 'btree_gist';

-- V5: Anzahlen (keine Personendaten)
select 'saisons gesamt' as kennzahl, count(*)::bigint as anzahl from public.seasons
union all select 'saisons ohne start_date', count(*) from public.seasons where start_date is null
union all select 'saisons ohne end_date', count(*) from public.seasons where end_date is null
union all select 'mannschaften mit saison', count(distinct team_id) from public.seasons
union all select 'mannschaften mit mehr als einer aktiven saison', count(*) from (
  select team_id from public.seasons where is_active group by team_id having count(*) > 1) x
union all select 'mannschaften ohne verein', count(*) from public.teams where club_id is null
union all select 'vereine mit unterschiedlichen saisonnamen', count(*) from (
  select t.club_id from public.seasons s join public.teams t on t.id = s.team_id
  where t.club_id is not null group by t.club_id having count(distinct s.name) > 1) y;

-- V6: Serverfunktionen mit Bezug zu seasons / is_active (nur Namen)
select p.oid::regprocedure as funktion,
       p.prosrc ilike '%seasons%' as nutzt_seasons,
       p.prosrc ilike '%is_active%' as nutzt_is_active
from pg_proc p join pg_namespace n on n.oid = p.pronamespace
where n.nspname in ('public', 'e21_private', 'e22_private', 'ap_br02_private')
  and (p.prosrc ilike '%seasons%' or p.prosrc ilike '%is_active%')
order by 1;
```

### 11.1 Ergebnisse der Vorabprüfung (20.12.2026, Supabase DEV `pzazqvvoruqnqhcorbwx`, nur lesend)

Ausgeführt nach Freigabe durch den Product Owner (DB-READ-2026-12-20-E04-02); ausschließlich Systemkatalog und Anzahlen. Keine Schreibaktion, PROD nicht berührt.

| ID | Ergebnis | Folge für Paket 1 |
|---|---|---|
| V1 | `seasons`: Lesen für Mannschaftsmitglieder und `has_selected_team_context`; **Anlegen, Ändern, Löschen für Mannschaftsadmins** (`is_team_admin`) und Superadmins im Mannschaftskontext. `trainings`, `matchdays`: Lesen, Anlegen, Ändern, Löschen für **jedes Mannschaftsmitglied** und Superadmin im Kontext; Trainings zusätzlich lesbar für Vereinsadmins. `authenticated` hat volle Tabellenrechte (ohne TRUNCATE), `anon` keine. | Schutz von `club_season_id` und den Daten zugeordneter Saisons per Automatik nötig (4.2, Regel 7). Paket 2 muss die Saison von Terminen in der Datenbank erzwingen, weil Termine direkt geschrieben werden. Paket 3 entzieht Mannschaftsadmins die Schreibrechte auf `seasons`. |
| V2 | `seasons.team_id` → `teams` (`on delete cascade`); `trainings.season_id` und `matchdays.season_id` → `seasons` (`on delete set null`); `team_season_closure_audit.season_id` → `seasons` (`on delete restrict`). | Variante A erhält alle Verweise. Das Löschen zugeordneter Mannschaftssaisons wird in Paket 3 verboten. |
| V3 | `is_club_admin` = Vereinsadmin bzw. Superadmin mit ausgewähltem Verein (identisch mit `can_manage_club_context`); `is_team_member` = Mannschaftsrolle bzw. Superadmin mit Mannschaftskontext; `has_selected_team_context` = Superadmin oder Vereinsadmin mit ausgewählter Mannschaft. `clubs` lesbar über `is_club_member(id) or is_club_admin(id)`; `teams` über `is_team_member(id)` oder `can_manage_club_context(club_id)`. | Leseregel für `club_seasons` aus diesen Helfern (Abschnitt 8). |
| V4 | `btree_gist` verfügbar (1.7), **nicht installiert**. | T-03 bestätigt: Überschneidungsprüfung beim Schreiben unter Sperre je Verein, ohne Erweiterung. |
| V5 | 5 Saisons in 5 Mannschaften; je 2 ohne Start- bzw. Enddatum; 0 Mannschaften mit mehr als einer aktiven Saison; **3 Mannschaften ohne Verein**; 1 Verein, dessen Mannschaften unterschiedliche Saisonnamen haben. | Mannschaften ohne Verein können keiner Vereinssaison zugeordnet werden; „Saison zu Datum“ liefert für sie nichts. Ihr Umgang wird in Paket 2/3 entschieden (Vorschlag: heutiges Verhalten, bis sie einem Verein zugeordnet sind). Unterschiedliche Saisonnamen im selben Verein sind ein Fall für die Überführung (Paket 3). |
| V6 | Funktionen mit Bezug zu `seasons`/`is_active`: `admin_create_team`, `admin_update_team_details`, `award_training_behavior_event`, `close_team_season`, `schedule_early_suspension_reset`, `ap_br02_private.apply_restore_preview_receipt_v1`; nur `seasons`: `e21_private.retention_dry_run`. | Umfang für Paket 3 (Mannschaftsformulare), Paket 4 (E05: Karten vergeben, Sperrausgleich, Abschluss) und Paket 7 (Wiederherstellung) belegt. Der E21-Trockenlauf nutzt nur `seasons.end_date` und profitiert von der Mitführung (Abschnitt 6). Paket 1 ändert keine dieser Funktionen. |

## 12. Tests

Zuerst in einer isolierten PostgreSQL-17.6-Testumgebung (CI), ohne DEV- oder PROD-Daten, wie bei E24 und E21:

- Regeln `club_seasons`: Start nach Ende, leerer Name, doppelter Name im Verein werden abgelehnt; gleicher Name in zwei Vereinen ist erlaubt.
- Überschneidung: überlappende Saisons im selben Verein abgelehnt (auch Randfall „Ende = Start der nächsten“); angrenzende Saisons (Ende 30.06., Start 01.07.) und Lücken erlaubt; Überschneidung zwischen zwei Vereinen erlaubt; zwei gleichzeitige Anlagen im selben Verein führen nicht zu einer Überschneidung.
- Verweis: Mannschaftssaison eines anderen Vereins kann nicht verknüpft werden; zweite Mannschaftssaison derselben Mannschaft zur selben Vereinssaison abgelehnt; Vereinssaison mit Verweisen nicht löschbar.
- Mitführung: Zuordnen übernimmt die Daten; Änderung der Vereinssaison wird an alle zugeordneten Mannschaftssaisons weitergegeben; abweichende direkte Änderung abgelehnt; nicht zugeordnete Saisons unverändert.
- „Saison zu Datum“: Datum in Saison, am ersten und letzten Tag, in einer Lücke, vor der ersten Saison; Mannschaftssaison vorhanden/fehlend; fremde Mannschaft liefert nichts; nicht angemeldet liefert nichts.
- Berechtigungen: Lesen je Rolle (Trainer, Mannschaftsadmin, Vereinsadmin, Superadmin mit/ohne Kontext, fremder Verein, nicht angemeldet); niemand kann `club_seasons` aus der App schreiben oder `club_season_id` setzen.
- Unverändert: bestehende Saisons, `is_active`, Anlegen/Bearbeiten von Mannschaften, Anlegen von Trainings und Spieltagen, Saisonabschluss E05 und E21-Trockenlauf liefern dieselben Ergebnisse wie vorher.
- Rückweg: vollständige Entfernung lässt keine Reste und verändert keine anderen Daten.

## 13. Rückweg (Rollback)

Guarded Rollback-Skript mit dem SQL-Entwurf: entfernt Funktion, Automatik, Feld `club_season_id` und Tabelle `club_seasons`. Es **verweigert**, sobald eine Vereinssaison existiert oder ein Verweis gesetzt ist (dann ist bereits Paket 3 im Spiel). Nach Paket 1 allein ist beides leer; der Rückweg verliert keine Daten.

## 14. Datenschutz

Vereinssaisons enthalten keine Personendaten (Name, Zeitraum, Verein; `created_by`/`closed_by` als Konto-Kennung, die bei Kontolöschung geleert wird). Das Saisonende bleibt Fristbeginn nach D07 (R-24); durch die Mitführung (Abschnitt 6) sieht E21 nach der Überführung automatisch verlässliche Saisonenden. Paket 1 ändert keine Frist und löscht nichts.

## 15. Risiken

| Risiko | Gegenmaßnahme |
|---|---|
| Daten in Vereins- und Mannschaftssaison laufen auseinander | Mitführung in der Datenbank (Abschnitt 6), abweichende Änderung abgelehnt; Tests |
| Überschneidung durch gleichzeitige Änderungen | Prüfung unter Sperre je Verein bzw. Ausschlussregel (T-03); Test mit zwei gleichzeitigen Anlagen |
| Nutzer setzen den neuen Verweis selbst | kein Schreibrecht auf das Feld (Abschnitt 8); Negativtest |
| Unbeabsichtigte Änderung bestehender Daten | keine Befüllung (T-02); Nachkontrolle „alle bisherigen Zeilen unverändert“ |
| Überschneidung mit parallelen Arbeiten (E21, E06) | nur neue Objekte und ein neues Feld; `index.html` unberührt; E21-Trockenlauf im Test gegengeprüft |

## 16. Paketschnitt und Freigaben

| Schritt | Inhalt | Freigabe |
|---|---|---|
| 0 | lesende Vorabprüfung V1–V6 in DEV | erledigt 20.12.2026 (Abschnitt 11.1) |
| 1a | SQL-Entwurf: Tabelle, Regeln, Feld, Mitführung, Lesefunktion, Rechte; Rollback; isolierte CI-Tests | Entwurf 20.12.2026 (`docs/e04-paket-1a/`), lokal grün (PostgreSQL 16, 69 Prüfungen); CI grün (PostgreSQL 17.6, Läufe 50661023726 und 50661542083) |
| 1a-DEV | Ausführung in DEV, lesende Nachkontrolle, Dokumentation in `DB_MIGRATION_LOG.md` / `DB_CHANGELOG.md` | erledigt 20.12.2026 (Ledger `20261220184306`, DB-MIG-2026-E04-1A) |
| PROD | Ausführung in PROD mit eigenem Release-Plan (Vorprüfung, Sicherung, Ausführung, Nachkontrolle) | erledigt 20.12.2026 (`docs/prod-release/E04_PAKET_1A_PROD_RELEASE_PLAN_2026-12-20.md`, Ledger `20261220195300`, DB-MIG-2026-E04-1A-PROD) |

Ein Teil 1b (App) entfällt: Paket 1 ändert die App nicht (→ T-05). **Aufwand grob:** klein bis mittel.

## 17. Entscheidungen

| ID | Frage | Entscheidung (20.12.2026) |
|---|---|---|
| T-01 | Vereinssaison darüber (A) oder Umbau (B)? | **A:** neue Vereinssaison, bestehende Mannschaftssaisons bleiben und werden verknüpft; keine Historie wird umgeschrieben. |
| T-02 | Bestehende Saisons schon in Paket 1 automatisch zuordnen? | **Nein.** Die Überführung legt der Vereinsadmin in Paket 3 fest (E-18); Paket 1 verändert keine bestehenden Daten. |
| T-03 | Wie wird „keine Überschneidung“ erzwungen? | **Prüfung beim Schreiben unter Sperre je Verein**, ohne neue Datenbankerweiterung (wie bei E24). `btree_gist` ist nicht installiert (V4). |
| T-04 | Vereinssaisons schon in Paket 1 ins Backup? | **Nein**, Tabelle bleibt leer; Backup-Regeln in Paket 7, vor bzw. mit der ersten echten Überführung. |
| T-05 | Paket 1 ohne App-Teil? | **Ja.** Reine Datenbankgrundlage; die App nutzt sie ab Paket 2. |
