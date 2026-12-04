-- AP-BR02 RS05.32: authenticated, server-side preview receipt issuance.
-- DEV first. This migration adds one narrow RPC; it does not execute Restore/Apply.
-- The caller JWT is mandatory so auth.uid() is the only Actor source.
-- The Edge Function must calculate canonical fingerprints from the validated package,
-- preview response and target closure. Apply must independently recalculate and compare.
BEGIN;

CREATE OR REPLACE FUNCTION ap_br02_private.issue_restore_preview_receipt_v1(
  p_team_id uuid,
  p_selected_club_id uuid,
  p_package_fingerprint text,
  p_preview_fingerprint text,
  p_target_fingerprint text,
  p_confirmed_skip_conflict_ids jsonb,
  p_contract_version text,
  p_package_version integer,
  p_snapshot_version integer
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public, ap_br02_private, auth
AS $function$
DECLARE
  v_actor uuid := auth.uid();
  v_team_club uuid;
  v_is_team_admin boolean;
  v_preview_id uuid;
  v_expires_at timestamptz;
  v_reused boolean := false;
  v_now timestamptz := transaction_timestamp();
  v_conflict_count integer;
BEGIN
  IF v_actor IS NULL THEN
    RAISE EXCEPTION 'RESTORE_RECEIPT_AUTH_REQUIRED' USING ERRCODE='42501';
  END IF;
  IF p_team_id IS NULL THEN
    RAISE EXCEPTION 'RESTORE_RECEIPT_TEAM_REQUIRED' USING ERRCODE='22023';
  END IF;
  IF p_package_fingerprint IS NULL OR p_package_fingerprint !~ '^[0-9a-f]{64}$'
     OR p_preview_fingerprint IS NULL OR p_preview_fingerprint !~ '^[0-9a-f]{64}$'
     OR p_target_fingerprint IS NULL OR p_target_fingerprint !~ '^[0-9a-f]{64}$' THEN
    RAISE EXCEPTION 'RESTORE_RECEIPT_FINGERPRINT_INVALID' USING ERRCODE='22023';
  END IF;
  IF p_contract_version IS NULL OR length(btrim(p_contract_version)) NOT BETWEEN 1 AND 64
     OR p_package_version <> 1 OR p_snapshot_version <> 16 THEN
    RAISE EXCEPTION 'RESTORE_RECEIPT_VERSION_UNSUPPORTED' USING ERRCODE='22023';
  END IF;
  IF p_confirmed_skip_conflict_ids IS NULL
     OR jsonb_typeof(p_confirmed_skip_conflict_ids) <> 'array'
     OR jsonb_array_length(p_confirmed_skip_conflict_ids) > 1000 THEN
    RAISE EXCEPTION 'RESTORE_RECEIPT_CONFLICT_LIST_INVALID' USING ERRCODE='22023';
  END IF;

  SELECT count(*) INTO v_conflict_count
  FROM jsonb_array_elements(p_confirmed_skip_conflict_ids) AS x(value)
  WHERE jsonb_typeof(x.value) <> 'string'
     OR length(btrim(x.value #>> '{}')) = 0
     OR length(x.value #>> '{}') > 128;
  IF v_conflict_count > 0 THEN
    RAISE EXCEPTION 'RESTORE_RECEIPT_CONFLICT_ID_INVALID' USING ERRCODE='22023';
  END IF;
  SELECT count(DISTINCT value) INTO v_conflict_count
  FROM jsonb_array_elements_text(p_confirmed_skip_conflict_ids) AS x(value);
  IF v_conflict_count <> jsonb_array_length(p_confirmed_skip_conflict_ids) THEN
    RAISE EXCEPTION 'RESTORE_RECEIPT_CONFLICT_IDS_DUPLICATE' USING ERRCODE='22023';
  END IF;

  SELECT t.club_id INTO v_team_club
  FROM public.teams t
  WHERE t.id = p_team_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'RESTORE_RECEIPT_TEAM_NOT_FOUND' USING ERRCODE='22023';
  END IF;

  v_is_team_admin := public.is_team_admin(p_team_id);
  IF v_is_team_admin THEN
    IF p_selected_club_id IS NOT NULL AND p_selected_club_id IS DISTINCT FROM v_team_club THEN
      RAISE EXCEPTION 'RESTORE_RECEIPT_CLUB_TEAM_MISMATCH' USING ERRCODE='42501';
    END IF;
  ELSE
    IF v_team_club IS NULL OR p_selected_club_id IS DISTINCT FROM v_team_club
       OR NOT public.can_manage_club_context(v_team_club)
       OR NOT EXISTS (
         SELECT 1 FROM public.user_club_context ctx
         WHERE ctx.user_id = v_actor AND ctx.club_id = v_team_club
       ) THEN
      RAISE EXCEPTION 'RESTORE_RECEIPT_SCOPE_DENIED' USING ERRCODE='42501';
    END IF;
  END IF;


  -- Serialize identical issuance requests. Return an existing still-valid receipt
  -- rather than creating multiple simultaneously usable receipts for the same preview.
  PERFORM pg_advisory_xact_lock(hashtextextended(
    v_actor::text || ':' || p_team_id::text || ':' || p_package_fingerprint || ':' ||
    p_preview_fingerprint || ':' || p_target_fingerprint || ':' || p_contract_version, 0
  ));

  SELECT r.preview_id, r.expires_at
    INTO v_preview_id, v_expires_at
  FROM ap_br02_private.restore_receipts r
  WHERE r.actor_user_id = v_actor
    AND r.team_id = p_team_id
    AND r.selected_club_id IS NOT DISTINCT FROM p_selected_club_id
    AND r.package_fingerprint = p_package_fingerprint
    AND r.preview_fingerprint = p_preview_fingerprint
    AND r.target_fingerprint = p_target_fingerprint
    AND r.contract_version = p_contract_version
    AND r.confirmed_skip_conflict_ids = p_confirmed_skip_conflict_ids
    AND r.package_version = p_package_version
    AND r.snapshot_version = p_snapshot_version
    AND r.status = 'issued'
    AND r.expires_at > v_now
  ORDER BY r.created_at DESC
  LIMIT 1
  FOR UPDATE;

  IF v_preview_id IS NULL THEN
    v_expires_at := v_now + interval '15 minutes';
    INSERT INTO ap_br02_private.restore_receipts (
      actor_user_id, scope_type, team_id, selected_club_id,
      package_fingerprint, preview_fingerprint, target_fingerprint,
      confirmed_skip_conflict_ids, contract_version,
      package_version, snapshot_version, status, created_at, expires_at
    ) VALUES (
      v_actor, 'team', p_team_id, p_selected_club_id,
      p_package_fingerprint, p_preview_fingerprint, p_target_fingerprint,
      p_confirmed_skip_conflict_ids, p_contract_version,
      p_package_version, p_snapshot_version, 'issued', v_now, v_expires_at
    )
    RETURNING preview_id INTO v_preview_id;
  ELSE
    v_reused := true;
  END IF;

  RETURN jsonb_build_object(
    'preview_id', v_preview_id,
    'expires_at', v_expires_at,
    'expires_in_seconds', greatest(0, floor(extract(epoch FROM (v_expires_at - v_now)))::integer),
    'scope_type', 'team',
    'team_id', p_team_id,
    'selected_club_id', p_selected_club_id,
    'reused', v_reused
  );
END;
$function$;

REVOKE ALL ON FUNCTION ap_br02_private.issue_restore_preview_receipt_v1(
  uuid, uuid, text, text, text, jsonb, text, integer, integer
) FROM PUBLIC, anon, service_role;
GRANT USAGE ON SCHEMA ap_br02_private TO authenticated;
GRANT EXECUTE ON FUNCTION ap_br02_private.issue_restore_preview_receipt_v1(
  uuid, uuid, text, text, text, jsonb, text, integer, integer
) TO authenticated;

COMMENT ON FUNCTION ap_br02_private.issue_restore_preview_receipt_v1(
  uuid, uuid, text, text, text, jsonb, text, integer, integer
) IS
'Issues/reuses a 15-minute AP-BR02 Team Restore preview receipt. Actor is auth.uid(); verifies team admin or existing club-admin team scope. Does not execute restore writes. Apply must independently recalculate package, preview and target fingerprints and recheck authorization.';


-- PostgREST exposes public by default; keep the storage function private and
-- provide this narrow authenticated wrapper for the caller-JWT Edge Function.
CREATE OR REPLACE FUNCTION public.ap_br02_issue_restore_preview_receipt_v1(
  p_team_id uuid,
  p_selected_club_id uuid,
  p_package_fingerprint text,
  p_preview_fingerprint text,
  p_target_fingerprint text,
  p_confirmed_skip_conflict_ids jsonb,
  p_contract_version text,
  p_package_version integer,
  p_snapshot_version integer
)
RETURNS jsonb
LANGUAGE sql
SECURITY DEFINER
SET search_path = pg_catalog, public, ap_br02_private, auth
AS $wrapper$
  SELECT ap_br02_private.issue_restore_preview_receipt_v1(
    p_team_id, p_selected_club_id, p_package_fingerprint,
    p_preview_fingerprint, p_target_fingerprint,
    p_confirmed_skip_conflict_ids, p_contract_version,
    p_package_version, p_snapshot_version
  );
$wrapper$;

REVOKE ALL ON FUNCTION public.ap_br02_issue_restore_preview_receipt_v1(
  uuid, uuid, text, text, text, jsonb, text, integer, integer
) FROM PUBLIC, anon, service_role;
GRANT EXECUTE ON FUNCTION public.ap_br02_issue_restore_preview_receipt_v1(
  uuid, uuid, text, text, text, jsonb, text, integer, integer
) TO authenticated;
COMMENT ON FUNCTION public.ap_br02_issue_restore_preview_receipt_v1(
  uuid, uuid, text, text, text, jsonb, text, integer, integer
) IS
'PostgREST public wrapper for AP-BR02 receipt issuance. Requires caller JWT; actor is auth.uid(). No restore writes.';

COMMIT;
