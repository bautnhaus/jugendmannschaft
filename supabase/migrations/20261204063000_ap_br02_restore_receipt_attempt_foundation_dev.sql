-- AP-BR02 Restore V1: persistente Preview-Receipts und idempotente Apply-Attempts.
-- Ziel: ausschließlich Supabase DEV (Projekt pzazqvvoruqnqhcorbwx).
-- Status dieser Datei: vorbereitet auf develop; NICHT auf DEV/PROD ausgeführt.
-- Release-Nachweis: Diese Migration ist die versionierte Quelle für den späteren DEV->PROD-Transfer.
--
-- Sicherheitsgrenzen:
-- - Keine Restore-Fachdaten werden geschrieben.
-- - Keine Apply-/Receipt-RPC wird angelegt.
-- - Kein Service-Role- oder Client-Direktzugriff auf die Tabellen.
-- - Receipt-Verbrauch und erfolgreicher Attempt müssen später in EINER Apply-RPC-Transaktion erfolgen.
-- - Fehlgeschlagene Apply-Transaktionen hinterlassen absichtlich keinen Attempt-Datensatz:
--   Der vollständige Rollback umfasst Fachdaten, Receipt-Verbrauch und Attempt.
-- - Ein erfolgreicher Retry liefert später das gespeicherte Ergebnis zurück, ohne erneut zu schreiben.

DO $preflight$
BEGIN
  IF to_regnamespace('ap_br02_private') IS NOT NULL THEN
    RAISE EXCEPTION
      'AP-BR02 preflight: schema ap_br02_private already exists; inspect manually before applying this migration';
  END IF;
  IF to_regclass('public.teams') IS NULL OR to_regclass('auth.users') IS NULL THEN
    RAISE EXCEPTION 'AP-BR02 preflight: required public.teams or auth.users relation missing';
  END IF;
  IF to_regclass('public.clubs') IS NULL THEN
    RAISE EXCEPTION 'AP-BR02 preflight: public.clubs relation missing';
  END IF;
END;
$preflight$;

CREATE SCHEMA ap_br02_private AUTHORIZATION postgres;
REVOKE ALL ON SCHEMA ap_br02_private FROM PUBLIC, anon, authenticated, service_role;

CREATE TABLE ap_br02_private.restore_receipts (
  preview_id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  actor_user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE RESTRICT,
  scope_type text NOT NULL DEFAULT 'team' CHECK (scope_type = 'team'),
  team_id uuid NOT NULL REFERENCES public.teams(id) ON DELETE RESTRICT,
  selected_club_id uuid REFERENCES public.clubs(id) ON DELETE RESTRICT,
  package_fingerprint text NOT NULL
    CHECK (package_fingerprint ~ '^[0-9a-f]{64}$'),
  preview_fingerprint text NOT NULL
    CHECK (preview_fingerprint ~ '^[0-9a-f]{64}$'),
  target_fingerprint text NOT NULL
    CHECK (target_fingerprint ~ '^[0-9a-f]{64}
    CHECK (length(btrim(contract_version)) BETWEEN 1 AND 64),
  package_version integer NOT NULL CHECK (package_version = 1),
  snapshot_version integer NOT NULL CHECK (snapshot_version = 16),
  status text NOT NULL DEFAULT 'issued'
    CHECK (status IN ('issued', 'consumed', 'expired', 'revoked')),
  created_at timestamptz NOT NULL DEFAULT clock_timestamp(),
  expires_at timestamptz NOT NULL DEFAULT (clock_timestamp() + interval '15 minutes'),
  consumed_at timestamptz,
  CONSTRAINT restore_receipts_expiry_after_creation
    CHECK (expires_at > created_at AND expires_at <= created_at + interval '15 minutes'),
  CONSTRAINT restore_receipts_consumption_consistent
    CHECK ((status = 'consumed') = (consumed_at IS NOT NULL)),
  CONSTRAINT restore_receipts_attempt_binding_unique UNIQUE
    (preview_id, actor_user_id, team_id, package_fingerprint,
     preview_fingerprint, target_fingerprint, contract_version)
);

CREATE INDEX restore_receipts_actor_team_created_idx
  ON ap_br02_private.restore_receipts (actor_user_id, team_id, created_at DESC);
CREATE INDEX restore_receipts_issued_expiry_idx
  ON ap_br02_private.restore_receipts (expires_at)
  WHERE status = 'issued';

CREATE TABLE ap_br02_private.restore_attempts (
  attempt_id uuid PRIMARY KEY,
  preview_id uuid NOT NULL,
  actor_user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE RESTRICT,
  team_id uuid NOT NULL REFERENCES public.teams(id) ON DELETE RESTRICT,
  package_fingerprint text NOT NULL
    CHECK (package_fingerprint ~ '^[0-9a-f]{64}$'),
  preview_fingerprint text NOT NULL
    CHECK (preview_fingerprint ~ '^[0-9a-f]{64}$'),
  target_fingerprint text NOT NULL
    CHECK (target_fingerprint ~ '^[0-9a-f]{64}$'),
  contract_version text NOT NULL
    CHECK (length(btrim(contract_version)) BETWEEN 1 AND 64),
  status text NOT NULL DEFAULT 'succeeded' CHECK (status = 'succeeded'),
  result jsonb NOT NULL CHECK (jsonb_typeof(result) = 'object'),
  write_count integer NOT NULL CHECK (write_count >= 0),
  insert_count integer NOT NULL DEFAULT 0 CHECK (insert_count >= 0),
  update_count integer NOT NULL DEFAULT 0 CHECK (update_count >= 0),
  keep_count integer NOT NULL DEFAULT 0 CHECK (keep_count >= 0),
  skip_count integer NOT NULL DEFAULT 0 CHECK (skip_count >= 0),
  blocked_count integer NOT NULL DEFAULT 0 CHECK (blocked_count >= 0),
  committed_at timestamptz NOT NULL DEFAULT clock_timestamp(),
  CONSTRAINT restore_attempts_one_success_per_preview UNIQUE (preview_id),
  CONSTRAINT restore_attempts_write_count_consistent
    CHECK (write_count = insert_count + update_count),
  CONSTRAINT restore_attempts_exact_receipt_binding_fk FOREIGN KEY
    (preview_id, actor_user_id, team_id, package_fingerprint,
     preview_fingerprint, target_fingerprint, contract_version)
    REFERENCES ap_br02_private.restore_receipts
    (preview_id, actor_user_id, team_id, package_fingerprint,
     preview_fingerprint, target_fingerprint, contract_version)
    ON DELETE RESTRICT
);

CREATE INDEX restore_attempts_actor_team_committed_idx
  ON ap_br02_private.restore_attempts (actor_user_id, team_id, committed_at DESC);

ALTER TABLE ap_br02_private.restore_receipts ENABLE ROW LEVEL SECURITY;
ALTER TABLE ap_br02_private.restore_receipts FORCE ROW LEVEL SECURITY;
ALTER TABLE ap_br02_private.restore_attempts ENABLE ROW LEVEL SECURITY;
ALTER TABLE ap_br02_private.restore_attempts FORCE ROW LEVEL SECURITY;

-- Absichtlich keine Policies und keinerlei Tabellen-/Schema-Rechte für API-Rollen.
-- Spätere SECURITY DEFINER RPCs müssen eng begrenzt, auth.uid()-gebunden und
-- mit festem search_path angelegt werden; sie sind NICHT Bestandteil dieser Migration.
REVOKE ALL ON TABLE ap_br02_private.restore_receipts
  FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON TABLE ap_br02_private.restore_attempts
  FROM PUBLIC, anon, authenticated, service_role;

COMMENT ON SCHEMA ap_br02_private IS
  'Private AP-BR02 Restore-Control-Daten. Kein direkter Zugriff über Supabase Data API.';
COMMENT ON TABLE ap_br02_private.restore_receipts IS
  'Einmalige, kurzlebige serverseitige Bindung einer bestätigten Team-Preview an Actor, Scope, Paket-, Preview- und Ziel-Fingerprint.';
COMMENT ON TABLE ap_br02_private.restore_attempts IS
  'Erfolgreich abgeschlossene Restore-Attempts für idempotente Replay-Antworten. Fehlerhafte Apply-Transaktionen rollen diesen Datensatz vollständig zurück.';
COMMENT ON COLUMN ap_br02_private.restore_receipts.selected_club_id IS
  'Bei Vereinsadmin-Team-Scopes der ausdrücklich bestätigte Vereinskontext; NULL bei Teamadmin bzw. Superadmin-Teamkontext, sofern nicht einschlägig.';
COMMENT ON COLUMN ap_br02_private.restore_attempts.result IS
  'Kompakter, nicht personenbezogener Ergebnisbericht; keine Backup-Rohdaten oder vollständigen Zeilen.';
),
  confirmed_skip_conflict_ids jsonb NOT NULL DEFAULT '[]'::jsonb
    CHECK (jsonb_typeof(confirmed_skip_conflict_ids) = 'array'),
  contract_version text NOT NULL
    CHECK (length(btrim(contract_version)) BETWEEN 1 AND 64),
  package_version integer NOT NULL CHECK (package_version = 1),
  snapshot_version integer NOT NULL CHECK (snapshot_version = 16),
  status text NOT NULL DEFAULT 'issued'
    CHECK (status IN ('issued', 'consumed', 'expired', 'revoked')),
  created_at timestamptz NOT NULL DEFAULT clock_timestamp(),
  expires_at timestamptz NOT NULL DEFAULT (clock_timestamp() + interval '15 minutes'),
  consumed_at timestamptz,
  CONSTRAINT restore_receipts_expiry_after_creation
    CHECK (expires_at > created_at AND expires_at <= created_at + interval '15 minutes'),
  CONSTRAINT restore_receipts_consumption_consistent
    CHECK ((status = 'consumed') = (consumed_at IS NOT NULL)),
  CONSTRAINT restore_receipts_attempt_binding_unique UNIQUE
    (preview_id, actor_user_id, team_id, package_fingerprint,
     preview_fingerprint, target_fingerprint, contract_version)
);

CREATE INDEX restore_receipts_actor_team_created_idx
  ON ap_br02_private.restore_receipts (actor_user_id, team_id, created_at DESC);
CREATE INDEX restore_receipts_issued_expiry_idx
  ON ap_br02_private.restore_receipts (expires_at)
  WHERE status = 'issued';

CREATE TABLE ap_br02_private.restore_attempts (
  attempt_id uuid PRIMARY KEY,
  preview_id uuid NOT NULL,
  actor_user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE RESTRICT,
  team_id uuid NOT NULL REFERENCES public.teams(id) ON DELETE RESTRICT,
  package_fingerprint text NOT NULL
    CHECK (package_fingerprint ~ '^[0-9a-f]{64}$'),
  preview_fingerprint text NOT NULL
    CHECK (preview_fingerprint ~ '^[0-9a-f]{64}$'),
  target_fingerprint text NOT NULL
    CHECK (target_fingerprint ~ '^[0-9a-f]{64}$'),
  contract_version text NOT NULL
    CHECK (length(btrim(contract_version)) BETWEEN 1 AND 64),
  status text NOT NULL DEFAULT 'succeeded' CHECK (status = 'succeeded'),
  result jsonb NOT NULL CHECK (jsonb_typeof(result) = 'object'),
  write_count integer NOT NULL CHECK (write_count >= 0),
  insert_count integer NOT NULL DEFAULT 0 CHECK (insert_count >= 0),
  update_count integer NOT NULL DEFAULT 0 CHECK (update_count >= 0),
  keep_count integer NOT NULL DEFAULT 0 CHECK (keep_count >= 0),
  skip_count integer NOT NULL DEFAULT 0 CHECK (skip_count >= 0),
  committed_at timestamptz NOT NULL DEFAULT clock_timestamp(),
  CONSTRAINT restore_attempts_one_success_per_preview UNIQUE (preview_id),
  CONSTRAINT restore_attempts_exact_receipt_binding_fk FOREIGN KEY
    (preview_id, actor_user_id, team_id, package_fingerprint,
     preview_fingerprint, target_fingerprint, contract_version)
    REFERENCES ap_br02_private.restore_receipts
    (preview_id, actor_user_id, team_id, package_fingerprint,
     preview_fingerprint, target_fingerprint, contract_version)
    ON DELETE RESTRICT
);

CREATE INDEX restore_attempts_actor_team_committed_idx
  ON ap_br02_private.restore_attempts (actor_user_id, team_id, committed_at DESC);

ALTER TABLE ap_br02_private.restore_receipts ENABLE ROW LEVEL SECURITY;
ALTER TABLE ap_br02_private.restore_receipts FORCE ROW LEVEL SECURITY;
ALTER TABLE ap_br02_private.restore_attempts ENABLE ROW LEVEL SECURITY;
ALTER TABLE ap_br02_private.restore_attempts FORCE ROW LEVEL SECURITY;

-- Absichtlich keine Policies und keinerlei Tabellen-/Schema-Rechte für API-Rollen.
-- Spätere SECURITY DEFINER RPCs müssen eng begrenzt, auth.uid()-gebunden und
-- mit festem search_path angelegt werden; sie sind NICHT Bestandteil dieser Migration.
REVOKE ALL ON TABLE ap_br02_private.restore_receipts
  FROM PUBLIC, anon, authenticated, service_role;
REVOKE ALL ON TABLE ap_br02_private.restore_attempts
  FROM PUBLIC, anon, authenticated, service_role;

COMMENT ON SCHEMA ap_br02_private IS
  'Private AP-BR02 Restore-Control-Daten. Kein direkter Zugriff über Supabase Data API.';
COMMENT ON TABLE ap_br02_private.restore_receipts IS
  'Einmalige, kurzlebige serverseitige Bindung einer bestätigten Team-Preview an Actor, Scope, Paket-, Preview- und Ziel-Fingerprint.';
COMMENT ON TABLE ap_br02_private.restore_attempts IS
  'Erfolgreich abgeschlossene Restore-Attempts für idempotente Replay-Antworten. Fehlerhafte Apply-Transaktionen rollen diesen Datensatz vollständig zurück.';
COMMENT ON COLUMN ap_br02_private.restore_receipts.selected_club_id IS
  'Bei Vereinsadmin-Team-Scopes der ausdrücklich bestätigte Vereinskontext; NULL bei Teamadmin bzw. Superadmin-Teamkontext, sofern nicht einschlägig.';
COMMENT ON COLUMN ap_br02_private.restore_attempts.result IS
  'Kompakter, nicht personenbezogener Ergebnisbericht; keine Backup-Rohdaten oder vollständigen Zeilen.';
