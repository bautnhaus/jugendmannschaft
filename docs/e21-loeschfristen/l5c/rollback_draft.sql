-- E21 / D07 – Paket L5c: Rückweg (ENTWURF)
-- Entfernt nur L5c und stellt Schutz-Trigger (Form nach L7), L2-Trockenlauf und Wochenprüfung wieder her.
-- Abgelehnt, sobald L5c echt gelöscht hat: Dann würde die alte 3-Jahres-Zählung einen falschen Stand
-- vortäuschen. Gelöschte Einträge kämen auch mit dem Rückweg NICHT zurück.

begin;

do $pre$
begin
  if to_regprocedure('e21_private.retention_run_l5c(boolean,jsonb)') is null then
    raise exception 'E21 L5c Rückweg: L5c nicht ausgeführt';
  end if;
  if exists (select 1 from e21_private.retention_runs where mode = 'live' and counts ->> 'paket' = 'L5c')
     or exists (select 1 from e21_private.deleted_records where category = 'karten_sperren_3m') then
    raise exception 'E21 L5c Rückweg: abgelehnt, L5c hat bereits gelöscht';
  end if;
end
$pre$;

-- 1. Schutz-Trigger wie nach L7 --------------------------------------------------------
drop trigger training_behavior_event_audit_no_delete on public.training_behavior_event_audit;
create trigger training_behavior_event_audit_no_delete
  before delete on public.training_behavior_event_audit
  for each row execute function public.e05_reject_event_audit_mutation();
drop trigger training_suspension_audit_no_delete on public.training_suspension_audit;
create trigger training_suspension_audit_no_delete
  before delete on public.training_suspension_audit
  for each row execute function public.e05_reject_suspension_audit_mutation();
drop trigger matchday_early_suspension_reset_audit_no_delete on public.matchday_early_suspension_reset_audit;
create trigger matchday_early_suspension_reset_audit_no_delete
  before delete on public.matchday_early_suspension_reset_audit
  for each row execute function public.e05_reject_early_reset_audit_mutation();

-- 2. Trockenlauf L2 und Wochenprüfung: Textstellen zurückstellen ---------------------------
do $patch$
declare
  r record;
  v_def text;
  v_acl text;
begin
  for r in select * from (values
    ('e21_private.retention_dry_run()',
$alt$  select count(*) into n from public.training_behavior_events e join public.seasons s on s.id = e.season_id
   where s.end_date is not null and s.end_date < v_today - interval '3 years' and not e21_private.is_held('team', e.team_id);
  c := c || jsonb_build_object('historie_3j_ereignisse', n);
  select count(*) into n from public.training_suspensions x join public.seasons s on s.id = x.season_id
   where s.end_date is not null and s.end_date < v_today - interval '3 years' and not e21_private.is_held('team', x.team_id);
  c := c || jsonb_build_object('historie_3j_sperren', n);
$alt$,
$neu$  -- E21 L5c: Karten, Sterne und Sperren zählt retention_run_l5c (3 Monate nach Saisonende)
  select count(*) into n from public.e04_club_season_closure_log x where x.end_date < v_today - interval '3 years';
  c := c || jsonb_build_object('historie_3j_vereinsabschluesse', n);
$neu$),
    ('public.e21_weekly_check()',
$alt$    e21_private.retention_run_l4(false, null),
$alt$,
$neu$    e21_private.retention_run_l4(false, null),
    e21_private.retention_run_l5c(false, null),
$neu$)
  ) v(sig, new_text, old_text)
  loop
    select pg_get_functiondef(p.oid), p.proowner::text || coalesce(p.proacl::text, '-') into v_def, v_acl
      from pg_proc p where p.oid = r.sig::regprocedure;
    if length(v_def) - length(replace(v_def, r.old_text, '')) <> length(r.old_text) then
      raise exception 'E21 L5c Rückweg: % weicht vom erwarteten Stand ab (Textstelle nicht genau einmal gefunden)', r.sig;
    end if;
    execute replace(v_def, r.old_text, r.new_text);
    if (select p.proowner::text || coalesce(p.proacl::text, '-') from pg_proc p where p.oid = r.sig::regprocedure) is distinct from v_acl then
      raise exception 'E21 L5c Rückweg: Rechte von % verändert', r.sig;
    end if;
  end loop;
end
$patch$;

-- 3. Funktionen und Hilfstabelle entfernen ----------------------------------------------
drop function e21_private.retention_run_l5c(boolean, jsonb);
drop function e21_private.l5c_state(uuid, uuid, uuid);
drop function e21_private.l5c_delete_allowed(text, uuid);
drop table e21_private.l5c_deleting;

commit;
