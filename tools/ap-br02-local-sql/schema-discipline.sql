-- Erweiterung für Restore V2 Schritt 5 (nur lokaler Test). Wird NACH schema.sql und
-- schema-matchday.sql geladen. Struktur der Disziplin- und Protokolltabellen wörtlich nach
-- der DEV-Schema-Lesung vom 08.12.2026 (Spalten, CHECK, Fremdschlüssel, eindeutige Indizes,
-- Schreibschutz-Trigger der Protokolle). Keine Inhalte aus DEV.
CREATE TABLE auth.users(id uuid PRIMARY KEY);

DROP TABLE public.training_suspension_exceptions;
DROP TABLE public.training_suspensions;

CREATE TABLE public.training_behavior_events(
  id uuid NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY, team_id uuid NOT NULL, season_id uuid NOT NULL, training_id uuid NOT NULL,
  training_date_snapshot date NOT NULL, training_name_snapshot text NOT NULL, player_id uuid REFERENCES players(id) ON DELETE SET NULL,
  player_name_snapshot text NOT NULL, event_type text NOT NULL, reason text, status text NOT NULL DEFAULT 'active'::text,
  awarded_by uuid REFERENCES auth.users(id) ON DELETE SET NULL, awarded_at timestamptz NOT NULL DEFAULT now(),
  voided_by uuid REFERENCES auth.users(id) ON DELETE SET NULL, voided_at timestamptz, void_reason text,
  created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT training_behavior_events_void_metadata_check CHECK ((((status = 'active'::text) AND (voided_by IS NULL) AND (voided_at IS NULL) AND (void_reason IS NULL)) OR ((status = 'voided'::text) AND (voided_at IS NOT NULL) AND (NULLIF(btrim(void_reason), ''::text) IS NOT NULL)))),
  CONSTRAINT training_behavior_events_status_check CHECK ((status = ANY (ARRAY['active'::text, 'voided'::text]))),
  CONSTRAINT training_behavior_events_reason_check CHECK (((event_type = 'positive_star'::text) OR (NULLIF(btrim(reason), ''::text) IS NOT NULL))),
  CONSTRAINT training_behavior_events_player_name_snapshot_check CHECK ((NULLIF(btrim(player_name_snapshot), ''::text) IS NOT NULL)),
  CONSTRAINT training_behavior_events_event_type_check CHECK ((event_type = ANY (ARRAY['yellow_card'::text, 'red_card'::text, 'positive_star'::text]))));
CREATE UNIQUE INDEX training_behavior_events_one_star_per_player_training ON public.training_behavior_events USING btree (training_id, player_id) WHERE ((status = 'active'::text) AND (player_id IS NOT NULL) AND (event_type = 'positive_star'::text));
CREATE UNIQUE INDEX training_behavior_events_one_card_per_player_training ON public.training_behavior_events USING btree (training_id, player_id) WHERE ((status = 'active'::text) AND (player_id IS NOT NULL) AND (event_type = ANY (ARRAY['yellow_card'::text, 'red_card'::text])));

CREATE TABLE public.training_suspensions(
  id uuid NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY, team_id uuid NOT NULL, season_id uuid NOT NULL,
  player_id uuid REFERENCES players(id) ON DELETE SET NULL, player_name_snapshot text NOT NULL,
  source_event_id uuid NOT NULL REFERENCES training_behavior_events(id) ON DELETE RESTRICT, suspension_type text NOT NULL,
  status text NOT NULL DEFAULT 'open'::text, intended_matchday_id uuid, intended_matchday_date_snapshot date, intended_matchday_opponent_snapshot text,
  served_matchday_id uuid, served_matchday_date_snapshot date, served_matchday_opponent_snapshot text,
  created_by uuid REFERENCES auth.users(id) ON DELETE SET NULL, created_at timestamptz NOT NULL DEFAULT now(), served_at timestamptz, expired_at timestamptz,
  voided_by uuid REFERENCES auth.users(id) ON DELETE SET NULL, voided_at timestamptz, void_reason text, manual_target_locked boolean NOT NULL DEFAULT false,
  CONSTRAINT training_suspensions_void_metadata_check CHECK ((((status = 'voided'::text) AND (voided_at IS NOT NULL) AND (NULLIF(btrim(void_reason), ''::text) IS NOT NULL)) OR ((status <> 'voided'::text) AND (voided_at IS NULL) AND (void_reason IS NULL)))),
  CONSTRAINT training_suspensions_suspension_type_check CHECK ((suspension_type = ANY (ARRAY['yellow'::text, 'red'::text]))),
  CONSTRAINT training_suspensions_status_check CHECK ((status = ANY (ARRAY['open'::text, 'served'::text, 'expired'::text, 'voided'::text]))),
  CONSTRAINT training_suspensions_served_metadata_check CHECK ((((status = 'served'::text) AND (served_matchday_id IS NOT NULL) AND (served_at IS NOT NULL)) OR ((status <> 'served'::text) AND (served_at IS NULL) AND (served_matchday_id IS NULL)))),
  CONSTRAINT training_suspensions_player_name_snapshot_check CHECK ((NULLIF(btrim(player_name_snapshot), ''::text) IS NOT NULL)),
  CONSTRAINT training_suspensions_expired_metadata_check CHECK ((((status = 'expired'::text) AND (expired_at IS NOT NULL)) OR ((status <> 'expired'::text) AND (expired_at IS NULL)))));
CREATE UNIQUE INDEX training_suspensions_one_per_source_event ON public.training_suspensions USING btree (source_event_id);

CREATE TABLE public.training_suspension_exceptions(
  id uuid NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY, suspension_id uuid NOT NULL REFERENCES training_suspensions(id) ON DELETE RESTRICT,
  team_id uuid NOT NULL, team_name_snapshot text NOT NULL, player_id uuid REFERENCES players(id) ON DELETE SET NULL, player_name_snapshot text NOT NULL,
  matchday_id uuid NOT NULL, matchday_date_snapshot date NOT NULL, matchday_opponent_snapshot text, reason text NOT NULL,
  granted_by uuid REFERENCES auth.users(id) ON DELETE SET NULL, granted_by_snapshot text, granted_at timestamptz NOT NULL DEFAULT now(),
  revoked_by uuid REFERENCES auth.users(id) ON DELETE SET NULL, revoked_by_snapshot text, revoked_at timestamptz, revoke_reason text,
  CONSTRAINT training_suspension_exceptions_reason_check CHECK ((NULLIF(btrim(reason), ''::text) IS NOT NULL)),
  CONSTRAINT training_suspension_exceptions_revocation_check CHECK ((((revoked_at IS NULL) AND (revoked_by IS NULL) AND (revoke_reason IS NULL)) OR ((revoked_at IS NOT NULL) AND (NULLIF(btrim(revoke_reason), ''::text) IS NOT NULL)))));
CREATE UNIQUE INDEX training_suspension_exceptions_one_active_per_suspension_matchd ON public.training_suspension_exceptions USING btree (suspension_id, matchday_id) WHERE (revoked_at IS NULL);

CREATE TABLE public.training_behavior_event_audit(
  id uuid NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY, event_id uuid NOT NULL REFERENCES training_behavior_events(id) ON DELETE RESTRICT,
  action text NOT NULL, old_values jsonb, new_values jsonb NOT NULL, reason text, changed_by uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  changed_at timestamptz NOT NULL DEFAULT now(), changed_by_snapshot text,
  CONSTRAINT training_behavior_event_audit_action_check CHECK ((action = ANY (ARRAY['created'::text, 'corrected'::text, 'voided'::text, 'reinstated'::text]))),
  CONSTRAINT training_behavior_event_audit_reason_check CHECK (((action = 'created'::text) OR (NULLIF(btrim(reason), ''::text) IS NOT NULL))));
CREATE TABLE public.training_suspension_audit(
  id uuid NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY, suspension_id uuid REFERENCES training_suspensions(id) ON DELETE RESTRICT,
  action text NOT NULL, old_values jsonb, new_values jsonb NOT NULL, reason text, changed_by uuid REFERENCES auth.users(id) ON DELETE SET NULL,
  changed_at timestamptz NOT NULL DEFAULT now(), exception_id uuid REFERENCES training_suspension_exceptions(id) ON DELETE RESTRICT, changed_by_snapshot text,
  CONSTRAINT training_suspension_audit_reason_check CHECK (((action = 'created'::text) OR (NULLIF(btrim(reason), ''::text) IS NOT NULL))),
  CONSTRAINT training_suspension_audit_one_subject_check CHECK ((num_nonnulls(suspension_id, exception_id) = 1)),
  CONSTRAINT training_suspension_audit_action_check CHECK ((action = ANY (ARRAY['created'::text, 'target_changed'::text, 'served'::text, 'expired'::text, 'exception_granted'::text, 'exception_revoked'::text, 'corrected'::text, 'voided'::text, 'reinstated'::text]))));

-- Fehlende Regeln an den bereits aus schema-matchday.sql vorhandenen Tabellen ergänzen.
ALTER TABLE public.matchday_nomination_reminders
  ADD CONSTRAINT matchday_nomination_reminders_team_id_fkey FOREIGN KEY (team_id) REFERENCES teams(id) ON DELETE CASCADE,
  ADD CONSTRAINT matchday_nomination_reminders_player_id_fkey FOREIGN KEY (player_id) REFERENCES players(id) ON DELETE SET NULL,
  ADD CONSTRAINT matchday_nomination_reminders_source_matchday_id_fkey FOREIGN KEY (source_matchday_id) REFERENCES matchdays(id) ON DELETE SET NULL,
  ADD CONSTRAINT matchday_nomination_reminders_fulfilled_matchday_id_fkey FOREIGN KEY (fulfilled_matchday_id) REFERENCES matchdays(id) ON DELETE SET NULL,
  ADD CONSTRAINT matchday_nomination_reminders_created_by_fkey FOREIGN KEY (created_by) REFERENCES auth.users(id) ON DELETE SET NULL,
  ADD CONSTRAINT matchday_nomination_reminders_cancelled_by_fkey FOREIGN KEY (cancelled_by) REFERENCES auth.users(id) ON DELETE SET NULL;
CREATE UNIQUE INDEX IF NOT EXISTS matchday_nomination_reminders_one_pending_per_player_team ON public.matchday_nomination_reminders USING btree (team_id, player_id) WHERE ((status = 'pending'::text) AND (player_id IS NOT NULL));
ALTER TABLE public.matchday_nomination_reminder_audit
  ADD CONSTRAINT matchday_nomination_reminder_audit_reminder_id_fkey FOREIGN KEY (reminder_id) REFERENCES matchday_nomination_reminders(id) ON DELETE RESTRICT,
  ADD CONSTRAINT matchday_nomination_reminder_audit_changed_by_fkey FOREIGN KEY (changed_by) REFERENCES auth.users(id) ON DELETE SET NULL;
ALTER TABLE public.matchday_early_suspension_resets
  ADD CONSTRAINT matchday_early_suspension_resets_player_id_fkey FOREIGN KEY (player_id) REFERENCES players(id) ON DELETE SET NULL,
  ADD CONSTRAINT matchday_early_suspension_resets_created_by_fkey FOREIGN KEY (created_by) REFERENCES auth.users(id) ON DELETE SET NULL,
  ADD CONSTRAINT matchday_early_suspension_resets_cancelled_by_fkey FOREIGN KEY (cancelled_by) REFERENCES auth.users(id) ON DELETE SET NULL;
CREATE UNIQUE INDEX IF NOT EXISTS matchday_early_suspension_resets_one_live_per_player_matchday ON public.matchday_early_suspension_resets USING btree (matchday_id, player_id) WHERE (status = ANY (ARRAY['pending'::text, 'applied'::text]));
ALTER TABLE public.matchday_early_suspension_reset_audit
  ADD CONSTRAINT matchday_early_suspension_reset_audit_reset_id_fkey FOREIGN KEY (reset_id) REFERENCES matchday_early_suspension_resets(id) ON DELETE RESTRICT,
  ADD CONSTRAINT matchday_early_suspension_reset_audit_changed_by_fkey FOREIGN KEY (changed_by) REFERENCES auth.users(id) ON DELETE SET NULL;

-- Schreibschutz der Protokolle (in DEV vorhanden; hier gleichwertig nachgebildet).
CREATE FUNCTION public.local_reject_audit_mutation() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN RAISE EXCEPTION 'audit is append-only'; END $$;
CREATE TRIGGER training_behavior_event_audit_no_update_delete BEFORE DELETE OR UPDATE ON public.training_behavior_event_audit FOR EACH ROW EXECUTE FUNCTION local_reject_audit_mutation();
CREATE TRIGGER training_suspension_audit_no_update_delete BEFORE DELETE OR UPDATE ON public.training_suspension_audit FOR EACH ROW EXECUTE FUNCTION local_reject_audit_mutation();
CREATE TRIGGER matchday_early_suspension_reset_audit_no_mutation BEFORE DELETE OR UPDATE OR TRUNCATE ON public.matchday_early_suspension_reset_audit FOR EACH STATEMENT EXECUTE FUNCTION local_reject_audit_mutation();
CREATE TRIGGER matchday_nomination_reminder_audit_no_mutation BEFORE DELETE OR UPDATE OR TRUNCATE ON public.matchday_nomination_reminder_audit FOR EACH STATEMENT EXECUTE FUNCTION local_reject_audit_mutation();
