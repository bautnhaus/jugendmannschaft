-- PROD-Fassung (Projekt qdugtpzgefpswnnqbusd), Paket 4b-2. Nur nach gesonderter Freigabe.
-- Rumpf ab Zeile 3 byte-gleich mit 20261214205952_e24_paket_4b2_restore_transfer_history_dev.sql (PROD-Vorprüfung R1 am 15.12.2026: alle geprüften Funktionen gleich DEV).
-- E24 Paket 4b-2 – Wiederherstellung übernimmt Wechselprotokoll und Zeiträume (SQL-ENTWURF, nicht ausgeführt)
-- Grundlage: docs/E24_TECHNIKKONZEPT_PAKET_4_BACKUP.md (W1–W3, W5) und docs/e24-paket-4b2/README.md.
-- Voraussetzung: E24 Paket 1a, 2a, 4b-1; AP-BR02 Restore V2 Schritt 5.
--
-- Änderungen:
--   1. public.player_team_transfers: neue Spalten from_player_id_snapshot und to_player_id_snapshot
--      (Kopie der Spieler-ID, ohne Fremdschlüssel). Ein BEFORE-INSERT-Trigger füllt sie; ändern lassen
--      sie sich danach nicht (bestehende Sperre e24_transfers_reject_mutation, unverändert).
--      Vorhandene Einträge erhalten die Kopie einmalig; dafür wird nur die Änderungssperre für diesen
--      einen UPDATE kurz ausgeschaltet und sofort wieder eingeschaltet (alles in dieser Transaktion).
--   2. ap_br02_private.restore_receipts: package_version 1 oder 2 (Backup-Format).
--   3. ap_br02_private.issue_restore_preview_receipt_v2: nimmt package_version 1 oder 2 an
--      (sonst wortgleich zu DEV, md5 02b60b703c0ae8fda3a00f6d4c64a72a).
--   4. ap_br02_private.apply_restore_preview_receipt_v1 (sonst wortgleich zu DEV nach 4b-1,
--      md5 909eb5056d184df4107fb873310bff3d):
--      a) Beleg mit package_version 1 oder 2.
--      b) Planprüfung: player_team_memberships nur „replace_initial“ (Identität player_id),
--         player_team_transfers nur insert/keep (Identität id) und nur bei Format 2.
--      c) Zeiträume eines in diesem Plan eingefügten Spielers ersetzen genau seinen gerade vom Trigger
--         angelegten Anfangszeitraum; keine Überschneidungen.
--      d) Fehlende Wechsel werden eingefügt; Verweise auf nicht vorhandene Datensätze werden leer,
--         die Kopie der Spieler-ID bleibt.
--      e) Ein eingefügter Spieler darf nicht aktiv sein, wenn sein letzter Vorgang im Protokoll ein
--         Wechsel aus dieser Mannschaft ist.
--      f) Ergebnis nennt zusätzlich membership_count und transfer_count.
-- Unverändert: Signaturen, SECURITY DEFINER, search_path, Rechte, alle übrigen Tabellen und Regeln.
-- Das einzige DELETE betrifft den Anfangszeitraum, den der Trigger im selben Schritt angelegt hat.

BEGIN;

DO $preflight$
BEGIN
  IF to_regprocedure('ap_br02_private.apply_restore_preview_receipt_v1(uuid,uuid,uuid,text,text,text,jsonb)') IS NULL
     OR md5(pg_get_functiondef('ap_br02_private.apply_restore_preview_receipt_v1(uuid,uuid,uuid,text,text,text,jsonb)'::regprocedure)) <> '909eb5056d184df4107fb873310bff3d' THEN
    RAISE EXCEPTION 'E24 4b-2 Preflight: Apply-Funktion fehlt oder weicht vom geprüften Stand ab (bereits ausgeführt?)';
  END IF;
  IF to_regprocedure('ap_br02_private.issue_restore_preview_receipt_v2(uuid,uuid,uuid,text,text,text,jsonb,text,integer,integer,jsonb)') IS NULL
     OR md5(pg_get_functiondef('ap_br02_private.issue_restore_preview_receipt_v2(uuid,uuid,uuid,text,text,text,jsonb,text,integer,integer,jsonb)'::regprocedure)) <> '02b60b703c0ae8fda3a00f6d4c64a72a' THEN
    RAISE EXCEPTION 'E24 4b-2 Preflight: Beleg-Funktion fehlt oder weicht ab';
  END IF;
  IF to_regprocedure('ap_br02_private.apply_restore_discipline_rows_v1(jsonb,uuid,jsonb,timestamptz)') IS NULL
     OR md5(pg_get_functiondef('ap_br02_private.apply_restore_discipline_rows_v1(jsonb,uuid,jsonb,timestamptz)'::regprocedure)) <> '92b8cb6a6ceccbd66bd2960a55b26ca6' THEN
    RAISE EXCEPTION 'E24 4b-2 Preflight: Disziplin-Hilfsfunktion fehlt oder weicht ab';
  END IF;
  IF to_regprocedure('public.e24_transfers_reject_mutation()') IS NULL
     OR md5(pg_get_functiondef('public.e24_transfers_reject_mutation()'::regprocedure)) <> '923d183eca4233282ea7cf44acda281b'
     OR to_regprocedure('public.e24_create_initial_membership()') IS NULL
     OR md5(pg_get_functiondef('public.e24_create_initial_membership()'::regprocedure)) <> '7f1450346ce194dfe63a871676ee7f9b' THEN
    RAISE EXCEPTION 'E24 4b-2 Preflight: Schutz des Wechselprotokolls oder Anfangszeitraum-Automatik weicht ab (Paket 1a/2a)';
  END IF;
  IF EXISTS (SELECT 1 FROM information_schema.columns
              WHERE table_schema = 'public' AND table_name = 'player_team_transfers'
                AND column_name IN ('from_player_id_snapshot','to_player_id_snapshot'))
     OR to_regprocedure('public.e24_transfers_keep_player_ids()') IS NOT NULL THEN
    RAISE EXCEPTION 'E24 4b-2 Preflight: Kopie der Spieler-ID existiert bereits (bereits ausgeführt?)';
  END IF;
  IF (SELECT pg_get_constraintdef(c.oid) FROM pg_constraint c
       WHERE c.conrelid = 'ap_br02_private.restore_receipts'::regclass
         AND c.conname = 'restore_receipts_package_version_check')
     NOT IN ('CHECK ((package_version = 1))', 'CHECK ((package_version = 1)) NOT VALID') THEN
    RAISE EXCEPTION 'E24 4b-2 Preflight: Regel für package_version weicht ab';
  END IF;
  IF (SELECT t.tgenabled FROM pg_trigger t WHERE t.tgrelid = 'public.player_team_transfers'::regclass
       AND t.tgname = 'e24_transfers_no_update_delete') IS DISTINCT FROM 'O' THEN
    RAISE EXCEPTION 'E24 4b-2 Preflight: Änderungssperre des Wechselprotokolls ist nicht aktiv';
  END IF;
  IF has_function_privilege('authenticated','ap_br02_private.apply_restore_preview_receipt_v1(uuid,uuid,uuid,text,text,text,jsonb)','execute')
     OR has_function_privilege('service_role','ap_br02_private.apply_restore_preview_receipt_v1(uuid,uuid,uuid,text,text,text,jsonb)','execute')
     OR has_function_privilege('anon','ap_br02_private.apply_restore_preview_receipt_v1(uuid,uuid,uuid,text,text,text,jsonb)','execute')
     OR has_function_privilege('authenticated','ap_br02_private.issue_restore_preview_receipt_v2(uuid,uuid,uuid,text,text,text,jsonb,text,integer,integer,jsonb)','execute')
     OR has_function_privilege('anon','ap_br02_private.issue_restore_preview_receipt_v2(uuid,uuid,uuid,text,text,text,jsonb,text,integer,integer,jsonb)','execute')
     OR NOT has_function_privilege('service_role','ap_br02_private.issue_restore_preview_receipt_v2(uuid,uuid,uuid,text,text,text,jsonb,text,integer,integer,jsonb)','execute') THEN
    RAISE EXCEPTION '%: Ausführungsrechte weichen ab', 'E24 4b-2 Preflight';
  END IF;
END
$preflight$;

-- 1. Kopie der Spieler-ID im Wechselprotokoll ------------------------------------------------
ALTER TABLE public.player_team_transfers
  ADD COLUMN from_player_id_snapshot uuid,
  ADD COLUMN to_player_id_snapshot uuid;
COMMENT ON COLUMN public.player_team_transfers.from_player_id_snapshot IS
  'E24 4b-2: unveränderliche Kopie von from_player_id. Bleibt erhalten, wenn der Spielereintrag gelöscht wird.';
COMMENT ON COLUMN public.player_team_transfers.to_player_id_snapshot IS
  'E24 4b-2: unveränderliche Kopie von to_player_id. Bleibt erhalten, wenn der Spielereintrag gelöscht wird.';

CREATE FUNCTION public.e24_transfers_keep_player_ids()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO 'pg_catalog', 'public'
AS $function$
begin
  new.from_player_id_snapshot := coalesce(new.from_player_id_snapshot, new.from_player_id);
  new.to_player_id_snapshot := coalesce(new.to_player_id_snapshot, new.to_player_id);
  if (new.from_player_id is not null and new.from_player_id <> new.from_player_id_snapshot)
     or (new.to_player_id is not null and new.to_player_id <> new.to_player_id_snapshot) then
    raise exception 'Die Kopie der Spieler-ID muss zum Spielerverweis passen.' using errcode = '22023';
  end if;
  return new;
end;
$function$;
REVOKE ALL ON FUNCTION public.e24_transfers_keep_player_ids() FROM public, anon, authenticated;

CREATE TRIGGER e24_transfers_keep_player_ids
  BEFORE INSERT ON public.player_team_transfers
  FOR EACH ROW EXECUTE FUNCTION public.e24_transfers_keep_player_ids();

-- Einmaliges Nachtragen für vorhandene Einträge (Sperre nur für diesen Schritt aus).
ALTER TABLE public.player_team_transfers DISABLE TRIGGER e24_transfers_no_update_delete;
UPDATE public.player_team_transfers
   SET from_player_id_snapshot = from_player_id,
       to_player_id_snapshot = to_player_id
 WHERE from_player_id_snapshot IS NULL AND to_player_id_snapshot IS NULL;
ALTER TABLE public.player_team_transfers ENABLE TRIGGER e24_transfers_no_update_delete;

-- 2. Beleg: Backup-Format 1 oder 2 -------------------------------------------------------------
ALTER TABLE ap_br02_private.restore_receipts
  DROP CONSTRAINT restore_receipts_package_version_check;
ALTER TABLE ap_br02_private.restore_receipts
  ADD CONSTRAINT restore_receipts_package_version_check CHECK (package_version IN (1, 2));

-- 3. Beleg-Funktion ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION ap_br02_private.issue_restore_preview_receipt_v2(
  p_actor_user_id uuid,
  p_team_id uuid,
  p_selected_club_id uuid,
  p_package_fingerprint text,
  p_preview_fingerprint text,
  p_target_fingerprint text,
  p_confirmed_skip_conflict_ids jsonb,
  p_contract_version text,
  p_package_version integer,
  p_snapshot_version integer,
  p_restore_plan jsonb
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public, ap_br02_private, auth
AS $function$
DECLARE
  v_team_club uuid;
  v_authorized boolean := false;
  v_preview_id uuid;
  v_expires_at timestamptz;
  v_now timestamptz := transaction_timestamp();
  v_existing_plan jsonb;
BEGIN
  -- This RPC is an internal Edge Function boundary. Never allow an authenticated
  -- client to choose the stored plan directly; only the service-role Edge Function
  -- may call it after validating the caller JWT and constructing the plan itself.
  IF COALESCE(current_setting('request.jwt.claim.role', true), auth.jwt()->>'role') IS DISTINCT FROM 'service_role' THEN
    RAISE EXCEPTION 'RESTORE_RECEIPT_SERVICE_ROLE_REQUIRED' USING ERRCODE='42501';
  END IF;
  IF p_actor_user_id IS NULL OR p_team_id IS NULL THEN
    RAISE EXCEPTION 'RESTORE_RECEIPT_ACTOR_OR_TEAM_REQUIRED' USING ERRCODE='22023';
  END IF;
  IF p_package_fingerprint IS NULL OR p_package_fingerprint !~ '^[0-9a-f]{64}$'
     OR p_preview_fingerprint IS NULL OR p_preview_fingerprint !~ '^[0-9a-f]{64}$'
     OR p_target_fingerprint IS NULL OR p_target_fingerprint !~ '^[0-9a-f]{64}$' THEN
    RAISE EXCEPTION 'RESTORE_RECEIPT_FINGERPRINT_INVALID' USING ERRCODE='22023';
  END IF;
  IF p_contract_version IS DISTINCT FROM 'restore-v1'
     -- E24 Paket 4b-2: Backup-Format 1 oder 2.
     OR p_package_version IS NULL OR p_package_version NOT IN (1, 2)
     OR p_snapshot_version IS DISTINCT FROM 17 THEN
    RAISE EXCEPTION 'RESTORE_RECEIPT_VERSION_UNSUPPORTED' USING ERRCODE='22023';
  END IF;
  IF p_confirmed_skip_conflict_ids IS NULL
     OR jsonb_typeof(p_confirmed_skip_conflict_ids) <> 'array'
     OR jsonb_array_length(p_confirmed_skip_conflict_ids) <> 0 THEN
    RAISE EXCEPTION 'RESTORE_RECEIPT_CONFLICT_CONFIRMATION_NOT_YET_SUPPORTED' USING ERRCODE='22023';
  END IF;
  IF p_restore_plan IS NULL OR jsonb_typeof(p_restore_plan) <> 'object'
     OR p_restore_plan->>'targetTeamId' IS DISTINCT FROM p_team_id::text
     OR p_restore_plan->>'policy' IS DISTINCT FROM 'same-team-merge-never-delete-v1'
     OR COALESCE((p_restore_plan->>'deleteCount')::integer, -1) <> 0
     OR jsonb_typeof(p_restore_plan->'rows') IS DISTINCT FROM 'array'
     OR COALESCE(p_restore_plan->>'status','') NOT IN ('ready','manual_review','blocked') THEN
    RAISE EXCEPTION 'RESTORE_RECEIPT_PLAN_INVALID' USING ERRCODE='22023';
  END IF;

  SELECT t.club_id INTO v_team_club FROM public.teams t WHERE t.id = p_team_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'RESTORE_RECEIPT_TEAM_NOT_FOUND' USING ERRCODE='22023';
  END IF;
  IF p_selected_club_id IS NOT NULL AND p_selected_club_id IS DISTINCT FROM v_team_club THEN
    RAISE EXCEPTION 'RESTORE_RECEIPT_CLUB_TEAM_MISMATCH' USING ERRCODE='42501';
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
         AND p_selected_club_id = v_team_club
    ) INTO v_authorized;
  END IF;
  IF NOT v_authorized THEN
    RAISE EXCEPTION 'RESTORE_RECEIPT_SCOPE_DENIED' USING ERRCODE='42501';
  END IF;

  PERFORM pg_advisory_xact_lock(hashtextextended(
    p_actor_user_id::text || ':' || p_team_id::text || ':' || p_package_fingerprint || ':' ||
    p_preview_fingerprint || ':' || p_target_fingerprint || ':' || p_contract_version, 0
  ));
  -- Start the receipt TTL after any wait for the serialization lock.
  v_now := clock_timestamp();

  SELECT r.preview_id, r.expires_at, r.restore_plan
    INTO v_preview_id, v_expires_at, v_existing_plan
    FROM ap_br02_private.restore_receipts r
   WHERE r.actor_user_id = p_actor_user_id
     AND r.team_id = p_team_id
     AND r.selected_club_id IS NOT DISTINCT FROM v_team_club
     AND r.package_fingerprint = p_package_fingerprint
     AND r.preview_fingerprint = p_preview_fingerprint
     AND r.target_fingerprint = p_target_fingerprint
     AND r.confirmed_skip_conflict_ids = p_confirmed_skip_conflict_ids
     AND r.contract_version = p_contract_version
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
      confirmed_skip_conflict_ids, contract_version, package_version,
      snapshot_version, status, created_at, expires_at, restore_plan
    ) VALUES (
      p_actor_user_id, 'team', p_team_id, v_team_club,
      p_package_fingerprint, p_preview_fingerprint, p_target_fingerprint,
      p_confirmed_skip_conflict_ids, p_contract_version, p_package_version,
      p_snapshot_version, 'issued', v_now, v_expires_at, p_restore_plan
    ) RETURNING preview_id INTO v_preview_id;
  ELSE
    IF v_existing_plan IS NOT NULL AND v_existing_plan IS DISTINCT FROM p_restore_plan THEN
      RAISE EXCEPTION 'RESTORE_RECEIPT_PLAN_BINDING_MISMATCH' USING ERRCODE='22023';
    END IF;
    UPDATE ap_br02_private.restore_receipts
       SET restore_plan = p_restore_plan
     WHERE preview_id = v_preview_id AND restore_plan IS NULL;
  END IF;

  RETURN jsonb_build_object(
    'preview_id', v_preview_id,
    'expires_at', v_expires_at,
    'expires_in_seconds', greatest(0, floor(extract(epoch FROM (v_expires_at - v_now)))::integer),
    'scope_type', 'team',
    'team_id', p_team_id,
    'selected_club_id', v_team_club,
    'reused', v_existing_plan IS NOT NULL
  );
END;
$function$;

REVOKE ALL ON FUNCTION ap_br02_private.issue_restore_preview_receipt_v2(
  uuid, uuid, uuid, text, text, text, jsonb, text, integer, integer, jsonb
) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION ap_br02_private.issue_restore_preview_receipt_v2(
  uuid, uuid, uuid, text, text, text, jsonb, text, integer, integer, jsonb
) TO service_role;

-- 4. Apply-Funktion ---------------------------------------------------------------------------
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
  -- E24 Paket 4b-2
  v_membership jsonb;
  v_membership_count integer := 0;
  v_transfer_count integer := 0;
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
     OR v_receipt.package_version NOT IN (1, 2)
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
       -- E24 Paket 4b-2 (W2/W3): Zeiträume eines neu eingefügten Spielers ersetzen den automatisch
       -- angelegten Anfangszeitraum. Identität {player_id}, nur „replace_initial“ mit Status ready.
       COALESCE(value->>'table','') = 'player_team_memberships'
       AND value->'identity' IS DISTINCT FROM 'null'::jsonb
       AND (
         jsonb_typeof(value->'identity') IS DISTINCT FROM 'object'
         OR (SELECT array_agg(k ORDER BY k) FROM jsonb_object_keys(CASE WHEN jsonb_typeof(value->'identity') = 'object' THEN value->'identity' ELSE '{}'::jsonb END) AS identity_keys(k))
            IS DISTINCT FROM ARRAY['player_id']
         OR value->>'operation' IS DISTINCT FROM 'replace_initial'
         OR value->>'status' IS DISTINCT FROM 'ready'
         OR jsonb_typeof(value->'memberships') IS DISTINCT FROM 'array'
       )
     )
     OR (
       -- E24 Paket 4b-2 (W1): Wechselprotokoll nur ergänzen (insert) oder unverändert (keep), Identität {id}.
       -- Nur mit Backup-Format 2.
       COALESCE(value->>'table','') = 'player_team_transfers'
       AND value->'identity' IS DISTINCT FROM 'null'::jsonb
       AND (
         v_receipt.package_version <> 2
         OR jsonb_typeof(value->'identity') IS DISTINCT FROM 'object'
         OR (SELECT array_agg(k ORDER BY k) FROM jsonb_object_keys(CASE WHEN jsonb_typeof(value->'identity') = 'object' THEN value->'identity' ELSE '{}'::jsonb END) AS identity_keys(k))
            IS DISTINCT FROM ARRAY['id']
         OR value->>'operation' NOT IN ('keep','insert')
         OR (value->>'operation' = 'keep' AND value->>'status' IS DISTINCT FROM 'ready')
         OR (value->>'operation' = 'insert' AND value->>'status' IS DISTINCT FROM 'manual_review')
       )
     )
     OR (
       NOT (COALESCE(value->>'table','') = ANY(ARRAY['positions','players','seasons','training_series','trainings','matchdays']))
       AND NOT (COALESCE(value->>'table','') IN ('attendance','training_responses','matchday_players','training_behavior_events','training_suspensions','training_suspension_exceptions','matchday_early_suspension_resets','matchday_nomination_reminders','training_behavior_event_audit','training_suspension_audit','matchday_early_suspension_reset_audit','matchday_nomination_reminder_audit','player_team_memberships','player_team_transfers') AND value->'identity' IS DISTINCT FROM 'null'::jsonb)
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

  -- E24 Paket 4b-2 (W2/W3): Zeiträume neu eingefügter Spieler. Der Trigger aus Paket 1a hat beim
  -- Einfügen gerade einen offenen Anfangszeitraum angelegt; genau dieser wird durch die geplanten
  -- Zeiträume ersetzt. Vorhandene Zeiträume anderer Spieler bleiben unberührt.
  FOR v_row IN
    SELECT value FROM jsonb_array_elements(v_plan->'rows')
     WHERE value->>'table' = 'player_team_memberships'
       AND value->'identity' IS DISTINCT FROM 'null'::jsonb
     ORDER BY value->'identity'->>'player_id'
  LOOP
    BEGIN
      v_player_id := NULLIF(v_row->'identity'->>'player_id','')::uuid;
    EXCEPTION WHEN invalid_text_representation THEN
      RAISE EXCEPTION 'RESTORE_APPLY_ROW_ID_INVALID' USING ERRCODE='22023';
    END;
    IF v_player_id IS NULL THEN
      RAISE EXCEPTION 'RESTORE_APPLY_ROW_ID_INVALID' USING ERRCODE='22023';
    END IF;
    -- Nur für einen Spieler, der in diesem Plan eingefügt wird (und deshalb jetzt existiert).
    IF (SELECT count(*) FROM jsonb_array_elements(v_plan->'rows') AS plan_rows(r)
         WHERE r->>'table' = 'player_team_memberships' AND r->'identity'->>'player_id' = v_player_id::text) <> 1
       OR NOT EXISTS (SELECT 1 FROM jsonb_array_elements(v_plan->'rows') AS plan_rows(r)
                       WHERE r->>'table' = 'players' AND r->>'operation' = 'insert'
                         AND r->>'status' = 'manual_review' AND r->'identity'->>'id' = v_player_id::text)
       OR NOT EXISTS (SELECT 1 FROM public.players p WHERE p.id = v_player_id AND p.team_id = p_team_id) THEN
      RAISE EXCEPTION 'RESTORE_APPLY_LINK_SCOPE_INVALID' USING ERRCODE='42501';
    END IF;
    IF jsonb_array_length(v_row->'memberships') NOT BETWEEN 1 AND 50 THEN
      RAISE EXCEPTION 'RESTORE_APPLY_INSERT_PAYLOAD_INVALID' USING ERRCODE='22023';
    END IF;
    -- Genau der eine automatisch angelegte Anfangszeitraum muss vorhanden sein.
    IF (SELECT count(*) FROM public.player_team_memberships m WHERE m.player_id = v_player_id) <> 1
       OR NOT EXISTS (SELECT 1 FROM public.player_team_memberships m JOIN public.players p ON p.id = m.player_id
                       WHERE m.player_id = v_player_id AND m.team_id = p_team_id AND m.start_reason = 'initial'
                         AND m.valid_to IS NULL AND m.end_reason IS NULL AND m.valid_from = p.created_at) THEN
      RAISE EXCEPTION 'RESTORE_APPLY_TARGET_CHANGED' USING ERRCODE='40001';
    END IF;
    DELETE FROM public.player_team_memberships m WHERE m.player_id = v_player_id;
    FOR v_membership IN SELECT value FROM jsonb_array_elements(v_row->'memberships') LOOP
      IF jsonb_typeof(v_membership) IS DISTINCT FROM 'object'
         OR EXISTS (SELECT 1 FROM jsonb_object_keys(CASE WHEN jsonb_typeof(v_membership) = 'object' THEN v_membership ELSE '{}'::jsonb END) AS keys(k)
                     WHERE NOT (k = ANY(ARRAY['id','team_id','valid_from','valid_to','start_reason','end_reason','created_at'])))
         OR v_membership->>'team_id' IS DISTINCT FROM p_team_id::text
         OR jsonb_typeof(v_membership->'valid_from') IS DISTINCT FROM 'string'
         OR jsonb_typeof(v_membership->'start_reason') IS DISTINCT FROM 'string'
         OR jsonb_typeof(v_membership->'valid_to') NOT IN ('string','null')
         OR jsonb_typeof(v_membership->'end_reason') NOT IN ('string','null')
         OR (v_membership ? 'id' AND jsonb_typeof(v_membership->'id') IS DISTINCT FROM 'string') THEN
        RAISE EXCEPTION 'RESTORE_APPLY_INSERT_PAYLOAD_INVALID' USING ERRCODE='22023';
      END IF;
      BEGIN
        IF (v_membership->>'valid_from')::timestamptz > v_now
           OR (v_membership->>'valid_to')::timestamptz > v_now
           OR (v_membership ? 'created_at' AND (jsonb_typeof(v_membership->'created_at') IS DISTINCT FROM 'string'
               OR (v_membership->>'created_at')::timestamptz > v_now)) THEN
          RAISE EXCEPTION 'RESTORE_APPLY_INSERT_TIMESTAMP_INVALID' USING ERRCODE='22023';
        END IF;
        INSERT INTO public.player_team_memberships (id, player_id, team_id, valid_from, valid_to, start_reason, end_reason, created_at)
        VALUES (COALESCE(NULLIF(v_membership->>'id','')::uuid, gen_random_uuid()), v_player_id, p_team_id,
                (v_membership->>'valid_from')::timestamptz, (v_membership->>'valid_to')::timestamptz,
                v_membership->>'start_reason', v_membership->>'end_reason',
                COALESCE((v_membership->>'created_at')::timestamptz, v_now));
      EXCEPTION
        WHEN invalid_datetime_format OR datetime_field_overflow OR invalid_text_representation THEN
          RAISE EXCEPTION 'RESTORE_APPLY_INSERT_PAYLOAD_INVALID' USING ERRCODE='22023';
        WHEN check_violation OR unique_violation THEN
          RAISE EXCEPTION 'RESTORE_APPLY_MEMBERSHIP_INVALID' USING ERRCODE='22023';
      END;
      v_membership_count := v_membership_count + 1;
    END LOOP;
    -- Zeiträume desselben Spielers dürfen sich nicht überschneiden (keine Datenbankregel vorhanden).
    IF EXISTS (SELECT 1 FROM public.player_team_memberships a JOIN public.player_team_memberships b
                 ON a.player_id = b.player_id AND a.id < b.id
                WHERE a.player_id = v_player_id
                  AND tstzrange(a.valid_from, a.valid_to, '[)') && tstzrange(b.valid_from, b.valid_to, '[)')) THEN
      RAISE EXCEPTION 'RESTORE_APPLY_MEMBERSHIP_INVALID' USING ERRCODE='22023';
    END IF;
  END LOOP;

  -- E24 Paket 4b-2 (W1): Wechselprotokoll nur ergänzen. Vorhandene Einträge werden nie geändert.
  -- Ein Verweis auf einen Datensatz, den es nicht gibt, wird leer; die Kopie der Spieler-ID bleibt.
  FOR v_row IN
    SELECT value FROM jsonb_array_elements(v_plan->'rows')
     WHERE value->>'table' = 'player_team_transfers'
       AND value->'identity' IS DISTINCT FROM 'null'::jsonb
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
    IF v_row->>'operation' = 'keep' THEN
      IF NOT EXISTS (SELECT 1 FROM public.player_team_transfers t WHERE t.id = v_id
                      AND (t.from_team_id = p_team_id OR t.to_team_id = p_team_id)) THEN
        RAISE EXCEPTION 'RESTORE_APPLY_KEEP_TARGET_CHANGED' USING ERRCODE='40001';
      END IF;
      v_keep_count := v_keep_count + 1;
      CONTINUE;
    END IF;
    v_data := v_row->'insertData';
    IF v_data IS NULL OR jsonb_typeof(v_data) <> 'object'
       OR v_data->>'id' IS DISTINCT FROM v_id::text
       OR EXISTS (SELECT 1 FROM jsonb_object_keys(CASE WHEN jsonb_typeof(v_data) = 'object' THEN v_data ELSE '{}'::jsonb END) AS keys(k)
                   WHERE NOT (k = ANY(ARRAY['id','batch_id','club_id','kind','from_player_id','from_team_id','from_team_name',
                     'to_player_id','to_team_id','to_team_name','player_name','transferred_at','transferred_by','effects',
                     'from_player_id_snapshot','to_player_id_snapshot'])))
       OR (v_data->>'from_team_id' IS DISTINCT FROM p_team_id::text AND v_data->>'to_team_id' IS DISTINCT FROM p_team_id::text)
       OR jsonb_typeof(v_data->'batch_id') IS DISTINCT FROM 'string'
       OR jsonb_typeof(v_data->'transferred_at') IS DISTINCT FROM 'string'
       OR jsonb_typeof(v_data->'from_team_name') IS DISTINCT FROM 'string'
       OR jsonb_typeof(v_data->'to_team_name') IS DISTINCT FROM 'string'
       OR jsonb_typeof(v_data->'player_name') IS DISTINCT FROM 'string'
       OR NOT (v_data->>'kind' = ANY(ARRAY['transfer','return']))
       OR (v_data ? 'effects' AND jsonb_typeof(v_data->'effects') IS DISTINCT FROM 'object') THEN
      RAISE EXCEPTION 'RESTORE_APPLY_INSERT_PAYLOAD_INVALID' USING ERRCODE='22023';
    END IF;
    v_key := 'player_team_transfers:' || v_id::text;
    v_required_count := v_required_count + 1;
    IF NOT (p_confirmed_row_keys ? v_key) THEN
      RAISE EXCEPTION 'RESTORE_APPLY_ROW_NOT_CONFIRMED' USING ERRCODE='22023';
    END IF;
    IF EXISTS (SELECT 1 FROM public.player_team_transfers t WHERE t.id = v_id) THEN
      RAISE EXCEPTION 'RESTORE_APPLY_TARGET_CHANGED' USING ERRCODE='40001';
    END IF;
    BEGIN
      IF (v_data->>'transferred_at')::timestamptz > v_now THEN
        RAISE EXCEPTION 'RESTORE_APPLY_INSERT_TIMESTAMP_INVALID' USING ERRCODE='22023';
      END IF;
      INSERT INTO public.player_team_transfers (id, batch_id, club_id, kind,
        from_player_id, from_team_id, from_team_name, to_player_id, to_team_id, to_team_name,
        player_name, transferred_at, transferred_by, effects, from_player_id_snapshot, to_player_id_snapshot)
      SELECT v_id, (v_data->>'batch_id')::uuid,
             (SELECT c.id FROM public.clubs c WHERE c.id = NULLIF(v_data->>'club_id','')::uuid),
             v_data->>'kind',
             (SELECT p.id FROM public.players p WHERE p.id = NULLIF(v_data->>'from_player_id','')::uuid),
             (SELECT t.id FROM public.teams t WHERE t.id = NULLIF(v_data->>'from_team_id','')::uuid),
             v_data->>'from_team_name',
             (SELECT p.id FROM public.players p WHERE p.id = NULLIF(v_data->>'to_player_id','')::uuid),
             (SELECT t.id FROM public.teams t WHERE t.id = NULLIF(v_data->>'to_team_id','')::uuid),
             v_data->>'to_team_name', v_data->>'player_name', (v_data->>'transferred_at')::timestamptz,
             (SELECT u.id FROM auth.users u WHERE u.id = NULLIF(v_data->>'transferred_by','')::uuid),
             COALESCE(v_data->'effects', '{}'::jsonb),
             COALESCE(NULLIF(v_data->>'from_player_id_snapshot','')::uuid, NULLIF(v_data->>'from_player_id','')::uuid),
             COALESCE(NULLIF(v_data->>'to_player_id_snapshot','')::uuid, NULLIF(v_data->>'to_player_id','')::uuid);
    EXCEPTION
      WHEN invalid_datetime_format OR datetime_field_overflow OR invalid_text_representation THEN
        RAISE EXCEPTION 'RESTORE_APPLY_INSERT_PAYLOAD_INVALID' USING ERRCODE='22023';
    END;
    GET DIAGNOSTICS v_actual_count = ROW_COUNT;
    IF v_actual_count <> 1 THEN
      RAISE EXCEPTION 'RESTORE_APPLY_INSERT_COUNT_INVALID' USING ERRCODE='P0001';
    END IF;
    v_insert_count := v_insert_count + 1;
    v_transfer_count := v_transfer_count + 1;
  END LOOP;

  -- E24 Paket 4b-2 (W3): Ein neu eingefügter Spieler darf nicht aktiv sein, wenn das Wechselprotokoll
  -- (über die Kopie der Spieler-ID) als letzten Vorgang einen Wechsel aus dieser Mannschaft zeigt.
  IF EXISTS (
    SELECT 1 FROM jsonb_array_elements(v_plan->'rows') AS plan_rows(r)
      JOIN public.players p ON p.id = (r->'identity'->>'id')::uuid AND p.team_id = p_team_id AND p.active IS TRUE
     WHERE r->>'table' = 'players' AND r->>'operation' = 'insert'
       AND (SELECT t.from_team_id = p_team_id AND t.from_player_id_snapshot = p.id
              FROM public.player_team_transfers t
             WHERE (t.from_player_id_snapshot = p.id AND t.from_team_id = p_team_id)
                OR (t.to_player_id_snapshot = p.id AND t.to_team_id = p_team_id)
             ORDER BY t.transferred_at DESC, t.id DESC LIMIT 1) IS TRUE
  ) THEN
    RAISE EXCEPTION 'RESTORE_APPLY_PLAYER_TRANSFERRED_ACTIVE' USING ERRCODE='40001';
  END IF;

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
    'membership_count',v_membership_count,
    'transfer_count',v_transfer_count,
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
  IF md5(pg_get_functiondef('ap_br02_private.apply_restore_preview_receipt_v1(uuid,uuid,uuid,text,text,text,jsonb)'::regprocedure)) <> '2fe31766b7fc8e3e3a047485f06d2a9e'
     OR md5(pg_get_functiondef('ap_br02_private.issue_restore_preview_receipt_v2(uuid,uuid,uuid,text,text,text,jsonb,text,integer,integer,jsonb)'::regprocedure)) <> 'a5885c5978d433262885644262b06ba8'
     OR md5(pg_get_functiondef('public.e24_transfers_keep_player_ids()'::regprocedure)) <> '6b8e9b02725a80404f1a9e2959e66305' THEN
    RAISE EXCEPTION 'E24 4b-2 Postflight: Funktionen entsprechen nicht dem geprüften Entwurf';
  END IF;
  IF has_function_privilege('authenticated','ap_br02_private.apply_restore_preview_receipt_v1(uuid,uuid,uuid,text,text,text,jsonb)','execute')
     OR has_function_privilege('service_role','ap_br02_private.apply_restore_preview_receipt_v1(uuid,uuid,uuid,text,text,text,jsonb)','execute')
     OR has_function_privilege('anon','ap_br02_private.apply_restore_preview_receipt_v1(uuid,uuid,uuid,text,text,text,jsonb)','execute')
     OR has_function_privilege('authenticated','ap_br02_private.issue_restore_preview_receipt_v2(uuid,uuid,uuid,text,text,text,jsonb,text,integer,integer,jsonb)','execute')
     OR has_function_privilege('anon','ap_br02_private.issue_restore_preview_receipt_v2(uuid,uuid,uuid,text,text,text,jsonb,text,integer,integer,jsonb)','execute')
     OR NOT has_function_privilege('service_role','ap_br02_private.issue_restore_preview_receipt_v2(uuid,uuid,uuid,text,text,text,jsonb,text,integer,integer,jsonb)','execute')
     OR has_function_privilege('authenticated','public.e24_transfers_keep_player_ids()','execute')
     OR has_function_privilege('anon','public.e24_transfers_keep_player_ids()','execute') THEN
    RAISE EXCEPTION '%: Ausführungsrechte weichen ab', 'E24 4b-2 Postflight';
  END IF;
  IF (SELECT t.tgenabled FROM pg_trigger t WHERE t.tgrelid = 'public.player_team_transfers'::regclass
       AND t.tgname = 'e24_transfers_no_update_delete') IS DISTINCT FROM 'O'
     OR (SELECT t.tgenabled FROM pg_trigger t WHERE t.tgrelid = 'public.player_team_transfers'::regclass
       AND t.tgname = 'e24_transfers_keep_player_ids') IS DISTINCT FROM 'O' THEN
    RAISE EXCEPTION 'E24 4b-2 Postflight: Trigger des Wechselprotokolls nicht aktiv';
  END IF;
  IF EXISTS (SELECT 1 FROM public.player_team_transfers
              WHERE from_player_id_snapshot IS DISTINCT FROM COALESCE(from_player_id, from_player_id_snapshot)
                 OR to_player_id_snapshot IS DISTINCT FROM COALESCE(to_player_id, to_player_id_snapshot)
                 OR (from_player_id IS NOT NULL AND from_player_id_snapshot IS NULL)
                 OR (to_player_id IS NOT NULL AND to_player_id_snapshot IS NULL)) THEN
    RAISE EXCEPTION 'E24 4b-2 Postflight: Kopie der Spieler-ID unvollständig';
  END IF;
END
$postflight$;

COMMIT;
