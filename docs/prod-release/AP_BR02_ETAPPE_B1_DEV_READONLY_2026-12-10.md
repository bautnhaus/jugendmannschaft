# AP-BR02 Etappe B1 – DEV nur lesen: Stand = 8 Migrationsdateien (10.12.2026)

**Freigabe:** Nutzer am 10.12.2026: „Vorschau in DEV funktioniert, Freigabe B1 erteilt“.
**Art:** nur Lesen (SELECT auf Systemkatalog und Migrations-Ledger) in DEV `pzazqvvoruqnqhcorbwx`. Keine Änderung.
**Vorher:** Kurztest B0 in der DEV-App laut Deiner Rückmeldung ok (Vorschau funktioniert).

## Vorgehen

1. Lokaler Wegwerf-Postgres 16: Minimal-Grundschema (`tools/ap-br02-local-sql/schema*.sql`, ohne die dort vorhandenen Stub-Tabellen von `ap_br02_private`, plus `public.clubs`), danach die 8 Migrationen in Reihenfolge. Alle 8 liefen ohne Fehler; die Vorabprüfungen der Dateien griffen wie vorgesehen.
2. Derselbe Fingerabdruck-Abfrage (`tools/ap-br02-local-sql/b1-fingerprint.sql`) lokal und in DEV: je Funktion in `ap_br02_private` und `public.ap_br02_*` die Argumente, md5 des Funktionskörpers, SECURITY DEFINER, search_path, Rückgabetyp und Ausführungsrechte für anon/authenticated/service_role/PUBLIC; je Tabelle Spalten, Prüfregeln, Indizes, Trigger, RLS, Policies und Rechte; Schema-Rechte.

## Ergebnis

- **Gleich:** Gesamt-md5 lokal und DEV `ef844f0bab1afa81df8213591a136165`, je 12 Objekte (1 Schema, 2 Tabellen, 9 Funktionen). Keine zusätzlichen oder fehlenden Objekte.
- Erster Lauf zeigte bei `restore_attempts` einen anderen Index-Hash. Ursache: Fehler in der Abfrage (`order by 1` sortiert nach einer Konstante, Reihenfolge damit zufällig). Die drei Index-Definitionen sind wörtlich gleich; nach Korrektur der Sortierung ist alles gleich.
- **Ledger DEV** (Name → Ausführungszeitpunkt): 
  ap_br02_restore_receipt_attempt_foundation_dev 20261204145315 · ap_br02_restore_receipt_issue_rpc_v1 20261205045216 · ap_br02_restore_receipt_snapshot_v17_dev 20261205172416 · ap_br02_restore_apply_v1 20261207065513 · ap_br02_restore_apply_v1_preserve_timestamps 20261208041813 · ap_br02_restore_apply_v1_training_links 20261208172255 · ap_br02_restore_apply_v1_matchday_players 20261208191844 · ap_br02_restore_apply_v1_discipline 20261208200831 · img_sec_03_superadmin_view_club_assets_dev 20261209202247.
- Funktions-md5 (Körper) zur späteren PROD-Nachprüfung in B4:

| Funktion | md5 Körper | Rechte (API-Rollen) |
|---|---|---|
| ap_br02_private.apply_restore_discipline_rows_v1 | 04ba8bca158f79329de4ebf98c818bda | keine |
| ap_br02_private.apply_restore_preview_receipt_v1 | ea08167096697dd3f2215e32da739333 | keine |
| ap_br02_private.get_restore_attempt_result_v1 | 9ca973704782dc726b55716a876b57b5 | service_role |
| ap_br02_private.issue_restore_preview_receipt_v1 | 61f7d8014fa0286ed59308446a4a0eda | keine |
| ap_br02_private.issue_restore_preview_receipt_v2 | e35bca09c79dbc761b8ecbefffe804c3 | service_role |
| public.ap_br02_apply_restore_preview_receipt_v1 | a324739a7504e5abd7ed9abd1d7a269e | service_role |
| public.ap_br02_get_restore_attempt_result_v1 | 8f646829bfa5843bf163cd45d10f21c9 | service_role |
| public.ap_br02_issue_restore_preview_receipt_v1 | 713b93f85fb302616c76618532dc9d84 | authenticated |
| public.ap_br02_issue_restore_preview_receipt_v2 | 4179095773560a392aa704e7efdfd332 | service_role |

**Bewertung:** B1 bestanden. Die 8 Dateien ergeben genau den DEV-Stand. Sie können in B4 so nach PROD; Nachprüfung dort mit derselben Abfrage (Soll-md5 `ef844f0b…`).
