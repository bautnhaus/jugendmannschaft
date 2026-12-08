# AP-BR02 – lokaler SQL-Test der Apply-Funktion

Führt die echte Apply-Funktion (`ap_br02_private.apply_restore_preview_receipt_v1`) gegen einen
**lokalen Wegwerf-Postgres** aus. Die Pläne erzeugt der echte Planer (`src/backup/restore-row-plan.js`).
Kein Zugriff auf Supabase, keine Zugangsdaten.

- `schema.sql`: Minimal-Nachbau der benötigten Tabellen (Anwesenheit/Zu-/Absagen exakt wie DEV-Schema-Lesung 08.12.2026).
- `run.ts`: 10 Szenarien (Erfolg, fehlende Bestätigung, zwischenzeitliche Änderung, fremde Mannschaft, manipulierte Pläne, alter Plan, Rollback, Basisstand).
- `schema-matchday.sql`: Nominierungen samt der vier echten Trigger-Funktionen (wörtlich aus der DEV-Schema-Lesung 08.12.2026).
- `run-matchday.ts`: 14 Prüfungen für Restore V2 Schritt 4 (Weglassen inaktiv/gesperrt, Folgen mit Audit, Manipulationen, alter Plan, Rollback).

Start (Beispiel, PostgreSQL 16 lokal):

```sh
D=/var/tmp/apbr02pg; mkdir -p $D && chown postgres $D
su postgres -c "/usr/lib/postgresql/16/bin/initdb -D $D/data -A trust && /usr/lib/postgresql/16/bin/pg_ctl -D $D/data -o '-p 55432 -k $D' -l $D/log start"
deno run --allow-run --allow-read --allow-env tools/ap-br02-local-sql/run.ts
deno run --allow-run --allow-read --allow-env tools/ap-br02-local-sql/run-matchday.ts
```

Die Datenbanken `s1` … `s10` bzw. `m1` … `m14` werden bei jedem Lauf neu angelegt.
