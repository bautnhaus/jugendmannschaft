-- DB-MIG-2026-E06-TF1-PROD · E06 Teambildung „Gleich stark“ / „Nach Stärke“ · PROD
-- Zweck: Die gewählte Einteilungsart je Training bzw. Spieltag speichern (T-08, T-10),
--        damit der Hinweis „Nach Stärke eingeteilt“ dauerhaft und für alle Trainer sichtbar ist.
-- Umfang: nur NEUE Tabelle public.team_formation_modes mit RLS. Bestehende Tabellen, Daten,
--        Funktionen, Trigger, Backup und Wiederherstellung bleiben unverändert.
-- Zugriffsregeln: gespiegelt von training_players / matchday_players (DEV-Lesung 19.12.2026, PROD-Vorprüfung R1):
--        Teammitglied (is_team_member), Kontext-Admin lesend (has_selected_team_context),
--        Superadmin im gewählten Mannschaftskontext schreibend.
-- Rückweg: supabase/rollback/20261219200000_e06_team_formation_modes_prod_rollback.sql

-- Rumpf ab „begin;“ byte-gleich mit der in DEV ausgeführten Datei 20261219120000_e06_team_formation_modes_dev.sql.

begin;

create table public.team_formation_modes (
  id          uuid primary key default gen_random_uuid(),
  training_id uuid references public.trainings(id) on delete cascade,
  matchday_id uuid references public.matchdays(id) on delete cascade,
  mode        text not null,
  updated_at  timestamptz not null default now(),
  constraint team_formation_modes_mode_check check (mode in ('balanced','by_strength')),
  constraint team_formation_modes_one_target check (num_nonnulls(training_id, matchday_id) = 1),
  constraint team_formation_modes_training_unique unique (training_id),
  constraint team_formation_modes_matchday_unique unique (matchday_id)
);

comment on table public.team_formation_modes is
  'E06: Einteilungsart der Teams je Training oder Spieltag (balanced = Gleich stark, by_strength = Nach Stärke). Fehlt eine Zeile, gilt Gleich stark.';

alter table public.team_formation_modes enable row level security;

revoke all on table public.team_formation_modes from anon;
revoke all on table public.team_formation_modes from authenticated;
grant select, insert, update, delete on table public.team_formation_modes to authenticated;

-- Teammitglieder: lesen und schreiben für Trainings/Spieltage ihrer Mannschaft
create policy team_formation_modes_select on public.team_formation_modes
  for select to authenticated using (
    exists (select 1 from public.trainings t where t.id = team_formation_modes.training_id and public.is_team_member(t.team_id))
    or exists (select 1 from public.matchdays m where m.id = team_formation_modes.matchday_id and public.is_team_member(m.team_id))
  );
create policy team_formation_modes_insert on public.team_formation_modes
  for insert to authenticated with check (
    exists (select 1 from public.trainings t where t.id = team_formation_modes.training_id and public.is_team_member(t.team_id))
    or exists (select 1 from public.matchdays m where m.id = team_formation_modes.matchday_id and public.is_team_member(m.team_id))
  );
create policy team_formation_modes_update on public.team_formation_modes
  for update to authenticated using (
    exists (select 1 from public.trainings t where t.id = team_formation_modes.training_id and public.is_team_member(t.team_id))
    or exists (select 1 from public.matchdays m where m.id = team_formation_modes.matchday_id and public.is_team_member(m.team_id))
  ) with check (
    exists (select 1 from public.trainings t where t.id = team_formation_modes.training_id and public.is_team_member(t.team_id))
    or exists (select 1 from public.matchdays m where m.id = team_formation_modes.matchday_id and public.is_team_member(m.team_id))
  );
create policy team_formation_modes_delete on public.team_formation_modes
  for delete to authenticated using (
    exists (select 1 from public.trainings t where t.id = team_formation_modes.training_id and public.is_team_member(t.team_id))
    or exists (select 1 from public.matchdays m where m.id = team_formation_modes.matchday_id and public.is_team_member(m.team_id))
  );

-- Gewählter Mannschaftskontext (Admin-Ansicht): lesen
create policy team_formation_modes_select_context_admin on public.team_formation_modes
  for select to authenticated using (
    exists (select 1 from public.trainings t where t.id = team_formation_modes.training_id and public.has_selected_team_context(t.team_id))
    or exists (select 1 from public.matchdays m where m.id = team_formation_modes.matchday_id and public.has_selected_team_context(m.team_id))
  );

-- Superadmin im gewählten Mannschaftskontext: schreiben
create policy team_formation_modes_super_admin_context_insert on public.team_formation_modes
  for insert to authenticated with check (
    exists (select 1 from public.global_user_roles g where g.user_id = auth.uid() and g.role = 'super_admin')
    and (
      exists (select 1 from public.trainings t where t.id = team_formation_modes.training_id and public.has_selected_team_context(t.team_id))
      or exists (select 1 from public.matchdays m where m.id = team_formation_modes.matchday_id and public.has_selected_team_context(m.team_id))
    )
  );
create policy team_formation_modes_super_admin_context_update on public.team_formation_modes
  for update to authenticated using (
    exists (select 1 from public.global_user_roles g where g.user_id = auth.uid() and g.role = 'super_admin')
    and (
      exists (select 1 from public.trainings t where t.id = team_formation_modes.training_id and public.has_selected_team_context(t.team_id))
      or exists (select 1 from public.matchdays m where m.id = team_formation_modes.matchday_id and public.has_selected_team_context(m.team_id))
    )
  ) with check (
    exists (select 1 from public.global_user_roles g where g.user_id = auth.uid() and g.role = 'super_admin')
    and (
      exists (select 1 from public.trainings t where t.id = team_formation_modes.training_id and public.has_selected_team_context(t.team_id))
      or exists (select 1 from public.matchdays m where m.id = team_formation_modes.matchday_id and public.has_selected_team_context(m.team_id))
    )
  );
create policy team_formation_modes_super_admin_context_delete on public.team_formation_modes
  for delete to authenticated using (
    exists (select 1 from public.global_user_roles g where g.user_id = auth.uid() and g.role = 'super_admin')
    and (
      exists (select 1 from public.trainings t where t.id = team_formation_modes.training_id and public.has_selected_team_context(t.team_id))
      or exists (select 1 from public.matchdays m where m.id = team_formation_modes.matchday_id and public.has_selected_team_context(m.team_id))
    )
  );

commit;
