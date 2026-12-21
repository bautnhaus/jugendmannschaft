#!/usr/bin/env bash
# E04 Paket 2a: Ablauf der isolierten Prüfung (lokal und in der CI).
# Erwartet PG*-Umgebungsvariablen und eine leere Datenbank. Kein Zugriff auf DEV oder PROD.
# E04_VARIANT=prod: Rechte-Helfer is_team_member(uuid) in der PROD-Fassung.
set -euo pipefail
cd "$(dirname "$0")/../../.."
D1=docs/e04-paket-1a
D=docs/e04-paket-2a
Q="psql -v ON_ERROR_STOP=1 -q"

$Q -f $D1/test/bootstrap.sql
if [ "${E04_VARIANT:-dev}" = "prod" ]; then $Q -f $D/test/prod_is_team_member.sql; echo "OK Variante PROD: is_team_member(uuid)"; fi
$Q -f $D1/migration_draft.sql
$Q -f $D/test/fixture_2a.sql
echo "OK Ausgangsstand (1a wie DEV/PROD, Testdaten 2a)"

if $Q -f $D/rollback_draft.sql 2>/dev/null; then echo "FEHLER: Rückweg ohne 2a ausgeführt"; exit 1; fi
echo "OK Rückweg vor 2a abgelehnt"

$Q -f $D/migration_draft.sql
echo "OK Migration ausgeführt (inkl. Preflight-Prüfsummen und Postflight)"
if $Q -f $D/migration_draft.sql 2>/dev/null; then echo "FEHLER: zweite Ausführung nicht abgebrochen"; exit 1; fi
echo "OK zweite Ausführung abgebrochen"

$Q -f $D/test/assertions.sql
echo "OK Prüfungen nach der Migration"

# Zwei gleichzeitige erste Termine derselben Mannschaft: Mannschaftssaison nur einmal (Sperre je Mannschaft)
( psql -v ON_ERROR_STOP=1 -q -c "begin; insert into public.trainings(team_id,training_date) values ('10000000-0000-0000-0000-0000000000a2',current_date); select pg_sleep(3); commit;" ) &
BG=$!
sleep 1
psql -v ON_ERROR_STOP=1 -q -c "insert into public.trainings(team_id,training_date) values ('10000000-0000-0000-0000-0000000000a2',current_date + 1)"
wait $BG
test "$(psql -Atc "select count(*) from public.seasons where team_id='10000000-0000-0000-0000-0000000000a2' and club_season_id='70000000-0000-0000-0000-0000000000a1'")" = "1" || { echo "FEHLER: Mannschaftssaison doppelt"; exit 1; }
test "$(psql -Atc "select count(*) from public.trainings t join public.seasons s on s.id=t.season_id where t.team_id='10000000-0000-0000-0000-0000000000a2' and s.club_season_id='70000000-0000-0000-0000-0000000000a1'")" = "2" || { echo "FEHLER: Parallel-Termine"; exit 1; }
echo "OK zwei gleichzeitige erste Termine: eine Mannschaftssaison, beide Termine zugeordnet"

if $Q -f $D/rollback_draft.sql 2>/dev/null; then echo "FEHLER: Rückweg trotz überführtem Verein"; exit 1; fi
echo "OK Rückweg mit überführtem Verein abgelehnt"
psql -q -c "delete from public.club_season_migration"
$Q -f $D/rollback_draft.sql
$Q -f $D/test/rollback_assertions.sql
echo "OK Rückweg entfernt 2a vollständig"

$Q -f $D/migration_draft.sql
echo "OK erneut ausgeführt"
echo "ALLE PRÜFUNGEN BESTANDEN"
