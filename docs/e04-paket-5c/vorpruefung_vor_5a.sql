-- E04 Paket 5c: frühe lesende Prüfung VOR 5a (nur SELECT, ändert nichts). Zeigt, ob 5c später passt.
-- Erwartet: e21_voraussetzungen = true, paket_5c_vorhanden = false, treffer_wochenpruefung = 1.
select jsonb_build_object(
  'e21_voraussetzungen', to_regclass('e21_private.legal_holds') is not null and to_regclass('e21_private.retention_runs') is not null
     and to_regprocedure('e21_private.is_held(text,uuid)') is not null and to_regprocedure('e21_private.l7_null_allowed(jsonb,jsonb,text[])') is not null,
  'paket_5c_vorhanden', to_regprocedure('e21_private.retention_run_e04_plan(boolean,jsonb)') is not null,
  'e21_l5c_vorhanden', to_regprocedure('e21_private.retention_run_l5c(boolean,jsonb)') is not null,
  'treffer_wochenpruefung', (select (length(d) - length(replace(d, t, ''))) / length(t) from (select
     pg_get_functiondef(to_regprocedure('public.e21_weekly_check()')) as d,
     E'    public.e21_l7_plan(false, null) -> ''counts''];\n' as t) x)
) as ergebnis;
