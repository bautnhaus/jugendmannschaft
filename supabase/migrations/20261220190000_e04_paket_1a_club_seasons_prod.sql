-- PROD-Fassung von 20261220184306_e04_paket_1a_club_seasons_dev.sql (Ziel: Supabase PROD qdugtpzgefpswnnqbusd).
-- Rumpf ab Zeile 3 identisch mit der DEV-Datei (siehe docs/prod-release/E04_PAKET_1A_PROD_RELEASE_PLAN_2026-12-20.md).
-- E04 Paket 1a: Vereinssaison als Grundlage (ohne sichtbare Änderung)
-- Grundlage: docs/E04_TECHNIKKONZEPT_PAKET_1_VEREINSSAISON.md (Abschnitte 4–8, 11.1, 13; T-01 bis T-05)
-- ENTWURF. Nur nach ausdrücklicher Freigabe ausführen, zuerst ausschließlich in Supabase DEV.
-- Verändert keine bestehende Zeile; legt keine Vereinssaison an (T-02).

begin;

-- 0. Preflight ------------------------------------------------------------------
do $preflight$
begin
  if to_regclass('public.clubs') is null or to_regclass('public.teams') is null
     or to_regclass('public.seasons') is null or to_regclass('auth.users') is null then
    raise exception 'E04 1a Preflight: Basistabellen fehlen';
  end if;
  if to_regprocedure('public.is_club_admin(uuid)') is null
     or to_regprocedure('public.is_club_member(uuid)') is null
     or to_regprocedure('public.is_team_member(uuid)') is null
     or to_regprocedure('public.has_selected_team_context(uuid)') is null then
    raise exception 'E04 1a Preflight: Rechte-Helfer fehlen';
  end if;
  if to_regclass('public.club_seasons') is not null
     or to_regclass('public.e04_season_tx') is not null
     or exists (select 1 from information_schema.columns
                where table_schema='public' and table_name='seasons' and column_name='club_season_id') then
    raise exception 'E04 1a Preflight: Objekte existieren bereits ganz oder teilweise; manueller Abgleich erforderlich';
  end if;
end;
$preflight$;

-- Momentaufnahme für den Postflight (nur innerhalb dieser Transaktion)
create temporary table e04_1a_before on commit drop as
  select id, team_id, name, start_date, end_date, is_active, updated_at from public.seasons;

-- 1. Kennzeichen „Systemweg läuft“ -----------------------------------------------
-- Eine Zeile mit der aktuellen Transaktionsnummer existiert nur, solange ein
-- Systemweg (ab Paket 2/3) Saisons verknüpft. Nutzer haben keinerlei Rechte.
create table public.e04_season_tx (
  txid       bigint primary key,
  created_at timestamptz not null default now()
);
alter table public.e04_season_tx enable row level security;
revoke all on table public.e04_season_tx from public, anon, authenticated;

create function public.e04_internal_in_progress()
returns boolean
language sql
stable
security definer
set search_path to 'pg_catalog', 'public'
as $function$
  select exists (select 1 from public.e04_season_tx where txid = txid_current_if_assigned());
$function$;
revoke all on function public.e04_internal_in_progress() from public, anon;
grant execute on function public.e04_internal_in_progress() to authenticated, service_role;

-- 2. Vereinssaisons ---------------------------------------------------------------
create table public.club_seasons (
  id          uuid primary key default gen_random_uuid(),
  club_id     uuid not null references public.clubs(id) on delete restrict,
  name        text not null,
  start_date  date not null,
  end_date    date not null,
  closed_at   timestamptz,
  closed_by   uuid references auth.users(id) on delete set null,
  created_at  timestamptz not null default now(),
  created_by  uuid references auth.users(id) on delete set null,
  updated_at  timestamptz not null default now(),
  constraint club_seasons_name_not_blank check (name = btrim(name) and name <> ''),
  constraint club_seasons_start_le_end check (start_date <= end_date)
);
create unique index club_seasons_club_name_key on public.club_seasons (club_id, lower(name));
create index club_seasons_club_dates_idx on public.club_seasons (club_id, start_date, end_date);

-- Regeln beim Schreiben: Verein unveränderlich, keine Überschneidung (T-03, Sperre je Verein)
create function public.e04_club_seasons_guard()
returns trigger
language plpgsql
security definer
set search_path to 'pg_catalog', 'public'
as $function$
begin
  if tg_op = 'UPDATE' then
    if new.club_id is distinct from old.club_id or new.id is distinct from old.id then
      raise exception 'Der Verein einer Saison kann nicht geändert werden.' using errcode = '23514';
    end if;
    new.updated_at := now();
  end if;
  -- Sperre je Verein: gleichzeitige Änderungen im selben Verein laufen nacheinander.
  perform pg_advisory_xact_lock(hashtextextended('e04_club_seasons:' || new.club_id::text, 0));
  if exists (
    select 1 from public.club_seasons o
    where o.club_id = new.club_id
      and o.id <> new.id
      and o.start_date <= new.end_date
      and o.end_date >= new.start_date
  ) then
    raise exception 'Die Saison überschneidet sich mit einer anderen Saison des Vereins.' using errcode = '23P01';
  end if;
  return new;
end;
$function$;
revoke all on function public.e04_club_seasons_guard() from public, anon, authenticated;
create trigger e04_club_seasons_guard
  before insert or update on public.club_seasons
  for each row execute function public.e04_club_seasons_guard();

-- 3. Verweis der Mannschaftssaison auf die Vereinssaison --------------------------
alter table public.seasons
  add column club_season_id uuid references public.club_seasons(id) on delete restrict;
create unique index seasons_team_club_season_key on public.seasons (team_id, club_season_id)
  where club_season_id is not null;
create index seasons_club_season_idx on public.seasons (club_season_id) where club_season_id is not null;

-- Schutz und Mitführung (Konzept 4.2 Regeln 4, 5, 7 und Abschnitt 6)
create function public.e04_seasons_guard()
returns trigger
language plpgsql
security definer
set search_path to 'pg_catalog', 'public'
as $function$
declare
  v_link_changed boolean;
  v_cs public.club_seasons%rowtype;
  v_team_club uuid;
begin
  v_link_changed := case when tg_op = 'INSERT' then new.club_season_id is not null
                         else new.club_season_id is distinct from old.club_season_id end;
  if v_link_changed and not public.e04_internal_in_progress() then
    raise exception 'Die Zuordnung zur Vereinssaison kann nicht direkt geändert werden.' using errcode = '42501';
  end if;
  if new.club_season_id is null then
    return new;  -- Altbestand: heutiges Verhalten
  end if;
  select * into v_cs from public.club_seasons where id = new.club_season_id;
  select club_id into v_team_club from public.teams where id = new.team_id;
  if v_team_club is null or v_team_club <> v_cs.club_id then
    raise exception 'Mannschaft und Vereinssaison gehören nicht zum selben Verein.' using errcode = '23514';
  end if;
  if v_link_changed then
    new.start_date := v_cs.start_date;   -- Mitführung beim Zuordnen
    new.end_date   := v_cs.end_date;
  elsif new.start_date is distinct from v_cs.start_date or new.end_date is distinct from v_cs.end_date then
    raise exception 'Start und Ende einer zugeordneten Saison werden in der Vereinssaison geändert.' using errcode = '23514';
  end if;
  return new;
end;
$function$;
revoke all on function public.e04_seasons_guard() from public, anon, authenticated;
create trigger e04_seasons_guard
  before insert or update on public.seasons
  for each row execute function public.e04_seasons_guard();

-- Mitführung bei Änderung der Vereinssaison
create function public.e04_club_seasons_propagate_dates()
returns trigger
language plpgsql
security definer
set search_path to 'pg_catalog', 'public'
as $function$
begin
  update public.seasons s
     set start_date = new.start_date, end_date = new.end_date
   where s.club_season_id = new.id
     and (s.start_date is distinct from new.start_date or s.end_date is distinct from new.end_date);
  return null;
end;
$function$;
revoke all on function public.e04_club_seasons_propagate_dates() from public, anon, authenticated;
create trigger e04_club_seasons_propagate_dates
  after update of start_date, end_date on public.club_seasons
  for each row execute function public.e04_club_seasons_propagate_dates();

-- 4. Leserecht (Konzept Abschnitt 8) ----------------------------------------------
create function public.e04_can_read_club_seasons(p_club_id uuid)
returns boolean
language sql
stable
security definer
set search_path to 'pg_catalog', 'public'
as $function$
  select auth.uid() is not null and (
    public.is_club_member(p_club_id)
    or public.is_club_admin(p_club_id)
    or exists (select 1 from public.teams t
               where t.club_id = p_club_id
                 and (public.is_team_member(t.id) or public.has_selected_team_context(t.id)))
  );
$function$;
revoke all on function public.e04_can_read_club_seasons(uuid) from public, anon;
grant execute on function public.e04_can_read_club_seasons(uuid) to authenticated, service_role;

alter table public.club_seasons enable row level security;
revoke all on table public.club_seasons from public, anon, authenticated;
grant select on table public.club_seasons to authenticated;
grant all on table public.club_seasons to service_role;
create policy club_seasons_select on public.club_seasons
  for select to authenticated
  using (public.e04_can_read_club_seasons(club_id));

-- 5. Lesefunktion „Saison zu Datum“ (Konzept Abschnitt 7) --------------------------
create function public.e04_season_for_date(p_team_id uuid, p_date date)
returns table (
  club_season_id   uuid,
  club_season_name text,
  start_date       date,
  end_date         date,
  is_closed        boolean,
  team_season_id   uuid
)
language sql
stable
security definer
set search_path to 'pg_catalog', 'public'
as $function$
  select cs.id, cs.name, cs.start_date, cs.end_date, cs.closed_at is not null, s.id
    from public.teams t
    join public.club_seasons cs
      on cs.club_id = t.club_id
     and p_date between cs.start_date and cs.end_date
    left join public.seasons s
      on s.club_season_id = cs.id and s.team_id = t.id
   where t.id = p_team_id
     and p_date is not null
     and (public.is_team_member(t.id)
          or public.has_selected_team_context(t.id)
          or public.is_club_admin(t.club_id));
$function$;
revoke all on function public.e04_season_for_date(uuid, date) from public, anon;
grant execute on function public.e04_season_for_date(uuid, date) to authenticated, service_role;

create function public.e04_current_season(p_team_id uuid)
returns table (
  club_season_id   uuid,
  club_season_name text,
  start_date       date,
  end_date         date,
  is_closed        boolean,
  team_season_id   uuid
)
language sql
stable
security definer
set search_path to 'pg_catalog', 'public'
as $function$
  select * from public.e04_season_for_date(p_team_id, (now() at time zone 'Europe/Berlin')::date);
$function$;
revoke all on function public.e04_current_season(uuid) from public, anon;
grant execute on function public.e04_current_season(uuid) to authenticated, service_role;

-- 6. Postflight -------------------------------------------------------------------
do $postflight$
begin
  if (select count(*) from public.club_seasons) <> 0 then
    raise exception 'E04 1a Postflight: club_seasons nicht leer';
  end if;
  if exists (select 1 from public.seasons where club_season_id is not null) then
    raise exception 'E04 1a Postflight: Verweise gesetzt';
  end if;
  if (select count(*) from public.seasons) <> (select count(*) from e04_1a_before)
     or exists (select 1 from e04_1a_before b
                left join public.seasons s on s.id = b.id
                where s.id is null
                   or (s.team_id, s.name, s.start_date, s.end_date, s.is_active, s.updated_at)
                      is distinct from (b.team_id, b.name, b.start_date, b.end_date, b.is_active, b.updated_at)) then
    raise exception 'E04 1a Postflight: bestehende Saisons verändert';
  end if;
end;
$postflight$;

commit;
