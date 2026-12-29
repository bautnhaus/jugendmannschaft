-- E04 Paket 5c: Nachkontrolle direkt nach der Migration (nur SELECT, ändert nichts).
select jsonb_build_object(
  'neue_tabellen', (select count(*) from pg_class where oid in (to_regclass('e21_private.e04_plan_log_deleting'), to_regclass('e21_private.e04_executed_seasons'))),
  'neue_funktionen', (select count(*) from pg_proc where oid in (to_regprocedure('e21_private.retention_run_e04_plan(boolean,jsonb)'), to_regprocedure('e21_private.e04_plan_log_delete_allowed(uuid)'))),
  'schutz_mit_ausnahme', (select count(*) from pg_trigger where tgrelid = 'public.e04_season_plan_log'::regclass and tgname = 'e04_plan_log_no_delete'
     and tgenabled = 'O' and pg_get_triggerdef(oid) like '%e04_plan_log_delete_allowed%'),
  'schutz_trigger_gesamt', (select count(*) from pg_trigger where tgrelid = 'public.e04_season_plan_log'::regclass and not tgisinternal),
  'saison_loeschen_angepasst', position('e04_executed_seasons' in pg_get_functiondef('public.e04_delete_club_season(uuid)'::regprocedure)) > 0,
  'wochenpruefung_angepasst', position('retention_run_e04_plan' in pg_get_functiondef('public.e21_weekly_check()'::regprocedure)) > 0,
  'zugriff_fuer_nutzer', (select count(*) from unnest(array['anon','authenticated','service_role']) r
     where has_function_privilege(r, 'e21_private.retention_run_e04_plan(boolean,jsonb)', 'execute')
        or has_table_privilege(r, 'e21_private.e04_plan_log_deleting', 'select,insert,update,delete')
        or has_table_privilege(r, 'e21_private.e04_executed_seasons', 'select,insert,update,delete')),
  'wochenpruefung_nur_dienst', has_function_privilege('service_role', 'public.e21_weekly_check()', 'execute')
     and not has_function_privilege('authenticated', 'public.e21_weekly_check()', 'execute') and not has_function_privilege('anon', 'public.e21_weekly_check()', 'execute'),
  'merker', (select count(*) from e21_private.e04_executed_seasons),
  'ausnahmeliste', (select count(*) from e21_private.e04_plan_log_deleting),
  'planungen', (select count(*) from public.e04_season_plan_entries),
  'ausfuehrungen', (select count(*) from public.e04_season_plan_log)
) as ergebnis;
