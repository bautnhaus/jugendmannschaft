\set ON_ERROR_STOP on
-- E21 L5c, Teil B: Ergänzungen zur E21-Kette. Nur, was DEV/PROD haben und die Platzhaltertabellen nicht.
create table if not exists public.club_seasons(id uuid primary key default gen_random_uuid(), club_id uuid, closed_at timestamptz);
alter table public.seasons add column if not exists club_season_id uuid references public.club_seasons(id);
create table public.e04_club_season_closure_log(id uuid primary key default gen_random_uuid(), end_date date not null);
create table if not exists public.matchday_early_suspension_resets(id uuid primary key default gen_random_uuid(), team_id uuid, season_id uuid, player_id uuid);
alter table public.training_suspension_audit add column if not exists exception_id uuid;
alter table public.training_behavior_event_audit add foreign key (event_id) references public.training_behavior_events(id) on delete restrict;
alter table public.training_suspension_audit add foreign key (suspension_id) references public.training_suspensions(id) on delete restrict;
alter table public.training_suspension_audit add foreign key (exception_id) references public.training_suspension_exceptions(id) on delete restrict;
alter table public.training_suspension_exceptions add foreign key (suspension_id) references public.training_suspensions(id) on delete restrict;
alter table public.matchday_early_suspension_reset_audit add foreign key (reset_id) references public.matchday_early_suspension_resets(id) on delete restrict;
do $$ declare t text; begin
  foreach t in array array['training_behavior_events','training_suspensions','training_suspension_exceptions','matchday_early_suspension_resets',
    'training_behavior_event_audit','training_suspension_audit','matchday_early_suspension_reset_audit'] loop
    execute format('create trigger e21_guard_not_deleted before insert on public.%I for each row execute function e21_private.guard_not_deleted()', t);
  end loop;
end $$;
