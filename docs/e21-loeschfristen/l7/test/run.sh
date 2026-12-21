#!/usr/bin/env bash
# E21 Paket L7: Ablauf der isolierten Prüfung (lokal und in der CI).
# Erwartet PG*-Umgebungsvariablen und eine leere Datenbank.
set -euo pipefail
cd "$(dirname "$0")/../../../.."
DIR=docs/e21-loeschfristen/l7
L1=docs/e21-loeschfristen/l1
L2=docs/e21-loeschfristen/l2
L4=docs/e21-loeschfristen/l4
L4A=docs/e21-loeschfristen/l4a
L6A=docs/e21-loeschfristen/l6a
Q="psql -v ON_ERROR_STOP=1 -q"

# Ausgangsstand wie DEV/PROD: E24 1a + 2a, L1, L2, L4a, L4, Dateispeicher; dazu L7-Ergänzungen und Testdaten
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
$Q -f $DIR/test/bootstrap.sql
$Q -f $DIR/test/testdata.sql
echo "OK Ausgangsstand (L1, L2, L4a, L4, Protokoll-Schutz und Dateispeicher wie DEV)"

# Ohne L7: Konto mit Protokoll-Spuren lässt sich nicht löschen (nichts gelöscht)
VOR="$(psql -Atc "select count(*) from auth.users")"
if psql -v ON_ERROR_STOP=1 -qc "delete from auth.users where id = '00000000-0000-0000-0000-000000000701'" 2>/dev/null; then echo "FEHLER: Konto ohne L7 gelöscht"; exit 1; fi
test "$(psql -Atc "select count(*) from auth.users")" = "$VOR" || { echo "FEHLER: Abbruch hat gelöscht"; exit 1; }
echo "OK ohne L7: Konto mit Spuren nicht löschbar, nichts gelöscht"

if $Q -f $DIR/rollback_draft.sql 2>/dev/null; then echo "FEHLER: Rückweg ohne L7 ausgeführt"; exit 1; fi
echo "OK Rückweg vor L7 abgelehnt"
$Q -f $DIR/migration_draft.sql
echo "OK Migration ausgeführt"
if $Q -f $DIR/migration_draft.sql 2>/dev/null; then echo "FEHLER: zweite Ausführung nicht abgebrochen"; exit 1; fi
echo "OK zweite Ausführung abgebrochen"

# Auch mit L7 bleibt ein direktes Löschen eines Kontos mit Spuren verweigert (nur die L7-Löschfunktion darf)
if psql -v ON_ERROR_STOP=1 -qc "delete from auth.users where id = '00000000-0000-0000-0000-000000000701'" 2>/dev/null; then echo "FEHLER: Konto am L7-Weg vorbei gelöscht"; exit 1; fi
echo "OK direktes Löschen am L7-Weg vorbei weiter verweigert"

$Q -f $DIR/test/assertions.sql
echo "OK Prüfungen nach der Migration"

$Q -f $DIR/rollback_draft.sql
test "$(psql -Atc "select count(*) from pg_proc where proname in ('e21_l7_plan','e21_l7_finish','l7_null_allowed','l7_account_due')")" = "0" || { echo "FEHLER: Rückweg entfernt L7 nicht"; exit 1; }
test "$(psql -Atc "select count(*) from pg_trigger where not tgisinternal and tgname like '%audit_no_update_delete' and tgtype & 1 = 1")" = "5" || { echo "FEHLER: Rückweg stellt Schutz nicht her"; exit 1; }
test "$(psql -Atc "select count(*) from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname='e21_private' and p.proname='retention_run_l4'")" = "1" || { echo "FEHLER: L4 fehlt nach Rückweg"; exit 1; }
test "$(psql -Atc "select is_nullable from information_schema.columns where table_schema='ap_br02_private' and table_name='restore_attempts' and column_name='actor_user_id'")" = "YES" || { echo "FEHLER: Rückweg setzt NOT NULL trotz leerer Verweise"; exit 1; }
echo "OK Rückweg entfernt nur L7 und stellt den Schutz her (leere Verweise bleiben erlaubt)"
$Q -f $DIR/migration_draft.sql
echo "OK erneut ausgeführt"
echo "ALLE PRÜFUNGEN BESTANDEN"
