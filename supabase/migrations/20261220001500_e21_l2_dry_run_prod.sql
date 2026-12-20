-- PROD-Fassung von 20261220001000_e21_l2_dry_run_dev.sql (Ziel: Supabase PROD qdugtpzgefpswnnqbusd).
-- Rumpf ab Zeile 3 identisch mit der DEV-Datei (siehe docs/prod-release/E21_L2_PROD_RELEASE_PLAN_2026-12-20.md).
-- E21 / D07 – Paket L2: Trockenlauf, Protokoll, Sperren, Liste gelöschter Kennungen (ENTWURF)
-- Löscht nichts. Ändert keine App-Tabelle.
--
--  1. e21_private.retention_runs   – datensparsames Protokoll je Lauf (nur Anzahlen, D07 §4)
--  2. e21_private.legal_holds      – Sperren/Ausnahmen (D07 Zusatzregel 5): Spieler, Konto oder Mannschaft
--  3. e21_private.deleted_records  – Kennungen nach Frist gelöschter Einträge (Entscheidung T05),
--                                    bleibt bis L4 leer; Grundlage für L3 (Wiederherstellung)
--  4. e21_private.retention_dry_run() – zählt je D07-Kategorie, was fällig wäre, und protokolliert das
--
-- Aufruf nur durch das System (keine Rechte für anon/authenticated).
-- Voraussetzung: L1 (e21_private.player_retention, e21_private.account_access_end).

begin;

-- 0. Vorprüfung -------------------------------------------------------------------
do $pre$
begin
  if to_regclass('e21_private.player_retention') is null or to_regclass('e21_private.account_access_end') is null then
    raise exception 'E21 L2 Vorprüfung: L1 fehlt';
  end if;
  if to_regclass('e21_private.retention_runs') is not null then
    raise exception 'E21 L2 Vorprüfung: L2 schon ausgeführt';
  end if;
  if to_regclass('public.seasons') is null or to_regclass('public.trainings') is null or to_regclass('public.matchdays') is null
     or to_regclass('public.attendance') is null or to_regclass('public.training_responses') is null
     or to_regclass('public.training_players') is null or to_regclass('public.training_trainers') is null
     or to_regclass('public.matchday_players') is null or to_regclass('public.matchday_attendance') is null
     or to_regclass('public.matchday_trainers') is null
     or to_regclass('public.training_behavior_events') is null or to_regclass('public.training_suspensions') is null
     or to_regclass('public.team_season_closure_audit') is null
     or to_regclass('ap_br02_private.restore_receipts') is null or to_regclass('ap_br02_private.restore_attempts') is null
     or to_regclass('e22_private.purge_runs') is null then
    raise exception 'E21 L2 Vorprüfung: erwartete Tabelle fehlt';
  end if;
end
$pre$;

-- 1. Protokoll ----------------------------------------------------------------------
create table e21_private.retention_runs (
  id          bigint generated always as identity primary key,
  ran_at      timestamptz not null default now(),
  mode        text not null check (mode in ('dry_run', 'live')),
  duration_ms integer not null,
  counts      jsonb not null,
  error       text
);
comment on table e21_private.retention_runs is
  'E21/D07: Protokoll der Löschläufe. Nur Kategorie und Anzahl, keine Inhalte oder Namen.';

-- 2. Sperren / Ausnahmen (Zusatzregel 5) --------------------------------------------
create table e21_private.legal_holds (
  id          uuid primary key default gen_random_uuid(),
  scope_type  text not null check (scope_type in ('player', 'user', 'team')),
  scope_id    uuid not null,
  reason      text not null check (length(btrim(reason)) between 3 and 200),
  created_at  timestamptz not null default now(),
  created_by  text not null default current_user,
  released_at timestamptz
);
comment on table e21_private.legal_holds is
  'E21/D07 Zusatzregel 5: dokumentierte Ausnahme. Gesperrte Spieler, Konten oder Mannschaften werden nicht gelöscht. Grund kurz und ohne Personendaten.';
create index legal_holds_active on e21_private.legal_holds (scope_type, scope_id) where released_at is null;

-- 3. Gelöschte Kennungen (T05) ------------------------------------------------------
create table e21_private.deleted_records (
  table_name text not null,
  record_id  uuid not null,
  category   text not null,
  deleted_at timestamptz not null default now(),
  primary key (table_name, record_id)
);
comment on table e21_private.deleted_records is
  'E21/T05: Kennungen von Einträgen, die nach Frist gelöscht wurden. Keine Inhalte. Eine Wiederherstellung darf sie nicht zurückbringen.';

revoke all on all tables in schema e21_private from public, anon, authenticated;

-- 4. Hilfsfunktionen ----------------------------------------------------------------
create function e21_private.is_held(p_scope_type text, p_scope_id uuid)
returns boolean language sql stable security definer set search_path to 'pg_catalog', 'public' as $function$
  select exists (select 1 from e21_private.legal_holds h
                  where h.scope_type = p_scope_type and h.scope_id = p_scope_id and h.released_at is null);
$function$;

create function e21_private.is_deleted(p_table text, p_id uuid)
returns boolean language sql stable security definer set search_path to 'pg_catalog', 'public' as $function$
  select exists (select 1 from e21_private.deleted_records d where d.table_name = p_table and d.record_id = p_id);
$function$;

-- Spieler gesperrt (selbst oder über seine Mannschaft)
create function e21_private.player_held(p_player_id uuid, p_team_id uuid)
returns boolean language sql stable security definer set search_path to 'pg_catalog', 'public' as $function$
  select e21_private.is_held('player', p_player_id) or e21_private.is_held('team', p_team_id);
$function$;

-- Ende der Frist „3 volle Kalenderjahre nach Ausscheiden“: 1. Januar des 4. Folgejahres
create function e21_private.full_years_due(p_from timestamptz, p_years integer)
returns date language sql immutable set search_path to 'pg_catalog' as $function$
  select make_date(extract(year from (p_from at time zone 'Europe/Berlin'))::integer + p_years + 1, 1, 1);
$function$;

-- 5. Trockenlauf --------------------------------------------------------------------
create function e21_private.retention_dry_run()
returns jsonb
language plpgsql
security definer
set search_path to 'pg_catalog', 'public'
as $function$
declare
  v_start timestamptz := clock_timestamp();
  v_today date := (now() at time zone 'Europe/Berlin')::date;
  c jsonb := '{}'::jsonb;
  n bigint;
  v_tr uuid[];
  v_md uuid[];
begin
  -- Training: 2 Jahre nach Saisonende (D07 Zeile 2)
  v_tr := array(select t.id from public.trainings t join public.seasons s on s.id = t.season_id
                  where s.end_date is not null and s.end_date < v_today - interval '2 years'
                    and not e21_private.is_held('team', t.team_id));
  n := cardinality(v_tr);                        c := c || jsonb_build_object('training_2j_trainings', n);
  select count(*) into n from public.attendance x         where x.training_id = any(v_tr); c := c || jsonb_build_object('training_2j_anwesenheiten', n);
  select count(*) into n from public.training_responses x where x.training_id = any(v_tr); c := c || jsonb_build_object('training_2j_rueckmeldungen', n);
  select count(*) into n from public.training_players x   where x.training_id = any(v_tr); c := c || jsonb_build_object('training_2j_teameinteilungen', n);
  select count(*) into n from public.training_trainers x  where x.training_id = any(v_tr); c := c || jsonb_build_object('training_2j_trainer', n);
  select count(*) into n from public.trainings where season_id is null;  c := c || jsonb_build_object('unklar_trainings_ohne_saison', n);

  -- Spieltage, Verfügbarkeit, Nominierungen, Einsätze: 3 Jahre nach Saisonende (D07 Zeilen 3 und 4)
  v_md := array(select m.id from public.matchdays m join public.seasons s on s.id = m.season_id
                  where s.end_date is not null and s.end_date < v_today - interval '3 years'
                    and not e21_private.is_held('team', m.team_id));
  n := cardinality(v_md);                         c := c || jsonb_build_object('spieltag_3j_spieltage', n);
  select count(*) into n from public.matchday_players x    where x.matchday_id = any(v_md); c := c || jsonb_build_object('spieltag_3j_kader_einsaetze', n);
  select count(*) into n from public.matchday_attendance x where x.matchday_id = any(v_md); c := c || jsonb_build_object('spieltag_3j_anwesenheiten', n);
  select count(*) into n from public.matchday_trainers x   where x.matchday_id = any(v_md); c := c || jsonb_build_object('spieltag_3j_trainer', n);
  select count(*) into n from public.matchdays where season_id is null;  c := c || jsonb_build_object('unklar_spieltage_ohne_saison', n);

  -- Sportliche Historie: 3 Jahre nach Saisonende (D07 Zeile 4, T04)
  select count(*) into n from public.training_behavior_events e join public.seasons s on s.id = e.season_id
   where s.end_date is not null and s.end_date < v_today - interval '3 years' and not e21_private.is_held('team', e.team_id);
  c := c || jsonb_build_object('historie_3j_ereignisse', n);
  select count(*) into n from public.training_suspensions x join public.seasons s on s.id = x.season_id
   where s.end_date is not null and s.end_date < v_today - interval '3 years' and not e21_private.is_held('team', x.team_id);
  c := c || jsonb_build_object('historie_3j_sperren', n);
  select count(*) into n from public.team_season_closure_audit x join public.seasons s on s.id = x.season_id
   where s.end_date is not null and s.end_date < v_today - interval '3 years' and not e21_private.is_held('team', x.team_id);
  c := c || jsonb_build_object('historie_3j_saisonabschluesse', n);
  select count(*) into n from public.training_behavior_events where season_id is null; c := c || jsonb_build_object('unklar_ereignisse_ohne_saison', n);

  -- Fotos: 30 Tage nach Ausscheiden (D07 Zeile 5, T03)
  select count(*) into n from public.players p join e21_private.player_retention r on r.player_id = p.id
   where r.deactivated_at < now() - interval '30 days' and (p.photo_path is not null or p.photo_data is not null)
     and not e21_private.player_held(p.id, p.team_id);
  c := c || jsonb_build_object('foto_30t_nach_ausscheiden', n);

  -- Notizen: spätestens 30 Tage nach Ausscheiden bzw. 12 Monate nach letzter Änderung (D07 Zeile 6)
  select count(*) into n from public.players p join e21_private.player_retention r on r.player_id = p.id
   where coalesce(btrim(p.notes), '') <> '' and not e21_private.player_held(p.id, p.team_id)
     and (r.deactivated_at < now() - interval '30 days' or r.notes_updated_at < now() - interval '12 months');
  c := c || jsonb_build_object('notiz_faellig', n);

  -- Spieler-Stammdaten: 3 volle Kalenderjahre nach Ausscheiden (D07 Zeile 1)
  select count(*) into n from public.players p join e21_private.player_retention r on r.player_id = p.id
   where r.deactivated_at is not null and v_today >= e21_private.full_years_due(r.deactivated_at, 3)
     and not e21_private.player_held(p.id, p.team_id);
  c := c || jsonb_build_object('spieler_3_kalenderjahre', n);

  -- Konten: 30 Tage nach Ende der letzten Berechtigung (D07 Zeile 7)
  select count(*) into n from e21_private.account_access_end a
   where a.access_ended_at < now() - interval '30 days' and not e21_private.is_held('user', a.user_id);
  c := c || jsonb_build_object('konto_30t_ohne_berechtigung', n);

  -- Einladungen: 90 Tage, nie angenommen (D07 Zeile 8)
  select count(*) into n from auth.users u
   where u.invited_at is not null and u.email_confirmed_at is null and u.invited_at < now() - interval '90 days'
     and not e21_private.is_held('user', u.id);
  c := c || jsonb_build_object('einladung_90t_nicht_angenommen', n);

  -- Eigene Protokolle: 12 Monate (D07 Zeile 10)
  select count(*) into n from ap_br02_private.restore_receipts where created_at   < now() - interval '12 months'; c := c || jsonb_build_object('protokoll_12m_wiederherstellung_belege', n);
  select count(*) into n from ap_br02_private.restore_attempts where committed_at < now() - interval '12 months'; c := c || jsonb_build_object('protokoll_12m_wiederherstellung_versuche', n);
  select count(*) into n from e22_private.purge_runs           where ran_at       < now() - interval '12 months'; c := c || jsonb_build_object('protokoll_12m_e22_laeufe', n);
  select count(*) into n from e21_private.retention_runs       where ran_at       < now() - interval '12 months'; c := c || jsonb_build_object('protokoll_12m_e21_laeufe', n);

  -- Übersicht
  select count(*) into n from e21_private.legal_holds where released_at is null; c := c || jsonb_build_object('sperren_aktiv', n);
  select count(*) into n from e21_private.deleted_records;                     c := c || jsonb_build_object('geloeschte_kennungen', n);

  insert into e21_private.retention_runs(mode, duration_ms, counts)
  values ('dry_run', (extract(epoch from clock_timestamp() - v_start) * 1000)::integer, c);
  return c;
end;
$function$;

revoke all on function e21_private.is_held(text, uuid)             from public, anon, authenticated;
revoke all on function e21_private.is_deleted(text, uuid)          from public, anon, authenticated;
revoke all on function e21_private.player_held(uuid, uuid)         from public, anon, authenticated;
revoke all on function e21_private.full_years_due(timestamptz, integer) from public, anon, authenticated;
revoke all on function e21_private.retention_dry_run()             from public, anon, authenticated;

commit;
