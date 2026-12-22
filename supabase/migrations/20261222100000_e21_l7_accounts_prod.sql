-- PROD-Fassung von 20261221200000_e21_l7_accounts_dev.sql (Ziel: Supabase PROD qdugtpzgefpswnnqbusd).
-- Rumpf ab Zeile 3 identisch mit der DEV-Datei (siehe docs/prod-release/E21_L7_PROD_RELEASE_PLAN_2026-12-22.md).
-- E21 / D07 – Paket L7: Konten löschen (ENTWURF)
-- Konzept und Entscheidungen L7-F1 bis L7-F10: docs/e21-loeschfristen/l7/KONZEPT.md
-- DEV-Lesen: DB-READ-2026-12-21-04.
--
--  1. Ausnahmeweg (L7-F4): Fünf schreibgeschützte Protokolle erlauben beim Ändern genau eine
--     Ausnahme – den Verweis auf ein Konto zu leeren, das die L7-Löschfunktion in DIESER
--     Transaktion löscht (Liste e21_private.l7_deleting, nur vom System beschreibbar).
--     Jede andere Änderung und jedes Löschen bleibt verboten; die Schutzfunktionen bleiben unverändert.
--     player_team_transfers erlaubt das Leeren schon selbst (E24) und bleibt unverändert.
--  2. Wiederherstellungs-Protokolle (L7-F5): actor_user_id darf leer sein. Die L7-Löschfunktion
--     leert den Verweis vor dem Löschen des Kontos; das Protokoll bleibt bis zu seinen 12 Monaten (L4).
--     Die Verknüpfung (ON DELETE RESTRICT) bleibt; jeder andere Löschweg wird weiter verweigert.
--  3. public.e21_l7_plan(p_live, p_expected) und public.e21_l7_finish(...): nur für die Edge Function
--     e21-retention-accounts (service_role). Erst löscht die Edge Function die Profilbilder,
--     dann löscht finish die Konten (L7-F6, L7-F7).
--
-- Fällig (Konto): ohne Berechtigung seit mehr als 30 Tagen (L1 account_access_end), heute ohne
--   jede Berechtigung, nicht gesperrt, nicht in der Superadmin-Sicherung (L7-F8).
-- Nur gezählt (konto_unklar): ohne Fristdatum, ohne Berechtigung, keine offene Einladung (L7-F1),
--   oder fällig, aber in der Superadmin-Sicherung (L7-F8).
-- Profilbilder: alle Dateien im Ordner eines fälligen Kontos (profilbild_konto); außerdem ersetzte
--   Bilder: älter als 30 Tage, ohne Verweis aus profiles.avatar_url, nicht im Ordner eines
--   fälligen oder gesperrten Kontos (profilbild_verwaist). Kein Zeitplan.

begin;

-- 0. Vorprüfung -------------------------------------------------------------------
do $pre$
declare
  r record;
begin
  if to_regclass('e21_private.account_access_end') is null or to_regclass('e21_private.retention_runs') is null
     or to_regprocedure('e21_private.is_held(text,uuid)') is null
     or to_regprocedure('e21_private.has_any_access(uuid)') is null then
    raise exception 'E21 L7 Vorprüfung: L1/L2 fehlt';
  end if;
  if to_regclass('e21_private.l7_deleting') is not null
     or to_regprocedure('public.e21_l7_plan(boolean,jsonb)') is not null then
    raise exception 'E21 L7 Vorprüfung: L7 schon ausgeführt';
  end if;
  if (select count(*) from information_schema.columns where table_schema = 'auth' and table_name = 'users'
       and column_name in ('id', 'invited_at', 'email_confirmed_at', 'last_sign_in_at')) <> 4
     or (select count(*) from information_schema.columns where table_schema = 'public' and table_name = 'profiles'
       and column_name in ('id', 'avatar_url')) <> 2
     or (select count(*) from information_schema.columns where table_schema = 'storage' and table_name = 'objects'
       and column_name in ('bucket_id', 'name', 'created_at')) <> 3 then
    raise exception 'E21 L7 Vorprüfung: Spalten von auth.users, profiles oder storage.objects fehlen';
  end if;
  if to_regclass('ap02_release_private.superadmin_membership_backup') is null then
    raise exception 'E21 L7 Vorprüfung: Superadmin-Sicherungstabelle fehlt (Plan prüft sie fest)';
  end if;
  -- Schreibschutz je Zeile in der Form nach L4a/E05 und Verweis „leeren“ auf auth.users
  for r in select * from (values
      ('public.team_season_closure_audit',             'team_season_closure_audit_no_update_delete',             'e05_reject_season_closure_audit_mutation',         'closed_by'),
      ('public.matchday_early_suspension_reset_audit', 'matchday_early_suspension_reset_audit_no_update_delete', 'e05_reject_early_reset_audit_mutation',            'changed_by'),
      ('public.matchday_nomination_reminder_audit',    'matchday_nomination_reminder_audit_no_update_delete',    'epic23_reject_nomination_reminder_audit_mutation', 'changed_by'),
      ('public.training_behavior_event_audit',         'training_behavior_event_audit_no_update_delete',         'e05_reject_event_audit_mutation',                  'changed_by'),
      ('public.training_suspension_audit',             'training_suspension_audit_no_update_delete',             'e05_reject_suspension_audit_mutation',             'changed_by')
    ) v(tab, trg, fn, col)
  loop
    if to_regclass(r.tab) is null then
      raise exception 'E21 L7 Vorprüfung: Tabelle % fehlt', r.tab;
    end if;
    if not exists (select 1 from pg_trigger t join pg_proc p on p.oid = t.tgfoid
                    where t.tgrelid = r.tab::regclass and t.tgname = r.trg and not t.tgisinternal
                      and p.proname = r.fn
                      and t.tgtype & 1 = 1 and t.tgtype & 2 = 2           -- je Zeile, BEFORE
                      and t.tgtype & (8 | 16) = (8 | 16) and t.tgtype & 32 = 0) then  -- delete, update
      raise exception 'E21 L7 Vorprüfung: Schutz % auf % nicht in der erwarteten Form', r.trg, r.tab;
    end if;
    if not exists (select 1 from pg_constraint c join pg_attribute a on a.attrelid = c.conrelid and a.attnum = c.conkey[1]
                    where c.contype = 'f' and c.conrelid = r.tab::regclass and c.confrelid = 'auth.users'::regclass
                      and c.confdeltype = 'n' and a.attname = r.col and cardinality(c.conkey) = 1) then
      raise exception 'E21 L7 Vorprüfung: Verweis %.% auf Konten (leeren) fehlt', r.tab, r.col;
    end if;
  end loop;
  if (select count(*) from pg_constraint c join pg_attribute a on a.attrelid = c.conrelid and a.attnum = c.conkey[1]
       where c.contype = 'f' and c.confrelid = 'auth.users'::regclass and c.confdeltype = 'r' and a.attname = 'actor_user_id'
         and c.conrelid in ('ap_br02_private.restore_attempts'::regclass, 'ap_br02_private.restore_receipts'::regclass)) <> 2 then
    raise exception 'E21 L7 Vorprüfung: Wiederherstellungs-Protokolle nicht in der erwarteten Form';
  end if;
end
$pre$;

-- 1. Ausnahmeweg für fünf Protokolle (L7-F4) ----------------------------------------
create table e21_private.l7_deleting (
  xact    bigint not null,
  user_id uuid   not null,
  primary key (xact, user_id)
);
comment on table e21_private.l7_deleting is
  'E21 L7: Konten, die die Löschfunktion in der laufenden Transaktion löscht. Nur kurzzeitig gefüllt.';
revoke all on table e21_private.l7_deleting from public, anon, authenticated, service_role;

-- Wahr nur, wenn genau die Spalten p_cols von einem Konto der laufenden L7-Löschung auf leer gesetzt
-- werden und sonst nichts geändert wird.
create function e21_private.l7_null_allowed(p_old jsonb, p_new jsonb, p_cols text[])
returns boolean
language plpgsql
stable
security definer
set search_path to 'pg_catalog', 'public'
as $function$
declare
  v_col text;
  v_changed boolean := false;
begin
  if p_old is null or p_new is null or p_cols is null then
    return false;
  end if;
  if (p_old - p_cols) is distinct from (p_new - p_cols) then
    return false;
  end if;
  foreach v_col in array p_cols loop
    if (p_new -> v_col) is distinct from (p_old -> v_col) then
      if (p_new -> v_col) <> 'null'::jsonb or jsonb_typeof(p_old -> v_col) <> 'string' then
        return false;
      end if;
      if not exists (select 1 from e21_private.l7_deleting d
                      where d.xact = txid_current() and d.user_id::text = (p_old ->> v_col)) then
        return false;
      end if;
      v_changed := true;
    end if;
  end loop;
  return v_changed;
end;
$function$;
revoke all on function e21_private.l7_null_allowed(jsonb, jsonb, text[]) from public, anon, authenticated, service_role;
-- Die Bedingung des Schutz-Triggers läuft mit den Rechten dessen, der ändert. Sie verrät nichts und
-- ist nur während der L7-Löschung wahr. (Kein Schemarecht nötig: der Trigger kennt die Funktion
-- über ihre Kennung.) Ohne dieses Recht käme bei jedem Änderungsversuch eine andere Fehlermeldung.
grant execute on function e21_private.l7_null_allowed(jsonb, jsonb, text[]) to public;

-- je Tabelle: Löschen wie bisher verboten; Ändern verboten außer im Ausnahmeweg
drop trigger team_season_closure_audit_no_update_delete on public.team_season_closure_audit;
create trigger team_season_closure_audit_no_delete
  before delete on public.team_season_closure_audit
  for each row execute function public.e05_reject_season_closure_audit_mutation();
create trigger team_season_closure_audit_no_update
  before update on public.team_season_closure_audit
  for each row when (not e21_private.l7_null_allowed(to_jsonb(old), to_jsonb(new), array['closed_by']))
  execute function public.e05_reject_season_closure_audit_mutation();

drop trigger matchday_early_suspension_reset_audit_no_update_delete on public.matchday_early_suspension_reset_audit;
create trigger matchday_early_suspension_reset_audit_no_delete
  before delete on public.matchday_early_suspension_reset_audit
  for each row execute function public.e05_reject_early_reset_audit_mutation();
create trigger matchday_early_suspension_reset_audit_no_update
  before update on public.matchday_early_suspension_reset_audit
  for each row when (not e21_private.l7_null_allowed(to_jsonb(old), to_jsonb(new), array['changed_by']))
  execute function public.e05_reject_early_reset_audit_mutation();

drop trigger matchday_nomination_reminder_audit_no_update_delete on public.matchday_nomination_reminder_audit;
create trigger matchday_nomination_reminder_audit_no_delete
  before delete on public.matchday_nomination_reminder_audit
  for each row execute function public.epic23_reject_nomination_reminder_audit_mutation();
create trigger matchday_nomination_reminder_audit_no_update
  before update on public.matchday_nomination_reminder_audit
  for each row when (not e21_private.l7_null_allowed(to_jsonb(old), to_jsonb(new), array['changed_by']))
  execute function public.epic23_reject_nomination_reminder_audit_mutation();

drop trigger training_behavior_event_audit_no_update_delete on public.training_behavior_event_audit;
create trigger training_behavior_event_audit_no_delete
  before delete on public.training_behavior_event_audit
  for each row execute function public.e05_reject_event_audit_mutation();
create trigger training_behavior_event_audit_no_update
  before update on public.training_behavior_event_audit
  for each row when (not e21_private.l7_null_allowed(to_jsonb(old), to_jsonb(new), array['changed_by']))
  execute function public.e05_reject_event_audit_mutation();

drop trigger training_suspension_audit_no_update_delete on public.training_suspension_audit;
create trigger training_suspension_audit_no_delete
  before delete on public.training_suspension_audit
  for each row execute function public.e05_reject_suspension_audit_mutation();
create trigger training_suspension_audit_no_update
  before update on public.training_suspension_audit
  for each row when (not e21_private.l7_null_allowed(to_jsonb(old), to_jsonb(new), array['changed_by']))
  execute function public.e05_reject_suspension_audit_mutation();

-- 2. Wiederherstellungs-Protokolle: Verweis darf leer sein (L7-F5) -----------------------
alter table ap_br02_private.restore_attempts alter column actor_user_id drop not null;
alter table ap_br02_private.restore_receipts alter column actor_user_id drop not null;

-- 3. Hilfsfunktion: fällige Konten -----------------------------------------------------
create function e21_private.l7_account_due(p_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path to 'pg_catalog', 'public'
as $function$
  select exists (select 1 from e21_private.account_access_end e
                  where e.user_id = p_user_id and e.access_ended_at < now() - interval '30 days')
     and exists (select 1 from auth.users u where u.id = p_user_id)
     and not e21_private.has_any_access(p_user_id)
     and not e21_private.is_held('user', p_user_id)
     and not exists (select 1 from ap02_release_private.superadmin_membership_backup b where b.user_id = p_user_id);
$function$;
revoke all on function e21_private.l7_account_due(uuid) from public, anon, authenticated, service_role;

-- 4. Plan für die Edge Function --------------------------------------------------------
create function public.e21_l7_plan(p_live boolean default false, p_expected jsonb default null)
returns jsonb
language plpgsql
security definer
set search_path to 'pg_catalog', 'public'
as $function$
declare
  v_due      uuid[];
  v_unklar   integer;
  v_accounts jsonb;
  v_files    integer;
  v_orphans  text[];
  c          jsonb;
begin
  if p_live is null then
    raise exception 'E21 L7: p_live fehlt';
  end if;

  select coalesce(array_agg(u.id order by u.id), '{}') into v_due
    from auth.users u where e21_private.l7_account_due(u.id);

  select count(*) into v_unklar from auth.users u
   where not e21_private.is_held('user', u.id)
     and not e21_private.has_any_access(u.id)
     and (   (not exists (select 1 from e21_private.account_access_end e where e.user_id = u.id)
              and (u.email_confirmed_at is not null or u.last_sign_in_at is not null))
          or (exists (select 1 from e21_private.account_access_end e
                       where e.user_id = u.id and e.access_ended_at < now() - interval '30 days')
              and exists (select 1 from ap02_release_private.superadmin_membership_backup b where b.user_id = u.id)));

  select coalesce(jsonb_agg(jsonb_build_object('id', d.id, 'files',
           coalesce((select jsonb_agg(o.name order by o.name) from storage.objects o
                      where o.bucket_id = 'profile-avatars' and split_part(o.name, '/', 1) = d.id::text), '[]'::jsonb))
           order by d.id), '[]'::jsonb)
    into v_accounts
    from unnest(v_due) d(id);
  select coalesce(sum(jsonb_array_length(a -> 'files')), 0) into v_files from jsonb_array_elements(v_accounts) a;

  select coalesce(array_agg(o.name order by o.name), '{}') into v_orphans
    from storage.objects o
   where o.bucket_id = 'profile-avatars' and o.created_at < now() - interval '30 days'
     and not exists (select 1 from public.profiles p where p.avatar_url = o.name)
     and split_part(o.name, '/', 1) <> all (select d::text from unnest(v_due) d)
     and not exists (select 1 from e21_private.legal_holds h
                      where h.released_at is null and h.scope_type = 'user'
                        and h.scope_id::text = split_part(o.name, '/', 1));

  c := jsonb_build_object('konto_faellig', cardinality(v_due), 'konto_unklar', v_unklar,
                          'profilbild_konto', v_files, 'profilbild_verwaist', cardinality(v_orphans));

  if not p_live then
    insert into e21_private.retention_runs(mode, duration_ms, counts)
    values ('dry_run', 0, c || jsonb_build_object('paket', 'L7'));
    return jsonb_build_object('counts', c);
  end if;

  if p_expected is null or p_expected <> c then
    raise exception 'E21 L7: Anzahl weicht von der Freigabe ab (erwartet %, gezählt %). Es wurde nichts gelöscht.',
      coalesce(p_expected::text, 'nichts'), c::text;
  end if;
  return jsonb_build_object('counts', c, 'accounts', v_accounts, 'orphans', to_jsonb(v_orphans));
end;
$function$;

-- 5. Abschluss: Konten löschen, deren Profilbilder gelöscht sind -------------------------
create function public.e21_l7_finish(p_accounts uuid[], p_account_files integer, p_orphans text[],
                                     p_counts jsonb, p_failed integer default 0)
returns jsonb
language plpgsql
security definer
set search_path to 'pg_catalog', 'public'
as $function$
declare
  v_del     uuid[];
  v_skip    uuid[];
  v_n       integer;
  r         jsonb;
begin
  if p_accounts is null or p_account_files is null or p_account_files < 0 or p_counts is null
     or p_failed is null or p_failed < 0 then
    raise exception 'E21 L7: Abschluss unvollständig';
  end if;

  -- Zur Sicherheit erneut prüfen: nur Konten, die jetzt noch fällig sind.
  select coalesce(array_agg(a order by a), '{}') into v_del
    from (select distinct a from unnest(p_accounts) a) x where e21_private.l7_account_due(a);
  select coalesce(array_agg(a order by a), '{}') into v_skip
    from (select distinct a from unnest(p_accounts) a) x where a <> all (v_del);

  insert into e21_private.l7_deleting(xact, user_id) select txid_current(), a from unnest(v_del) a;

  -- Wiederherstellungs-Protokolle: erst Versuche, dann Belege (gemeinsame Verknüpfung, L7-F5)
  update ap_br02_private.restore_attempts set actor_user_id = null where actor_user_id = any (v_del);
  update ap_br02_private.restore_receipts set actor_user_id = null where actor_user_id = any (v_del);
  -- Vereinsrollen haben keine feste Verknüpfung (L4); bei fälligen Konten gibt es keine, zur Sicherheit:
  delete from public.club_member_roles where user_id = any (v_del);

  delete from auth.users where id = any (v_del);
  get diagnostics v_n = row_count;
  if v_n <> cardinality(v_del) then
    raise exception 'E21 L7: Konten % statt %', v_n, cardinality(v_del);
  end if;
  delete from e21_private.l7_deleting where xact = txid_current();

  -- Übersprungene Konten (inzwischen nicht mehr fällig): Verweis auf ein gelöschtes Bild leeren.
  update public.profiles p set avatar_url = null
   where p.id = any (v_skip) and p.avatar_url is not null
     and not exists (select 1 from storage.objects o where o.bucket_id = 'profile-avatars' and o.name = p.avatar_url);

  r := jsonb_build_object(
    'konto_geloescht', cardinality(v_del),
    'konto_uebersprungen', cardinality(v_skip),
    'profilbild_konto_geloescht', p_account_files,
    'profilbild_verwaist_geloescht', coalesce(cardinality(p_orphans), 0),
    'fehler', p_failed);
  insert into e21_private.retention_runs(mode, duration_ms, counts, error)
  values ('live', 0, p_counts || r || jsonb_build_object('paket', 'L7'),
          case when p_failed > 0 then 'Dateien nicht gelöscht: ' || p_failed end);
  return r;
end;
$function$;

revoke all on function public.e21_l7_plan(boolean, jsonb)                              from public, anon, authenticated;
revoke all on function public.e21_l7_finish(uuid[], integer, text[], jsonb, integer)    from public, anon, authenticated;
grant execute on function public.e21_l7_plan(boolean, jsonb)                           to service_role;
grant execute on function public.e21_l7_finish(uuid[], integer, text[], jsonb, integer) to service_role;

commit;
