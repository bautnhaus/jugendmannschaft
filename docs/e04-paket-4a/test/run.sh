#!/usr/bin/env bash
# E04 Paket 4a: Ablauf der isolierten Prüfung (lokal und in der CI). Kein Zugriff auf DEV oder PROD.
# Erwartet PG*-Umgebungsvariablen (Superuser „postgres“) und eine leere Datenbank.
# Baut die echten E05-Migrationen (Pakete 1–10) und E04 1a, 2a, 3a auf, dann 4a.
# E04_VARIANT=dev (Standard): E05-Funktionen in der DEV-Fassung; E04_VARIANT=prod: PROD-Fassung samt is_team_member.
set -euo pipefail
cd "$(dirname "$0")/../../.."
export PGTZ=Europe/Berlin PGOPTIONS="-c client_min_messages=warning"
D1=docs/e04-paket-1a; D2=docs/e04-paket-2a; D3=docs/e04-paket-3a; D=docs/e04-paket-4a
MIG=supabase/migrations; REL=docs/prod-release
VARIANT="${E04_VARIANT:-dev}"
TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
Q="psql -X -v ON_ERROR_STOP=1 -q -o /dev/null"
fail() { echo "FEHLER: $*"; exit 1; }

$Q -f $D1/test/bootstrap.sql
if [ "$VARIANT" = "prod" ]; then $Q -f $D2/test/prod_is_team_member.sql; fi
$Q -f $D/test/fixture_e05.sql
$Q -f $REL/E05_PROD_PAKET_01_TRAININGSEREIGNISSE_2026-11-14.sql
$Q -f $REL/E05_PROD_PAKET_02_TRAININGSEVENT_RPC_2026-11-14.sql
for f in 20261114180000 20261114190000 20261114193000 20261114210000 20261114220000 20261114230000 20261114235000 20261115090000; do $Q -f $MIG/${f}_*.sql; done
if [ "$VARIANT" = "dev" ]; then python3 $D/test/dev_fassungen.py > "$TMP/dev.sql"; $Q -f "$TMP/dev.sql"; fi
echo "OK echte E05-Migrationen 1–10 aufgebaut (Fassung $VARIANT)"
sed -n '/^create function e21_private.l7_null_allowed/,/^\$function\$;/p' $MIG/20261222100000_e21_l7_accounts_prod.sql > "$TMP/l7.sql"
sed -n '/^create function e22_private.on_suspension_change/,/^execute function e22_private.on_suspension_change();/p' $MIG/20261218200200_e22_p3_squad_suspension_reminder_events_prod.sql > "$TMP/e22.sql"
for f in admin_create_team admin_update_team_details; do sed -n "/^CREATE OR REPLACE FUNCTION public.$f(/,/^\\\$function\\\$;/p" $D2/test/fixture_2a.sql; done > "$TMP/admin.sql"
[ -s "$TMP/l7.sql" ] && [ -s "$TMP/e22.sql" ] && [ -s "$TMP/admin.sql" ] || fail "Funktionstexte nicht gefunden"
$Q -v l7fn="$TMP/l7.sql" -f $D/test/fixture_nachbarn.sql
$Q -f "$TMP/e22.sql"; $Q -f "$TMP/admin.sql"
$Q -f $D1/migration_draft.sql; $Q -f $D2/migration_draft.sql
if $Q -f $D/migration_draft.sql 2>/dev/null; then fail "4a ohne 3a ausgeführt"; fi
$Q -f $D3/migration_draft.sql
echo "OK E04 1a, 2a, 3a; 4a ohne 3a abgelehnt"
$Q -f $D/test/fixture_4a.sql

AS() { echo "set role authenticated; select set_config('request.jwt.claim.sub','$1',false);"; }
TR=00000000-0000-0000-0000-00000000ee01
OUT=$($Q -c "$(AS $TR) select public.award_training_behavior_event('a0000000-0000-0000-0000-00000000ee02','20000000-0000-0000-0000-00000000ee01','yellow_card','x')" 2>&1 || true)
echo "$OUT" | grep -q "not an active season" || fail "Ausgangslage: $OUT"
echo "OK Ausgangslage belegt: ohne 4a wird eine Karte in der neuen Saison abgelehnt"

FNS="select md5(string_agg(pg_get_functiondef(p.oid)||coalesce(p.proacl::text,'-'),'|' order by p.oid::regprocedure::text)) from pg_proc p where p.pronamespace='public'::regnamespace and p.prokind='f'"
cat > "$TMP/schema.sql" <<'SQL'
select md5(string_agg(x, E'\n' order by x)) from (
  select concat_ws('|','spalte',table_name,column_name,ordinal_position,data_type,column_default,is_nullable) x from information_schema.columns where table_schema='public'
  union all select concat_ws('|','tabelle',relname,relkind,relrowsecurity,relacl) from pg_class where relnamespace='public'::regnamespace
  union all select concat_ws('|','regel',conrelid::regclass,conname,pg_get_constraintdef(oid)) from pg_constraint where connamespace='public'::regnamespace
  union all select concat_ws('|','index',indexname,indexdef) from pg_indexes where schemaname='public'
  union all select concat_ws('|','trigger',tgrelid::regclass,tgname,tgenabled,pg_get_triggerdef(oid)) from pg_trigger where not tgisinternal
  union all select concat_ws('|','policy',tablename,policyname,cmd,roles,qual,with_check) from pg_policies where schemaname='public'
  union all select concat_ws('|','funktion',oid::regprocedure,proowner,proacl,pg_get_functiondef(oid)) from pg_proc where pronamespace='public'::regnamespace and prokind='f') q
SQL
SCH() { psql -XAt -f "$TMP/schema.sql"; }
FN0=$(psql -XAtc "$FNS"); SC0=$(SCH)
OUT=$(psql -XAt -v ON_ERROR_STOP=1 -f $D/vorpruefung.sql)
echo "$OUT" | grep -q '"geprueft": 11' && echo "$OUT" | grep -q '"abweichende_funktionen": \[\]' && echo "$OUT" | grep -q '"voraussetzungen": true' || fail "Vorprüfung: $OUT"
echo "OK lesende Vorprüfung findet alle 11 Textstellen genau einmal"
if $Q -f $D/rollback_draft.sql 2>/dev/null; then fail "Rückweg ohne 4a ausgeführt"; fi
# Abweichende Funktion: Migration muss vollständig abbrechen
psql -XAtc "select pg_get_functiondef('public.close_team_season(uuid,text)'::regprocedure)" > "$TMP/close.sql"
sed 's/if not v_season.is_active then/if v_season.is_active is not true then/' "$TMP/close.sql" > "$TMP/close_x.sql"
$Q -f "$TMP/close_x.sql"
OUT=$($Q -f $D/migration_draft.sql 2>&1 || true); echo "$OUT" | grep -q "weicht vom erwarteten Stand ab" || fail "Abweichung nicht erkannt: $OUT"
$Q -f "$TMP/close.sql"
[ "$(SCH)" = "$SC0" ] || fail "Abbruch hinterlässt Spuren"
echo "OK Migration bricht bei abweichender E05-Funktion ab und hinterlässt nichts"
$Q -f $D/migration_draft.sql
echo "OK Migration ausgeführt (Preflight, Prüfsummen, Postflight)"
if $Q -f $D/migration_draft.sql 2>/dev/null; then fail "zweite Ausführung nicht abgebrochen"; fi
$Q -f $D/rollback_draft.sql
[ "$(psql -XAtc "$FNS")" = "$FN0" ] || fail "Rückweg: Funktionen nicht wie vorher"
[ "$(SCH)" = "$SC0" ] || fail "Rückweg: Schema nicht wie vorher"
echo "OK zweite Ausführung abgebrochen; Rückweg stellt Funktionen, Rechte und Schema exakt wieder her"
$Q -f $D/migration_draft.sql

PGOPTIONS="" psql -X -v ON_ERROR_STOP=1 -q -At -f $D/test/assertions.sql > "$TMP/a.log" 2>&1 || { tail -5 "$TMP/a.log"; fail "Prüfungen"; }
sed -n 's/^.*NOTICE:  OK/  OK/p' "$TMP/a.log"
echo "OK $(grep -c 'NOTICE:  OK' "$TMP/a.log") Einzelprüfungen"

# Gleichzeitigkeit, Verein O (neu angelegt, dadurch überführt)
$Q <<'SQL'
insert into public.clubs values ('c0000000-0000-0000-0000-0000000000dd','Verein O');
insert into public.teams(id,name,club_id) values ('10000000-0000-0000-0000-00000000dd01','O1','c0000000-0000-0000-0000-0000000000dd');
insert into auth.users(id) values ('00000000-0000-0000-0000-00000000dd01'),('00000000-0000-0000-0000-00000000dd03');
insert into public.team_member_roles values ('10000000-0000-0000-0000-00000000dd01','00000000-0000-0000-0000-00000000dd01','trainer');
insert into public.club_members values ('00000000-0000-0000-0000-00000000dd03','c0000000-0000-0000-0000-0000000000dd');
insert into public.club_member_roles values ('00000000-0000-0000-0000-00000000dd03','club_admin');
insert into public.club_seasons(id,club_id,name,start_date,end_date) values ('70000000-0000-0000-0000-00000000dd01','c0000000-0000-0000-0000-0000000000dd','O alt',current_date-300,current_date-1);
insert into public.players(id,team_id,name) values ('20000000-0000-0000-0000-00000000dd01','10000000-0000-0000-0000-00000000dd01','O'),('20000000-0000-0000-0000-00000000dd02','10000000-0000-0000-0000-00000000dd01','O2');
insert into public.trainings(id,team_id,training_date) values ('a0000000-0000-0000-0000-00000000dd01','10000000-0000-0000-0000-00000000dd01',current_date-3);
insert into public.matchdays(id,team_id,match_date,opponent,status) values ('b0000000-0000-0000-0000-00000000dd01','10000000-0000-0000-0000-00000000dd01',current_date-2,'G','planned');
insert into public.matchday_early_suspension_resets(id,team_id,team_name_snapshot,season_id,season_name_snapshot,player_id,player_name_snapshot,matchday_id,matchday_date_snapshot,reason)
  select 'ab000000-0000-0000-0000-00000000dd01',m.team_id,'O1',m.season_id,'O alt','20000000-0000-0000-0000-00000000dd02','O2',m.id,m.match_date,'x' from public.matchdays m where m.id='b0000000-0000-0000-0000-00000000dd01';
insert into public.attendance select 'a0000000-0000-0000-0000-00000000dd01',id,true from public.players where team_id='10000000-0000-0000-0000-00000000dd01';
SQL
OV=$(AS 00000000-0000-0000-0000-00000000dd03); OT=$(AS 00000000-0000-0000-0000-00000000dd01); OS=70000000-0000-0000-0000-00000000dd01
FP() { psql -XqAt -c "$OV" -c "select public.e04_close_preview('$OS')->>'fingerprint'" | tail -1; }
CARD() { echo "select public.award_training_behavior_event('a0000000-0000-0000-0000-00000000dd01','20000000-0000-0000-0000-00000000dd0$1','red_card','x');"; }
F=$(FP)
( $Q -c "begin; $OT $(CARD 1) select pg_sleep(3); commit;" ) & BG=$!; sleep 1
OUT=$($Q -c "$OV select public.e04_close_club_season('$OS','$F')" 2>&1 || true); wait $BG
echo "$OUT" | grep -q "Seit der Vorschau" || fail "rote Karte während des Abschlusses: $OUT"
echo "OK Rote Karte läuft gerade: Abschluss wartet und verlangt eine neue Vorschau"
F=$(FP)
( $Q -c "begin; $OT select public.cancel_early_suspension_reset('ab000000-0000-0000-0000-00000000dd01','x'); select pg_sleep(2); rollback;" ) & BG=$!; sleep 0.7
$Q -c "begin; $OV select public.e04_close_club_season('$OS','$F'); rollback;" || fail "Abschluss nach laufender Stornierung"; wait $BG
echo "OK Stornierung läuft gerade: Abschluss wartet, keine gegenseitige Blockade"
F=$(FP)
( $Q -c "begin; $OV select public.e04_close_club_season('$OS','$F'); select pg_sleep(4); commit;" ) & BG=$!; sleep 1
( $Q -c "$OT $(CARD 2)" > "$TMP/1" 2>&1 || true ) & P1=$!
( $Q -c "$OT insert into public.trainings(team_id,training_date) values ('10000000-0000-0000-0000-00000000dd01',current_date-2)" > "$TMP/2" 2>&1 || true ) & P2=$!
( $Q -c "$OV select public.e04_close_club_season('$OS','$F')" > "$TMP/3" 2>&1 || true ) & P3=$!
( $Q -c "$OT select public.cancel_early_suspension_reset('ab000000-0000-0000-0000-00000000dd01','x')" > "$TMP/4" 2>&1 || true ) & P4=$!
wait $BG || fail "Abschluss bei gleichzeitigen Zugriffen"; wait $P1 $P2 $P3 $P4
grep -q "Karten, Sterne und Sperren" "$TMP/1" || fail "Karte während Abschluss: $(cat "$TMP/1")"
grep -q "keine Termine mehr angelegt" "$TMP/2" || fail "Training während Abschluss: $(cat "$TMP/2")"
grep -q "Karten, Sterne und Sperren" "$TMP/4" || fail "Stornierung während Abschluss: $(cat "$TMP/4")"
grep -q "ist abgeschlossen" "$TMP/3" || fail "zweiter Abschluss: $(cat "$TMP/3")"
[ "$(psql -XAtc "select count(*) from public.e04_club_season_closure_log where club_season_id='$OS'")" = "1" ] || fail "Protokoll doppelt"
echo "OK Abschluss läuft gerade: Karte, neues Training, Stornierung und zweiter Abschluss warten und werden dann abgelehnt"

if $Q -f $D/rollback_draft.sql 2>/dev/null; then fail "Rückweg trotz Abschluss"; fi
echo "OK Rückweg nach einem Abschluss abgelehnt"
echo "ALLE PRÜFUNGEN BESTANDEN ($VARIANT)"
