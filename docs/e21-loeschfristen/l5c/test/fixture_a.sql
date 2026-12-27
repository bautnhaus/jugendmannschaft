\set ON_ERROR_STOP on
-- E21 L5c, Teil A: Löschschutz der drei Protokolle in der Form nach L7 (die 4a-Testumgebung hat ihn nur teilweise)
drop trigger if exists training_behavior_event_audit_no_update_delete on public.training_behavior_event_audit;
create trigger training_behavior_event_audit_no_delete before delete on public.training_behavior_event_audit
  for each row execute function public.e05_reject_event_audit_mutation();
create trigger training_behavior_event_audit_no_update before update on public.training_behavior_event_audit
  for each row when (not e21_private.l7_null_allowed(to_jsonb(old), to_jsonb(new), array['changed_by']))
  execute function public.e05_reject_event_audit_mutation();
create trigger training_suspension_audit_no_delete before delete on public.training_suspension_audit
  for each row execute function public.e05_reject_suspension_audit_mutation();
create trigger matchday_early_suspension_reset_audit_no_delete before delete on public.matchday_early_suspension_reset_audit
  for each row execute function public.e05_reject_early_reset_audit_mutation();
do $$ declare t text; begin
  foreach t in array array['training_behavior_events','training_suspensions','training_suspension_exceptions','matchday_early_suspension_resets',
    'training_behavior_event_audit','training_suspension_audit','matchday_early_suspension_reset_audit'] loop
    execute format('create trigger e21_guard_not_deleted before insert on public.%I for each row execute function e21_private.guard_not_deleted()', t);
  end loop;
end $$;
