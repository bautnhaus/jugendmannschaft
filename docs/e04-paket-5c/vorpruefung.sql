-- E04 Paket 5c: lesende Vorprüfung (nur SELECT, ändert nichts). Vor der Ausführung in DEV/PROD einzeln freigeben.
-- Erwartet: voraussetzungen = true, paket_5c_vorhanden = false, treffer_* = 1, verweise = 0,
-- loesch_trigger = ["e04_season_plan_log.e04_plan_log_no_delete"].
select jsonb_build_object(
  'voraussetzungen', to_regclass('public.e04_season_plan_entries') is not null and to_regclass('public.e04_season_plan_log') is not null
     and to_regprocedure('public.e04_reject_plan_log_mutation()') is not null and to_regclass('e21_private.legal_holds') is not null
     and to_regprocedure('e21_private.is_held(text,uuid)') is not null and to_regclass('e21_private.retention_runs') is not null
     and to_regprocedure('e21_private.l7_null_allowed(jsonb,jsonb,text[])') is not null,
  'paket_5c_vorhanden', to_regprocedure('e21_private.retention_run_e04_plan(boolean,jsonb)') is not null,
  'e21_l5c_vorhanden', to_regprocedure('e21_private.retention_run_l5c(boolean,jsonb)') is not null,
  'treffer_saison_loeschen', (select (length(d) - length(replace(d, t, ''))) / length(t) from (select
     pg_get_functiondef(to_regprocedure('public.e04_delete_club_season(uuid)')) as d,
     E'  if exists (select 1 from public.e04_season_plan_log l where l.club_season_id = p_id) then\n' as t) x),
  'treffer_wochenpruefung', (select (length(d) - length(replace(d, t, ''))) / length(t) from (select
     pg_get_functiondef(to_regprocedure('public.e21_weekly_check()')) as d,
     E'    public.e21_l7_plan(false, null) -> ''counts''];\n' as t) x),
  'verweise', (select count(*) from pg_constraint where contype = 'f'
     and confrelid in (to_regclass('public.e04_season_plan_entries'), to_regclass('public.e04_season_plan_log'))),
  'loesch_trigger', (select coalesce(jsonb_agg(tgrelid::regclass::text || '.' || tgname), '[]'::jsonb) from pg_trigger
     where not tgisinternal and tgtype & 8 = 8
       and tgrelid in (to_regclass('public.e04_season_plan_entries'), to_regclass('public.e04_season_plan_log'))),
  'planungen', (select count(*) from public.e04_season_plan_entries),
  'ausfuehrungen', (select count(*) from public.e04_season_plan_log)
) as ergebnis;
