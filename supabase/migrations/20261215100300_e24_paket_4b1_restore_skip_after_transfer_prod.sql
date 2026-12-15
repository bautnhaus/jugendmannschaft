-- PROD-Fassung (Projekt qdugtpzgefpswnnqbusd), Paket 4b-1. Nur nach gesonderter Freigabe.
-- Rumpf ab Zeile 3 byte-gleich mit 20261214050000_e24_paket_4b1_restore_skip_after_transfer_dev.sql (PROD-Vorprüfung R1 am 15.12.2026: alle geprüften Funktionen gleich DEV).
-- E24 Paket 4b-1 – Wiederherstellung bricht nach einem Mannschaftswechsel nicht mehr ab (SQL-ENTWURF, nicht ausgeführt)
-- Grundlage: docs/E24_TECHNIKKONZEPT_PAKET_4_BACKUP.md (L3, W4, Entscheidung P4-F1, Prüfung P4-V2).
-- Voraussetzung: E24 Paket 1a und 2a; AP-BR02 Restore V2 Schritt 5 (20261208220000_…_discipline).
--
-- Problem: Enthält ein Backup Anwesenheiten oder Zu-/Absagen eines Spielers für Termine nach seinem
-- Mannschaftswechsel, lehnt public.e24_guard_write_after_transfer (Paket 2a) den Eintrag ab und die
-- ganze Wiederherstellung bricht ab.
-- Änderung (nur ap_br02_private.apply_restore_preview_receipt_v1, sonst wortgleich zum DEV-Stand
-- md5 51f9ba26e26fa5c47b20355d3b4a28c1 aus 20261208220000_ap_br02_restore_apply_v1_discipline.sql):
--   1. Planprüfung: attendance/training_responses dürfen zusätzlich „skip“ (status ready) mit dem
--      einzigen Grund PLAYER_TRANSFERRED_OUT enthalten.
--   2. Ausführung: „skip“ wird nur angenommen, solange der Grund weiter besteht (gleiche Bedingung wie
--      der Trigger aus Paket 2a) und kein Eintrag entstanden ist; sonst RESTORE_APPLY_TARGET_CHANGED.
--      Gezählt als skip.
--   3. Neue lokale Variable v_event_at.
-- Unverändert: Signatur, SECURITY DEFINER, search_path, Wrapper, Rechte, alle übrigen Tabellen und
-- Regeln, ältere Pläne. Keine Tabellen-, RLS- oder Storage-Änderung. Kein DELETE.

BEGIN;

DO $preflight$
BEGIN
  IF to_regprocedure('ap_br02_private.apply_restore_preview_receipt_v1(uuid,uuid,uuid,text,text,text,jsonb)') IS NULL
     OR md5(pg_get_functiondef('ap_br02_private.apply_restore_preview_receipt_v1(uuid,uuid,uuid,text,text,text,jsonb)'::regprocedure)) <> '51f9ba26e26fa5c47b20355d3b4a28c1' THEN
    RAISE EXCEPTION 'E24 4b-1 Preflight: Apply-Funktion fehlt oder weicht vom geprüften Stand ab (bereits ausgeführt?)';
  END IF;
  IF to_regprocedure('ap_br02_private.apply_restore_discipline_rows_v1(jsonb,uuid,jsonb,timestamptz)') IS NULL
     OR md5(pg_get_functiondef('ap_br02_private.apply_restore_discipline_rows_v1(jsonb,uuid,jsonb,timestamptz)'::regprocedure)) <> '92b8cb6a6ceccbd66bd2960a55b26ca6' THEN
    RAISE EXCEPTION 'E24 4b-1 Preflight: Disziplin-Hilfsfunktion fehlt oder weicht ab';
  END IF;
  IF to_regprocedure('public.e24_event_at(date,time)') IS NULL THEN
    RAISE EXCEPTION 'E24 4b-1 Preflight: public.e24_event_at fehlt (Paket 2a)';
  END IF;
  IF to_regclass('public.player_team_memberships') IS NULL THEN
    RAISE EXCEPTION 'E24 4b-1 Preflight: public.player_team_memberships fehlt (Paket 1a)';
  END IF;
  IF has_function_privilege('authenticated','ap_br02_private.apply_restore_preview_receipt_v1(uuid,uuid,uuid,text,text,text,jsonb)','execute')
     OR has_function_privilege('service_role','ap_br02_private.apply_restore_preview_receipt_v1(uuid,uuid,uuid,text,text,text,jsonb)','execute')
     OR has_function_privilege('anon','ap_br02_private.apply_restore_preview_receipt_v1(uuid,uuid,uuid,text,text,text,jsonb)','execute') THEN
    RAISE EXCEPTION '%: Ausführungsrechte der Apply-Funktion weichen ab', 'E24 4b-1 Preflight';
  END IF;
END
$preflight$;

CREATE OR REPLACE FUNCTION ap_br02_private.apply_restore_preview_receipt_v1(
  p_preview_id uuid,
  p_actor_user_id uuid,
  p_team_id uuid,
  p_package_fingerprint text,
  p_preview_fingerprint text,
  p_target_fingerprint text,
  p_confirmed_row_keys jsonb
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public, ap_br02_private, auth
AS $apply$
DECLARE
  v_receipt ap_br02_private.restore_receipts%ROWTYPE;
  v_existing ap_br02_private.restore_attempts%ROWTYPE;
  v_plan jsonb;
  v_row jsonb;
  v_data jsonb;
  v_expected jsonb;
  v_current jsonb;
  v_table text;
  v_id uuid;
  v_key text;
  v_allowed text[];
  v_expected_keys text[];
  v_fields text[];
  v_columns text;
  v_values text;
  v_set_clause text;
  v_field text;
  v_confirm_count integer;
  v_required_count integer := 0;
  v_insert_count integer := 0;
  v_update_count integer := 0;
  v_keep_count integer := 0;
  v_skip_count integer := 0;
  v_blocked_count integer := 0;
  v_write_count integer := 0;
  v_actual_count integer;
  v_result jsonb;
  v_team_club uuid;
  v_authorized boolean := false;
  v_now timestamptz := clock_timestamp();
  v_training_id uuid;
  v_player_id uuid;
  v_value_field text;
  v_matchday_id uuid;
  v_discipline jsonb;
  v_relink_count integer := 0;
  v_event_at timestamptz;
BEGIN
  IF COALESCE(current_setting('request.jwt.claim.role', true), auth.jwt()->>'role') IS DISTINCT FROM 'service_role' THEN
    RAISE EXCEPTION 'RESTORE_APPLY_SERVICE_ROLE_REQUIRED' USING ERRCODE='42501';
  END IF;
  IF p_preview_id IS NULL OR p_actor_user_id IS NULL OR p_team_id IS NULL THEN
    RAISE EXCEPTION 'RESTORE_APPLY_ARGUMENT_REQUIRED' USING ERRCODE='22023';
  END IF;
  IF p_package_fingerprint !~ '^[0-9a-f]{64}$'
     OR p_preview_fingerprint !~ '^[0-9a-f]{64}$'
     OR p_target_fingerprint !~ '^[0-9a-f]{64}$' THEN
    RAISE EXCEPTION 'RESTORE_APPLY_FINGERPRINT_INVALID' USING ERRCODE='22023';
  END IF;
  IF p_confirmed_row_keys IS NULL OR jsonb_typeof(p_confirmed_row_keys) <> 'array' THEN
    RAISE EXCEPTION 'RESTORE_APPLY_CONFIRMATIONS_INVALID' USING ERRCODE='22023';
  END IF;

  -- Current actor authorization. Superadmins are neutral and must have explicitly
  -- selected this team; club admins need both club membership and selected context.
  SELECT t.club_id INTO v_team_club FROM public.teams t WHERE t.id = p_team_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'RESTORE_APPLY_TEAM_NOT_FOUND' USING ERRCODE='22023';
  END IF;

  SELECT EXISTS (
    SELECT 1 FROM public.team_member_roles r
     WHERE r.team_id = p_team_id AND r.user_id = p_actor_user_id AND r.role = 'admin'
  ) INTO v_authorized;

  IF NOT v_authorized THEN
    SELECT EXISTS (
      SELECT 1 FROM public.global_user_roles g
      JOIN public.user_team_context utc ON utc.user_id = g.user_id
      WHERE g.user_id = p_actor_user_id AND g.role = 'super_admin'
        AND utc.team_id = p_team_id
    ) INTO v_authorized;
  END IF;

  IF NOT v_authorized AND v_team_club IS NOT NULL THEN
    SELECT EXISTS (
      SELECT 1
        FROM public.club_members cm
        JOIN public.club_member_roles cmr ON cmr.user_id = cm.user_id
        JOIN public.user_club_context ucc ON ucc.user_id = cm.user_id
       WHERE cm.user_id = p_actor_user_id
         AND cm.club_id = v_team_club
         AND cmr.role = 'club_admin'
         AND ucc.club_id = v_team_club
    ) INTO v_authorized;
  END IF;

  IF NOT v_authorized THEN
    RAISE EXCEPTION 'RESTORE_APPLY_SCOPE_DENIED' USING ERRCODE='42501';
  END IF;

  -- A committed retry returns the prior result without touching business rows.
  SELECT * INTO v_existing
    FROM ap_br02_private.restore_attempts
   WHERE preview_id = p_preview_id;
  IF FOUND THEN
    IF v_existing.actor_user_id <> p_actor_user_id
       OR v_existing.team_id <> p_team_id
       OR v_existing.package_fingerprint <> p_package_fingerprint
       OR v_existing.preview_fingerprint <> p_preview_fingerprint
       OR v_existing.target_fingerprint <> p_target_fingerprint THEN
      RAISE EXCEPTION 'RESTORE_APPLY_REPLAY_BINDING_MISMATCH' USING ERRCODE='42501';
    END IF;
    RETURN v_existing.result || jsonb_build_object('replayed', true);
  END IF;

  -- Serialize all use of this receipt. The row lock remains until commit/rollback.
  SELECT * INTO v_receipt
    FROM ap_br02_private.restore_receipts
   WHERE preview_id = p_preview_id
   FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'RESTORE_APPLY_RECEIPT_NOT_FOUND' USING ERRCODE='22023';
  END IF;
  -- A concurrent request may have committed while this call waited for the
  -- receipt row lock. Re-check the attempt after acquiring the lock and replay
  -- its result instead of treating a successful concurrent Apply as expired.
  SELECT * INTO v_existing
    FROM ap_br02_private.restore_attempts
   WHERE preview_id = p_preview_id;
  IF FOUND THEN
    IF v_existing.actor_user_id <> p_actor_user_id
       OR v_existing.team_id <> p_team_id
       OR v_existing.package_fingerprint <> p_package_fingerprint
       OR v_existing.preview_fingerprint <> p_preview_fingerprint
       OR v_existing.target_fingerprint <> p_target_fingerprint THEN
      RAISE EXCEPTION 'RESTORE_APPLY_REPLAY_BINDING_MISMATCH' USING ERRCODE='42501';
    END IF;
    RETURN v_existing.result || jsonb_build_object('replayed', true);
  END IF;
  -- Re-evaluate the TTL after waiting for the receipt lock, not before it.
  v_now := clock_timestamp();
  IF v_receipt.actor_user_id <> p_actor_user_id
     OR v_receipt.team_id <> p_team_id
     OR v_receipt.selected_club_id IS DISTINCT FROM v_team_club
     OR v_receipt.package_fingerprint <> p_package_fingerprint
     OR v_receipt.preview_fingerprint <> p_preview_fingerprint
     OR v_receipt.target_fingerprint <> p_target_fingerprint
     OR v_receipt.contract_version <> 'restore-v1'
     OR v_receipt.package_version <> 1
     OR v_receipt.snapshot_version <> 17
     OR v_receipt.status <> 'issued'
     OR v_receipt.expires_at <= v_now
     OR v_receipt.restore_plan IS NULL THEN
    RAISE EXCEPTION 'RESTORE_APPLY_RECEIPT_INVALID_OR_EXPIRED' USING ERRCODE='22023';
  END IF;

  v_plan := v_receipt.restore_plan;
  IF v_plan->>'targetTeamId' IS DISTINCT FROM p_team_id::text
     OR v_plan->>'policy' IS DISTINCT FROM 'same-team-merge-never-delete-v1'
     OR COALESCE((v_plan->>'deleteCount')::integer, -1) <> 0
     OR jsonb_typeof(v_plan->'rows') IS DISTINCT FROM 'array'
     OR COALESCE(v_plan->>'status','') NOT IN ('ready','manual_review','blocked') THEN
    RAISE EXCEPTION 'RESTORE_APPLY_PLAN_INVALID' USING ERRCODE='22023';
  END IF;

  IF EXISTS (
    SELECT 1 FROM jsonb_array_elements(p_confirmed_row_keys) AS confirmations(value)
     WHERE jsonb_typeof(confirmations.value) <> 'string'
  ) THEN
    RAISE EXCEPTION 'RESTORE_APPLY_CONFIRMATIONS_INVALID' USING ERRCODE='22023';
  END IF;
  -- Validate the complete plan, including every excluded non-core row.
  -- No unknown table or unknown operation may be silently ignored by the six-table loop.
  IF EXISTS (
    SELECT 1
      FROM jsonb_array_elements(v_plan->'rows') AS plan_rows(value)
     WHERE (
       COALESCE(value->>'table','') = ANY(ARRAY['positions','players','seasons','training_series','trainings','matchdays'])
       AND (
         value->>'operation' NOT IN ('keep','insert','update_newer')
         OR (value->>'operation' = 'keep' AND value->>'status' IS DISTINCT FROM 'ready')
         OR (value->>'operation' IN ('insert','update_newer') AND value->>'status' IS DISTINCT FROM 'manual_review')
       )
     )
     OR (
       -- Restore V2 Schritt 2: Anwesenheit und Zu-/Absagen nur als insert/keep
       -- mit (training_id, player_id)-Identität. Ältere Pläne mit Scope-Ausschluss
       -- (identity null) bleiben über den folgenden Zweig gültig.
       COALESCE(value->>'table','') IN ('attendance','training_responses')
       AND value->'identity' IS DISTINCT FROM 'null'::jsonb
       AND (
         jsonb_typeof(value->'identity') IS DISTINCT FROM 'object'
         OR (SELECT array_agg(k ORDER BY k) FROM jsonb_object_keys(CASE WHEN jsonb_typeof(value->'identity') = 'object' THEN value->'identity' ELSE '{}'::jsonb END) AS identity_keys(k))
            IS DISTINCT FROM ARRAY['player_id','training_id']
         OR value->>'operation' NOT IN ('keep','insert','skip')
         OR (value->>'operation' IN ('keep','skip') AND value->>'status' IS DISTINCT FROM 'ready')
         OR (value->>'operation' = 'insert' AND value->>'status' IS DISTINCT FROM 'manual_review')
         -- E24 Paket 4b-1: Weglassen nur nach einem Mannschaftswechsel.
         OR (value->>'operation' = 'skip' AND value->>'reason' IS DISTINCT FROM 'PLAYER_TRANSFERRED_OUT')
       )
     )
     OR (
       -- Restore V2 Schritt 4: Nominierungen als insert/keep/skip mit (matchday_id, player_id).
       COALESCE(value->>'table','') = 'matchday_players'
       AND value->'identity' IS DISTINCT FROM 'null'::jsonb
       AND (
         jsonb_typeof(value->'identity') IS DISTINCT FROM 'object'
         OR (SELECT array_agg(k ORDER BY k) FROM jsonb_object_keys(CASE WHEN jsonb_typeof(value->'identity') = 'object' THEN value->'identity' ELSE '{}'::jsonb END) AS identity_keys(k))
            IS DISTINCT FROM ARRAY['matchday_id','player_id']
         OR value->>'operation' NOT IN ('keep','insert','skip')
         OR (value->>'operation' IN ('keep','skip') AND value->>'status' IS DISTINCT FROM 'ready')
         OR (value->>'operation' = 'insert' AND value->>'status' IS DISTINCT FROM 'manual_review')
         OR (value->>'operation' = 'skip' AND value->>'reason' NOT IN ('MATCHDAY_PLAYER_INACTIVE','MATCHDAY_PLAYER_SUSPENDED'))
       )
     )
     OR (
       -- Restore V2 Schritt 5: Disziplin-Verbund und Protokolle mit Identität {id}.
       -- relink nur für die fünf Disziplin-Tabellen (leeren player_id füllen).
       COALESCE(value->>'table','') IN ('training_behavior_events','training_suspensions','training_suspension_exceptions','matchday_early_suspension_resets','matchday_nomination_reminders','training_behavior_event_audit','training_suspension_audit','matchday_early_suspension_reset_audit','matchday_nomination_reminder_audit')
       AND value->'identity' IS DISTINCT FROM 'null'::jsonb
       AND (
         jsonb_typeof(value->'identity') IS DISTINCT FROM 'object'
         OR (SELECT array_agg(k ORDER BY k) FROM jsonb_object_keys(CASE WHEN jsonb_typeof(value->'identity') = 'object' THEN value->'identity' ELSE '{}'::jsonb END) AS identity_keys(k))
            IS DISTINCT FROM ARRAY['id']
         OR value->>'operation' NOT IN ('keep','insert','relink','skip')
         OR (value->>'operation' IN ('keep','skip') AND value->>'status' IS DISTINCT FROM 'ready')
         OR (value->>'operation' IN ('insert','relink') AND value->>'status' IS DISTINCT FROM 'manual_review')
         OR (value->>'operation' = 'relink' AND value->>'table' NOT IN ('training_behavior_events','training_suspensions','training_suspension_exceptions','matchday_early_suspension_resets','matchday_nomination_reminders'))
         OR (value->>'operation' = 'skip' AND value->>'reason' NOT IN ('DISCIPLINE_PARENT_PRESENT','DISCIPLINE_PARENT_NOT_RESTORED','DISCIPLINE_PLAYER_NOT_AVAILABLE','DISCIPLINE_REFERENCE_MISSING','DISCIPLINE_UNIQUE_CONFLICT','DISCIPLINE_RELINK_CONFLICT'))
       )
     )
     OR (
       NOT (COALESCE(value->>'table','') = ANY(ARRAY['positions','players','seasons','training_series','trainings','matchdays']))
       AND NOT (COALESCE(value->>'table','') IN ('attendance','training_responses','matchday_players','training_behavior_events','training_suspensions','training_suspension_exceptions','matchday_early_suspension_resets','matchday_nomination_reminders','training_behavior_event_audit','training_suspension_audit','matchday_early_suspension_reset_audit','matchday_nomination_reminder_audit') AND value->'identity' IS DISTINCT FROM 'null'::jsonb)
       AND (
         value->>'operation' IS DISTINCT FROM 'blocked'
         OR value->>'status' IS DISTINCT FROM 'blocked'
         OR value->>'reason' IS DISTINCT FROM 'TABLE_NOT_IN_CORE_V1_WRITE_SCOPE'
         OR value->'identity' IS DISTINCT FROM 'null'::jsonb
       )
     )
  ) THEN
    RAISE EXCEPTION 'RESTORE_APPLY_PLAN_ROW_SCOPE_INVALID' USING ERRCODE='22023';
  END IF;

  SELECT count(*) INTO v_confirm_count
    FROM jsonb_array_elements(p_confirmed_row_keys) e;
  IF v_confirm_count <> (SELECT count(DISTINCT value) FROM jsonb_array_elements_text(p_confirmed_row_keys)) THEN
    RAISE EXCEPTION 'RESTORE_APPLY_CONFIRMATIONS_DUPLICATE' USING ERRCODE='22023';
  END IF;

  -- A blocked row is accepted only as a known, non-core scope exclusion. Core
  -- blocked rows and every conflict are rejected. Operations run parent-first.
  FOREACH v_table IN ARRAY ARRAY['positions','players','seasons','training_series','trainings','matchdays'] LOOP
    FOR v_row IN
      SELECT value FROM jsonb_array_elements(v_plan->'rows')
       WHERE value->>'table' = v_table
       ORDER BY value->'identity'->>'id'
    LOOP
      v_id := NULLIF(v_row->'identity'->>'id','')::uuid;
      IF v_id IS NULL THEN
        RAISE EXCEPTION 'RESTORE_APPLY_ROW_ID_INVALID' USING ERRCODE='22023';
      END IF;

      IF v_row->>'operation' = 'keep' AND v_row->>'status' = 'ready' THEN
        v_expected := v_row->'expectedCurrent';
        IF v_expected IS NULL OR jsonb_typeof(v_expected) <> 'object'
           OR v_expected->>'id' IS DISTINCT FROM v_id::text
           OR v_expected->>'team_id' IS DISTINCT FROM p_team_id::text THEN
          RAISE EXCEPTION 'RESTORE_APPLY_KEEP_EXPECTED_STATE_INVALID' USING ERRCODE='22023';
        END IF;
        EXECUTE format('SELECT to_jsonb(t) FROM public.%I t WHERE t.id = $1 AND t.team_id = $2 FOR UPDATE', v_table)
          INTO v_current USING v_id, p_team_id;
        IF v_current IS NULL OR v_current IS DISTINCT FROM v_expected THEN
          RAISE EXCEPTION 'RESTORE_APPLY_KEEP_TARGET_CHANGED' USING ERRCODE='40001';
        END IF;
        v_keep_count := v_keep_count + 1;
        CONTINUE;
      END IF;

      IF v_row->>'operation' = 'blocked' OR v_row->>'status' = 'blocked' THEN
        RAISE EXCEPTION 'RESTORE_APPLY_CORE_ROW_BLOCKED' USING ERRCODE='22023';
      END IF;

      IF v_row->>'operation' = 'insert' AND v_row->>'status' = 'manual_review' THEN
        v_data := v_row->'insertData';
        CASE v_table
          WHEN 'positions' THEN v_allowed := ARRAY['id','team_id','name','sort_order','color','created_at'];
          WHEN 'players' THEN v_allowed := ARRAY['id','team_id','name','first_name','last_name','birth_year','preferred_foot','level','notes','active','created_at','updated_at'];
          WHEN 'seasons' THEN v_allowed := ARRAY['id','team_id','name','start_date','end_date','is_active','created_at','updated_at'];
          WHEN 'training_series' THEN v_allowed := ARRAY['id','team_id','start_date','end_date','start_time','duration_minutes','weekdays','location','name','created_at','updated_at'];
          WHEN 'trainings' THEN v_allowed := ARRAY['id','team_id','training_date','name','start_time','duration_minutes','location','status','note','series_id','overrides','season_id','created_at','updated_at'];
          WHEN 'matchdays' THEN v_allowed := ARRAY['id','team_id','match_date','name','opponent','location','notes','kickoff_time','duration_minutes','game_type','status','season_id','created_at','updated_at'];
        END CASE;
        IF v_data IS NULL OR jsonb_typeof(v_data) <> 'object'
           OR v_data->>'id' IS DISTINCT FROM v_id::text
           OR v_data->>'team_id' IS DISTINCT FROM p_team_id::text
           OR EXISTS (SELECT 1 FROM jsonb_object_keys(CASE WHEN jsonb_typeof(v_data) = 'object' THEN v_data ELSE '{}'::jsonb END) AS keys(k) WHERE NOT (k = ANY(v_allowed))) THEN
          RAISE EXCEPTION 'RESTORE_APPLY_INSERT_PAYLOAD_INVALID' USING ERRCODE='22023';
        END IF;
        -- RS07 F-RS07-02: original timestamps are restored from the backup so a
        -- later preview recognises the row as unchanged. They must be valid
        -- timestamps, not lie in the future and keep created_at <= updated_at.
        BEGIN
          IF (v_data ? 'created_at' AND (jsonb_typeof(v_data->'created_at') <> 'string'
                OR (v_data->>'created_at')::timestamptz > v_now))
             OR (v_data ? 'updated_at' AND (jsonb_typeof(v_data->'updated_at') <> 'string'
                OR (v_data->>'updated_at')::timestamptz > v_now))
             OR (v_data ? 'created_at' AND v_data ? 'updated_at'
                AND (v_data->>'updated_at')::timestamptz < (v_data->>'created_at')::timestamptz) THEN
            RAISE EXCEPTION 'RESTORE_APPLY_INSERT_TIMESTAMP_INVALID' USING ERRCODE='22023';
          END IF;
        EXCEPTION
          WHEN invalid_datetime_format OR datetime_field_overflow OR invalid_text_representation THEN
            RAISE EXCEPTION 'RESTORE_APPLY_INSERT_TIMESTAMP_INVALID' USING ERRCODE='22023';
        END;
        v_key := v_table || ':' || v_id::text;
        v_required_count := v_required_count + 1;
        IF NOT (p_confirmed_row_keys ? v_key) THEN
          RAISE EXCEPTION 'RESTORE_APPLY_ROW_NOT_CONFIRMED' USING ERRCODE='22023';
        END IF;

        SELECT string_agg(format('%I', k), ', ' ORDER BY k),
               string_agg(format('(jsonb_populate_record(NULL::public.%I, $1)).%I', v_table, k), ', ' ORDER BY k)
          INTO v_columns, v_values
          FROM jsonb_object_keys(v_data) AS keys(k);
        EXECUTE format('INSERT INTO public.%I (%s) VALUES (%s)', v_table, v_columns, v_values)
          USING v_data;
        GET DIAGNOSTICS v_actual_count = ROW_COUNT;
        IF v_actual_count <> 1 THEN
          RAISE EXCEPTION 'RESTORE_APPLY_INSERT_COUNT_INVALID' USING ERRCODE='P0001';
        END IF;
        v_insert_count := v_insert_count + 1;
        CONTINUE;
      END IF;

      IF v_row->>'operation' = 'update_newer' AND v_row->>'status' = 'manual_review' THEN
        v_data := v_row->'updateData';
        v_expected := v_row->'expectedCurrent';
        CASE v_table
          WHEN 'players' THEN
            v_allowed := ARRAY['name','first_name','last_name','birth_year','preferred_foot','level','notes'];
            v_expected_keys := ARRAY['id','team_id','updated_at','name','first_name','last_name','birth_year','preferred_foot','level','notes'];
          WHEN 'training_series' THEN
            v_allowed := ARRAY['start_date','end_date','start_time','duration_minutes','weekdays','location','name'];
            v_expected_keys := ARRAY['id','team_id','updated_at','start_date','end_date','start_time','duration_minutes','weekdays','location','name'];
          WHEN 'trainings' THEN
            v_allowed := ARRAY['training_date','name','start_time','duration_minutes','location','status','note','series_id','overrides','season_id'];
            v_expected_keys := ARRAY['id','team_id','updated_at','training_date','name','start_time','duration_minutes','location','status','note','series_id','overrides','season_id'];
          WHEN 'matchdays' THEN
            v_allowed := ARRAY['match_date','name','opponent','location','notes','kickoff_time','duration_minutes','game_type','season_id'];
            v_expected_keys := ARRAY['id','team_id','updated_at','match_date','name','opponent','location','notes','kickoff_time','duration_minutes','game_type','season_id'];
          ELSE
            RAISE EXCEPTION 'RESTORE_APPLY_UPDATE_TABLE_FORBIDDEN' USING ERRCODE='22023';
        END CASE;
        IF v_data IS NULL OR jsonb_typeof(v_data) <> 'object'
           OR jsonb_typeof(v_row->'updateFields') IS DISTINCT FROM 'array'
           OR COALESCE(jsonb_array_length(CASE WHEN jsonb_typeof(v_row->'updateFields') = 'array' THEN v_row->'updateFields' ELSE '[]'::jsonb END), 0) = 0
           OR v_expected IS NULL OR jsonb_typeof(v_expected) <> 'object'
           OR v_expected->>'id' IS DISTINCT FROM v_id::text
           OR v_expected->>'team_id' IS DISTINCT FROM p_team_id::text
           OR (SELECT array_agg(k ORDER BY k) FROM jsonb_object_keys(v_expected) AS expected_keys(k))
              IS DISTINCT FROM (SELECT array_agg(k ORDER BY k) FROM unnest(v_expected_keys) AS expected_keys(k))
           OR EXISTS (SELECT 1 FROM jsonb_object_keys(CASE WHEN jsonb_typeof(v_data) = 'object' THEN v_data ELSE '{}'::jsonb END) AS keys(k) WHERE NOT (k = ANY(v_allowed)))
           OR EXISTS (SELECT 1 FROM jsonb_array_elements_text(CASE WHEN jsonb_typeof(v_row->'updateFields') = 'array' THEN v_row->'updateFields' ELSE '[]'::jsonb END) AS update_fields(f) WHERE NOT (f = ANY(v_allowed)))
           OR COALESCE(jsonb_array_length(CASE WHEN jsonb_typeof(v_row->'updateFields') = 'array' THEN v_row->'updateFields' ELSE '[]'::jsonb END), 0) <> (SELECT count(DISTINCT value) FROM jsonb_array_elements_text(CASE WHEN jsonb_typeof(v_row->'updateFields') = 'array' THEN v_row->'updateFields' ELSE '[]'::jsonb END))
           OR (SELECT count(*) FROM jsonb_object_keys(v_data)) <> jsonb_array_length(v_row->'updateFields') THEN
          RAISE EXCEPTION 'RESTORE_APPLY_UPDATE_PAYLOAD_INVALID' USING ERRCODE='22023';
        END IF;
        IF EXISTS (
          SELECT 1 FROM jsonb_array_elements_text(CASE WHEN jsonb_typeof(v_row->'updateFields') = 'array' THEN v_row->'updateFields' ELSE '[]'::jsonb END) AS update_fields(f)
           WHERE NOT (v_data ? f)
        ) THEN
          RAISE EXCEPTION 'RESTORE_APPLY_UPDATE_FIELDS_MISMATCH' USING ERRCODE='22023';
        END IF;

        v_key := v_table || ':' || v_id::text;
        v_required_count := v_required_count + 1;
        IF NOT (p_confirmed_row_keys ? v_key) THEN
          RAISE EXCEPTION 'RESTORE_APPLY_ROW_NOT_CONFIRMED' USING ERRCODE='22023';
        END IF;

        EXECUTE format('SELECT to_jsonb(t) FROM public.%I t WHERE t.id = $1 AND t.team_id = $2 FOR UPDATE', v_table)
          INTO v_current USING v_id, p_team_id;
        IF v_current IS NULL OR NOT (v_current @> v_expected) THEN
          RAISE EXCEPTION 'RESTORE_APPLY_TARGET_CHANGED' USING ERRCODE='40001';
        END IF;

        SELECT string_agg(format('%I = (jsonb_populate_record(NULL::public.%I, $1)).%I', f, v_table, f), ', ' ORDER BY f)
          INTO v_set_clause
          FROM jsonb_array_elements_text(CASE WHEN jsonb_typeof(v_row->'updateFields') = 'array' THEN v_row->'updateFields' ELSE '[]'::jsonb END) AS fields(f);
        EXECUTE format('UPDATE public.%I SET %s WHERE id = $2 AND team_id = $3', v_table, v_set_clause)
          USING v_data, v_id, p_team_id;
        GET DIAGNOSTICS v_actual_count = ROW_COUNT;
        IF v_actual_count <> 1 THEN
          RAISE EXCEPTION 'RESTORE_APPLY_UPDATE_COUNT_INVALID' USING ERRCODE='40001';
        END IF;
        v_update_count := v_update_count + 1;
        CONTINUE;
      END IF;

      RAISE EXCEPTION 'RESTORE_APPLY_OPERATION_INVALID' USING ERRCODE='22023';
    END LOOP;
  END LOOP;

  -- Restore V2 Schritt 2: Anwesenheit und Zu-/Absagen nach den Kern-Tabellen,
  -- damit wiederhergestellte Trainings und Spieler bereits existieren.
  -- Nur ergänzen; ein vorhandener Eintrag wird nie geändert oder gelöscht.
  FOREACH v_table IN ARRAY ARRAY['attendance','training_responses'] LOOP
    v_value_field := CASE v_table WHEN 'attendance' THEN 'present' ELSE 'status' END;
    FOR v_row IN
      SELECT value FROM jsonb_array_elements(v_plan->'rows')
       WHERE value->>'table' = v_table
         AND value->'identity' IS DISTINCT FROM 'null'::jsonb
       ORDER BY value->'identity'->>'training_id', value->'identity'->>'player_id'
    LOOP
      BEGIN
        v_training_id := NULLIF(v_row->'identity'->>'training_id','')::uuid;
        v_player_id := NULLIF(v_row->'identity'->>'player_id','')::uuid;
      EXCEPTION WHEN invalid_text_representation THEN
        RAISE EXCEPTION 'RESTORE_APPLY_ROW_ID_INVALID' USING ERRCODE='22023';
      END;
      IF v_training_id IS NULL OR v_player_id IS NULL THEN
        RAISE EXCEPTION 'RESTORE_APPLY_ROW_ID_INVALID' USING ERRCODE='22023';
      END IF;
      -- Training und Spieler müssen (nach dem Kern-Restore) zu genau dieser Mannschaft gehören.
      IF NOT EXISTS (SELECT 1 FROM public.trainings t WHERE t.id = v_training_id AND t.team_id = p_team_id)
         OR NOT EXISTS (SELECT 1 FROM public.players p WHERE p.id = v_player_id AND p.team_id = p_team_id) THEN
        RAISE EXCEPTION 'RESTORE_APPLY_LINK_SCOPE_INVALID' USING ERRCODE='42501';
      END IF;

      IF v_table = 'attendance' THEN
        SELECT jsonb_build_object('training_id', a.training_id, 'player_id', a.player_id, 'present', a.present)
          INTO v_current FROM public.attendance a
         WHERE a.training_id = v_training_id AND a.player_id = v_player_id FOR UPDATE;
      ELSE
        SELECT jsonb_build_object('training_id', r.training_id, 'player_id', r.player_id, 'status', r.status)
          INTO v_current FROM public.training_responses r
         WHERE r.training_id = v_training_id AND r.player_id = v_player_id FOR UPDATE;
      END IF;

      IF v_row->>'operation' = 'keep' AND v_row->>'status' = 'ready' THEN
        v_expected := v_row->'expectedCurrent';
        IF v_expected IS NULL OR jsonb_typeof(v_expected) <> 'object'
           OR (SELECT array_agg(k ORDER BY k) FROM jsonb_object_keys(v_expected) AS expected_keys(k))
              IS DISTINCT FROM (SELECT array_agg(k ORDER BY k) FROM unnest(ARRAY['training_id','player_id',v_value_field]) AS expected_keys(k))
           OR v_expected->>'training_id' IS DISTINCT FROM v_training_id::text
           OR v_expected->>'player_id' IS DISTINCT FROM v_player_id::text THEN
          RAISE EXCEPTION 'RESTORE_APPLY_KEEP_EXPECTED_STATE_INVALID' USING ERRCODE='22023';
        END IF;
        IF v_current IS NULL OR v_current IS DISTINCT FROM v_expected THEN
          RAISE EXCEPTION 'RESTORE_APPLY_KEEP_TARGET_CHANGED' USING ERRCODE='40001';
        END IF;
        v_keep_count := v_keep_count + 1;
        CONTINUE;
      END IF;

      -- E24 Paket 4b-1 (Entscheidung P4-F1): Einträge eines Spielers für Termine nach seinem
      -- Mannschaftswechsel werden weggelassen. Gleiche Bedingung wie public.e24_guard_write_after_transfer.
      -- Weggelassen nur, solange der Grund weiter besteht und kein Eintrag entstanden ist.
      IF v_row->>'operation' = 'skip' AND v_row->>'status' = 'ready' THEN
        IF v_row->>'reason' IS DISTINCT FROM 'PLAYER_TRANSFERRED_OUT' OR v_row ? 'insertData' THEN
          RAISE EXCEPTION 'RESTORE_APPLY_OPERATION_INVALID' USING ERRCODE='22023';
        END IF;
        SELECT public.e24_event_at(t.training_date, t.start_time) INTO v_event_at
          FROM public.trainings t WHERE t.id = v_training_id;
        IF v_current IS NOT NULL
           OR v_event_at IS NULL
           OR NOT EXISTS (SELECT 1 FROM public.player_team_memberships m
                           WHERE m.player_id = v_player_id AND m.team_id = p_team_id
                             AND m.end_reason = 'transfer_out' AND m.valid_to <= v_event_at)
           OR EXISTS (SELECT 1 FROM public.player_team_memberships m
                       WHERE m.player_id = v_player_id AND m.team_id = p_team_id
                         AND m.valid_from <= v_event_at AND (m.valid_to IS NULL OR v_event_at < m.valid_to)) THEN
          RAISE EXCEPTION 'RESTORE_APPLY_TARGET_CHANGED' USING ERRCODE='40001';
        END IF;
        v_skip_count := v_skip_count + 1;
        CONTINUE;
      END IF;

      IF v_row->>'operation' = 'insert' AND v_row->>'status' = 'manual_review' THEN
        v_data := v_row->'insertData';
        v_allowed := CASE v_table
          WHEN 'attendance' THEN ARRAY['training_id','player_id','present']
          ELSE ARRAY['training_id','player_id','status','created_at'] END;
        IF v_data IS NULL OR jsonb_typeof(v_data) <> 'object'
           OR v_data->>'training_id' IS DISTINCT FROM v_training_id::text
           OR v_data->>'player_id' IS DISTINCT FROM v_player_id::text
           OR NOT (v_data ? v_value_field)
           OR EXISTS (SELECT 1 FROM jsonb_object_keys(CASE WHEN jsonb_typeof(v_data) = 'object' THEN v_data ELSE '{}'::jsonb END) AS keys(k) WHERE NOT (k = ANY(v_allowed)))
           OR (v_table = 'attendance' AND jsonb_typeof(v_data->'present') IS DISTINCT FROM 'boolean')
           OR (v_table = 'training_responses' AND (jsonb_typeof(v_data->'status') IS DISTINCT FROM 'string'
               OR NOT (v_data->>'status' = ANY(ARRAY['open','yes','no'])))) THEN
          RAISE EXCEPTION 'RESTORE_APPLY_INSERT_PAYLOAD_INVALID' USING ERRCODE='22023';
        END IF;
        IF v_data ? 'created_at' THEN
          BEGIN
            IF jsonb_typeof(v_data->'created_at') <> 'string'
               OR (v_data->>'created_at')::timestamptz > v_now THEN
              RAISE EXCEPTION 'RESTORE_APPLY_INSERT_TIMESTAMP_INVALID' USING ERRCODE='22023';
            END IF;
          EXCEPTION
            WHEN invalid_datetime_format OR datetime_field_overflow OR invalid_text_representation THEN
              RAISE EXCEPTION 'RESTORE_APPLY_INSERT_TIMESTAMP_INVALID' USING ERRCODE='22023';
          END;
        END IF;
        v_key := v_table || ':' || v_training_id::text || ':' || v_player_id::text;
        v_required_count := v_required_count + 1;
        IF NOT (p_confirmed_row_keys ? v_key) THEN
          RAISE EXCEPTION 'RESTORE_APPLY_ROW_NOT_CONFIRMED' USING ERRCODE='22023';
        END IF;
        -- Inzwischen angelegter Eintrag: nie überschreiben, sondern abbrechen.
        IF v_current IS NOT NULL THEN
          RAISE EXCEPTION 'RESTORE_APPLY_TARGET_CHANGED' USING ERRCODE='40001';
        END IF;
        IF v_table = 'attendance' THEN
          INSERT INTO public.attendance (training_id, player_id, present)
          VALUES (v_training_id, v_player_id, (v_data->>'present')::boolean);
        ELSIF v_data ? 'created_at' THEN
          INSERT INTO public.training_responses (training_id, player_id, status, created_at)
          VALUES (v_training_id, v_player_id, v_data->>'status', (v_data->>'created_at')::timestamptz);
        ELSE
          INSERT INTO public.training_responses (training_id, player_id, status)
          VALUES (v_training_id, v_player_id, v_data->>'status');
        END IF;
        GET DIAGNOSTICS v_actual_count = ROW_COUNT;
        IF v_actual_count <> 1 THEN
          RAISE EXCEPTION 'RESTORE_APPLY_INSERT_COUNT_INVALID' USING ERRCODE='P0001';
        END IF;
        v_insert_count := v_insert_count + 1;
        CONTINUE;
      END IF;

      RAISE EXCEPTION 'RESTORE_APPLY_OPERATION_INVALID' USING ERRCODE='22023';
    END LOOP;
  END LOOP;

  -- Restore V2 Schritt 4: Nominierungen/Einsätze nach Spieltagen und Spielern.
  -- Die vorhandenen Trigger laufen normal; die Vorschau hat ihre Folgen angezeigt.
  -- Audit-Einträge der Trigger nennen den wiederherstellenden Benutzer.
  PERFORM set_config('request.jwt.claim.sub', p_actor_user_id::text, true);
  FOR v_row IN
    SELECT value FROM jsonb_array_elements(v_plan->'rows')
     WHERE value->>'table' = 'matchday_players'
       AND value->'identity' IS DISTINCT FROM 'null'::jsonb
     ORDER BY value->'identity'->>'matchday_id', value->'identity'->>'player_id'
  LOOP
    BEGIN
      v_matchday_id := NULLIF(v_row->'identity'->>'matchday_id','')::uuid;
      v_player_id := NULLIF(v_row->'identity'->>'player_id','')::uuid;
    EXCEPTION WHEN invalid_text_representation THEN
      RAISE EXCEPTION 'RESTORE_APPLY_ROW_ID_INVALID' USING ERRCODE='22023';
    END;
    IF v_matchday_id IS NULL OR v_player_id IS NULL THEN
      RAISE EXCEPTION 'RESTORE_APPLY_ROW_ID_INVALID' USING ERRCODE='22023';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.matchdays m WHERE m.id = v_matchday_id AND m.team_id = p_team_id)
       OR NOT EXISTS (SELECT 1 FROM public.players p WHERE p.id = v_player_id AND p.team_id = p_team_id) THEN
      RAISE EXCEPTION 'RESTORE_APPLY_LINK_SCOPE_INVALID' USING ERRCODE='42501';
    END IF;

    SELECT jsonb_build_object('matchday_id', mp.matchday_id, 'player_id', mp.player_id,
             'available', mp.available, 'team_number', mp.team_number,
             'goalkeeper', mp.goalkeeper, 'played', mp.played)
      INTO v_current FROM public.matchday_players mp
     WHERE mp.matchday_id = v_matchday_id AND mp.player_id = v_player_id FOR UPDATE;

    IF v_row->>'operation' = 'keep' AND v_row->>'status' = 'ready' THEN
      v_expected := v_row->'expectedCurrent';
      IF v_expected IS NULL OR jsonb_typeof(v_expected) <> 'object'
         OR (SELECT array_agg(k ORDER BY k) FROM jsonb_object_keys(v_expected) AS expected_keys(k))
            IS DISTINCT FROM ARRAY['available','goalkeeper','matchday_id','played','player_id','team_number']
         OR v_expected->>'matchday_id' IS DISTINCT FROM v_matchday_id::text
         OR v_expected->>'player_id' IS DISTINCT FROM v_player_id::text THEN
        RAISE EXCEPTION 'RESTORE_APPLY_KEEP_EXPECTED_STATE_INVALID' USING ERRCODE='22023';
      END IF;
      IF v_current IS NULL OR v_current IS DISTINCT FROM v_expected THEN
        RAISE EXCEPTION 'RESTORE_APPLY_KEEP_TARGET_CHANGED' USING ERRCODE='40001';
      END IF;
      v_keep_count := v_keep_count + 1;
      CONTINUE;
    END IF;

    IF v_row->>'operation' = 'skip' AND v_row->>'status' = 'ready' THEN
      -- Weggelassen nur, solange der Grund weiter besteht und kein Eintrag entstanden ist.
      IF v_current IS NOT NULL
         OR (v_row->>'reason' = 'MATCHDAY_PLAYER_INACTIVE'
             AND EXISTS (SELECT 1 FROM public.players p WHERE p.id = v_player_id AND p.active IS TRUE))
         OR (v_row->>'reason' = 'MATCHDAY_PLAYER_SUSPENDED'
             AND NOT EXISTS (
               SELECT 1 FROM public.training_suspensions s
                WHERE s.team_id = p_team_id AND s.player_id = v_player_id AND s.status = 'open'
                  AND s.intended_matchday_id = v_matchday_id
                  AND NOT EXISTS (SELECT 1 FROM public.training_suspension_exceptions e
                                   WHERE e.suspension_id = s.id AND e.matchday_id = v_matchday_id
                                     AND e.revoked_at IS NULL))) THEN
        RAISE EXCEPTION 'RESTORE_APPLY_TARGET_CHANGED' USING ERRCODE='40001';
      END IF;
      v_skip_count := v_skip_count + 1;
      CONTINUE;
    END IF;

    IF v_row->>'operation' = 'insert' AND v_row->>'status' = 'manual_review' THEN
      v_data := v_row->'insertData';
      IF v_data IS NULL OR jsonb_typeof(v_data) <> 'object'
         OR (SELECT array_agg(k ORDER BY k) FROM jsonb_object_keys(CASE WHEN jsonb_typeof(v_data) = 'object' THEN v_data ELSE '{}'::jsonb END) AS keys(k))
            IS DISTINCT FROM ARRAY['available','goalkeeper','matchday_id','played','player_id','team_number']
         OR v_data->>'matchday_id' IS DISTINCT FROM v_matchday_id::text
         OR v_data->>'player_id' IS DISTINCT FROM v_player_id::text
         OR jsonb_typeof(v_data->'available') IS DISTINCT FROM 'boolean'
         OR jsonb_typeof(v_data->'goalkeeper') IS DISTINCT FROM 'boolean'
         OR jsonb_typeof(v_data->'played') NOT IN ('boolean','null')
         OR jsonb_typeof(v_data->'team_number') NOT IN ('number','null')
         OR (jsonb_typeof(v_data->'team_number') = 'number'
             AND ((v_data->>'team_number') !~ '^[1-4]$')) THEN
        RAISE EXCEPTION 'RESTORE_APPLY_INSERT_PAYLOAD_INVALID' USING ERRCODE='22023';
      END IF;
      v_key := 'matchday_players:' || v_matchday_id::text || ':' || v_player_id::text;
      v_required_count := v_required_count + 1;
      IF NOT (p_confirmed_row_keys ? v_key) THEN
        RAISE EXCEPTION 'RESTORE_APPLY_ROW_NOT_CONFIRMED' USING ERRCODE='22023';
      END IF;
      IF v_current IS NOT NULL THEN
        RAISE EXCEPTION 'RESTORE_APPLY_TARGET_CHANGED' USING ERRCODE='40001';
      END IF;
      INSERT INTO public.matchday_players (matchday_id, player_id, available, team_number, goalkeeper, played)
      VALUES (v_matchday_id, v_player_id, (v_data->>'available')::boolean,
              (v_data->>'team_number')::integer, (v_data->>'goalkeeper')::boolean,
              (v_data->>'played')::boolean);
      GET DIAGNOSTICS v_actual_count = ROW_COUNT;
      IF v_actual_count <> 1 THEN
        RAISE EXCEPTION 'RESTORE_APPLY_INSERT_COUNT_INVALID' USING ERRCODE='P0001';
      END IF;
      v_insert_count := v_insert_count + 1;
      CONTINUE;
    END IF;

    RAISE EXCEPTION 'RESTORE_APPLY_OPERATION_INVALID' USING ERRCODE='22023';
  END LOOP;

  -- Restore V2 Schritt 5: Disziplin-Verbund nach den Nominierungen (siehe Hilfsfunktion).
  v_discipline := ap_br02_private.apply_restore_discipline_rows_v1(v_plan, p_team_id, p_confirmed_row_keys, v_now);
  v_insert_count := v_insert_count + (v_discipline->>'insert')::integer;
  v_relink_count := (v_discipline->>'relink')::integer;
  v_keep_count := v_keep_count + (v_discipline->>'keep')::integer;
  v_skip_count := v_skip_count + (v_discipline->>'skip')::integer;
  v_required_count := v_required_count + (v_discipline->>'required')::integer;

  -- Every confirmation must correspond to exactly one insert/update proposal.
  IF v_required_count <> v_confirm_count
     OR EXISTS (
       SELECT 1 FROM jsonb_array_elements_text(p_confirmed_row_keys) AS confirmations(k)
        WHERE NOT EXISTS (
          SELECT 1 FROM jsonb_array_elements(v_plan->'rows') AS plan_rows(r)
           WHERE (r->>'table') || ':' || COALESCE(r->'identity'->>'id',
                   COALESCE(r->'identity'->>'training_id', r->'identity'->>'matchday_id') || ':' || (r->'identity'->>'player_id')) = k
             AND r->>'operation' IN ('insert','update_newer','relink')
             AND r->>'status' = 'manual_review'
        )
     ) THEN
    RAISE EXCEPTION 'RESTORE_APPLY_CONFIRMATION_SET_MISMATCH' USING ERRCODE='22023';
  END IF;

  v_write_count := v_insert_count + v_update_count + v_relink_count;
  v_blocked_count := (
    SELECT count(*) FROM jsonb_array_elements(v_plan->'rows') AS rows(value)
     WHERE value->>'operation' = 'blocked'
       AND value->>'status' = 'blocked'
       AND value->>'reason' = 'TABLE_NOT_IN_CORE_V1_WRITE_SCOPE'
       AND value->'identity' = 'null'::jsonb
       AND NOT (COALESCE(value->>'table','') = ANY(ARRAY['positions','players','seasons','training_series','trainings','matchdays']))
  );
  IF EXISTS (
    SELECT 1 FROM jsonb_array_elements(v_plan->'rows') AS rows(value)
     WHERE value->>'operation' = 'blocked'
       AND (value->>'status' IS DISTINCT FROM 'blocked'
            OR value->>'reason' IS DISTINCT FROM 'TABLE_NOT_IN_CORE_V1_WRITE_SCOPE'
            OR value->'identity' IS DISTINCT FROM 'null'::jsonb
            OR COALESCE(value->>'table','') = ANY(ARRAY['positions','players','seasons','training_series','trainings','matchdays']))
  ) THEN
    RAISE EXCEPTION 'RESTORE_APPLY_BLOCKED_ROW_INVALID' USING ERRCODE='22023';
  END IF;

  IF COALESCE((v_plan->'counts'->>'insert')::integer, -1) <> v_insert_count
     OR COALESCE((v_plan->'counts'->>'update')::integer, -1) <> v_update_count
     OR COALESCE((v_plan->'counts'->>'keep')::integer, -1) <> v_keep_count
     OR COALESCE((v_plan->'counts'->>'blocked')::integer, -1) <> v_blocked_count
     OR COALESCE((v_plan->'counts'->>'conflict')::integer, -1) <> 0
     OR COALESCE((v_plan->'counts'->>'skip')::integer, 0) <> v_skip_count
     OR COALESCE((v_plan->'counts'->>'relink')::integer, 0) <> v_relink_count
     OR COALESCE((v_plan->'counts'->>'review')::integer, -1) <> v_write_count
     OR COALESCE((v_plan->>'status'),'') IS DISTINCT FROM (
       CASE WHEN v_blocked_count > 0 THEN 'blocked'
            WHEN v_write_count > 0 THEN 'manual_review'
            ELSE 'ready' END
     ) THEN
    RAISE EXCEPTION 'RESTORE_APPLY_PLAN_COUNTS_MISMATCH' USING ERRCODE='22023';
  END IF;

  v_result := jsonb_build_object(
    'status','succeeded',
    'preview_id',p_preview_id,
    'team_id',p_team_id,
    'insert_count',v_insert_count,
    'update_count',v_update_count,
    'keep_count',v_keep_count,
    'skip_count',v_skip_count,
    'relink_count',v_relink_count,
    'blocked_count',v_blocked_count,
    'write_count',v_write_count,
    'delete_count',0,
    'restore_mode','database_only',
    'assets_restored',false,
    'committed_at',v_now
  );

  UPDATE ap_br02_private.restore_receipts
     SET status='consumed', consumed_at=v_now
   WHERE preview_id=p_preview_id AND status='issued';
  IF NOT FOUND THEN
    RAISE EXCEPTION 'RESTORE_APPLY_RECEIPT_CONSUME_FAILED' USING ERRCODE='40001';
  END IF;

  INSERT INTO ap_br02_private.restore_attempts (
    attempt_id,preview_id,actor_user_id,team_id,
    package_fingerprint,preview_fingerprint,target_fingerprint,contract_version,
    status,result,write_count,insert_count,update_count,keep_count,skip_count,blocked_count,committed_at
  ) VALUES (
    gen_random_uuid(),p_preview_id,p_actor_user_id,p_team_id,
    p_package_fingerprint,p_preview_fingerprint,p_target_fingerprint,v_receipt.contract_version,
    'succeeded',v_result,v_write_count,v_insert_count,v_update_count,v_keep_count,v_skip_count,v_blocked_count,v_now
  );

  RETURN v_result || jsonb_build_object('replayed',false);
END;
$apply$;

REVOKE ALL ON FUNCTION ap_br02_private.apply_restore_preview_receipt_v1(
  uuid, uuid, uuid, text, text, text, jsonb
) FROM PUBLIC, anon, authenticated, service_role;

DO $postflight$
BEGIN
  IF md5(pg_get_functiondef('ap_br02_private.apply_restore_preview_receipt_v1(uuid,uuid,uuid,text,text,text,jsonb)'::regprocedure)) <> '909eb5056d184df4107fb873310bff3d' THEN
    RAISE EXCEPTION 'E24 4b-1 Postflight: Apply-Funktion entspricht nicht dem geprüften Entwurf';
  END IF;
  IF has_function_privilege('authenticated','ap_br02_private.apply_restore_preview_receipt_v1(uuid,uuid,uuid,text,text,text,jsonb)','execute')
     OR has_function_privilege('service_role','ap_br02_private.apply_restore_preview_receipt_v1(uuid,uuid,uuid,text,text,text,jsonb)','execute')
     OR has_function_privilege('anon','ap_br02_private.apply_restore_preview_receipt_v1(uuid,uuid,uuid,text,text,text,jsonb)','execute') THEN
    RAISE EXCEPTION '%: Ausführungsrechte der Apply-Funktion weichen ab', 'E24 4b-1 Postflight';
  END IF;
END
$postflight$;

COMMIT;
