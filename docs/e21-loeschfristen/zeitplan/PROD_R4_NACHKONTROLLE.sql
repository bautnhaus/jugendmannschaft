-- E21 Wochenprüfung PROD R4: Nachkontrolle (nur lesen); gleiche Abfrage wie DEV (DB-MIG-2026-E21-WOCHE)
select 'Funktion vorhanden (true erwartet)' as pruefung,
       (to_regprocedure('public.e21_weekly_check()') is not null)::text as wert
union all select 'authenticated/anon dürfen aufrufen (false/false erwartet)',
       has_function_privilege('authenticated', 'public.e21_weekly_check()', 'execute')::text || '/'
    || has_function_privilege('anon', 'public.e21_weekly_check()', 'execute')::text
union all select 'service_role darf aufrufen (true erwartet)',
       has_function_privilege('service_role', 'public.e21_weekly_check()', 'execute')::text
union all select 'neueste Ledger-Version', (select version || ' ' || name from supabase_migrations.schema_migrations order by version desc limit 1);
