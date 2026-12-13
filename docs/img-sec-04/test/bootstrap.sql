\set ON_ERROR_STOP on
-- IMG-SEC-04: isolierte Test-Fixture. Keine echten Daten, kein Zugriff auf Supabase.
-- is_team_member, has_selected_team_context, private.can_manage_player_photo und die vier
-- Storage-Policies für player-photos sind wortgleich zum DEV-Stand (lesend geprüft am 13.12.2026).
do $$ begin
  if not exists(select 1 from pg_roles where rolname='anon') then create role anon nologin; end if;
  if not exists(select 1 from pg_roles where rolname='authenticated') then create role authenticated nologin; end if;
  if not exists(select 1 from pg_roles where rolname='service_role') then create role service_role nologin bypassrls; end if;
end $$;

create schema if not exists auth;
grant usage on schema auth to anon, authenticated, service_role;
create or replace function auth.uid() returns uuid language sql stable as $$
  select nullif(current_setting('request.jwt.claim.sub',true),'')::uuid
$$;
grant execute on function auth.uid() to anon, authenticated, service_role;
grant usage on schema public to anon, authenticated, service_role;

create table public.clubs(id uuid primary key, name text not null);
create table public.teams(id uuid primary key, name text not null, club_id uuid references public.clubs(id));
create table public.players(id uuid primary key, team_id uuid references public.teams(id), name text);
create table public.global_user_roles(user_id uuid, role text);
create table public.team_member_roles(team_id uuid, user_id uuid, role text);
create table public.club_members(user_id uuid, club_id uuid);
create table public.club_member_roles(user_id uuid, role text);
create table public.user_team_context(user_id uuid, team_id uuid);

-- wortgleich DEV
CREATE OR REPLACE FUNCTION public.has_selected_team_context(p_team_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public'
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

-- wortgleich DEV
CREATE OR REPLACE FUNCTION public.is_team_member(p_team_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public'
AS $function$
  select auth.uid() is not null and (
    exists (select 1 from public.team_member_roles r where r.team_id=p_team_id and r.user_id=auth.uid())
    or (
      exists (select 1 from public.global_user_roles gur where gur.user_id=auth.uid() and gur.role='super_admin')
      and public.has_selected_team_context(p_team_id)
    )
  );
$function$;

create schema if not exists private;
grant usage on schema private to authenticated;

-- wortgleich DEV (Stand vor IMG-SEC-04)
CREATE OR REPLACE FUNCTION private.can_manage_player_photo(p_team_id uuid, p_player_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public'
AS $function$
  select auth.uid() is not null
     and p_team_id is not null
     and p_player_id is not null
     and exists (
       select 1
       from public.players p
       where p.id = p_player_id
         and p.team_id = p_team_id
     )
     and public.is_team_member(p_team_id);
$function$;
revoke all on function private.can_manage_player_photo(uuid,uuid) from public, anon;
grant execute on function private.can_manage_player_photo(uuid,uuid) to authenticated;

-- Storage: minimal nachgebildet, Policies wortgleich DEV
create schema if not exists storage;
grant usage on schema storage to anon, authenticated, service_role;
create table storage.objects(id bigserial primary key, bucket_id text not null, name text not null);
alter table storage.objects enable row level security;
grant select, insert, update, delete on storage.objects to anon, authenticated;
grant usage on sequence storage.objects_id_seq to anon, authenticated;
create policy player_photos_select_team on storage.objects for select to authenticated using ((bucket_id = 'player-photos'::text) AND
CASE
    WHEN ((split_part(name, '/'::text, 1) ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'::text) AND (split_part(name, '/'::text, 2) ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'::text)) THEN private.can_manage_player_photo((split_part(name, '/'::text, 1))::uuid, (split_part(name, '/'::text, 2))::uuid)
    ELSE false
END);
create policy player_photos_insert_team on storage.objects for insert to authenticated with check ((bucket_id = 'player-photos'::text) AND
CASE
    WHEN ((split_part(name, '/'::text, 1) ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'::text) AND (split_part(name, '/'::text, 2) ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'::text)) THEN private.can_manage_player_photo((split_part(name, '/'::text, 1))::uuid, (split_part(name, '/'::text, 2))::uuid)
    ELSE false
END);
create policy player_photos_update_team on storage.objects for update to authenticated using ((bucket_id = 'player-photos'::text) AND
CASE
    WHEN ((split_part(name, '/'::text, 1) ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'::text) AND (split_part(name, '/'::text, 2) ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'::text)) THEN private.can_manage_player_photo((split_part(name, '/'::text, 1))::uuid, (split_part(name, '/'::text, 2))::uuid)
    ELSE false
END) with check ((bucket_id = 'player-photos'::text) AND
CASE
    WHEN ((split_part(name, '/'::text, 1) ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'::text) AND (split_part(name, '/'::text, 2) ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'::text)) THEN private.can_manage_player_photo((split_part(name, '/'::text, 1))::uuid, (split_part(name, '/'::text, 2))::uuid)
    ELSE false
END);
create policy player_photos_delete_team on storage.objects for delete to authenticated using ((bucket_id = 'player-photos'::text) AND
CASE
    WHEN ((split_part(name, '/'::text, 1) ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'::text) AND (split_part(name, '/'::text, 2) ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'::text)) THEN private.can_manage_player_photo((split_part(name, '/'::text, 1))::uuid, (split_part(name, '/'::text, 2))::uuid)
    ELSE false
END);

-- Testdaten: Verein 1 (Mannschaften A, B), Verein 2 (Mannschaft C)
insert into public.clubs values ('c1000000-0000-4000-8000-000000000001','Verein 1'),('c2000000-0000-4000-8000-000000000002','Verein 2');
insert into public.teams values
 ('a0000000-0000-4000-8000-00000000000a','A','c1000000-0000-4000-8000-000000000001'),
 ('b0000000-0000-4000-8000-00000000000b','B','c1000000-0000-4000-8000-000000000001'),
 ('c0000000-0000-4000-8000-00000000000c','C','c2000000-0000-4000-8000-000000000002');
insert into public.players values
 ('aa000000-0000-4000-8000-0000000000a1','a0000000-0000-4000-8000-00000000000a','Spieler A1'),
 ('bb000000-0000-4000-8000-0000000000b1','b0000000-0000-4000-8000-00000000000b','Spieler B1'),
 ('cc000000-0000-4000-8000-0000000000c1','c0000000-0000-4000-8000-00000000000c','Spieler C1');
-- Nutzer: 01 Trainer A | 02 Vereinsadmin V1, Kontext A | 03 Vereinsadmin V1 ohne Kontext
-- 04 Vereinsadmin V2, Kontext A (fremder Verein) | 05 Vereinsmitglied V1 ohne Adminrolle, Kontext A
-- 06 Superadmin, Kontext A | 07 Superadmin ohne Kontext | 08 Fremder
insert into public.team_member_roles values ('a0000000-0000-4000-8000-00000000000a','00000000-0000-4000-8000-000000000001','admin');
insert into public.club_members values
 ('00000000-0000-4000-8000-000000000002','c1000000-0000-4000-8000-000000000001'),
 ('00000000-0000-4000-8000-000000000003','c1000000-0000-4000-8000-000000000001'),
 ('00000000-0000-4000-8000-000000000004','c2000000-0000-4000-8000-000000000002'),
 ('00000000-0000-4000-8000-000000000005','c1000000-0000-4000-8000-000000000001');
insert into public.club_member_roles values
 ('00000000-0000-4000-8000-000000000002','club_admin'),
 ('00000000-0000-4000-8000-000000000003','club_admin'),
 ('00000000-0000-4000-8000-000000000004','club_admin'),
 ('00000000-0000-4000-8000-000000000005','member');
insert into public.global_user_roles values
 ('00000000-0000-4000-8000-000000000006','super_admin'),('00000000-0000-4000-8000-000000000007','super_admin');
insert into public.user_team_context values
 ('00000000-0000-4000-8000-000000000002','a0000000-0000-4000-8000-00000000000a'),
 ('00000000-0000-4000-8000-000000000004','a0000000-0000-4000-8000-00000000000a'),
 ('00000000-0000-4000-8000-000000000005','a0000000-0000-4000-8000-00000000000a'),
 ('00000000-0000-4000-8000-000000000006','a0000000-0000-4000-8000-00000000000a');
insert into storage.objects(bucket_id,name) values
 ('player-photos','a0000000-0000-4000-8000-00000000000a/aa000000-0000-4000-8000-0000000000a1/foto.jpg'),
 ('player-photos','b0000000-0000-4000-8000-00000000000b/bb000000-0000-4000-8000-0000000000b1/foto.jpg'),
 ('player-photos','c0000000-0000-4000-8000-00000000000c/cc000000-0000-4000-8000-0000000000c1/foto.jpg');
