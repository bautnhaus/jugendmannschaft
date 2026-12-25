\set ON_ERROR_STOP on
-- E04 Paket 4a: Nachbarn nach E05 und vor E04 1a: Mannschaftsspalten für 2a, Protokollschutz wie nach
-- E21 L4a/L7, Mitschrift statt E22-Versand. Die Funktionen aus E21/E22 lädt run.sh wörtlich aus den Migrationen.
alter table auth.users add column email text;
update auth.users set email = id::text || '@test.invalid';
alter table public.teams alter column id set default gen_random_uuid();
alter table public.teams add column recommended_squad_size integer not null default 16,
  add column birth_cohorts text, add column abbreviation text;
create policy trainings_delete on public.trainings for delete to authenticated using (is_team_member(team_id));
create policy matchdays_update on public.matchdays for update to authenticated using (is_team_member(team_id)) with check (is_team_member(team_id));

create schema e21_private;
create table e21_private.l7_deleting(xact bigint not null, user_id uuid not null, primary key (xact, user_id));
create schema e22_private;
create table public.test_e22_log(id bigserial primary key, event text, payload jsonb);
create function e22_private.team_recipients(uuid) returns uuid[] language sql as $$ select '{}'::uuid[] $$;
create function e22_private.notify(text,uuid,uuid,text,uuid,text,jsonb,uuid[],boolean default false) returns void
language sql security definer as $$ insert into public.test_e22_log(event, payload) values ($1, $7) $$;

-- Schutz der E05-Protokolle in der Form nach E21 L4a/L7 (je Zeile; Ausnahme nur während der L7-Löschung).
-- l7_null_allowed wird vorher von run.sh angelegt.
\i :l7fn
drop trigger team_season_closure_audit_no_mutation on public.team_season_closure_audit;
create trigger team_season_closure_audit_no_delete before delete on public.team_season_closure_audit
  for each row execute function public.e05_reject_season_closure_audit_mutation();
create trigger team_season_closure_audit_no_update before update on public.team_season_closure_audit
  for each row when (not e21_private.l7_null_allowed(to_jsonb(old), to_jsonb(new), array['closed_by']))
  execute function public.e05_reject_season_closure_audit_mutation();
drop trigger training_suspension_audit_no_update_delete on public.training_suspension_audit;
create trigger training_suspension_audit_no_update before update on public.training_suspension_audit
  for each row when (not e21_private.l7_null_allowed(to_jsonb(old), to_jsonb(new), array['changed_by']))
  execute function public.e05_reject_suspension_audit_mutation();
drop trigger matchday_early_suspension_reset_audit_no_mutation on public.matchday_early_suspension_reset_audit;
create trigger matchday_early_suspension_reset_audit_no_update before update on public.matchday_early_suspension_reset_audit
  for each row when (not e21_private.l7_null_allowed(to_jsonb(old), to_jsonb(new), array['changed_by']))
  execute function public.e05_reject_early_reset_audit_mutation();
