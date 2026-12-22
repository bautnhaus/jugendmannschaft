-- E21 L7-F8: Superadmin-Sicherungstabelle in PROD prüfen (nur lesen, keine Namen oder IDs)
select count(*)                                                        as zeilen,
       min(b.captured_at)                                              as angelegt_am,
       count(*) filter (where exists (select 1 from auth.users u where u.id = b.user_id))  as konto_vorhanden,
       count(*) filter (where exists (select 1 from public.global_user_roles g
                                       where g.user_id = b.user_id and g.role = 'super_admin')) as noch_superadmin,
       count(*) filter (where exists (select 1 from public.club_members m where m.user_id = b.user_id)) as wieder_vereinsmitglied,
       count(*) filter (where exists (select 1 from e21_private.account_access_end e where e.user_id = b.user_id)) as hat_fristdatum
  from ap02_release_private.superadmin_membership_backup b;
