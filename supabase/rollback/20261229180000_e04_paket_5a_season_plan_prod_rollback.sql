-- PROD-Fassung von 20261227125210_e04_paket_5a_season_plan_dev_rollback.sql (Ziel: Supabase PROD qdugtpzgefpswnnqbusd).
-- Rumpf ab Zeile 3 identisch mit der DEV-Datei (siehe docs/prod-release/E04_PAKET_5_PROD_RELEASE_PLAN_2026-12-29.md).
-- E04 Paket 5a: Rückweg der Migration (entfernt alle Objekte aus 5a). ENTWURF.
-- Nur nach ausdrücklicher Freigabe ausführen. Verweigert, sobald eine Ausführung protokolliert ist
-- oder noch Wechsel geplant sind. Vorher die App (5b) zurücksetzen.

begin;

do $preflight$
begin
  if to_regclass('public.e04_season_plan_log') is null then
    raise exception 'E04 5a Rückweg: 5a ist nicht vorhanden';
  end if;
  lock table public.e04_season_plan_entries, public.e04_season_plan_log in access exclusive mode;
  if exists (select 1 from public.e04_season_plan_log) then
    raise exception 'E04 5a Rückweg: Es wurden bereits geplante Wechsel ausgeführt; Rückweg abgelehnt';
  end if;
  if exists (select 1 from public.e04_season_plan_entries) then
    raise exception 'E04 5a Rückweg: Es sind noch Wechsel geplant; Rückweg abgelehnt';
  end if;
end;
$preflight$;

-- E24-Wechsel wortgleich wie vor 5a
do $e24$
declare
  r record;
  v_def text := pg_get_functiondef('public.e24_transfer_players_in_batch(uuid[],uuid,uuid)'::regprocedure);
begin
  for r in select * from (values
    ('FUNCTION public.e24_transfer_players_in_batch(p_player_ids uuid[], p_target_team_id uuid, p_batch_id uuid)',
     'FUNCTION public.e24_transfer_players(p_player_ids uuid[], p_target_team_id uuid)'),
    ('v_batch uuid := p_batch_id;', 'v_batch uuid := gen_random_uuid();'),
    ('order by (x ->> ''kind'') <> ''return'', (x ->> ''player_id'') loop', 'order by (x ->> ''player_id'') loop')
  ) v(old_text, new_text)
  loop
    if (length(v_def) - length(replace(v_def, r.old_text, ''))) <> length(r.old_text) then
      raise exception 'E04 5a Rückweg: e24_transfer_players_in_batch weicht vom erwarteten Stand ab';
    end if;
    v_def := replace(v_def, r.old_text, r.new_text);
  end loop;
  execute v_def;
end;
$e24$;

-- E04-Funktionen: dieselben Textstellen zurück auf den Stand vor 5a
do $patch$
declare
  r record;
  v_def text;
  v_acl_before text;
  v_acl_after text;
begin
  for r in select * from (values
    -- Abschluss-Vorschau: geplante Wechsel als Hinweis, nicht im Prüfwert (R-10, AK-08)
    ('public.e04_close_preview(uuid)',
$old$    'fingerprint', md5(v_plan::text),
    'planned_transfers', (select coalesce(jsonb_agg(jsonb_build_object('team_id', x.from_team_id, 'count', x.n) order by x.from_team_id), '[]'::jsonb)  -- E04 Paket 5a
       from (select r.from_team_id, count(*) as n
               from public.club_seasons c cross join lateral public.e04_plan_rows(c.id) r
              where c.club_id = v_cs.club_id and c.closed_at is null and c.start_date > v_cs.end_date
                and (r.code is null or r.code not in ('already_in_target', 'moved', 'player_inactive'))
              group by r.from_team_id) x),
    'expiring_plan_entries', (select count(*) from public.e04_season_plan_entries e where e.club_season_id = v_cs.id));
$old$,
$new$    'fingerprint', md5(v_plan::text));
$new$),
    -- Hinweis „geplante Wechsel stehen aus“ ab dem ersten Tag der Saison (AK-12, R-21)
    ('public.e04_club_season_hints(uuid)',
$old$  v_hints := v_hints || coalesce((  -- E04 Paket 5a
    select jsonb_agg(jsonb_build_object('code', 'planned_transfers_due', 'club_season_id', c.id, 'season_name', c.name,
                                        'start_date', c.start_date, 'count', x.n, 'blocked', x.blocked) order by c.start_date)
      from public.club_seasons c
      cross join lateral (select count(*) as n, count(r.code) as blocked from public.e04_plan_rows(c.id) r) x
     where c.club_id = p_club_id and c.start_date <= v_today and c.closed_at is null and x.n > 0), '[]'::jsonb);
  return v_hints;
$old$,
$new$  return v_hints;
$new$),
    -- Saison mit Planung oder Ausführungsprotokoll nicht löschen
    ('public.e04_delete_club_season(uuid)',
$old$  if exists (select 1 from public.e04_season_plan_entries e where e.club_season_id = p_id) then  -- E04 Paket 5a
    raise exception 'Für diese Saison sind Wechsel geplant. Entferne sie zuerst aus der Planung.' using errcode = 'EA426';
  end if;
  if exists (select 1 from public.e04_season_plan_log l where l.club_season_id = p_id) then
    raise exception 'Diese Saison wird schon verwendet und kann nicht gelöscht werden.' using errcode = 'EA410';
  end if;
  delete from public.club_seasons where id = p_id;
$old$,
$new$  delete from public.club_seasons where id = p_id;
$new$)
  ) v(sig, old_text, new_text)
  loop
    select pg_get_functiondef(p.oid), p.proowner::text || coalesce(p.proacl::text, '-') into v_def, v_acl_before
      from pg_proc p where p.oid = r.sig::regprocedure;
    if (length(v_def) - length(replace(v_def, r.old_text, ''))) <> length(r.old_text) then
      raise exception 'E04 5a Rückweg: % weicht vom erwarteten Stand ab (Textstelle nicht genau einmal gefunden)', r.sig;
    end if;
    execute replace(v_def, r.old_text, r.new_text);
    select p.proowner::text || coalesce(p.proacl::text, '-') into v_acl_after
      from pg_proc p where p.oid = r.sig::regprocedure;
    if v_acl_after is distinct from v_acl_before then
      raise exception 'E04 5a Rückweg: Rechte von % verändert', r.sig;
    end if;
  end loop;
end;
$patch$;

drop trigger e04_teams_active_guard on public.teams;
drop function public.e04_teams_active_guard();
drop trigger e04_club_seasons_clear_plan on public.club_seasons;
drop function public.e04_club_seasons_clear_plan();
drop function public.e04_plan_team(uuid);
drop function public.e04_plan_execute(uuid, text);
drop function public.e04_plan_preview(uuid);
drop function public.e04_plan_remove(uuid, uuid[]);
drop function public.e04_plan_set(uuid, uuid[], uuid);
drop function public.e04_plan_get(uuid);
drop function public.e04_plan_evaluate(uuid, timestamptz);
drop function public.e04_plan_open_previous(uuid);
drop function public.e04_plan_rows(uuid);
drop function public.e04_plan_is_plannable(uuid);
drop function public.e04_plan_require_season(uuid);
drop function public.e24_transfer_players_in_batch(uuid[], uuid, uuid);
drop table public.e04_season_plan_log;
drop function public.e04_reject_plan_log_mutation();
drop table public.e04_season_plan_entries;

commit;
