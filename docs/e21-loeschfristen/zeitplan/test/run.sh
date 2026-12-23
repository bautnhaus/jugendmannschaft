#!/usr/bin/env bash
# E21 Wochenprüfung: Ablauf der isolierten Prüfung (lokal und in der CI).
# Erwartet PG*-Umgebungsvariablen und eine leere Datenbank.
set -euo pipefail
cd "$(dirname "$0")/../../../.."
DIR=docs/e21-loeschfristen/zeitplan
L1=docs/e21-loeschfristen/l1
L2=docs/e21-loeschfristen/l2
L4=docs/e21-loeschfristen/l4
L4A=docs/e21-loeschfristen/l4a
L6A=docs/e21-loeschfristen/l6a
L7=docs/e21-loeschfristen/l7
Q="psql -v ON_ERROR_STOP=1 -q"

# Ausgangsstand wie DEV/PROD: E24 1a + 2a, L1, L2, L4a, L4, L6a, L7 (ohne deren Testdaten)
$Q -f docs/e24-paket-2a/test/bootstrap.sql
$Q -f docs/e24-paket-1a/migration_draft.sql
$Q -f docs/e24-paket-2a/migration_draft.sql
$Q -f $L1/test/bootstrap.sql
$Q -f $L1/migration_draft.sql
$Q -f $L2/test/bootstrap.sql
$Q -f $L2/migration_draft.sql
$Q -f $L4/test/bootstrap.sql
$Q -f $L4A/test/bootstrap.sql
$Q -f $L4A/migration_draft.sql
$Q -f $L4/migration_draft.sql
$Q -f $L6A/test/bootstrap.sql
$Q -f $L6A/migration_draft.sql
$Q -f $L7/test/bootstrap.sql
$Q -f $L7/migration_draft.sql
echo "OK Ausgangsstand (L1, L2, L4a, L4, L6a, L7 wie DEV/PROD)"

if $Q -f $DIR/rollback_draft.sql 2>/dev/null; then echo "FEHLER: Rückweg ohne Wochenprüfung ausgeführt"; exit 1; fi
echo "OK Rückweg vor der Migration abgelehnt"
$Q -f $DIR/migration_draft.sql
echo "OK Migration ausgeführt"
if $Q -f $DIR/migration_draft.sql 2>/dev/null; then echo "FEHLER: zweite Ausführung nicht abgebrochen"; exit 1; fi
echo "OK zweite Ausführung abgebrochen"

psql -v ON_ERROR_STOP=1 -q -f $DIR/test/assertions.sql 2>&1 | sed -n 's/.*NOTICE:  //p'
echo "OK Prüfungen nach der Migration"

$Q -f $DIR/rollback_draft.sql
test "$(psql -Atc "select count(*) from pg_proc where proname = 'e21_weekly_check'")" = "0" || { echo "FEHLER: Rückweg entfernt die Funktion nicht"; exit 1; }
test "$(psql -Atc "select count(*) from pg_proc where proname in ('retention_dry_run','retention_run_l4','retention_run_l6a','e21_l6a_photo_plan','e21_l7_plan')")" = "5" || { echo "FEHLER: Rückweg hat andere Läufe entfernt"; exit 1; }
echo "OK Rückweg entfernt nur die Wochenprüfung"
$Q -f $DIR/migration_draft.sql
echo "OK erneut ausgeführt"
echo "ALLE PRÜFUNGEN BESTANDEN"
