# E06 Teambildung – lokaler SQL-Test (DB-MIG-2026-E06-TF1)

Prüft die neue Tabelle `public.team_formation_modes` samt Zugriffsregeln gegen einen **lokalen Wegwerf-Postgres**.
Kein Zugriff auf Supabase. `schema.sql` baut nur das Nötigste nach (Rollen, `auth.uid()`, Mannschaften,
Trainings, Spieltage, `is_team_member`, `has_selected_team_context`, Superadmin-Rolle).

```sh
D=/var/tmp/e06pg; mkdir -p $D && chown postgres $D
su postgres -c "/usr/lib/postgresql/16/bin/initdb -D $D/data -A trust && /usr/lib/postgresql/16/bin/pg_ctl -D $D/data -o '-p 55433 -k $D' -l $D/log start"
P="psql -h $D -p 55433 -U postgres -q -X"; $P -c "create database e06"
$P -d e06 -v ON_ERROR_STOP=1 -f tools/e06-local-sql/schema.sql
$P -d e06 -v ON_ERROR_STOP=1 -f supabase/migrations/20261219120000_e06_team_formation_modes_dev.sql
$P -d e06 -t -A -f tools/e06-local-sql/test.sql
$P -d e06 -v ON_ERROR_STOP=1 -f supabase/rollback/20261219120000_e06_team_formation_modes_dev_rollback.sql
```

Ergebnis 19.12.2026: 12 von 12 Prüfungen OK, Rückweg entfernt die Tabelle, andere Tabellen unverändert.
