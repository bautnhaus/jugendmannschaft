\set ON_ERROR_STOP on
-- E04 Paket 1a: isolierte Test-Fixture. Bildet die per lesender DEV-Prüfung
-- (DB-READ-2026-12-20-E04-01 und -02) bestätigten Strukturen nach. Keine echten Daten.
-- Wortgleich DEV (V3): is_club_admin, can_manage_club_context, is_team_member(uuid),
-- has_selected_team_context. Policies auf seasons/trainings/matchdays wie DEV (V1).
-- Wortgleich DEV (W1, DB-READ-2026-12-20-E04-03): is_super_admin, is_team_admin(uuid), is_club_member.
-- Rechte und Leseregeln der Rollen-/Kontexttabellen wie DEV (W2).
do $$ begin
  if not exists(select 1 from pg_roles where rolname='anon') then create role anon nologin; end if;
  if not exists(select 1 from pg_roles where rolname='authenticated') then create role authenticated nologin; end if;
  if not exists(select 1 from pg_roles where rolname='service_role') then create role service_role nologin bypassrls; end if;
end $$;

create schema if not exists auth;
grant usage on schema auth to anon, authenticated, service_role;
create table auth.users(id uuid primary key);
create or replace function auth.uid() returns uuid language sql stable as $$
  select nullif(current_setting('request.jwt.claim.sub',true),'')::uuid
$$;
grant execute on function auth.uid() to anon, authenticated, service_role;
grant usage on schema public to anon, authenticated, service_role;

-- Verein, Mannschaften, Rollen, Kontexte
create table public.clubs(id uuid primary key, name text not null);
create table public.teams(
  id uuid primary key, name text not null, club_id uuid references public.clubs(id) on delete restrict,
  active boolean not null default true, created_at timestamptz not null default now(), updated_at timestamptz not null default now());
create table public.profiles(id uuid primary key, display_name text);
create table public.global_user_roles(user_id uuid, role text);
create table public.team_member_roles(team_id uuid, user_id uuid, role text);
create table public.club_members(user_id uuid, club_id uuid);
create table public.club_member_roles(user_id uuid, role text);
create table public.user_club_context(user_id uuid, club_id uuid);
create table public.user_team_context(user_id uuid, team_id uuid);

-- wie DEV (W1)
CREATE OR REPLACE FUNCTION public.is_super_admin()
 RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO 'pg_catalog', 'public'
AS $function$
  select auth.uid() is not null
     and exists (
       select 1 from public.global_user_roles r
       where r.user_id = auth.uid() and r.role = 'super_admin'
     );
$function$;
-- wie DEV (W1)
CREATE OR REPLACE FUNCTION public.is_club_member(p_club_id uuid)
 RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO 'pg_catalog', 'public'
AS $function$
  select auth.uid() is not null
     and exists (
       select 1 from public.club_members m
       where m.user_id = auth.uid() and m.club_id = p_club_id
     );
$function$;
-- wie DEV (V3)
CREATE OR REPLACE FUNCTION public.has_selected_team_context(p_team_id uuid)
 RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO 'pg_catalog', 'public'
AS $function$
  select exists (
    select 1
    from public.user_team_context ctx
    join public.teams t on t.id = ctx.team_id
    where ctx.user_id = auth.uid()
      and ctx.team_id = p_team_id
      and (
        exists (select 1 from public.global_user_roles gur
                where gur.user_id = auth.uid() and gur.role = 'super_admin')
        or exists (
          select 1 from public.club_members cm
          join public.club_member_roles cmr on cmr.user_id = cm.user_id
          where cm.user_id = auth.uid()
            and cm.club_id = t.club_id
            and cmr.role = 'club_admin'
        )
      )
  );
$function$;
-- wie DEV (V3)
CREATE OR REPLACE FUNCTION public.is_team_member(p_team_id uuid)
 RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO 'pg_catalog', 'public'
AS $function$
  select auth.uid() is not null and (
    exists (select 1 from public.team_member_roles r where r.team_id=p_team_id and r.user_id=auth.uid())
    or (
      exists (select 1 from public.global_user_roles gur where gur.user_id=auth.uid() and gur.role='super_admin')
      and public.has_selected_team_context(p_team_id)
    )
  );
$function$;
-- wie DEV (V3)
CREATE OR REPLACE FUNCTION public.is_club_admin(p_club_id uuid)
 RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO 'pg_catalog', 'public'
AS $function$
  SELECT auth.uid() IS NOT NULL
     AND CASE
       WHEN public.is_super_admin() THEN EXISTS (
         SELECT 1 FROM public.user_club_context ctx
         WHERE ctx.user_id = auth.uid() AND ctx.club_id = p_club_id)
       ELSE EXISTS (
         SELECT 1 FROM public.club_members m
         JOIN public.club_member_roles r ON r.user_id = m.user_id
         WHERE m.user_id = auth.uid() AND m.club_id = p_club_id AND r.role = 'club_admin')
     END;
$function$;
-- wie DEV (V3)
CREATE OR REPLACE FUNCTION public.can_manage_club_context(p_club_id uuid)
 RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO 'pg_catalog', 'public'
AS $function$
  SELECT auth.uid() IS NOT NULL
     AND CASE
       WHEN public.is_super_admin() THEN EXISTS (
         SELECT 1 FROM public.user_club_context ctx
         WHERE ctx.user_id = auth.uid() AND ctx.club_id = p_club_id)
       ELSE EXISTS (
         SELECT 1 FROM public.club_members cm
         JOIN public.club_member_roles cmr ON cmr.user_id = cm.user_id
         WHERE cm.user_id = auth.uid() AND cm.club_id = p_club_id AND cmr.role = 'club_admin')
     END;
$function$;
-- wie DEV (W1)
CREATE OR REPLACE FUNCTION public.is_team_admin(p_team_id uuid)
 RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO 'pg_catalog', 'public'
AS $function$
  SELECT auth.uid() IS NOT NULL
     AND CASE
       WHEN public.is_super_admin()
         THEN public.has_selected_team_context(p_team_id)
       ELSE EXISTS (
         SELECT 1
         FROM public.team_member_roles r
         WHERE r.team_id = p_team_id
           AND r.user_id = auth.uid()
           AND r.role = 'admin'
       )
     END;
$function$;

grant select on public.clubs, public.teams to authenticated;
-- Rollen-/Kontexttabellen wie DEV (W2): RLS auf allen sechs; Leserecht nur auf vier,
-- user_club_context und user_team_context ohne Tabellenrecht für authenticated.
-- (Die bestehenden Superadmin-Policies auf seasons lesen global_user_roles direkt.)
grant select, references, trigger on public.global_user_roles, public.team_member_roles, public.club_members, public.club_member_roles to authenticated;
alter table public.global_user_roles enable row level security;
alter table public.team_member_roles enable row level security;
alter table public.club_members enable row level security;
alter table public.club_member_roles enable row level security;
alter table public.user_club_context enable row level security;
alter table public.user_team_context enable row level security;
create policy club_member_roles_select_member_or_admin on public.club_member_roles for select to authenticated
  using ((user_id = (SELECT auth.uid() AS uid)) OR (EXISTS (SELECT 1 FROM club_members m WHERE ((m.user_id = club_member_roles.user_id) AND is_club_admin(m.club_id)))));
create policy club_members_select_member_or_admin on public.club_members for select to authenticated
  using ((user_id = (SELECT auth.uid() AS uid)) OR (SELECT is_club_admin(club_members.club_id) AS is_club_admin));
create policy global_user_roles_select_self_or_superadmin on public.global_user_roles for select to authenticated
  using ((user_id = auth.uid()) OR is_super_admin());
create policy team_member_roles_read_self_or_team_admin on public.team_member_roles for select to authenticated
  using ((user_id = auth.uid()) OR is_team_admin(team_id));
create policy user_club_context_select_self on public.user_club_context for select to authenticated
  using (user_id = (SELECT auth.uid() AS uid));
create policy user_team_context_select_self on public.user_team_context for select to authenticated
  using (user_id = (SELECT auth.uid() AS uid));
alter table public.teams enable row level security;
create policy teams_select on public.teams for select to authenticated using (public.is_team_member(id));
create policy teams_select_context_admin on public.teams for select to authenticated using ((select public.can_manage_club_context(teams.club_id)));

create function public.set_updated_at() returns trigger language plpgsql as $$ begin new.updated_at=now(); return new; end $$;

-- Saisons wie DEV (Spalten, Index, Trigger, Policies V1, Rechte V1)
create table public.seasons(
  id uuid primary key default gen_random_uuid(),
  team_id uuid not null references public.teams(id) on delete cascade,
  name text not null, start_date date, end_date date, is_active boolean not null default false,
  created_at timestamptz not null default now(), updated_at timestamptz not null default now(),
  constraint seasons_team_id_name_key unique (team_id, name));
create trigger seasons_updated_at before update on public.seasons for each row execute function public.set_updated_at();
alter table public.seasons enable row level security;
grant delete, insert, references, select, trigger, update on public.seasons to authenticated;
grant all on public.seasons to service_role;
create policy seasons_delete on public.seasons for delete to authenticated using (is_team_admin(team_id));
create policy seasons_insert on public.seasons for insert to authenticated with check (is_team_admin(team_id));
create policy seasons_select on public.seasons for select to authenticated using (is_team_member(team_id));
create policy seasons_select_context_admin on public.seasons for select to authenticated using (has_selected_team_context(team_id));
create policy seasons_super_admin_context_delete on public.seasons for delete to authenticated
  using ((EXISTS (SELECT 1 FROM global_user_roles g WHERE g.user_id = auth.uid() AND g.role = 'super_admin')) AND has_selected_team_context(team_id));
create policy seasons_super_admin_context_insert on public.seasons for insert to authenticated
  with check ((EXISTS (SELECT 1 FROM global_user_roles g WHERE g.user_id = auth.uid() AND g.role = 'super_admin')) AND has_selected_team_context(team_id));
create policy seasons_super_admin_context_update on public.seasons for update to authenticated
  using ((EXISTS (SELECT 1 FROM global_user_roles g WHERE g.user_id = auth.uid() AND g.role = 'super_admin')) AND has_selected_team_context(team_id))
  with check ((EXISTS (SELECT 1 FROM global_user_roles g WHERE g.user_id = auth.uid() AND g.role = 'super_admin')) AND has_selected_team_context(team_id));
create policy seasons_update on public.seasons for update to authenticated using (is_team_admin(team_id)) with check (is_team_admin(team_id));

-- Termine (nur die für E04 relevanten Spalten) und Verweise wie DEV (V2)
create table public.trainings(id uuid primary key default gen_random_uuid(),
  team_id uuid not null references public.teams(id) on delete cascade,
  season_id uuid references public.seasons(id) on delete set null,
  training_date date not null, start_time time, status text not null default 'planned');
create table public.matchdays(id uuid primary key default gen_random_uuid(),
  team_id uuid not null references public.teams(id) on delete cascade,
  season_id uuid references public.seasons(id) on delete set null,
  match_date date not null, status text not null default 'planned');
alter table public.trainings enable row level security;
alter table public.matchdays enable row level security;
grant delete, insert, references, select, trigger, update on public.trainings, public.matchdays to authenticated;
create policy trainings_select on public.trainings for select to authenticated using (is_team_member(team_id));
create policy trainings_insert on public.trainings for insert to authenticated with check (is_team_member(team_id));
create policy trainings_update on public.trainings for update to authenticated using (is_team_member(team_id)) with check (is_team_member(team_id));
create policy matchdays_select on public.matchdays for select to authenticated using (is_team_member(team_id));
create policy matchdays_insert on public.matchdays for insert to authenticated with check (is_team_member(team_id));

-- Saisonabschluss-Protokoll (E05 Paket 7), Verweis wie DEV (V2)
create table public.team_season_closure_audit(
  id uuid primary key default gen_random_uuid(),
  team_id uuid not null references public.teams(id) on delete restrict,
  season_id uuid not null references public.seasons(id) on delete restrict,
  closed_at timestamptz not null default now(), reason text not null, season_name_snapshot text not null, unique(season_id));

-- Testdaten: zwei Vereine, drei Mannschaften, eine Mannschaft ohne Verein, Benutzer je Rolle
insert into public.clubs values
  ('c0000000-0000-0000-0000-00000000000a','Verein A'),
  ('c0000000-0000-0000-0000-00000000000b','Verein B');
insert into public.teams(id,name,club_id) values
  ('10000000-0000-0000-0000-0000000000a1','A1','c0000000-0000-0000-0000-00000000000a'),
  ('10000000-0000-0000-0000-0000000000a2','A2','c0000000-0000-0000-0000-00000000000a'),
  ('10000000-0000-0000-0000-0000000000b1','B1','c0000000-0000-0000-0000-00000000000b'),
  ('10000000-0000-0000-0000-0000000000f0','Ohne Verein',null);
insert into auth.users(id) values
  ('00000000-0000-0000-0000-0000000000a1'), -- Trainer A1
  ('00000000-0000-0000-0000-0000000000a2'), -- Mannschaftsadmin A1
  ('00000000-0000-0000-0000-0000000000a3'), -- Vereinsadmin A
  ('00000000-0000-0000-0000-0000000000a4'), -- Superadmin, Kontext Verein A
  ('00000000-0000-0000-0000-0000000000a5'), -- Superadmin, Kontext Mannschaft A2
  ('00000000-0000-0000-0000-0000000000a6'), -- Superadmin ohne Kontext
  ('00000000-0000-0000-0000-0000000000b1'), -- Trainer B1
  ('00000000-0000-0000-0000-0000000000b2'), -- Vereinsadmin B
  ('00000000-0000-0000-0000-0000000000a7'); -- Vereinsmitglied A ohne Rolle
insert into public.team_member_roles values
  ('10000000-0000-0000-0000-0000000000a1','00000000-0000-0000-0000-0000000000a1','trainer'),
  ('10000000-0000-0000-0000-0000000000a1','00000000-0000-0000-0000-0000000000a2','admin'),
  ('10000000-0000-0000-0000-0000000000b1','00000000-0000-0000-0000-0000000000b1','trainer');
insert into public.club_members values
  ('00000000-0000-0000-0000-0000000000a1','c0000000-0000-0000-0000-00000000000a'),
  ('00000000-0000-0000-0000-0000000000a2','c0000000-0000-0000-0000-00000000000a'),
  ('00000000-0000-0000-0000-0000000000a3','c0000000-0000-0000-0000-00000000000a'),
  ('00000000-0000-0000-0000-0000000000a7','c0000000-0000-0000-0000-00000000000a'),
  ('00000000-0000-0000-0000-0000000000b1','c0000000-0000-0000-0000-00000000000b'),
  ('00000000-0000-0000-0000-0000000000b2','c0000000-0000-0000-0000-00000000000b');
insert into public.club_member_roles values
  ('00000000-0000-0000-0000-0000000000a3','club_admin'),
  ('00000000-0000-0000-0000-0000000000b2','club_admin');
insert into public.global_user_roles values
  ('00000000-0000-0000-0000-0000000000a4','super_admin'),
  ('00000000-0000-0000-0000-0000000000a5','super_admin'),
  ('00000000-0000-0000-0000-0000000000a6','super_admin');
insert into public.user_club_context values ('00000000-0000-0000-0000-0000000000a4','c0000000-0000-0000-0000-00000000000a');
insert into public.user_team_context values ('00000000-0000-0000-0000-0000000000a5','10000000-0000-0000-0000-0000000000a2');

-- Bestehende Mannschaftssaisons (Altbestand): mit und ohne Daten, eine abgeschlossen
insert into public.seasons(id,team_id,name,start_date,end_date,is_active) values
  ('50000000-0000-0000-0000-0000000000a1','10000000-0000-0000-0000-0000000000a1','2026/2027','2026-07-01','2027-06-30',true),
  ('50000000-0000-0000-0000-0000000000a2','10000000-0000-0000-0000-0000000000a2','Saison 26/27',null,null,true),
  ('50000000-0000-0000-0000-0000000000a0','10000000-0000-0000-0000-0000000000a1','2025/2026','2025-07-01','2026-06-30',false),
  ('50000000-0000-0000-0000-0000000000b1','10000000-0000-0000-0000-0000000000b1','2026/2027','2026-08-01','2027-07-31',true),
  ('50000000-0000-0000-0000-0000000000f0','10000000-0000-0000-0000-0000000000f0','2026',null,null,true);
insert into public.team_season_closure_audit(team_id,season_id,reason,season_name_snapshot) values
  ('10000000-0000-0000-0000-0000000000a1','50000000-0000-0000-0000-0000000000a0','Test','2025/2026');
insert into public.trainings(team_id,season_id,training_date) values
  ('10000000-0000-0000-0000-0000000000a1','50000000-0000-0000-0000-0000000000a1','2026-09-01'),
  ('10000000-0000-0000-0000-0000000000a1',null,'2026-09-08');
insert into public.matchdays(team_id,season_id,match_date) values
  ('10000000-0000-0000-0000-0000000000a1','50000000-0000-0000-0000-0000000000a1','2026-09-05');

-- Momentaufnahme des Altbestands für die Prüfung „unverändert“
create table public.test_seasons_before as select * from public.seasons;
