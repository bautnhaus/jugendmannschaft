# E21 / D07 – Paket L4: Erste echte Löschung (Einladungen, eigene Protokolle)

- **Status:** Entwurf. Lokal (PostgreSQL 16) grün, 31 Prüfschritte. CI (PostgreSQL 17.6) grün (Lauf 50673319433). **Funktionen in DEV seit 20.12.2026 (DB-MIG-2026-E21-L4), Praxistest in DEV **bestanden** (DB-DEV-2026-12-20-07, Sichtprüfung in der App: „Test-Person ist weg“); **in PROD eingespielt 20.12.2026** (DB-MIG-2026-E21-L4-L4a-PROD), PROD-Trockenlauf 20.12.2026: nichts fällig (DB-PROD-2026-12-20-01); Plan: `docs/prod-release/E21_L4_PROD_RELEASE_PLAN_2026-12-20.md`.**
- **Löscht wirklich** – aber nur bei einem Aufruf mit `true` und den Zahlen aus dem freigegebenen Trockenlauf.
- **Grundlage:** `KONZEPT.md` (Entscheidungen L4-F1 bis L4-F5), D07 Zeilen „Einladungen“, „Rollen- und Berechtigungsänderungen“, „Sicherheits- und Zugriffsprotokolle“, Zusatzregel 5. Voraussetzung: L1 und L2.

## Inhalt

| Neu | Zweck |
|---|---|
| `e21_private.retention_run_l4(p_live, p_expected)` | `false` (Standard): zählt nur, protokolliert `dry_run`. `true`: löscht, wenn die Zahlen genau `p_expected` entsprechen, sonst Abbruch ohne Löschung; protokolliert `live`. |
| `e21_private.l4_account_has_traces(user)` | Prüft, ob ein Konto Spuren außerhalb der Einladung hat (alle Fremdschlüssel auf Konten außer den Einladungs-Tabellen, dazu Rollenprotokoll als Handelnder und Superadmin-Sicherung). |

Beide nur für das System; keine Rechte für `anon`, `authenticated`, `service_role`.

## Kategorien

| Schlüssel | Regel | Wird gelöscht |
|---|---|---|
| `einladung_90t_loeschbar` | eingeladen vor > 90 Tagen, nie bestätigt, nie angemeldet, kein Superadmin, keine Sperre (Konto oder Mannschaft), keine Spuren | Konto mit Profil, Vereins-/Mannschaftszuordnung, Rollen (auch `club_member_roles`), Kontext, eigenen Benachrichtigungen |
| `einladung_unklar` | wie oben, aber mit Spuren | nichts (nur gezählt; L4-F3) |
| `protokoll_12m_wiederherstellung_versuche` | `committed_at` > 12 Monate, keine Sperre (Mannschaft/Konto) | ja |
| `protokoll_12m_wiederherstellung_belege` | `created_at` > 12 Monate, keine Sperre, kein verbleibender Versuch verweist darauf | ja |
| `protokoll_12m_rollenaenderungen` | `team_role_change_log.changed_at` > 12 Monate, Mannschaft nicht gesperrt | ja |
| `protokoll_12m_e22_laeufe`, `protokoll_12m_e21_laeufe` | `ran_at` > 12 Monate | ja |

Rollenprotokoll-Einträge, in denen ein gelöschtes Konto nur **betroffen** ist, bleiben stehen und laufen mit ihren 12 Monaten ab. `deleted_records` bleibt leer (Konten und Protokolle werden nicht wiederhergestellt).

## Aufruf (nur nach Freigabe)

```sql
select e21_private.retention_run_l4();                       -- Trockenlauf
select e21_private.retention_run_l4(true, '<Zahlen aus dem freigegebenen Trockenlauf>'::jsonb);
```

## Dateien

| Datei | md5 |
|---|---|
| `migration_draft.sql` | `f22a7090a98abaa05461e6476e436843` |
| `rollback_draft.sql` | `c8819b37a5015f7e475e1cfeb25be6a4` |
| `test/run.sh`, `test/bootstrap.sql`, `test/testdata.sql`, `test/assertions.sql` | isolierte Prüfung auf Basis E24 1a/2a + L1 + L2; Konto-Verweise wie DEV (DB-READ-2026-12-20-04/-05) |

## Geprüft (isoliert)

Rechte; Trockenlauf zählt jede Kategorie und ändert nichts; Protokoll nur mit Zahlen; echter Lauf ohne Zahlen, mit abweichender Zahl und mit leerem Schalter bricht ab und löscht nichts; echter Lauf löscht genau: fällige Einladung samt Profil, Zuordnung, Rollen ohne Fremdschlüssel, Kontext, Benachrichtigung, Fristdatum; bleibt: nicht fällig, angenommen, angemeldet, Konto gesperrt, Mannschaft gesperrt, Superadmin, fünf Arten von Spuren, nie eingeladen, alle übrigen Konten; Belege mit jüngerem Versuch, neue und gesperrte Protokolle bleiben; Löschliste bleibt leer; zweiter Lauf findet nichts mehr; aufgehobene Sperre wirkt; Rückweg vor L4 abgelehnt, zweite Ausführung abgebrochen, Rückweg entfernt nur L4, erneute Ausführung.

## Rückweg

`rollback_draft.sql` entfernt nur die beiden L4-Funktionen. **Bereits Gelöschtes kommt nicht zurück.**

## Vorab in DEV gelesen

DB-READ-2026-12-20-07: `postgres` darf in `auth.users` löschen; keine Konto-Verweise aus `storage`. In PROD Teil der Vorprüfung.
