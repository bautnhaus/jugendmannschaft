#!/usr/bin/env bash
# E21 Paket L2: Ablauf der isolierten Prüfung (lokal und in der CI).
# Erwartet PG*-Umgebungsvariablen und eine leere Datenbank.
set -euo pipefail
cd "$(dirname "$0")/../../../.."
DIR=docs/e21-loeschfristen/l2
L1=docs/e21-loeschfristen/l1
Q="psql -v ON_ERROR_STOP=1 -q"

# Ausgangsstand: E24 1a + 2a, L1 (wie DEV/PROD), Ergänzungen und Testdaten
$Q -f docs/e24-paket-2a/test/bootstrap.sql
$Q -f docs/e24-paket-1a/migration_draft.sql
$Q -f docs/e24-paket-2a/migration_draft.sql
$Q -f $L1/test/bootstrap.sql
$Q -f $L1/migration_draft.sql
$Q -f $DIR/test/bootstrap.sql
$Q -f $DIR/test/testdata.sql
echo "OK Ausgangsstand (mit L1)"

if $Q -f $DIR/rollback_draft.sql 2>/dev/null; then echo "FEHLER: Rückweg ohne L2 ausgeführt"; exit 1; fi
echo "OK Rückweg vor L2 abgelehnt"
$Q -f $DIR/migration_draft.sql
echo "OK Migration ausgeführt"
if $Q -f $DIR/migration_draft.sql 2>/dev/null; then echo "FEHLER: zweite Ausführung nicht abgebrochen"; exit 1; fi
echo "OK zweite Ausführung abgebrochen"
$Q -f $DIR/test/assertions.sql
echo "OK Prüfungen nach der Migration"

# Rückweg verweigert, solange gelöschte Kennungen existieren (T05)
if $Q -f $DIR/rollback_draft.sql 2>/dev/null; then echo "FEHLER: Rückweg trotz gelöschter Kennungen"; exit 1; fi
echo "OK Rückweg mit gelöschten Kennungen abgelehnt"
psql -q -c "delete from e21_private.deleted_records"
$Q -f $DIR/rollback_draft.sql
test "$(psql -Atc "select count(*) from pg_tables where schemaname='e21_private'")" = "2" || { echo "FEHLER: Rückweg entfernt nicht genau L2"; exit 1; }
test "$(psql -Atc "select count(*) from pg_trigger where tgname like 'e21_%'")" = "6" || { echo "FEHLER: L1-Trigger fehlen nach Rückweg"; exit 1; }
echo "OK Rückweg entfernt nur L2, L1 bleibt"
$Q -f $DIR/migration_draft.sql
echo "OK erneut ausgeführt"
echo "ALLE PRÜFUNGEN BESTANDEN"
