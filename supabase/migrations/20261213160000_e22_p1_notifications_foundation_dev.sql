-- E22 – Paket P1: Benachrichtigungen, Grundgerüst (DEV)
-- Prepared: 2026-12-13
-- Target: Supabase DEV only (pzazqvvoruqnqhcorbwx)
-- STATUS: ENTWURF – NICHT AUSGEFÜHRT. Ausführung nur nach ausdrücklicher Freigabe des Product Owners.
-- Spezifikation: docs/E22_BENACHRICHTIGUNGEN_SPEZIFIKATION.md
-- Technisches Konzept: docs/E22_TECHNISCHES_KONZEPT.md (Abschnitte 3, 4, 6)
-- Rollback: supabase/rollback/20261213160000_e22_p1_notifications_foundation_dev_rollback.sql
--
-- Inhalt:
--   1. Schema e22_private (nicht für Benutzer erreichbar)
--   2. Tabelle public.user_notifications (eine Zeile je Empfänger) mit RLS
--   3. Lese-/Markier-Funktionen für angemeldete Benutzer
--   4. Zentrale Erzeugungsfunktion e22_private.notify (nur für spätere Trigger, P2–P4)
--
-- Erzeugt selbst KEINE Benachrichtigungen (keine Trigger an bestehenden Tabellen).
-- Ändert keine bestehenden Tabellen, Funktionen, Trigger oder Policies.
-- Keine Frontend-Änderung. Keine PROD-Änderung.

begin;

do $preflight$
begin
  if to_regclass('public.teams') is null
     or to_regclass('public.clubs') is null
     or to_regclass('public.team_member_roles') is null
     or to_regclass('public.profiles') is null then
    raise exception 'E22 P1: required base tables missing';
  end if;
  if to_regnamespace('e22_private') is not null
     or to_regclass('public.user_notifications') is not null
     or to_regprocedure('public.e22_get_unread_notification_count()') is not null
     or to_regprocedure('public.e22_mark_notifications_read(uuid[])') is not null
     or to_regprocedure('public.e22_mark_all_notifications_read()') is not null then
    raise exception 'E22 P1: one or more target objects already exist; manual reconciliation required';
  end if;
end;
$preflight$;

-- 1. Privates Schema -----------------------------------------------------------
create schema e22_private;
revoke all on schema e22_private from public;
revoke all on schema e22_private from anon, authenticated;

-- 2. Tabelle -------------------------------------------------------------------
create table public.user_notifications (
  id           uuid primary key default gen_random_uuid(),
  recipient_id uuid not null references auth.users(id) on delete cascade,
  club_id      uuid references public.clubs(id) on delete cascade,
  team_id      uuid references public.teams(id) on delete cascade,  -- Mannschaft zum Ereigniszeitpunkt (Snapshot)
  event_type   text not null check (event_type in (
                 'training_cancelled','training_rescheduled','training_done',
                 'matchday_created','matchday_cancelled','matchday_rescheduled','matchday_done',
                 'squad_changed','player_suspended','player_joined','player_left',
                 'member_joined','role_changed',
                 'nomination_reminder_created','nomination_reminder_cancelled',
                 'behavior_events_recorded','player_transferred')),
  target_type  text check (target_type in ('training','matchday','player','member','role')),
  target_id    uuid,
  group_key    text not null check (nullif(btrim(group_key),'') is not null),
  actor_id     uuid references auth.users(id) on delete set null,
  actor_name   text,
  params       jsonb not null default '{}'::jsonb check (jsonb_typeof(params) = 'object'),
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now(),
  read_at      timestamptz
);

comment on table public.user_notifications is
  'E22: In-App-Benachrichtigungen, eine Zeile je Empfänger. params enthält nur Anzeigedaten, niemals Begründungen oder Notizen. Löschfristen: gelesen 30 Tage, ungelesen 90 Tage (Paket P5).';

-- Liste je Empfänger, neueste zuerst
create index user_notifications_recipient_idx
  on public.user_notifications (recipient_id, updated_at desc);
-- Zusammenfassen nach R3: höchstens eine ungelesene Zeile je Empfänger und Gruppe
create unique index user_notifications_unread_group_uidx
  on public.user_notifications (recipient_id, group_key)
  where read_at is null;
-- Löschlauf (P5) und Rollenentzug
create index user_notifications_team_recipient_idx
  on public.user_notifications (team_id, recipient_id);
create index user_notifications_created_idx
  on public.user_notifications (created_at);

alter table public.user_notifications enable row level security;

revoke all on public.user_notifications from public;
revoke all on public.user_notifications from anon, authenticated;
grant select on public.user_notifications to authenticated;

-- Nur eigene Benachrichtigungen; Mannschaftsmeldungen nur, solange noch eine Rolle in der Mannschaft besteht (AK-09)
create policy user_notifications_select_own
on public.user_notifications for select to authenticated
using (
  recipient_id = (select auth.uid())
  and (
    team_id is null
    or exists (
      select 1 from public.team_member_roles r
      where r.team_id = user_notifications.team_id
        and r.user_id = (select auth.uid())
    )
  )
);
-- Bewusst keine INSERT-/UPDATE-/DELETE-Policy: Schreiben nur über SECURITY-DEFINER-Funktionen.

-- 3. Funktionen für angemeldete Benutzer ---------------------------------------
create function public.e22_get_unread_notification_count()
returns integer
language sql
stable
security invoker
set search_path = pg_catalog, public
as $function$
  select count(*)::integer
  from public.user_notifications n
  where n.read_at is null;   -- Sichtbarkeit regelt RLS
$function$;

create function public.e22_mark_notifications_read(p_ids uuid[])
returns integer
language plpgsql
security definer
set search_path = pg_catalog, public
as $function$
declare
  v_uid uuid := auth.uid();
  v_count integer;
begin
  if v_uid is null then
    raise exception 'Anmeldung erforderlich' using errcode = '42501';
  end if;
  if p_ids is null or cardinality(p_ids) = 0 then
    return 0;
  end if;
  update public.user_notifications n
     set read_at = now()
   where n.id = any(p_ids)
     and n.recipient_id = v_uid
     and n.read_at is null;
  get diagnostics v_count = row_count;
  return v_count;
end;
$function$;

create function public.e22_mark_all_notifications_read()
returns integer
language plpgsql
security definer
set search_path = pg_catalog, public
as $function$
declare
  v_uid uuid := auth.uid();
  v_count integer;
begin
  if v_uid is null then
    raise exception 'Anmeldung erforderlich' using errcode = '42501';
  end if;
  update public.user_notifications n
     set read_at = now()
   where n.recipient_id = v_uid
     and n.read_at is null
     and (
       n.team_id is null
       or exists (select 1 from public.team_member_roles r
                  where r.team_id = n.team_id and r.user_id = v_uid)
     );
  get diagnostics v_count = row_count;
  return v_count;
end;
$function$;

revoke all on function public.e22_get_unread_notification_count() from public, anon;
revoke all on function public.e22_mark_notifications_read(uuid[]) from public, anon;
revoke all on function public.e22_mark_all_notifications_read() from public, anon;
grant execute on function public.e22_get_unread_notification_count() to authenticated;
grant execute on function public.e22_mark_notifications_read(uuid[]) to authenticated;
grant execute on function public.e22_mark_all_notifications_read() to authenticated;

-- 4. Interne Funktionen (nur für Trigger in P2–P4) ------------------------------

-- Team-Verantwortliche: alle Benutzer mit Rolle trainer oder admin in der Mannschaft
create function e22_private.team_recipients(p_team_id uuid)
returns uuid[]
language sql
stable
security definer
set search_path = pg_catalog, public
as $function$
  select coalesce(array_agg(distinct r.user_id), '{}'::uuid[])
  from public.team_member_roles r
  where r.team_id = p_team_id
    and r.role in ('trainer','admin');
$function$;

-- Zentrale Erzeugung. Regeln: R1 (Auslöser ausgenommen), R3 (ungelesene Zeile gleicher Gruppe
-- wird aktualisiert), R7 (keine Meldung ohne Benutzer oder bei service_role), R6 (keine Meldung bei
-- gesetzter Unterdrückung kadassist.suppress_notifications = 'on' oder während eines laufenden
-- E24-Mannschaftswechsels, erkannt über public.e24_transfer_in_progress()). p_force übergeht nur
-- die Unterdrückung (R6), nicht R7 – genutzt für Ereignis 16 (Wechselmeldung).
create function e22_private.notify(
  p_event_type  text,
  p_club_id     uuid,
  p_team_id     uuid,
  p_target_type text,
  p_target_id   uuid,
  p_group_key   text,
  p_params      jsonb,
  p_recipients  uuid[],
  p_force       boolean default false
)
returns integer
language plpgsql
security definer
set search_path = pg_catalog, public
as $function$
declare
  v_actor uuid := auth.uid();
  v_role text := coalesce(current_setting('request.jwt.claim.role', true), auth.jwt()->>'role', '');
  v_actor_name text;
  v_count integer;
  v_transfer boolean := false;
begin
  if v_actor is null or v_role = 'service_role' then
    return 0;
  end if;
  if not coalesce(p_force, false) then
    if coalesce(current_setting('kadassist.suppress_notifications', true), '') = 'on' then
      return 0;
    end if;
    -- E24: Folgeschritte eines Mannschaftswechsels bleiben stumm (R6). Dynamisch, damit P1 auch ohne E24 lauffähig ist.
    if to_regprocedure('public.e24_transfer_in_progress()') is not null then
      execute 'select public.e24_transfer_in_progress()' into v_transfer;
      if coalesce(v_transfer, false) then
        return 0;
      end if;
    end if;
  end if;
  if p_recipients is null or cardinality(p_recipients) = 0 then
    return 0;
  end if;

  select nullif(btrim(p.display_name), '') into v_actor_name
  from public.profiles p where p.id = v_actor;

  insert into public.user_notifications as n (
    recipient_id, club_id, team_id, event_type, target_type, target_id,
    group_key, actor_id, actor_name, params
  )
  select distinct rcp, p_club_id, p_team_id, p_event_type, p_target_type, p_target_id,
         p_group_key, v_actor, v_actor_name, coalesce(p_params, '{}'::jsonb)
  from unnest(p_recipients) as rcp
  where rcp is not null
    and rcp <> v_actor
  on conflict (recipient_id, group_key) where read_at is null
  do update set
    event_type  = excluded.event_type,
    target_type = excluded.target_type,
    target_id   = excluded.target_id,
    actor_id    = excluded.actor_id,
    actor_name  = excluded.actor_name,
    params      = excluded.params,
    updated_at  = now();

  get diagnostics v_count = row_count;
  return v_count;
end;
$function$;

revoke all on function e22_private.team_recipients(uuid) from public, anon, authenticated;
revoke all on function e22_private.notify(text,uuid,uuid,text,uuid,text,jsonb,uuid[],boolean) from public, anon, authenticated;

commit;
