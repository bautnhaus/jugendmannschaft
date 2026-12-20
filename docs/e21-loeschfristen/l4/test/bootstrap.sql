\set ON_ERROR_STOP on
-- E21 L4: Ergänzungen zur Testumgebung (E24 1a/2a + L1 + L2). Bildet die Konto-Verweise aus
-- DEV nach (DB-READ-2026-12-20-04, -05): mitlöschen, leeren, verweigern, ohne Fremdschlüssel.
alter table auth.users add column if not exists last_sign_in_at timestamptz;

-- mitlöschen (Einladung)
alter table public.profiles          add constraint profiles_id_fkey          foreign key (id)      references auth.users(id) on delete cascade;
alter table public.club_members      add constraint club_members_user_fkey    foreign key (user_id) references auth.users(id) on delete cascade;
alter table public.team_members      add constraint team_members_user_fkey    foreign key (user_id) references auth.users(id) on delete cascade;
alter table public.team_member_roles add constraint team_member_roles_user_fkey foreign key (user_id) references auth.users(id) on delete cascade;
alter table public.global_user_roles add constraint global_user_roles_user_fkey foreign key (user_id) references auth.users(id) on delete cascade;
alter table public.user_club_context add constraint user_club_context_user_fkey foreign key (user_id) references auth.users(id) on delete cascade;
create table public.user_team_context(user_id uuid references auth.users(id) on delete cascade, team_id uuid);
create table public.user_notifications(id bigint generated always as identity primary key,
  recipient_id uuid not null references auth.users(id) on delete cascade,
  actor_id uuid references auth.users(id) on delete set null);
-- mitlöschen, aber Spur (Trainer an einem Termin)
alter table public.training_trainers add constraint training_trainers_user_fkey foreign key (user_id) references auth.users(id) on delete cascade;
alter table public.matchday_trainers add constraint matchday_trainers_user_fkey foreign key (user_id) references auth.users(id) on delete cascade;
-- leeren (Spur)
alter table public.player_team_transfers add constraint player_team_transfers_by_fkey foreign key (transferred_by) references auth.users(id) on delete set null;
alter table public.training_suspensions  add constraint training_suspensions_created_by_fkey foreign key (created_by) references auth.users(id) on delete set null;
-- ohne Fremdschlüssel
create table public.team_role_change_log(id bigint generated always as identity primary key,
  team_id uuid not null references public.teams(id) on delete cascade,
  affected_user_id uuid not null, actor_user_id uuid, role text not null, action text not null,
  changed_at timestamptz not null default now());
create schema ap02_release_private;
create table ap02_release_private.superadmin_membership_backup(user_id uuid);

-- Wiederherstellungs-Protokolle wie DEV (verweigern)
alter table ap_br02_private.restore_receipts rename column id to preview_id;
alter table ap_br02_private.restore_receipts
  add column actor_user_id uuid not null references auth.users(id) on delete restrict,
  add column team_id uuid not null references public.teams(id) on delete restrict;
alter table ap_br02_private.restore_attempts
  add column preview_id uuid not null unique references ap_br02_private.restore_receipts(preview_id) on delete restrict,
  add column actor_user_id uuid not null references auth.users(id) on delete restrict,
  add column team_id uuid not null references public.teams(id) on delete restrict;
