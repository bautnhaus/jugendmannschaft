-- E04 Paket 4a: lesende Vorprüfung (nur SELECT, ändert nichts). Vor der Ausführung in DEV/PROD einzeln freigeben.
-- Prüft die Voraussetzungen und ob jede Textstelle, die 4a anpasst, genau einmal vorkommt.
-- Erwartet: voraussetzungen = true, paket_4a_vorhanden = false, abweichende_funktionen = [], geprueft = 11.
with stelle(sig, alt) as (values
('public.award_training_behavior_event(uuid,uuid,text,text)',
$old$    select s.id,s.name into v_season_id,v_season_name
    from public.seasons s
    where s.id=v_training_season_id and s.team_id=v_team_id and s.is_active is true;
$old$),
('public.schedule_early_suspension_reset(uuid,uuid,text)',
$old$  if not exists (
    select 1 from public.seasons s
    where s.id=v_matchday.season_id and s.team_id=v_matchday.team_id
      and s.is_active is true
  ) then
$old$),
('public.correct_suspension(uuid,uuid,text)',
$old$  perform public.e05_assert_suspension_correction_permission(
    v_suspension.team_id, v_actor
  );
$old$),
('public.grant_suspension_exception(uuid,uuid,text)',
$old$  if v_suspension.player_id is not null then
    perform 1 from public.players p where p.id=v_suspension.player_id for update;
$old$),
('public.revoke_suspension_exception(uuid,text)',
$old$  if v_exception.player_id is not null then
    perform pg_advisory_xact_lock(hashtextextended(v_exception.player_id::text,0));
$old$),
('public.correct_training_behavior_event(uuid,text,text)',
$old$  perform public.e05_assert_suspension_correction_permission(
    v_event.team_id, v_actor
  );
$old$),
('public.cancel_early_suspension_reset(uuid,text)',
$old$  select * into v_reset from public.matchday_early_suspension_resets
  where id=p_reset_id for update;
$old$),
('public.serve_matchday_suspensions(uuid)',
$old$  if v_match_status is distinct from 'done' then
$old$),
('public.close_team_season(uuid,text)',
$old$  if not v_season.is_active then
$old$),
('public.e04_revert_club_migration(uuid)',
$old$  -- Mannschaftssaisons, die es vorher nicht gab (bei der Überführung oder danach entstanden)
$old$),
('public.e04_club_season_hints(uuid)',
$old$  return v_hints;
$old$)
), befund as (
  select s.sig, p.oid is not null as da,
         case when p.oid is null then 0
              else (length(pg_get_functiondef(p.oid)) - length(replace(pg_get_functiondef(p.oid), s.alt, ''))) / length(s.alt) end as treffer
    from stelle s left join pg_proc p on p.oid = to_regprocedure(s.sig)
)
select jsonb_build_object(
  'voraussetzungen', to_regclass('public.e04_club_migration_log') is not null
     and to_regclass('public.club_season_migration') is not null
     and to_regprocedure('public.e04_internal_in_progress()') is not null
     and to_regprocedure('e21_private.l7_null_allowed(jsonb,jsonb,text[])') is not null
     and to_regprocedure('public.e05_transition_early_reset(uuid,text,text,uuid)') is not null,
  'paket_4a_vorhanden', to_regclass('public.e04_club_season_closure_log') is not null
     or to_regprocedure('public.e04_close_club_season(uuid,text)') is not null,
  'geprueft', (select count(*) from befund),
  'abweichende_funktionen', (select coalesce(jsonb_agg(jsonb_build_object('funktion', sig, 'vorhanden', da, 'treffer', treffer)), '[]'::jsonb)
                               from befund where treffer <> 1),
  'vereine', (select count(*) from public.clubs),
  'ueberfuehrte_vereine', (select count(*) from public.club_season_migration),
  'vereinssaisons', (select count(*) from public.club_seasons),
  'abgeschlossene_vereinssaisons', (select count(*) from public.club_seasons where closed_at is not null),
  'mannschaftssaisons', (select count(*) from public.seasons),
  'offene_sperren', (select count(*) from public.training_suspensions where status = 'open'),
  'offene_sperrausgleiche', (select count(*) from public.matchday_early_suspension_resets where status = 'pending')
) as ergebnis;
