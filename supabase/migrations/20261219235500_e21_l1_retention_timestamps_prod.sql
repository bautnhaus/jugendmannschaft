-- PROD-Fassung von 20261219235000_e21_l1_retention_timestamps_dev.sql (Ziel: Supabase PROD qdugtpzgefpswnnqbusd).
-- Rumpf ab Zeile 3 identisch mit der DEV-Datei (siehe docs/prod-release/E21_L1_PROD_RELEASE_PLAN_2026-12-19.md).
-- E21 / D07 – Paket L1: Zeitstempel für die Löschfristen (ENTWURF)
-- Löscht nichts. Legt nur fest, ab wann Fristen laufen.
--
--  1. e21_private.player_retention: je Spieler
--       deactivated_at   – „inaktiv seit“ (Entscheidung T03: Deaktivieren = Ausscheiden)
--       notes_updated_at – letzte Änderung der Spielernotiz (D07: 12 Monate)
--     Ein Mannschaftswechsel (E24) setzt kein Datum (D07 Zusatzregel 9).
--  2. e21_private.account_access_end: je Konto „ohne Berechtigung seit“
--     (D07: Konto 30 Tage nach Ende der letzten Berechtigung).
--  3. Startwerte: Bereits inaktive Spieler, vorhandene Notizen und Konten ohne
--     Berechtigung erhalten das Einführungsdatum (Frist beginnt eher später).
--
-- Warum eigene Tabellen statt neuer Spalten in public.players?
--  - Nutzer dürfen players per API ändern; die privaten Tabellen kann nur das
--    System schreiben. Fristdaten lassen sich so nicht manipulieren.
--  - Kein Eingriff in players: updated_at, Sicherung und Wiederherstellung
--    bleiben unverändert.
--
-- Berechtigung = mindestens eine Zeile in club_members, club_member_roles,
-- team_members, team_member_roles oder global_user_roles.

begin;

-- 0. Vorprüfung -------------------------------------------------------------------
do $pre$
begin
  if to_regnamespace('e21_private') is not null then
    raise exception 'E21 L1 Vorprüfung: Schema e21_private existiert bereits (L1 schon ausgeführt?)';
  end if;
  if to_regclass('public.players') is null
     or to_regclass('public.player_team_memberships') is null
     or to_regclass('public.club_members') is null
     or to_regclass('public.club_member_roles') is null
     or to_regclass('public.team_members') is null
     or to_regclass('public.team_member_roles') is null
     or to_regclass('public.global_user_roles') is null
     or to_regclass('auth.users') is null then
    raise exception 'E21 L1 Vorprüfung: erwartete Tabelle fehlt';
  end if;
  if to_regprocedure('public.e24_transfer_in_progress()') is null then
    raise exception 'E21 L1 Vorprüfung: public.e24_transfer_in_progress() fehlt (E24 Paket 2a nötig)';
  end if;
  if exists (select 1 from (values ('club_members'),('club_member_roles'),('team_members'),('team_member_roles'),('global_user_roles')) v(t)
              where not exists (select 1 from information_schema.columns c
                                 where c.table_schema = 'public' and c.table_name = v.t and c.column_name = 'user_id')) then
    raise exception 'E21 L1 Vorprüfung: Spalte user_id fehlt in einer Berechtigungstabelle';
  end if;
end
$pre$;

-- 1. Schema und Tabellen ----------------------------------------------------------
create schema e21_private;
revoke all on schema e21_private from public, anon, authenticated;

create table e21_private.player_retention (
  player_id        uuid primary key references public.players(id) on delete cascade,
  deactivated_at   timestamptz,
  notes_updated_at timestamptz
);
comment on table e21_private.player_retention is
  'E21/D07: Fristbeginn je Spieler. deactivated_at = inaktiv seit (nicht bei Mannschaftswechsel); notes_updated_at = letzte Notizänderung. Nur das System schreibt.';

create table e21_private.account_access_end (
  user_id         uuid primary key references auth.users(id) on delete cascade,
  access_ended_at timestamptz not null
);
comment on table e21_private.account_access_end is
  'E21/D07: Konto hat seit access_ended_at keine Berechtigung mehr. Zeile entfällt, sobald wieder eine Berechtigung besteht.';

revoke all on all tables in schema e21_private from public, anon, authenticated;

-- 2. Spieler: Deaktivierung und Notiz --------------------------------------------
create function e21_private.track_player_retention()
returns trigger
language plpgsql
security definer
set search_path to 'pg_catalog', 'public'
as $function$
declare
  v_has_note boolean := coalesce(btrim(new.notes), '') <> '';
  v_note_changed boolean;
begin
  if tg_op = 'INSERT' then
    if new.active is false and not public.e24_transfer_in_progress() then
      insert into e21_private.player_retention(player_id, deactivated_at) values (new.id, now())
      on conflict (player_id) do update set deactivated_at = excluded.deactivated_at;
    end if;
    if v_has_note then
      insert into e21_private.player_retention(player_id, notes_updated_at) values (new.id, now())
      on conflict (player_id) do update set notes_updated_at = excluded.notes_updated_at;
    end if;
    return null;
  end if;

  -- UPDATE
  if new.active is distinct from old.active then
    if new.active is false then
      if not public.e24_transfer_in_progress() then
        insert into e21_private.player_retention(player_id, deactivated_at) values (new.id, now())
        on conflict (player_id) do update set deactivated_at = excluded.deactivated_at;
      end if;
    else
      update e21_private.player_retention set deactivated_at = null where player_id = new.id;
    end if;
  end if;

  v_note_changed := coalesce(new.notes, '') is distinct from coalesce(old.notes, '');
  if v_note_changed then
    if v_has_note then
      insert into e21_private.player_retention(player_id, notes_updated_at) values (new.id, now())
      on conflict (player_id) do update set notes_updated_at = excluded.notes_updated_at;
    else
      update e21_private.player_retention set notes_updated_at = null where player_id = new.id;
    end if;
  end if;

  -- leere Zeilen nicht aufbewahren
  delete from e21_private.player_retention
   where player_id = new.id and deactivated_at is null and notes_updated_at is null;
  return null;
end;
$function$;
revoke all on function e21_private.track_player_retention() from public, anon, authenticated;

create trigger e21_players_track_retention
  after insert or update of active, notes on public.players
  for each row execute function e21_private.track_player_retention();

-- 3. Konten: Ende der letzten Berechtigung ---------------------------------------
create function e21_private.has_any_access(p_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path to 'pg_catalog', 'public'
as $function$
  select exists (select 1 from public.club_members       where user_id = p_user_id)
      or exists (select 1 from public.club_member_roles  where user_id = p_user_id)
      or exists (select 1 from public.team_members       where user_id = p_user_id)
      or exists (select 1 from public.team_member_roles  where user_id = p_user_id)
      or exists (select 1 from public.global_user_roles  where user_id = p_user_id);
$function$;
revoke all on function e21_private.has_any_access(uuid) from public, anon, authenticated;

create function e21_private.track_access_end()
returns trigger
language plpgsql
security definer
set search_path to 'pg_catalog', 'public'
as $function$
declare
  v_user uuid;
begin
  foreach v_user in array array[
      case when tg_op in ('UPDATE', 'DELETE') then old.user_id end,
      case when tg_op in ('INSERT', 'UPDATE') then new.user_id end]
  loop
    continue when v_user is null;
    if e21_private.has_any_access(v_user) then
      delete from e21_private.account_access_end where user_id = v_user;
    elsif exists (select 1 from auth.users u where u.id = v_user) then
      insert into e21_private.account_access_end(user_id, access_ended_at) values (v_user, now())
      on conflict (user_id) do nothing;   -- frühestes Datum bleibt
    end if;
  end loop;
  return null;
end;
$function$;
revoke all on function e21_private.track_access_end() from public, anon, authenticated;

create trigger e21_club_members_track_access       after insert or delete or update of user_id on public.club_members       for each row execute function e21_private.track_access_end();
create trigger e21_club_member_roles_track_access  after insert or delete or update of user_id on public.club_member_roles  for each row execute function e21_private.track_access_end();
create trigger e21_team_members_track_access       after insert or delete or update of user_id on public.team_members       for each row execute function e21_private.track_access_end();
create trigger e21_team_member_roles_track_access  after insert or delete or update of user_id on public.team_member_roles  for each row execute function e21_private.track_access_end();
create trigger e21_global_user_roles_track_access  after insert or delete or update of user_id on public.global_user_roles  for each row execute function e21_private.track_access_end();

-- 4. Startwerte (Einführungsdatum) -----------------------------------------------
-- Inaktiv durch Mannschaftswechsel = Zeitraum mit end_reason 'transfer_out' und kein offener Zeitraum.
insert into e21_private.player_retention(player_id, deactivated_at, notes_updated_at)
select p.id,
       case when p.active is false
             and not (exists (select 1 from public.player_team_memberships m where m.player_id = p.id and m.end_reason = 'transfer_out')
                      and not exists (select 1 from public.player_team_memberships m where m.player_id = p.id and m.valid_to is null))
            then now() end,
       case when coalesce(btrim(p.notes), '') <> '' then now() end
  from public.players p
 where p.active is false or coalesce(btrim(p.notes), '') <> '';
delete from e21_private.player_retention where deactivated_at is null and notes_updated_at is null;

insert into e21_private.account_access_end(user_id, access_ended_at)
select u.id, now() from auth.users u where not e21_private.has_any_access(u.id);

commit;
