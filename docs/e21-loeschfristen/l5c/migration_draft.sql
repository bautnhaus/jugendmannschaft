-- E21 / D07 – Paket L5c: Karten, Sterne und Sperren 3 Monate nach Saisonende löschen (ENTWURF)
-- Entscheidungen K1 bis K5 (27.12.2026): docs/e21-loeschfristen/l5c/README.md
-- Nur nach ausdrücklicher Freigabe ausführen, zuerst ausschließlich in Supabase DEV.
-- Voraussetzung: E05 (Pakete 1–10), E04 4a, E21 L2, L3, L7 und Wochenprüfung.
--
--  1. e21_private.retention_run_l5c(p_live, p_expected): zählt (Standard) oder löscht genau die
--     freigegebenen Mengen. Weicht eine Zahl ab, bricht der Lauf ab und löscht nichts.
--     Fällig: ab dem Tag nach „Saisonende + 3 Monate“, Saison abgeschlossen (K2), keine Löschsperre
--     für Spieler oder Mannschaft. Karte, Sperre, Ausnahme und Protokolle gehen nur gemeinsam.
--     Nur gezählt (unklar): Saison trotz Frist nicht abgeschlossen, ohne Saisonende, oder Karte und
--     Sperre passen nicht zusammen.
--  2. Ausnahmeweg (K4): Drei Protokolle erlauben das Löschen genau der Zeilen, die dieser Lauf in
--     DIESER Transaktion löscht. Jedes andere Löschen und Ändern bleibt verboten.
--  3. L2-Trockenlauf: zählt Karten und Sperren nicht mehr nach 3 Jahren, dafür das Protokoll
--     zum Saisonabschluss im Verein (3 Jahre, K3). Wochenprüfung: ruft L5c mit auf.
-- Gelöschte Kennungen kommen in e21_private.deleted_records (Schutz gegen Rückkehr aus L3).
-- Kein Zeitplan. Die Migration selbst löscht nichts.

begin;

-- 0. Vorprüfung -------------------------------------------------------------------
do $pre$
declare
  r record;
  v text;
begin
  if to_regprocedure('e21_private.retention_dry_run()') is null or to_regprocedure('e21_private.is_held(text,uuid)') is null
     or to_regclass('e21_private.deleted_records') is null or to_regprocedure('e21_private.guard_not_deleted()') is null
     or to_regprocedure('e21_private.l7_null_allowed(jsonb,jsonb,text[])') is null
     or to_regprocedure('public.e21_weekly_check()') is null
     or to_regclass('public.e04_club_season_closure_log') is null then
    raise exception 'E21 L5c Vorprüfung: L2, L3, L7, Wochenprüfung oder E04 4a fehlt';
  end if;
  if to_regprocedure('e21_private.retention_run_l5c(boolean,jsonb)') is not null
     or to_regclass('e21_private.l5c_deleting') is not null then
    raise exception 'E21 L5c Vorprüfung: L5c schon ausgeführt';
  end if;
  if (select count(*) from information_schema.columns where table_schema = 'public' and (table_name, column_name) in (
        ('training_behavior_events','season_id'), ('training_behavior_events','team_id'), ('training_behavior_events','player_id'),
        ('training_suspensions','season_id'), ('training_suspensions','team_id'), ('training_suspensions','player_id'),
        ('training_suspensions','source_event_id'), ('training_suspension_exceptions','suspension_id'),
        ('training_suspension_audit','suspension_id'), ('training_suspension_audit','exception_id'),
        ('training_behavior_event_audit','event_id'), ('matchday_early_suspension_reset_audit','reset_id'),
        ('matchday_early_suspension_resets','season_id'), ('matchday_early_suspension_resets','team_id'),
        ('matchday_early_suspension_resets','player_id'), ('seasons','end_date'), ('seasons','club_season_id'),
        ('club_seasons','closed_at'), ('team_season_closure_audit','season_id'), ('e04_club_season_closure_log','end_date'))) <> 20 then
    raise exception 'E21 L5c Vorprüfung: Spalten weichen vom erwarteten Stand ab';
  end if;
  -- Genau die bekannten Verweise auf die vier Haupttabellen; ein neuer Verweis muss erst geprüft werden
  select string_agg(x, ', ' order by x) into v from (
    select c.conrelid::regclass::text || '.' || a.attname || '>' || c.confrelid::regclass::text as x
      from pg_constraint c join pg_attribute a on a.attrelid = c.conrelid and a.attnum = any (c.conkey)
     where c.contype = 'f' and c.confrelid in ('public.training_behavior_events'::regclass, 'public.training_suspensions'::regclass,
             'public.training_suspension_exceptions'::regclass, 'public.matchday_early_suspension_resets'::regclass,
             'public.training_behavior_event_audit'::regclass, 'public.training_suspension_audit'::regclass,
             'public.matchday_early_suspension_reset_audit'::regclass)) q;
  if v is distinct from 'matchday_early_suspension_reset_audit.reset_id>matchday_early_suspension_resets, '
       || 'training_behavior_event_audit.event_id>training_behavior_events, '
       || 'training_suspension_audit.exception_id>training_suspension_exceptions, '
       || 'training_suspension_audit.suspension_id>training_suspensions, '
       || 'training_suspension_exceptions.suspension_id>training_suspensions, '
       || 'training_suspensions.source_event_id>training_behavior_events' then
    raise exception 'E21 L5c Vorprüfung: Verweise weichen ab: %', coalesce(v, 'keine');
  end if;
  -- Beim Löschen dürfen nur die drei bekannten Schutz-Trigger laufen, in der Form nach L7
  select string_agg(t.tgrelid::regclass::text || '.' || t.tgname || ':' || p.proname, ', ' order by t.tgrelid::regclass::text) into v
    from pg_trigger t join pg_proc p on p.oid = t.tgfoid
   where not t.tgisinternal and t.tgtype & 8 = 8
     and t.tgrelid in ('public.training_behavior_events'::regclass, 'public.training_suspensions'::regclass,
             'public.training_suspension_exceptions'::regclass, 'public.matchday_early_suspension_resets'::regclass,
             'public.training_behavior_event_audit'::regclass, 'public.training_suspension_audit'::regclass,
             'public.matchday_early_suspension_reset_audit'::regclass);
  if v is distinct from 'matchday_early_suspension_reset_audit.matchday_early_suspension_reset_audit_no_delete:e05_reject_early_reset_audit_mutation, '
       || 'training_behavior_event_audit.training_behavior_event_audit_no_delete:e05_reject_event_audit_mutation, '
       || 'training_suspension_audit.training_suspension_audit_no_delete:e05_reject_suspension_audit_mutation' then
    raise exception 'E21 L5c Vorprüfung: Lösch-Trigger weichen ab: %', coalesce(v, 'keine');
  end if;
  -- Schutz gegen Rückkehr (L3) auf allen sieben Tabellen
  for r in select unnest(array['training_behavior_events','training_suspensions','training_suspension_exceptions',
             'matchday_early_suspension_resets','training_behavior_event_audit','training_suspension_audit',
             'matchday_early_suspension_reset_audit']) as tab loop
    if not exists (select 1 from pg_trigger t where t.tgrelid = ('public.' || r.tab)::regclass
                    and t.tgname = 'e21_guard_not_deleted' and t.tgenabled = 'O') then
      raise exception 'E21 L5c Vorprüfung: Schutz gegen Rückkehr fehlt auf %', r.tab;
    end if;
  end loop;
end
$pre$;

-- 1. Ausnahmeweg für drei Protokolle (K4) ---------------------------------------------
create table e21_private.l5c_deleting (
  xact       bigint not null,
  table_name text   not null,
  record_id  uuid   not null,
  primary key (xact, table_name, record_id)
);
comment on table e21_private.l5c_deleting is
  'E21 L5c: Protokollzeilen, die der Löschlauf in der laufenden Transaktion löscht. Nur kurzzeitig gefüllt.';
revoke all on table e21_private.l5c_deleting from public, anon, authenticated, service_role;

create function e21_private.l5c_delete_allowed(p_table text, p_id uuid)
returns boolean
language sql
stable
security definer
set search_path to 'pg_catalog'
as $function$
  select exists (select 1 from e21_private.l5c_deleting d
                  where d.xact = txid_current() and d.table_name = p_table and d.record_id = p_id);
$function$;
revoke all on function e21_private.l5c_delete_allowed(text, uuid) from public, anon, authenticated, service_role;
-- Wie bei L7: Die Bedingung läuft mit den Rechten dessen, der löscht. Sie ist nur im Löschlauf wahr.
grant execute on function e21_private.l5c_delete_allowed(text, uuid) to public;

drop trigger training_behavior_event_audit_no_delete on public.training_behavior_event_audit;
create trigger training_behavior_event_audit_no_delete
  before delete on public.training_behavior_event_audit
  for each row when (not e21_private.l5c_delete_allowed('training_behavior_event_audit', old.id))
  execute function public.e05_reject_event_audit_mutation();

drop trigger training_suspension_audit_no_delete on public.training_suspension_audit;
create trigger training_suspension_audit_no_delete
  before delete on public.training_suspension_audit
  for each row when (not e21_private.l5c_delete_allowed('training_suspension_audit', old.id))
  execute function public.e05_reject_suspension_audit_mutation();

drop trigger matchday_early_suspension_reset_audit_no_delete on public.matchday_early_suspension_reset_audit;
create trigger matchday_early_suspension_reset_audit_no_delete
  before delete on public.matchday_early_suspension_reset_audit
  for each row when (not e21_private.l5c_delete_allowed('matchday_early_suspension_reset_audit', old.id))
  execute function public.e05_reject_early_reset_audit_mutation();

-- 2. Stand eines Eintrags --------------------------------------------------------------
-- gesperrt | ohne_ende | frist (läuft noch) | offen (Frist um, Saison nicht abgeschlossen) | faellig
create function e21_private.l5c_state(p_season_id uuid, p_team_id uuid, p_player_id uuid)
returns text
language sql
stable
security definer
set search_path to 'pg_catalog', 'public'
as $function$
  select case
    when e21_private.is_held('team', p_team_id)
      or (p_player_id is not null and e21_private.is_held('player', p_player_id)) then 'gesperrt'
    when s.end_date is null then 'ohne_ende'
    when (s.end_date + interval '3 months')::date >= (now() at time zone 'Europe/Berlin')::date then 'frist'
    when cs.closed_at is null
      and not exists (select 1 from public.team_season_closure_audit a where a.season_id = s.id) then 'offen'
    else 'faellig' end
    from (select p_season_id as id) x
    left join public.seasons s on s.id = x.id
    left join public.club_seasons cs on cs.id = s.club_season_id;
$function$;
revoke all on function e21_private.l5c_state(uuid, uuid, uuid) from public, anon, authenticated, service_role;

-- 3. Lauf ------------------------------------------------------------------------------
create function e21_private.retention_run_l5c(p_live boolean default false, p_expected jsonb default null)
returns jsonb
language plpgsql
security definer
set search_path to 'pg_catalog', 'public'
set lock_timeout to '10s'
as $function$
declare
  v_start      timestamptz := clock_timestamp();
  v_events     uuid[];
  v_sus        uuid[];
  v_exc        uuid[];
  v_res        uuid[];
  v_ev_audit   uuid[];
  v_sus_audit  uuid[];
  v_res_audit  uuid[];
  v_link       integer;
  v_open       integer;
  v_no_end     integer;
  v_n          integer;
  c            jsonb;
begin
  if p_live is null then
    raise exception 'E21 L5c: p_live fehlt';
  end if;
  if p_live then
    -- Zwischen Zählen und Löschen darf nichts dazukommen, auch keine Löschsperre
    lock table e21_private.legal_holds, public.training_behavior_events, public.training_suspensions,
      public.training_suspension_exceptions, public.matchday_early_suspension_resets, public.training_behavior_event_audit,
      public.training_suspension_audit, public.matchday_early_suspension_reset_audit in share row exclusive mode;
  end if;

  with ev as materialized (
    select e.id, e.season_id, e21_private.l5c_state(e.season_id, e.team_id, e.player_id) as state from public.training_behavior_events e
  ), su as materialized (
    select s.id, s.season_id, s.source_event_id, e21_private.l5c_state(s.season_id, s.team_id, s.player_id) as state from public.training_suspensions s
  ), re as materialized (
    select r.id, r.season_id, e21_private.l5c_state(r.season_id, r.team_id, r.player_id) as state from public.matchday_early_suspension_resets r
  ), ok as (  -- Karte nur, wenn auch jede Sperre daraus fällig ist
    select ev.id from ev where ev.state = 'faellig'
       and not exists (select 1 from su where su.source_event_id = ev.id and su.state <> 'faellig')
  ), alle as (
    select season_id, state from ev union all select season_id, state from su union all select season_id, state from re
  )
  select (select coalesce(array_agg(id order by id), '{}') from ok),
         (select coalesce(array_agg(su.id order by su.id), '{}') from su join ok on ok.id = su.source_event_id),
         (select coalesce(array_agg(id order by id), '{}') from re where state = 'faellig'),
         (select count(*) from ev where ev.state = 'faellig' and not exists (select 1 from ok where ok.id = ev.id)
             and not exists (select 1 from su where su.source_event_id = ev.id and su.state = 'gesperrt'))
         + (select count(*) from su join ev on ev.id = su.source_event_id
             where su.state = 'faellig' and ev.state not in ('faellig', 'gesperrt')),
         (select count(distinct season_id) from alle where state = 'offen'),
         (select count(distinct season_id) from alle where state = 'ohne_ende')
    into v_events, v_sus, v_res, v_link, v_open, v_no_end;

  select coalesce(array_agg(x.id order by x.id), '{}') into v_exc
    from public.training_suspension_exceptions x where x.suspension_id = any (v_sus);
  select coalesce(array_agg(a.id order by a.id), '{}') into v_sus_audit
    from public.training_suspension_audit a where a.suspension_id = any (v_sus) or a.exception_id = any (v_exc);
  select coalesce(array_agg(a.id order by a.id), '{}') into v_ev_audit
    from public.training_behavior_event_audit a where a.event_id = any (v_events);
  select coalesce(array_agg(a.id order by a.id), '{}') into v_res_audit
    from public.matchday_early_suspension_reset_audit a where a.reset_id = any (v_res);

  c := jsonb_build_object(
    'karten_sterne_3m',             cardinality(v_events),
    'karten_sterne_protokoll_3m',   cardinality(v_ev_audit),
    'sperren_3m',                   cardinality(v_sus),
    'sperren_protokoll_3m',         cardinality(v_sus_audit),
    'sperrausnahmen_3m',            cardinality(v_exc),
    'sperrausgleiche_3m',           cardinality(v_res),
    'sperrausgleich_protokoll_3m',  cardinality(v_res_audit),
    'unklar_saison_nicht_abgeschlossen', v_open,
    'unklar_saison_ohne_ende',      v_no_end,
    'unklar_karte_sperre',          v_link);

  if not p_live then
    insert into e21_private.retention_runs(mode, duration_ms, counts)
    values ('dry_run', (extract(epoch from clock_timestamp() - v_start) * 1000)::integer, c || jsonb_build_object('paket', 'L5c'));
    return c;
  end if;

  if p_expected is null or p_expected <> c then
    raise exception 'E21 L5c: Anzahl weicht von der Freigabe ab (erwartet %, gezählt %). Es wurde nichts gelöscht.',
      coalesce(p_expected::text, 'nichts'), c::text;
  end if;

  insert into e21_private.deleted_records(table_name, record_id, category)
  select t, i, 'karten_sperren_3m' from (
    select 'training_behavior_events' as t, unnest(v_events) as i
    union all select 'training_suspensions', unnest(v_sus)
    union all select 'training_suspension_exceptions', unnest(v_exc)
    union all select 'matchday_early_suspension_resets', unnest(v_res)
    union all select 'training_behavior_event_audit', unnest(v_ev_audit)
    union all select 'training_suspension_audit', unnest(v_sus_audit)
    union all select 'matchday_early_suspension_reset_audit', unnest(v_res_audit)) q;
  insert into e21_private.l5c_deleting(xact, table_name, record_id)
  select txid_current(), t, i from (
    select 'training_behavior_event_audit' as t, unnest(v_ev_audit) as i
    union all select 'training_suspension_audit', unnest(v_sus_audit)
    union all select 'matchday_early_suspension_reset_audit', unnest(v_res_audit)) q;

  delete from public.training_suspension_audit where id = any (v_sus_audit);
  get diagnostics v_n = row_count;
  if v_n <> cardinality(v_sus_audit) then raise exception 'E21 L5c: Sperr-Protokoll % statt %', v_n, cardinality(v_sus_audit); end if;
  delete from public.training_suspension_exceptions where id = any (v_exc);
  get diagnostics v_n = row_count;
  if v_n <> cardinality(v_exc) then raise exception 'E21 L5c: Ausnahmen % statt %', v_n, cardinality(v_exc); end if;
  delete from public.matchday_early_suspension_reset_audit where id = any (v_res_audit);
  get diagnostics v_n = row_count;
  if v_n <> cardinality(v_res_audit) then raise exception 'E21 L5c: Ausgleich-Protokoll % statt %', v_n, cardinality(v_res_audit); end if;
  delete from public.matchday_early_suspension_resets where id = any (v_res);
  get diagnostics v_n = row_count;
  if v_n <> cardinality(v_res) then raise exception 'E21 L5c: Ausgleiche % statt %', v_n, cardinality(v_res); end if;
  delete from public.training_suspensions where id = any (v_sus);
  get diagnostics v_n = row_count;
  if v_n <> cardinality(v_sus) then raise exception 'E21 L5c: Sperren % statt %', v_n, cardinality(v_sus); end if;
  delete from public.training_behavior_event_audit where id = any (v_ev_audit);
  get diagnostics v_n = row_count;
  if v_n <> cardinality(v_ev_audit) then raise exception 'E21 L5c: Karten-Protokoll % statt %', v_n, cardinality(v_ev_audit); end if;
  delete from public.training_behavior_events where id = any (v_events);
  get diagnostics v_n = row_count;
  if v_n <> cardinality(v_events) then raise exception 'E21 L5c: Karten und Sterne % statt %', v_n, cardinality(v_events); end if;

  delete from e21_private.l5c_deleting where xact = txid_current();
  insert into e21_private.retention_runs(mode, duration_ms, counts)
  values ('live', (extract(epoch from clock_timestamp() - v_start) * 1000)::integer, c || jsonb_build_object('paket', 'L5c'));
  return c;
end;
$function$;
comment on function e21_private.retention_run_l5c(boolean, jsonb) is
  'E21 L5c: Karten, Sterne und Sperren samt Protokollen 3 Monate nach Saisonende. Ohne Angabe nur zählen; löschen nur mit den freigegebenen Zahlen.';
revoke all on function e21_private.retention_run_l5c(boolean, jsonb) from public, anon, authenticated, service_role;

-- 4. Trockenlauf L2 und Wochenprüfung: je genau eine Textstelle ändern -----------------------
do $patch$
declare
  r record;
  v_def text;
  v_acl text;
begin
  for r in select * from (values
    ('e21_private.retention_dry_run()',
$old$  select count(*) into n from public.training_behavior_events e join public.seasons s on s.id = e.season_id
   where s.end_date is not null and s.end_date < v_today - interval '3 years' and not e21_private.is_held('team', e.team_id);
  c := c || jsonb_build_object('historie_3j_ereignisse', n);
  select count(*) into n from public.training_suspensions x join public.seasons s on s.id = x.season_id
   where s.end_date is not null and s.end_date < v_today - interval '3 years' and not e21_private.is_held('team', x.team_id);
  c := c || jsonb_build_object('historie_3j_sperren', n);
$old$,
$new$  -- E21 L5c: Karten, Sterne und Sperren zählt retention_run_l5c (3 Monate nach Saisonende)
  select count(*) into n from public.e04_club_season_closure_log x where x.end_date < v_today - interval '3 years';
  c := c || jsonb_build_object('historie_3j_vereinsabschluesse', n);
$new$),
    ('public.e21_weekly_check()',
$old$    e21_private.retention_run_l4(false, null),
$old$,
$new$    e21_private.retention_run_l4(false, null),
    e21_private.retention_run_l5c(false, null),
$new$)
  ) v(sig, old_text, new_text)
  loop
    select pg_get_functiondef(p.oid), p.proowner::text || coalesce(p.proacl::text, '-') into v_def, v_acl
      from pg_proc p where p.oid = r.sig::regprocedure;
    if length(v_def) - length(replace(v_def, r.old_text, '')) <> length(r.old_text) then
      raise exception 'E21 L5c Migration: % weicht vom erwarteten Stand ab (Textstelle nicht genau einmal gefunden)', r.sig;
    end if;
    execute replace(v_def, r.old_text, r.new_text);
    if (select p.proowner::text || coalesce(p.proacl::text, '-') from pg_proc p where p.oid = r.sig::regprocedure) is distinct from v_acl then
      raise exception 'E21 L5c Migration: Rechte von % verändert', r.sig;
    end if;
  end loop;
end
$patch$;

commit;
