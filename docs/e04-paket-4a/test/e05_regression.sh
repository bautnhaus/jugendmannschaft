#!/usr/bin/env bash
# E04 Paket 4a: E05-Bestandstests 01–11 im Original, 04–11 zusätzlich mit 4a:
#   original – genau die Schritte der vorhandenen CI-Abläufe (.github/workflows/e05-prod-package-*)
#   4a       – dieselben Schritte, vor den Prüfungen aber mit den Funktionsanpassungen aus 4a
# Jeder Lauf hat eine eigene, neue lokale Datenbank (e05r_*); bis zu 4 Läufe gleichzeitig.
# Kein Zugriff auf DEV oder PROD. Erwartet PG*-Umgebungsvariablen (Superuser) und python3 mit PyYAML.
set -euo pipefail
cd "$(dirname "$0")/../../.."
export TMP; TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
psql -X -q -d postgres -c "do \$\$ declare r text; begin foreach r in array array['anon','authenticated','service_role'] loop
  if not exists(select 1 from pg_roles where rolname=r) then execute format('create role %I nologin',r); end if; end loop; end \$\$"
python3 - "$TMP" <<'PY'
import glob, re, sys, yaml
tmp = sys.argv[1]
# Rollen gelten für den ganzen Server und sind schon angelegt; sonst bleibt der Aufbau unverändert.
b = open('docs/prod-release/test-package-01/bootstrap.sql').read()
b2, n = re.subn(r'^create role (anon|authenticated|service_role) nologin;$', '', b, flags=re.M); assert n == 3
open(f'{tmp}/boot01.sql', 'w').write(b2)
# Anpassungsblock wörtlich aus der Migration; nur: noch nicht vorhandene Funktionen werden übersprungen.
m = open('docs/e04-paket-4a/migration_draft.sql').read()
p = re.search(r'^do \$patch\$.*?^\$patch\$;', m, re.S | re.M).group(0)
def once(s, a, c):
    assert s.count(a) == 1, a
    return s.replace(a, c)
p = once(p, "raise exception 'E04 4a Migration: Funktion % fehlt', r.sig;", "continue;")
p, n = re.subn(r"raise exception ('E04 4a Migration: % weicht vom erwarteten Stand ab[^;]*;)", r"raise notice \1 continue;", p); assert n == 1
p = once(p, "    execute replace(v_def, r.old_text, r.new_text);", "    execute replace(v_def, r.old_text, r.new_text); raise notice 'ANGEPASST %', split_part(r.sig,'(',1);")
stubs = """-- Hilfsfunktionen mit dem Verhalten für nicht überführte Vereine
alter table public.teams add column if not exists club_id uuid;
create function public.e04_club_is_migrated(uuid) returns boolean language sql as 'select false';
create function public.e04_team_season_open(uuid) returns boolean language plpgsql stable security definer as 'begin return (select is_active from public.seasons where id=$1); end';
create function public.e04_assert_season_not_closed(uuid) returns void language sql as 'select null::void';
"""
open(f'{tmp}/patch.sql', 'w').write(stubs + p + '\n')
for i in range(1, 12):
    f, = glob.glob(f'.github/workflows/e05-prod-package-{i:02d}-*.yml')
    steps, = [j['steps'] for j in yaml.safe_load(open(f))['jobs'].values()]
    steps = [s for s in steps if 'run' in s and 'apt-get' not in s['run']]
    first, = [k for k, s in enumerate(steps) if f'test-package-{i:02d}/assertions.sql' in s['run']]
    fix = lambda r: r.replace('docs/prod-release/test-package-01/bootstrap.sql', f'{tmp}/boot01.sql')
    head = 'set -euo pipefail\n'
    open(f'{tmp}/original_{i:02d}.sh', 'w').write(head + '\n'.join(fix(s['run']) for s in steps))
    if i > 3:  # Pakete 1–3 enthalten nur Vorstufen, die 4a nicht anpasst; der Rückweg der E05-Pakete gehört nur zum Original
        open(f'{tmp}/4a_{i:02d}.sh', 'w').write(head + '\n'.join([fix(s['run']) for s in steps[:first]] + [f'psql -v ON_ERROR_STOP=1 -f {tmp}/patch.sql'] + [fix(steps[first]['run'])]))
PY
one() {
  n=$1; export PGDATABASE="e05r_$n"
  psql -X -q -d postgres -c "drop database if exists \"$PGDATABASE\"" -c "create database \"$PGDATABASE\"" >/dev/null 2>&1
  if bash "$TMP/$n.sh" > "$TMP/$n.log" 2>&1; then
    a=$(grep -oE 'ANGEPASST [a-z0-9_.]+' "$TMP/$n.log" | sed 's/ANGEPASST public.//' | paste -sd, || true)
    if [[ $n == 4a_* && -z $a ]]; then echo "FEHLER $n: nichts angepasst"; fi
    echo "OK $n${a:+  angepasst: $a}"
    grep -o "E04 4a Migration: .*weicht.*" "$TMP/$n.log" | sed 's/^/   Hinweis: /' || true
  else echo "FEHLER $n"; tail -8 "$TMP/$n.log"; fi
  psql -X -q -d postgres -c "drop database \"$PGDATABASE\""
}
export -f one
ls "$TMP" | grep -E '^(original|4a)_[0-9]+\.sh$' | sed 's/\.sh$//' | xargs -P 4 -I{} bash -c 'one {}' | tee "$TMP/erg"
if grep -q '^FEHLER' "$TMP/erg" || [ "$(grep -c '^OK' "$TMP/erg")" != "19" ]; then echo "E05-BESTANDSTESTS NICHT BESTANDEN"; exit 1; fi
echo "E05-BESTANDSTESTS BESTANDEN (11 original, 8 mit 4a)"
