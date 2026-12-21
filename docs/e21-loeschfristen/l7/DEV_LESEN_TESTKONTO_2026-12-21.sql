-- E21 L7 Praxistest: Test-Konto in DEV finden und Zustand prüfen (nur lesen)
select p.id,
       p.display_name,
       u.email_confirmed_at is not null                                   as einladung_angenommen,
       u.last_sign_in_at                                                  as letzte_anmeldung,
       (select count(*) from public.club_members x where x.user_id = p.id)
     + (select count(*) from public.club_member_roles x where x.user_id = p.id) as rechte_verein,
       (select count(*) from public.team_members x where x.user_id = p.id)
     + (select count(*) from public.team_member_roles x where x.user_id = p.id) as rechte_mannschaft,
       (select count(*) from public.global_user_roles x where x.user_id = p.id)  as rechte_global,
       e21_private.has_any_access(p.id)                                   as hat_noch_zugang,
       e.access_ended_at                                                  as fristdatum,
       e21_private.is_held('user', p.id)                                  as gesperrt,
       exists (select 1 from ap02_release_private.superadmin_membership_backup b
                where b.user_id = p.id)                                   as in_superadmin_sicherung,
       p.avatar_url is not null                                           as profilbild_eingetragen,
       (select count(*) from storage.objects o
         where o.bucket_id = 'profile-avatars'
           and split_part(o.name, '/', 1) = p.id::text)                   as profilbild_dateien,
       count(*) over ()                                                   as treffer
  from public.profiles p
  join auth.users u on u.id = p.id
  left join e21_private.account_access_end e on e.user_id = p.id
 where p.display_name ilike '%bauhuistest%';
