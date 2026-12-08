-- AP-BR02 RS07 – Restore Apply V1: Original-Zeitstempel beim Insert übernehmen (Befund F-RS07-02).
-- Basis: ap_br02_private.apply_restore_preview_receipt_v1 aus 20261206190000_ap_br02_restore_apply_v1.sql
-- (in DEV als 20261207065513 angewendet; Live-prosrc am 08.12.2026 per md5 als identisch geprüft).
-- Änderung ausschließlich:
--   1. Insert-Allowlists der sechs Kern-Tabellen um created_at (alle) und updated_at (alle außer positions) erweitert.
--   2. Neue Prüfung RESTORE_APPLY_INSERT_TIMESTAMP_INVALID: Zeitstempel gültig, nicht in der Zukunft,
--      updated_at nicht vor created_at.
-- Signatur, SECURITY DEFINER, search_path, Wrapper und Rechte bleiben unverändert.
-- Abwärtskompatibel: Pläne ohne Zeitstempel (alter Preview-Handler) bleiben gültig.
-- Keine Tabellen-, Daten-, RLS- oder Storage-Änderung. Kein DELETE.
BEGIN;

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
       NOT (COALESCE(value->>'table','') = ANY(ARRAY['positions','players','seasons','training_series','trainings','matchdays']))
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

  -- Every confirmation must correspond to exactly one insert/update proposal.
  IF v_required_count <> v_confirm_count
     OR EXISTS (
       SELECT 1 FROM jsonb_array_elements_text(p_confirmed_row_keys) AS confirmations(k)
        WHERE NOT EXISTS (
          SELECT 1 FROM jsonb_array_elements(v_plan->'rows') AS plan_rows(r)
           WHERE (r->>'table') || ':' || (r->'identity'->>'id') = k
             AND r->>'operation' IN ('insert','update_newer')
             AND r->>'status' = 'manual_review'
        )
     ) THEN
    RAISE EXCEPTION 'RESTORE_APPLY_CONFIRMATION_SET_MISMATCH' USING ERRCODE='22023';
  END IF;

  v_write_count := v_insert_count + v_update_count;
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

COMMIT;
