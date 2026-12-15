-- E24 Paket 2a – Wechselvorgang am Server (PROD, Projekt qdugtpzgefpswnnqbusd). Nur nach gesonderter Freigabe.
-- PROD-Fassung der DEV-Migration 20261213190000_..._dev.sql. Einziger Unterschied: protect_player_active_status
-- baut auf dem PROD-Stand auf (md5 f6ae30d5f496a1fb50b7582963d05f01, ohne Superadmin-Zweig; gelesen am 15.12.2026,
-- docs/prod-release/e24-2-4-prod-baseline/). Die Ausnahme für den Wechselweg ist dieselbe wie in DEV.
-- Grundlage: docs/E24_TECHNIKKONZEPT_PAKET_2_WECHSELVORGANG.md (Entscheidungen T-04 bis T-08, Vorabprüfung 9.1)
-- Voraussetzung: E24 Paket 1a (player_team_memberships) ist ausgeführt.
--
-- Inhalt:
--   1. Zeiträume: Paket-1-Regel ersetzt (Anlässe initial/transfer_in/return, Ende transfer_out)
--   2. Wechselprotokoll player_team_transfers (unveränderbar, RLS)
--   3. Kennzeichen „Wechsel läuft“ (nur innerhalb der Wechselfunktion)
--   4. Anpassung protect_player_active_status (Ausnahme nur für den Wechselweg; sonst gleiche Logik wie PROD)
--   5. Anpassung e05_assign_player_suspensions (kein Spieltag ohne offenen Zeitraum; sonst wortgleich DEV)
--   6. Schutzregeln: „Wieder aufnehmen“ gewechselter Einträge; keine Einträge zu Terminen nach dem Wechsel
--   7. Serverfunktionen: Vorschau, Wechsel (einzeln/gesammelt), Sperrhinweis
-- Nicht enthalten: Oberfläche, Foto im Speicher (photo_path), Vereinsliste, Backup, Benachrichtigungen.

begin;

-- 0. Preflight ---------------------------------------------------------------
do $preflight$
begin
  if to_regclass('public.player_team_memberships') is null then
    raise exception 'E24 2a Preflight: Paket 1a fehlt (player_team_memberships)';
  end if;
  if not exists (select 1 from pg_constraint where conrelid='public.player_team_memberships'::regclass and conname='ptm_paket1_initial_open') then
    raise exception 'E24 2a Preflight: Paket-1-Regel ptm_paket1_initial_open fehlt (2a bereits ausgeführt?)';
  end if;
  if to_regclass('public.player_team_transfers') is not null or to_regclass('public.e24_transfer_tx') is not null then
    raise exception 'E24 2a Preflight: Objekte aus 2a existieren bereits';
  end if;
  if to_regprocedure('public.can_manage_club_context(uuid)') is null
     or to_regprocedure('public.is_team_member(uuid)') is null
     or to_regprocedure('public.has_selected_team_context(uuid)') is null
     or to_regprocedure('public.e05_assign_player_suspensions(uuid,uuid,uuid)') is null
     or to_regprocedure('public.protect_player_active_status()') is null then
    raise exception 'E24 2a Preflight: benötigte Funktionen fehlen';
  end if;
  -- Die beiden angepassten Funktionen müssen exakt dem geprüften PROD-Stand entsprechen.
  if md5(pg_get_functiondef('public.protect_player_active_status()'::regprocedure)) <> 'f6ae30d5f496a1fb50b7582963d05f01' then
    raise exception 'E24 2a Preflight: protect_player_active_status weicht vom geprüften Stand ab';
  end if;
  if md5(pg_get_functiondef('public.e05_assign_player_suspensions(uuid,uuid,uuid)'::regprocedure)) <> '33a6bf56b47a10858b9bae7e0cc1d08a' then
    raise exception 'E24 2a Preflight: e05_assign_player_suspensions weicht vom geprüften Stand ab';
  end if;
  if exists (select 1 from public.player_team_memberships where start_reason<>'initial' or valid_to is not null) then
    raise exception 'E24 2a Preflight: unerwartete Zeiträume vorhanden';
  end if;
end;
$preflight$;

-- 1. Zeiträume: Regeln für Paket 2 ---------------------------------------------
alter table public.player_team_memberships drop constraint ptm_paket1_initial_open;
alter table public.player_team_memberships
  add constraint ptm_start_reason_check check (start_reason in ('initial','transfer_in','return')),
  add constraint ptm_end_reason_check   check (end_reason is null or end_reason = 'transfer_out');
comment on table public.player_team_memberships is
  'E24: Zugehörigkeitszeiträume je Spielereintrag. Paket 2: Wechsel schließt den Zeitraum (transfer_out) und öffnet einen neuen beim Zieleintrag (transfer_in/return).';

-- 2. Wechselprotokoll ----------------------------------------------------------
create table public.player_team_transfers (
  id               uuid primary key default gen_random_uuid(),
  batch_id         uuid not null,
  club_id          uuid references public.clubs(id) on delete set null,
  kind             text not null check (kind in ('transfer','return')),
  from_player_id   uuid references public.players(id) on delete set null,
  from_team_id     uuid references public.teams(id) on delete set null,
  from_team_name   text not null,
  to_player_id     uuid references public.players(id) on delete set null,
  to_team_id       uuid references public.teams(id) on delete set null,
  to_team_name     text not null,
  player_name      text not null,
  transferred_at   timestamptz not null,
  transferred_by   uuid references auth.users(id) on delete set null,
  effects          jsonb not null default '{}'::jsonb,
  constraint ptt_teams_differ check (from_team_id is null or to_team_id is null or from_team_id <> to_team_id)
);
comment on table public.player_team_transfers is
  'E24: unveränderbares Wechselprotokoll. Verbindet die Spielereinträge einer Person über Mannschaften desselben Vereins.';
create index ptt_from_player on public.player_team_transfers(from_player_id);
create index ptt_to_player   on public.player_team_transfers(to_player_id);
create index ptt_from_team   on public.player_team_transfers(from_team_id);
create index ptt_to_team     on public.player_team_transfers(to_team_id);
create index ptt_club        on public.player_team_transfers(club_id);

-- Unveränderbar: Löschen und Ändern verboten; erlaubt ist nur das Leeren von
-- Verweisen durch die Löschweitergabe (Spieler/Mannschaft/Verein/Konto gelöscht).
create function public.e24_transfers_reject_mutation()
returns trigger
language plpgsql
set search_path to 'pg_catalog', 'public'
as $function$
declare
  v_fk text[] := array['club_id','from_player_id','from_team_id','to_player_id','to_team_id','transferred_by'];
  v_old jsonb;
  v_new jsonb;
  v_col text;
begin
  if tg_op = 'UPDATE' then
    v_old := to_jsonb(old);
    v_new := to_jsonb(new);
    if (v_old - v_fk) = (v_new - v_fk) then
      foreach v_col in array v_fk loop
        if (v_new -> v_col) is distinct from (v_old -> v_col) and (v_new -> v_col) <> 'null'::jsonb then
          raise exception 'Das Wechselprotokoll kann nicht geändert werden.' using errcode = '42501';
        end if;
      end loop;
      return new;
    end if;
  end if;
  raise exception 'Das Wechselprotokoll kann nicht geändert oder gelöscht werden.' using errcode = '42501';
end;
$function$;

create trigger e24_transfers_no_update_delete
  before update or delete on public.player_team_transfers
  for each row execute function public.e24_transfers_reject_mutation();
create trigger e24_transfers_no_truncate
  before truncate on public.player_team_transfers
  for each statement execute function public.e24_transfers_reject_mutation();

alter table public.player_team_transfers enable row level security;
revoke all on table public.player_team_transfers from public, anon, authenticated;
grant select on table public.player_team_transfers to authenticated;
create policy ptt_select_team_member on public.player_team_transfers for select to authenticated
  using (public.is_team_member(from_team_id) or public.is_team_member(to_team_id));
create policy ptt_select_context on public.player_team_transfers for select to authenticated
  using (public.has_selected_team_context(from_team_id) or public.has_selected_team_context(to_team_id));
create policy ptt_select_club_admin on public.player_team_transfers for select to authenticated
  using (club_id is not null and public.can_manage_club_context(club_id));

-- 3. Kennzeichen „Wechsel läuft“ ------------------------------------------------
-- Eine Zeile mit der aktuellen Transaktionsnummer existiert nur, solange die
-- Wechselfunktion läuft. Nutzer haben keinerlei Rechte auf die Tabelle.
create table public.e24_transfer_tx (
  txid       bigint primary key,
  created_at timestamptz not null default now()
);
alter table public.e24_transfer_tx enable row level security;
revoke all on table public.e24_transfer_tx from public, anon, authenticated;

create function public.e24_transfer_in_progress()
returns boolean
language sql
stable
security definer
set search_path to 'pg_catalog', 'public'
as $function$
  select exists (select 1 from public.e24_transfer_tx where txid = txid_current_if_assigned());
$function$;
revoke all on function public.e24_transfer_in_progress() from public, anon;
grant execute on function public.e24_transfer_in_progress() to authenticated, service_role;

-- Zeitpunkt eines Termins wie in der App (Datum + Uhrzeit, fehlende Zeit = 00:00, Europe/Berlin)
create function public.e24_event_at(p_date date, p_time time)
returns timestamptz
language sql
stable
set search_path to 'pg_catalog'
as $function$
  select ((p_date + coalesce(p_time, time '00:00')) at time zone 'Europe/Berlin');
$function$;

-- Alle Einträge derselben Person (über das Wechselprotokoll verbunden)
create function public.e24_person_player_ids(p_player_id uuid)
returns setof uuid
language sql
stable
security definer
set search_path to 'pg_catalog', 'public'
as $function$
  with recursive ids(id) as (
    select p_player_id
    union
    select case when t.from_player_id = ids.id then t.to_player_id else t.from_player_id end
      from public.player_team_transfers t
      join ids on t.from_player_id = ids.id or t.to_player_id = ids.id
  )
  select id from ids where id is not null;
$function$;
revoke all on function public.e24_event_at(date,time) from public, anon, authenticated;
revoke all on function public.e24_person_player_ids(uuid) from public, anon, authenticated;

-- 4. Aktivstatus-Schutz: Ausnahme nur für den Wechselweg (sonst gleiche Logik wie PROD) ---
CREATE OR REPLACE FUNCTION public.protect_player_active_status()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'pg_catalog', 'public'
AS $function$
begin
  -- E24 Paket 2a: Der kontrollierte Wechselweg darf den Aktivstatus setzen.
  if new.active is distinct from old.active and public.e24_transfer_in_progress() then
    return new;
  end if;
  if new.active is distinct from old.active
     and not public.is_team_admin(old.team_id) then
    raise exception 'Nur ein Team-Admin darf den Aktivstatus eines Spielers ändern.'
      using errcode = '42501';
  end if;
  return new;
end;
$function$;

-- 5. Sperrzuordnung: kein Spieltag ohne offenen Zeitraum (sonst wortgleich DEV) -----
CREATE OR REPLACE FUNCTION public.e05_assign_player_suspensions(p_team_id uuid, p_player_id uuid, p_actor_id uuid)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public', 'auth'
AS $function$
declare
  v_suspension record;
  v_matchday_id uuid;
  v_match_date date;
  v_opponent text;
  v_used_matchdays uuid[] := '{}'::uuid[];
  v_changed integer := 0;
  v_old_values jsonb;
  v_new_values jsonb;
  v_manual_target_valid boolean;
  v_actor_name text;
  v_trigger_date date;
  v_has_open_membership boolean;
begin
  select nullif(btrim(pr.display_name), '')
    into v_actor_name
  from public.profiles pr
  where pr.id = p_actor_id;

  if not exists (select 1 from public.teams t where t.id = p_team_id) then
    raise exception using errcode = 'P0002', message = 'Team not found';
  end if;

  if exists (
    select 1
    from public.training_suspensions s
    join public.matchdays m on m.id = s.intended_matchday_id
    where s.team_id = p_team_id
      and s.player_id = p_player_id
      and s.status = 'open'
      and m.status = 'done'
  ) then
    raise exception using errcode = '23514',
      message = 'A completed assigned matchday must be processed before reassignment';
  end if;

  -- E24 Paket 2a: Ein Eintrag ohne offenen Zugehörigkeitszeitraum in dieser
  -- Mannschaft (z. B. nach Mannschaftswechsel) erhält keinen Spieltag zugeordnet.
  select exists (
    select 1 from public.player_team_memberships ptm
    where ptm.player_id = p_player_id
      and ptm.team_id = p_team_id
      and ptm.valid_to is null
  ) into v_has_open_membership;

  -- Reserve all still-valid manually selected targets before allocating
  -- automatic targets, regardless of the order in which suspensions are read.
  select coalesce(array_agg(s.intended_matchday_id), '{}'::uuid[])
    into v_used_matchdays
  from public.training_suspensions s
  join public.matchdays m on m.id = s.intended_matchday_id
  where s.team_id = p_team_id
    and s.player_id = p_player_id
    and s.status = 'open'
    and s.manual_target_locked is true
    and v_has_open_membership
    and m.team_id = p_team_id
    and m.season_id = s.season_id
    and m.status = 'planned'
    and m.match_date >= current_date
    and m.match_date > coalesce((select e.training_date_snapshot from public.training_behavior_events e where e.id=s.source_event_id), '-infinity'::date)
        and not exists (
      select 1
      from public.training_suspension_exceptions e
      where e.suspension_id = s.id
        and e.matchday_id = m.id
        and e.revoked_at is null
    );

  for v_suspension in
    select s.*
    from public.training_suspensions s
    where s.team_id = p_team_id
      and s.player_id = p_player_id
      and s.status = 'open'
    order by case s.suspension_type when 'yellow' then 0 else 1 end,
             s.created_at, s.id
    for update
  loop
    select e.training_date_snapshot into v_trigger_date
    from public.training_behavior_events e where e.id=v_suspension.source_event_id;
    if v_trigger_date is null then
      raise exception using errcode='23514', message='Suspension source event has no training date snapshot';
    end if;
    if v_suspension.manual_target_locked is true then
      select exists (
        select 1
        from public.matchdays m
        where m.id = v_suspension.intended_matchday_id
          and v_has_open_membership
          and m.team_id = p_team_id
          and m.season_id = v_suspension.season_id
          and m.status = 'planned'
          and m.match_date >= current_date
          and m.match_date > v_trigger_date
                    and not exists (
            select 1
            from public.training_suspension_exceptions e
            where e.suspension_id = v_suspension.id
              and e.matchday_id = m.id
              and e.revoked_at is null
          )
      ) into v_manual_target_valid;

      if v_manual_target_valid then
        -- Its target was pre-reserved above; do not overwrite it.
        continue;
      end if;

      v_old_values := jsonb_build_object(
        'intended_matchday_id', v_suspension.intended_matchday_id,
        'manual_target_locked', true
      );

      update public.training_suspensions
      set manual_target_locked = false
      where id = v_suspension.id;

      v_new_values := jsonb_build_object(
        'intended_matchday_id', v_suspension.intended_matchday_id,
        'manual_target_locked', false
      );

      insert into public.training_suspension_audit(
        suspension_id, action, old_values, new_values, reason,
        changed_by, changed_by_snapshot, changed_at
      ) values (
        v_suspension.id, 'target_changed', v_old_values, v_new_values,
        'Manuelle Zuordnung ist nicht mehr gültig; automatische Neuzuordnung freigegeben.',
        p_actor_id, v_actor_name, now()
      );

      v_suspension.manual_target_locked := false;
    end if;

    v_old_values := jsonb_build_object(
      'intended_matchday_id', v_suspension.intended_matchday_id,
      'intended_matchday_date_snapshot', v_suspension.intended_matchday_date_snapshot,
      'intended_matchday_opponent_snapshot', v_suspension.intended_matchday_opponent_snapshot,
      'manual_target_locked', v_suspension.manual_target_locked
    );

    v_matchday_id := null;
    v_match_date := null;
    v_opponent := null;

    select m.id, m.match_date, m.opponent
        into v_matchday_id, v_match_date, v_opponent
      from public.matchdays m
      where m.team_id = p_team_id
        and v_has_open_membership
        and m.season_id = v_suspension.season_id
        and m.status = 'planned'
        and m.match_date >= current_date
        and m.match_date > v_trigger_date
                and not (m.id = any(v_used_matchdays))
        and not exists (
          select 1
          from public.training_suspension_exceptions e
          where e.suspension_id = v_suspension.id
            and e.matchday_id = m.id
            and e.revoked_at is null
        )
      order by m.match_date, m.kickoff_time nulls last, m.created_at, m.id
      limit 1
      for update;

    if v_matchday_id is not null then
      v_used_matchdays := array_append(v_used_matchdays, v_matchday_id);
    end if;

    v_new_values := jsonb_build_object(
      'intended_matchday_id', v_matchday_id,
      'intended_matchday_date_snapshot', v_match_date,
      'intended_matchday_opponent_snapshot', v_opponent,
      'manual_target_locked', false
    );

    if v_old_values is distinct from v_new_values then
      update public.training_suspensions
      set intended_matchday_id = v_matchday_id,
          intended_matchday_date_snapshot = v_match_date,
          intended_matchday_opponent_snapshot = v_opponent,
          manual_target_locked = false
      where id = v_suspension.id;

      insert into public.training_suspension_audit(
        suspension_id, action, old_values, new_values, reason,
        changed_by, changed_by_snapshot, changed_at
      ) values (
        v_suspension.id, 'target_changed', v_old_values, v_new_values,
        'Automatische Zuordnung bzw. Neuzuordnung nach einer Spieltagsänderung.',
        p_actor_id, v_actor_name, now()
      );
      v_changed := v_changed + 1;
    end if;
  end loop;

  return v_changed;
end;
$function$;

-- 6. Schutzregeln -----------------------------------------------------------------
-- 6a. Ein durch Wechsel inaktiver Eintrag kann nur per Rückwechsel wieder aktiv
--     werden (E-08). Gibt es den Nachfolgeeintrag nicht mehr, ist „Wieder
--     aufnehmen“ normal möglich (T-08); dann beginnt ein neuer Zeitraum.
create function public.e24_after_player_activation()
returns trigger
language plpgsql
security definer
set search_path to 'pg_catalog', 'public'
as $function$
declare
  v_successor uuid;
begin
  if not (new.active is true and old.active is false) then
    return null;
  end if;
  if public.e24_transfer_in_progress() then
    return null;
  end if;
  if exists (select 1 from public.player_team_memberships m
              where m.player_id = new.id and m.valid_to is null) then
    return null;
  end if;
  if not exists (select 1 from public.player_team_memberships m
                  where m.player_id = new.id and m.end_reason = 'transfer_out') then
    return null;
  end if;
  select t.to_player_id into v_successor
    from public.player_team_transfers t
   where t.from_player_id = new.id
   order by t.transferred_at desc, t.id desc
   limit 1;
  if v_successor is not null and exists (select 1 from public.players p where p.id = v_successor) then
    raise exception 'Dieser Spieler ist in eine andere Mannschaft gewechselt. Er kann nur über einen Mannschaftswechsel zurückgeholt werden.'
      using errcode = '42501';
  end if;
  insert into public.player_team_memberships (player_id, team_id, valid_from, start_reason, created_by)
  values (new.id, new.team_id, greatest(now(), (select max(m.valid_to) from public.player_team_memberships m where m.player_id = new.id)), 'return', auth.uid());
  return null;
end;
$function$;
revoke all on function public.e24_after_player_activation() from public, anon, authenticated;

create trigger e24_players_after_activation
  after update of active on public.players
  for each row execute function public.e24_after_player_activation();

-- 6b. Keine Anwesenheit/Rückmeldung zu Terminen nach dem Wechsel (R-17, AK-20).
--     Greift nur, wenn der Termin in einer Lücke nach einem transfer_out-Ende liegt.
create function public.e24_guard_write_after_transfer()
returns trigger
language plpgsql
security definer
set search_path to 'pg_catalog', 'public'
as $function$
declare
  v_team uuid;
  v_at timestamptz;
begin
  if public.e24_transfer_in_progress() then
    return new;
  end if;
  if not exists (select 1 from public.player_team_memberships m
                  where m.player_id = new.player_id and m.end_reason = 'transfer_out') then
    return new;
  end if;
  if tg_table_name = 'matchday_attendance' then
    select md.team_id, public.e24_event_at(md.match_date, md.kickoff_time) into v_team, v_at
      from public.matchdays md where md.id = new.matchday_id;
  else
    select t.team_id, public.e24_event_at(t.training_date, t.start_time) into v_team, v_at
      from public.trainings t where t.id = new.training_id;
  end if;
  if v_at is null then
    return new;
  end if;
  if exists (select 1 from public.player_team_memberships m
              where m.player_id = new.player_id and m.team_id = v_team
                and m.end_reason = 'transfer_out' and m.valid_to <= v_at)
     and not exists (select 1 from public.player_team_memberships m
                      where m.player_id = new.player_id and m.team_id = v_team
                        and m.valid_from <= v_at and (m.valid_to is null or v_at < m.valid_to)) then
    raise exception 'Für Termine nach dem Mannschaftswechsel kann für diesen Spieler nichts mehr eingetragen werden.'
      using errcode = '42501';
  end if;
  return new;
end;
$function$;
revoke all on function public.e24_guard_write_after_transfer() from public, anon, authenticated;

create trigger e24_attendance_guard_after_transfer
  before insert or update on public.attendance
  for each row execute function public.e24_guard_write_after_transfer();
create trigger e24_training_responses_guard_after_transfer
  before insert or update on public.training_responses
  for each row execute function public.e24_guard_write_after_transfer();
create trigger e24_matchday_attendance_guard_after_transfer
  before insert or update on public.matchday_attendance
  for each row execute function public.e24_guard_write_after_transfer();

-- 7. Serverfunktionen --------------------------------------------------------------
-- 7a. Plan (intern): prüft alle Regeln und ermittelt die Folgen je Spieler.
--     Bricht bei fehlender Berechtigung ab, damit nichts über fremde Vereine sichtbar wird.
create function public.e24_transfer_plan(p_player_ids uuid[], p_target_team_id uuid, p_at timestamptz)
returns jsonb
language plpgsql
stable
security definer
set search_path to 'pg_catalog', 'public'
as $function$
declare
  v_target record;
  v_errors text[] := '{}';
  v_players jsonb := '[]'::jsonb;
  v_pid uuid;
  v_p record;
  v_errs text[];
  v_kind text;
  v_return_row uuid;
  v_info jsonb;
  v_valid boolean := true;
begin
  if auth.uid() is null then
    raise exception 'Anmeldung erforderlich.' using errcode = '42501';
  end if;
  select t.id, t.name, t.club_id, t.active into v_target from public.teams t where t.id = p_target_team_id;
  if not found or v_target.club_id is null or not public.can_manage_club_context(v_target.club_id) then
    raise exception 'Keine Berechtigung für diesen Mannschaftswechsel.' using errcode = '42501';
  end if;
  if v_target.active is not true then
    v_errors := array_append(v_errors, 'target_inactive');
  end if;
  if p_player_ids is null or cardinality(p_player_ids) = 0 then
    v_errors := array_append(v_errors, 'no_players');
  elsif array_position(p_player_ids, null) is not null then
    v_errors := array_append(v_errors, 'invalid_player');
  elsif (select count(distinct x) from unnest(p_player_ids) x) <> cardinality(p_player_ids) then
    v_errors := array_append(v_errors, 'duplicate_player');
  end if;

  if p_player_ids is not null then
    foreach v_pid in array p_player_ids loop
      continue when v_pid is null;
      v_errs := '{}';
      v_kind := null;
      v_return_row := null;
      select p.id, p.team_id, p.active, t.name as team_name, t.club_id,
             coalesce(nullif(btrim(concat_ws(' ', p.first_name, p.last_name)), ''), nullif(btrim(p.name), ''), 'Spieler ohne Namen') as display_name
        into v_p
        from public.players p join public.teams t on t.id = p.team_id
       where p.id = v_pid;
      if not found or v_p.club_id is distinct from v_target.club_id then
        -- fremde oder unbekannte Spieler: keine Details zurückgeben
        v_players := v_players || jsonb_build_object('player_id', v_pid, 'errors', jsonb_build_array('not_found'));
        v_valid := false;
        continue;
      end if;
      if v_p.team_id = v_target.id then v_errs := array_append(v_errs, 'same_team'); end if;
      if v_p.active is not true then v_errs := array_append(v_errs, 'player_inactive'); end if;
      if not exists (select 1 from public.player_team_memberships m
                      where m.player_id = v_p.id and m.valid_to is null and m.valid_from < p_at) then
        v_errs := array_append(v_errs, 'no_open_membership');
      end if;
      if exists (select 1 from public.training_suspensions s join public.matchdays md on md.id = s.intended_matchday_id
                  where s.team_id = v_p.team_id and s.player_id = v_p.id and s.status = 'open' and md.status = 'done') then
        v_errs := array_append(v_errs, 'suspension_matchday_not_processed');
      end if;
      select p2.id into v_return_row
        from public.players p2
       where p2.team_id = v_target.id
         and p2.id in (select public.e24_person_player_ids(v_p.id))
       limit 1;
      if v_return_row is not null then
        v_kind := 'return';
        if exists (select 1 from public.players p3 where p3.id = v_return_row and p3.active)
           or exists (select 1 from public.player_team_memberships m
                       where m.player_id = v_return_row and (m.valid_to is null or m.valid_to > p_at)) then
          v_errs := array_append(v_errs, 'return_row_inconsistent');
        end if;
      else
        v_kind := 'transfer';
      end if;

      v_info := jsonb_build_object(
        'player_id', v_p.id,
        'player_name', v_p.display_name,
        'from_team_id', v_p.team_id,
        'from_team_name', v_p.team_name,
        'kind', v_kind,
        'return_player_id', v_return_row,
        'training_responses_to_no', (select count(*) from public.training_responses r join public.trainings t on t.id = r.training_id
            where r.player_id = v_p.id and t.team_id = v_p.team_id and r.status = 'yes'
              and public.e24_event_at(t.training_date, t.start_time) >= p_at),
        'matchday_responses_to_no', (select count(*) from public.matchday_attendance a join public.matchdays md on md.id = a.matchday_id
            where a.player_id = v_p.id and md.team_id = v_p.team_id and a.present is true
              and public.e24_event_at(md.match_date, md.kickoff_time) >= p_at),
        'nominations_removed', (select count(*) from public.matchday_players mp join public.matchdays md on md.id = mp.matchday_id
            where mp.player_id = v_p.id and md.team_id = v_p.team_id
              and public.e24_event_at(md.match_date, md.kickoff_time) >= p_at),
        'training_assignments_removed', (select count(*) from public.training_players tp join public.trainings t on t.id = tp.training_id
            where tp.player_id = v_p.id and t.team_id = v_p.team_id
              and public.e24_event_at(t.training_date, t.start_time) >= p_at),
        'reminders_ended', (select count(*) from public.matchday_nomination_reminders r
            where r.player_id = v_p.id and r.team_id = v_p.team_id
              and (r.status = 'pending'
                   or (r.status = 'fulfilled' and exists (select 1 from public.matchdays md where md.id = r.fulfilled_matchday_id
                        and public.e24_event_at(md.match_date, md.kickoff_time) >= p_at)))),
        'open_suspension', exists (select 1 from public.training_suspensions s
            where s.player_id = v_p.id and s.team_id = v_p.team_id and s.status = 'open'),
        'positions_taken', (select count(*) from public.player_positions pp
            join public.positions pa on pa.id = pp.position_id
            join public.positions pb on pb.team_id = v_target.id and pb.name = pa.name
            where pp.player_id = v_p.id),
        'positions_dropped', (select count(*) from public.player_positions pp
            join public.positions pa on pa.id = pp.position_id
            where pp.player_id = v_p.id
              and not exists (select 1 from public.positions pb where pb.team_id = v_target.id and pb.name = pa.name)),
        'errors', to_jsonb(v_errs)
      );
      if cardinality(v_errs) > 0 then v_valid := false; end if;
      v_players := v_players || v_info;
    end loop;
  end if;

  if cardinality(v_errors) > 0 then v_valid := false; end if;
  return jsonb_build_object(
    'target_team_id', v_target.id,
    'target_team_name', v_target.name,
    'at', p_at,
    'is_valid', v_valid,
    'errors', to_jsonb(v_errors),
    'players', v_players
  );
end;
$function$;
revoke all on function public.e24_transfer_plan(uuid[],uuid,timestamptz) from public, anon, authenticated;

-- 7b. Vorschau (nur lesen, AK-11)
create function public.e24_preview_transfer(p_player_ids uuid[], p_target_team_id uuid)
returns jsonb
language sql
stable
security definer
set search_path to 'pg_catalog', 'public'
as $function$
  select public.e24_transfer_plan(p_player_ids, p_target_team_id, now());
$function$;
revoke all on function public.e24_preview_transfer(uuid[],uuid) from public, anon;
grant execute on function public.e24_preview_transfer(uuid[],uuid) to authenticated;

-- 7c. Wechsel (einzeln oder gesammelt; alle oder keiner, R-09)
create function public.e24_transfer_players(p_player_ids uuid[], p_target_team_id uuid)
returns jsonb
language plpgsql
security definer
set search_path to 'pg_catalog', 'public'
as $function$
declare
  v_now timestamptz := now();
  v_actor uuid := auth.uid();
  v_actor_name text;
  v_batch uuid := gen_random_uuid();
  v_plan jsonb;
  v_item jsonb;
  v_target record;
  v_from record;
  v_to uuid;
  v_kind text;
  v_n_resp integer; v_n_md integer; v_n_tp integer; v_n_mp integer; v_n_rem integer;
  v_n_pos integer; v_n_pos_dropped integer; v_open_susp boolean;
  v_rem record;
  v_result jsonb := '[]'::jsonb;
  v_effects jsonb;
begin
  -- Sperren in fester Reihenfolge gegen gleichzeitige Wechsel derselben Spieler
  perform 1 from public.players p where p.id = any(p_player_ids) order by p.id for update;
  perform 1 from public.teams t where t.id = p_target_team_id for share;

  v_plan := public.e24_transfer_plan(p_player_ids, p_target_team_id, v_now);
  if (v_plan ->> 'is_valid')::boolean is not true then
    raise exception 'Der Mannschaftswechsel ist nicht möglich. Es wurde kein Spieler gewechselt.'
      using errcode = '23514', detail = v_plan::text;
  end if;

  select t.id, t.name, t.club_id into v_target from public.teams t where t.id = p_target_team_id;
  select nullif(btrim(pr.display_name), '') into v_actor_name from public.profiles pr where pr.id = v_actor;

  insert into public.e24_transfer_tx(txid) values (txid_current()) on conflict (txid) do nothing;

  for v_item in select x from jsonb_array_elements(v_plan -> 'players') x order by (x ->> 'player_id') loop
    select p.*, t.name as team_name into v_from
      from public.players p join public.teams t on t.id = p.team_id
     where p.id = (v_item ->> 'player_id')::uuid;
    v_kind := v_item ->> 'kind';

    -- Folgen in der bisherigen Mannschaft für kommende Termine (R-05)
    update public.training_responses r set status = 'no'
      from public.trainings t
     where t.id = r.training_id and r.player_id = v_from.id and t.team_id = v_from.team_id
       and r.status = 'yes' and public.e24_event_at(t.training_date, t.start_time) >= v_now;
    get diagnostics v_n_resp = row_count;

    update public.matchday_attendance a set present = false
      from public.matchdays md
     where md.id = a.matchday_id and a.player_id = v_from.id and md.team_id = v_from.team_id
       and a.present is true and public.e24_event_at(md.match_date, md.kickoff_time) >= v_now;
    get diagnostics v_n_md = row_count;

    delete from public.training_players tp
     using public.trainings t
     where t.id = tp.training_id and tp.player_id = v_from.id and t.team_id = v_from.team_id
       and public.e24_event_at(t.training_date, t.start_time) >= v_now;
    get diagnostics v_n_tp = row_count;

    -- Entfernen kann erfüllte Vormerkungen automatisch wieder öffnen (E23); sie werden danach beendet.
    delete from public.matchday_players mp
     using public.matchdays md
     where md.id = mp.matchday_id and mp.player_id = v_from.id and md.team_id = v_from.team_id
       and public.e24_event_at(md.match_date, md.kickoff_time) >= v_now;
    get diagnostics v_n_mp = row_count;

    v_n_rem := 0;
    for v_rem in
      select r.* from public.matchday_nomination_reminders r
       where r.player_id = v_from.id and r.team_id = v_from.team_id and r.status = 'pending'
       for update
    loop
      update public.matchday_nomination_reminders
         set status = 'cancelled', cancelled_at = v_now, cancelled_by = v_actor,
             cancelled_by_snapshot = v_actor_name, cancel_reason = 'Durch Mannschaftswechsel beendet'
       where id = v_rem.id;
      insert into public.matchday_nomination_reminder_audit(reminder_id, action, old_values, new_values, reason, changed_by, changed_by_snapshot, changed_at)
      values (v_rem.id, 'cancelled', jsonb_build_object('status', 'pending'),
              jsonb_build_object('status', 'cancelled', 'cancel_reason', 'Durch Mannschaftswechsel beendet'),
              'Durch Mannschaftswechsel beendet', v_actor, v_actor_name, v_now);
      v_n_rem := v_n_rem + 1;
    end loop;

    -- Bisheriger Eintrag: Zeitraum schließen, inaktiv setzen
    update public.player_team_memberships
       set valid_to = v_now, end_reason = 'transfer_out'
     where player_id = v_from.id and valid_to is null;
    update public.players set active = false where id = v_from.id;

    -- Offene Sperren bleiben offen; Spieltagszuordnung wird über den E05-Weg gelöst (V9)
    v_open_susp := exists (select 1 from public.training_suspensions s
                            where s.player_id = v_from.id and s.team_id = v_from.team_id and s.status = 'open');
    if v_open_susp then
      perform public.e05_assign_player_suspensions(v_from.team_id, v_from.id, v_actor);
    end if;

    -- Zieleintrag
    if v_kind = 'return' then
      v_to := (v_item ->> 'return_player_id')::uuid;
      update public.players
         set active = true,
             name = v_from.name, first_name = v_from.first_name, last_name = v_from.last_name,
             birth_year = v_from.birth_year, preferred_foot = v_from.preferred_foot, level = v_from.level,
             photo_data = coalesce(v_from.photo_data, photo_data)
       where id = v_to;
      insert into public.player_team_memberships(player_id, team_id, valid_from, start_reason, created_by)
      values (v_to, v_target.id, v_now, 'return', v_actor);
    else
      insert into public.players(team_id, name, first_name, last_name, birth_year, preferred_foot, level, active, created_at, photo_data)
      values (v_target.id, v_from.name, v_from.first_name, v_from.last_name, v_from.birth_year, v_from.preferred_foot,
              v_from.level, true, v_now, v_from.photo_data)
      returning id into v_to;
      update public.player_team_memberships
         set start_reason = 'transfer_in', created_by = v_actor
       where player_id = v_to and valid_to is null;
    end if;
    if v_from.photo_data is not null then
      update public.players set photo_data = null where id = v_from.id;
    end if;

    -- Positionen mit gleichem Namen
    insert into public.player_positions(player_id, position_id)
    select v_to, pb.id
      from public.player_positions pp
      join public.positions pa on pa.id = pp.position_id
      join public.positions pb on pb.team_id = v_target.id and pb.name = pa.name
     where pp.player_id = v_from.id
    on conflict do nothing;
    get diagnostics v_n_pos = row_count;
    v_n_pos_dropped := (v_item ->> 'positions_dropped')::integer;

    v_effects := jsonb_build_object(
      'training_responses_to_no', v_n_resp, 'matchday_responses_to_no', v_n_md,
      'training_assignments_removed', v_n_tp, 'nominations_removed', v_n_mp,
      'reminders_ended', v_n_rem, 'open_suspension', v_open_susp,
      'positions_taken', v_n_pos, 'positions_dropped', v_n_pos_dropped);

    insert into public.player_team_transfers(batch_id, club_id, kind, from_player_id, from_team_id, from_team_name,
      to_player_id, to_team_id, to_team_name, player_name, transferred_at, transferred_by, effects)
    values (v_batch, v_target.club_id, v_kind, v_from.id, v_from.team_id, v_from.team_name,
      v_to, v_target.id, v_target.name, v_item ->> 'player_name', v_now, v_actor, v_effects);

    v_result := v_result || jsonb_build_object('from_player_id', v_from.id, 'to_player_id', v_to, 'kind', v_kind, 'effects', v_effects);
  end loop;

  delete from public.e24_transfer_tx where txid = txid_current();

  return jsonb_build_object('batch_id', v_batch, 'transferred_at', v_now,
    'target_team_id', v_target.id, 'target_team_name', v_target.name, 'players', v_result);
end;
$function$;
revoke all on function public.e24_transfer_players(uuid[],uuid) from public, anon;
grant execute on function public.e24_transfer_players(uuid[],uuid) to authenticated;

-- 7d. Sperrhinweis für die neue Mannschaft (E-02): nur ja/nein
create function public.e24_previous_team_open_suspension(p_player_id uuid)
returns boolean
language plpgsql
stable
security definer
set search_path to 'pg_catalog', 'public'
as $function$
declare
  v_team uuid;
begin
  select p.team_id into v_team from public.players p where p.id = p_player_id;
  if v_team is null or auth.uid() is null
     or not (public.is_team_member(v_team) or public.has_selected_team_context(v_team)) then
    raise exception 'Keine Berechtigung.' using errcode = '42501';
  end if;
  return exists (
    select 1 from public.training_suspensions s
     where s.status = 'open'
       and s.team_id <> v_team
       and s.player_id in (select x from public.e24_person_player_ids(p_player_id) x where x <> p_player_id)
  );
end;
$function$;
revoke all on function public.e24_previous_team_open_suspension(uuid) from public, anon;
grant execute on function public.e24_previous_team_open_suspension(uuid) to authenticated;

revoke all on function public.e24_transfers_reject_mutation() from public, anon, authenticated;

-- 8. Postflight ------------------------------------------------------------------
do $postflight$
begin
  if exists (select 1 from pg_constraint where conrelid='public.player_team_memberships'::regclass and conname='ptm_paket1_initial_open') then
    raise exception 'E24 2a Postflight: Paket-1-Regel noch vorhanden';
  end if;
  if (select count(*) from public.player_team_memberships) <> (select count(*) from public.players)
     or exists (select 1 from public.player_team_memberships where start_reason <> 'initial' or valid_to is not null) then
    raise exception 'E24 2a Postflight: Zeiträume verändert';
  end if;
  if exists (select 1 from public.player_team_transfers) then
    raise exception 'E24 2a Postflight: Protokoll nicht leer';
  end if;
  if md5(pg_get_functiondef('public.protect_player_active_status()'::regprocedure)) = 'f6ae30d5f496a1fb50b7582963d05f01'
     or md5(pg_get_functiondef('public.e05_assign_player_suspensions(uuid,uuid,uuid)'::regprocedure)) = '33a6bf56b47a10858b9bae7e0cc1d08a' then
    raise exception 'E24 2a Postflight: Funktionsanpassungen fehlen';
  end if;
end;
$postflight$;

commit;
