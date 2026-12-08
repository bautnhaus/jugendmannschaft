# AP-BR02 – lokaler SQL-Test der Apply-Funktion

Führt die echte Apply-Funktion (`ap_br02_private.apply_restore_preview_receipt_v1`) gegen einen
**lokalen Wegwerf-Postgres** aus. Die Pläne erzeugt der echte Planer (`src/backup/restore-row-plan.js`).
Kein Zugriff auf Supabase, keine Zugangsdaten.

- `schema.sql`: Minimal-Nachbau der benötigten Tabellen (Anwesenheit/Zu-/Absagen exakt wie DEV-Schema-Lesung 08.12.2026).
- `run.ts`: 10 Szenarien (Erfolg, fehlende Bestätigung, zwischenzeitliche Änderung, fremde Mannschaft, manipulierte Pläne, alter Plan, Rollback, Basisstand).

Start (Beispiel, PostgreSQL 16 lokal):

```sh
D=/var/tmp/apbr02pg; mkdir -p $D && chown postgres $D
su postgres -c "/usr/lib/postgresql/16/bin/initdb -D $D/data -A trust && /usr/lib/postgresql/16/bin/pg_ctl -D $D/data -o '-p 55432 -k $D' -l $D/log start"
deno run --allow-run --allow-read --allow-env tools/ap-br02-local-sql/run.ts
```

Die Datenbanken `s1` … `s10` werden bei jedem Lauf neu angelegt.
