\set ON_ERROR_STOP on
-- E21 L3: Ergänzungen zur Testumgebung (Kette aus docs/e24-paket-4b2/test/run.sh, danach L1).
-- Nur Tabellen und Spalten, die in DEV/PROD vorhanden sind, in der E24-Fixture aber fehlen;
-- Spalten auf das für L2/L3 Nötige beschränkt. Erfundene Daten.
alter table auth.users add column if not exists invited_at timestamptz, add column if not exists email_confirmed_at timestamptz;
create table public.seasons(id uuid primary key default gen_random_uuid(), team_id uuid not null, name text, start_date date, end_date date, is_active boolean default false);
create table public.training_series(id uuid primary key default gen_random_uuid(), team_id uuid not null);
create table public.training_trainers(training_id uuid references public.trainings(id) on delete cascade, user_id uuid, present boolean);
create table public.matchday_trainers(matchday_id uuid references public.matchdays(id) on delete cascade, user_id uuid, present boolean);
create table public.team_season_closure_audit(id uuid primary key default gen_random_uuid(), team_id uuid not null, season_id uuid, closed_at timestamptz default now());
create table public.matchday_early_suspension_resets(id uuid primary key default gen_random_uuid(), team_id uuid not null);
create table public.matchday_early_suspension_reset_audit(id uuid primary key default gen_random_uuid(), reset_id uuid);
create table public.training_behavior_event_audit(id uuid primary key default gen_random_uuid(), event_id uuid);
create schema if not exists e22_private;
create table e22_private.purge_runs(id bigint generated always as identity primary key, ran_at timestamptz not null default now());
