\set ON_ERROR_STOP on
-- E24 Paket 4b-1: isolierte Testumgebung (keine echten Daten, kein Zugriff auf Supabase).
-- Danach legt test/run.sh die beiden AP-BR02-Funktionen wortgleich aus
-- supabase/migrations/20261208220000_ap_br02_restore_apply_v1_discipline.sql an.
do $$ begin
  if not exists(select 1 from pg_roles where rolname='anon') then create role anon nologin; end if;
  if not exists(select 1 from pg_roles where rolname='authenticated') then create role authenticated nologin; end if;
  if not exists(select 1 from pg_roles where rolname='service_role') then create role service_role nologin bypassrls; end if;
end $$;
create schema if not exists auth;
create schema if not exists ap_br02_private;
-- Platzhalter nur für %ROWTYPE beim Anlegen der Funktion.
create table ap_br02_private.restore_receipts(preview_id uuid);
create table ap_br02_private.restore_attempts(preview_id uuid);
-- Voraussetzungen aus E24 Paket 1a/2a (wie DEV).
create table public.player_team_memberships(id uuid primary key, player_id uuid, team_id uuid,
  valid_from timestamptz not null, valid_to timestamptz, start_reason text, end_reason text);
create function public.e24_event_at(p_date date, p_time time) returns timestamptz language sql stable
  set search_path to 'pg_catalog' as $function$
  select ((p_date + coalesce(p_time, time '00:00')) at time zone 'Europe/Berlin');
$function$;
