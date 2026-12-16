-- E22 – Paket P5: Aufbewahrung und Löschen von Benachrichtigungen (DEV)
-- Prepared: 2026-12-16
-- Target: Supabase DEV only (pzazqvvoruqnqhcorbwx), Ausführung über apply_migration.
-- Voraussetzung: E22 P1–P4 sind ausgeführt.
-- Spezifikation: docs/E22_BENACHRICHTIGUNGEN_SPEZIFIKATION.md §6 (gelesen 30 Tage, ungelesen max. 90 Tage,
--                sofortiges Löschen bei Rollen-/Mannschaftsverlust; D07 Zusatzregel 2)
-- Technisches Konzept: docs/E22_TECHNISCHES_KONZEPT.md §7
-- Rollback: supabase/rollback/20261216160000_e22_p5_notifications_retention_dev_rollback.sql
--
-- Inhalt:
--   1. Protokolltabelle e22_private.purge_runs (nur Zeitpunkt, Dauer und Anzahlen; keine Personen- oder Inhaltsdaten).
--   2. Funktion e22_private.purge_notifications(): löscht
--        a) gelesene Meldungen 30 Tage nach read_at,
--        b) alle Meldungen 90 Tage nach created_at (ungelesen höchstens 90 Tage),
--        c) Mannschaftsmeldungen, deren Empfänger keine Rolle mehr in der Mannschaft hat,
--        d) Protokolleinträge älter als 365 Tage.
--   3. Sofortiges Löschen bei Rollenverlust: verzögerter Trigger auf team_member_roles (DELETE).
--      Hat die Person danach keine Rolle mehr in der Mannschaft, werden ihre Meldungen dieser Mannschaft
--      gelöscht. Rollenmeldungen (Ereignis 9, ohne team_id) bleiben erhalten.
-- NICHT enthalten: Einschalten von pg_cron und täglicher Zeitplan (eigenes Paket P5b, eigene Freigabe).
-- Bestehende Tabellen, Daten und Trigger bleiben unverändert (außer dem Löschen von Benachrichtigungen
-- nach den obigen Regeln, sobald die Funktion aufgerufen wird bzw. eine Rolle entfernt wird).

begin;

do $preflight$
begin
  if to_regclass('public.user_notifications') is null
     or to_regprocedure('e22_private.on_player_transfer()') is null then
    raise exception 'E22 P5: P1–P4 fehlen';
  end if;
  if to_regclass('e22_private.purge_runs') is not null
     or to_regprocedure('e22_private.purge_notifications()') is not null
     or to_regprocedure('e22_private.on_team_role_removed()') is not null
     or exists (select 1 from pg_trigger where tgname = 'e22_team_roles_purge' and not tgisinternal) then
    raise exception 'E22 P5: one or more target objects already exist; manual reconciliation required';
  end if;
end;
$preflight$;

-- 1. Protokoll ------------------------------------------------------------------
create table e22_private.purge_runs (
  id                bigint generated always as identity primary key,
  ran_at            timestamptz not null default now(),
  duration_ms       integer not null,
  deleted_read      integer not null,
  deleted_expired   integer not null,
  deleted_role_loss integer not null
);
comment on table e22_private.purge_runs is
  'E22 P5: datensparsames Protokoll des Löschlaufs (nur Anzahlen). Einträge werden nach 365 Tagen gelöscht.';
revoke all on e22_private.purge_runs from public, anon, authenticated;

-- 2. Löschlauf --------------------------------------------------------------------
create function e22_private.purge_notifications()
returns jsonb
language plpgsql
security definer
set search_path = pg_catalog, public
as $function$
declare
  v_start timestamptz := clock_timestamp();
  v_read integer;
  v_expired integer;
  v_role_loss integer;
begin
  delete from public.user_notifications n
  where n.read_at is not null
    and n.read_at < now() - interval '30 days';
  get diagnostics v_read = row_count;

  delete from public.user_notifications n
  where n.created_at < now() - interval '90 days';
  get diagnostics v_expired = row_count;

  delete from public.user_notifications n
  where n.team_id is not null
    and not exists (select 1 from public.team_member_roles r
                    where r.team_id = n.team_id and r.user_id = n.recipient_id);
  get diagnostics v_role_loss = row_count;

  delete from e22_private.purge_runs where ran_at < now() - interval '365 days';

  insert into e22_private.purge_runs(duration_ms, deleted_read, deleted_expired, deleted_role_loss)
  values ((extract(epoch from clock_timestamp() - v_start) * 1000)::integer, v_read, v_expired, v_role_loss);

  return jsonb_build_object('deleted_read', v_read, 'deleted_expired', v_expired, 'deleted_role_loss', v_role_loss);
end;
$function$;

revoke all on function e22_private.purge_notifications() from public, anon, authenticated;

-- 3. Sofortiges Löschen bei Rollenverlust -------------------------------------------
create function e22_private.on_team_role_removed()
returns trigger
language plpgsql
security definer
set search_path = pg_catalog, public
as $function$
begin
  -- Verzögert: Endstand prüfen (Rollentausch im selben Vorgang löscht nichts)
  if exists (select 1 from public.team_member_roles r
             where r.team_id = old.team_id and r.user_id = old.user_id) then
    return null;
  end if;
  delete from public.user_notifications n
  where n.recipient_id = old.user_id
    and n.team_id = old.team_id;
  return null;
end;
$function$;

revoke all on function e22_private.on_team_role_removed() from public, anon, authenticated;

create constraint trigger e22_team_roles_purge
after delete on public.team_member_roles
deferrable initially deferred
for each row
execute function e22_private.on_team_role_removed();

commit;
