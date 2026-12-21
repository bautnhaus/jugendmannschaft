-- E21 L7 Praxistest: Kontrolle nach dem echten Kontolauf in DEV (nur lesen)
with t as (select '16178868-d9f3-4e6f-8327-754e46744e48'::uuid as id),
av as (select o.name from storage.objects o where o.bucket_id = 'profile-avatars')
select 'Konto vorhanden' as pruefung, count(*)::text as wert from auth.users u, t where u.id = t.id
union all select 'Profil vorhanden', count(*)::text from public.profiles p, t where p.id = t.id
union all select 'Fristdatum vorhanden', count(*)::text from e21_private.account_access_end e, t where e.user_id = t.id
union all select 'Verweise in Wiederherstellungs-Protokollen', (
         (select count(*) from ap_br02_private.restore_attempts a, t where a.actor_user_id = t.id)
       + (select count(*) from ap_br02_private.restore_receipts r, t where r.actor_user_id = t.id))::text
union all select 'Löschliste l7_deleting', count(*)::text from e21_private.l7_deleting
union all select 'Dateien im Ordner des Kontos', count(*)::text from av, t where split_part(av.name, '/', 1) = t.id::text
union all select 'Profilbild-Dateien gesamt', count(*)::text from av
union all select '… davon ohne Eintrag im Profil', count(*)::text from av
   where not exists (select 1 from public.profiles p where p.avatar_url = av.name)
union all select 'Profile mit Bild-Eintrag ohne Datei', count(*)::text from public.profiles p
   where p.avatar_url is not null and not exists (select 1 from av where av.name = p.avatar_url)
union all select 'Konten gesamt', count(*)::text from auth.users
union all select 'Letzte L7-Protokollzeile', (
  select r.mode || ' | ' || r.counts::text || ' | Fehler: ' || coalesce(r.error, 'keiner')
    from e21_private.retention_runs r where r.counts->>'paket' = 'L7' order by r.id desc limit 1);
