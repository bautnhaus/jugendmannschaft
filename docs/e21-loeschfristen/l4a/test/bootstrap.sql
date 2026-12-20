\set ON_ERROR_STOP on
-- E21 L4a: die drei Protokolle mit Schreibschutz je Anweisung wie DEV (DB-READ-2026-12-20-09),
-- Funktionen wortgleich mit den Repo-Migrationen (E05 Paket 7/8, Epic 23).
alter table public.team_season_closure_audit add column closed_by uuid references auth.users(id) on delete set null;
create or replace function public.e05_reject_season_closure_audit_mutation()
returns trigger language plpgsql security definer set search_path = pg_catalog, public as $function$
begin
  raise exception 'Season closure audit is append-only';
end;
$function$;
create trigger team_season_closure_audit_no_mutation before update or delete or truncate on public.team_season_closure_audit
  for each statement execute function public.e05_reject_season_closure_audit_mutation();

create table public.matchday_early_suspension_reset_audit(id uuid primary key default gen_random_uuid(), reset_id uuid not null,
  action text not null, changed_by uuid references auth.users(id) on delete set null, changed_at timestamptz not null default now());
create or replace function public.e05_reject_early_reset_audit_mutation()
returns trigger language plpgsql security definer set search_path=pg_catalog,public as $function$
begin
  raise exception 'Early reset audit is append-only';
end;
$function$;
create trigger matchday_early_suspension_reset_audit_no_mutation before update or delete or truncate on public.matchday_early_suspension_reset_audit
  for each statement execute function public.e05_reject_early_reset_audit_mutation();

alter table public.matchday_nomination_reminder_audit add constraint mnra_changed_by_fkey foreign key (changed_by) references auth.users(id) on delete set null;
create or replace function public.epic23_reject_nomination_reminder_audit_mutation()
returns trigger language plpgsql security definer set search_path=pg_catalog,public as $function$
begin
  raise exception 'Nomination reminder audit is append-only';
end;
$function$;
create trigger matchday_nomination_reminder_audit_no_mutation before update or delete or truncate on public.matchday_nomination_reminder_audit
  for each statement execute function public.epic23_reject_nomination_reminder_audit_mutation();
