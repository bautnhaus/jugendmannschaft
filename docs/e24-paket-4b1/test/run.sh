#!/usr/bin/env bash
# E24 Paket 4b-1: Ablauf der isolierten Prüfung (lokal und in der CI). Erwartet PG*-Umgebungsvariablen.
set -euo pipefail
cd "$(dirname "$0")/../../.."
SRC=supabase/migrations/20261208220000_ap_br02_restore_apply_v1_discipline.sql
DIR=docs/e24-paket-4b1
Q="psql -v ON_ERROR_STOP=1 -q"
md5_apply() { psql -Atc "select md5(pg_get_functiondef('ap_br02_private.apply_restore_preview_receipt_v1(uuid,uuid,uuid,text,text,text,jsonb)'::regprocedure))"; }
$Q -f $DIR/test/bootstrap.sql
# Ausgangsstand wortgleich aus der AP-BR02-Migration (Zeilen 26–275 Hilfsfunktion, 277–996 Apply-Funktion, je mit Rechten).
{ sed -n '26,275p' $SRC; echo; sed -n '277,996p' $SRC; } | $Q
test "$(md5_apply)" = "51f9ba26e26fa5c47b20355d3b4a28c1" || { echo "FEHLER: Ausgangsstand weicht von DEV ab"; exit 1; }
echo "OK Ausgangsstand = DEV (51f9ba26…)"
if $Q -f $DIR/rollback_draft.sql 2>/dev/null; then echo "FEHLER: Rückweg ohne 4b-1 ausgeführt"; exit 1; fi
echo "OK Rückweg vor 4b-1 abgelehnt"
$Q -f $DIR/migration_draft.sql
test "$(md5_apply)" = "909eb5056d184df4107fb873310bff3d" || { echo "FEHLER: neuer Stand falsch"; exit 1; }
echo "OK Migration ausgeführt (909eb505…)"
if $Q -f $DIR/migration_draft.sql 2>/dev/null; then echo "FEHLER: zweite Ausführung nicht abgebrochen"; exit 1; fi
echo "OK zweite Ausführung abgebrochen"
$Q -f $DIR/test/skip_condition.sql
$Q -f $DIR/rollback_draft.sql
test "$(md5_apply)" = "51f9ba26e26fa5c47b20355d3b4a28c1" || { echo "FEHLER: Rückweg unvollständig"; exit 1; }
echo "OK Rückweg stellt Ausgangsstand wortgleich her"
$Q -f $DIR/migration_draft.sql
test "$(md5_apply)" = "909eb5056d184df4107fb873310bff3d"
echo "OK erneut ausgeführt"
