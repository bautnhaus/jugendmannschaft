-- AP-BR02 RS06 guarded rollback.
-- Only after separate approval. Never run if a Restore Apply succeeded or
-- if any issued receipt contains a stored restore plan.
BEGIN;
DO $guard$
BEGIN
  IF EXISTS (SELECT 1 FROM ap_br02_private.restore_attempts) THEN
    RAISE EXCEPTION 'RS06 rollback refused: successful Restore Apply attempts exist';
  END IF;
  IF EXISTS (
    SELECT 1 FROM ap_br02_private.restore_receipts WHERE restore_plan IS NOT NULL
  ) THEN
    RAISE EXCEPTION 'RS06 rollback refused: stored receipt plans exist; preserve receipt evidence';
  END IF;
END;
$guard$;

DROP FUNCTION IF EXISTS public.ap_br02_apply_restore_preview_receipt_v1(uuid,uuid,uuid,text,text,text,jsonb);
DROP FUNCTION IF EXISTS ap_br02_private.apply_restore_preview_receipt_v1(uuid,uuid,uuid,text,text,text,jsonb);
DROP FUNCTION IF EXISTS public.ap_br02_get_restore_attempt_result_v1(uuid,uuid,uuid,text,text,text);
DROP FUNCTION IF EXISTS ap_br02_private.get_restore_attempt_result_v1(uuid,uuid,uuid,text,text,text);
DROP FUNCTION IF EXISTS public.ap_br02_issue_restore_preview_receipt_v2(uuid,uuid,uuid,text,text,text,jsonb,text,integer,integer,jsonb);
DROP FUNCTION IF EXISTS ap_br02_private.issue_restore_preview_receipt_v2(uuid,uuid,uuid,text,text,text,jsonb,text,integer,integer,jsonb);

ALTER TABLE ap_br02_private.restore_receipts
  DROP CONSTRAINT IF EXISTS restore_receipts_restore_plan_object_check,
  DROP COLUMN IF EXISTS restore_plan;
COMMIT;
