\set ON_ERROR_STOP on
-- E04 Paket 3a: Ergänzung der Fixtures aus 1a und 2a (läuft nach der 2a-Migration).
-- E05-Spalten wie DEV (PREVIEW_SELECTS der Wiederherstellung, Schema-Lesung 08.12.2026). Keine echten Daten.
-- Datumswerte relativ zu heute (Europe/Berlin), damit „laufend“ stabil bleibt.

-- E05: Karten, Sperren (Zielspieltag, gespielter Spieltag), vorzeitige Rücksetzungen
create table public.training_behavior_events(id uuid primary key default gen_random_uuid(),
  team_id uuid not null references public.teams(id) on delete cascade, season_id uuid not null references public.seasons(id),
  training_id uuid, player_id uuid, status text not null default 'active');
alter table public.training_suspensions add column served_matchday_id uuid, add column source_event_id uuid;
create table public.matchday_early_suspension_resets(id uuid primary key default gen_random_uuid(),
  team_id uuid not null references public.teams(id) on delete cascade, season_id uuid not null references public.seasons(id),
  matchday_id uuid not null, player_id uuid);

-- Vereine C (Hauptfall Überführung), D (Hinweise), E (Lücke, abgeschlossene Mannschaftssaison)
insert into public.clubs values
  ('c0000000-0000-0000-0000-00000000000c','Verein C'),
  ('c0000000-0000-0000-0000-00000000000d','Verein D'),
  ('c0000000-0000-0000-0000-00000000000e','Verein E');
insert into public.teams(id,name,club_id,active) values
  ('10000000-0000-0000-0000-0000000000c1','C1','c0000000-0000-0000-0000-00000000000c',true),
  ('10000000-0000-0000-0000-0000000000c2','C2','c0000000-0000-0000-0000-00000000000c',true),
  ('10000000-0000-0000-0000-0000000000c3','C3 stillgelegt','c0000000-0000-0000-0000-00000000000c',false),
  ('10000000-0000-0000-0000-0000000000d1','D1','c0000000-0000-0000-0000-00000000000d',true),
  ('10000000-0000-0000-0000-0000000000e1','E1','c0000000-0000-0000-0000-00000000000e',true),
  ('10000000-0000-0000-0000-0000000000e2','E2','c0000000-0000-0000-0000-00000000000e',true);
insert into auth.users(id, email) values
  ('00000000-0000-0000-0000-0000000000c1','c1@test.invalid'),  -- Trainer C1
  ('00000000-0000-0000-0000-0000000000c2','c2@test.invalid'),  -- Mannschaftsadmin C1
  ('00000000-0000-0000-0000-0000000000c3','c3@test.invalid'),  -- Vereinsadmin C
  ('00000000-0000-0000-0000-0000000000c9','c9@test.invalid'),  -- Superadmin, Kontext Verein C
  ('00000000-0000-0000-0000-0000000000d3','d3@test.invalid'),  -- Vereinsadmin D
  ('00000000-0000-0000-0000-0000000000e3','e3@test.invalid');  -- Vereinsadmin E
insert into public.team_member_roles values
  ('10000000-0000-0000-0000-0000000000c1','00000000-0000-0000-0000-0000000000c1','trainer'),
  ('10000000-0000-0000-0000-0000000000c1','00000000-0000-0000-0000-0000000000c2','admin');
insert into public.club_members values
  ('00000000-0000-0000-0000-0000000000c1','c0000000-0000-0000-0000-00000000000c'),
  ('00000000-0000-0000-0000-0000000000c2','c0000000-0000-0000-0000-00000000000c'),
  ('00000000-0000-0000-0000-0000000000c3','c0000000-0000-0000-0000-00000000000c'),
  ('00000000-0000-0000-0000-0000000000d3','c0000000-0000-0000-0000-00000000000d'),
  ('00000000-0000-0000-0000-0000000000e3','c0000000-0000-0000-0000-00000000000e');
insert into public.club_member_roles values
  ('00000000-0000-0000-0000-0000000000c3','club_admin'),
  ('00000000-0000-0000-0000-0000000000d3','club_admin'),
  ('00000000-0000-0000-0000-0000000000e3','club_admin');
insert into public.global_user_roles values ('00000000-0000-0000-0000-0000000000c9','super_admin');
insert into public.user_club_context values ('00000000-0000-0000-0000-0000000000c9','c0000000-0000-0000-0000-00000000000c');

-- Verein C: Altbestand mit unterschiedlichen Saisonnamen, einer Saison ohne Daten, einem Termin ohne Saison
insert into public.seasons(id,team_id,name,start_date,end_date,is_active) values
  ('50000000-0000-0000-0000-000000000c1a','10000000-0000-0000-0000-0000000000c1','2025/26', current_date - 500, current_date - 136, false),
  ('50000000-0000-0000-0000-000000000c1b','10000000-0000-0000-0000-0000000000c1','2026/27', null, null, true),
  ('50000000-0000-0000-0000-000000000c2a','10000000-0000-0000-0000-0000000000c2','Saison 26/27', current_date - 130, current_date + 230, true),
  ('50000000-0000-0000-0000-000000000c3a','10000000-0000-0000-0000-0000000000c3','2026/27', null, null, true);
insert into public.trainings(id,team_id,season_id,training_date) values
  ('a0000000-0000-0000-0000-0000000000c1','10000000-0000-0000-0000-0000000000c1','50000000-0000-0000-0000-000000000c1a', current_date - 300),
  ('a0000000-0000-0000-0000-0000000000c2','10000000-0000-0000-0000-0000000000c1','50000000-0000-0000-0000-000000000c1b', current_date - 10),
  ('a0000000-0000-0000-0000-0000000000c3','10000000-0000-0000-0000-0000000000c1',null, current_date - 5),
  ('a0000000-0000-0000-0000-0000000000c4','10000000-0000-0000-0000-0000000000c2','50000000-0000-0000-0000-000000000c2a', current_date - 1),
  ('a0000000-0000-0000-0000-0000000000c6','10000000-0000-0000-0000-0000000000c2','50000000-0000-0000-0000-000000000c2a', current_date - 2),
  ('a0000000-0000-0000-0000-0000000000c7','10000000-0000-0000-0000-0000000000c2','50000000-0000-0000-0000-000000000c2a', current_date - 200),
  ('a0000000-0000-0000-0000-0000000000c5','10000000-0000-0000-0000-0000000000c3','50000000-0000-0000-0000-000000000c3a', current_date - 50);
insert into public.matchdays(id,team_id,season_id,match_date) values
  ('b0000000-0000-0000-0000-0000000000c1','10000000-0000-0000-0000-0000000000c1','50000000-0000-0000-0000-000000000c1b', current_date + 20);
-- Karte an einem Termin, der in seiner Mannschaftssaison bleibt (kein Konflikt)
insert into public.training_behavior_events(team_id,season_id,training_id) values
  ('10000000-0000-0000-0000-0000000000c2','50000000-0000-0000-0000-000000000c2a','a0000000-0000-0000-0000-0000000000c4');

-- Verein D: bereits überführt (wie IR), Saison endet in 10 Tagen, keine Folgesaison
insert into public.club_seasons(id, club_id, name, start_date, end_date) values
  ('70000000-0000-0000-0000-0000000000d1','c0000000-0000-0000-0000-00000000000d','D laufend', current_date - 20, current_date + 10);
insert into public.club_season_migration(club_id) values ('c0000000-0000-0000-0000-00000000000d');

-- Verein E: heute in einer Lücke; E1 hat eine in E05 abgeschlossene Saison mit einem Termin in S1
insert into public.club_seasons(id, club_id, name, start_date, end_date) values
  ('70000000-0000-0000-0000-0000000000e1','c0000000-0000-0000-0000-00000000000e','S1', current_date - 100, current_date - 10),
  ('70000000-0000-0000-0000-0000000000e2','c0000000-0000-0000-0000-00000000000e','S2', current_date + 10, current_date + 300);
insert into public.seasons(id,team_id,name,start_date,end_date,is_active) values
  ('50000000-0000-0000-0000-000000000e1a','10000000-0000-0000-0000-0000000000e1','S1', null, null, true),
  ('50000000-0000-0000-0000-000000000e10','10000000-0000-0000-0000-0000000000e1','Alt', null, null, false),
  ('50000000-0000-0000-0000-000000000e2a','10000000-0000-0000-0000-0000000000e2','S2', null, null, true);
insert into public.trainings(id,team_id,season_id,training_date) values
  ('a0000000-0000-0000-0000-0000000000e1','10000000-0000-0000-0000-0000000000e1','50000000-0000-0000-0000-000000000e1a', current_date - 20),
  ('a0000000-0000-0000-0000-0000000000e0','10000000-0000-0000-0000-0000000000e1','50000000-0000-0000-0000-000000000e10', current_date - 50),
  ('a0000000-0000-0000-0000-0000000000e2','10000000-0000-0000-0000-0000000000e2','50000000-0000-0000-0000-000000000e2a', current_date + 15);
insert into public.team_season_closure_audit(team_id,season_id,reason,season_name_snapshot) values
  ('10000000-0000-0000-0000-0000000000e1','50000000-0000-0000-0000-000000000e10','Test','Alt');
