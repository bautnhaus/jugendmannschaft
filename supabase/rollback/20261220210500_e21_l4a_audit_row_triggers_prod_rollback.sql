-- PROD-Fassung des Rückwegs zu 20261220210500_e21_l4a_audit_row_triggers_prod.sql
-- E21 / D07 – Paket L4a: Rückweg (ENTWURF)
-- Stellt den Schutz je Anweisung wieder her (Zustand vor L4a). Danach lässt sich wieder kein Konto löschen.

begin;

do $pre$
begin
  if (select count(*) from pg_trigger where not tgisinternal and tgname in (
        'team_season_closure_audit_no_update_delete', 'team_season_closure_audit_no_truncate',
        'matchday_early_suspension_reset_audit_no_update_delete', 'matchday_early_suspension_reset_audit_no_truncate',
        'matchday_nomination_reminder_audit_no_update_delete', 'matchday_nomination_reminder_audit_no_truncate')) <> 6 then
    raise exception 'E21 L4a Rückweg: L4a nicht (vollständig) ausgeführt';
  end if;
end
$pre$;

drop trigger team_season_closure_audit_no_update_delete on public.team_season_closure_audit;
drop trigger team_season_closure_audit_no_truncate     on public.team_season_closure_audit;
create trigger team_season_closure_audit_no_mutation
  before update or delete or truncate on public.team_season_closure_audit
  for each statement execute function public.e05_reject_season_closure_audit_mutation();

drop trigger matchday_early_suspension_reset_audit_no_update_delete on public.matchday_early_suspension_reset_audit;
drop trigger matchday_early_suspension_reset_audit_no_truncate     on public.matchday_early_suspension_reset_audit;
create trigger matchday_early_suspension_reset_audit_no_mutation
  before update or delete or truncate on public.matchday_early_suspension_reset_audit
  for each statement execute function public.e05_reject_early_reset_audit_mutation();

drop trigger matchday_nomination_reminder_audit_no_update_delete on public.matchday_nomination_reminder_audit;
drop trigger matchday_nomination_reminder_audit_no_truncate     on public.matchday_nomination_reminder_audit;
create trigger matchday_nomination_reminder_audit_no_mutation
  before update or delete or truncate on public.matchday_nomination_reminder_audit
  for each statement execute function public.epic23_reject_nomination_reminder_audit_mutation();

commit;
