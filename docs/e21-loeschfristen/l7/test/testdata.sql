\set ON_ERROR_STOP on
-- E21 L7: Testdaten. Konten 00000000-…-0007xx, Mannschaft A = …00a, Verein 1.
-- Zeitpunkte relativ zu now(), damit die Prüfung an jedem Tag gleich läuft.
insert into auth.users(id, invited_at, email_confirmed_at, last_sign_in_at) values
  ('00000000-0000-0000-0000-000000000701', now() - interval '200 days', now() - interval '199 days', now() - interval '40 days'), -- fällig, mit Spuren und 2 Bildern
  ('00000000-0000-0000-0000-000000000702', now() - interval '200 days', now() - interval '199 days', now() - interval '20 days'), -- 29 Tage: noch nicht fällig
  ('00000000-0000-0000-0000-000000000703', now() - interval '200 days', now() - interval '199 days', null),                       -- gesperrt
  ('00000000-0000-0000-0000-000000000704', now() - interval '200 days', now() - interval '199 days', null),                       -- Superadmin-Sicherung: unklar
  ('00000000-0000-0000-0000-000000000705', null, now() - interval '100 days', null),                                             -- ohne Fristdatum: unklar
  ('00000000-0000-0000-0000-000000000706', now() - interval '10 days', null, null),                                              -- offene Einladung (L4)
  ('00000000-0000-0000-0000-000000000707', now() - interval '200 days', now() - interval '199 days', now()),                     -- aktiv, ersetzte Bilder
  ('00000000-0000-0000-0000-000000000708', null, now() - interval '300 days', now()),                                            -- Superadmin
  ('00000000-0000-0000-0000-000000000709', now() - interval '200 days', now() - interval '199 days', null),                      -- fällig, ohne Spuren
  ('00000000-0000-0000-0000-000000000710', now() - interval '200 days', now() - interval '199 days', null);                      -- wird zwischen Plan und Abschluss wieder Mitglied

insert into public.profiles(id, display_name, avatar_url) values
  ('00000000-0000-0000-0000-000000000701', 'Konto 701', '00000000-0000-0000-0000-000000000701/avatar-1700000000002.png'),
  ('00000000-0000-0000-0000-000000000702', 'Konto 702', null),
  ('00000000-0000-0000-0000-000000000707', 'Konto 707', '00000000-0000-0000-0000-000000000707/avatar-1700000000003.jpg'),
  ('00000000-0000-0000-0000-000000000709', 'Konto 709', null),
  ('00000000-0000-0000-0000-000000000710', 'Konto 710', '00000000-0000-0000-0000-000000000710/avatar-1700000000005.png');

-- Berechtigungen: alle (außer 705, 706) hatten eine Rolle; 707 behält sie, 708 ist Superadmin
insert into public.team_member_roles(team_id, user_id, role)
select '10000000-0000-0000-0000-00000000000a', ('00000000-0000-0000-0000-000000000' || x)::uuid, 'trainer'
  from unnest(array['701','702','703','704','707','709','710']) x;
insert into public.global_user_roles values ('00000000-0000-0000-0000-000000000708', 'super_admin');
delete from public.team_member_roles where user_id in ('00000000-0000-0000-0000-000000000701', '00000000-0000-0000-0000-000000000702',
  '00000000-0000-0000-0000-000000000703', '00000000-0000-0000-0000-000000000704', '00000000-0000-0000-0000-000000000709',
  '00000000-0000-0000-0000-000000000710');
-- Fristdatum (L1-Trigger hat es gesetzt) zurückdatieren
update e21_private.account_access_end set access_ended_at = now() - interval '31 days'
 where user_id in ('00000000-0000-0000-0000-000000000701', '00000000-0000-0000-0000-000000000709', '00000000-0000-0000-0000-000000000710');
update e21_private.account_access_end set access_ended_at = now() - interval '29 days' where user_id = '00000000-0000-0000-0000-000000000702';
update e21_private.account_access_end set access_ended_at = now() - interval '40 days'
 where user_id in ('00000000-0000-0000-0000-000000000703', '00000000-0000-0000-0000-000000000704');
insert into e21_private.legal_holds(scope_type, scope_id, reason) values ('user', '00000000-0000-0000-0000-000000000703', 'Test Sperre Konto');
insert into ap02_release_private.superadmin_membership_backup values ('00000000-0000-0000-0000-000000000704');

-- Spuren von 701 in Vereinsdaten und Protokollen
insert into public.trainings(id, team_id, training_date) values ('50000000-0000-0000-0000-000000000701', '10000000-0000-0000-0000-00000000000a', current_date - 60);
insert into public.training_trainers values ('50000000-0000-0000-0000-000000000701', '00000000-0000-0000-0000-000000000701', true);
insert into public.user_notifications(recipient_id, actor_id) values ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-000000000701');
insert into public.team_role_change_log(team_id, affected_user_id, actor_user_id, role, action) values
  ('10000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-000000000701', 'trainer', 'added');
insert into public.player_team_transfers(batch_id, club_id, kind, from_team_id, from_team_name, to_team_id, to_team_name, player_name, transferred_at, transferred_by, effects)
values (gen_random_uuid(), '30000000-0000-0000-0000-000000000001', 'transfer', '10000000-0000-0000-0000-00000000000a', 'U11 A',
        '10000000-0000-0000-0000-00000000000b', 'U11 B', 'Test Spieler', now() - interval '50 days', '00000000-0000-0000-0000-000000000701', '{}');
insert into public.training_behavior_events(id, team_id, training_date_snapshot) values ('51000000-0000-0000-0000-000000000701', '10000000-0000-0000-0000-00000000000a', current_date - 60);
insert into public.training_suspensions(team_id, season_id, player_name_snapshot, source_event_id, suspension_type, status, created_by)
values ('10000000-0000-0000-0000-00000000000a', gen_random_uuid(), 'Test Spieler', '51000000-0000-0000-0000-000000000701', 'next_match', 'open', '00000000-0000-0000-0000-000000000701');
insert into public.team_season_closure_audit(team_id, closed_by) values ('10000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0000-000000000701');
insert into public.matchday_early_suspension_reset_audit(reset_id, action, changed_by) values (gen_random_uuid(), 'created', '00000000-0000-0000-0000-000000000701');
insert into public.matchday_nomination_reminders(id, team_id, team_name_snapshot, player_name_snapshot, source_matchday_date_snapshot, status, reason)
values ('52000000-0000-0000-0000-000000000701', '10000000-0000-0000-0000-00000000000a', 'U11 A', 'Test Spieler', current_date - 60, 'pending', 'Test');
insert into public.matchday_nomination_reminder_audit(reminder_id, action, reason, changed_by, changed_by_snapshot)
values ('52000000-0000-0000-0000-000000000701', 'created', 'Test', '00000000-0000-0000-0000-000000000701', 'Konto 701');
insert into public.training_behavior_event_audit(event_id, action, changed_by, changed_by_snapshot)
values ('51000000-0000-0000-0000-000000000701', 'awarded', '00000000-0000-0000-0000-000000000701', 'Konto 701');
insert into public.training_suspension_audit(suspension_id, action, changed_by, changed_by_snapshot, changed_at)
values (gen_random_uuid(), 'created', '00000000-0000-0000-0000-000000000701', 'Konto 701', now());
-- Protokoll-Eintrag eines anderen (bleibender) Kontos für die Schutzprüfung
insert into public.training_suspension_audit(suspension_id, action, changed_by, changed_by_snapshot, changed_at)
values (gen_random_uuid(), 'created', '00000000-0000-0000-0000-000000000707', 'Konto 707', now());
insert into ap_br02_private.restore_receipts(preview_id, created_at, actor_user_id, team_id) values
  ('60000000-0000-0000-0000-000000000701', now() - interval '2 months', '00000000-0000-0000-0000-000000000701', '10000000-0000-0000-0000-00000000000a'),
  ('60000000-0000-0000-0000-000000000702', now() - interval '1 month',  '00000000-0000-0000-0000-000000000701', '10000000-0000-0000-0000-00000000000a');
insert into ap_br02_private.restore_attempts(attempt_id, committed_at, preview_id, actor_user_id, team_id) values
  ('61000000-0000-0000-0000-000000000701', now() - interval '2 months', '60000000-0000-0000-0000-000000000701', '00000000-0000-0000-0000-000000000701', '10000000-0000-0000-0000-00000000000a');

-- Dateien
insert into storage.objects(bucket_id, name, created_at) values
  ('profile-avatars', '00000000-0000-0000-0000-000000000701/avatar-1700000000001.png', now() - interval '90 days'), -- 701 ersetzt
  ('profile-avatars', '00000000-0000-0000-0000-000000000701/avatar-1700000000002.png', now() - interval '60 days'), -- 701 aktuell
  ('profile-avatars', '00000000-0000-0000-0000-000000000707/avatar-1700000000003.jpg', now() - interval '60 days'), -- 707 aktuell: bleibt
  ('profile-avatars', '00000000-0000-0000-0000-000000000707/avatar-1700000000004.jpg', now() - interval '31 days'), -- 707 ersetzt, alt: verwaist
  ('profile-avatars', '00000000-0000-0000-0000-000000000707/avatar-1700000000009.jpg', now() - interval '5 days'),  -- 707 ersetzt, jung: bleibt
  ('profile-avatars', '00000000-0000-0000-0000-000000000703/avatar-1700000000006.png', now() - interval '90 days'), -- gesperrt: bleibt
  ('profile-avatars', '00000000-0000-0000-0000-000000000710/avatar-1700000000005.png', now() - interval '40 days'), -- 710 aktuell
  ('profile-avatars', '0000aaaa-0000-0000-0000-000000000000/avatar-1700000000007.png', now() - interval '90 days'), -- Ordner ohne Konto: verwaist
  ('player-photos',   '10000000-0000-0000-0000-00000000000a/x/alt.jpg', now() - interval '90 days');                  -- anderer Speicher
