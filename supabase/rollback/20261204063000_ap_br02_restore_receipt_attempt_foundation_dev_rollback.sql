-- AP-BR02 Restore V1: rollback der Receipt-/Attempt-Grundlage.
-- Nur für die Migration 20261204063000_ap_br02_restore_receipt_attempt_foundation_dev.
-- Ausschließlich nach ausdrücklicher Freigabe und nur, wenn noch keine Receipt-
-- oder Attempt-Datensätze angelegt wurden und keine RPC-Abhängigkeiten existieren.
-- Kein CASCADE: unerwartete Abhängigkeiten müssen den Rollback abbrechen.

DO $preflight$
DECLARE
  v_object_count integer;
  v_receipt_count bigint;
  v_attempt_count bigint;
BEGIN
  IF to_regnamespace('ap_br02_private') IS NULL THEN
    RAISE EXCEPTION 'AP-BR02 rollback: schema ap_br02_private does not exist';
  END IF;
  IF to_regclass('ap_br02_private.restore_receipts') IS NULL
     OR to_regclass('ap_br02_private.restore_attempts') IS NULL THEN
    RAISE EXCEPTION 'AP-BR02 rollback: expected receipt/attempt tables missing; inspect manually';
  END IF;

  SELECT count(*) INTO v_object_count
  FROM pg_class c
  JOIN pg_namespace n ON n.oid=c.relnamespace
  WHERE n.nspname='ap_br02_private'
    AND c.relkind IN ('r','p','v','m','S','f');

  IF v_object_count <> 2 THEN
    RAISE EXCEPTION 'AP-BR02 rollback: expected exactly two relation objects, found %',v_object_count;
  END IF;

  SELECT count(*) INTO v_receipt_count FROM ap_br02_private.restore_receipts;
  SELECT count(*) INTO v_attempt_count FROM ap_br02_private.restore_attempts;
  IF v_receipt_count <> 0 OR v_attempt_count <> 0 THEN
    RAISE EXCEPTION
      'AP-BR02 rollback: control data exists (receipts %, attempts %); preserve and review before rollback',
      v_receipt_count,v_attempt_count;
  END IF;

  IF EXISTS (
    SELECT 1 FROM pg_depend d
    JOIN pg_class c ON c.oid=d.refobjid
    JOIN pg_namespace n ON n.oid=c.relnamespace
    WHERE n.nspname='ap_br02_private'
      AND d.deptype='n'
      AND d.classid='pg_proc'::regclass
  ) THEN
    RAISE EXCEPTION 'AP-BR02 rollback: dependent function exists; remove/review separately';
  END IF;
END;
$preflight$;

DROP TABLE ap_br02_private.restore_attempts;
DROP TABLE ap_br02_private.restore_receipts;
DROP SCHEMA ap_br02_private;
