-- E04 Paket 5a: lesende Vorprüfung (nur SELECT, ändert nichts). Vor der Ausführung in DEV/PROD einzeln freigeben.
-- Erwartet: voraussetzungen = true, paket_5a_vorhanden = false, abweichende_stellen = [], geprueft = 6.
with stelle(sig, alt) as (values
('public.e24_transfer_players(uuid[],uuid)', 'FUNCTION public.e24_transfer_players(p_player_ids uuid[], p_target_team_id uuid)'),
('public.e24_transfer_players(uuid[],uuid)', 'v_batch uuid := gen_random_uuid();'),
('public.e24_transfer_players(uuid[],uuid)', 'order by (x ->> ''player_id'') loop'),
('public.e04_close_preview(uuid)', E'    ''fingerprint'', md5(v_plan::text));\n'),
('public.e04_club_season_hints(uuid)', E'  return v_hints;\n'),
('public.e04_delete_club_season(uuid)', E'  delete from public.club_seasons where id = p_id;\n')
), befund as (
  select s.sig, s.alt,
         case when p.oid is null then 0
              else (length(pg_get_functiondef(p.oid)) - length(replace(pg_get_functiondef(p.oid), s.alt, ''))) / length(s.alt) end as treffer
    from stelle s left join pg_proc p on p.oid = to_regprocedure(s.sig)
)
select jsonb_build_object(
  'voraussetzungen', to_regclass('public.e04_club_season_closure_log') is not null
     and to_regclass('public.player_team_transfers') is not null
     and to_regprocedure('public.e24_transfer_plan(uuid[],uuid,timestamptz)') is not null
     and to_regprocedure('public.e24_person_player_ids(uuid)') is not null
     and to_regprocedure('e21_private.l7_null_allowed(jsonb,jsonb,text[])') is not null,
  'paket_5a_vorhanden', to_regclass('public.e04_season_plan_entries') is not null
     or to_regprocedure('public.e24_transfer_players_in_batch(uuid[],uuid,uuid)') is not null,
  'geprueft', (select count(*) from befund),
  'abweichende_stellen', (select coalesce(jsonb_agg(jsonb_build_object('funktion', sig, 'stelle', alt, 'treffer', treffer)), '[]'::jsonb)
                            from befund where treffer <> 1),
  'vereinssaisons', (select count(*) from public.club_seasons),
  'aktive_spieler', (select count(*) from public.players where active),
  'wechselprotokoll', (select count(*) from public.player_team_transfers),
  'inaktive_mannschaften_mit_aktiven_spielern', (select count(distinct t.id) from public.teams t join public.players p on p.team_id = t.id and p.active where not t.active)
) as ergebnis;
