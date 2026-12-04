-- AP-BR02 RS05.32 rollback: remove only the receipt issuance RPC.
-- Run only after separate approval and after confirming no dependent Edge Function
-- deployment or other DB object depends on this function.
BEGIN;
DROP FUNCTION IF EXISTS ap_br02_private.issue_restore_preview_receipt_v1(
  uuid, uuid, text, text, text, jsonb, text, integer, integer
);
-- Keep schema USAGE for authenticated if other AP-BR02 RPCs now depend on it.
-- Do not revoke schema USAGE here without reviewing all functions in the schema.
COMMIT;
