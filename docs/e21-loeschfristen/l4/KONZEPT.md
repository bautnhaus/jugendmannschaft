# E21 / D07 – Paket L4: Erste echte Löschung (Konzept)

- **Stand:** 20.12.2026
- **Status:** Entwurf liegt vor (`README.md`). Konzept **freigegeben am 20.12.2026** („Ich folge deiner Empfehlung“): L4-F1 bis L4-F4 wie vorgeschlagen entschieden. Nicht in DEV, nicht in PROD.
- **Grundlage:** D07 Zeilen „Einladungen“ (90 Tage) und „Sicherheits- und Zugriffsprotokolle“ (12 Monate), D07 §4, Zusatzregel 5 (Sperren). Bausteine aus L2: `retention_runs`, `legal_holds`, `retention_dry_run()`.
- **Wichtig:** L4 ist das erste Paket, das **wirklich löscht**. Löschen ist nicht umkehrbar.

## 1. Was L4 löschen soll

| Kategorie (Schlüssel aus L2) | Was | Fällig, wenn |
|---|---|---|
| `einladung_90t_nicht_angenommen` | Konten, die nur durch eine Einladung entstanden sind und nie angenommen wurden, samt Profil und Vereins-/Mannschaftszuordnung | eingeladen vor mehr als 90 Tagen, E-Mail nie bestätigt, nie angemeldet, keine Sperre |
| `protokoll_12m_wiederherstellung_versuche` | ausgeführte Wiederherstellungen (`ap_br02_private.restore_attempts`) | älter als 12 Monate |
| `protokoll_12m_wiederherstellung_belege` | Vorschau-Belege (`ap_br02_private.restore_receipts`) | älter als 12 Monate **und** kein jüngerer Versuch verweist darauf |
| `protokoll_12m_e22_laeufe` | Protokoll der Benachrichtigungs-Löschläufe (`e22_private.purge_runs`) | älter als 12 Monate |
| `protokoll_12m_e21_laeufe` | Protokoll der Löschläufe selbst (`e21_private.retention_runs`) | älter als 12 Monate |

Alles andere (Trainings, Spieler, Fotos, Notizen, Konten nach Rollenende) bleibt unberührt und folgt in L5–L7.

## 2. Vorschlag

1. **Eine neue Funktion `e21_private.retention_run_l4(p_live boolean)`.** Nur für das System aufrufbar, nicht für Nutzer.
   - Mit `false` zählt sie nur. Das ist der Trockenlauf.
   - Mit `true` löscht sie und schreibt einen Protokolleintrag mit `mode = 'live'`. Der Eintrag enthält nur Anzahlen je Kategorie, keine Namen und keine E-Mail-Adressen.
2. **Dieselben Regeln wie im Trockenlauf aus L2.** Der L4-Lauf zählt vorher und löscht dann genau diese Menge in einem Schritt. Weicht die Zahl ab, bricht er ab und löscht nichts.
3. **Sperren gelten.** Ein Konto mit aktiver Sperre (`legal_holds`, Art `user`) wird nie gelöscht.
4. **Kein Zeitplan.** Der Lauf wird zunächst nur auf Deine ausdrückliche Freigabe aufgerufen, jedes Mal einzeln. Ein automatischer täglicher Lauf kommt später mit eigener Freigabe.
5. **Die Löschliste `deleted_records` bleibt leer.** Konten und Protokolle stellt die Wiederherstellung ohnehin nicht wieder her. Dadurch bleibt auch der Rückweg von L2 möglich.

### Strengere Regel für Einladungen (Schutz vor Fehlgriffen)

Ein Konto wird nur gelöscht, wenn **alles** zutrifft:

- eingeladen vor mehr als 90 Tagen;
- E-Mail nie bestätigt und **nie angemeldet**;
- keine Superadmin-Rolle;
- keine Sperre;
- **keine Spuren in Vereinsdaten**: Das Konto hat nichts angelegt, ist kein Trainer an einem Termin und steht in keinem Protokoll. Gibt es doch Spuren, wird es nicht gelöscht, sondern als `einladung_unklar` nur gezählt.

## 3. Ablauf (je Umgebung, jeder Schritt mit eigener Freigabe)

1. **Lesen in DEV:** Welche Tabellen verweisen auf ein Konto, und was passiert dort beim Löschen? Daraus ergibt sich die genaue Reihenfolge beim Löschen.
2. **Entwurf** mit Rückweg und isolierten Tests (lokal und CI). Getestet werden jeweils die Fälle „fällig“, „noch nicht fällig“, „gesperrt“, „angenommen“, „hat Spuren“, „Beleg mit jüngerem Versuch“ und „zweiter Lauf löscht nichts mehr“.
3. **DEV:** Funktion einspielen, dann **Trockenlauf**. Du siehst die Zahlen und gibst frei.
4. **DEV-Praxistest:** Zeitpunkte lassen sich nicht vordatieren. Deshalb legen wir in DEV gezielt eine Test-Einladung an, und ich setze nach Freigabe nur bei diesem einen Test-Konto das Einladungsdatum zurück. Dann folgen der echte Lauf, die Kontrolle und der Nachweis, dass die G-Junioren-Testdaten unverändert sind.
5. **PROD:** eigener Release-Plan wie bei L2/L3: Vorprüfung, Sicherung, Einspielen, Trockenlauf, Deine Freigabe der Zahlen, echter Lauf, Kontrolle.

## 4. Rückweg

- **Die Funktion selbst** lässt sich mit dem Rückweg-Skript wieder entfernen.
- **Gelöschte Konten und Protokolle kommen nicht zurück.** Das ist gewollt, darum gehen vorher Trockenlauf und Deine Freigabe der Zahlen.
- Eine Supabase-Datenbanksicherung (bis 35 Tage) wäre der Notweg. Sie würde aber die ganze Datenbank zurücksetzen.

## 5. Fragen an Dich (Entscheidung nötig)

| Nr. | Frage | Mein Vorschlag |
|---|---|---|
| L4-F1 | Wird bei einer nie angenommenen Einladung das **ganze Konto** gelöscht (mit Profil und Zuordnung)? | Ja, mit der strengeren Regel aus §2 |
| L4-F2 | Läuft L4 zunächst nur **auf Freigabe** (kein Zeitplan)? | Ja; Zeitplan später gesondert |
| L4-F3 | Sollen Konten mit Spuren in Vereinsdaten nur **gezählt** (`einladung_unklar`) statt gelöscht werden? | Ja; Klärung bei L7 |
| L4-F5 (neu, 20.12.2026) | Räumt L4 auch das Protokoll der Rollenänderungen (`team_role_change_log`) nach 12 Monaten auf? | Ja – **entschieden 20.12.2026 („Ja“)**; Aufbau der Tabelle vorher in DEV lesen |
| L4-F4 | Wie gehen wir mit dem **PROD-Testverein** um, falls dort alte, nie angenommene Einladungen liegen? | Im PROD-Trockenlauf sichtbar machen. Wenn nötig, vorher eine Sperre setzen. Du entscheidest anhand der Zahl. |

## 6. Juristisch zu prüfen

- Ob „90 Tage ab Einladung“ für nie angenommene Einladungen der Regel „90 Tage ab Ablauf oder Abschluss der Einladung“ entspricht. Der Einladungslink selbst läuft in Supabase früher ab, also beginnt die Frist eher etwas zu spät als zu früh.
- Ob das Löschen der Wiederherstellungs-Protokolle nach 12 Monaten der Nachweispflicht des Vereins genügt.

## 7. Ergebnis DEV-Lesen 20.12.2026 (DB-READ-2026-12-20-04)

Was beim Löschen eines Kontos passiert (DEV):

| Verhalten | Tabellen | Folge für L4 |
|---|---|---|
| wird mitgelöscht | Profil, Vereins- und Mannschaftszuordnung, Rollen, Kontext, Trainer an Termin, eigene Benachrichtigungen, `account_access_end` | gewollt (Profil und Zuordnung gehören zur Einladung) |
| Verweis wird geleert | 21 Spalten „angelegt/geändert von“ in Saison-, Disziplin-, Wechsel- und Empfehlungsdaten | gilt als **Spur**: Konto wird nicht gelöscht, nur als `einladung_unklar` gezählt |
| Löschen wird verweigert | Wiederherstellungs-Belege und -Versuche | gilt als Spur. Für L7 wichtig: Zuerst müssen diese Protokolle nach 12 Monaten weg sein. |
| ohne feste Verknüpfung | `club_member_roles.user_id`, `team_role_change_log` (zwei Spalten), `ap02_release_private.superadmin_membership_backup.user_id` | `club_member_roles` muss L4 **selbst** mitlöschen, sonst bleiben Reste. Ein Eintrag in der Superadmin-Sicherung gilt als Spur. In `team_role_change_log` gilt nur ein Eintrag als **Handelnder** (`actor_user_id`) als Spur; ein Eintrag als **Betroffener** (`affected_user_id`, entsteht schon durch die Rollenzuordnung bei der Einladung) bleibt stehen und läuft mit seinen 12 Monaten ab. |

**Zwei Neuigkeiten:**

- **`team_role_change_log`:** Es gibt doch ein Protokoll für Rollenänderungen. Die Bestandsaufnahme D07 sagt „kein Protokoll vorhanden“. Für dieses Protokoll gilt laut D07 eine Frist von 12 Monaten. L4 räumt es nach 12 Monaten mit auf (L4-F5, entschieden 20.12.2026).
- **`ap02_release_private.superadmin_membership_backup`:** Das ist eine alte Sicherungstabelle aus einem früheren Release. Sie wird gesondert geklärt, nicht in L4.

**Aufbau `team_role_change_log` (DB-READ-2026-12-20-05):** Datum `changed_at`, keine Trigger, beim Löschen einer Mannschaft wird mitgelöscht. L4 löscht Einträge mit `changed_at` älter als 12 Monate (neue Kategorie `protokoll_12m_rollenaenderungen`).

## 8. Technisch geklärt / noch zu lesen

- **Erneute Einladung:** Supabase setzt `invited_at` bei jeder Einladung neu (Quellcode `supabase/auth`, `internal/api/mail.go`, Funktion `sendInvite`: `u.InvitedAt = &now`). Eine wiederholte Einladung beginnt die 90 Tage also neu. **Geklärt.**
- **Umsetzung:** Entwurf mit Tests in `README.md`. Zusätzlich gelten Sperren auch für Protokolle (Mannschaft bzw. Konto), und der echte Lauf braucht die Zahlen aus dem freigegebenen Trockenlauf (sonst Abbruch).
- **Recht zum Löschen und Dateispeicher (DB-READ-2026-12-20-07):** `postgres` darf in DEV Konten löschen; keine Konto-Verweise aus `storage`. **Geklärt für DEV.**
- **Gültigkeit des Einladungslinks** in Supabase: offen (Einstellungen oder Lesen nach Freigabe).

## 9. DEV-Praxistest: Abbruch und Paket L4a (20.12.2026)

Der erste echte Lauf in DEV brach ab, **ohne etwas zu löschen** (DB-DEV-2026-12-20-06). Ursache: Drei Protokolltabellen haben einen Schreibschutz, der **je Anweisung** greift. Beim Löschen eines Kontos leert die Datenbank Verweise wie „abgeschlossen von“. Dafür führt sie eine Änderung aus, auch wenn keine Zeile betroffen ist, und der Schutz bricht dann ab. Folge: **Derzeit lässt sich kein Konto löschen.** Betroffen sind die Tabellen `team_season_closure_audit`, `matchday_early_suspension_reset_audit` und `matchday_nomination_reminder_audit` (DB-READ-2026-12-20-09).

**Vorschlag L4a:** Den Schutz dieser drei Tabellen so umbauen wie bei den anderen Protokollen: **je Zeile** für Ändern/Löschen, je Anweisung nur noch für „alles leeren“ (TRUNCATE). Die Schutzfunktionen bleiben unverändert. Jede echte Änderung an einem Protokolleintrag bleibt verboten. Ein Konto, das in diesen Protokollen vorkommt, bleibt damit weiter unlöschbar. Für L4 ist das gewollt, weil es eine Spur ist. Für L7 muss es später entschieden werden.

**Stand:** L4a am 20.12.2026 in DEV eingespielt (DB-MIG-2026-E21-L4a), Kontrolle bestanden. Praxistest wiederholt: Test-Einladung gelöscht, Zahlen wie erwartet (DB-DEV-2026-12-20-07).

**Nebenbefund:** Wird bei der Löschung die Mannschaftsrolle entfernt, schreibt `log_team_role_change` einen Eintrag „Rolle entfernt“ ins Rollenprotokoll. Er enthält die Kennung des gelöschten Kontos und läuft mit 12 Monaten ab. E22 löscht seine Lauf-Protokolle bereits selbst nach 365 Tagen; L4 räumt sie zusätzlich ab, das ist unschädlich.
