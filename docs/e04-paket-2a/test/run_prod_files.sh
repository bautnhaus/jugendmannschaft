#!/usr/bin/env bash
# E04 Paket 2a: Prüfung der PROD-Dateien (Migration und Rückweg aus supabase/), Variante PROD.
# Ausgangslage: Mannschaftsformular-Funktionen im PROD-Text (aus dem PROD-Rückweg übernommen).
# Erwartet PG*-Umgebungsvariablen und eine leere Datenbank. Kein Zugriff auf DEV oder PROD.
set -euo pipefail
cd "$(dirname "$0")/../../.."
D1=docs/e04-paket-1a
D=docs/e04-paket-2a
MIG=supabase/migrations/20261221150000_e04_paket_2a_events_by_date_prod.sql
RB=supabase/rollback/20261221150000_e04_paket_2a_events_by_date_prod_rollback.sql
T=$(mktemp -d)
Q="psql -v ON_ERROR_STOP=1 -q"

$Q -f $D1/test/bootstrap.sql
$Q -f $D/test/prod_is_team_member.sql
$Q -f $D1/migration_draft.sql
$Q -f $D/test/fixture_2a.sql
sed -n '/^do \$restore\$/,/^\$restore\$;/p' $RB > $T/prod_functions.sql
$Q -f $T/prod_functions.sql
test "$(psql -Atc "select md5(pg_get_functiondef('public.admin_create_team(uuid,text,integer,text,text,text,uuid)'::regprocedure))||' '||md5(pg_get_functiondef('public.admin_update_team_details(uuid,text,integer,text,text,text)'::regprocedure))")" \
  = "b213fdd024fbc93cf7f238a6e0559c23 925cd80c52416d5600d8c68cfb28994c" || { echo "FEHLER: Ausgangslage nicht PROD-Text"; exit 1; }
echo "OK Ausgangslage: Funktionen im PROD-Text (Prüfsummen wie PROD)"

if $Q -f $RB 2>/dev/null; then echo "FEHLER: Rückweg ohne 2a ausgeführt"; exit 1; fi
echo "OK PROD-Rückweg vor 2a abgelehnt"
$Q -f $MIG
echo "OK PROD-Migration ausgeführt (Preflight akzeptiert PROD-Prüfsummen, Postflight bestanden)"
$Q -f $D/test/assertions.sql
echo "OK Prüfungen nach der Migration"
if $Q -f $RB 2>/dev/null; then echo "FEHLER: Rückweg trotz überführtem Verein"; exit 1; fi
echo "OK PROD-Rückweg mit überführtem Verein abgelehnt"
psql -q -c "delete from public.club_season_migration"
$Q -f $RB
sed -e "s/2b9f93190f78bf94008c64eabda75eb4/b213fdd024fbc93cf7f238a6e0559c23/" -e "s/614a0afccd027824bffa9091912ac77f/925cd80c52416d5600d8c68cfb28994c/" \
  -e "s/wörtlich wie vorher/wörtlich wie vorher (PROD-Text)/" $D/test/rollback_assertions.sql > $T/rollback_assertions_prod.sql
$Q -f $T/rollback_assertions_prod.sql
echo "OK PROD-Rückweg entfernt 2a vollständig und stellt den PROD-Text wieder her"
$Q -f $MIG
echo "OK erneut ausgeführt"
echo "ALLE PRÜFUNGEN BESTANDEN"
