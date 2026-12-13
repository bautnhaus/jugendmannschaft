-- E24 Paket 1a – Zugehörigkeitszeiträume (player_team_memberships)
-- STATUS: PROD-Releasekandidat (Projekt qdugtpzgefpswnnqbusd). NICHT ausgeführt; Ausführung nur nach gesonderter PROD-Freigabe.
-- Rumpf identisch mit 20261213140000_e24_paket_1a_player_team_memberships_dev.sql (DEV ausgeführt 13.12.2026, Ledger 20261213131307, DB-MIG-2026-E24-1A).
-- Grundlage: docs/E24_TECHNIKKONZEPT_ZUGEHOERIGKEITSZEITRAEUME.md
--
-- Inhalt:
--   1. Tabelle public.player_team_memberships mit Integritätsregeln
--   2. Befüllung: je bestehender Spieler genau ein offener Zeitraum ab players.created_at
--   3. Automatik: neuer Spieler -> erster Zeitraum; Änderung von created_at -> Beginn folgt
--   4. RLS: Lesen wie players (is_team_member / has_selected_team_context); keine Client-Schreibrechte
--   5. Postflight-Prüfung innerhalb der Transaktion
-- Nicht enthalten: Änderung an players, prevent_player_team_change, E05/E23, Backup.

begin;

-- 0. Preflight ---------------------------------------------------------------
do $preflight$
begin
  if to_regclass('public.players') is null
     or to_regclass('public.teams') is null
     or to_regclass('auth.users') is null
     or to_regprocedure('public.is_team_member(uuid)') is null
     or to_regprocedure('public.has_selected_team_context(uuid)') is null then
    raise exception 'E24 1a Preflight: benötigte Objekte fehlen';
  end if;
  if to_regclass('public.player_team_memberships') is not null then
    raise exception 'E24 1a Preflight: player_team_memberships existiert bereits';
  end if;
  if not exists (select 1 from pg_trigger
                  where tgrelid='public.players'::regclass
                    and tgname='prevent_player_team_change' and not tgisinternal) then
    raise exception 'E24 1a Preflight: Schutzregel prevent_player_team_change fehlt';
  end if;
  if exists (select 1 from public.players where team_id is null or created_at is null) then
    raise exception 'E24 1a Preflight: Spieler ohne team_id oder created_at vorhanden';
  end if;
end;
$preflight$;

-- 1. Tabelle -----------------------------------------------------------------
create table public.player_team_memberships (
  id           uuid primary key default gen_random_uuid(),
  player_id    uuid not null references public.players(id) on delete cascade,
  team_id      uuid not null references public.teams(id) on delete cascade,
  valid_from   timestamptz not null,
  valid_to     timestamptz,
  start_reason text not null default 'initial',
  end_reason   text,
  created_at   timestamptz not null default now(),
  created_by   uuid references auth.users(id) on delete set null,
  constraint ptm_valid_range       check (valid_to is null or valid_to > valid_from),
  constraint ptm_end_consistency   check ((valid_to is null) = (end_reason is null)),
  -- Nur Paket 1: ausschließlich offene Anfangszeiträume. Paket 2 ersetzt diese Regel.
  constraint ptm_paket1_initial_open check (start_reason = 'initial' and valid_to is null and end_reason is null)
);

comment on table public.player_team_memberships is
  'E24: Zugehörigkeitszeiträume Spieler–Mannschaft. Paket 1: genau ein offener initial-Zeitraum je Spieler, gekoppelt an players.team_id/created_at.';

create unique index ptm_one_open_per_player
  on public.player_team_memberships (player_id) where valid_to is null;
create index ptm_team_player
  on public.player_team_memberships (team_id, player_id);

-- 2. Befüllung ---------------------------------------------------------------
insert into public.player_team_memberships (player_id, team_id, valid_from, start_reason)
select p.id, p.team_id, p.created_at, 'initial'
  from public.players p
 where not exists (select 1 from public.player_team_memberships m where m.player_id = p.id);

-- 3. Automatik ---------------------------------------------------------------
create function public.e24_create_initial_membership()
returns trigger
language plpgsql
security definer
set search_path to 'pg_catalog', 'public'
as $function$
begin
  insert into public.player_team_memberships (player_id, team_id, valid_from, start_reason, created_by)
  values (new.id, new.team_id, new.created_at, 'initial', auth.uid());
  return null;
end;
$function$;

create function public.e24_sync_initial_membership_start()
returns trigger
language plpgsql
security definer
set search_path to 'pg_catalog', 'public'
as $function$
begin
  if new.created_at is distinct from old.created_at then
    update public.player_team_memberships
       set valid_from = new.created_at
     where player_id = new.id
       and start_reason = 'initial'
       and valid_to is null;
  end if;
  return null;
end;
$function$;

revoke all on function public.e24_create_initial_membership() from public, anon, authenticated;
revoke all on function public.e24_sync_initial_membership_start() from public, anon, authenticated;

create trigger e24_players_create_initial_membership
  after insert on public.players
  for each row execute function public.e24_create_initial_membership();

create trigger e24_players_sync_initial_membership_start
  after update of created_at on public.players
  for each row execute function public.e24_sync_initial_membership_start();

-- 4. Rechte und RLS (Muster wie matchday_nomination_reminders / players) ------
alter table public.player_team_memberships enable row level security;

revoke all on table public.player_team_memberships from public, anon, authenticated;
grant select on table public.player_team_memberships to authenticated;

create policy ptm_select_team_member
  on public.player_team_memberships for select to authenticated
  using (public.is_team_member(team_id));

create policy ptm_select_context_admin
  on public.player_team_memberships for select to authenticated
  using (public.has_selected_team_context(team_id));

-- 5. Postflight --------------------------------------------------------------
do $postflight$
declare
  v_players bigint;
  v_rows bigint;
  v_bad bigint;
begin
  select count(*) into v_players from public.players;
  select count(*) into v_rows from public.player_team_memberships;
  select count(*) into v_bad
    from public.players p
    left join public.player_team_memberships m on m.player_id = p.id
   where m.id is null or m.team_id <> p.team_id or m.valid_from <> p.created_at;
  if v_rows <> v_players or v_bad <> 0 then
    raise exception 'E24 1a Postflight: % Spieler, % Zeiträume, % Abweichungen', v_players, v_rows, v_bad;
  end if;
end;
$postflight$;

commit;
