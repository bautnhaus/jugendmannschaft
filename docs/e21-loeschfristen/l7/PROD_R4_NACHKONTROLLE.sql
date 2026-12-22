-- E21 L7 PROD R4: Nachkontrolle nach dem Einspielen (nur lesen); gleiche Abfrage wie DEV (DB-MIG-2026-E21-L7)
select 'L7-Funktionen und Löschliste (5 erwartet)' as pruefung,
       ((to_regprocedure('public.e21_l7_plan(boolean,jsonb)') is not null)::int
      + (to_regprocedure('public.e21_l7_finish(uuid[],integer,text[],jsonb,integer)') is not null)::int
      + (to_regprocedure('e21_private.l7_account_due(uuid)') is not null)::int
      + (to_regprocedure('e21_private.l7_null_allowed(jsonb,jsonb,text[])') is not null)::int
      + (to_regclass('e21_private.l7_deleting') is not null)::int)::text as wert
union all select 'Schutz neu: je Tabelle _no_update mit Bedingung und _no_delete (10 erwartet)', count(*)::text
   from pg_trigger t
  where not t.tgisinternal and t.tgtype & 1 = 1 and t.tgtype & 2 = 2
    and t.tgrelid::regclass::text in ('team_season_closure_audit', 'matchday_early_suspension_reset_audit',
        'matchday_nomination_reminder_audit', 'training_behavior_event_audit', 'training_suspension_audit')
    and ((t.tgname like '%\_no\_update' and t.tgtype & (8|16) = 16 and pg_get_triggerdef(t.oid) like '%l7_null_allowed%')
      or (t.tgname like '%\_no\_delete' and t.tgtype & (8|16) = 8))
union all select 'Schutz alt _no_update_delete auf diesen Tabellen (0 erwartet)', count(*)::text
   from pg_trigger t
  where not t.tgisinternal and t.tgname like '%\_no\_update\_delete'
    and t.tgrelid::regclass::text in ('team_season_closure_audit', 'matchday_early_suspension_reset_audit',
        'matchday_nomination_reminder_audit', 'training_behavior_event_audit', 'training_suspension_audit')
union all select 'Wiederherstellungs-Protokolle actor_user_id darf leer sein (Versuche/Belege)',
       string_agg(is_nullable, '/' order by table_name)
   from information_schema.columns
  where table_schema = 'ap_br02_private' and table_name in ('restore_attempts', 'restore_receipts') and column_name = 'actor_user_id'
union all select 'authenticated/anon dürfen Plan, authenticated Abschluss',
       has_function_privilege('authenticated', 'public.e21_l7_plan(boolean,jsonb)', 'execute')::text || '/'
    || has_function_privilege('anon', 'public.e21_l7_plan(boolean,jsonb)', 'execute')::text || '/'
    || has_function_privilege('authenticated', 'public.e21_l7_finish(uuid[],integer,text[],jsonb,integer)', 'execute')::text
union all select 'service_role darf Plan/Abschluss/Löschliste schreiben',
       has_function_privilege('service_role', 'public.e21_l7_plan(boolean,jsonb)', 'execute')::text || '/'
    || has_function_privilege('service_role', 'public.e21_l7_finish(uuid[],integer,text[],jsonb,integer)', 'execute')::text || '/'
    || has_table_privilege('service_role', 'e21_private.l7_deleting', 'insert')::text
union all select 'authenticated: Schema e21_private nutzen',
       has_schema_privilege('authenticated', 'e21_private', 'usage')::text
union all select 'neueste Ledger-Version', (select version || ' ' || name from supabase_migrations.schema_migrations order by version desc limit 1);
