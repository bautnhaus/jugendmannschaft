\set ON_ERROR_STOP on
-- E21 L7: Ergänzungen zur Testumgebung (E24 1a/2a + L1 + L2 + L4 + L4a + Dateispeicher aus L6a).
-- Bildet DEV nach (DB-READ-2026-12-21-04): Profilbilder, alle fünf schreibgeschützten Protokolle mit
-- Verweis „leeren“, Wiederherstellungs-Protokolle mit gemeinsamer Verknüpfung und erzwungenem Zeilenschutz.
alter table public.profiles add column avatar_url text;

-- Protokoll Trainingsereignisse (E05 Paket 1: Schutz je Zeile, TRUNCATE je Anweisung)
create table public.training_behavior_event_audit(id uuid primary key default gen_random_uuid(), event_id uuid,
  action text not null, old_values jsonb, new_values jsonb, changed_by uuid references auth.users(id) on delete set null,
  changed_by_snapshot text, changed_at timestamptz not null default now());
create function public.e05_reject_event_audit_mutation() returns trigger language plpgsql as $function$
begin
  raise exception 'E05 event audit is append-only; % is not permitted', TG_OP using errcode = '55000';
end;
$function$;
create trigger training_behavior_event_audit_no_update_delete before update or delete on public.training_behavior_event_audit
  for each row execute function public.e05_reject_event_audit_mutation();
create trigger training_behavior_event_audit_no_truncate before truncate on public.training_behavior_event_audit
  for each statement execute function public.e05_reject_event_audit_mutation();

-- Protokoll Sperren (E05 PROD Paket 03, wortgleiche Schutzfunktion)
alter table public.training_suspension_audit add constraint training_suspension_audit_changed_by_fkey
  foreign key (changed_by) references auth.users(id) on delete set null;
create function public.e05_reject_suspension_audit_mutation() returns trigger language plpgsql as $function$
begin
  raise exception 'E05 suspension audit is append-only; % is not permitted',
    TG_OP using errcode = '55000';
end;
$function$;
create trigger training_suspension_audit_no_update_delete before update or delete on public.training_suspension_audit
  for each row execute function public.e05_reject_suspension_audit_mutation();
create trigger training_suspension_audit_no_truncate before truncate on public.training_suspension_audit
  for each statement execute function public.e05_reject_suspension_audit_mutation();

-- Wiederherstellungs-Protokolle: gemeinsame Verknüpfung Versuch -> Beleg (wie AP-BR02) und erzwungener Zeilenschutz
alter table ap_br02_private.restore_receipts add constraint restore_receipts_attempt_binding_unique unique (preview_id, actor_user_id, team_id);
alter table ap_br02_private.restore_attempts add constraint restore_attempts_exact_receipt_binding_fk
  foreign key (preview_id, actor_user_id, team_id) references ap_br02_private.restore_receipts(preview_id, actor_user_id, team_id) on delete restrict;
alter table ap_br02_private.restore_receipts enable row level security, force row level security;
alter table ap_br02_private.restore_attempts enable row level security, force row level security;
