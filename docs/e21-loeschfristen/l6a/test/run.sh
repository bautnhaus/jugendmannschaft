#!/usr/bin/env bash
# E21 Paket L6a: Ablauf der isolierten Prüfung (lokal und in der CI).
# Erwartet PG*-Umgebungsvariablen und eine leere Datenbank.
set -euo pipefail
cd "$(dirname "$0")/../../../.."
DIR=docs/e21-loeschfristen/l6a
L1=docs/e21-loeschfristen/l1
L2=docs/e21-loeschfristen/l2
Q="psql -v ON_ERROR_STOP=1 -q"

# Ausgangsstand: E24 1a + 2a, L1, L2 (wie DEV/PROD), Dateispeicher und Testdaten
$Q -f docs/e24-paket-2a/test/bootstrap.sql
$Q -f docs/e24-paket-1a/migration_draft.sql
$Q -f docs/e24-paket-2a/migration_draft.sql
$Q -f $L1/test/bootstrap.sql
$Q -f $L1/migration_draft.sql
$Q -f $L2/test/bootstrap.sql
$Q -f $L2/migration_draft.sql
$Q -f $DIR/test/bootstrap.sql
$Q -f $DIR/test/testdata.sql
echo "OK Ausgangsstand (mit L1 und L2, Dateispeicher wie DEV)"

if $Q -f $DIR/rollback_draft.sql 2>/dev/null; then echo "FEHLER: Rückweg ohne L6a ausgeführt"; exit 1; fi
echo "OK Rückweg vor L6a abgelehnt"
$Q -f $DIR/migration_draft.sql
echo "OK Migration ausgeführt"
if $Q -f $DIR/migration_draft.sql 2>/dev/null; then echo "FEHLER: zweite Ausführung nicht abgebrochen"; exit 1; fi
echo "OK zweite Ausführung abgebrochen"

$Q -f $DIR/test/assertions.sql
echo "OK Prüfungen nach der Migration"

$Q -f $DIR/rollback_draft.sql
test "$(psql -Atc "select count(*) from pg_proc where proname in ('retention_run_l6a','e21_l6a_photo_plan','e21_l6a_photo_finish')")" = "0" || { echo "FEHLER: Rückweg entfernt L6a nicht"; exit 1; }
test "$(psql -Atc "select count(*) from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname='e21_private' and p.proname='retention_dry_run'")" = "1" || { echo "FEHLER: L2 fehlt nach Rückweg"; exit 1; }
echo "OK Rückweg entfernt nur L6a, L1 und L2 bleiben"
$Q -f $DIR/migration_draft.sql
echo "OK erneut ausgeführt"
echo "ALLE PRÜFUNGEN BESTANDEN"
