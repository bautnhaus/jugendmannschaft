\set ON_ERROR_STOP on
-- E21 L2: Testdaten relativ zu heute (nach L1, vor L2). A = 10..0a, B = 10..0b (B wird gesperrt).
-- Saisons
insert into public.seasons(id, team_id, name, start_date, end_date) values
  ('60000000-0000-0000-0000-000000000001','10000000-0000-0000-0000-00000000000a','A alt 4J', current_date - interval '5 years', current_date - interval '4 years'),
  ('60000000-0000-0000-0000-000000000002','10000000-0000-0000-0000-00000000000a','A alt 2J+', current_date - interval '3 years', current_date - interval '2 years 10 days'),
  ('60000000-0000-0000-0000-000000000003','10000000-0000-0000-0000-00000000000a','A 1J',     current_date - interval '2 years', current_date - interval '1 year'),
  ('60000000-0000-0000-0000-000000000004','10000000-0000-0000-0000-00000000000a','A offen',  current_date - interval '1 month', null),
  ('60000000-0000-0000-0000-000000000005','10000000-0000-0000-0000-00000000000b','B alt 4J', current_date - interval '5 years', current_date - interval '4 years');
-- Trainings: fällig (2J) sind T1, T2; T6 (Team B) ist gesperrt
insert into public.trainings(id, team_id, season_id, training_date, name) values
  ('51000000-0000-0000-0000-000000000001','10000000-0000-0000-0000-00000000000a','60000000-0000-0000-0000-000000000001', current_date - interval '4 years 2 months','T1'),
  ('51000000-0000-0000-0000-000000000002','10000000-0000-0000-0000-00000000000a','60000000-0000-0000-0000-000000000002', current_date - interval '2 years 2 months','T2'),
  ('51000000-0000-0000-0000-000000000003','10000000-0000-0000-0000-00000000000a','60000000-0000-0000-0000-000000000003', current_date - interval '1 year 2 months','T3'),
  ('51000000-0000-0000-0000-000000000004','10000000-0000-0000-0000-00000000000a','60000000-0000-0000-0000-000000000004', current_date - interval '1 day','T4'),
  ('51000000-0000-0000-0000-000000000005','10000000-0000-0000-0000-00000000000a',null, current_date - interval '3 years','T5 ohne Saison'),
  ('51000000-0000-0000-0000-000000000006','10000000-0000-0000-0000-00000000000b','60000000-0000-0000-0000-000000000005', current_date - interval '4 years 2 months','T6 B');
insert into public.attendance values ('51000000-0000-0000-0000-000000000001','20000000-0000-0000-0000-000000000006',true),
  ('51000000-0000-0000-0000-000000000002','20000000-0000-0000-0000-000000000006',true),
  ('51000000-0000-0000-0000-000000000003','20000000-0000-0000-0000-000000000006',true);
insert into public.training_responses(training_id, player_id, status) values ('51000000-0000-0000-0000-000000000001','20000000-0000-0000-0000-000000000006','yes');
insert into public.training_trainers values ('51000000-0000-0000-0000-000000000002','00000000-0000-0000-0000-0000000000a1',true);
-- Spieltage: fällig (3J) ist M1; M2 nicht; M3 ohne Saison
insert into public.matchdays(id, team_id, season_id, match_date, opponent, status) values
  ('71000000-0000-0000-0000-000000000001','10000000-0000-0000-0000-00000000000a','60000000-0000-0000-0000-000000000001', current_date - interval '4 years 2 months','X','completed'),
  ('71000000-0000-0000-0000-000000000002','10000000-0000-0000-0000-00000000000a','60000000-0000-0000-0000-000000000002', current_date - interval '2 years 2 months','Y','completed'),
  ('71000000-0000-0000-0000-000000000003','10000000-0000-0000-0000-00000000000a',null, current_date - interval '1 year','Z','completed');
insert into public.matchday_players(matchday_id, player_id, played) values ('71000000-0000-0000-0000-000000000001','20000000-0000-0000-0000-000000000006',true),
  ('71000000-0000-0000-0000-000000000002','20000000-0000-0000-0000-000000000006',true);
insert into public.matchday_attendance(matchday_id, player_id, present) values ('71000000-0000-0000-0000-000000000001','20000000-0000-0000-0000-000000000006',true);
insert into public.matchday_trainers values ('71000000-0000-0000-0000-000000000001','00000000-0000-0000-0000-0000000000a1',true);
-- Historie
insert into public.training_behavior_events(id, team_id, season_id, training_id, training_date_snapshot, player_id) values
  ('81000000-0000-0000-0000-000000000001','10000000-0000-0000-0000-00000000000a','60000000-0000-0000-0000-000000000001','51000000-0000-0000-0000-000000000001', current_date - interval '4 years 2 months','20000000-0000-0000-0000-000000000006'),
  ('81000000-0000-0000-0000-000000000002','10000000-0000-0000-0000-00000000000a','60000000-0000-0000-0000-000000000002','51000000-0000-0000-0000-000000000002', current_date - interval '2 years 2 months','20000000-0000-0000-0000-000000000006');
insert into public.training_suspensions(team_id, season_id, player_id, player_name_snapshot, source_event_id, suspension_type, status) values
  ('10000000-0000-0000-0000-00000000000a','60000000-0000-0000-0000-000000000001','20000000-0000-0000-0000-000000000006','Paul','81000000-0000-0000-0000-000000000001','red','expired');
insert into public.team_season_closure_audit(team_id, season_id) values ('10000000-0000-0000-0000-00000000000a','60000000-0000-0000-0000-000000000001');
-- Spieler mit Fristdaten (direkt gesetzt, als hätten sie die Fristen erreicht)
insert into public.players(id, team_id, name, active, notes, photo_path) values
  ('20000000-0000-0000-0000-0000000000c1','10000000-0000-0000-0000-00000000000a','Foto+Notiz alt', false, 'n', 'a/c1.jpg'),
  ('20000000-0000-0000-0000-0000000000c2','10000000-0000-0000-0000-00000000000a','Notiz 13 Monate', true, 'n', null),
  ('20000000-0000-0000-0000-0000000000c3','10000000-0000-0000-0000-00000000000a','Gesperrt', false, 'n', 'a/c3.jpg'),
  ('20000000-0000-0000-0000-0000000000c4','10000000-0000-0000-0000-00000000000a','Ausgeschieden vor 4 Jahren', false, null, null),
  ('20000000-0000-0000-0000-0000000000c5','10000000-0000-0000-0000-00000000000a','Ausgeschieden vor 3 Jahren', false, null, null),
  ('20000000-0000-0000-0000-0000000000c6','10000000-0000-0000-0000-00000000000a','Frisch inaktiv', false, 'n', 'a/c6.jpg');
update e21_private.player_retention set deactivated_at = now() - interval '40 days', notes_updated_at = now() - interval '40 days' where player_id = '20000000-0000-0000-0000-0000000000c1';
update e21_private.player_retention set notes_updated_at = now() - interval '13 months' where player_id = '20000000-0000-0000-0000-0000000000c2';
update e21_private.player_retention set deactivated_at = '2022-06-01 12:00+02', notes_updated_at = now() - interval '40 days' where player_id = '20000000-0000-0000-0000-0000000000c3';
-- c4: ausgeschieden am 31.12. vor 4 Jahren, 23:30 Berliner Zeit -> 3 volle Kalenderjahre vorbei, fällig seit 1.1. dieses Jahres
update e21_private.player_retention set deactivated_at = make_timestamptz(extract(year from current_date)::int - 4, 12, 31, 23, 30, 0, 'Europe/Berlin') where player_id = '20000000-0000-0000-0000-0000000000c4';
-- c5: ausgeschieden am 1.1. vor 3 Jahren, 00:30 Berliner Zeit -> fällig erst am 1.1. nächsten Jahres
update e21_private.player_retention set deactivated_at = make_timestamptz(extract(year from current_date)::int - 3, 1, 1, 0, 30, 0, 'Europe/Berlin') where player_id = '20000000-0000-0000-0000-0000000000c5';
-- c6: frisch inaktiv (heute) – nichts fällig
-- Konten
insert into auth.users(id, invited_at, email_confirmed_at) values
  ('00000000-0000-0000-0000-0000000000e1', now() - interval '100 days', null),
  ('00000000-0000-0000-0000-0000000000e2', now() - interval '100 days', now() - interval '99 days'),
  ('00000000-0000-0000-0000-0000000000e3', now() - interval '10 days', null),
  ('00000000-0000-0000-0000-0000000000e4', null, null),
  ('00000000-0000-0000-0000-0000000000e5', null, null),
  ('00000000-0000-0000-0000-0000000000e6', null, null);
insert into e21_private.account_access_end values ('00000000-0000-0000-0000-0000000000e4', now() - interval '40 days'),
  ('00000000-0000-0000-0000-0000000000e5', now() - interval '10 days'),
  ('00000000-0000-0000-0000-0000000000e6', now() - interval '40 days')
on conflict (user_id) do update set access_ended_at = excluded.access_ended_at;
-- Protokolle
insert into ap_br02_private.restore_receipts(created_at) values (now() - interval '13 months'), (now() - interval '1 month');
insert into ap_br02_private.restore_attempts(committed_at) values (now() - interval '13 months');
insert into e22_private.purge_runs(ran_at) values (now() - interval '13 months'), (now());
