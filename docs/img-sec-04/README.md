# IMG-SEC-04 – Spielerfotos für Vereinsadmins im Mannschaftskontext

**Status:** In DEV ausgeführt am 13.12.2026 (Ledger `20261213210658`, DB-MIG-2026-IMG-SEC-04). PROD nicht ausgeführt.

## Problem
Ein Vereinsadmin öffnet über **Mehr → Verein / Mannschaft** eine Mannschaft seines Vereins. Er sieht die Spieler, aber deren Fotos nicht: Statt des Fotos erscheint ein leerer Kreis. Er kann dort auch keine Fotos hochladen, ändern oder löschen.

Ursache (lesend in DEV geprüft am 13.12.2026): Die Storage-Regeln für `player-photos` nutzen `private.can_manage_player_photo`. Diese prüft nur `public.is_team_member`. Das sind eingetragene Mannschaftsmitglieder und Superadmins im Kontext, aber keine Vereinsadmins im Kontext. Spielerdaten, Termine und Sperren sind dagegen zusätzlich über `public.has_selected_team_context` freigegeben. Diese Prüfung schließt Vereinsadmins im Kontext ein.

## Änderung
Eine Bedingung in `private.can_manage_player_photo` wird ergänzt:

`public.is_team_member(p_team_id)` → `(public.is_team_member(p_team_id) or public.has_selected_team_context(p_team_id))`

Für Fotos gilt damit dieselbe Grenze wie für die übrigen Spielerdaten.

**Unverändert bleiben:**
- `is_team_member` und `has_selected_team_context`
- die vier Storage-Policies, die Buckets und die Dateien
- die Pfadprüfung: Der Spieler muss zur Mannschaft im Pfad gehören.
- die Rechte der Funktion: `authenticated` ja, `anon` nein

Die App (`index.html`) und die Foto-Funktion aus E24 Paket 3b brauchen keine Änderung.

## Sicherheit
- **Preflight:** prüft wortgleich per md5 die bisherige Funktion (`73ee8985…`) und beide Hilfsfunktionen. Außerdem prüft er, dass genau vier Foto-Policies diese Funktion nutzen. Bei Abweichung oder einem zweiten Lauf bricht er ab, und es ändert sich nichts.
- **Postflight:** neue md5 `24e04bee96ccc7ee79639b073803d463`; die Rechte sind unverändert.
- **Rückweg** (`rollback_draft.sql`): läuft nur auf dem IMG-SEC-04-Stand und stellt die bisherige Funktion wortgleich wieder her. Dateien und Daten bleiben unberührt.

## Tests (`test/`)
`bootstrap.sql` bildet die Funktionen und Policies wortgleich zu DEV nach. Die md5-Werte der Nachbildung sind mit dem DEV-Text abgeglichen.

| Nr. | Prüfung | vorher | nachher |
|---|---|---|---|
| P01 | Trainer der Mannschaft sieht Foto | ja | ja |
| P02 | Vereinsadmin im Kontext sieht Foto | nein | **ja** |
| P03 | Vereinsadmin ohne geöffnete Mannschaft | nein | nein |
| P04 | Vereinsadmin eines fremden Vereins mit Kontext | nein | nein |
| P05 | Vereinsmitglied ohne Adminrolle mit Kontext | nein | nein |
| P06/P07 | Superadmin mit / ohne Kontext | ja / nein | ja / nein |
| P08/P09 | fremder Nutzer / nicht angemeldet | nein | nein |
| P10 | Vereinsadmin im Kontext lädt hoch | nein | **ja** |
| P11 | … in eine andere Mannschaft | nein | nein |
| P12 | Spieler einer anderen Mannschaft im Ordner | nein | nein |
| P13 | Vereinsadmin ohne Kontext lädt hoch | nein | nein |
| P14 | Trainer lädt hoch | ja | ja |
| P15 | Vereinsadmin im Kontext löscht | nein | **ja** |
| P16 | fremder Vereinsadmin löscht | nein | nein |
| P17 | Policies, Rechte, Hilfsfunktionen, Dateien unverändert | ✓ | ✓ |

Ablauf der CI (`.github/workflows/img-sec-04-ci.yml`, PostgreSQL 17.6):
1. Ursprungsverhalten prüfen.
2. Der Rückweg muss vor der Migration abgelehnt werden.
3. Migration ausführen, danach die Prüfungen.
4. Ein zweiter Lauf muss abgelehnt werden.
5. Rückweg ausführen, danach das Ursprungsverhalten prüfen.
6. Migration erneut ausführen und erneut prüfen.

## Nebenbefund: Vereinsadmin-Prüfung ohne Vereinsbezug – geprüft, kein Handlungsbedarf
`has_selected_team_context` prüft die Rolle `club_admin` ohne Vereinsbezug, weil `club_member_roles` keine Vereinsspalte hat.

**Lesend in DEV geprüft am 14.12.2026** (mit Freigabe des Nutzers):
- `club_members` hat `PRIMARY KEY (user_id)`. Jeder Nutzer gehört also höchstens einem Verein an.
- `club_member_roles` hängt per Fremdschlüssel (`ON DELETE CASCADE`) an genau dieser Mitgliedschaft.
- Heute gibt es 0 Nutzer in mehreren Vereinen.
- `user_team_context` hat für `authenticated` keine Schreibrechte, nur die Policy `user_team_context_select_self` (lesen, nur den eigenen Eintrag).
- Der Kontext entsteht nur über `select_team_context`. Diese Funktion lässt nur Superadmins und Vereinsadmins genau des Vereins der Mannschaft zu.

**Ergebnis:** Die Lücke ist nicht ausnutzbar. Es besteht kein Handlungsbedarf.

**Merkpunkte:**
- Erlaubt KADAssist später mehrere Vereine pro Person, müssen alle Vereinsadmin-Prüfungen den Verein ausdrücklich mitprüfen. Betroffen sind unter anderem Fotos, Spielerdaten und Wiederherstellung.
- PROD wurde nicht gelesen. Der Aufbau soll laut AP02-PROD-Preflight gleich sein. Vor der PROD-Fassung von IMG-SEC-04 wird er lesend mitgeprüft.

## PROD
Noch nicht vorbereitet. Vor einer PROD-Fassung müssen die drei Funktionen und die Policies in PROD lesend geprüft werden. Laut IMG-SEC-Audit können sie dort abweichen.
