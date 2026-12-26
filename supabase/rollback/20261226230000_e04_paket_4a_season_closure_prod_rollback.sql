-- PROD-Fassung von 20261226091837_e04_paket_4a_season_closure_dev_rollback.sql (Ziel: Supabase PROD qdugtpzgefpswnnqbusd).
-- Rumpf ab Zeile 3 identisch mit der DEV-Datei (siehe docs/prod-release/E04_PAKET_4_PROD_RELEASE_PLAN_2026-12-26.md).
-- E04 Paket 4a: Rückweg der Migration (entfernt alle Objekte aus 4a). ENTWURF.
-- Nur nach ausdrücklicher Freigabe ausführen. Verweigert, sobald eine Vereinssaison abgeschlossen ist:
-- Ein Abschluss ist endgültig (R-13), danach darf der Schutz nicht mehr entfallen.
-- Vereine, die seit 4a neu angelegt und dabei als „überführt“ gekennzeichnet wurden, bleiben es.

begin;

do $preflight$
begin
  if to_regclass('public.e04_club_season_closure_log') is null then
    raise exception 'E04 4a Rückweg: 4a ist nicht vorhanden';
  end if;
  if exists (select 1 from public.e04_club_season_closure_log) then
    raise exception 'E04 4a Rückweg: Es gibt abgeschlossene Vereinssaisons; Rückweg abgelehnt';
  end if;
end;
$preflight$;

-- Bestehende Funktionen: dieselben Textstellen zurück auf den Stand vor 4a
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
$old$    perform public.e04_assert_season_not_closed(v_training_season_id);  -- E04 Paket 4a
    select s.id,s.name into v_season_id,v_season_name
    from public.seasons s
    where s.id=v_training_season_id and s.team_id=v_team_id and public.e04_team_season_open(s.id);  -- E04 Paket 4a
$old$,
$new$    select s.id,s.name into v_season_id,v_season_name
    from public.seasons s
    where s.id=v_training_season_id and s.team_id=v_team_id and s.is_active is true;
$new$),
    -- Vorzeitiger Sperrausgleich: „Saison offen“ statt „aktiv“ (T-18)
    ('public.schedule_early_suspension_reset(uuid,uuid,text)',
$old$  perform public.e04_assert_season_not_closed(v_matchday.season_id);  -- E04 Paket 4a
  if not exists (
    select 1 from public.seasons s
    where s.id=v_matchday.season_id and s.team_id=v_matchday.team_id
      and public.e04_team_season_open(s.id)  -- E04 Paket 4a
  ) then
$old$,
$new$  if not exists (
    select 1 from public.seasons s
    where s.id=v_matchday.season_id and s.team_id=v_matchday.team_id
      and s.is_active is true
  ) then
$new$),
    -- Sperre umlegen: nach dem Abschluss gesperrt (R-12)
    ('public.correct_suspension(uuid,uuid,text)',
$old$  perform public.e05_assert_suspension_correction_permission(
    v_suspension.team_id, v_actor
  );
  perform public.e04_assert_season_not_closed(v_suspension.season_id);  -- E04 Paket 4a
$old$,
$new$  perform public.e05_assert_suspension_correction_permission(
    v_suspension.team_id, v_actor
  );
$new$),
    -- Sperrausnahme erteilen: nach dem Abschluss gesperrt (R-12)
    ('public.grant_suspension_exception(uuid,uuid,text)',
$old$  perform public.e04_assert_season_not_closed(v_suspension.season_id);  -- E04 Paket 4a
  if v_suspension.player_id is not null then
    perform 1 from public.players p where p.id=v_suspension.player_id for update;
$old$,
$new$  if v_suspension.player_id is not null then
    perform 1 from public.players p where p.id=v_suspension.player_id for update;
$new$),
    -- Sperrausnahme zurücknehmen: nach dem Abschluss gesperrt (R-12)
    ('public.revoke_suspension_exception(uuid,text)',
$old$  perform public.e04_assert_season_not_closed((select s.season_id from public.training_suspensions s where s.id=v_exception.suspension_id));  -- E04 Paket 4a
  if v_exception.player_id is not null then
    perform pg_advisory_xact_lock(hashtextextended(v_exception.player_id::text,0));
$old$,
$new$  if v_exception.player_id is not null then
    perform pg_advisory_xact_lock(hashtextextended(v_exception.player_id::text,0));
$new$),
    -- Karte stornieren/wiederherstellen: nach dem Abschluss gesperrt (R-12)
    ('public.correct_training_behavior_event(uuid,text,text)',
$old$  perform public.e05_assert_suspension_correction_permission(
    v_event.team_id, v_actor
  );
  perform public.e04_assert_season_not_closed(v_event.season_id);  -- E04 Paket 4a
$old$,
$new$  perform public.e05_assert_suspension_correction_permission(
    v_event.team_id, v_actor
  );
$new$),
    -- Vorzeitigen Sperrausgleich stornieren: nach dem Abschluss gesperrt (R-12)
    ('public.cancel_early_suspension_reset(uuid,text)',
$old$  perform public.e04_assert_season_not_closed((select r.season_id from public.matchday_early_suspension_resets r where r.id=p_reset_id));  -- E04 Paket 4a
  select * into v_reset from public.matchday_early_suspension_resets
  where id=p_reset_id for update;
$old$,
$new$  select * into v_reset from public.matchday_early_suspension_resets
  where id=p_reset_id for update;
$new$),
    -- Sperren ableisten: nach dem Abschluss gesperrt (R-12)
    ('public.serve_matchday_suspensions(uuid)',
$old$  perform public.e04_assert_season_not_closed(v_match_season_id);  -- E04 Paket 4a
  if v_match_status is distinct from 'done' then
$old$,
$new$  if v_match_status is distinct from 'done' then
$new$),
    -- Abschluss je Mannschaft: in überführten Vereinen gesperrt (T-19)
    ('public.close_team_season(uuid,text)',
$old$  if public.e04_club_is_migrated((select t.club_id from public.teams t where t.id=v_season.team_id)) then  -- E04 Paket 4a
    raise exception 'Saisons schließt der Vereinsadmin im Vereinsbereich ab.' using errcode='EA415';
  end if;
  if not v_season.is_active then
$old$,
$new$  if not v_season.is_active then
$new$),
    -- Rücknahme der Überführung (3a): nicht mehr nach einem Abschluss (R-13)
    ('public.e04_revert_club_migration(uuid)',
$old$  if exists (select 1 from public.e04_club_season_closure_log l where l.club_id = p_club_id) then  -- E04 Paket 4a
    raise exception 'E04 Rücknahme abgelehnt: Der Verein hat bereits eine Saison abgeschlossen';
  end if;
  -- Mannschaftssaisons, die es vorher nicht gab (bei der Überführung oder danach entstanden)
$old$,
$new$  -- Mannschaftssaisons, die es vorher nicht gab (bei der Überführung oder danach entstanden)
$new$),
    -- Hinweis „Saison beendet, Abschluss offen“ (Konzept 3.4, AK-07)
    ('public.e04_club_season_hints(uuid)',
$old$  v_hints := v_hints || coalesce((  -- E04 Paket 4a
    select jsonb_agg(jsonb_build_object('code', 'closure_due', 'club_season_id', c.id,
                                        'season_name', c.name, 'end_date', c.end_date) order by c.end_date)
      from public.club_seasons c
     where c.club_id = p_club_id and c.end_date < v_today and c.closed_at is null), '[]'::jsonb);
  return v_hints;
$old$,
$new$  return v_hints;
$new$)
  ) v(sig, old_text, new_text)
  loop
    if to_regprocedure(r.sig) is null then
      raise exception 'E04 4a Rückweg: Funktion % fehlt', r.sig;
    end if;
    select pg_get_functiondef(p.oid), p.proowner::text || coalesce(p.proacl::text, '-') into v_def, v_acl_before
      from pg_proc p where p.oid = r.sig::regprocedure;
    if (length(v_def) - length(replace(v_def, r.old_text, ''))) <> length(r.old_text) then
      raise exception 'E04 4a Rückweg: % weicht vom erwarteten Stand ab (Textstelle nicht genau einmal gefunden)', r.sig;
    end if;
    execute replace(v_def, r.old_text, r.new_text);
    select p.proowner::text || coalesce(p.proacl::text, '-') into v_acl_after
      from pg_proc p where p.oid = r.sig::regprocedure;
    if v_acl_after is distinct from v_acl_before then
      raise exception 'E04 4a Rückweg: Rechte von % verändert', r.sig;
    end if;
  end loop;
end;
$patch$;

drop trigger e04_clubs_mark_migrated on public.clubs;
drop function public.e04_clubs_mark_migrated();
drop function public.e04_close_club_season(uuid, text);
drop function public.e04_close_preview(uuid);
drop function public.e04_closure_plan(uuid);
drop function public.e04_assert_season_not_closed(uuid);
drop function public.e04_team_season_open(uuid);
drop table public.e04_club_season_closure_log;
drop function public.e04_reject_closure_log_mutation();
drop trigger e04_seasons_closed_guard on public.seasons;
drop function public.e04_seasons_closed_guard();
alter table public.seasons drop column team_name_snapshot, drop column birth_cohorts_snapshot;

commit;
