\set ON_ERROR_STOP on
-- E04 Paket 4a: Vorbereitung für die echten E05-Migrationen (Pakete 1–10) auf der Fixture aus 1a.
-- Ergänzt nur App-Tabellen und Spalten, die E05 voraussetzt. Keine echten Daten.
drop table public.team_season_closure_audit;   -- Platzhalter aus 1a; E05 Paket 7 legt die echte Tabelle an
create table public.players(id uuid primary key default gen_random_uuid(),
  team_id uuid not null references public.teams(id), name text not null, active boolean not null default true);
create table public.attendance(training_id uuid not null references public.trainings(id) on delete cascade,
  player_id uuid not null references public.players(id), present boolean, primary key (training_id, player_id));
create table public.matchday_players(matchday_id uuid not null references public.matchdays(id) on delete cascade,
  player_id uuid not null references public.players(id), available boolean not null default true, team_number integer,
  goalkeeper boolean not null default false, played boolean, primary key (matchday_id, player_id));
alter table public.trainings add column name text;
alter table public.matchdays add column name text, add column opponent text, add column kickoff_time time,
  add column game_type text, add column created_at timestamptz not null default now();
alter table public.matchdays alter column status drop not null;
alter table public.attendance enable row level security;
alter table public.matchday_players enable row level security;
grant select, insert, update, delete on public.attendance, public.matchday_players to authenticated;
create policy attendance_all on public.attendance for all to authenticated
  using (exists (select 1 from public.trainings t where t.id = training_id and public.is_team_member(t.team_id)))
  with check (exists (select 1 from public.trainings t where t.id = training_id and public.is_team_member(t.team_id)));
create policy matchday_players_all on public.matchday_players for all to authenticated
  using (exists (select 1 from public.matchdays m where m.id = matchday_id and public.is_team_member(m.team_id)))
  with check (exists (select 1 from public.matchdays m where m.id = matchday_id and public.is_team_member(m.team_id)));
