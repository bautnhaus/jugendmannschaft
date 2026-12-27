\set ON_ERROR_STOP on
-- E04 Paket 5a: Nachbarn aus E23/E24 auf der Fixture aus 1a/4a, vor den E24-Migrationen 1a und 2a.
-- Tabellen und Funktionen aus docs/e24-paket-2a/test/bootstrap.sql lädt run.sh wörtlich. Keine echten Daten.
alter table public.players
  add column level text, add column created_at timestamptz not null default now(), add column updated_at timestamptz not null default now(),
  add column photo_data text, add column first_name text, add column last_name text, add column notes text,
  add column birth_year integer, add column preferred_foot text, add column photo_path text;
create trigger players_updated_at before update on public.players for each row execute function public.set_updated_at();
alter table public.players enable row level security;
grant select, insert, update, delete on public.players to authenticated;
create policy players_select on public.players for select to authenticated using (public.is_team_member(team_id));
create policy players_update on public.players for update to authenticated using (public.is_team_member(team_id)) with check (public.is_team_member(team_id));
create table public.positions(id uuid primary key default gen_random_uuid(), team_id uuid not null references public.teams(id) on delete cascade, name text not null, unique(team_id,name));
create table public.player_positions(player_id uuid references public.players(id) on delete cascade, position_id uuid references public.positions(id) on delete cascade, primary key(player_id,position_id));
create table public.training_responses(training_id uuid references public.trainings(id) on delete cascade, player_id uuid references public.players(id) on delete cascade,
  status text not null, primary key(training_id,player_id));
create table public.training_players(training_id uuid references public.trainings(id) on delete cascade, player_id uuid references public.players(id) on delete cascade,
  team_number integer, goalkeeper boolean, primary key(training_id,player_id));
create table public.matchday_attendance(matchday_id uuid references public.matchdays(id) on delete cascade, player_id uuid references public.players(id) on delete cascade,
  present boolean, updated_at timestamptz, primary key(matchday_id,player_id));
