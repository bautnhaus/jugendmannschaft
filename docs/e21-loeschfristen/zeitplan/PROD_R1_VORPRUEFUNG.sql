-- E21 Wochenprüfung PROD R1: Vorprüfung (nur lesen; nur Aufbau, keine Daten)
select 'Trockenläufe L2/L4/L6a/L6a-Fotos/L7 vorhanden (5 erwartet)' as pruefung,
       ((to_regprocedure('e21_private.retention_dry_run()') is not null)::int
      + (to_regprocedure('e21_private.retention_run_l4(boolean,jsonb)') is not null)::int
      + (to_regprocedure('e21_private.retention_run_l6a(boolean,jsonb)') is not null)::int
      + (to_regprocedure('public.e21_l6a_photo_plan(boolean,jsonb)') is not null)::int
      + (to_regprocedure('public.e21_l7_plan(boolean,jsonb)') is not null)::int)::text as wert
union all select 'Wochenprüfung schon vorhanden (false erwartet)',
       (to_regprocedure('public.e21_weekly_check()') is not null)::text
union all select 'letzte Ledger-Versionen', string_agg(version || ' ' || name, ', ' order by version desc)
   from (select version, name from supabase_migrations.schema_migrations order by version desc limit 3) m;
