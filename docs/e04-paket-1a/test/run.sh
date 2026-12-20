#!/usr/bin/env bash
# E04 Paket 1a: Ablauf der isolierten Prüfung (lokal und in der CI).
# Erwartet PG*-Umgebungsvariablen und eine leere Datenbank. Kein Zugriff auf DEV oder PROD.
set -euo pipefail
cd "$(dirname "$0")/../../.."
DIR=docs/e04-paket-1a
Q="psql -v ON_ERROR_STOP=1 -q"

$Q -f $DIR/test/bootstrap.sql
echo "OK Ausgangsstand (wie DEV, Testdaten)"

if $Q -f $DIR/rollback_draft.sql 2>/dev/null; then echo "FEHLER: Rückweg ohne 1a ausgeführt"; exit 1; fi
echo "OK Rückweg vor 1a abgelehnt"

$Q -f $DIR/migration_draft.sql
echo "OK Migration ausgeführt (inkl. Postflight)"
if $Q -f $DIR/migration_draft.sql 2>/dev/null; then echo "FEHLER: zweite Ausführung nicht abgebrochen"; exit 1; fi
echo "OK zweite Ausführung abgebrochen"

$Q -f $DIR/test/assertions.sql
echo "OK Prüfungen nach der Migration"

# Gleichzeitige Anlage überschneidender Saisons im selben Verein (T-03)
psql -q -c "delete from public.club_seasons where name like 'Parallel%'"
( psql -v ON_ERROR_STOP=1 -q -c "begin; insert into public.club_seasons(club_id,name,start_date,end_date) values ('c0000000-0000-0000-0000-00000000000a','Parallel 1','2035-07-01','2036-06-30'); select pg_sleep(3); commit;" ) &
BG=$!
sleep 1
if psql -v ON_ERROR_STOP=1 -q -c "insert into public.club_seasons(club_id,name,start_date,end_date) values ('c0000000-0000-0000-0000-00000000000a','Parallel 2','2036-01-01','2036-12-31')" 2>/dev/null; then
  wait $BG; echo "FEHLER: gleichzeitige überschneidende Saison angenommen"; exit 1
fi
wait $BG
test "$(psql -Atc "select count(*) from public.club_seasons where name like 'Parallel%'")" = "1" || { echo "FEHLER: Parallel-Test"; exit 1; }
echo "OK gleichzeitige überschneidende Anlage abgelehnt (Sperre je Verein)"

# Rückweg verweigert, solange Vereinssaisons bzw. Zuordnungen existieren
if $Q -f $DIR/rollback_draft.sql 2>/dev/null; then echo "FEHLER: Rückweg trotz Vereinssaisons"; exit 1; fi
echo "OK Rückweg mit Vereinssaisons und Zuordnungen abgelehnt"
$Q <<'SQL'
begin;
insert into public.e04_season_tx(txid) values (txid_current());
update public.seasons set club_season_id = null where club_season_id is not null;
delete from public.e04_season_tx where txid = txid_current();
commit;
SQL
if $Q -f $DIR/rollback_draft.sql 2>/dev/null; then echo "FEHLER: Rückweg trotz Vereinssaisons ohne Zuordnung"; exit 1; fi
echo "OK Rückweg mit Vereinssaisons ohne Zuordnung abgelehnt"
psql -q -c "delete from public.club_seasons"
$Q -f $DIR/rollback_draft.sql
$Q -f $DIR/test/rollback_assertions.sql
echo "OK Rückweg entfernt 1a vollständig"

$Q -f $DIR/migration_draft.sql
echo "OK erneut ausgeführt"
echo "ALLE PRÜFUNGEN BESTANDEN"
