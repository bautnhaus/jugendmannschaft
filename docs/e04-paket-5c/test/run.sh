#!/usr/bin/env bash
# E04 Paket 5c: isolierte Prüfung (lokal und in der CI). Kein Zugriff auf DEV oder PROD.
# Erwartet PG*-Umgebungsvariablen (Superuser „postgres“). Legt e04_5c_a_* und e04_5c_b_* neu an.
# Teil A: zuerst alle 5a-Prüfungen, dann 5c auf deren Endstand. Teil B: echte E21-Kette mit Wochenprüfung und L5c.
set -euo pipefail
cd "$(dirname "$0")/../../.."
export PGTZ=Europe/Berlin
D=docs/e04-paket-5c; A5=docs/e04-paket-5a; E=docs/e21-loeschfristen; L5C=$E/l5c; MIG=supabase/migrations
VARIANT="${E04_VARIANT:-dev}"
TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
Q="psql -X -v ON_ERROR_STOP=1 -q -o /dev/null"
fail() { echo "FEHLER: $*"; exit 1; }
fn() { sed -n "/^create function $1(/,/^\\\$function\\\$;/p" "$2"; }
newdb() { PGOPTIONS="-c client_min_messages=warning" psql -X -q -d postgres -c "drop database if exists $1" -c "create database $1"; export PGDATABASE=$1; }
cat > "$TMP/schema.sql" <<'SQL'
select md5(string_agg(x, E'\n' order by x)) from (
  select concat_ws('|','tabelle',relnamespace::regnamespace,relname,relacl) x from pg_class where relnamespace::regnamespace::text in ('public','e21_private') and relkind in ('r','v')
  union all select concat_ws('|','trigger',tgrelid::regclass,tgname,tgenabled,pg_get_triggerdef(oid)) from pg_trigger where not tgisinternal
  union all select concat_ws('|','funktion',oid::regprocedure,proowner,proacl,pg_get_functiondef(oid)) from pg_proc where pronamespace::regnamespace::text in ('public','e21_private') and prokind='f') q
SQL
SCH() { psql -XAt -f "$TMP/schema.sql"; }
PRE() { psql -XAt -v ON_ERROR_STOP=1 -f $D/vorpruefung.sql; }
migration_checks() {
  local s0; s0=$(SCH)
  OUT=$(PRE)
  for x in '"voraussetzungen": true' '"paket_5c_vorhanden": false' '"treffer_saison_loeschen": 1' '"treffer_wochenpruefung": 1' '"verweise": 0' '"loesch_trigger": ["e04_season_plan_log.e04_plan_log_no_delete"]'; do
    echo "$OUT" | grep -qF "$x" || fail "Vorprüfung: $x fehlt in $OUT"; done
  if $Q -f $D/rollback_draft.sql 2>/dev/null; then fail "Rückweg ohne 5c ausgeführt"; fi
  psql -XAtc "select pg_get_functiondef('public.e21_weekly_check()'::regprocedure)" > "$TMP/w.sql"
  sed "s/e21_l7_plan(false, null)/e21_l7_plan(false,null)/" "$TMP/w.sql" > "$TMP/w2.sql"; $Q -f "$TMP/w2.sql"
  OUT=$($Q -f $D/migration_draft.sql 2>&1 || true); echo "$OUT" | grep -q "weicht vom erwarteten Stand ab" || fail "geänderte Wochenprüfung nicht erkannt: $OUT"
  $Q -f "$TMP/w.sql"; [ "$(SCH)" = "$s0" ] || fail "Abbruch hinterlässt Spuren"
  $Q -f $D/migration_draft.sql
  if $Q -f $D/migration_draft.sql 2>/dev/null; then fail "zweite Ausführung nicht abgebrochen"; fi
  $Q -f $D/rollback_draft.sql; [ "$(SCH)" = "$s0" ] || fail "Rückweg stellt den Stand nicht genau wieder her"
  $Q -f $D/migration_draft.sql
  echo "OK Vorprüfung; Abbruch bei Abweichung ohne Spuren; zweite Ausführung abgebrochen; Rückweg stellt den Stand genau wieder her"
}

# --- Teil A ---------------------------------------------------------------------------
newdb "e04_5c_a_$VARIANT"
E04_VARIANT=$VARIANT bash $A5/test/run.sh > "$TMP/5a.log" 2>&1 || { tail -5 "$TMP/5a.log"; fail "5a-Prüfungen"; }
echo "OK 5a-Prüfungen bestanden, Endstand übernommen (Fassung $VARIANT)"
export PGOPTIONS="-c client_min_messages=warning"
if $Q -f $D/migration_draft.sql 2>/dev/null; then fail "5c ohne E21 ausgeführt"; fi
{ echo "set check_function_bodies = off;"
  sed -n '/^-- 1. Protokoll/,/^-- 5. Trockenlauf/p' $MIG/20261220001500_e21_l2_dry_run_prod.sql
  fn public.e21_weekly_check $MIG/20261223200000_e21_weekly_check_prod.sql; } > "$TMP/e21.sql"
$Q -f "$TMP/e21.sql"
migration_checks
PGOPTIONS="" psql -X -v ON_ERROR_STOP=1 -q -At -f $D/test/assertions.sql > "$TMP/a.log" 2>&1 || { tail -4 "$TMP/a.log"; fail "Prüfungen Teil A"; }
sed -n 's/^.*NOTICE:  OK/  OK/p' "$TMP/a.log"; echo "OK $(grep -c 'NOTICE:  OK' "$TMP/a.log") Einzelprüfungen"
OUT=$($Q -f $D/rollback_draft.sql 2>&1 || true); echo "$OUT" | grep -q "hat bereits gelöscht" || fail "Rückweg nach echtem Lauf: $OUT"
echo "OK Rückweg nach echtem Lauf abgelehnt"

# --- Teil B ---------------------------------------------------------------------------
newdb "e04_5c_b_$VARIANT"
$Q -f docs/e24-paket-2a/test/bootstrap.sql; $Q -f docs/e24-paket-1a/migration_draft.sql; $Q -f docs/e24-paket-2a/migration_draft.sql
$Q -f $E/l1/test/bootstrap.sql; $Q -f $E/l1/migration_draft.sql; $Q -f $E/l2/test/bootstrap.sql; $Q -f $E/l2/migration_draft.sql
$Q -f $E/l4/test/bootstrap.sql; $Q -f $E/l4a/test/bootstrap.sql; $Q -f $E/l4a/migration_draft.sql; $Q -f $E/l4/migration_draft.sql
$Q -f $E/l6a/test/bootstrap.sql; $Q -f $E/l6a/migration_draft.sql; $Q -f $E/l7/test/bootstrap.sql; $Q -f $E/l7/migration_draft.sql
$Q -f $E/zeitplan/migration_draft.sql
fn e21_private.guard_not_deleted $MIG/20261220013500_e21_l3_restore_skip_deleted_prod.sql > "$TMP/g.sql"; $Q -f "$TMP/g.sql"
$Q -f $L5C/test/fixture_b.sql
$Q -c "alter table public.club_seasons add column if not exists end_date date"
{ sed -n '/^-- 1. Planung/,/^-- 3. E24-Wechsel/p' $A5/migration_draft.sql
  echo "create function public.e04_delete_club_season(p_id uuid) returns void language plpgsql as \$function\$ begin"
  sed -n "/^\\\$new\\\$  if exists (select 1 from public.e04_season_plan_entries/,/^\\\$new\\\$/p" $A5/migration_draft.sql | sed 's/^\$new\$)*$//; s/^\$new\$//'
  echo "end; \$function\$;"; } > "$TMP/5a.sql"; $Q -f "$TMP/5a.sql"
echo "OK Teil B aufgebaut: echte E21-Kette L1–L7, Wochenprüfung, Tabellen aus 5a"
migration_checks
# L5c und 5c in beiden Reihenfolgen, Rückwege unabhängig
S1=$(SCH); $Q -f $L5C/migration_draft.sql; BOTH=$(psql -XAtc "select md5(string_agg(x,',' order by x)) from (select unnest(string_to_array(pg_get_functiondef('public.e21_weekly_check()'::regprocedure),E'\n')) x) q")
$Q -f $L5C/rollback_draft.sql; [ "$(SCH)" = "$S1" ] || fail "Rückweg L5c verändert 5c"
$Q -f $D/rollback_draft.sql; $Q -f $L5C/migration_draft.sql; $Q -f $D/migration_draft.sql
[ "$(psql -XAtc "select md5(string_agg(x,',' order by x)) from (select unnest(string_to_array(pg_get_functiondef('public.e21_weekly_check()'::regprocedure),E'\n')) x) q")" = "$BOTH" ] || fail "Reihenfolge ergibt verschiedene Wochenprüfungen"
echo "OK E21 L5c und 5c laufen in beiden Reihenfolgen und lassen sich unabhängig zurücknehmen"
W() { psql -XAtc "select public.e21_weekly_check()"; }
$Q -c "update public.seasons set end_date = null"
R0=$(W); echo "$R0" | grep -q '"faellig": false' || fail "Ausgangslage der Wochenprüfung: $R0"
N0=$(psql -XAtc "select count(*) from e21_private.retention_runs"); W > /dev/null
[ "$(psql -XAtc "select count(*) - $N0 from e21_private.retention_runs")" = 8 ] || fail "Protokollzeilen der Wochenprüfung"
$Q <<'SQL'
insert into public.club_seasons(id, club_id, end_date) select '70000000-0000-0000-0000-00000000c5b1', club_id, current_date - 200 from public.teams where club_id is not null limit 1;
insert into public.e04_season_plan_entries(club_season_id, player_id, to_team_id)
  select '70000000-0000-0000-0000-00000000c5b1', p.id, t.id from public.players p join public.teams t on t.id <> p.team_id limit 1;
SQL
[ "$(psql -XAtc "select count(*) from public.e04_season_plan_entries")" = 1 ] || fail "Testeintrag fehlt"
W | grep -q '"faellig": true' || fail "Wochenprüfung meldet fällige Planung nicht: $(W)"
$Q -c "do \$\$ begin perform e21_private.retention_run_e04_plan(true, e21_private.retention_run_e04_plan()); end \$\$"
[ "$(W)" = "$R0" ] || fail "Wochenprüfung nach dem Lauf: $(W)"
echo "OK Wochenprüfung (8 Protokollzeilen mit L5c): fällige Planung wird gemeldet, nach dem Lauf ruhig"
echo "ALLE PRÜFUNGEN BESTANDEN ($VARIANT)"
