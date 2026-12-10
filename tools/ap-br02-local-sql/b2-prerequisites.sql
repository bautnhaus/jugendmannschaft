-- AP-BR02 B2: read-only Vergleich der Voraussetzungen (Tabellen, Trigger, Hilfsfunktionen) PROD <-> DEV.
with t(name) as (values ('teams'),('clubs'),('players'),('positions'),('seasons'),('training_series'),('trainings'),('matchdays'),('attendance'),('training_responses'),('matchday_players'),('training_behavior_events'),('training_suspensions'),('training_suspension_exceptions'),('matchday_early_suspension_resets'),('matchday_nomination_reminders'),('training_behavior_event_audit'),('training_suspension_audit'),('matchday_early_suspension_reset_audit'),('matchday_nomination_reminder_audit'),('user_club_context'),('user_team_context'),('team_member_roles'),('global_user_roles'),('club_members'),('club_member_roles')),
tb as (
 select 'table ¦ public.'||t.name||' ¦ '||coalesce(
  (select 'cols='||md5(string_agg(a.attname||' '||format_type(a.atttypid,a.atttypmod)||' nn='||a.attnotnull||' def='||coalesce(pg_get_expr(d.adbin,d.adrelid),''), ';' order by a.attname))
     ||'|con='||md5(coalesce((select string_agg(conname||':'||pg_get_constraintdef(o.oid),';' order by conname) from pg_constraint o where o.conrelid=c.oid),''))
     ||'|trg='||coalesce((select string_agg(g.tgname||'>'||pf.proname||':'||md5(pf.prosrc)||':'||md5(pg_get_triggerdef(g.oid)),',' order by g.tgname) from pg_trigger g join pg_proc pf on pf.oid=g.tgfoid where g.tgrelid=c.oid and not g.tgisinternal),'')
     ||'|rls='||c.relrowsecurity
   from pg_class c left join pg_attribute a on a.attrelid=c.oid and a.attnum>0 and not a.attisdropped left join pg_attrdef d on d.adrelid=a.attrelid and d.adnum=a.attnum
   where c.oid=to_regclass('public.'||t.name) group by c.oid, c.relrowsecurity),'MISSING') line from t),
fn as (
 select 'function ¦ '||n.nspname||'.'||p.proname||'('||pg_get_function_identity_arguments(p.oid)||') ¦ '||md5(p.prosrc)||'|secdef='||p.prosecdef||'|cfg='||coalesce(array_to_string(p.proconfig,','),'') line
 from pg_proc p join pg_namespace n on n.oid=p.pronamespace
 where (n.nspname='public' and p.proname in ('is_team_admin','is_super_admin','can_manage_club_context','is_club_member','is_club_admin'))
    or (n.nspname='private' and p.proname='can_view_club_asset')
    or (n.nspname='auth' and p.proname in ('uid','jwt'))),
conflict as (
 select 'conflict ¦ '||coalesce((select string_agg(x,',') from (
   select 'schema:'||nspname x from pg_namespace where nspname like 'ap_br02%'
   union all select 'func:'||n.nspname||'.'||p.proname from pg_proc p join pg_namespace n on n.oid=p.pronamespace where p.proname like 'ap_br02%' or n.nspname like 'ap_br02%'
   union all select 'rel:'||c.oid::regclass::text from pg_class c where c.relname like 'restore_receipts%' or c.relname like 'restore_attempts%') q),'none') line),
misc as (
 select 'auth.users ¦ '||(to_regclass('auth.users') is not null)::text line
 union all select 'gen_random_uuid ¦ '||(to_regprocedure('gen_random_uuid()') is not null)::text
 union all select 'pg_version ¦ '||current_setting('server_version_num')
 union all select 'ledger_last ¦ '||(select string_agg(version||':'||coalesce(name,''),', ' order by version desc) from (select * from supabase_migrations.schema_migrations order by version desc limit 3) l))
select line from (select line from tb union all select line from fn union all select line from conflict union all select line from misc) z order by line;
