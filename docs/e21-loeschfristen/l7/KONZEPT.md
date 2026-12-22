# E21 / D07 – Paket L7: Konten löschen (Konzept)

- **Stand:** 21.12.2026
- **Status:** Konzept **entschieden am 21.12.2026** („Ich folge deiner Empfehlung“): L7-F1 bis L7-F10 wie vorgeschlagen. DEV-Lesen erledigt (§7). **Entwurf liegt vor** (`README.md`), nicht in DEV, nicht in PROD.
- **Grundlage:**
  - D07 Zeile „Trainer- und Mitgliederkonten“: 30 Tage nach Ende der letzten Berechtigung.
  - D07 Zeile „Spielerfotos und Profilbilder“: 30 Tage.
  - D07 Zusatzregeln 2, 3, 5 und 7.
  - Fristdatum aus L1: `e21_private.account_access_end.access_ended_at`.
  - Bausteine aus L2, L4 und L6a: Trockenlauf; Sperren (`legal_holds`, Art `user`); echter Lauf nur mit den freigegebenen Zahlen; Edge Function mit GitHub-Ablauf für Dateien.
  - Befunde aus L4 (DB-READ-2026-12-20-04, -07, -09 und -10).
- **Wichtig:** L7 löscht ganze Benutzerkonten. Löschen ist nicht umkehrbar.

## 1. Worum es geht

Wird jemand aus allen Vereinen und Mannschaften entfernt, verliert er sofort alle Rechte (Zusatzregel 2, ist schon so). Sein Konto bleibt aber bestehen: E-Mail-Adresse, Anzeigename, Profilbild und Anmeldedaten. Nach D07 muss es **30 Tage nach dem Ende der letzten Berechtigung** gelöscht werden. Gelöscht wird nur, wenn keine weitere Mitgliedschaft, Rolle oder berechtigte Nutzung mehr besteht (Zusatzregel 3).

Das Datum, ab dem die Frist läuft, sammelt L1 seit dem 19.12.2026 (`access_ended_at`). In PROD kann deshalb frühestens ab dem **18.01.2027** ein Konto fällig werden.

Nicht Teil von L7:
- **Nie angenommene Einladungen** löscht schon L4.
- **Eine eigene Funktion „Konto löschen“** für Nutzer in der App ist ein eigenes Thema.

## 2. Was beim Löschen eines Kontos passiert (Befund aus L4)

| Was | Wo | Folge |
|---|---|---|
| wird mitgelöscht | Profil, Vereins- und Mannschaftszuordnung, Rollen, gewählte Mannschaft/Verein, **Trainer an Trainings und Spieltagen**, eigene Benachrichtigungen, Fristdatum | gewollt; Trainer-Einträge siehe L7-F3 |
| Verweis wird geleert | in PROD 23 Spalten „angelegt von“, „geändert von“, „abgeschlossen von“ usw. | die Vereinsdaten bleiben, nur der Verweis auf die Person wird leer (L7-F2) |
| Löschen wird blockiert, Protokolle mit Schreibschutz | z. B. Protokolle zu Saisonabschluss, Sperren, Verhalten, Nominierungserinnerungen, Wechseln (genaue Liste aus dem DEV-Lesen, §5) | ein Konto, das dort als Handelnder steht, lässt sich heute **nicht** löschen (L7-F4) |
| Löschen wird verweigert | Wiederherstellungs-Protokolle (`restore_attempts`, `restore_receipts`, `ON DELETE RESTRICT`) | wer eine Wiederherstellung gemacht hat, ist bis zu 12 Monate unlöschbar (L7-F5) |
| ohne feste Verknüpfung | `club_member_roles` (muss L7 selbst mitlöschen); Rollenprotokoll (bleibt, läuft nach 12 Monaten ab, L4); alte Superadmin-Sicherungstabelle (L7-F8) | |
| Datei im Speicher | Profilbild im Speicher `profile-avatars`, Ordner `<Konto-Kennung>/` (Format `avatar-<Zeit>.jpg/png/webp`) | die Datenbank darf die Datei nicht selbst löschen (Supabase-Schutz, wie bei L6a) → Edge Function (L7-F6) |

## 3. Vorschlag

1. **Fällig ist ein Konto, wenn alles zutrifft:**
   - Die letzte Berechtigung endete vor mehr als 30 Tagen.
   - Es besteht heute keine Mitgliedschaft und keine Rolle (Kontrolle zur Sicherheit).
   - Es ist kein Superadmin.
   - Es gibt keine Sperre.
   - Kein offener Grund zur Klärung (siehe L7-F1 und L7-F8).
2. **Erst die Datei, dann das Konto** (wie L6a): Die Edge Function löscht zuerst das Profilbild bzw. den ganzen Ordner des Kontos. Danach löscht die Datenbank das Konto. Schlägt das Löschen der Datei fehl, bleibt das Konto stehen und wird beim nächsten Lauf erneut erfasst.
3. **Protokolle bleiben, nur der Verweis auf das Konto wird leer:** Das gilt für die Vereinsdaten (L7-F2), die schreibgeschützten Protokolle (L7-F4) und die Wiederherstellungs-Protokolle (L7-F5). Die Protokolle selbst laufen mit ihren eigenen Fristen ab (L4, L5).
4. **Ablauf wie bei L6a:**
   - Trockenlauf zählt nur.
   - Der echte Lauf arbeitet nur mit genau den freigegebenen Zahlen.
   - Das Protokoll enthält nur Anzahlen, keine Namen und keine E-Mail-Adressen.
   - Kein Zeitplan; jeder Lauf nur auf Deine Freigabe.
5. **Keine Änderung an der App.**

## 4. Fragen an Dich (Entscheidung nötig)

| Nr. | Frage | Mein Vorschlag |
|---|---|---|
| L7-F1 | Konten **ohne Fristdatum** (sie hatten nie eine Berechtigung, sind aber keine offene Einladung): löschen oder nur zählen? | **Nur zählen** (`konto_unklar`), wie bei L4; danach im Einzelfall klären |
| L7-F2 | Dürfen beim Löschen die Verweise „angelegt von / geändert von“ in den Vereinsdaten **leer** werden? | **Ja.** Die Daten bleiben, nur die Person dahinter ist nicht mehr erkennbar |
| L7-F3 | Dürfen die Einträge „**Trainer an Training/Spieltag**“ der Person mit dem Konto verschwinden (so ist die Datenbank heute gebaut)? | **Ja.** Training und Spieltag bleiben; es fehlt nur der Name des ehemaligen Trainers |
| L7-F4 | Steht das Konto in einem **schreibgeschützten Protokoll**: A) warten, bis das Protokoll nach seiner eigenen Frist gelöscht wird (bis zu 3 Jahre nach Saisonende), oder B) einen Ausnahmeweg nur für die Löschfunktion bauen, der den Verweis auf das Konto leert? | **B**, gemeinsam mit dem Ausnahmeweg aus L5-F4 (ein Weg für beide Pakete). Eine Namenskopie im Protokoll bleibt bis zur Frist des Protokolls (juristisch zu prüfen, §6) |
| L7-F5 | **Wiederherstellungs-Protokolle** verhindern heute das Löschen: A) warten, bis sie nach 12 Monaten weg sind, B) sie für dieses Konto früher löschen, oder C) die Verknüpfung so ändern, dass nur der Verweis leer wird? | **C.** Das Protokoll bleibt bis zu seinen 12 Monaten erhalten, aber ohne Verweis auf das gelöschte Konto |
| L7-F6 | **Profilbilder:** Mit dem Konto den ganzen Ordner im Speicher löschen? Und außerdem alte, längst **ersetzte Profilbilder** aktiver Nutzer nach 30 Tagen löschen? | **Ja, beides.** Ersetzte Bilder werden sonst nie gelöscht |
| L7-F7 | **Wer startet den Lauf?** | Wie L6a-F7: eine eigene Edge Function `e21-retention-accounts` mit GitHub-Ablauf „E21 Kontolauf“, nur von Hand nach Freigabe; dazu ein **eigener neuer Schlüssel** |
| L7-F8 | Steht ein Konto noch in der alten **Superadmin-Sicherungstabelle** (`ap02_release_private.superadmin_membership_backup`)? | **Nur zählen** (`konto_unklar`). Die Tabelle klären wir vor L7 in PROD gesondert (lesen, dann entscheiden, ob sie weg kann). **Geklärt 22.12.2026:** PROD gelesen (DB-READ-2026-12-22-01: 1 Zeile vom 20.11.2026, gehört zum aktiven Superadmin, AP02 nicht zurückgedreht); Entscheidung Product Owner **A – Tabelle bleibt vorerst** (Rückweg AP02 bleibt möglich; über das Löschen wird beim Abschluss von AP02 gesondert entschieden). Aufbewahrung ohne festes Ende juristisch zu prüfen (`docs/legal/OFFENE_PUNKTE_RECHT.md`) |
| L7-F9 | **PROD-Testverein** und Deine eigenen Konten? | Wie L4-F4: im PROD-Trockenlauf sichtbar machen. Wenn nötig, vorher eine Sperre setzen. Superadmins werden nie gelöscht |
| L7-F10 | Soll die Person **vor dem Löschen eine E-Mail** bekommen? | **Vorerst nein**, keine neue Mail-Funktion. Juristisch zu prüfen (§6) |

## 5. Ablauf (je Umgebung, jeder Schritt mit eigener Freigabe)

1. **Lesen in DEV**, nur Aufbau und Anzahlen:
   - die Verweise auf Konten neu erfassen, mit den neuen E04-Spalten;
   - welche schreibgeschützten Protokolle einen Konto-Verweis haben, der beim Löschen leer würde;
   - Ordner und Dateien in `profile-avatars`;
   - Konten nach Zustand: fällig, ohne Datum, Superadmin, mit Wiederherstellungs- oder Protokollspuren;
   - Zeilen in der Superadmin-Sicherungstabelle.
2. **Entwurf** mit Rückweg und isolierten Tests (lokal und CI). Fälle:
   - fällig, noch nicht fällig (29 Tage), neue Rolle bekommen;
   - Superadmin, gesperrt, ohne Datum;
   - mit Profilbild und alten Bildern;
   - mit Protokollspuren und mit Wiederherstellung;
   - Datei-Fehler;
   - zweiter Lauf löscht nichts.
3. **DEV:** Einspielen, Edge Function bereitstellen, Trockenlauf.
4. **DEV-Praxistest** mit einem Test-Konto:
   - Du lädst ein, nimmst die Einladung an, lädst ein Profilbild hoch und entfernst das Konto aus der Mannschaft.
   - Ich setze nach Freigabe nur bei diesem Konto das Fristdatum 31 Tage zurück.
   - Dann folgen der echte Lauf, die Kontrolle in der App und der Nachweis, dass die G-Junioren-Testdaten unverändert sind.
5. **PROD:** eigener Release-Plan (Vorprüfung, Sicherung, Einspielen, Edge Function, Schlüssel, Trockenlauf, Deine Freigabe der Zahlen, ggf. echter Lauf).

**Reihenfolge:** Der Ausnahmeweg (L7-F4) und die Änderung der Verknüpfung (L7-F5) sind Voraussetzungen. Ohne sie bricht jede Löschung eines solchen Kontos ab. Gelöscht würde dabei nichts, aber auch kein anderes Konto im selben Lauf. Darum kommen sie in dasselbe Paket, oder sie werden davor eingespielt (wie L4a vor L4).

## 6. Juristisch zu prüfen

- **Fristbeginn:** Reicht „30 Tage nach Ende der letzten Berechtigung“, wenn die Person sich danach noch anmeldet, aber nichts mehr sehen kann?
- **Namenskopien:** Dürfen Namenskopien und Kennungen des gelöschten Kontos in Protokollen bis zu deren eigener Frist bleiben (L7-F4, L7-F5, Rollenprotokoll 12 Monate)?
- **Trainer-Angaben:** Darf die Angabe „Trainer an Training/Spieltag“ früher verschwinden als die übrigen Saisondaten (L7-F3)?
- **Hinweis vor dem Löschen:** Muss die Person vorher informiert werden (L7-F10)?
- **Sicherungsdateien auf Geräten:** Sie können Namen ehemaliger Trainer enthalten. Sie sind von KadAssist nicht steuerbar (Zusatzregel 7, bereits offen). Konten werden aus einer Sicherung nie wiederhergestellt.

## 7. Ergebnis DEV-Lesen 21.12.2026 (DB-READ-2026-12-21-04)

| Frage | Befund DEV | Folge |
|---|---|---|
| Verweise „leeren“ | 24 Spalten (neu seit L4: drei aus E04) | L7-F2; die Liste wird im Entwurf geprüft, nicht fest eingetragen |
| Schreibschutz | 6 Tabellen: `team_season_closure_audit`, `matchday_early_suspension_reset_audit`, `matchday_nomination_reminder_audit`, `training_behavior_event_audit`, `training_suspension_audit`, `player_team_transfers` | Umfang des Ausnahmewegs (L7-F4) |
| Weitere Trigger | E22-Meldungen nur bei Statuswechsel; E04-Saison-Trigger unschädlich | keine Meldung beim Leeren |
| Konten | 19, davon keines fällig oder ohne Datum; 1 Superadmin; 1 Zeile in der Superadmin-Sicherung | Praxistest braucht ein Test-Konto (§5 Nr. 4); L7-F8 bleibt offen zur Klärung |
| Profilbilder | 4 Dateien, 2 ersetzte (älter als 30 Tage, ohne Verweis) | L7-F6 bestätigt; im ersten echten DEV-Lauf würden diese 2 gelöscht |

## 8. Umsetzung im Entwurf (Abweichungen und Präzisierungen)

- **L7-F4:** Der Ausnahmeweg gilt für **5** Tabellen. `player_team_transfers` erlaubt das Leeren eines Verweises schon selbst (E24) und bleibt unverändert. Erlaubt ist nur, was die Löschfunktion **in derselben Transaktion** für genau dieses Konto vormerkt. Die Schutzfunktionen und ihre Fehlermeldungen bleiben unverändert.
- **L7-F5:** Umgesetzt als „Verweis vor dem Löschen leeren“: `actor_user_id` darf leer sein, die Löschfunktion leert ihn. Die Verknüpfung selbst bleibt auf „verweigern“ (`RESTRICT`). Jeder andere Löschweg, zum Beispiel im Supabase-Dashboard, bleibt damit weiter gesperrt. Das ist strenger als eine geänderte Verknüpfung, das Ergebnis für L7 ist dasselbe.
- **Erneute Prüfung beim Abschluss:** Wird ein Konto zwischen Plan und Abschluss wieder Mitglied, bleibt es stehen. Ein Verweis auf ein inzwischen gelöschtes Bild wird geleert.

