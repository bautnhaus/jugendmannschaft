\set ON_ERROR_STOP on
-- E24 Paket 1a: isolierte Test-Fixture. Bildet die per lesender DEV-Prüfung
-- (13.12.2026, V1–V6) bestätigten Strukturen nach. Keine echten Daten.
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

create table public.teams(id uuid primary key);
-- Spalten/Constraints wie DEV (V5/Zusatzprüfung): team_id NOT NULL, FK teams ON DELETE CASCADE, created_at NOT NULL DEFAULT now()
create table public.players(
  id uuid primary key default gen_random_uuid(),
  team_id uuid not null references public.teams(id) on delete cascade,
  name text,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz
);

-- Testhilfen für Kontextfunktionen
create table public.test_team_members(user_id uuid, team_id uuid);
create table public.test_selected_context(user_id uuid, team_id uuid);
grant select on public.test_team_members, public.test_selected_context to authenticated;

create function public.is_team_member(p_team_id uuid) returns boolean
language sql stable security definer set search_path to 'pg_catalog','public' as $$
  select exists(select 1 from public.test_team_members where user_id=auth.uid() and team_id=p_team_id)
$$;
create function public.has_selected_team_context(p_team_id uuid) returns boolean
language sql stable security definer set search_path to 'pg_catalog','public' as $$
  select exists(select 1 from public.test_selected_context where user_id=auth.uid() and team_id=p_team_id)
$$;
create function public.is_team_admin(p_team_id uuid) returns boolean
language sql stable as $$ select public.is_team_member(p_team_id) $$;

-- Schutzregel wie DEV (V1, wortgleiche Logik)
create function public.prevent_player_team_change() returns trigger
language plpgsql set search_path to 'pg_catalog','public' as $function$
BEGIN
  IF NEW.team_id IS DISTINCT FROM OLD.team_id THEN
    RAISE EXCEPTION 'Die Mannschaftszuordnung eines Spielers kann nicht direkt geändert werden.' USING ERRCODE='42501';
  END IF;
  RETURN NEW;
END;
$function$;
create trigger prevent_player_team_change before update of team_id on public.players
  for each row execute function public.prevent_player_team_change();

create function public.set_updated_at() returns trigger language plpgsql as $$ begin new.updated_at=now(); return new; end $$;
create trigger players_updated_at before update on public.players for each row execute function public.set_updated_at();

-- RLS und Rechte auf players wie DEV (V2, V6)
alter table public.players enable row level security;
grant select, insert, update, delete on public.players to authenticated;
create policy players_select on public.players for select to authenticated using (public.is_team_member(team_id));
create policy players_select_context_admin on public.players for select to authenticated using (public.has_selected_team_context(team_id));
create policy "Team members can insert players" on public.players for insert to authenticated with check (public.is_team_member(team_id));
create policy "Team members can update players" on public.players for update to authenticated using (public.is_team_member(team_id)) with check (public.is_team_member(team_id));
create policy players_delete on public.players for delete to authenticated using (public.is_team_admin(team_id));

-- Anlageweg der App (V3): SECURITY DEFINER, INSERT ohne created_at
create function public.save_player_with_positions_test(p_team_id uuid, p_name text) returns uuid
language plpgsql security definer set search_path to 'pg_catalog','public' as $$
declare v uuid;
begin
  if auth.uid() is null or not public.is_team_member(p_team_id) then raise exception 'Keine Berechtigung' using errcode='42501'; end if;
  insert into public.players(team_id,name,active) values (p_team_id,p_name,true) returning id into v;
  return v;
end $$;
grant execute on function public.save_player_with_positions_test(uuid,text) to authenticated;

-- Testdaten: 2 Mannschaften, 3 Spieler (1 inaktiv), unterschiedliche Eintrittszeitpunkte
insert into auth.users values ('00000000-0000-0000-0000-0000000000a1'),('00000000-0000-0000-0000-0000000000a2'),('00000000-0000-0000-0000-0000000000a3');
insert into public.teams values ('10000000-0000-0000-0000-00000000000a'),('10000000-0000-0000-0000-00000000000b');
insert into public.players(id,team_id,name,active,created_at) values
  ('20000000-0000-0000-0000-000000000001','10000000-0000-0000-0000-00000000000a','Lena',true ,'2026-09-01 10:00+02'),
  ('20000000-0000-0000-0000-000000000002','10000000-0000-0000-0000-00000000000a','Tim', false,'2026-10-15 18:30+02'),
  ('20000000-0000-0000-0000-000000000003','10000000-0000-0000-0000-00000000000b','Mia', true ,'2026-11-20 09:00+01');
-- a1 = Trainer in A, a2 = ohne Mannschaft, a3 = Admin mit ausgewähltem Kontext B
insert into public.test_team_members values ('00000000-0000-0000-0000-0000000000a1','10000000-0000-0000-0000-00000000000a');
insert into public.test_selected_context values ('00000000-0000-0000-0000-0000000000a3','10000000-0000-0000-0000-00000000000b');
