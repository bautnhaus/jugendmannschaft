#!/usr/bin/env bash
# E21 L5c: isolierte Prüfung (lokal und in der CI). Kein Zugriff auf DEV oder PROD.
# Erwartet PG*-Umgebungsvariablen (Superuser „postgres“). Legt zwei Datenbanken neu an: l5c_a und l5c_b.
# Teil A: echte E05-Migrationen und E04 1a–4a (Fassung E04_VARIANT=dev|prod). Teil B: echte E21-Kette bis zur Wochenprüfung.
set -euo pipefail
cd "$(dirname "$0")/../../../.."
export PGTZ=Europe/Berlin PGOPTIONS="-c client_min_messages=warning"
D=docs/e21-loeschfristen/l5c; E=docs/e21-loeschfristen; MIG=supabase/migrations
D1=docs/e04-paket-1a; D2=docs/e04-paket-2a; D3=docs/e04-paket-3a; D4=docs/e04-paket-4a; REL=docs/prod-release
VARIANT="${E04_VARIANT:-dev}"; SFX="${E04_VARIANT:-dev}"
TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
Q="psql -X -v ON_ERROR_STOP=1 -q -o /dev/null"
fail() { echo "FEHLER: $*"; exit 1; }
fn() { sed -n "/^create function $1(/,/^\\\$function\\\$;/p" "$2"; }
newdb() { psql -X -q -d postgres -c "drop database if exists $1" -c "create database $1"; export PGDATABASE=$1; }
cat > "$TMP/schema.sql" <<'SQL'
select md5(string_agg(x, E'\n' order by x)) from (
  select concat_ws('|','tabelle',relnamespace::regnamespace,relname,relacl) x from pg_class where relnamespace::regnamespace::text in ('public','e21_private') and relkind in ('r','v')
  union all select concat_ws('|','trigger',tgrelid::regclass,tgname,tgenabled,pg_get_triggerdef(oid)) from pg_trigger where not tgisinternal
  union all select concat_ws('|','funktion',oid::regprocedure,proowner,proacl,pg_get_functiondef(oid)) from pg_proc where pronamespace::regnamespace::text in ('public','e21_private') and prokind='f') q
SQL
SCH() { psql -XAt -f "$TMP/schema.sql"; }
migration_checks() {
  local s0; s0=$(SCH)
  if $Q -f $D/rollback_draft.sql 2>/dev/null; then fail "Rückweg ohne L5c ausgeführt"; fi
  $Q -f $D/migration_draft.sql
  if $Q -f $D/migration_draft.sql 2>/dev/null; then fail "zweite Ausführung nicht abgebrochen"; fi
  $Q -f $D/rollback_draft.sql
  [ "$(SCH)" = "$s0" ] || fail "Rückweg stellt den Stand nicht genau wieder her"
  echo "OK Migration, zweite Ausführung abgebrochen, Rückweg stellt den Stand genau wieder her"
  $Q -c "create table public.t_neu(id uuid references public.training_suspensions(id))"
  OUT=$($Q -f $D/migration_draft.sql 2>&1 || true); echo "$OUT" | grep -q "Verweise weichen ab" || fail "neuer Verweis nicht erkannt: $OUT"
  $Q -c "drop table public.t_neu"
  psql -XAtc "select pg_get_functiondef('public.e21_weekly_check()'::regprocedure)" > "$TMP/w.sql"
  sed 's/retention_run_l4(false, null),/retention_run_l4(false,null),/' "$TMP/w.sql" > "$TMP/w2.sql"; $Q -f "$TMP/w2.sql"
  OUT=$($Q -f $D/migration_draft.sql 2>&1 || true); echo "$OUT" | grep -q "weicht vom erwarteten Stand ab" || fail "geänderte Wochenprüfung nicht erkannt: $OUT"
  $Q -f "$TMP/w.sql"; [ "$(SCH)" = "$s0" ] || fail "Abbruch hinterlässt Spuren"
  echo "OK Abbruch ohne Spuren bei neuem Verweis und bei geänderter Funktion"
  $Q -f $D/migration_draft.sql
}

# --- Teil A ---------------------------------------------------------------------------
newdb "l5c_a_$SFX"
$Q -f $D1/test/bootstrap.sql
if [ "$VARIANT" = "prod" ]; then $Q -f $D2/test/prod_is_team_member.sql; fi
$Q -f $D4/test/fixture_e05.sql
$Q -f $REL/E05_PROD_PAKET_01_TRAININGSEREIGNISSE_2026-11-14.sql
$Q -f $REL/E05_PROD_PAKET_02_TRAININGSEVENT_RPC_2026-11-14.sql
for f in 20261114180000 20261114190000 20261114193000 20261114210000 20261114220000 20261114230000 20261114235000 20261115090000; do $Q -f $MIG/${f}_*.sql; done
if [ "$VARIANT" = "dev" ]; then python3 $D4/test/dev_fassungen.py > "$TMP/dev.sql"; $Q -f "$TMP/dev.sql"; fi
fn e21_private.l7_null_allowed $MIG/20261222100000_e21_l7_accounts_prod.sql > "$TMP/l7.sql"
sed -n '/^create function e22_private.on_suspension_change/,/^execute function e22_private.on_suspension_change();/p' $MIG/20261218200200_*.sql > "$TMP/e22.sql"
for f in admin_create_team admin_update_team_details; do sed -n "/^CREATE OR REPLACE FUNCTION public.$f(/,/^\\\$function\\\$;/p" $D2/test/fixture_2a.sql; done > "$TMP/admin.sql"
$Q -v l7fn="$TMP/l7.sql" -f $D4/test/fixture_nachbarn.sql
$Q -f "$TMP/e22.sql"; $Q -f "$TMP/admin.sql"
$Q -f $D1/migration_draft.sql; $Q -f $D2/migration_draft.sql; $Q -f $D3/migration_draft.sql
$Q -f $D4/test/fixture_4a.sql; $Q -f $D4/migration_draft.sql
# L2 (Tabellen, Hilfen, Trockenlauf), L3-Schutz und Wochenprüfung wörtlich aus den Migrationen
{ echo "set check_function_bodies = off;"
  sed -n '/^-- 1. Protokoll/,/^-- 5. Trockenlauf/p' $MIG/20261220001500_e21_l2_dry_run_prod.sql
  fn e21_private.retention_dry_run $MIG/20261220001500_e21_l2_dry_run_prod.sql
  fn e21_private.guard_not_deleted $MIG/20261220013500_e21_l3_restore_skip_deleted_prod.sql
  fn public.e21_weekly_check $MIG/20261223200000_e21_weekly_check_prod.sql; } > "$TMP/e21.sql"
$Q -f "$TMP/e21.sql"; $Q -f $D/test/fixture_a.sql
echo "OK Teil A aufgebaut: echte E05-Migrationen, E04 1a–4a, E21-Bausteine (Fassung $VARIANT)"
migration_checks
PGOPTIONS="" psql -X -v ON_ERROR_STOP=1 -q -At -f $D/test/assertions.sql > "$TMP/a.log" 2>&1 || { tail -4 "$TMP/a.log"; fail "Prüfungen Teil A"; }
sed -n 's/^.*NOTICE:  OK/  OK/p' "$TMP/a.log"; echo "OK $(grep -c 'NOTICE:  OK' "$TMP/a.log") Einzelprüfungen"
OUT=$($Q -f $D/rollback_draft.sql 2>&1 || true); echo "$OUT" | grep -q "hat bereits gelöscht" || fail "Rückweg nach echtem Lauf: $OUT"
echo "OK Rückweg nach echtem Lauf abgelehnt"

# --- Teil B ---------------------------------------------------------------------------
newdb "l5c_b_$SFX"
$Q -f docs/e24-paket-2a/test/bootstrap.sql; $Q -f docs/e24-paket-1a/migration_draft.sql; $Q -f docs/e24-paket-2a/migration_draft.sql
$Q -f $E/l1/test/bootstrap.sql; $Q -f $E/l1/migration_draft.sql; $Q -f $E/l2/test/bootstrap.sql; $Q -f $E/l2/migration_draft.sql
$Q -f $E/l4/test/bootstrap.sql; $Q -f $E/l4a/test/bootstrap.sql; $Q -f $E/l4a/migration_draft.sql; $Q -f $E/l4/migration_draft.sql
$Q -f $E/l6a/test/bootstrap.sql; $Q -f $E/l6a/migration_draft.sql; $Q -f $E/l7/test/bootstrap.sql; $Q -f $E/l7/migration_draft.sql
$Q -f $E/zeitplan/migration_draft.sql
fn e21_private.guard_not_deleted $MIG/20261220013500_e21_l3_restore_skip_deleted_prod.sql > "$TMP/g.sql"; $Q -f "$TMP/g.sql"
$Q -f $D/test/fixture_b.sql
$Q -c "delete from public.training_suspension_audit" 2>/dev/null || true
echo "OK Teil B aufgebaut: echte E21-Kette L1–L7 und Wochenprüfung"
migration_checks
W() { psql -XAtc "select public.e21_weekly_check()"; }
psql -XAtc "select e21_private.retention_dry_run()" > "$TMP/d"; grep -q historie_3j_vereinsabschluesse "$TMP/d" && ! grep -qE "historie_3j_(ereignisse|sperren)" "$TMP/d" || fail "L2-Trockenlauf: $(cat "$TMP/d")"
$Q <<'SQL'
update public.seasons set end_date = null;
insert into public.seasons(id,team_id,name,end_date) select '50000000-0000-0000-0000-00000000c5b1', id, 'alt', current_date - 200 from public.teams limit 1;
update public.training_behavior_events set season_id = '50000000-0000-0000-0000-00000000c5b1', team_id = (select team_id from public.seasons where id = '50000000-0000-0000-0000-00000000c5b1');
update public.training_suspensions set season_id = '50000000-0000-0000-0000-00000000c5b1', team_id = (select team_id from public.seasons where id = '50000000-0000-0000-0000-00000000c5b1');
SQL
N0=$(psql -XAtc "select count(*) from e21_private.retention_runs")
[ "$(W)" = '{"unklar": true, "faellig": false}' ] || fail "Wochenprüfung, Saison nicht abgeschlossen: $(W)"
[ "$(psql -XAtc "select count(*) - $N0 from e21_private.retention_runs")" = 7 ] || fail "Protokollzeilen der Wochenprüfung"
$Q -c "insert into public.team_season_closure_audit(team_id,season_id) select team_id,id from public.seasons where id='50000000-0000-0000-0000-00000000c5b1'"
[ "$(W)" = '{"unklar": false, "faellig": true}' ] || fail "Wochenprüfung, fällig: $(W)"
$Q -c "do \$\$ begin perform e21_private.retention_run_l5c(true, e21_private.retention_run_l5c()); end \$\$"
[ "$(W)" = '{"unklar": false, "faellig": false}' ] || fail "Wochenprüfung nach dem Lauf: $(W)"
echo "OK Wochenprüfung: nicht abgeschlossen = unklar, abgeschlossen = fällig, nach dem Lauf ruhig; L2 zählt neu"
echo "ALLE PRÜFUNGEN BESTANDEN ($VARIANT)"
