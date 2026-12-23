-- PROD-Fassung von 20261223100000_e21_weekly_check_dev.sql (Ziel: Supabase PROD qdugtpzgefpswnnqbusd).
-- Rumpf ab Zeile 3 identisch mit der DEV-Datei (siehe docs/prod-release/E21_WOCHENPRUEFUNG_PROD_RELEASE_PLAN_2026-12-23.md).
-- E21 / D07 – Wochenprüfung der Löschfristen (ENTWURF)
-- Konzept und Entscheidungen Z-F1 bis Z-F10: docs/e21-loeschfristen/zeitplan/KONZEPT.md
--
-- public.e21_weekly_check(): startet die vorhandenen Trockenläufe (L2, L4, L6a Notizen, L6a Fotos, L7)
-- und gibt nur zurück, ob etwas fällig oder unklar ist: {"faellig": true|false, "unklar": true|false}.
-- Löscht nichts. Jeder Trockenlauf schreibt wie bisher seine Protokollzeile mit Anzahlen in
-- e21_private.retention_runs; dazu kommt eine Zeile „Wochenpruefung“ mit den beiden Ja/Nein-Werten.
-- Nur für die Edge Function e21-weekly-check (service_role). Kein Zeitplan in der Datenbank:
-- den Zeitplan führt der GitHub-Ablauf „E21 Wochenprüfung“ (Z-F3).
-- Unklar: Schlüssel, die mit „unklar“ beginnen oder auf „_unklar“ enden. Nicht gewertet: „paket“,
-- „sperren_aktiv“, „geloeschte_kennungen“ (nur Übersicht). Jede andere Anzahl über 0 heißt „fällig“.

begin;

do $pre$
begin
  if to_regprocedure('e21_private.retention_dry_run()') is null
     or to_regprocedure('e21_private.retention_run_l4(boolean,jsonb)') is null
     or to_regprocedure('e21_private.retention_run_l6a(boolean,jsonb)') is null
     or to_regprocedure('public.e21_l6a_photo_plan(boolean,jsonb)') is null
     or to_regprocedure('public.e21_l7_plan(boolean,jsonb)') is null then
    raise exception 'E21 Wochenprüfung Vorprüfung: L2, L4, L6a oder L7 fehlt';
  end if;
  if to_regprocedure('public.e21_weekly_check()') is not null then
    raise exception 'E21 Wochenprüfung Vorprüfung: schon ausgeführt';
  end if;
end
$pre$;

create function public.e21_weekly_check()
returns jsonb
language plpgsql
security definer
set search_path to 'pg_catalog', 'public'
as $function$
declare
  v_start  timestamptz := clock_timestamp();
  v_parts  jsonb[];
  v_part   jsonb;
  v_key    text;
  v_val    jsonb;
  v_due    boolean := false;
  v_unklar boolean := false;
begin
  v_parts := array[
    e21_private.retention_dry_run(),
    e21_private.retention_run_l4(false, null),
    e21_private.retention_run_l6a(false, null),
    public.e21_l6a_photo_plan(false, null) -> 'counts',
    public.e21_l7_plan(false, null) -> 'counts'];

  foreach v_part in array v_parts loop
    if v_part is null or jsonb_typeof(v_part) <> 'object' then
      raise exception 'E21 Wochenprüfung: ein Trockenlauf hat kein Ergebnis geliefert';
    end if;
    for v_key, v_val in select key, value from jsonb_each(v_part) loop
      continue when v_key in ('paket', 'sperren_aktiv', 'geloeschte_kennungen');
      continue when jsonb_typeof(v_val) <> 'number' or (v_val #>> '{}')::numeric <= 0;
      if v_key like 'unklar%' or v_key like '%\_unklar' then
        v_unklar := true;
      else
        v_due := true;
      end if;
    end loop;
  end loop;

  insert into e21_private.retention_runs(mode, duration_ms, counts)
  values ('dry_run', (extract(epoch from clock_timestamp() - v_start) * 1000)::integer,
          jsonb_build_object('paket', 'Wochenpruefung', 'faellig', v_due, 'unklar', v_unklar));
  return jsonb_build_object('faellig', v_due, 'unklar', v_unklar);
end;
$function$;

revoke all on function public.e21_weekly_check() from public, anon, authenticated;
grant execute on function public.e21_weekly_check() to service_role;

commit;
