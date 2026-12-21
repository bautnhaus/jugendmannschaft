with fk as (
  select n.nspname || '.' || c.relname || '.' || a.attname as spalte, con.conrelid, con.confdeltype
    from pg_constraint con
    join pg_class c on c.oid = con.conrelid join pg_namespace n on n.oid = c.relnamespace
    join pg_attribute a on a.attrelid = con.conrelid and a.attnum = con.conkey[1]
   where con.contype = 'f' and con.confrelid = 'auth.users'::regclass and n.nspname <> 'auth'),
ohne_recht as (
  select u.id from auth.users u
   where not exists (select 1 from public.club_members x where x.user_id = u.id)
     and not exists (select 1 from public.club_member_roles x where x.user_id = u.id)
     and not exists (select 1 from public.team_members x where x.user_id = u.id)
     and not exists (select 1 from public.team_member_roles x where x.user_id = u.id)
     and not exists (select 1 from public.global_user_roles x where x.user_id = u.id)),
faellig30 as (
  select e.user_id as id from e21_private.account_access_end e
   where e.access_ended_at < now() - interval '30 days'),
av as (
  select o.name, o.created_at from storage.objects o where o.bucket_id = 'profile-avatars')
select 'Konto-Verweise ' || case confdeltype when 'c' then 'mitlöschen' when 'n' then 'leeren' when 'r' then 'verweigern (restrict)' when 'a' then 'verweigern (no action)' else confdeltype::text end as pruefung,
       count(*)::text || ': ' || string_agg(spalte, ', ' order by spalte) as wert
  from fk group by confdeltype
union all
select 'Schreibschutz je Zeile bei Ändern auf Tabellen mit Verweis „leeren“',
       coalesce(string_agg(distinct t.tgrelid::regclass::text || ' (' || t.tgname || ')', ', '), '–')
  from pg_trigger t
 where not t.tgisinternal and t.tgtype & 1 = 1 and t.tgtype & 16 = 16
   and t.tgrelid in (select conrelid from fk where confdeltype = 'n')
union all select 'Konten gesamt', count(*)::text from auth.users
union all select 'Konten mit Fristdatum', count(*)::text from e21_private.account_access_end
union all select 'Fristdatum älter als 30 Tage', count(*)::text from faellig30
union all select '… davon heute ohne jede Berechtigung', count(*)::text from faellig30 f where f.id in (select id from ohne_recht)
union all select '… davon gesperrt', count(*)::text from faellig30 f where e21_private.is_held('user', f.id)
union all select '… davon mit Wiederherstellungs-Protokoll', count(*)::text from faellig30 f
   where exists (select 1 from ap_br02_private.restore_attempts a where a.actor_user_id = f.id)
      or exists (select 1 from ap_br02_private.restore_receipts r where r.actor_user_id = f.id)
union all select '… davon in Superadmin-Sicherung', count(*)::text from faellig30 f
   where exists (select 1 from ap02_release_private.superadmin_membership_backup b where b.user_id = f.id)
union all select '… davon mit Profilbild', count(*)::text from faellig30 f
   where exists (select 1 from public.profiles p where p.id = f.id and p.avatar_url is not null)
union all select 'ohne Fristdatum, ohne Berechtigung, keine offene Einladung', count(*)::text from ohne_recht o join auth.users u on u.id = o.id
   where not exists (select 1 from e21_private.account_access_end e where e.user_id = o.id)
     and (u.email_confirmed_at is not null or u.last_sign_in_at is not null)
union all select 'Superadmin-Konten', count(distinct user_id)::text from public.global_user_roles where role = 'super_admin'
union all select 'Zeilen in Superadmin-Sicherung', count(*)::text from ap02_release_private.superadmin_membership_backup
union all select 'aktive Sperren für Konten', count(*)::text from e21_private.legal_holds where scope_type = 'user' and released_at is null
union all select 'Profilbild-Dateien', count(*)::text from av
union all select 'Profilbild-Ordner', count(distinct split_part(name, '/', 1))::text from av
union all select 'Ordner ohne passendes Konto', count(distinct split_part(name, '/', 1))::text from av
   where not exists (select 1 from auth.users u where u.id::text = split_part(av.name, '/', 1))
union all select 'Dateien ohne Verweis im Profil', count(*)::text from av
   where not exists (select 1 from public.profiles p where p.avatar_url = av.name)
union all select '… davon älter als 30 Tage', count(*)::text from av
   where not exists (select 1 from public.profiles p where p.avatar_url = av.name) and av.created_at < now() - interval '30 days'
union all select 'Profile mit Bild-Verweis', count(*)::text from public.profiles where avatar_url is not null
union all select '… davon ohne Datei', count(*)::text from public.profiles p
   where p.avatar_url is not null and not exists (select 1 from av where av.name = p.avatar_url)
union all select 'Dateispeicher-Schutz (Trigger protect_objects_delete)', count(*)::text from pg_trigger
   where tgrelid = 'storage.objects'::regclass and tgname = 'protect_objects_delete' and not tgisinternal;
