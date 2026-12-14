#!/usr/bin/env bash
# E24 Paket 4b-2: Ablauf der isolierten Prüfung (lokal und in der CI). Erwartet PG*-Umgebungsvariablen
# und eine leere Datenbank.
set -euo pipefail
cd "$(dirname "$0")/../../.."
DIR=docs/e24-paket-4b2
M=supabase/migrations
Q="psql -v ON_ERROR_STOP=1 -q"
md5f() { psql -Atc "select md5(pg_get_functiondef('$1'::regprocedure))"; }
APPLY='ap_br02_private.apply_restore_preview_receipt_v1(uuid,uuid,uuid,text,text,text,jsonb)'
ISSUE='ap_br02_private.issue_restore_preview_receipt_v2(uuid,uuid,uuid,text,text,text,jsonb,text,integer,integer,jsonb)'

# Ausgangsstand wie DEV: Paket 1a/2a (Fixture aus 2a), AP-BR02 Beleg/Versuch, Funktionen wortgleich.
$Q -f docs/e24-paket-2a/test/bootstrap.sql
$Q -f docs/e24-paket-1a/migration_draft.sql
$Q -f docs/e24-paket-2a/migration_draft.sql
$Q -f $DIR/test/bootstrap.sql
$Q -f $M/20261204063000_ap_br02_restore_receipt_attempt_foundation_dev.sql
sed -n '156,157p' $M/20261205182000_ap_br02_restore_receipt_snapshot_v17_dev.sql | $Q
{ sed -n '18,186p' $M/20261206190000_ap_br02_restore_apply_v1.sql; } | $Q
SRC=$M/20261208220000_ap_br02_restore_apply_v1_discipline.sql
{ sed -n '26,275p' $SRC; echo; sed -n '277,996p' $SRC; } | $Q
$Q -f docs/e24-paket-4b1/migration_draft.sql
for f in "$APPLY:909eb5056d184df4107fb873310bff3d" "$ISSUE:02b60b703c0ae8fda3a00f6d4c64a72a" \
         "public.e24_transfers_reject_mutation():923d183eca4233282ea7cf44acda281b" \
         "public.e24_create_initial_membership():7f1450346ce194dfe63a871676ee7f9b" \
         "public.e24_guard_write_after_transfer():05793e70322f751c602ce11048ceedf4" \
         "public.e24_event_at(date,time without time zone):56f9760e7b88ae68c20ec1942e7625ff"; do
  fn="${f%:*}"; want="${f##*:}"
  test "$(md5f "$fn")" = "$want" || { echo "FEHLER: Ausgangsstand $fn weicht von DEV ab"; exit 1; }
done
echo "OK Ausgangsstand = DEV (6 Fingerabdrücke)"

# Wechsel vor der Migration (wird nachgetragen).
$Q -f $DIR/test/before.sql
if $Q -f $DIR/rollback_draft.sql 2>/dev/null; then echo "FEHLER: Rückweg ohne 4b-2 ausgeführt"; exit 1; fi
echo "OK Rückweg vor 4b-2 abgelehnt"
$Q -f $DIR/migration_draft.sql
echo "OK Migration ausgeführt"
if $Q -f $DIR/migration_draft.sql 2>/dev/null; then echo "FEHLER: zweite Ausführung nicht abgebrochen"; exit 1; fi
echo "OK zweite Ausführung abgebrochen"
$Q -f $DIR/test/assertions.sql
$Q -f $DIR/rollback_draft.sql
for f in "$APPLY:909eb5056d184df4107fb873310bff3d" "$ISSUE:02b60b703c0ae8fda3a00f6d4c64a72a"; do
  fn="${f%:*}"; want="${f##*:}"
  test "$(md5f "$fn")" = "$want" || { echo "FEHLER: Rückweg unvollständig ($fn)"; exit 1; }
done
echo "OK Rückweg stellt Ausgangsstand wortgleich her"
$Q -f $DIR/migration_draft.sql
echo "OK erneut ausgeführt"
for f in "$APPLY:2fe31766b7fc8e3e3a047485f06d2a9e" "$ISSUE:a5885c5978d433262885644262b06ba8"; do
  fn="${f%:*}"; want="${f##*:}"
  test "$(md5f "$fn")" = "$want" || { echo "FEHLER: neuer Stand $fn falsch"; exit 1; }
done
echo "OK neuer Stand (2fe31766…, a5885c59…)"
