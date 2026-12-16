-- E22 – Paket P4: Benachrichtigungen für Spieler, Mitglieder, Rollen und Mannschaftswechsel (DEV)
-- Prepared: 2026-12-16
-- Target: Supabase DEV only (pzazqvvoruqnqhcorbwx), Ausführung über apply_migration.
-- Voraussetzung: E22 P1–P3 sind ausgeführt; E24 (player_team_transfers) ist vorhanden.
-- Spezifikation: docs/E22_BENACHRICHTIGUNGEN_SPEZIFIKATION.md (Ereignisse 7, 8, 9, 16; R1–R3, R6, R7; AK-20 bis AK-23)
-- Technisches Konzept: docs/E22_TECHNISCHES_KONZEPT.md (Abschnitte 4, 4a, Paket P4)
-- Rollback: supabase/rollback/20261216140000_e22_p4_players_members_roles_transfers_dev_rollback.sql
--
-- Inhalt:
--   1. Spieler (7): players INSERT (aktiv) → aufgenommen; active false→true → aufgenommen;
--      active true→false → ausgeschieden. Löschen erzeugt nichts. Während eines E24-Wechsels stumm (AK-23).
--   2. Neues Mitglied (8): team_members INSERT, verzögert (Name und Rollen sind dann vollständig).
--      Empfänger: Team-Verantwortliche ohne das neue Mitglied und ohne die einladende Person (R1).
--   3. Eigene Rolle (9): team_member_roles und club_member_roles INSERT/DELETE, verzögert.
--      Empfänger: nur die betroffene Person. team_id bleibt leer, damit die Meldung auch nach dem
--      Entzug der letzten Rolle sichtbar bleibt; die Mannschaft steht in params.
--      Bekannte Grenze: Rolle im selben Vorgang vergeben und wieder entzogen ergibt eine Meldung "entzogen"
--      (kommt in der App nicht vor; vergeben in einem Vorgang, entziehen in einem anderen).
--   4. Mannschaftswechsel (16): player_team_transfers INSERT, mit force (übergeht nur R6).
--      Eine Sammelmeldung je Wechselvorgang und Mannschaft (abgebend und aufnehmend getrennt).
-- Schutz beim Löschen: Existiert Empfänger oder Mannschaft nicht mehr (Löschung per Kaskade),
-- wird nichts erzeugt, damit das Löschen nicht scheitert.
-- Bestehende Tabellen, Daten und Trigger bleiben unverändert.

begin;

do $preflight$
begin
  if to_regprocedure('e22_private.notify(text,uuid,uuid,text,uuid,text,jsonb,uuid[],boolean)') is null
     or to_regprocedure('e22_private.on_squad_change()') is null then
    raise exception 'E22 P4: P1–P3 fehlen';
  end if;
  if to_regclass('public.players') is null
     or to_regclass('public.team_members') is null
     or to_regclass('public.team_member_roles') is null
     or to_regclass('public.club_members') is null
     or to_regclass('public.club_member_roles') is null
     or to_regclass('public.player_team_transfers') is null then
    raise exception 'E22 P4: required base tables missing';
  end if;
  if to_regprocedure('e22_private.on_player_change()') is not null
     or to_regprocedure('e22_private.on_member_joined()') is not null
     or to_regprocedure('e22_private.on_team_role_change()') is not null
     or to_regprocedure('e22_private.on_club_role_change()') is not null
     or to_regprocedure('e22_private.on_player_transfer()') is not null
     or exists (select 1 from pg_trigger
                where tgname in ('e22_players_notify','e22_team_members_notify','e22_team_roles_notify',
                                 'e22_club_roles_notify','e22_transfers_notify')
                  and not tgisinternal) then
    raise exception 'E22 P4: one or more target objects already exist; manual reconciliation required';
  end if;
end;
$preflight$;

-- 1. Spieler (Ereignis 7) -----------------------------------------------------------
create function e22_private.on_player_change()
returns trigger
language plpgsql
security definer
set search_path = pg_catalog, public
as $function$
declare
  v_event text;
  v_club uuid;
begin
  if tg_op = 'INSERT' then
    if not new.active then
      return null;
    end if;
    v_event := 'player_joined';
  elsif new.active and not old.active then
    v_event := 'player_joined';
  elsif old.active and not new.active then
    v_event := 'player_left';
  else
    return null;
  end if;

  select t.club_id into v_club from public.teams t where t.id = new.team_id;
  if not found then
    return null;
  end if;
  perform e22_private.notify(
    v_event, v_club, new.team_id, 'player', new.id,
    'player:' || new.id,
    jsonb_build_object(
      'player_name', nullif(btrim(new.name), ''),
      'reactivated', (tg_op = 'UPDATE' and v_event = 'player_joined')),
    e22_private.team_recipients(new.team_id));
  return null;
end;
$function$;

revoke all on function e22_private.on_player_change() from public, anon, authenticated;

create trigger e22_players_notify
after insert or update of active on public.players
for each row
execute function e22_private.on_player_change();

-- 2. Neues Mitglied (Ereignis 8) ----------------------------------------------------
create function e22_private.on_member_joined()
returns trigger
language plpgsql
security definer
set search_path = pg_catalog, public
as $function$
declare
  v_club uuid;
  v_name text;
  v_roles jsonb;
begin
  -- Verzögert: nur, wenn Mitgliedschaft, Person und Mannschaft am Ende noch bestehen
  if not exists (select 1 from public.team_members m where m.team_id = new.team_id and m.user_id = new.user_id)
     or not exists (select 1 from auth.users u where u.id = new.user_id) then
    return null;
  end if;
  select t.club_id into v_club from public.teams t where t.id = new.team_id;
  if not found then
    return null;
  end if;

  select nullif(btrim(p.display_name), '') into v_name from public.profiles p where p.id = new.user_id;
  select coalesce(jsonb_agg(r.role order by r.role), '[]'::jsonb) into v_roles
  from public.team_member_roles r where r.team_id = new.team_id and r.user_id = new.user_id;

  perform e22_private.notify(
    'member_joined', v_club, new.team_id, 'member', new.user_id,
    'member_joined:' || new.team_id || ':' || new.user_id,
    jsonb_build_object('member_name', v_name, 'roles', v_roles),
    array_remove(e22_private.team_recipients(new.team_id), new.user_id));
  return null;
end;
$function$;

revoke all on function e22_private.on_member_joined() from public, anon, authenticated;

create constraint trigger e22_team_members_notify
after insert on public.team_members
deferrable initially deferred
for each row
execute function e22_private.on_member_joined();

-- 3a. Eigene Rolle in der Mannschaft (Ereignis 9) -----------------------------------
create function e22_private.on_team_role_change()
returns trigger
language plpgsql
security definer
set search_path = pg_catalog, public
as $function$
declare
  v_user uuid := coalesce(new.user_id, old.user_id);
  v_team uuid := coalesce(new.team_id, old.team_id);
  v_role text := coalesce(new.role, old.role);
  v_action text := case when tg_op = 'INSERT' then 'added' else 'removed' end;
  v_now_exists boolean;
  v_club uuid;
  v_team_name text;
begin
  -- Verzögert: Endstand prüfen (hinzugefügt und wieder entfernt bzw. umgekehrt → nichts)
  select exists (select 1 from public.team_member_roles r
                 where r.team_id = v_team and r.user_id = v_user and r.role = v_role)
    into v_now_exists;
  if (tg_op = 'INSERT') <> v_now_exists then
    return null;
  end if;
  if not exists (select 1 from auth.users u where u.id = v_user) then
    return null;
  end if;
  select t.club_id, t.name into v_club, v_team_name from public.teams t where t.id = v_team;
  if not found then
    return null;   -- Mannschaft gelöscht
  end if;

  perform e22_private.notify(
    'role_changed', v_club, null, 'role', v_team,
    'role_changed:team:' || v_team || ':' || v_user,
    jsonb_build_object(
      'scope', 'team',
      'team_id', v_team,
      'team_name', v_team_name,
      'ids', jsonb_build_array(jsonb_build_object('role', v_role, 'action', v_action))),
    array[v_user]);
  return null;
end;
$function$;

revoke all on function e22_private.on_team_role_change() from public, anon, authenticated;

create constraint trigger e22_team_roles_notify
after insert or delete on public.team_member_roles
deferrable initially deferred
for each row
execute function e22_private.on_team_role_change();

-- 3b. Eigene Rolle im Verein (Ereignis 9) -------------------------------------------
create function e22_private.on_club_role_change()
returns trigger
language plpgsql
security definer
set search_path = pg_catalog, public
as $function$
declare
  v_user uuid := coalesce(new.user_id, old.user_id);
  v_role text := coalesce(new.role, old.role);
  v_action text := case when tg_op = 'INSERT' then 'added' else 'removed' end;
  v_now_exists boolean;
  v_club uuid;
begin
  select exists (select 1 from public.club_member_roles r where r.user_id = v_user and r.role = v_role)
    into v_now_exists;
  if (tg_op = 'INSERT') <> v_now_exists then
    return null;
  end if;
  if not exists (select 1 from auth.users u where u.id = v_user) then
    return null;
  end if;
  select m.club_id into v_club from public.club_members m where m.user_id = v_user;

  perform e22_private.notify(
    'role_changed', v_club, null, 'role', v_club,
    'role_changed:club:' || v_user,
    jsonb_build_object(
      'scope', 'club',
      'ids', jsonb_build_array(jsonb_build_object('role', v_role, 'action', v_action))),
    array[v_user]);
  return null;
end;
$function$;

revoke all on function e22_private.on_club_role_change() from public, anon, authenticated;

create constraint trigger e22_club_roles_notify
after insert or delete on public.club_member_roles
deferrable initially deferred
for each row
execute function e22_private.on_club_role_change();

-- 4. Mannschaftswechsel (Ereignis 16) -----------------------------------------------
create function e22_private.on_player_transfer()
returns trigger
language plpgsql
security definer
set search_path = pg_catalog, public
as $function$
declare
  v_params jsonb;
begin
  -- Abgebende Mannschaft: alle Abgänge dieses Vorgangs aus dieser Mannschaft
  if new.from_team_id is not null and exists (select 1 from public.teams t where t.id = new.from_team_id) then
    select jsonb_build_object(
             'direction', 'out',
             'batch_id', new.batch_id,
             'kind', new.kind,
             'count', count(*),
             'players', jsonb_agg(jsonb_build_object('player_name', x.player_name, 'player_id', x.from_player_id,
                                                     'team_name', x.to_team_name) order by x.player_name),
             'teams', (select jsonb_agg(jsonb_build_object('team_name', y.to_team_name, 'count', y.n) order by y.to_team_name)
                       from (select to_team_name, count(*) as n from public.player_team_transfers
                             where batch_id = new.batch_id and from_team_id = new.from_team_id
                             group by to_team_name) y))
      into v_params
    from public.player_team_transfers x
    where x.batch_id = new.batch_id and x.from_team_id = new.from_team_id;

    perform e22_private.notify(
      'player_transferred', new.club_id, new.from_team_id, 'player', new.from_player_id,
      'transfer:' || new.batch_id || ':' || new.from_team_id,
      v_params, e22_private.team_recipients(new.from_team_id), true);
  end if;

  -- Aufnehmende Mannschaft: alle Zugänge dieses Vorgangs in diese Mannschaft
  if new.to_team_id is not null and exists (select 1 from public.teams t where t.id = new.to_team_id) then
    select jsonb_build_object(
             'direction', 'in',
             'batch_id', new.batch_id,
             'kind', new.kind,
             'count', count(*),
             'players', jsonb_agg(jsonb_build_object('player_name', x.player_name, 'player_id', x.to_player_id,
                                                     'team_name', x.from_team_name) order by x.player_name),
             'teams', (select jsonb_agg(jsonb_build_object('team_name', y.from_team_name, 'count', y.n) order by y.from_team_name)
                       from (select from_team_name, count(*) as n from public.player_team_transfers
                             where batch_id = new.batch_id and to_team_id = new.to_team_id
                             group by from_team_name) y))
      into v_params
    from public.player_team_transfers x
    where x.batch_id = new.batch_id and x.to_team_id = new.to_team_id;

    perform e22_private.notify(
      'player_transferred', new.club_id, new.to_team_id, 'player', new.to_player_id,
      'transfer:' || new.batch_id || ':' || new.to_team_id,
      v_params, e22_private.team_recipients(new.to_team_id), true);
  end if;
  return null;
end;
$function$;

revoke all on function e22_private.on_player_transfer() from public, anon, authenticated;

create trigger e22_transfers_notify
after insert on public.player_team_transfers
for each row
execute function e22_private.on_player_transfer();

commit;
