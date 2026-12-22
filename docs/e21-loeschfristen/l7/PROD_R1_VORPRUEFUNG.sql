-- E21 L7 PROD R1: Vorprüfung (nur lesen; nur Aufbau und Anzahlen, keine Namen, E-Mail-Adressen oder Bilder)
with fk as (
  select n.nspname || '.' || c.relname || '.' || a.attname as spalte, con.conrelid, con.confdeltype
    from pg_constraint con
    join pg_class c on c.oid = con.conrelid join pg_namespace n on n.oid = c.relnamespace
    join pg_attribute a on a.attrelid = con.conrelid and a.attnum = con.conkey[1]
   where con.contype = 'f' and con.confrelid = 'auth.users'::regclass and n.nspname <> 'auth'),
schutz(tab, trg, fn, col) as (values
  ('public.team_season_closure_audit',             'team_season_closure_audit_no_update_delete',             'e05_reject_season_closure_audit_mutation',         'closed_by'),
  ('public.matchday_early_suspension_reset_audit', 'matchday_early_suspension_reset_audit_no_update_delete', 'e05_reject_early_reset_audit_mutation',            'changed_by'),
  ('public.matchday_nomination_reminder_audit',    'matchday_nomination_reminder_audit_no_update_delete',    'epic23_reject_nomination_reminder_audit_mutation', 'changed_by'),
  ('public.training_behavior_event_audit',         'training_behavior_event_audit_no_update_delete',         'e05_reject_event_audit_mutation',                  'changed_by'),
  ('public.training_suspension_audit',             'training_suspension_audit_no_update_delete',             'e05_reject_suspension_audit_mutation',             'changed_by')),
ohne_recht as (
  select u.id from auth.users u where not e21_private.has_any_access(u.id)),
faellig as (
  select e.user_id as id from e21_private.account_access_end e
   where e.access_ended_at < now() - interval '30 days'
     and exists (select 1 from auth.users u where u.id = e.user_id)
     and not e21_private.has_any_access(e.user_id)
     and not e21_private.is_held('user', e.user_id)),
av as (
  select o.name, o.created_at from storage.objects o where o.bucket_id = 'profile-avatars')
select 'A1 L1/L2 vorhanden (4 erwartet)' as pruefung,
       ((to_regclass('e21_private.account_access_end') is not null)::int + (to_regclass('e21_private.retention_runs') is not null)::int
      + (to_regprocedure('e21_private.is_held(text,uuid)') is not null)::int + (to_regprocedure('e21_private.has_any_access(uuid)') is not null)::int)::text as wert
union all select 'A2 L7 schon vorhanden (0 erwartet)',
       ((to_regclass('e21_private.l7_deleting') is not null)::int + (to_regprocedure('public.e21_l7_plan(boolean,jsonb)') is not null)::int)::text
union all select 'A3 Spalten auth.users/profiles/storage.objects (4/2/3 erwartet)',
       (select count(*) from information_schema.columns where table_schema = 'auth' and table_name = 'users'
         and column_name in ('id', 'invited_at', 'email_confirmed_at', 'last_sign_in_at'))::text || '/'
    || (select count(*) from information_schema.columns where table_schema = 'public' and table_name = 'profiles'
         and column_name in ('id', 'avatar_url'))::text || '/'
    || (select count(*) from information_schema.columns where table_schema = 'storage' and table_name = 'objects'
         and column_name in ('bucket_id', 'name', 'created_at'))::text
union all select 'A4 Superadmin-Sicherungstabelle vorhanden (true erwartet)',
       (to_regclass('ap02_release_private.superadmin_membership_backup') is not null)::text
union all select 'A5 Schutz der 5 Protokolle in erwarteter Form (5 erwartet)', count(*)::text
   from schutz s
  where to_regclass(s.tab) is not null
    and exists (select 1 from pg_trigger t join pg_proc p on p.oid = t.tgfoid
                 where t.tgrelid = s.tab::regclass and t.tgname = s.trg and not t.tgisinternal and p.proname = s.fn
                   and t.tgtype & 1 = 1 and t.tgtype & 2 = 2 and t.tgtype & (8 | 16) = (8 | 16) and t.tgtype & 32 = 0)
union all select 'A6 Verweis „leeren“ der 5 Protokolle (5 erwartet)', count(*)::text
   from schutz s
  where to_regclass(s.tab) is not null
    and exists (select 1 from pg_constraint c join pg_attribute a on a.attrelid = c.conrelid and a.attnum = c.conkey[1]
                 where c.contype = 'f' and c.conrelid = s.tab::regclass and c.confrelid = 'auth.users'::regclass
                   and c.confdeltype = 'n' and a.attname = s.col and cardinality(c.conkey) = 1)
union all select 'A7 Wiederherstellungs-Protokolle RESTRICT (2 erwartet)', count(*)::text
   from pg_constraint c join pg_attribute a on a.attrelid = c.conrelid and a.attnum = c.conkey[1]
  where c.contype = 'f' and c.confrelid = 'auth.users'::regclass and c.confdeltype = 'r' and a.attname = 'actor_user_id'
    and c.conrelid in ('ap_br02_private.restore_attempts'::regclass, 'ap_br02_private.restore_receipts'::regclass)
union all
select 'B1 Konto-Verweise ' || case confdeltype when 'c' then 'mitlöschen' when 'n' then 'leeren' when 'r' then 'verweigern (restrict)' when 'a' then 'verweigern (no action)' else confdeltype::text end,
       count(*)::text || ': ' || string_agg(spalte, ', ' order by spalte)
  from fk group by confdeltype
union all select 'B2 Schreibschutz je Zeile bei Ändern auf Tabellen mit Verweis „leeren“',
       coalesce(string_agg(distinct t.tgrelid::regclass::text || ' (' || t.tgname || ')', ', '), '–')
  from pg_trigger t
 where not t.tgisinternal and t.tgtype & 1 = 1 and t.tgtype & 16 = 16
   and t.tgrelid in (select conrelid from fk where confdeltype = 'n')
union all select 'B3 Trigger je Zeile bei Löschen auf Tabellen mit Verweis „mitlöschen“',
       coalesce(string_agg(distinct t.tgrelid::regclass::text || ' (' || t.tgname || ')', ', '), '–')
  from pg_trigger t
 where not t.tgisinternal and t.tgtype & 1 = 1 and t.tgtype & 8 = 8
   and t.tgrelid in (select conrelid from fk where confdeltype = 'c')
union all select 'C1 Konten gesamt', count(*)::text from auth.users
union all select 'C2 Konten mit Fristdatum', count(*)::text from e21_private.account_access_end
union all select 'C3 fällig (Vorschau, vor Superadmin-Sicherung)', count(*)::text from faellig
union all select 'C4 … davon in Superadmin-Sicherung', count(*)::text from faellig f
   where exists (select 1 from ap02_release_private.superadmin_membership_backup b where b.user_id = f.id)
union all select 'C5 … davon mit Wiederherstellungs-Protokoll', count(*)::text from faellig f
   where exists (select 1 from ap_br02_private.restore_attempts a where a.actor_user_id = f.id)
      or exists (select 1 from ap_br02_private.restore_receipts r where r.actor_user_id = f.id)
union all select 'C6 ohne Fristdatum, ohne Berechtigung, keine offene Einladung', count(*)::text
   from ohne_recht o join auth.users u on u.id = o.id
  where not exists (select 1 from e21_private.account_access_end e where e.user_id = o.id)
    and (u.email_confirmed_at is not null or u.last_sign_in_at is not null)
    and not e21_private.is_held('user', o.id)
union all select 'C7 Superadmin-Konten', count(distinct user_id)::text from public.global_user_roles where role = 'super_admin'
union all select 'C8 aktive Sperren (Konto/Spieler/Mannschaft)',
       (select count(*) from e21_private.legal_holds where scope_type = 'user' and released_at is null)::text || '/'
    || (select count(*) from e21_private.legal_holds where scope_type = 'player' and released_at is null)::text || '/'
    || (select count(*) from e21_private.legal_holds where scope_type = 'team' and released_at is null)::text
union all select 'D1 Profilbild-Dateien / Ordner', count(*)::text || ' / ' || count(distinct split_part(name, '/', 1))::text from av
union all select 'D2 Dateien ohne Verweis im Profil / davon älter als 30 Tage',
       count(*)::text || ' / ' || count(*) filter (where av.created_at < now() - interval '30 days')::text
   from av where not exists (select 1 from public.profiles p where p.avatar_url = av.name)
union all select 'D3 Profile mit Bild-Verweis ohne Datei', count(*)::text from public.profiles p
   where p.avatar_url is not null and not exists (select 1 from av where av.name = p.avatar_url)
union all select 'D4 Speicher-Schutz protect_objects_delete (1 erwartet)', count(*)::text from pg_trigger
   where tgrelid = 'storage.objects'::regclass and tgname = 'protect_objects_delete' and not tgisinternal
union all select 'E1 letzte Ledger-Versionen', string_agg(version || ' ' || name, ', ' order by version desc)
   from (select version, name from supabase_migrations.schema_migrations order by version desc limit 3) m;
