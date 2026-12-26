-- PROD-Fassung von 20261226091837_e04_paket_4a_season_closure_dev.sql (Ziel: Supabase PROD qdugtpzgefpswnnqbusd).
-- Rumpf ab Zeile 3 identisch mit der DEV-Datei (siehe docs/prod-release/E04_PAKET_4_PROD_RELEASE_PLAN_2026-12-26.md).
-- E04 Paket 4a: Laufende Saison nach Datum und Saisonabschluss im Verein (Datenbankteil)
-- Grundlage: docs/E04_TECHNIKKONZEPT_PAKET_4_ABSCHLUSS.md (Abschnitte 3.1–3.4; T-18 bis T-24)
-- ENTWURF. Nur nach ausdrücklicher Freigabe ausführen, zuerst ausschließlich in Supabase DEV.
-- Setzt E04 1a, 2a, 3a, E05 (Pakete 1–10) und E21 L4a/L7 voraus. Verändert keine bestehende Zeile.
-- Bestehende E05-Funktionen werden nicht neu geschrieben: Abschnitt 4 ändert in jeder Funktion genau
-- eine Textstelle und bricht ab, wenn diese Stelle nicht genau einmal vorkommt.

begin;

-- 0. Preflight ------------------------------------------------------------------
do $preflight$
begin
  if to_regprocedure('public.e04_require_club_manager(uuid)') is null
     or to_regprocedure('public.e04_today()') is null
     or to_regprocedure('public.e04_club_season_hints(uuid)') is null
     or to_regprocedure('public.e04_club_is_migrated(uuid)') is null
     or to_regprocedure('public.e04_internal_in_progress()') is null
     or to_regclass('public.e04_club_migration_log') is null then
    raise exception 'E04 4a Preflight: Paket 1a, 2a oder 3a fehlt';
  end if;
  if to_regprocedure('e21_private.l7_null_allowed(jsonb,jsonb,text[])') is null then
    raise exception 'E04 4a Preflight: E21 L7 fehlt (Kontolöschung)';
  end if;
  if to_regprocedure('public.e05_transition_early_reset(uuid,text,text,uuid)') is null then
    raise exception 'E04 4a Preflight: E05-Funktion e05_transition_early_reset fehlt';
  end if;
  if to_regclass('public.e04_club_season_closure_log') is not null
     or to_regprocedure('public.e04_close_club_season(uuid,text)') is not null
     or to_regprocedure('public.e04_team_season_open(uuid)') is not null
     or exists (select 1 from pg_trigger where tgname in ('e04_seasons_closed_guard', 'e04_clubs_mark_migrated'))
     or exists (select 1 from information_schema.columns where table_schema = 'public' and table_name = 'seasons'
                 and column_name in ('team_name_snapshot', 'birth_cohorts_snapshot')) then
    raise exception 'E04 4a Preflight: Objekte existieren bereits ganz oder teilweise; manueller Abgleich erforderlich';
  end if;
  if (select count(*) from information_schema.columns where table_schema = 'public' and (table_name, column_name) in (
        ('teams','name'), ('teams','birth_cohorts'), ('teams','active'), ('teams','club_id'),
        ('matchdays','status'), ('matchdays','opponent'), ('matchdays','match_date'), ('matchdays','season_id'),
        ('training_suspensions','status'), ('training_suspensions','expired_at'), ('training_suspensions','season_id'),
        ('matchday_early_suspension_resets','status'), ('matchday_early_suspension_resets','season_id'),
        ('team_season_closure_audit','closed_by'), ('team_season_closure_audit','expired_suspensions_count'))) <> 15 then
    raise exception 'E04 4a Preflight: Spalten weichen vom erwarteten Stand ab';
  end if;
end;
$preflight$;

-- Momentaufnahme für den Postflight (die zwei neuen Spalten zählen nicht mit)
create temporary table e04_4a_before on commit drop as
  select 'seasons' as t, md5(string_agg(to_jsonb(x)::text, '|' order by x.id)) as h, count(*) as n from public.seasons x
  union all select 'club_seasons', md5(string_agg(to_jsonb(x)::text, '|' order by x.id)), count(*) from public.club_seasons x
  union all select 'club_season_migration', md5(string_agg(to_jsonb(x)::text, '|' order by x.club_id)), count(*) from public.club_season_migration x
  union all select 'training_suspensions', md5(string_agg(to_jsonb(x)::text, '|' order by x.id)), count(*) from public.training_suspensions x
  union all select 'team_season_closure_audit', md5(string_agg(to_jsonb(x)::text, '|' order by x.id)), count(*) from public.team_season_closure_audit x;

-- 1. Name und Jahrgänge je Saison (T-20) ----------------------------------------------
alter table public.seasons
  add column team_name_snapshot text,
  add column birth_cohorts_snapshot text;
comment on column public.seasons.team_name_snapshot is 'E04 4a: Name der Mannschaft beim Saisonabschluss';
comment on column public.seasons.birth_cohorts_snapshot is 'E04 4a: Jahrgänge der Mannschaft beim Saisonabschluss';

-- Mannschaftsadmins dürfen Saisonzeilen direkt ändern (Paket 1, V1): Festgehaltenes und
-- „aktiv“ einer abgeschlossenen Saison ändert nur der Systemweg.
create function public.e04_seasons_closed_guard()
returns trigger
language plpgsql
security definer
set search_path to 'pg_catalog', 'public'
as $function$
begin
  if public.e04_internal_in_progress() then
    return new;
  end if;
  if tg_op = 'INSERT' then
    if new.team_name_snapshot is not null or new.birth_cohorts_snapshot is not null then
      raise exception 'Name und Jahrgänge einer Saison werden nur beim Saisonabschluss festgehalten.' using errcode = '42501';
    end if;
    return new;
  end if;
  if new.team_name_snapshot is distinct from old.team_name_snapshot
     or new.birth_cohorts_snapshot is distinct from old.birth_cohorts_snapshot then
    raise exception 'Name und Jahrgänge einer Saison werden nur beim Saisonabschluss festgehalten.' using errcode = '42501';
  end if;
  if new.is_active is distinct from old.is_active
     and exists (select 1 from public.club_seasons cs where cs.id = old.club_season_id and cs.closed_at is not null) then
    raise exception 'Diese Saison ist abgeschlossen und kann nicht mehr geändert werden.' using errcode = 'EA409';
  end if;
  return new;
end;
$function$;
revoke all on function public.e04_seasons_closed_guard() from public, anon, authenticated;
create trigger e04_seasons_closed_guard
  before insert or update on public.seasons
  for each row execute function public.e04_seasons_closed_guard();

-- 2. Protokoll des Abschlusses (T-21, R-23): für Nutzer weder lesbar noch schreibbar, unveränderbar ----
create table public.e04_club_season_closure_log (
  id                  uuid primary key default gen_random_uuid(),
  club_id             uuid not null references public.clubs(id) on delete restrict,
  club_season_id      uuid not null unique references public.club_seasons(id) on delete restrict,
  club_season_name    text not null,
  start_date          date not null,
  end_date            date not null,
  closed_at           timestamptz not null default now(),
  closed_by           uuid references auth.users(id) on delete set null,
  fingerprint         text not null,
  expired_suspensions integer not null check (expired_suspensions >= 0),
  teams               jsonb not null     -- je Mannschaftssaison: Name, Jahrgänge, verfallene Sperren, stornierte Sperrausgleiche; keine Spielerdaten
);
create index e04_club_season_closure_log_club_idx on public.e04_club_season_closure_log (club_id, closed_at);
alter table public.e04_club_season_closure_log enable row level security;
revoke all on table public.e04_club_season_closure_log from public, anon, authenticated, service_role;

create function public.e04_reject_closure_log_mutation()
returns trigger
language plpgsql
set search_path to 'pg_catalog', 'public'
as $function$
begin
  raise exception 'Das Protokoll der Saisonabschlüsse ist unveränderbar.' using errcode = '55000';
end;
$function$;
revoke all on function public.e04_reject_closure_log_mutation() from public, anon, authenticated, service_role;
-- Gleiche Form wie die übrigen Protokolle seit E21 L7: Einzige Ausnahme ist das Leeren von
-- „closed_by“ während der Kontolöschung aus E21 L7. Ohne sie wäre das Konto nicht löschbar.
create trigger e04_closure_log_no_delete
  before delete on public.e04_club_season_closure_log
  for each row execute function public.e04_reject_closure_log_mutation();
create trigger e04_closure_log_no_update
  before update on public.e04_club_season_closure_log
  for each row when (not e21_private.l7_null_allowed(to_jsonb(old), to_jsonb(new), array['closed_by']))
  execute function public.e04_reject_closure_log_mutation();
create trigger e04_closure_log_no_truncate
  before truncate on public.e04_club_season_closure_log
  for each statement execute function public.e04_reject_closure_log_mutation();

-- 3. Hilfen für die E05-Funktionen (T-18, R-12) ------------------------------------------
-- Überführter Verein: Vereinssaison zugeordnet und nicht abgeschlossen (und nicht schon früher je
-- Mannschaft in E05 abgeschlossen). Nicht überführter Verein: wie heute „aktiv“.
create function public.e04_team_season_open(p_season_id uuid)
returns boolean
language sql
stable
security definer
set search_path to 'pg_catalog', 'public'
as $function$
  select coalesce((
    select case when public.e04_club_is_migrated(t.club_id)
                then cs.id is not null and cs.closed_at is null
                     and not exists (select 1 from public.team_season_closure_audit a where a.season_id = s.id)
                else s.is_active end
      from public.seasons s
      join public.teams t on t.id = s.team_id
      left join public.club_seasons cs on cs.id = s.club_season_id
     where s.id = p_season_id), false);
$function$;
revoke all on function public.e04_team_season_open(uuid) from public, anon, authenticated;

-- Lehnt ab, wenn die Vereinssaison abgeschlossen ist. Die Sperre „for share“ sorgt dafür, dass eine
-- Karte und ein gleichzeitig laufender Abschluss nacheinander ablaufen.
create function public.e04_assert_season_not_closed(p_season_id uuid)
returns void
language plpgsql
security definer
set search_path to 'pg_catalog', 'public'
as $function$
declare
  v_closed timestamptz;
begin
  select cs.closed_at into v_closed
    from public.club_seasons cs
   where cs.id = (select s.club_season_id from public.seasons s where s.id = p_season_id)
     for share;
  if v_closed is not null then
    raise exception 'Diese Saison ist abgeschlossen. Karten, Sterne und Sperren können nicht mehr geändert werden.'
      using errcode = 'EA416';
  end if;
end;
$function$;
revoke all on function public.e04_assert_season_not_closed(uuid) from public, anon, authenticated;

-- 4. Bestehende Funktionen: je genau eine Textstelle ändern --------------------------------
-- Rechte, Eigentümer und der übrige Text bleiben, wie sie in der jeweiligen Umgebung sind.
do $patch$
declare
  r record;
  v_def text;
  v_acl_before text;
  v_acl_after text;
begin
  for r in select * from (values
    -- Karten und Sterne: „Saison offen“ statt „aktiv“ (T-18)
    ('public.award_training_behavior_event(uuid,uuid,text,text)',
$old$    select s.id,s.name into v_season_id,v_season_name
    from public.seasons s
    where s.id=v_training_season_id and s.team_id=v_team_id and s.is_active is true;
$old$,
$new$    perform public.e04_assert_season_not_closed(v_training_season_id);  -- E04 Paket 4a
    select s.id,s.name into v_season_id,v_season_name
    from public.seasons s
    where s.id=v_training_season_id and s.team_id=v_team_id and public.e04_team_season_open(s.id);  -- E04 Paket 4a
$new$),
    -- Vorzeitiger Sperrausgleich: „Saison offen“ statt „aktiv“ (T-18)
    ('public.schedule_early_suspension_reset(uuid,uuid,text)',
$old$  if not exists (
    select 1 from public.seasons s
    where s.id=v_matchday.season_id and s.team_id=v_matchday.team_id
      and s.is_active is true
  ) then
$old$,
$new$  perform public.e04_assert_season_not_closed(v_matchday.season_id);  -- E04 Paket 4a
  if not exists (
    select 1 from public.seasons s
    where s.id=v_matchday.season_id and s.team_id=v_matchday.team_id
      and public.e04_team_season_open(s.id)  -- E04 Paket 4a
  ) then
$new$),
    -- Sperre umlegen: nach dem Abschluss gesperrt (R-12)
    ('public.correct_suspension(uuid,uuid,text)',
$old$  perform public.e05_assert_suspension_correction_permission(
    v_suspension.team_id, v_actor
  );
$old$,
$new$  perform public.e05_assert_suspension_correction_permission(
    v_suspension.team_id, v_actor
  );
  perform public.e04_assert_season_not_closed(v_suspension.season_id);  -- E04 Paket 4a
$new$),
    -- Sperrausnahme erteilen: nach dem Abschluss gesperrt (R-12)
    ('public.grant_suspension_exception(uuid,uuid,text)',
$old$  if v_suspension.player_id is not null then
    perform 1 from public.players p where p.id=v_suspension.player_id for update;
$old$,
$new$  perform public.e04_assert_season_not_closed(v_suspension.season_id);  -- E04 Paket 4a
  if v_suspension.player_id is not null then
    perform 1 from public.players p where p.id=v_suspension.player_id for update;
$new$),
    -- Sperrausnahme zurücknehmen: nach dem Abschluss gesperrt (R-12)
    ('public.revoke_suspension_exception(uuid,text)',
$old$  if v_exception.player_id is not null then
    perform pg_advisory_xact_lock(hashtextextended(v_exception.player_id::text,0));
$old$,
$new$  perform public.e04_assert_season_not_closed((select s.season_id from public.training_suspensions s where s.id=v_exception.suspension_id));  -- E04 Paket 4a
  if v_exception.player_id is not null then
    perform pg_advisory_xact_lock(hashtextextended(v_exception.player_id::text,0));
$new$),
    -- Karte stornieren/wiederherstellen: nach dem Abschluss gesperrt (R-12)
    ('public.correct_training_behavior_event(uuid,text,text)',
$old$  perform public.e05_assert_suspension_correction_permission(
    v_event.team_id, v_actor
  );
$old$,
$new$  perform public.e05_assert_suspension_correction_permission(
    v_event.team_id, v_actor
  );
  perform public.e04_assert_season_not_closed(v_event.season_id);  -- E04 Paket 4a
$new$),
    -- Vorzeitigen Sperrausgleich stornieren: nach dem Abschluss gesperrt (R-12)
    ('public.cancel_early_suspension_reset(uuid,text)',
$old$  select * into v_reset from public.matchday_early_suspension_resets
  where id=p_reset_id for update;
$old$,
$new$  perform public.e04_assert_season_not_closed((select r.season_id from public.matchday_early_suspension_resets r where r.id=p_reset_id));  -- E04 Paket 4a
  select * into v_reset from public.matchday_early_suspension_resets
  where id=p_reset_id for update;
$new$),
    -- Sperren ableisten: nach dem Abschluss gesperrt (R-12)
    ('public.serve_matchday_suspensions(uuid)',
$old$  if v_match_status is distinct from 'done' then
$old$,
$new$  perform public.e04_assert_season_not_closed(v_match_season_id);  -- E04 Paket 4a
  if v_match_status is distinct from 'done' then
$new$),
    -- Abschluss je Mannschaft: in überführten Vereinen gesperrt (T-19)
    ('public.close_team_season(uuid,text)',
$old$  if not v_season.is_active then
$old$,
$new$  if public.e04_club_is_migrated((select t.club_id from public.teams t where t.id=v_season.team_id)) then  -- E04 Paket 4a
    raise exception 'Saisons schließt der Vereinsadmin im Vereinsbereich ab.' using errcode='EA415';
  end if;
  if not v_season.is_active then
$new$),
    -- Rücknahme der Überführung (3a): nicht mehr nach einem Abschluss (R-13)
    ('public.e04_revert_club_migration(uuid)',
$old$  -- Mannschaftssaisons, die es vorher nicht gab (bei der Überführung oder danach entstanden)
$old$,
$new$  if exists (select 1 from public.e04_club_season_closure_log l where l.club_id = p_club_id) then  -- E04 Paket 4a
    raise exception 'E04 Rücknahme abgelehnt: Der Verein hat bereits eine Saison abgeschlossen';
  end if;
  -- Mannschaftssaisons, die es vorher nicht gab (bei der Überführung oder danach entstanden)
$new$),
    -- Hinweis „Saison beendet, Abschluss offen“ (Konzept 3.4, AK-07)
    ('public.e04_club_season_hints(uuid)',
$old$  return v_hints;
$old$,
$new$  v_hints := v_hints || coalesce((  -- E04 Paket 4a
    select jsonb_agg(jsonb_build_object('code', 'closure_due', 'club_season_id', c.id,
                                        'season_name', c.name, 'end_date', c.end_date) order by c.end_date)
      from public.club_seasons c
     where c.club_id = p_club_id and c.end_date < v_today and c.closed_at is null), '[]'::jsonb);
  return v_hints;
$new$)
  ) v(sig, old_text, new_text)
  loop
    if to_regprocedure(r.sig) is null then
      raise exception 'E04 4a Migration: Funktion % fehlt', r.sig;
    end if;
    select pg_get_functiondef(p.oid), p.proowner::text || coalesce(p.proacl::text, '-') into v_def, v_acl_before
      from pg_proc p where p.oid = r.sig::regprocedure;
    if (length(v_def) - length(replace(v_def, r.old_text, ''))) <> length(r.old_text) then
      raise exception 'E04 4a Migration: % weicht vom erwarteten Stand ab (Textstelle nicht genau einmal gefunden)', r.sig;
    end if;
    execute replace(v_def, r.old_text, r.new_text);
    select p.proowner::text || coalesce(p.proacl::text, '-') into v_acl_after
      from pg_proc p where p.oid = r.sig::regprocedure;
    if v_acl_after is distinct from v_acl_before then
      raise exception 'E04 4a Migration: Rechte von % verändert', r.sig;
    end if;
  end loop;
end;
$patch$;

-- 5. Vorschau und Abschluss (Konzept 3.3, R-09 bis R-13, T-20 bis T-22) ----------------------
-- Plan, nur lesend, nur intern. Enthält bewusst nicht das heutige Datum, damit eine Vorschau von
-- gestern gültig bleibt, solange sich nichts geändert hat. Keine Spielernamen.
create function public.e04_closure_plan(p_club_season_id uuid)
returns jsonb
language sql
stable
security definer
set search_path to 'pg_catalog', 'public'
as $function$
  select jsonb_build_object(
    'club_season_id', cs.id, 'club_id', cs.club_id, 'name', cs.name,
    'start_date', cs.start_date, 'end_date', cs.end_date,
    'teams', coalesce((
      select jsonb_agg(jsonb_build_object(
               'team_id', t.id, 'team_name', t.name, 'birth_cohorts', t.birth_cohorts, 'team_active', t.active,
               'season_id', s.id,
               'expiring_suspensions', (select count(*) from public.training_suspensions x
                                         where x.season_id = s.id and x.status = 'open'),
               'pending_early_resets', (select count(*) from public.matchday_early_suspension_resets r
                                         where r.season_id = s.id and r.status = 'pending'),
               'planned_matchdays', coalesce((
                  select jsonb_agg(jsonb_build_object('id', m.id, 'date', m.match_date, 'opponent', m.opponent)
                                   order by m.match_date, m.id)
                    from public.matchdays m where m.season_id = s.id and m.status = 'planned'), '[]'::jsonb),
               'trainer_missing', t.active and not exists (
                  select 1 from public.team_member_roles r where r.team_id = t.id and r.role = 'trainer'))
             order by t.name, t.id)
        from public.teams t
        left join public.seasons s on s.team_id = t.id and s.club_season_id = cs.id
       where t.club_id = cs.club_id and (s.id is not null or t.active)), '[]'::jsonb))
    from public.club_seasons cs where cs.id = p_club_season_id;
$function$;
revoke all on function public.e04_closure_plan(uuid) from public, anon, authenticated;

create function public.e04_close_preview(p_club_season_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path to 'pg_catalog', 'public'
as $function$
declare
  v_cs public.club_seasons%rowtype;
  v_plan jsonb;
begin
  select * into v_cs from public.club_seasons where id = p_club_season_id;
  if not found then
    raise exception 'Diese Saison gibt es nicht.' using errcode = '42501';
  end if;
  perform public.e04_require_club_manager(v_cs.club_id);
  if not public.e04_club_is_migrated(v_cs.club_id) then
    raise exception 'Bitte überführe zuerst die bisherigen Saisons des Vereins.' using errcode = 'EA418';
  end if;
  if v_cs.closed_at is not null then
    raise exception 'Diese Saison ist abgeschlossen und kann nicht mehr geändert werden.' using errcode = 'EA409';
  end if;
  v_plan := public.e04_closure_plan(p_club_season_id);
  return v_plan || jsonb_build_object(
    'earliest_date', v_cs.end_date + 1,
    'can_close', public.e04_today() > v_cs.end_date,
    'fingerprint', md5(v_plan::text));
end;
$function$;
revoke all on function public.e04_close_preview(uuid) from public, anon;
grant execute on function public.e04_close_preview(uuid) to authenticated;

create function public.e04_close_club_season(p_club_season_id uuid, p_fingerprint text)
returns jsonb
language plpgsql
security definer
set search_path to 'pg_catalog', 'public'
as $function$
declare
  v_actor uuid := auth.uid();
  v_actor_name text;
  v_cs public.club_seasons%rowtype;
  v_plan jsonb;
  v_marker boolean;
  v_now timestamptz := now();
  v_reason constant text := 'Saison beendet: Abschluss durch den Verein';
  v_s record;
  v_n integer;
  v_total integer := 0;
  v_r record;
  v_resets integer;
  v_resets_total integer := 0;
  v_teams jsonb := '[]'::jsonb;
begin
  select * into v_cs from public.club_seasons where id = p_club_season_id;
  if not found then
    raise exception 'Diese Saison gibt es nicht.' using errcode = '42501';
  end if;
  perform public.e04_require_club_manager(v_cs.club_id);
  -- Sperren wie bei Saisonverwaltung und Überführung (3a); „for update“ wartet auf laufende Karten.
  perform pg_advisory_xact_lock(hashtextextended('e04_club_seasons:' || v_cs.club_id::text, 0));
  lock table public.trainings, public.matchdays, public.seasons in share row exclusive mode;
  select * into v_cs from public.club_seasons where id = p_club_season_id for update;
  if not found then
    raise exception 'Diese Saison gibt es nicht.' using errcode = '42501';
  end if;
  if not public.e04_club_is_migrated(v_cs.club_id) then
    raise exception 'Bitte überführe zuerst die bisherigen Saisons des Vereins.' using errcode = 'EA418';
  end if;
  if v_cs.closed_at is not null then
    raise exception 'Diese Saison ist abgeschlossen und kann nicht mehr geändert werden.' using errcode = 'EA409';
  end if;
  if public.e04_today() <= v_cs.end_date then
    raise exception 'Diese Saison kannst Du frühestens am % abschließen.', to_char(v_cs.end_date + 1, 'DD.MM.YYYY')
      using errcode = 'EA417';
  end if;
  v_plan := public.e04_closure_plan(p_club_season_id);
  if p_fingerprint is null or md5(v_plan::text) <> p_fingerprint then
    raise exception 'Seit der Vorschau hat sich etwas geändert. Bitte sieh Dir die Vorschau noch einmal an.' using errcode = 'EA412';
  end if;

  select display_name into v_actor_name from public.profiles where id = v_actor;
  v_marker := public.e04_internal_in_progress();
  if not v_marker then insert into public.e04_season_tx(txid) values (txid_current()); end if;

  for v_s in
    select s.id, s.team_id, s.name, t.name as team_name, t.birth_cohorts
      from public.seasons s join public.teams t on t.id = s.team_id
     where s.club_season_id = p_club_season_id order by s.id
  loop
    -- Offene Sperren verfallen (Ablauf und Protokoll wie E05 Paket 7, close_team_season)
    with expired as (
      update public.training_suspensions s
      set status='expired',
          expired_at=v_now
      where s.team_id=v_s.team_id
        and s.season_id=v_s.id
        and s.status='open'
      returning s.id,s.player_id,s.player_name_snapshot,s.suspension_type,
                s.intended_matchday_id,s.intended_matchday_date_snapshot,
                s.intended_matchday_opponent_snapshot
    ), audited as (
      insert into public.training_suspension_audit(
        suspension_id,action,old_values,new_values,reason,changed_by,changed_at
      )
      select e.id,'expired',
        jsonb_build_object(
          'status','open',
          'intended_matchday_id',e.intended_matchday_id,
          'intended_matchday_date_snapshot',e.intended_matchday_date_snapshot,
          'intended_matchday_opponent_snapshot',e.intended_matchday_opponent_snapshot
        ),
        jsonb_build_object(
          'status','expired',
          'expired_at',v_now,
          'season_id',v_s.id,
          'season_name',v_s.name,
          'player_id',e.player_id,
          'player_name',e.player_name_snapshot,
          'suspension_type',e.suspension_type,
          'closed_by',v_actor,
          'closed_by_snapshot',v_actor_name
        ),
        v_reason,v_actor,v_now
      from expired e
      returning suspension_id
    )
    select count(*) into v_n from audited;
    v_total := v_total + v_n;

    -- Offene vorzeitige Sperrausgleiche stornieren (R-12); Status und Protokoll schreibt die E05-Funktion
    v_resets := 0;
    for v_r in
      select r.id from public.matchday_early_suspension_resets r
       where r.season_id = v_s.id and r.status = 'pending' order by r.id for update
    loop
      if public.e05_transition_early_reset(v_r.id, 'cancelled', 'Automatisch storniert: Saison beendet.', v_actor) then
        v_resets := v_resets + 1;
      end if;
    end loop;
    v_resets_total := v_resets_total + v_resets;

    update public.seasons
       set is_active = false, team_name_snapshot = v_s.team_name, birth_cohorts_snapshot = v_s.birth_cohorts
     where id = v_s.id;

    -- Eine früher in E05 je Mannschaft abgeschlossene Saison behält ihren Eintrag.
    insert into public.team_season_closure_audit(
      team_id,season_id,closed_by,closed_at,reason,expired_suspensions_count,season_name_snapshot)
    values (v_s.team_id, v_s.id, v_actor, v_now, v_reason, v_n, v_s.name)
    on conflict (season_id) do nothing;

    v_teams := v_teams || jsonb_build_object(
      'team_id', v_s.team_id, 'season_id', v_s.id, 'team_name', v_s.team_name,
      'birth_cohorts', v_s.birth_cohorts, 'expired_suspensions', v_n,
      'cancelled_early_resets', v_resets);
  end loop;

  update public.club_seasons set closed_at = v_now, closed_by = v_actor where id = p_club_season_id;
  insert into public.e04_club_season_closure_log(
    club_id, club_season_id, club_season_name, start_date, end_date, closed_at, closed_by,
    fingerprint, expired_suspensions, teams)
  values (v_cs.club_id, v_cs.id, v_cs.name, v_cs.start_date, v_cs.end_date, v_now, v_actor,
          p_fingerprint, v_total, v_teams);

  if not v_marker then delete from public.e04_season_tx where txid = txid_current(); end if;
  return jsonb_build_object('club_season_id', v_cs.id, 'name', v_cs.name, 'closed_at', v_now,
                            'team_seasons', jsonb_array_length(v_teams), 'expired_suspensions', v_total,
                            'cancelled_early_resets', v_resets_total);
end;
$function$;
revoke all on function public.e04_close_club_season(uuid, text) from public, anon;
grant execute on function public.e04_close_club_season(uuid, text) to authenticated;

-- 6. Neue Vereine sofort „überführt“ (T-24) -------------------------------------------------
create function public.e04_clubs_mark_migrated()
returns trigger
language plpgsql
security definer
set search_path to 'pg_catalog', 'public'
as $function$
begin
  insert into public.club_season_migration(club_id, migrated_by) values (new.id, auth.uid())
  on conflict (club_id) do nothing;
  return null;
end;
$function$;
revoke all on function public.e04_clubs_mark_migrated() from public, anon, authenticated;
create trigger e04_clubs_mark_migrated
  after insert on public.clubs
  for each row execute function public.e04_clubs_mark_migrated();

-- 7. Postflight -------------------------------------------------------------------
do $postflight$
begin
  if exists (
    select 1 from e04_4a_before b
      join (select 'seasons' as t, md5(string_agg((to_jsonb(x) - 'team_name_snapshot' - 'birth_cohorts_snapshot')::text, '|' order by x.id)) as h, count(*) as n from public.seasons x
            union all select 'club_seasons', md5(string_agg(to_jsonb(x)::text, '|' order by x.id)), count(*) from public.club_seasons x
            union all select 'club_season_migration', md5(string_agg(to_jsonb(x)::text, '|' order by x.club_id)), count(*) from public.club_season_migration x
            union all select 'training_suspensions', md5(string_agg(to_jsonb(x)::text, '|' order by x.id)), count(*) from public.training_suspensions x
            union all select 'team_season_closure_audit', md5(string_agg(to_jsonb(x)::text, '|' order by x.id)), count(*) from public.team_season_closure_audit x) a
        on a.t = b.t
     where (a.h, a.n) is distinct from (b.h, b.n)) then
    raise exception 'E04 4a Postflight: bestehende Daten verändert';
  end if;
  if exists (select 1 from public.e04_club_season_closure_log)
     or exists (select 1 from public.seasons where team_name_snapshot is not null or birth_cohorts_snapshot is not null) then
    raise exception 'E04 4a Postflight: Protokoll oder neue Spalten nicht leer';
  end if;
  if not has_function_privilege('authenticated', 'public.e04_close_club_season(uuid,text)', 'execute')
     or not has_function_privilege('authenticated', 'public.e04_close_preview(uuid)', 'execute')
     or has_function_privilege('anon', 'public.e04_close_club_season(uuid,text)', 'execute')
     or has_function_privilege('anon', 'public.e04_close_preview(uuid)', 'execute')
     or has_function_privilege('authenticated', 'public.e04_closure_plan(uuid)', 'execute')
     or has_function_privilege('authenticated', 'public.e04_team_season_open(uuid)', 'execute')
     or has_function_privilege('authenticated', 'public.e04_assert_season_not_closed(uuid)', 'execute')
     or has_table_privilege('authenticated', 'public.e04_club_season_closure_log', 'select')
     or has_table_privilege('service_role', 'public.e04_club_season_closure_log', 'select')
     or has_table_privilege('service_role', 'public.e04_club_season_closure_log', 'delete') then
    raise exception 'E04 4a Postflight: Rechte weichen ab';
  end if;
end;
$postflight$;

commit;
