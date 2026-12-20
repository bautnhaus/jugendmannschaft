-- PROD-Fassung von 20261220200000_e21_l4_retention_run_dev.sql (Ziel: Supabase PROD qdugtpzgefpswnnqbusd).
-- Rumpf ab Zeile 3 identisch mit der DEV-Datei (siehe docs/prod-release/E21_L4_PROD_RELEASE_PLAN_2026-12-20.md).
-- E21 / D07 – Paket L4: erste echte Löschung (ENTWURF)
-- Löscht nach D07: nie angenommene Einladungen (90 Tage) und eigene Protokolle (12 Monate).
-- Konzept und Entscheidungen L4-F1 bis L4-F5: docs/e21-loeschfristen/l4/KONZEPT.md
--
--  e21_private.retention_run_l4(p_live boolean default false, p_expected jsonb default null)
--    p_live = false: Trockenlauf, zählt nur und protokolliert (mode 'dry_run').
--    p_live = true : löscht genau die Mengen, die p_expected nennt (Zahlen aus dem freigegebenen
--                    Trockenlauf). Weicht eine Zahl ab, bricht der Lauf ab und löscht nichts.
--
-- Nur für das System aufrufbar (keine Rechte für anon, authenticated, service_role).
-- Kein Zeitplan. e21_private.deleted_records bleibt leer (Konten und Protokolle stellt die
-- Wiederherstellung nicht wieder her).
-- Voraussetzung: L1 und L2.

begin;

-- 0. Vorprüfung -------------------------------------------------------------------
do $pre$
begin
  if to_regclass('e21_private.retention_runs') is null or to_regclass('e21_private.legal_holds') is null
     or to_regprocedure('e21_private.is_held(text,uuid)') is null
     or to_regclass('e21_private.account_access_end') is null then
    raise exception 'E21 L4 Vorprüfung: L1/L2 fehlt';
  end if;
  if to_regprocedure('e21_private.retention_run_l4(boolean,jsonb)') is not null then
    raise exception 'E21 L4 Vorprüfung: L4 schon ausgeführt';
  end if;
  if (select count(*) from information_schema.columns
       where table_schema = 'auth' and table_name = 'users'
         and column_name in ('id', 'invited_at', 'email_confirmed_at', 'last_sign_in_at')) <> 4 then
    raise exception 'E21 L4 Vorprüfung: auth.users ohne erwartete Spalten';
  end if;
  if to_regclass('public.club_member_roles') is null or to_regclass('public.global_user_roles') is null
     or to_regclass('public.team_members') is null or to_regclass('public.team_member_roles') is null
     or to_regclass('public.team_role_change_log') is null
     or to_regclass('ap_br02_private.restore_receipts') is null or to_regclass('ap_br02_private.restore_attempts') is null
     or to_regclass('e22_private.purge_runs') is null then
    raise exception 'E21 L4 Vorprüfung: erwartete Tabelle fehlt';
  end if;
  if (select count(*) from information_schema.columns
       where (table_schema, table_name, column_name) in (
         ('public', 'team_role_change_log', 'id'), ('public', 'team_role_change_log', 'team_id'),
         ('public', 'team_role_change_log', 'actor_user_id'), ('public', 'team_role_change_log', 'changed_at'),
         ('ap_br02_private', 'restore_receipts', 'preview_id'), ('ap_br02_private', 'restore_receipts', 'team_id'),
         ('ap_br02_private', 'restore_receipts', 'actor_user_id'), ('ap_br02_private', 'restore_receipts', 'created_at'),
         ('ap_br02_private', 'restore_attempts', 'attempt_id'), ('ap_br02_private', 'restore_attempts', 'preview_id'),
         ('ap_br02_private', 'restore_attempts', 'team_id'), ('ap_br02_private', 'restore_attempts', 'actor_user_id'),
         ('ap_br02_private', 'restore_attempts', 'committed_at'),
         ('e22_private', 'purge_runs', 'id'), ('e22_private', 'purge_runs', 'ran_at'))) <> 15 then
    raise exception 'E21 L4 Vorprüfung: erwartete Spalte fehlt';
  end if;
  -- Konto-Verweise ohne Fremdschlüssel müssen L4 bekannt sein (DB-READ-2026-12-20-04):
  -- club_member_roles (mitlöschen), team_role_change_log und superadmin_membership_backup (Spur).
end
$pre$;

-- 1. Spuren eines Kontos -------------------------------------------------------------
-- Spur = jeder Verweis auf das Konto außerhalb der Einladung selbst. Allgemein über alle
-- Fremdschlüssel auf auth.users (außer Schema auth), damit neue Tabellen automatisch zählen.
-- Ausgenommen sind nur die Zeilen, die zur Einladung gehören und mit dem Konto gehen sollen.
create function e21_private.l4_account_has_traces(p_user_id uuid)
returns boolean
language plpgsql
stable
security definer
set search_path to 'pg_catalog', 'public'
as $function$
declare
  r record;
  v_hit boolean;
begin
  for r in
    select con.conrelid::regclass as rel, a.attname as col
      from pg_constraint con
      join pg_class c on c.oid = con.conrelid
      join pg_namespace n on n.oid = c.relnamespace
      join pg_attribute a on a.attrelid = con.conrelid and a.attnum = any (con.conkey)
     where con.contype = 'f' and con.confrelid = 'auth.users'::regclass
       and n.nspname <> 'auth'
       and (n.nspname, c.relname, a.attname::text) not in (
         ('public', 'profiles', 'id'),
         ('public', 'club_members', 'user_id'),
         ('public', 'team_members', 'user_id'),
         ('public', 'team_member_roles', 'user_id'),
         ('public', 'global_user_roles', 'user_id'),
         ('public', 'user_club_context', 'user_id'),
         ('public', 'user_team_context', 'user_id'),
         ('public', 'user_notifications', 'recipient_id'),
         ('e21_private', 'account_access_end', 'user_id'))
  loop
    execute format('select exists (select 1 from %s where %I = $1)', r.rel, r.col) into v_hit using p_user_id;
    if v_hit then return true; end if;
  end loop;
  -- Verweise ohne Fremdschlüssel
  if exists (select 1 from public.team_role_change_log l where l.actor_user_id = p_user_id) then
    return true;
  end if;
  if to_regclass('ap02_release_private.superadmin_membership_backup') is not null then
    execute 'select exists (select 1 from ap02_release_private.superadmin_membership_backup where user_id = $1)'
      into v_hit using p_user_id;
    if v_hit then return true; end if;
  end if;
  return false;
end;
$function$;

-- 2. Lauf ----------------------------------------------------------------------------
create function e21_private.retention_run_l4(p_live boolean default false, p_expected jsonb default null)
returns jsonb
language plpgsql
security definer
set search_path to 'pg_catalog', 'public'
as $function$
declare
  v_start      timestamptz := clock_timestamp();
  v_cut_90d    timestamptz := now() - interval '90 days';
  v_cut_12m    timestamptz := now() - interval '12 months';
  v_users      uuid[];
  v_unklar     integer;
  v_attempts   uuid[];
  v_receipts   uuid[];
  v_roles      bigint[];
  v_e22        bigint[];
  v_e21        bigint[];
  v_n          integer;
  c            jsonb;
begin
  if p_live is null then
    raise exception 'E21 L4: p_live fehlt';
  end if;

  -- Einladungen: eingeladen vor > 90 Tagen, nie bestätigt, nie angemeldet, kein Superadmin,
  -- keine Sperre (Konto oder Mannschaft der Einladung)
  with kandidaten as (
    select u.id
      from auth.users u
     where u.invited_at is not null and u.invited_at < v_cut_90d
       and u.email_confirmed_at is null and u.last_sign_in_at is null
       and not e21_private.is_held('user', u.id)
       and not exists (select 1 from public.global_user_roles g where g.user_id = u.id and g.role = 'super_admin')
       and not exists (select 1 from public.team_member_roles t where t.user_id = u.id and e21_private.is_held('team', t.team_id))
       and not exists (select 1 from public.team_members t where t.user_id = u.id and e21_private.is_held('team', t.team_id))
       for update of u
  ), bewertet as (
    select k.id, e21_private.l4_account_has_traces(k.id) as traced from kandidaten k
  )
  select coalesce(array_agg(id order by id) filter (where not traced), '{}'),
         count(*) filter (where traced)
    into v_users, v_unklar
    from bewertet;

  -- Protokolle: 12 Monate; Sperren von Mannschaft und Konto gelten
  select coalesce(array_agg(a.attempt_id order by a.attempt_id), '{}') into v_attempts
    from ap_br02_private.restore_attempts a
   where a.committed_at < v_cut_12m
     and not e21_private.is_held('team', a.team_id) and not e21_private.is_held('user', a.actor_user_id);
  -- Beleg nur, wenn kein Versuch übrig bleibt, der darauf verweist
  select coalesce(array_agg(r.preview_id order by r.preview_id), '{}') into v_receipts
    from ap_br02_private.restore_receipts r
   where r.created_at < v_cut_12m
     and not e21_private.is_held('team', r.team_id) and not e21_private.is_held('user', r.actor_user_id)
     and not exists (select 1 from ap_br02_private.restore_attempts a
                      where a.preview_id = r.preview_id and a.attempt_id <> all (v_attempts));
  select coalesce(array_agg(l.id order by l.id), '{}') into v_roles
    from public.team_role_change_log l
   where l.changed_at < v_cut_12m and not e21_private.is_held('team', l.team_id);
  select coalesce(array_agg(p.id order by p.id), '{}') into v_e22
    from e22_private.purge_runs p where p.ran_at < v_cut_12m;
  select coalesce(array_agg(r.id order by r.id), '{}') into v_e21
    from e21_private.retention_runs r where r.ran_at < v_cut_12m;

  c := jsonb_build_object(
    'einladung_90t_loeschbar',                  cardinality(v_users),
    'einladung_unklar',                         v_unklar,
    'protokoll_12m_wiederherstellung_versuche', cardinality(v_attempts),
    'protokoll_12m_wiederherstellung_belege',   cardinality(v_receipts),
    'protokoll_12m_rollenaenderungen',          cardinality(v_roles),
    'protokoll_12m_e22_laeufe',                 cardinality(v_e22),
    'protokoll_12m_e21_laeufe',                 cardinality(v_e21));

  if p_live then
    if p_expected is null or p_expected <> c then
      raise exception 'E21 L4: Anzahl weicht von der Freigabe ab (erwartet %, gezählt %). Es wurde nichts gelöscht.',
        coalesce(p_expected::text, 'nichts'), c::text;
    end if;

    -- Reihenfolge: Versuche vor Belegen (Verweis mit RESTRICT); Rollen ohne Fremdschlüssel vor dem Konto.
    delete from ap_br02_private.restore_attempts where attempt_id = any (v_attempts);
    get diagnostics v_n = row_count;
    if v_n <> cardinality(v_attempts) then raise exception 'E21 L4: Versuche % statt %', v_n, cardinality(v_attempts); end if;
    delete from ap_br02_private.restore_receipts where preview_id = any (v_receipts);
    get diagnostics v_n = row_count;
    if v_n <> cardinality(v_receipts) then raise exception 'E21 L4: Belege % statt %', v_n, cardinality(v_receipts); end if;
    delete from public.team_role_change_log where id = any (v_roles);
    get diagnostics v_n = row_count;
    if v_n <> cardinality(v_roles) then raise exception 'E21 L4: Rollenprotokoll % statt %', v_n, cardinality(v_roles); end if;
    delete from e22_private.purge_runs where id = any (v_e22);
    get diagnostics v_n = row_count;
    if v_n <> cardinality(v_e22) then raise exception 'E21 L4: E22-Läufe % statt %', v_n, cardinality(v_e22); end if;
    delete from e21_private.retention_runs where id = any (v_e21);
    get diagnostics v_n = row_count;
    if v_n <> cardinality(v_e21) then raise exception 'E21 L4: E21-Läufe % statt %', v_n, cardinality(v_e21); end if;

    delete from public.club_member_roles where user_id = any (v_users);
    delete from auth.users where id = any (v_users);
    get diagnostics v_n = row_count;
    if v_n <> cardinality(v_users) then raise exception 'E21 L4: Konten % statt %', v_n, cardinality(v_users); end if;
  end if;

  insert into e21_private.retention_runs(mode, duration_ms, counts)
  values (case when p_live then 'live' else 'dry_run' end,
          (extract(epoch from clock_timestamp() - v_start) * 1000)::integer,
          c || jsonb_build_object('paket', 'L4'));
  return c;
end;
$function$;

revoke all on function e21_private.l4_account_has_traces(uuid)     from public, anon, authenticated, service_role;
revoke all on function e21_private.retention_run_l4(boolean, jsonb) from public, anon, authenticated, service_role;

commit;
