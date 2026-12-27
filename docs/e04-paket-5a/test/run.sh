#!/usr/bin/env bash
# E04 Paket 5a: Ablauf der isolierten Prüfung (lokal und in der CI). Kein Zugriff auf DEV oder PROD.
# Erwartet PG*-Umgebungsvariablen (Superuser „postgres“) und eine leere Datenbank.
# Baut die echten Migrationen E05, E24 1a/2a, E22 (Wechselmeldung) und E04 1a–4a auf, dann 5a.
# E04_VARIANT=dev (Standard) oder prod: Fassung der E05-Funktionen wie in Paket 4a.
set -euo pipefail
cd "$(dirname "$0")/../../.."
export PGTZ=Europe/Berlin PGOPTIONS="-c client_min_messages=warning"
D1=docs/e04-paket-1a; D2=docs/e04-paket-2a; D3=docs/e04-paket-3a; D4=docs/e04-paket-4a; D=docs/e04-paket-5a
MIG=supabase/migrations; REL=docs/prod-release; E24=docs/e24-paket-2a
VARIANT="${E04_VARIANT:-dev}"
TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
Q="psql -X -v ON_ERROR_STOP=1 -q -o /dev/null"
fail() { echo "FEHLER: $*"; exit 1; }
cut_sql() { sed -n "/$1/,/$2/p" "$3"; }

$Q -f $D1/test/bootstrap.sql
if [ "$VARIANT" = "prod" ]; then $Q -f $D2/test/prod_is_team_member.sql; fi
$Q -f $D4/test/fixture_e05.sql
$Q -f $REL/E05_PROD_PAKET_01_TRAININGSEREIGNISSE_2026-11-14.sql
$Q -f $REL/E05_PROD_PAKET_02_TRAININGSEVENT_RPC_2026-11-14.sql
for f in 20261114180000 20261114190000 20261114193000 20261114210000 20261114220000 20261114230000 20261114235000 20261115090000; do $Q -f $MIG/${f}_*.sql; done
if [ "$VARIANT" = "dev" ]; then python3 $D4/test/dev_fassungen.py > "$TMP/dev.sql"; $Q -f "$TMP/dev.sql"; fi
# E23/E24: Tabellen und Funktionen wörtlich aus der E24-Fixture, dann die echten Migrationen
B=$E24/test/bootstrap.sql
{ cut_sql '^create function public.prevent_player_team_change' '^create trigger prevent_player_team_change' $B
  cut_sql '^CREATE OR REPLACE FUNCTION public.protect_player_active_status' '^create trigger protect_player_active_status' $B
  cut_sql '^create table public.matchday_nomination_reminders' '^create trigger matchday_players_reopen_nomination_reminder' $B; } > "$TMP/e24.sql"
$Q -f $D/test/fixture_e24.sql; $Q -f "$TMP/e24.sql"
cut_sql '^CREATE OR REPLACE FUNCTION public.e05_assign_player_suspensions' '^\$function\$;' $B > "$TMP/assign.sql"; $Q -f "$TMP/assign.sql"
$Q -f docs/e24-paket-1a/migration_draft.sql; $Q -f $E24/migration_draft.sql
cut_sql '^create function e21_private.l7_null_allowed' '^\$function\$;' $MIG/20261222100000_e21_l7_accounts_prod.sql > "$TMP/l7.sql"
cut_sql '^create function e22_private.on_suspension_change' '^execute function e22_private.on_suspension_change();' $MIG/20261218200200_e22_p3_squad_suspension_reminder_events_prod.sql > "$TMP/e22.sql"
cut_sql '^create function e22_private.on_player_transfer' '^execute function e22_private.on_player_transfer();' $MIG/20261218200300_e22_p4_players_members_roles_transfers_prod.sql >> "$TMP/e22.sql"
for f in admin_create_team admin_update_team_details; do cut_sql "^CREATE OR REPLACE FUNCTION public.$f(" '^\$function\$;' $D2/test/fixture_2a.sql; done > "$TMP/admin.sql"
$Q -v l7fn="$TMP/l7.sql" -f $D4/test/fixture_nachbarn.sql
$Q -f "$TMP/e22.sql"; $Q -f "$TMP/admin.sql"
$Q -f $D1/migration_draft.sql; $Q -f $D2/migration_draft.sql; $Q -f $D3/migration_draft.sql
if $Q -f $D/migration_draft.sql 2>/dev/null; then fail "5a ohne 4a ausgeführt"; fi
$Q -f $D4/test/fixture_4a.sql
$Q -f $D4/migration_draft.sql
$Q -f $D/test/fixture_5a.sql
echo "OK E05, E24, E22, E04 1a–4a aufgebaut (Fassung $VARIANT); 5a ohne 4a abgelehnt"

cat > "$TMP/schema.sql" <<'SQL'
select md5(string_agg(x, E'\n' order by x)) from (
  select concat_ws('|','spalte',table_name,column_name,ordinal_position,data_type,column_default,is_nullable) x from information_schema.columns where table_schema='public'
  union all select concat_ws('|','tabelle',relname,relkind,relrowsecurity,relacl) from pg_class where relnamespace='public'::regnamespace
  union all select concat_ws('|','regel',conrelid::regclass,conname,pg_get_constraintdef(oid)) from pg_constraint where connamespace='public'::regnamespace
  union all select concat_ws('|','trigger',tgrelid::regclass,tgname,tgenabled,pg_get_triggerdef(oid)) from pg_trigger where not tgisinternal
  union all select concat_ws('|','policy',tablename,policyname,cmd,roles,qual,with_check) from pg_policies where schemaname='public'
  union all select concat_ws('|','funktion',oid::regprocedure,proowner,proacl,pg_get_functiondef(oid)) from pg_proc where pronamespace='public'::regnamespace and prokind='f') q
SQL
SCH() { psql -XAt -f "$TMP/schema.sql"; }
SC0=$(SCH)
# Prüfsummen wie in DEV (V16, DB-READ-2026-12-27-E04-22): die Tests laufen gegen genau diese Fassungen
SUMS=$(psql -XAtc "select string_agg(proname||' '||md5(pg_get_functiondef(oid)), ',' order by proname) from pg_proc where pronamespace='public'::regnamespace and proname in ('e24_transfer_players','e24_transfer_plan','e24_preview_transfer','e04_close_preview','e04_club_season_hints','e04_delete_club_season')")
[ "$SUMS" = "e04_close_preview e5ead9c8ceb1c973fc1f801a90517986,e04_club_season_hints 9a438c0d199d9677bf6ed85e487b515e,e04_delete_club_season e88650794a0ce95ac7c09ce1b064ae98,e24_preview_transfer c8c5e0ad4147c2911f3e53d3960c7d4d,e24_transfer_plan 1f09f61d177e0c83ddc54807d463056c,e24_transfer_players 4b6a9c9aff375601869122a95432504d" ] || fail "Prüfsummen weichen von DEV ab: $SUMS"
echo "OK alle sechs Funktionen haben die Prüfsummen aus DEV"
OUT=$(psql -XAt -v ON_ERROR_STOP=1 -f $D/vorpruefung.sql)
echo "$OUT" | grep -q '"geprueft": 6' && echo "$OUT" | grep -q '"abweichende_stellen": \[\]' && echo "$OUT" | grep -q '"voraussetzungen": true' || fail "Vorprüfung: $OUT"
echo "OK lesende Vorprüfung findet alle 6 Textstellen genau einmal"
if $Q -f $D/rollback_draft.sql 2>/dev/null; then fail "Rückweg ohne 5a ausgeführt"; fi
# Abweichende Funktion: Migration bricht vollständig ab
psql -XAtc "select pg_get_functiondef('public.e24_transfer_players(uuid[],uuid)'::regprocedure)" > "$TMP/t.sql"
sed 's/v_batch uuid := gen_random_uuid();/v_batch uuid  := gen_random_uuid();/' "$TMP/t.sql" > "$TMP/t_x.sql"; $Q -f "$TMP/t_x.sql"
OUT=$($Q -f $D/migration_draft.sql 2>&1 || true); echo "$OUT" | grep -q "weicht vom erwarteten Stand ab" || fail "Abweichung nicht erkannt: $OUT"
$Q -f "$TMP/t.sql"; [ "$(SCH)" = "$SC0" ] || fail "Abbruch hinterlässt Spuren"
$Q -f $D/migration_draft.sql
if $Q -f $D/migration_draft.sql 2>/dev/null; then fail "zweite Ausführung nicht abgebrochen"; fi
$Q -f $D/rollback_draft.sql; [ "$(SCH)" = "$SC0" ] || fail "Rückweg: Stand nicht wie vorher"
$Q -f $D/migration_draft.sql
echo "OK Abbruch bei Abweichung ohne Spuren; zweite Ausführung abgebrochen; Rückweg stellt alles exakt wieder her"

# Bestandstests 4a mit eingespieltem 5a, in einer Kopie der Testdatenbank
REG="${PGDATABASE}_reg"; psql -Xq -d postgres -c "drop database if exists \"$REG\"" -c "create database \"$REG\" template \"$PGDATABASE\""
PGDATABASE=$REG PGOPTIONS="" psql -X -v ON_ERROR_STOP=1 -q -At -f $D4/test/assertions.sql > "$TMP/r.log" 2>&1 || { tail -5 "$TMP/r.log"; fail "Bestandstests 4a"; }
echo "OK Bestandstests 4a mit 5a: $(grep -c 'NOTICE:  OK' "$TMP/r.log") Einzelprüfungen"
psql -Xq -d postgres -c "drop database \"$REG\""

PGOPTIONS="" psql -X -v ON_ERROR_STOP=1 -q -At -f $D/test/assertions.sql > "$TMP/a.log" 2>&1 || { tail -5 "$TMP/a.log"; fail "Prüfungen"; }
sed -n 's/^.*NOTICE:  OK/  OK/p' "$TMP/a.log"
echo "OK $(grep -c 'NOTICE:  OK' "$TMP/a.log") Einzelprüfungen"

# Gleichzeitigkeit: Verein R mit beendeter und laufender Saison
AS="set role authenticated; select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000703',false);"
R1=10000000-0000-0000-0000-000000000701; R2=10000000-0000-0000-0000-000000000702; R3=10000000-0000-0000-0000-000000000703
RS=70000000-0000-0000-0000-000000000702; RA=70000000-0000-0000-0000-000000000701
P1=20000000-0000-0000-0000-000000000701; P2=20000000-0000-0000-0000-000000000702; P3=20000000-0000-0000-0000-000000000703
$Q <<SQL
insert into public.clubs values ('c0000000-0000-0000-0000-000000000070','Verein R');
insert into public.teams(id,name,club_id) values ('$R1','R1','c0000000-0000-0000-0000-000000000070'),('$R2','R2','c0000000-0000-0000-0000-000000000070'),('$R3','R3','c0000000-0000-0000-0000-000000000070');
insert into auth.users(id) values ('00000000-0000-0000-0000-000000000703');
insert into public.club_members values ('00000000-0000-0000-0000-000000000703','c0000000-0000-0000-0000-000000000070');
insert into public.club_member_roles values ('00000000-0000-0000-0000-000000000703','club_admin');
insert into public.club_seasons(id,club_id,name,start_date,end_date) values ('$RA','c0000000-0000-0000-0000-000000000070','R alt',current_date-300,current_date-1),('$RS','c0000000-0000-0000-0000-000000000070','R neu',current_date,current_date+300);
insert into public.players(id,team_id,name,created_at) values ('$P1','$R1','R-eins',now()-interval '9 days'),('$P2','$R1','R-zwei',now()-interval '9 days'),('$P3','$R1','R-drei',now()-interval '9 days');
SQL
RUN() { $Q -c "$AS $1" 2>&1; }
FP() { psql -XqAt -c "$AS" -c "select public.e04_plan_preview('$RS')->>'fingerprint'" | tail -1; }
RUN "select public.e04_plan_set('$RS',array['$P1','$P2']::uuid[],'$R2')" || fail "Planen"
F=$(FP); CF=$(psql -XqAt -c "$AS" -c "select public.e04_close_preview('$RA')->>'fingerprint'" | tail -1)
( RUN "begin; select public.e04_plan_execute('$RS','$F'); select pg_sleep(3); commit;" > "$TMP/0" ) & BG=$!; sleep 1
( RUN "select public.e04_plan_execute('$RS','$F')" > "$TMP/1" || true ) & A=$!
( RUN "select public.e24_transfer_players(array['$P1']::uuid[],'$R3')" > "$TMP/2" || true ) & B2=$!
( RUN "select public.e04_close_club_season('$RA','$CF')" > "$TMP/3" || true ) & C=$!
wait $BG || fail "Ausführung: $(cat "$TMP/0")"; wait $A $B2 $C
grep -q "keine geplanten Wechsel" "$TMP/1" || fail "zweite Ausführung: $(cat "$TMP/1")"
grep -q "nicht möglich" "$TMP/2" || fail "gleichzeitiger Einzelwechsel: $(cat "$TMP/2")"
[ ! -s "$TMP/3" ] || fail "Abschluss nach der Ausführung: $(cat "$TMP/3")"
[ "$(psql -XAtc "select count(*) from public.players where team_id='$R2' and active")" = 2 ] || fail "doppelt gewechselt"
echo "OK Ausführung läuft gerade: zweite Ausführung und Einzelwechsel werden abgelehnt, der Saisonabschluss wartet und gelingt"
RUN "select public.e04_plan_set('$RS',array['$P3']::uuid[],'$R2')" || fail "Planen 2"; F=$(FP)
( RUN "begin; select public.e24_transfer_players(array['$P3']::uuid[],'$R3'); select pg_sleep(3); commit;" > "$TMP/0" ) & BG=$!; sleep 1
OUT=$(RUN "select public.e04_plan_execute('$RS','$F')" || true); wait $BG || fail "Einzelwechsel"
echo "$OUT" | grep -q "Seit der Vorschau" || fail "Einzelwechsel während der Ausführung: $OUT"
echo "OK Einzelwechsel läuft gerade: Ausführung wartet und verlangt eine neue Vorschau"
RUN "select public.e04_plan_remove('$RS',array['$P3']::uuid[])" || fail "Entfernen"
NEW=$(psql -XAtc "select id from public.players where team_id='$R3' and active")
( RUN "begin; select public.e24_transfer_players(array['$NEW']::uuid[],'$R1'); select pg_sleep(3); commit;" > "$TMP/0" ) & BG=$!; sleep 1
OUT=$(RUN "select public.remove_team('$R1')" || true); wait $BG || fail "Rückwechsel: $(cat "$TMP/0")"
echo "$OUT" | grep -q "1 aktiver Spieler" || fail "Stilllegen während eines Wechsels: $OUT"
echo "OK Wechsel in die Mannschaft läuft gerade: Stilllegen wartet und wird dann abgelehnt"

if $Q -f $D/rollback_draft.sql 2>/dev/null; then fail "Rückweg trotz Ausführung"; fi
echo "OK Rückweg nach einer Ausführung abgelehnt"
echo "ALLE PRÜFUNGEN BESTANDEN ($VARIANT)"
