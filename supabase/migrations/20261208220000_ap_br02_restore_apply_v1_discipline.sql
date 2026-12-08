-- AP-BR02 Restore V2 Schritt 5 (Kaderempfehlung) – Disziplin-Verbund.
-- Basis: ap_br02_private.apply_restore_preview_receipt_v1 aus
-- 20261208200000_ap_br02_restore_apply_v1_matchday_players.sql (in DEV als 20261208191844 angewendet).
-- Entscheidungen des Nutzers (08.12.2026, „Vorschlag ok“):
--   1. Neu verknüpfen + Fehlendes als ganze Kette ergänzen; nichts neu berechnen, nichts Vorhandenes ändern.
--      Neu verknüpfen füllt nur einen heute LEEREN player_id (nach Löschen + Wiederherstellen eines Spielers).
--   2. Benutzer-Verweise bleiben, wenn das Konto noch existiert, sonst leer (Namens-Snapshots bleiben).
--   3. Widersprüche zum heutigen Stand werden weggelassen (skip) und in der Vorschau angezeigt.
--   4. Offene Sperren/Rücksetzungen mit fehlendem oder vergangenem Spieltag kommen unverändert zurück (Hinweis).
-- Schema-Lesung DEV 08.12.2026: keine Trigger auf den fünf Disziplin-Tabellen, nur Schreibschutz der Protokolle.
-- Änderung:
--   1. Neue Hilfsfunktion ap_br02_private.apply_restore_discipline_rows_v1 (SECURITY INVOKER, nur aus der
--      Apply-Funktion aufgerufen, keine Rechte für PUBLIC/anon/authenticated/service_role):
--      Phase 1 keep (Eintrag existiert in der Mannschaft) / skip / relink (UPDATE nur player_id, nur wenn leer);
--      Phase 2 insert mit exakter Spaltenliste, Mannschafts-/Eltern-/Spielerprüfung, Zeitprüfung,
--      Benutzer-Verweis-Regel; Eindeutigkeitsverletzung = RESTORE_APPLY_TARGET_CHANGED.
--   2. apply_restore_preview_receipt_v1: Planprüfung für die neun Tabellen (Identität {id}, keep/insert/relink/skip),
--      Aufruf der Hilfsfunktion nach den Nominierungen, Bestätigungsschlüssel tabelle:id auch für relink,
--      Zähler relink (fehlend in alten Plänen = 0), write_count = insert + update + relink.
-- Ältere Pläne (Disziplin als Scope-Ausschluss, identity null) bleiben gültig.
-- Spielarten-Einstellungen der Mannschaft bleiben ausgeschlossen (nur Anzeige).
-- Signatur, SECURITY DEFINER, search_path, Wrapper und Rechte der Apply-Funktion bleiben unverändert.
-- Keine Tabellen-, RLS- oder Storage-Änderung. Kein DELETE.
BEGIN;

CREATE OR REPLACE FUNCTION ap_br02_private.apply_restore_discipline_rows_v1(
  p_plan jsonb,
  p_team_id uuid,
  p_confirmed_row_keys jsonb,
  p_now timestamptz
)
RETURNS jsonb
LANGUAGE plpgsql
SET search_path = pg_catalog, public, ap_br02_private, auth
AS $discipline$
DECLARE
  v_disc constant text[] := ARRAY['training_behavior_events','training_suspensions','training_suspension_exceptions','matchday_early_suspension_resets','matchday_nomination_reminders'];
  v_all constant text[] := ARRAY['training_behavior_events','training_suspensions','training_suspension_exceptions','matchday_early_suspension_resets','matchday_nomination_reminders','training_behavior_event_audit','training_suspension_audit','matchday_early_suspension_reset_audit','matchday_nomination_reminder_audit'];
  v_row jsonb;
  v_data jsonb;
  v_table text;
  v_id uuid;
  v_player_id uuid;
  v_ref uuid;
  v_key text;
  v_columns text[];
  v_users text[];
  v_times text[];
  v_field text;
  v_n integer;
  v_insert integer := 0;
  v_relink integer := 0;
  v_keep integer := 0;
  v_skip integer := 0;
  v_required integer := 0;
BEGIN
  -- Phase 1: behalten, weglassen, neu verknüpfen (nur leerer player_id wird gefüllt).
  FOREACH v_table IN ARRAY v_all LOOP
    FOR v_row IN
      SELECT value FROM jsonb_array_elements(p_plan->'rows')
       WHERE value->>'table' = v_table
         AND value->'identity' IS DISTINCT FROM 'null'::jsonb
         AND value->>'operation' IN ('keep','skip','relink')
       ORDER BY value->'identity'->>'id'
    LOOP
      BEGIN
        v_id := NULLIF(v_row->'identity'->>'id','')::uuid;
      EXCEPTION WHEN invalid_text_representation THEN
        RAISE EXCEPTION 'RESTORE_APPLY_ROW_ID_INVALID' USING ERRCODE='22023';
      END;
      IF v_id IS NULL THEN
        RAISE EXCEPTION 'RESTORE_APPLY_ROW_ID_INVALID' USING ERRCODE='22023';
      END IF;

      IF v_row->>'operation' = 'skip' THEN
        v_skip := v_skip + 1;
        CONTINUE;
      END IF;

      IF v_row->>'operation' = 'keep' THEN
        v_n := CASE v_table
          WHEN 'training_behavior_event_audit' THEN (SELECT count(*) FROM public.training_behavior_event_audit a
              JOIN public.training_behavior_events e ON e.id = a.event_id WHERE a.id = v_id AND e.team_id = p_team_id)
          WHEN 'training_suspension_audit' THEN (SELECT count(*) FROM public.training_suspension_audit a
              WHERE a.id = v_id AND (EXISTS (SELECT 1 FROM public.training_suspensions s WHERE s.id = a.suspension_id AND s.team_id = p_team_id)
                                  OR EXISTS (SELECT 1 FROM public.training_suspension_exceptions x WHERE x.id = a.exception_id AND x.team_id = p_team_id)))
          WHEN 'matchday_early_suspension_reset_audit' THEN (SELECT count(*) FROM public.matchday_early_suspension_reset_audit a
              JOIN public.matchday_early_suspension_resets r ON r.id = a.reset_id WHERE a.id = v_id AND r.team_id = p_team_id)
          WHEN 'matchday_nomination_reminder_audit' THEN (SELECT count(*) FROM public.matchday_nomination_reminder_audit a
              JOIN public.matchday_nomination_reminders n ON n.id = a.reminder_id WHERE a.id = v_id AND n.team_id = p_team_id)
          ELSE NULL END;
        IF v_n IS NULL THEN
          EXECUTE format('SELECT count(*) FROM public.%I WHERE id = $1 AND team_id = $2', v_table) INTO v_n USING v_id, p_team_id;
        END IF;
        IF v_n <> 1 THEN
          RAISE EXCEPTION 'RESTORE_APPLY_KEEP_TARGET_CHANGED' USING ERRCODE='40001';
        END IF;
        v_keep := v_keep + 1;
        CONTINUE;
      END IF;

      -- relink
      IF NOT (v_table = ANY(v_disc)) THEN
        RAISE EXCEPTION 'RESTORE_APPLY_OPERATION_INVALID' USING ERRCODE='22023';
      END IF;
      IF jsonb_typeof(v_row->'relinkData') IS DISTINCT FROM 'object'
         OR (SELECT array_agg(k ORDER BY k) FROM jsonb_object_keys(v_row->'relinkData') AS keys(k)) IS DISTINCT FROM ARRAY['player_id'] THEN
        RAISE EXCEPTION 'RESTORE_APPLY_INSERT_PAYLOAD_INVALID' USING ERRCODE='22023';
      END IF;
      BEGIN
        v_player_id := NULLIF(v_row->'relinkData'->>'player_id','')::uuid;
      EXCEPTION WHEN invalid_text_representation THEN
        RAISE EXCEPTION 'RESTORE_APPLY_ROW_ID_INVALID' USING ERRCODE='22023';
      END;
      IF v_player_id IS NULL OR NOT EXISTS (SELECT 1 FROM public.players p WHERE p.id = v_player_id AND p.team_id = p_team_id) THEN
        RAISE EXCEPTION 'RESTORE_APPLY_LINK_SCOPE_INVALID' USING ERRCODE='42501';
      END IF;
      v_key := v_table || ':' || v_id::text;
      v_required := v_required + 1;
      IF NOT (p_confirmed_row_keys ? v_key) THEN
        RAISE EXCEPTION 'RESTORE_APPLY_ROW_NOT_CONFIRMED' USING ERRCODE='22023';
      END IF;
      BEGIN
        EXECUTE format('UPDATE public.%I SET player_id = $1 WHERE id = $2 AND team_id = $3 AND player_id IS NULL', v_table)
          USING v_player_id, v_id, p_team_id;
        GET DIAGNOSTICS v_n = ROW_COUNT;
      EXCEPTION WHEN unique_violation THEN
        RAISE EXCEPTION 'RESTORE_APPLY_TARGET_CHANGED' USING ERRCODE='40001';
      END;
      IF v_n <> 1 THEN
        RAISE EXCEPTION 'RESTORE_APPLY_TARGET_CHANGED' USING ERRCODE='40001';
      END IF;
      v_relink := v_relink + 1;
    END LOOP;
  END LOOP;

  -- Phase 2: fehlende Einträge genau wie im Backup (Kette: Ereignis → Sperre → Ausnahme,
  -- dann Rücksetzungen, Vormerkungen und zuletzt Protokolle). Keine Trigger auf diesen
  -- Tabellen (Schema-Lesung DEV 08.12.2026), keine Neuberechnung.
  FOREACH v_table IN ARRAY v_all LOOP
    v_columns := CASE v_table
      WHEN 'training_behavior_events' THEN ARRAY['id','team_id','season_id','training_id','training_date_snapshot','training_name_snapshot','player_id','player_name_snapshot','event_type','reason','status','awarded_by','awarded_at','voided_by','voided_at','void_reason','created_at','updated_at']
      WHEN 'training_suspensions' THEN ARRAY['id','team_id','season_id','player_id','player_name_snapshot','source_event_id','suspension_type','status','intended_matchday_id','intended_matchday_date_snapshot','intended_matchday_opponent_snapshot','served_matchday_id','served_matchday_date_snapshot','served_matchday_opponent_snapshot','created_by','created_at','served_at','expired_at','voided_by','voided_at','void_reason','manual_target_locked']
      WHEN 'training_suspension_exceptions' THEN ARRAY['id','suspension_id','team_id','team_name_snapshot','player_id','player_name_snapshot','matchday_id','matchday_date_snapshot','matchday_opponent_snapshot','reason','granted_by','granted_by_snapshot','granted_at','revoked_by','revoked_by_snapshot','revoked_at','revoke_reason']
      WHEN 'matchday_early_suspension_resets' THEN ARRAY['id','team_id','team_name_snapshot','season_id','season_name_snapshot','player_id','player_name_snapshot','matchday_id','matchday_date_snapshot','matchday_opponent_snapshot','status','reason','created_by','created_by_snapshot','created_at','applied_at','cancelled_by','cancelled_by_snapshot','cancelled_at','cancel_reason']
      WHEN 'matchday_nomination_reminders' THEN ARRAY['id','team_id','team_name_snapshot','player_id','player_name_snapshot','source_matchday_id','source_matchday_date_snapshot','source_matchday_opponent_snapshot','source_nomination_snapshot','status','reason','created_by','created_by_snapshot','created_at','fulfilled_matchday_id','fulfilled_matchday_date_snapshot','fulfilled_at','cancelled_by','cancelled_by_snapshot','cancelled_at','cancel_reason']
      WHEN 'training_behavior_event_audit' THEN ARRAY['id','event_id','action','old_values','new_values','reason','changed_by','changed_at','changed_by_snapshot']
      WHEN 'training_suspension_audit' THEN ARRAY['id','suspension_id','action','old_values','new_values','reason','changed_by','changed_at','exception_id','changed_by_snapshot']
      WHEN 'matchday_early_suspension_reset_audit' THEN ARRAY['id','reset_id','action','old_values','new_values','reason','changed_by','changed_by_snapshot','changed_at']
      WHEN 'matchday_nomination_reminder_audit' THEN ARRAY['id','reminder_id','action','old_values','new_values','reason','changed_by','changed_by_snapshot','changed_at']
    END;
    v_users := CASE v_table
      WHEN 'training_behavior_events' THEN ARRAY['awarded_by','voided_by']
      WHEN 'training_suspensions' THEN ARRAY['created_by','voided_by']
      WHEN 'training_suspension_exceptions' THEN ARRAY['granted_by','revoked_by']
      WHEN 'matchday_early_suspension_resets' THEN ARRAY['created_by','cancelled_by']
      WHEN 'matchday_nomination_reminders' THEN ARRAY['created_by','cancelled_by']
      ELSE ARRAY['changed_by']
    END;
    v_times := CASE v_table
      WHEN 'training_behavior_events' THEN ARRAY['awarded_at','created_at','updated_at']
      WHEN 'training_suspensions' THEN ARRAY['created_at']
      WHEN 'training_suspension_exceptions' THEN ARRAY['granted_at']
      WHEN 'matchday_early_suspension_resets' THEN ARRAY['created_at']
      WHEN 'matchday_nomination_reminders' THEN ARRAY['created_at']
      ELSE ARRAY['changed_at']
    END;

    FOR v_row IN
      SELECT value FROM jsonb_array_elements(p_plan->'rows')
       WHERE value->>'table' = v_table
         AND value->'identity' IS DISTINCT FROM 'null'::jsonb
         AND value->>'operation' = 'insert'
       ORDER BY value->'identity'->>'id'
    LOOP
      BEGIN
        v_id := NULLIF(v_row->'identity'->>'id','')::uuid;
      EXCEPTION WHEN invalid_text_representation THEN
        RAISE EXCEPTION 'RESTORE_APPLY_ROW_ID_INVALID' USING ERRCODE='22023';
      END;
      v_data := v_row->'insertData';
      IF v_id IS NULL OR jsonb_typeof(v_data) IS DISTINCT FROM 'object'
         OR (SELECT array_agg(k ORDER BY k) FROM jsonb_object_keys(v_data) AS keys(k))
            IS DISTINCT FROM (SELECT array_agg(c ORDER BY c) FROM unnest(v_columns) AS cols(c))
         OR v_data->>'id' IS DISTINCT FROM v_id::text THEN
        RAISE EXCEPTION 'RESTORE_APPLY_INSERT_PAYLOAD_INVALID' USING ERRCODE='22023';
      END IF;

      BEGIN
        -- Mannschaft, Spieler und Elternbezüge müssen zur Zielmannschaft gehören.
        IF v_table = ANY(v_disc) THEN
          IF v_data->>'team_id' IS DISTINCT FROM p_team_id::text THEN
            RAISE EXCEPTION 'RESTORE_APPLY_LINK_SCOPE_INVALID' USING ERRCODE='42501';
          END IF;
          v_player_id := NULLIF(v_data->>'player_id','')::uuid;
          IF v_player_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM public.players p WHERE p.id = v_player_id AND p.team_id = p_team_id) THEN
            RAISE EXCEPTION 'RESTORE_APPLY_LINK_SCOPE_INVALID' USING ERRCODE='42501';
          END IF;
        END IF;
        IF (v_table = 'training_suspensions' AND NOT EXISTS (SELECT 1 FROM public.training_behavior_events e
              WHERE e.id = NULLIF(v_data->>'source_event_id','')::uuid AND e.team_id = p_team_id))
           OR (v_table = 'training_suspension_exceptions' AND NOT EXISTS (SELECT 1 FROM public.training_suspensions s
              WHERE s.id = NULLIF(v_data->>'suspension_id','')::uuid AND s.team_id = p_team_id))
           OR (v_table = 'matchday_nomination_reminders' AND (
                (v_data->>'source_matchday_id' IS NOT NULL AND NOT EXISTS (SELECT 1 FROM public.matchdays m
                   WHERE m.id = (v_data->>'source_matchday_id')::uuid AND m.team_id = p_team_id))
             OR (v_data->>'fulfilled_matchday_id' IS NOT NULL AND NOT EXISTS (SELECT 1 FROM public.matchdays m
                   WHERE m.id = (v_data->>'fulfilled_matchday_id')::uuid AND m.team_id = p_team_id))))
           OR (v_table = 'training_behavior_event_audit' AND NOT EXISTS (SELECT 1 FROM public.training_behavior_events e
              WHERE e.id = NULLIF(v_data->>'event_id','')::uuid AND e.team_id = p_team_id))
           OR (v_table = 'training_suspension_audit' AND NOT (
                EXISTS (SELECT 1 FROM public.training_suspensions s WHERE s.id = NULLIF(v_data->>'suspension_id','')::uuid AND s.team_id = p_team_id)
             OR EXISTS (SELECT 1 FROM public.training_suspension_exceptions x WHERE x.id = NULLIF(v_data->>'exception_id','')::uuid AND x.team_id = p_team_id)))
           OR (v_table = 'matchday_early_suspension_reset_audit' AND NOT EXISTS (SELECT 1 FROM public.matchday_early_suspension_resets r
              WHERE r.id = NULLIF(v_data->>'reset_id','')::uuid AND r.team_id = p_team_id))
           OR (v_table = 'matchday_nomination_reminder_audit' AND NOT EXISTS (SELECT 1 FROM public.matchday_nomination_reminders n
              WHERE n.id = NULLIF(v_data->>'reminder_id','')::uuid AND n.team_id = p_team_id)) THEN
          RAISE EXCEPTION 'RESTORE_APPLY_LINK_SCOPE_INVALID' USING ERRCODE='42501';
        END IF;

        -- Zeitpunkte nicht in der Zukunft.
        FOREACH v_field IN ARRAY v_times LOOP
          IF v_data->>v_field IS NOT NULL AND (v_data->>v_field)::timestamptz > p_now THEN
            RAISE EXCEPTION 'RESTORE_APPLY_INSERT_TIMESTAMP_INVALID' USING ERRCODE='22023';
          END IF;
        END LOOP;

        -- Entscheidung des Nutzers: Benutzer-Verweis bleibt nur, wenn das Konto noch existiert;
        -- sonst leer (Namens-Snapshots bleiben unverändert).
        FOREACH v_field IN ARRAY v_users LOOP
          v_ref := NULLIF(v_data->>v_field,'')::uuid;
          IF v_ref IS NOT NULL AND NOT EXISTS (SELECT 1 FROM auth.users u WHERE u.id = v_ref) THEN
            v_data := jsonb_set(v_data, ARRAY[v_field], 'null'::jsonb);
          END IF;
        END LOOP;
      EXCEPTION
        WHEN invalid_text_representation THEN
          RAISE EXCEPTION 'RESTORE_APPLY_INSERT_PAYLOAD_INVALID' USING ERRCODE='22023';
        WHEN invalid_datetime_format OR datetime_field_overflow THEN
          RAISE EXCEPTION 'RESTORE_APPLY_INSERT_TIMESTAMP_INVALID' USING ERRCODE='22023';
      END;

      v_key := v_table || ':' || v_id::text;
      v_required := v_required + 1;
      IF NOT (p_confirmed_row_keys ? v_key) THEN
        RAISE EXCEPTION 'RESTORE_APPLY_ROW_NOT_CONFIRMED' USING ERRCODE='22023';
      END IF;
      EXECUTE format('SELECT count(*) FROM public.%I WHERE id = $1', v_table) INTO v_n USING v_id;
      IF v_n <> 0 THEN
        RAISE EXCEPTION 'RESTORE_APPLY_TARGET_CHANGED' USING ERRCODE='40001';
      END IF;
      BEGIN
        EXECUTE format('INSERT INTO public.%I SELECT * FROM jsonb_populate_record(NULL::public.%I, $1)', v_table, v_table)
          USING v_data;
        GET DIAGNOSTICS v_n = ROW_COUNT;
      EXCEPTION
        WHEN unique_violation THEN
          RAISE EXCEPTION 'RESTORE_APPLY_TARGET_CHANGED' USING ERRCODE='40001';
        WHEN check_violation OR not_null_violation OR foreign_key_violation
             OR invalid_text_representation OR invalid_datetime_format OR datetime_field_overflow THEN
          RAISE EXCEPTION 'RESTORE_APPLY_INSERT_PAYLOAD_INVALID' USING ERRCODE='22023';
      END;
      IF v_n <> 1 THEN
        RAISE EXCEPTION 'RESTORE_APPLY_INSERT_COUNT_INVALID' USING ERRCODE='P0001';
      END IF;
      v_insert := v_insert + 1;
    END LOOP;
  END LOOP;

  RETURN jsonb_build_object('insert', v_insert, 'relink', v_relink, 'keep', v_keep, 'skip', v_skip, 'required', v_required);
END;
$discipline$;

REVOKE ALL ON FUNCTION ap_br02_private.apply_restore_discipline_rows_v1(jsonb, uuid, jsonb, timestamptz)
  FROM PUBLIC, anon, authenticated, service_role;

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
         OR value->>'operation' NOT IN ('keep','insert')
         OR (value->>'operation' = 'keep' AND value->>'status' IS DISTINCT FROM 'ready')
         OR (value->>'operation' = 'insert' AND value->>'status' IS DISTINCT FROM 'manual_review')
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

COMMIT;
