-- AP-BR02 RS05.32 rollback: remove only the receipt issuance RPCs.
-- Run only after separate approval and after confirming no deployed Edge Function
-- calls the wrapper and no other DB object depends on either function.
-- Existing receipt rows are preserved.
BEGIN;
DROP FUNCTION IF EXISTS public.ap_br02_issue_restore_preview_receipt_v1(
  uuid, uuid, text, text, text, jsonb, text, integer, integer
);
DROP FUNCTION IF EXISTS ap_br02_private.issue_restore_preview_receipt_v1(
  uuid, uuid, text, text, text, jsonb, text, integer, integer
);
COMMIT;
