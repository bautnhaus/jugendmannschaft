#!/usr/bin/env bash
# E04 Paket 5a: Bestandstests E24 2a gegen die angepasste Wechselfunktion. Kein Zugriff auf DEV oder PROD.
# Erwartet PG*-Umgebungsvariablen (Superuser „postgres“) und eine leere Datenbank.
# Eingespielt wird nur Abschnitt 3 der Migration, wörtlich herausgeschnitten.
set -euo pipefail
cd "$(dirname "$0")/../../.."
export PGOPTIONS="-c client_min_messages=warning"
E24=docs/e24-paket-2a; TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
Q="psql -X -v ON_ERROR_STOP=1 -q -o /dev/null"
$Q -f $E24/test/bootstrap.sql; $Q -f docs/e24-paket-1a/migration_draft.sql; $Q -f $E24/migration_draft.sql
sed -n '/^-- 3\. E24-Wechsel/,/^-- 4\. Hilfen/p' docs/e04-paket-5a/migration_draft.sql > "$TMP/3.sql"
grep -q "create or replace function public.e24_transfer_players" "$TMP/3.sql" || { echo "FEHLER: Abschnitt 3 nicht gefunden"; exit 1; }
$Q -f "$TMP/3.sql"
PGOPTIONS="" psql -X -v ON_ERROR_STOP=1 -q -At -f $E24/test/assertions.sql > "$TMP/a.log" 2>&1 || { tail -5 "$TMP/a.log"; exit 1; }
echo "OK Bestandstests E24 2a mit 5a: $(grep -c 'NOTICE:  OK' "$TMP/a.log") Einzelprüfungen"
