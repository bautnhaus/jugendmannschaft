-- PROD-Fassung von 20261220013000_e21_l3_restore_skip_deleted_dev.sql (Ziel: Supabase PROD qdugtpzgefpswnnqbusd).
-- Rumpf ab Zeile 3 identisch mit der DEV-Datei (siehe docs/prod-release/E21_L3_PROD_RELEASE_PLAN_2026-12-20.md).
-- E21 / D07 – Paket L3: Wiederherstellung bringt nach Ablauf der Löschfrist Gelöschtes nicht zurück (ENTWURF)
-- Entscheidung T05. Löscht nichts. Ändert keine App-Daten und nicht die Wiederherstellungs-Funktion.
--
--  1. public.e21_restore_deleted_ids(uuid[]) – für die Vorschau (nur service_role): welche der übergebenen
--     Kennungen stehen in e21_private.deleted_records? Liefert nur Treffer (Tabelle + Kennung).
--  2. e21_private.guard_not_deleted() + Trigger e21_guard_not_deleted (BEFORE INSERT) auf den 18 Tabellen
--     mit eigener Kennung, die die Wiederherstellung schreibt: Eine gelöschte Kennung kann nie wieder
--     eingefügt werden (Sicherheitsnetz, auch für veraltete Vorschauen).
--  3. Index auf deleted_records(record_id) für die Abfrage der Vorschau.
--
-- Reihenfolge: erst diese Migration, dann Edge Function ap-br02-restore-preview (ruft 1. auf).
-- Voraussetzung: L2 (e21_private.deleted_records).

begin;

-- 0. Vorprüfung -------------------------------------------------------------------
do $pre$
declare
  v_table text;
begin
  if to_regclass('e21_private.deleted_records') is null then
    raise exception 'E21 L3 Vorprüfung: L2 fehlt';
  end if;
  if to_regprocedure('public.e21_restore_deleted_ids(uuid[])') is not null
     or to_regprocedure('e21_private.guard_not_deleted()') is not null
     or exists (select 1 from pg_trigger where tgname = 'e21_guard_not_deleted') then
    raise exception 'E21 L3 Vorprüfung: L3 schon ausgeführt';
  end if;
  foreach v_table in array array['positions','players','seasons','training_series','trainings','matchdays',
    'training_behavior_events','training_suspensions','training_suspension_exceptions',
    'matchday_early_suspension_resets','matchday_nomination_reminders',
    'training_behavior_event_audit','training_suspension_audit','matchday_early_suspension_reset_audit',
    'matchday_nomination_reminder_audit','team_season_closure_audit',
    'player_team_memberships','player_team_transfers'] loop
    if not exists (select 1 from information_schema.columns
                    where table_schema = 'public' and table_name = v_table
                      and column_name = 'id' and data_type = 'uuid') then
      raise exception 'E21 L3 Vorprüfung: Tabelle public.% fehlt oder hat keine uuid-Kennung', v_table;
    end if;
  end loop;
end
$pre$;

-- 1. Abfrage für die Vorschau ----------------------------------------------------------
create index deleted_records_record_id on e21_private.deleted_records (record_id);

create function public.e21_restore_deleted_ids(p_ids uuid[])
returns table (table_name text, record_id uuid)
language plpgsql
stable
security definer
set search_path to 'pg_catalog'
as $function$
begin
  if cardinality(p_ids) > 5000 then
    raise exception 'E21_RESTORE_LOOKUP_TOO_LARGE' using errcode = '22023';
  end if;
  return query
    select d.table_name, d.record_id
      from e21_private.deleted_records d
     where d.record_id = any(coalesce(p_ids, '{}'::uuid[]))
     order by d.table_name, d.record_id;
end;
$function$;
comment on function public.e21_restore_deleted_ids(uuid[]) is
  'E21 L3 (T05): Für die Vorschau der Wiederherstellung. Nennt von den übergebenen Kennungen die, die nach Ablauf der Löschfrist gelöscht wurden. Nur service_role.';
revoke all on function public.e21_restore_deleted_ids(uuid[]) from public, anon, authenticated;
grant execute on function public.e21_restore_deleted_ids(uuid[]) to service_role;

-- 2. Sicherheitsnetz -------------------------------------------------------------------
create function e21_private.guard_not_deleted()
returns trigger
language plpgsql
security definer
set search_path to 'pg_catalog'
as $function$
begin
  -- Fehlt die Liste (Rückbau von L2), gibt es nichts zu prüfen.
  if to_regclass('e21_private.deleted_records') is null then
    return new;
  end if;
  if exists (select 1 from e21_private.deleted_records d
              where d.table_name = tg_table_name and d.record_id = new.id) then
    raise exception 'E21_RECORD_DELETED_BY_RETENTION' using errcode = '23514',
      detail = 'Dieser Eintrag wurde nach Ablauf der Löschfrist gelöscht und darf nicht zurückkommen.';
  end if;
  return new;
end;
$function$;
comment on function e21_private.guard_not_deleted() is
  'E21 L3 (T05): Verhindert, dass ein nach Ablauf der Löschfrist gelöschter Eintrag mit derselben Kennung wieder eingefügt wird.';
revoke all on function e21_private.guard_not_deleted() from public, anon, authenticated;

do $triggers$
declare
  v_table text;
begin
  foreach v_table in array array['positions','players','seasons','training_series','trainings','matchdays',
    'training_behavior_events','training_suspensions','training_suspension_exceptions',
    'matchday_early_suspension_resets','matchday_nomination_reminders',
    'training_behavior_event_audit','training_suspension_audit','matchday_early_suspension_reset_audit',
    'matchday_nomination_reminder_audit','team_season_closure_audit',
    'player_team_memberships','player_team_transfers'] loop
    execute format('create trigger e21_guard_not_deleted before insert on public.%I '
                   'for each row execute function e21_private.guard_not_deleted()', v_table);
  end loop;
end
$triggers$;

-- 3. Nachprüfung ------------------------------------------------------------------------
do $post$
begin
  if (select count(*) from pg_trigger where tgname = 'e21_guard_not_deleted' and tgenabled = 'O') <> 18 then
    raise exception 'E21 L3 Nachprüfung: nicht alle 18 Trigger aktiv';
  end if;
  if has_function_privilege('anon', 'public.e21_restore_deleted_ids(uuid[])', 'execute')
     or has_function_privilege('authenticated', 'public.e21_restore_deleted_ids(uuid[])', 'execute')
     or not has_function_privilege('service_role', 'public.e21_restore_deleted_ids(uuid[])', 'execute')
     or has_function_privilege('anon', 'e21_private.guard_not_deleted()', 'execute')
     or has_function_privilege('authenticated', 'e21_private.guard_not_deleted()', 'execute') then
    raise exception 'E21 L3 Nachprüfung: Ausführungsrechte weichen ab';
  end if;
end
$post$;

commit;
