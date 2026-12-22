-- PROD-Fassung des Rückwegs zu 20261222100000_e21_l7_accounts_prod.sql
-- E21 / D07 – Paket L7: Rückweg (ENTWURF)
-- Entfernt Plan, Abschluss und Ausnahmeweg und stellt den Schutz der fünf Protokolle wie vor L7 her.
-- Vorher die Edge Function e21-retention-accounts entfernen oder ihren Schlüssel löschen.
-- Gelöschte Konten und Profilbilder kommen NICHT zurück. Geleerte Verweise bleiben leer; deshalb
-- bleibt „actor_user_id darf leer sein“ bestehen, sobald ein Wiederherstellungs-Protokoll ohne
-- Verweis existiert (sonst wird NOT NULL wiederhergestellt).
begin;

do $pre$
begin
  if to_regclass('e21_private.l7_deleting') is null then
    raise exception 'E21 L7 Rückweg: L7 ist nicht ausgeführt';
  end if;
end
$pre$;

drop function public.e21_l7_finish(uuid[], integer, text[], jsonb, integer);
drop function public.e21_l7_plan(boolean, jsonb);
drop function e21_private.l7_account_due(uuid);

drop trigger team_season_closure_audit_no_update on public.team_season_closure_audit;
drop trigger team_season_closure_audit_no_delete on public.team_season_closure_audit;
create trigger team_season_closure_audit_no_update_delete
  before update or delete on public.team_season_closure_audit
  for each row execute function public.e05_reject_season_closure_audit_mutation();

drop trigger matchday_early_suspension_reset_audit_no_update on public.matchday_early_suspension_reset_audit;
drop trigger matchday_early_suspension_reset_audit_no_delete on public.matchday_early_suspension_reset_audit;
create trigger matchday_early_suspension_reset_audit_no_update_delete
  before update or delete on public.matchday_early_suspension_reset_audit
  for each row execute function public.e05_reject_early_reset_audit_mutation();

drop trigger matchday_nomination_reminder_audit_no_update on public.matchday_nomination_reminder_audit;
drop trigger matchday_nomination_reminder_audit_no_delete on public.matchday_nomination_reminder_audit;
create trigger matchday_nomination_reminder_audit_no_update_delete
  before update or delete on public.matchday_nomination_reminder_audit
  for each row execute function public.epic23_reject_nomination_reminder_audit_mutation();

drop trigger training_behavior_event_audit_no_update on public.training_behavior_event_audit;
drop trigger training_behavior_event_audit_no_delete on public.training_behavior_event_audit;
create trigger training_behavior_event_audit_no_update_delete
  before update or delete on public.training_behavior_event_audit
  for each row execute function public.e05_reject_event_audit_mutation();

drop trigger training_suspension_audit_no_update on public.training_suspension_audit;
drop trigger training_suspension_audit_no_delete on public.training_suspension_audit;
create trigger training_suspension_audit_no_update_delete
  before update or delete on public.training_suspension_audit
  for each row execute function public.e05_reject_suspension_audit_mutation();

drop function e21_private.l7_null_allowed(jsonb, jsonb, text[]);
drop table e21_private.l7_deleting;

do $nn$
begin
  if not exists (select 1 from ap_br02_private.restore_attempts where actor_user_id is null) then
    alter table ap_br02_private.restore_attempts alter column actor_user_id set not null;
  end if;
  if not exists (select 1 from ap_br02_private.restore_receipts where actor_user_id is null) then
    alter table ap_br02_private.restore_receipts alter column actor_user_id set not null;
  end if;
end
$nn$;

commit;
