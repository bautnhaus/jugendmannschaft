-- PROD-Fassung von 20261229113049_e04_paket_5c_plan_retention_dev_rollback.sql (Ziel: Supabase PROD qdugtpzgefpswnnqbusd).
-- Rumpf ab Zeile 3 identisch mit der DEV-Datei (siehe docs/prod-release/E04_PAKET_5_PROD_RELEASE_PLAN_2026-12-29.md).
-- E04 Paket 5c: Rückweg (ENTWURF)
-- Nur nach ausdrücklicher Freigabe ausführen. Entfernt nur 5c. Muss VOR dem Rückweg von 5a laufen.
-- Abgelehnt, sobald 5c echt gelöscht hat: Der Merker „hier wurden Wechsel ausgeführt“ ginge sonst verloren.

begin;

do $pre$
begin
  if to_regprocedure('e21_private.retention_run_e04_plan(boolean,jsonb)') is null then
    raise exception 'E04 5c Rückweg: 5c ist nicht vorhanden';
  end if;
  if exists (select 1 from e21_private.e04_executed_seasons)
     or exists (select 1 from e21_private.retention_runs where mode = 'live' and counts ->> 'paket' = 'E04-5c') then
    raise exception 'E04 5c Rückweg: abgelehnt, 5c hat bereits gelöscht';
  end if;
end;
$pre$;

drop trigger e04_plan_log_no_delete on public.e04_season_plan_log;
create trigger e04_plan_log_no_delete
  before delete on public.e04_season_plan_log
  for each row execute function public.e04_reject_plan_log_mutation();

do $patch$
declare
  r record;
  v_def text;
  v_acl text;
begin
  for r in select * from (values
    ('public.e04_delete_club_season(uuid)',
$new$  if exists (select 1 from public.e04_season_plan_log l where l.club_season_id = p_id) then
$new$,
$old$  if exists (select 1 from public.e04_season_plan_log l where l.club_season_id = p_id)
     or exists (select 1 from e21_private.e04_executed_seasons x where x.club_season_id = p_id) then  -- E04 Paket 5c
$old$),
    ('public.e21_weekly_check()',
$new$    public.e21_l7_plan(false, null) -> 'counts'];
$new$,
$old$    public.e21_l7_plan(false, null) -> 'counts',
    e21_private.retention_run_e04_plan(false, null)];
$old$)
  ) v(sig, new_text, old_text)
  loop
    select pg_get_functiondef(p.oid), p.proowner::text || coalesce(p.proacl::text, '-') into v_def, v_acl
      from pg_proc p where p.oid = r.sig::regprocedure;
    if length(v_def) - length(replace(v_def, r.old_text, '')) <> length(r.old_text) then
      raise exception 'E04 5c Rückweg: % weicht vom erwarteten Stand ab (Textstelle nicht genau einmal gefunden)', r.sig;
    end if;
    execute replace(v_def, r.old_text, r.new_text);
    if (select p.proowner::text || coalesce(p.proacl::text, '-') from pg_proc p where p.oid = r.sig::regprocedure) is distinct from v_acl then
      raise exception 'E04 5c Rückweg: Rechte von % verändert', r.sig;
    end if;
  end loop;
end;
$patch$;

drop function e21_private.retention_run_e04_plan(boolean, jsonb);
drop function e21_private.e04_plan_log_delete_allowed(uuid);
drop table e21_private.e04_plan_log_deleting;
drop table e21_private.e04_executed_seasons;

commit;
