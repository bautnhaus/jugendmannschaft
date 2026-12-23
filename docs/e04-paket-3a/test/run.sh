#!/usr/bin/env bash
# E04 Paket 3a: Ablauf der isolierten Prüfung (lokal und in der CI).
# Erwartet PG*-Umgebungsvariablen und eine leere Datenbank. Kein Zugriff auf DEV oder PROD.
# Baut 1a und 2a wie DEV/PROD auf (Bootstrap, Migrationen), dann 3a.
# E04_VARIANT=prod: Rechte-Helfer is_team_member(uuid) in der PROD-Fassung (wie 2a).
set -euo pipefail
cd "$(dirname "$0")/../../.."
export PGTZ=Europe/Berlin
D1=docs/e04-paket-1a
D2=docs/e04-paket-2a
D=docs/e04-paket-3a
Q="psql -v ON_ERROR_STOP=1 -q"

$Q -f $D1/test/bootstrap.sql
if [ "${E04_VARIANT:-dev}" = "prod" ]; then $Q -f $D2/test/prod_is_team_member.sql; echo "OK Variante PROD: is_team_member(uuid)"; fi
$Q -f $D1/migration_draft.sql
$Q -f $D2/test/fixture_2a.sql
$Q -f $D2/migration_draft.sql
echo "OK Ausgangsstand 1a und 2a"

if $Q -f $D/migration_draft.sql 2>/dev/null; then echo "FEHLER: 3a ohne E05-Tabellen ausgeführt"; exit 1; fi
echo "OK Preflight: ohne E05-Tabellen abgelehnt"
$Q -f $D/test/fixture_3a.sql
echo "OK Testdaten 3a"

if $Q -f $D/rollback_draft.sql 2>/dev/null; then echo "FEHLER: Rückweg ohne 3a ausgeführt"; exit 1; fi
echo "OK Rückweg vor 3a abgelehnt"
$Q -f $D/migration_draft.sql
echo "OK Migration ausgeführt (Preflight, Prüfsummen, Postflight)"
if $Q -f $D/migration_draft.sql 2>/dev/null; then echo "FEHLER: zweite Ausführung nicht abgebrochen"; exit 1; fi
echo "OK zweite Ausführung abgebrochen"
$Q -f $D/rollback_draft.sql
test "$(psql -Atc "select count(*) from pg_proc where proname like 'e04_%' and proname in ('e04_create_club_season','e04_migrate_club','e04_migration_plan','e04_revert_club_migration','e04_club_season_hints','e04_today','e04_active_after','e04_seasons_linked_delete_guard')")" = "0" || { echo "FEHLER: Rückweg unvollständig"; exit 1; }
echo "OK Rückweg entfernt 3a vollständig (Paket 1a/2a bleiben)"
$Q -f $D/migration_draft.sql
echo "OK erneut ausgeführt"

$Q -f $D/test/assertions.sql
echo "OK Prüfungen nach der Migration"

# Zwei gleichzeitige Überführungen desselben Vereins (E): genau eine gelingt, die andere bekommt EA412
AS_E3="set role authenticated; select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-0000000000e3',false) is null;"
FP=$(psql -At -c "$AS_E3" -c "select public.e04_migration_preview('c0000000-0000-0000-0000-00000000000e')->>'fingerprint'" | tail -1)
M="set role authenticated; select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-0000000000e3',false);"
( psql -q -v ON_ERROR_STOP=1 -c "begin; $M select public.e04_migrate_club('c0000000-0000-0000-0000-00000000000e','$FP'); select pg_sleep(3); commit;" >/dev/null ) &
BG=$!
sleep 1
OUT=$(psql -q -c "$M select public.e04_migrate_club('c0000000-0000-0000-0000-00000000000e','$FP');" 2>&1 || true)
wait $BG
echo "$OUT" | grep -q "Seit der Vorschau hat sich etwas geändert" || { echo "FEHLER: zweite gleichzeitige Überführung: $OUT"; exit 1; }
test "$(psql -Atc "select count(*) from public.e04_club_migration_log where club_id='c0000000-0000-0000-0000-00000000000e'")" = "1" || { echo "FEHLER: Protokoll doppelt"; exit 1; }
test "$(psql -Atc "select string_agg(id::text||'='||is_active||'='||coalesce(club_season_id::text,'-'), ',' order by id) from public.seasons where team_id in ('10000000-0000-0000-0000-0000000000e1','10000000-0000-0000-0000-0000000000e2')")" \
  = "50000000-0000-0000-0000-000000000e10=false=-,50000000-0000-0000-0000-000000000e1a=true=70000000-0000-0000-0000-0000000000e1,50000000-0000-0000-0000-000000000e2a=false=70000000-0000-0000-0000-0000000000e2" \
  || { echo "FEHLER: Lücke aktiv"; exit 1; }
test "$(psql -At -c "$AS_E3" -c "select public.e04_club_season_hints('c0000000-0000-0000-0000-00000000000e')::text" | tail -1)" = '[{"code": "no_current_season"}]' || { echo "FEHLER: Hinweis Lücke"; exit 1; }
echo "OK gleichzeitige Überführung: eine gelingt, eine abgelehnt; Lücke: S1 bleibt aktiv, S2 nicht; Hinweis „Heute läuft keine Saison“"

# 3.6: zugeordnete Saison in einem NICHT überführten Verein nicht direkt löschbar; Löschen der Mannschaft geht weiter
psql -q -v ON_ERROR_STOP=1 <<'SQL'
insert into public.teams(id,name,club_id) values ('10000000-0000-0000-0000-0000000000a9','A9','c0000000-0000-0000-0000-00000000000a');
begin;
insert into public.e04_season_tx(txid) values (txid_current());
insert into public.seasons(id,team_id,name,club_season_id) values ('50000000-0000-0000-0000-0000000000a9','10000000-0000-0000-0000-0000000000a9','Laufend','70000000-0000-0000-0000-0000000000a1');
delete from public.e04_season_tx where txid = txid_current();
commit;
SQL
OUT=$(psql -q -c "delete from public.seasons where id='50000000-0000-0000-0000-0000000000a9'" 2>&1 || true)
echo "$OUT" | grep -q "Vereinsbereich" || { echo "FEHLER: Löschschutz 3.6: $OUT"; exit 1; }
psql -q -v ON_ERROR_STOP=1 -c "delete from public.teams where id='10000000-0000-0000-0000-0000000000a9'"
echo "OK Löschschutz für zugeordnete Saisons in allen Vereinen; Löschen der Mannschaft weiterhin möglich"

if $Q -f $D/rollback_draft.sql 2>/dev/null; then echo "FEHLER: Rückweg trotz Protokoll"; exit 1; fi
echo "OK Rückweg mit protokollierter Überführung abgelehnt"
echo "ALLE PRÜFUNGEN BESTANDEN"
