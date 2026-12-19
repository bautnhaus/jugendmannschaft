-- Minimal-Nachbau für den lokalen Test von DB-MIG-2026-E06-TF1 (kein Supabase-Zugriff).
create role anon nologin; create role authenticated nologin;
create schema auth;
create function auth.uid() returns uuid language sql stable as $$ select nullif(current_setting('test.uid', true),'')::uuid $$;
grant usage on schema auth to authenticated, anon;
create table public.teams(id uuid primary key);
create table public.team_members(team_id uuid, user_id uuid);
create table public.global_user_roles(user_id uuid, role text);
create table public.trainings(id uuid primary key, team_id uuid references public.teams(id));
create table public.matchdays(id uuid primary key, team_id uuid references public.teams(id));
create function public.is_team_member(p_team_id uuid) returns boolean language sql stable security definer as
 $$ select exists(select 1 from public.team_members where team_id=p_team_id and user_id=auth.uid()) $$;
create function public.has_selected_team_context(p_team_id uuid) returns boolean language sql stable security definer as
 $$ select p_team_id::text = current_setting('test.ctx', true) $$;
grant select on public.trainings, public.matchdays, public.global_user_roles to authenticated;
insert into public.teams values ('00000000-0000-0000-0000-0000000000a1'),('00000000-0000-0000-0000-0000000000b1');
insert into public.team_members values ('00000000-0000-0000-0000-0000000000a1','00000000-0000-0000-0000-000000000001'),('00000000-0000-0000-0000-0000000000b1','00000000-0000-0000-0000-000000000002');
insert into public.global_user_roles values ('00000000-0000-0000-0000-000000000009','super_admin');
insert into public.trainings values ('00000000-0000-0000-0000-00000000a001','00000000-0000-0000-0000-0000000000a1'),('00000000-0000-0000-0000-00000000b001','00000000-0000-0000-0000-0000000000b1');
insert into public.matchdays values ('00000000-0000-0000-0000-00000000a101','00000000-0000-0000-0000-0000000000a1');
