#!/usr/bin/env bash
# E21 Paket L3: Ablauf der isolierten Prüfung (lokal und in der CI). Erwartet PG*-Umgebungsvariablen
# und eine leere Datenbank.
set -euo pipefail
cd "$(dirname "$0")/../../../.."
DIR=docs/e21-loeschfristen/l3
M=supabase/migrations
Q="psql -v ON_ERROR_STOP=1 -q"
md5f() { psql -Atc "select md5(pg_get_functiondef('$1'::regprocedure))"; }
APPLY='ap_br02_private.apply_restore_preview_receipt_v1(uuid,uuid,uuid,text,text,text,jsonb)'

# Ausgangsstand wie DEV/PROD: Wiederherstellung auf dem Stand E24 4b-2 (Kette aus docs/e24-paket-4b2/test/run.sh),
# dann L1 und L2.
$Q -f docs/e24-paket-2a/test/bootstrap.sql
$Q -f docs/e24-paket-1a/migration_draft.sql
$Q -f docs/e24-paket-2a/migration_draft.sql
$Q -f docs/e24-paket-4b2/test/bootstrap.sql
$Q -f $M/20261204063000_ap_br02_restore_receipt_attempt_foundation_dev.sql
sed -n '156,157p' $M/20261205182000_ap_br02_restore_receipt_snapshot_v17_dev.sql | $Q
{ sed -n '18,186p' $M/20261206190000_ap_br02_restore_apply_v1.sql; } | $Q
SRC=$M/20261208220000_ap_br02_restore_apply_v1_discipline.sql
{ sed -n '26,275p' $SRC; echo; sed -n '277,996p' $SRC; } | $Q
$Q -f docs/e24-paket-4b1/migration_draft.sql
$Q -f docs/e24-paket-4b2/test/before.sql
$Q -f docs/e24-paket-4b2/migration_draft.sql
test "$(md5f "$APPLY")" = "2fe31766b7fc8e3e3a047485f06d2a9e" || { echo "FEHLER: Wiederherstellung nicht auf dem Stand 4b-2"; exit 1; }
$Q -f docs/e21-loeschfristen/l1/test/bootstrap.sql
$Q -f docs/e21-loeschfristen/l1/migration_draft.sql
$Q -f $DIR/test/bootstrap.sql
$Q -f docs/e21-loeschfristen/l2/migration_draft.sql
echo "OK Ausgangsstand (Wiederherstellung 4b-2 = 2fe31766…, L1, L2)"

if $Q -f $DIR/rollback_draft.sql 2>/dev/null; then echo "FEHLER: Rückweg ohne L3 ausgeführt"; exit 1; fi
echo "OK Rückweg vor L3 abgelehnt"
$Q -f $DIR/migration_draft.sql
echo "OK Migration ausgeführt"
if $Q -f $DIR/migration_draft.sql 2>/dev/null; then echo "FEHLER: zweite Ausführung nicht abgebrochen"; exit 1; fi
echo "OK zweite Ausführung abgebrochen"
$Q -f $DIR/test/assertions.sql
test "$(md5f "$APPLY")" = "2fe31766b7fc8e3e3a047485f06d2a9e" || { echo "FEHLER: Wiederherstellungs-Funktion verändert"; exit 1; }
echo "OK Wiederherstellungs-Funktion unverändert"

# Fehlt die Liste (z. B. nach Rückbau von L2), blockiert das Sicherheitsnetz nichts.
$Q <<'SQL'
begin;
alter table e21_private.deleted_records rename to deleted_records_weg;
insert into public.players(id, team_id, name) values
  ('00000000-0000-4000-8000-0000000003d0','00000000-0000-4000-8000-00000000aaaa','ohne Liste');
rollback;
SQL
echo "OK ohne Liste kein Abbruch"

$Q -f $DIR/rollback_draft.sql
test "$(psql -Atc "select count(*) from pg_trigger where tgname = 'e21_guard_not_deleted'")" = "0"
test "$(psql -Atc "select to_regprocedure('public.e21_restore_deleted_ids(uuid[])') is null and to_regprocedure('e21_private.guard_not_deleted()') is null and to_regclass('e21_private.deleted_records_record_id') is null")" = "t"
test "$(psql -Atc "select count(*) from e21_private.deleted_records")" = "3"
echo "OK Rückweg entfernt Trigger, Funktionen und Index; Liste bleibt"
$Q -f $DIR/migration_draft.sql
echo "OK erneut ausgeführt"
