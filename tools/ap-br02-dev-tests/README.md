# AP-BR02 – DEV-Testskripte (Restore V1)

Hilfsskripte aus RS07 (07./08.12.2026) für Tests gegen **Supabase DEV** (`pzazqvvoruqnqhcorbwx`). Nie gegen PROD verwenden.

**Geheimnisse liegen nicht im Repo.** Alle Skripte lesen sie aus dem Ordner in der Umgebungsvariablen `APBR02_SECRET_DIR`
(z. B. im Scratchpad der Sitzung, Dateirechte 600):

| Datei | Inhalt |
|---|---|
| `accounts.secret.json` | `{ "admin-a": {"id","email","password"}, "trainer-a": …, "admin-b": …, "club-admin": … }` |
| `anon.key` | öffentlicher Anon-/Publishable-Key von DEV |
| `tokens.secret.json` | wird von `login.js` erzeugt |
| `pkg/manifest.json`, `r1.json`, `s5.json`, `backup.zip` | werden von den Skripten erzeugt |

Die Passwörter der Testkonten existierten nur in der Arbeitssitzung vom 07.12.2026. Eine neue Sitzung muss sie
(nach Freigabe) neu setzen. Konten und IDs: `DB_MIGRATION_LOG.md`, DB-DATA-2026-APBR02-RS07.

Netzwerk: Node braucht `NODE_USE_ENV_PROXY=1`, wenn ausgehender Verkehr über einen Proxy läuft.

| Skript | Zweck | Schreibt Fachdaten? |
|---|---|---|
| `login.js` | Anmeldung aller Testkonten, Tokens speichern | nein |
| `rpc.js` | Rollen prüfen (`is_team_admin`, `can_manage_club_context`) | nein |
| `step1.js` | Backup von Testmannschaft A erstellen, Vorschau, Beleg R1 sichern | nein (erzeugt Backup-Audit und Beleg) |
| `neg.js` | Negativtests 1a–4g | nein (Vorschau stellt Belege aus) |
| `t3.js` | Test 3: abgelaufener Beleg (frühestens 30 s nach Ablauf von R1) | nein |
| `s5b.js` | **Echter Restore** in Testmannschaft A inkl. Rollback- und Replay-Test | **ja – nur mit ausdrücklicher Freigabe** |

`s5b.js` setzt voraus, dass vorher Daten in Testmannschaft A fehlen (am 07.12. wurden Spieler `…00e3` und Training `…0102` per REST gelöscht).
