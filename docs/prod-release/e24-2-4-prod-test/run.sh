#!/usr/bin/env bash
# PROD-Fassungen E24 2a, 3a, IMG-SEC-04, 4b-1, 4b-2: isolierte Prüfung auf PROD-Ausgangsstand.
# Kein Zugriff auf Supabase. Erwartet PG*-Umgebungsvariablen (Server, Benutzer mit createdb).
# Jede Stufe läuft in einer eigenen, frischen Datenbank, wie die DEV-CI des jeweiligen Pakets.
set -euo pipefail
cd "$(dirname "$0")/../../.."
T=docs/prod-release/e24-2-4-prod-test
M=supabase/migrations
RB=supabase/rollback
Q="psql -v ON_ERROR_STOP=1 -q"
md5f() { psql -Atc "select md5(pg_get_functiondef('$1'::regprocedure))"; }
expect_fail() { if $Q -f "$1" 2>/dev/null; then echo "FEHLER: $2"; exit 1; fi; echo "OK $2 (abgelehnt)"; }
fresh() { export PGDATABASE="$1"; dropdb --if-exists "$1"; createdb "$1"; }

M2A=$M/20261215100000_e24_paket_2a_player_team_transfers_prod.sql
R2A=$RB/20261215100000_e24_paket_2a_player_team_transfers_prod_rollback.sql
M3A=$M/20261215100100_e24_paket_3a_club_players_without_duplicates_prod.sql
R3A=$RB/20261215100100_e24_paket_3a_club_players_without_duplicates_prod_rollback.sql
MIMG=$M/20261215100200_img_sec_04_player_photos_club_admin_context_prod.sql
RIMG=$RB/20261215100200_img_sec_04_player_photos_club_admin_context_prod_rollback.sql
M4B1=$M/20261215100300_e24_paket_4b1_restore_skip_after_transfer_prod.sql
R4B1=$RB/20261215100300_e24_paket_4b1_restore_skip_after_transfer_prod_rollback.sql
M4B2=$M/20261215100400_e24_paket_4b2_restore_transfer_history_prod.sql
R4B2=$RB/20261215100400_e24_paket_4b2_restore_transfer_history_prod_rollback.sql
PROT='public.protect_player_active_status()'

echo "== 2a (PROD)"
fresh e24_prod_2a
$Q -f docs/e24-paket-2a/test/bootstrap.sql
$Q -f docs/e24-paket-3a/test/bootstrap_3a.sql
$Q -f $T/prod_baseline_2a_3a.sql
$Q -f docs/e24-paket-1a/migration_draft.sql
expect_fail $R2A "Rückweg vor 2a"
$Q -f $M2A; echo "OK 2a ausgeführt"
$Q -f $R2A; test "$(md5f $PROT)" = f6ae30d5f496a1fb50b7582963d05f01 || { echo "FEHLER: Rückweg 2a nicht wortgleich"; exit 1; }
echo "OK Rückweg 2a stellt PROD-Stand wortgleich her"
$Q -f $M2A; echo "OK 2a erneut ausgeführt"
$Q -f docs/e24-paket-2a/test/assertions.sql; echo "OK 2a-Prüfungen bestanden"
expect_fail $M2A "zweite Ausführung 2a"
expect_fail $R2A "Rückweg 2a nach echten Wechseln"

echo "== 3a (PROD)"
fresh e24_prod_3a
$Q -f docs/e24-paket-2a/test/bootstrap.sql
$Q -f docs/e24-paket-3a/test/bootstrap_3a.sql
$Q -f $T/prod_baseline_2a_3a.sql
$Q -f docs/e24-paket-1a/migration_draft.sql
$Q -f $M2A
expect_fail $R3A "Rückweg vor 3a"
$Q -f $M3A; $Q -f $R3A
test "$(md5f 'public.get_club_players(uuid)')" = ac888430d694c3d820b5209ce03f8368 || { echo "FEHLER: Rückweg 3a nicht wortgleich"; exit 1; }
echo "OK Rückweg 3a stellt PROD-Stand wortgleich her"
$Q -f $M3A
$Q -f docs/e24-paket-3a/test/assertions.sql; echo "OK 3a-Prüfungen bestanden"
expect_fail $M3A "zweite Ausführung 3a"
$Q -f $R3A
test "$(md5f 'public.get_club_players(uuid)')" = ac888430d694c3d820b5209ce03f8368
echo "OK Rückweg 3a nach Wechseln"

echo "== IMG-SEC-04 (PROD)"
fresh e24_prod_img
$Q -f docs/img-sec-04/test/bootstrap.sql
$Q -f $T/prod_baseline_img_sec_04.sql
$Q -f $T/img_sec_04_prod_rollback_assertions.sql; echo "OK Verhalten vor der Migration"
expect_fail $RIMG "Rückweg vor IMG-SEC-04"
$Q -f $MIMG
$Q -f $T/img_sec_04_prod_assertions.sql; echo "OK IMG-SEC-04-Prüfungen bestanden"
expect_fail $MIMG "zweite Ausführung IMG-SEC-04"
$Q -f $RIMG
test "$(md5f 'private.can_manage_player_photo(uuid,uuid)')" = 467da31d323b50ef39d70513a8e93cac || { echo "FEHLER: Rückweg IMG-SEC-04 nicht wortgleich"; exit 1; }
$Q -f $T/img_sec_04_prod_rollback_assertions.sql; echo "OK Rückweg IMG-SEC-04 wortgleich, Verhalten wie vorher"
$Q -f $MIMG; $Q -f $T/img_sec_04_prod_assertions.sql; echo "OK IMG-SEC-04 erneut ausgeführt"

echo "== 4b-1 (PROD, Rumpf = DEV)"
fresh e24_prod_4b1
D=docs/e24-paket-4b1
SRC=$M/20261208220000_ap_br02_restore_apply_v1_discipline.sql
APPLY='ap_br02_private.apply_restore_preview_receipt_v1(uuid,uuid,uuid,text,text,text,jsonb)'
$Q -f $D/test/bootstrap.sql
{ sed -n '26,275p' $SRC; echo; sed -n '277,996p' $SRC; } | $Q
test "$(md5f "$APPLY")" = 51f9ba26e26fa5c47b20355d3b4a28c1
expect_fail $R4B1 "Rückweg vor 4b-1"
$Q -f $M4B1; test "$(md5f "$APPLY")" = 909eb5056d184df4107fb873310bff3d
expect_fail $M4B1 "zweite Ausführung 4b-1"
$Q -f $D/test/skip_condition.sql
$Q -f $R4B1; test "$(md5f "$APPLY")" = 51f9ba26e26fa5c47b20355d3b4a28c1
$Q -f $M4B1; test "$(md5f "$APPLY")" = 909eb5056d184df4107fb873310bff3d
echo "OK 4b-1 (51f9ba26… → 909eb505…, Rückweg wortgleich)"

echo "== 4b-2 (PROD, Rumpf = DEV, nach 2a-PROD)"
fresh e24_prod_4b2
D=docs/e24-paket-4b2
ISSUE='ap_br02_private.issue_restore_preview_receipt_v2(uuid,uuid,uuid,text,text,text,jsonb,text,integer,integer,jsonb)'
$Q -f docs/e24-paket-2a/test/bootstrap.sql
$Q -f docs/e24-paket-3a/test/bootstrap_3a.sql
$Q -f $T/prod_baseline_2a_3a.sql
$Q -f docs/e24-paket-1a/migration_draft.sql
$Q -f $M2A
$Q -f $D/test/bootstrap.sql
$Q -f $M/20261204063000_ap_br02_restore_receipt_attempt_foundation_dev.sql
sed -n '156,157p' $M/20261205182000_ap_br02_restore_receipt_snapshot_v17_dev.sql | $Q
{ sed -n '18,186p' $M/20261206190000_ap_br02_restore_apply_v1.sql; } | $Q
{ sed -n '26,275p' $SRC; echo; sed -n '277,996p' $SRC; } | $Q
$Q -f $M4B1
for f in "$APPLY:909eb5056d184df4107fb873310bff3d" "$ISSUE:02b60b703c0ae8fda3a00f6d4c64a72a" \
         "public.e24_transfers_reject_mutation():923d183eca4233282ea7cf44acda281b" \
         "public.e24_create_initial_membership():7f1450346ce194dfe63a871676ee7f9b"; do
  test "$(md5f "${f%:*}")" = "${f##*:}" || { echo "FEHLER: Ausgangsstand ${f%:*}"; exit 1; }
done
$Q -f $D/test/before.sql
expect_fail $R4B2 "Rückweg vor 4b-2"
$Q -f $M4B2
expect_fail $M4B2 "zweite Ausführung 4b-2"
$Q -f $D/test/assertions.sql
$Q -f $R4B2
test "$(md5f "$APPLY")" = 909eb5056d184df4107fb873310bff3d && test "$(md5f "$ISSUE")" = 02b60b703c0ae8fda3a00f6d4c64a72a
$Q -f $M4B2
test "$(md5f "$APPLY")" = 2fe31766b7fc8e3e3a047485f06d2a9e && test "$(md5f "$ISSUE")" = a5885c5978d433262885644262b06ba8
echo "OK 4b-2 (Prüfungen bestanden, Rückweg wortgleich, neuer Stand 2fe31766…/a5885c59…)"

echo "ALLE STUFEN BESTANDEN"
