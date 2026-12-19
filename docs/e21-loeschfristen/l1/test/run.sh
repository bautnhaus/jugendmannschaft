#!/usr/bin/env bash
# E21 Paket L1: Ablauf der isolierten Prüfung (lokal und in der CI).
# Erwartet PG*-Umgebungsvariablen und eine leere Datenbank.
set -euo pipefail
cd "$(dirname "$0")/../../../.."
DIR=docs/e21-loeschfristen/l1
Q="psql -v ON_ERROR_STOP=1 -q"

# Ausgangsstand: E24-Testumgebung (Paket 1a + 2a) plus team_members
$Q -f docs/e24-paket-2a/test/bootstrap.sql
$Q -f docs/e24-paket-1a/migration_draft.sql
$Q -f docs/e24-paket-2a/migration_draft.sql
$Q -f $DIR/test/bootstrap.sql
$Q -f $DIR/test/before.sql
echo "OK Ausgangsstand"

if $Q -f $DIR/rollback_draft.sql 2>/dev/null; then echo "FEHLER: Rückweg ohne L1 ausgeführt"; exit 1; fi
echo "OK Rückweg vor L1 abgelehnt"
$Q -f $DIR/migration_draft.sql
echo "OK Migration ausgeführt"
if $Q -f $DIR/migration_draft.sql 2>/dev/null; then echo "FEHLER: zweite Ausführung nicht abgebrochen"; exit 1; fi
echo "OK zweite Ausführung abgebrochen"
$Q -f $DIR/test/assertions.sql
echo "OK Prüfungen nach der Migration"

# Rückweg: entfernt nur e21_private und die Trigger; App-Tabellen unverändert
$Q -f $DIR/rollback_draft.sql
test "$(psql -Atc "select count(*) from pg_namespace where nspname='e21_private'")" = "0" || { echo "FEHLER: Schema noch vorhanden"; exit 1; }
test "$(psql -Atc "select count(*) from pg_trigger where tgname like 'e21_%'")" = "0" || { echo "FEHLER: Trigger noch vorhanden"; exit 1; }
echo "OK Rückweg entfernt Schema und Trigger"
$Q -f $DIR/migration_draft.sql
echo "OK erneut ausgeführt"
test "$(psql -Atc "select count(*) from e21_private.player_retention where deactivated_at is not null")" -ge 1 || { echo "FEHLER: Startwerte nach erneuter Ausführung"; exit 1; }
echo "OK Startwerte nach erneuter Ausführung vorhanden"
echo "ALLE PRÜFUNGEN BESTANDEN"
