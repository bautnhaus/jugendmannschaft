# E21 / D07 – Paket L2: Trockenlauf, Protokoll, Sperren, Liste gelöschter Kennungen

- **Status:** Entwurf. Lokal (PostgreSQL 16) grün; CI (PostgreSQL 17.6) grün (Lauf 50546163992). **In DEV seit 20.12.2026 (Ledger `20261220042137`), in PROD seit 20.12.2026 (Ledger `20261220053918`).**
- **Löscht nichts, ändert keine App-Tabelle.** Voraussetzung: L1.
- **Grundlage:** D07 §4 (zentraler Löschprozess, datensparsames Protokoll, Ausnahmen/Sperren), Zusatzregel 5, Entscheidungen T03–T05.

## Inhalt

| Neu | Zweck |
|---|---|
| `e21_private.retention_runs` | Protokoll je Lauf: Zeitpunkt, Art (`dry_run`/`live`), Dauer, Anzahlen je Kategorie. Keine Inhalte, keine Namen. |
| `e21_private.legal_holds` | Sperren (Zusatzregel 5) für Spieler, Konto oder Mannschaft; Grund kurz und ohne Personendaten; aufhebbar (`released_at`). |
| `e21_private.deleted_records` | Kennungen nach Frist gelöschter Einträge (T05). Bleibt bis L4 leer; L3 nutzt sie in der Wiederherstellung. |
| `e21_private.retention_dry_run()` | Zählt je Kategorie, was nach D07 fällig wäre, berücksichtigt Sperren, schreibt das Protokoll. Nur für das System aufrufbar. |

## Kategorien des Trockenlaufs

| Schlüssel | D07-Zeile | Regel |
|---|---|---|
| `training_2j_*` | Training | Saisonende älter als 2 Jahre (Trainings, Anwesenheiten, Rückmeldungen, Teameinteilungen, Trainer) |
| `spieltag_3j_*` | Spieltage, Einsätze | Saisonende älter als 3 Jahre (Spieltage, Kader/Einsatz, Anwesenheiten, Trainer) |
| `historie_3j_*` | Sportliche Historie | Saisonende älter als 3 Jahre (Ereignisse, Sperren, Saisonabschlüsse) |
| `unklar_*` | – | Trainings, Spieltage, Ereignisse ohne Saison: nicht fällig, nur gezählt (vor L5 zu klären) |
| `foto_30t_nach_ausscheiden` | Fotos | inaktiv seit > 30 Tagen und Foto vorhanden |
| `notiz_faellig` | Notizen | inaktiv seit > 30 Tagen oder Notiz > 12 Monate unverändert |
| `spieler_3_kalenderjahre` | Stammdaten | ab 1. Januar des vierten Jahres nach dem Ausscheidejahr (Berliner Zeit) |
| `konto_30t_ohne_berechtigung` | Konten | ohne Berechtigung seit > 30 Tagen |
| `einladung_90t_nicht_angenommen` | Einladungen | eingeladen vor > 90 Tagen, nie bestätigt |
| `protokoll_12m_*` | Protokolle | Wiederherstellungs-Belege/-Versuche, E22- und E21-Läufe älter als 12 Monate |
| `sperren_aktiv`, `geloeschte_kennungen` | – | Übersicht |

Sperre einer Mannschaft wirkt auf ihre Trainings, Spieltage, Historie und Spieler.

## Dateien

| Datei | md5 |
|---|---|
| `migration_draft.sql` | `e247f09eea95f86137ed7874027f22ee` |
| `rollback_draft.sql` | `158a131ae9f676fe71ba94d1090240ab` |
| `test/run.sh`, `test/bootstrap.sql`, `test/testdata.sql`, `test/assertions.sql` | isolierte Prüfung auf Basis E24 1a/2a + L1 |

## Geprüft (isoliert)

Rechte (Nutzer können weder Trockenlauf noch Tabellen nutzen); Sperre braucht Grund; Trockenlauf ändert keine Daten; jede Kategorie mit „fällig“, „noch nicht fällig“ und „gesperrt“ (u. a. Kalenderjahr-Grenze 31.12./1.1. in Berliner Zeit); Einträge ohne Saison nur als „unklar“; Protokoll enthält nur Zahlen; zweiter Lauf in derselben Sitzung; Aufheben einer Sperre wirkt; Rückweg vor L2 und bei vorhandenen gelöschten Kennungen abgelehnt; Rückweg entfernt nur L2 (L1 bleibt); erneute Ausführung.

## Rückweg

`rollback_draft.sql` entfernt nur die L2-Objekte. Er verweigert, sobald `deleted_records` Einträge hat (sonst könnte eine Wiederherstellung gelöschte Daten zurückbringen, T05).

## Nicht in L2

Kein Zeitplan (`pg_cron`): Der Trockenlauf wird zunächst nur auf Freigabe aufgerufen. Verwaiste Bilddateien ohne Verweis (L0: 2 in DEV) folgen mit L6a/L7.
