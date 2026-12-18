-- E22 – Paket P4b: Rollen-Meldungen je Änderung statt Sammelmeldung (PROD)
-- PROD-Fassung von supabase/migrations/20261216180000_e22_p4b_role_notifications_per_change_dev.sql. Rumpf unverändert (md5 Rumpf e16ecddffd6de7521620ab6198d63626, gleich DEV).
-- Target: Supabase PROD only (qdugtpzgefpswnnqbusd).
-- STATUS: ENTWURF – NICHT AUSGEFÜHRT. Nur nach ausdrücklicher Freigabe (E22-Release-Plan, Schritt R3).
-- Inhalt, Anlass und DEV-Nachweis: siehe DEV-Datei und DB_MIGRATION_LOG.md.
-- Rollback: supabase/rollback/20261218200400_e22_p4b_role_notifications_per_change_prod_rollback.sql

begin;

do $preflight$
begin
  if to_regprocedure('e22_private.on_team_role_change()') is null
     or to_regprocedure('e22_private.on_club_role_change()') is null then
    raise exception 'E22 P4b: P4 fehlt';
  end if;
end
$preflight$;

create or replace function e22_private.on_team_role_change()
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
    -- P4b: eine Meldung je Vorgang (Transaktion), keine Sammelmeldung über mehrere Vorgänge
    'role_changed:team:' || v_team || ':' || v_user || ':' || txid_current()::text,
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

create or replace function e22_private.on_club_role_change()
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
    -- P4b: eine Meldung je Vorgang (Transaktion), keine Sammelmeldung über mehrere Vorgänge
    'role_changed:club:' || v_user || ':' || txid_current()::text,
    jsonb_build_object(
      'scope', 'club',
      'ids', jsonb_build_array(jsonb_build_object('role', v_role, 'action', v_action))),
    array[v_user]);
  return null;
end;
$function$;

revoke all on function e22_private.on_club_role_change() from public, anon, authenticated;

commit;
