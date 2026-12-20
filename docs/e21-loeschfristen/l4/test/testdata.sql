\set ON_ERROR_STOP on
-- E21 L4: Testdaten. Konten 0000…04xx, Mannschaft A = …00a, gesperrte Mannschaft = …00e (Fremd X).
-- Zeitpunkte relativ zu now(), damit die Prüfung an jedem Tag gleich läuft.
insert into e21_private.legal_holds(scope_type, scope_id, reason) values
  ('user', '00000000-0000-0000-0000-000000000405', 'Test Sperre Konto'),
  ('team', '10000000-0000-0000-0000-00000000000e', 'Test Sperre Mannschaft');

insert into auth.users(id, invited_at, email_confirmed_at, last_sign_in_at) values
  ('00000000-0000-0000-0000-000000000401', now() - interval '100 days', null, null),                       -- fällig
  ('00000000-0000-0000-0000-000000000402', now() - interval '80 days',  null, null),                       -- noch nicht fällig
  ('00000000-0000-0000-0000-000000000403', now() - interval '100 days', now() - interval '95 days', null), -- angenommen
  ('00000000-0000-0000-0000-000000000404', now() - interval '100 days', null, now() - interval '99 days'), -- angemeldet
  ('00000000-0000-0000-0000-000000000405', now() - interval '100 days', null, null),                       -- Konto gesperrt
  ('00000000-0000-0000-0000-000000000406', now() - interval '100 days', null, null),                       -- Mannschaft gesperrt
  ('00000000-0000-0000-0000-000000000407', now() - interval '100 days', null, null),                       -- Superadmin
  ('00000000-0000-0000-0000-000000000408', now() - interval '100 days', null, null),                       -- Spur: Trainer am Termin
  ('00000000-0000-0000-0000-000000000409', now() - interval '100 days', null, null),                       -- Spur: Wechsel durchgeführt
  ('00000000-0000-0000-0000-000000000410', now() - interval '100 days', null, null),                       -- Spur: Rolle geändert (Handelnder)
  ('00000000-0000-0000-0000-000000000411', now() - interval '100 days', null, null),                       -- Spur: Superadmin-Sicherung
  ('00000000-0000-0000-0000-000000000412', now() - interval '100 days', null, null),                       -- Spur: Benachrichtigung ausgelöst
  ('00000000-0000-0000-0000-000000000413', null, null, null);                                              -- nie eingeladen

-- 401: alles, was eine Einladung anlegt
insert into public.profiles values ('00000000-0000-0000-0000-000000000401', 'Eingeladen Test');
insert into public.club_members values ('00000000-0000-0000-0000-000000000401', '30000000-0000-0000-0000-000000000001');
insert into public.club_member_roles values ('00000000-0000-0000-0000-000000000401', 'member');
insert into public.team_members values ('10000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0000-000000000401', 'trainer');
insert into public.team_member_roles values ('10000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0000-000000000401', 'trainer');
insert into public.user_team_context values ('00000000-0000-0000-0000-000000000401', '10000000-0000-0000-0000-00000000000a');
insert into public.user_notifications(recipient_id) values ('00000000-0000-0000-0000-000000000401');
insert into public.team_role_change_log(team_id, affected_user_id, actor_user_id, role, action) values
  ('10000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0000-000000000401', '00000000-0000-0000-0000-0000000000a1', 'trainer', 'added');

insert into public.team_members values ('10000000-0000-0000-0000-00000000000e', '00000000-0000-0000-0000-000000000406', 'trainer');
insert into public.global_user_roles values ('00000000-0000-0000-0000-000000000407', 'super_admin');
insert into public.trainings(id, team_id, training_date) values ('50000000-0000-0000-0000-000000000401', '10000000-0000-0000-0000-00000000000a', current_date - 120);
insert into public.training_trainers values ('50000000-0000-0000-0000-000000000401', '00000000-0000-0000-0000-000000000408', true);
insert into public.player_team_transfers(batch_id, club_id, kind, from_team_id, from_team_name, to_team_id, to_team_name, player_name, transferred_at, transferred_by, effects)
values (gen_random_uuid(), '30000000-0000-0000-0000-000000000001', 'transfer', '10000000-0000-0000-0000-00000000000a', 'U11 A',
        '10000000-0000-0000-0000-00000000000b', 'U11 B', 'Test Spieler', now() - interval '50 days', '00000000-0000-0000-0000-000000000409', '{}');
insert into public.team_role_change_log(team_id, affected_user_id, actor_user_id, role, action) values
  ('10000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-000000000410', 'admin', 'added');
insert into ap02_release_private.superadmin_membership_backup values ('00000000-0000-0000-0000-000000000411');
insert into public.user_notifications(recipient_id, actor_id) values ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-000000000412');

-- Wiederherstellungs-Protokolle (Konto a1)
insert into ap_br02_private.restore_receipts(preview_id, created_at, actor_user_id, team_id) values
  ('60000000-0000-0000-0000-000000000001', now() - interval '13 months', '00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-00000000000a'), -- fällig, Versuch fällig
  ('60000000-0000-0000-0000-000000000002', now() - interval '12 months 1 day', '00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-00000000000a'), -- jüngerer Versuch
  ('60000000-0000-0000-0000-000000000003', now() - interval '13 months', '00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-00000000000a'), -- fällig, ohne Versuch
  ('60000000-0000-0000-0000-000000000004', now() - interval '1 month',  '00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-00000000000a'), -- neu
  ('60000000-0000-0000-0000-000000000005', now() - interval '13 months', '00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-00000000000e'); -- Mannschaft gesperrt
insert into ap_br02_private.restore_attempts(attempt_id, committed_at, preview_id, actor_user_id, team_id) values
  ('70000000-0000-0000-0000-000000000001', now() - interval '13 months', '60000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-00000000000a'),
  ('70000000-0000-0000-0000-000000000002', now() - interval '11 months', '60000000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-00000000000a'),
  ('70000000-0000-0000-0000-000000000005', now() - interval '13 months', '60000000-0000-0000-0000-000000000005', '00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-00000000000e');

-- Rollenprotokoll: alt (fällig), alt in gesperrter Mannschaft
insert into public.team_role_change_log(team_id, affected_user_id, actor_user_id, role, action, changed_at) values
  ('10000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0000-0000000000a1', null, 'admin', 'added', now() - interval '13 months'),
  ('10000000-0000-0000-0000-00000000000e', '00000000-0000-0000-0000-0000000000a1', null, 'admin', 'added', now() - interval '13 months');

-- Lauf-Protokolle: je einer alt und neu
insert into e22_private.purge_runs(ran_at) values (now() - interval '13 months'), (now() - interval '1 day');
insert into e21_private.retention_runs(ran_at, mode, duration_ms, counts) values
  (now() - interval '13 months', 'dry_run', 1, '{}'), (now() - interval '1 day', 'dry_run', 1, '{}');
