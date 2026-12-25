\set ON_ERROR_STOP on
-- E04 Paket 4a: Testdaten (nach 3a, vor 4a). Datumswerte relativ zu heute, damit „gestern beendet“ stabil bleibt.
-- Verein M (überführt):  „M alt“ endete gestern, „M neu“ läuft seit heute. Mannschaften M1, M2, M3 (stillgelegt).
-- Verein N (überführt):  Saison endet heute (Abschluss noch nicht möglich).
-- Verein B (aus 1a):     nicht überführt, Altverhalten.
insert into public.clubs values ('c0000000-0000-0000-0000-0000000000ee','Verein M'), ('c0000000-0000-0000-0000-0000000000ff','Verein N');
insert into public.teams(id,name,club_id,active,birth_cohorts) values
  ('10000000-0000-0000-0000-00000000ee01','M1','c0000000-0000-0000-0000-0000000000ee',true,'2018/2019'),
  ('10000000-0000-0000-0000-00000000ee02','M2','c0000000-0000-0000-0000-0000000000ee',true,null),
  ('10000000-0000-0000-0000-00000000ee03','M3','c0000000-0000-0000-0000-0000000000ee',false,'2010'),
  ('10000000-0000-0000-0000-00000000ee04','M4 neu','c0000000-0000-0000-0000-0000000000ee',true,'2020'),
  ('10000000-0000-0000-0000-00000000ff01','N1','c0000000-0000-0000-0000-0000000000ff',true,null);
insert into auth.users(id) values
  ('00000000-0000-0000-0000-00000000ee01'),  -- Trainer M1
  ('00000000-0000-0000-0000-00000000ee02'),  -- Mannschaftsadmin M1
  ('00000000-0000-0000-0000-00000000ee03'),  -- Vereinsadmin M
  ('00000000-0000-0000-0000-00000000ee09'),  -- Superadmin, Kontext Verein M
  ('00000000-0000-0000-0000-00000000ff03');  -- Vereinsadmin N
insert into public.profiles(id,display_name) values ('00000000-0000-0000-0000-00000000ee03','Vera Verein');
insert into public.team_member_roles values
  ('10000000-0000-0000-0000-00000000ee01','00000000-0000-0000-0000-00000000ee01','trainer'),
  ('10000000-0000-0000-0000-00000000ee01','00000000-0000-0000-0000-00000000ee02','admin'),
  ('10000000-0000-0000-0000-0000000000b1','00000000-0000-0000-0000-0000000000b1','admin');
insert into public.club_members values
  ('00000000-0000-0000-0000-00000000ee01','c0000000-0000-0000-0000-0000000000ee'),
  ('00000000-0000-0000-0000-00000000ee02','c0000000-0000-0000-0000-0000000000ee'),
  ('00000000-0000-0000-0000-00000000ee03','c0000000-0000-0000-0000-0000000000ee'),
  ('00000000-0000-0000-0000-00000000ff03','c0000000-0000-0000-0000-0000000000ff');
insert into public.club_member_roles values
  ('00000000-0000-0000-0000-00000000ee03','club_admin'), ('00000000-0000-0000-0000-00000000ff03','club_admin');
insert into public.global_user_roles values ('00000000-0000-0000-0000-00000000ee09','super_admin');
insert into public.user_club_context values ('00000000-0000-0000-0000-00000000ee09','c0000000-0000-0000-0000-0000000000ee');

insert into public.club_seasons(id,club_id,name,start_date,end_date) values
  ('70000000-0000-0000-0000-00000000ee01','c0000000-0000-0000-0000-0000000000ee','M alt', current_date - 300, current_date - 1),
  ('70000000-0000-0000-0000-00000000ee02','c0000000-0000-0000-0000-0000000000ee','M neu', current_date, current_date + 300),
  ('70000000-0000-0000-0000-00000000ff01','c0000000-0000-0000-0000-0000000000ff','N heute', current_date - 300, current_date);
insert into public.club_season_migration(club_id) values
  ('c0000000-0000-0000-0000-0000000000ee'), ('c0000000-0000-0000-0000-0000000000ff');

insert into public.players(id,team_id,name) values
  ('20000000-0000-0000-0000-00000000ee01','10000000-0000-0000-0000-00000000ee01','P1'),
  ('20000000-0000-0000-0000-00000000ee02','10000000-0000-0000-0000-00000000ee01','P2'),
  ('20000000-0000-0000-0000-00000000ee03','10000000-0000-0000-0000-00000000ee01','P3'),
  ('20000000-0000-0000-0000-00000000ee04','10000000-0000-0000-0000-00000000ee02','P4'),
  ('20000000-0000-0000-0000-0000000000b1','10000000-0000-0000-0000-0000000000b1','PB');
-- Termine: der Trigger aus 2a legt die Mannschaftssaisons an
insert into public.trainings(id,team_id,training_date,name) values
  ('a0000000-0000-0000-0000-00000000ee01','10000000-0000-0000-0000-00000000ee01', current_date - 1, 'letzter Tag alt'),
  ('a0000000-0000-0000-0000-00000000ee02','10000000-0000-0000-0000-00000000ee01', current_date,     'erster Tag neu'),
  ('a0000000-0000-0000-0000-00000000ee03','10000000-0000-0000-0000-00000000ee01', current_date - 40, 'früher'),
  ('a0000000-0000-0000-0000-00000000ee04','10000000-0000-0000-0000-00000000ee02', current_date - 30, 'M2'),
  ('a0000000-0000-0000-0000-00000000ee05','10000000-0000-0000-0000-00000000ee03', current_date - 200, 'M3'),
  ('a0000000-0000-0000-0000-00000000ff01','10000000-0000-0000-0000-00000000ff01', current_date - 5, 'N1');
insert into public.matchdays(id,team_id,match_date,opponent,status) values
  ('b0000000-0000-0000-0000-00000000ee01','10000000-0000-0000-0000-00000000ee01', current_date - 10, 'Gegner 1','planned'),
  ('b0000000-0000-0000-0000-00000000ee02','10000000-0000-0000-0000-00000000ee01', current_date - 20, 'Gegner 2','done'),
  ('b0000000-0000-0000-0000-00000000ee03','10000000-0000-0000-0000-00000000ee01', current_date + 10, 'Gegner 3','planned'),
  ('b0000000-0000-0000-0000-00000000ee04','10000000-0000-0000-0000-00000000ee01', current_date + 20, 'Gegner 4','planned');
insert into public.attendance(training_id,player_id,present)
  select t.id, p.id, true from public.trainings t join public.players p on p.team_id = t.team_id
   where t.name is not null;
-- Vor 4a: die alte Saison ist „aktiv“, wie in PROD bis zum 30.06.2027 (nur über den Systemweg möglich)
update public.seasons set is_active = false where team_id::text like '10000000-0000-0000-0000-00000000ee%';
update public.seasons set is_active = true where club_season_id = '70000000-0000-0000-0000-00000000ee01';

-- Verein B, nicht überführt: Training in der aktiven und Saison „2025“ (nicht aktiv) mit offener Sperre
insert into public.seasons(id,team_id,name,is_active) values
  ('50000000-0000-0000-0000-0000000000b0','10000000-0000-0000-0000-0000000000b1','2025',false);
insert into public.trainings(id,team_id,season_id,training_date,name) values
  ('a0000000-0000-0000-0000-0000000000b1','10000000-0000-0000-0000-0000000000b1','50000000-0000-0000-0000-0000000000b1', current_date - 3,'B aktiv'),
  ('a0000000-0000-0000-0000-0000000000b0','10000000-0000-0000-0000-0000000000b1','50000000-0000-0000-0000-0000000000b0', current_date - 50,'B inaktiv');
insert into public.matchdays(id,team_id,season_id,match_date,opponent,status) values
  ('b0000000-0000-0000-0000-0000000000b0','10000000-0000-0000-0000-0000000000b1','50000000-0000-0000-0000-0000000000b0', current_date + 5,'GB','planned'),
  ('b0000000-0000-0000-0000-0000000000b2','10000000-0000-0000-0000-0000000000b1','50000000-0000-0000-0000-0000000000b0', current_date + 6,'GB2','planned');
insert into public.attendance values
  ('a0000000-0000-0000-0000-0000000000b1','20000000-0000-0000-0000-0000000000b1',true),
  ('a0000000-0000-0000-0000-0000000000b0','20000000-0000-0000-0000-0000000000b1',true);
insert into public.training_behavior_events(id,team_id,season_id,training_id,training_date_snapshot,training_name_snapshot,
    player_id,player_name_snapshot,event_type,reason) values
  ('e0000000-0000-0000-0000-0000000000b0','10000000-0000-0000-0000-0000000000b1','50000000-0000-0000-0000-0000000000b0',
   'a0000000-0000-0000-0000-0000000000b0', current_date - 50,'B inaktiv','20000000-0000-0000-0000-0000000000b1','PB','red_card','Test');
insert into public.training_suspensions(id,team_id,season_id,player_id,player_name_snapshot,source_event_id,suspension_type,
    intended_matchday_id,intended_matchday_date_snapshot) values
  ('f0000000-0000-0000-0000-0000000000b0','10000000-0000-0000-0000-0000000000b1','50000000-0000-0000-0000-0000000000b0',
   '20000000-0000-0000-0000-0000000000b1','PB','e0000000-0000-0000-0000-0000000000b0','red','b0000000-0000-0000-0000-0000000000b0', current_date + 5);
