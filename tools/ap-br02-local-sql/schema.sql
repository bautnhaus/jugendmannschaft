-- Minimal stub of the DEV schema needed by apply_restore_preview_receipt_v1 (local test only).
CREATE EXTENSION IF NOT EXISTS pgcrypto;
CREATE SCHEMA auth; CREATE SCHEMA ap_br02_private;
CREATE FUNCTION auth.jwt() RETURNS jsonb LANGUAGE sql AS $$ SELECT '{}'::jsonb $$;
DO $r$ BEGIN IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname=$q$anon$q$) THEN CREATE ROLE anon; CREATE ROLE authenticated; CREATE ROLE service_role; END IF; END $r$;
CREATE TABLE public.teams(id uuid PRIMARY KEY, club_id uuid);
CREATE TABLE public.team_member_roles(team_id uuid, user_id uuid, role text);
CREATE TABLE public.global_user_roles(user_id uuid, role text);
CREATE TABLE public.user_team_context(user_id uuid, team_id uuid);
CREATE TABLE public.club_members(user_id uuid, club_id uuid);
CREATE TABLE public.club_member_roles(user_id uuid, role text);
CREATE TABLE public.user_club_context(user_id uuid, club_id uuid);
CREATE TABLE public.positions(id uuid PRIMARY KEY, team_id uuid REFERENCES teams, name text, sort_order int, color text, created_at timestamptz DEFAULT now());
CREATE TABLE public.players(id uuid PRIMARY KEY, team_id uuid REFERENCES teams, name text, first_name text, last_name text, birth_year int, preferred_foot text, level text, notes text, active boolean, created_at timestamptz DEFAULT now(), updated_at timestamptz DEFAULT now());
CREATE TABLE public.seasons(id uuid PRIMARY KEY, team_id uuid REFERENCES teams, name text, start_date date, end_date date, is_active boolean, created_at timestamptz DEFAULT now(), updated_at timestamptz DEFAULT now());
CREATE TABLE public.training_series(id uuid PRIMARY KEY, team_id uuid REFERENCES teams, start_date date, end_date date, start_time time, duration_minutes int, weekdays int[], location text, name text, created_at timestamptz DEFAULT now(), updated_at timestamptz DEFAULT now());
CREATE TABLE public.trainings(id uuid PRIMARY KEY, team_id uuid REFERENCES teams, training_date date, name text, start_time time, duration_minutes int, location text, status text, note text, series_id uuid, overrides jsonb, season_id uuid, created_at timestamptz DEFAULT now(), updated_at timestamptz DEFAULT now());
CREATE TABLE public.matchdays(id uuid PRIMARY KEY, team_id uuid REFERENCES teams, match_date date, name text, opponent text, location text, notes text, kickoff_time time, duration_minutes int, game_type text, status text, season_id uuid, created_at timestamptz DEFAULT now(), updated_at timestamptz DEFAULT now());
-- exactly as read from DEV on 08.12.2026
CREATE TABLE public.attendance(training_id uuid NOT NULL REFERENCES trainings(id) ON DELETE CASCADE, player_id uuid NOT NULL REFERENCES players(id) ON DELETE CASCADE, present boolean NOT NULL DEFAULT false, PRIMARY KEY(training_id, player_id));
CREATE TABLE public.training_responses(training_id uuid NOT NULL REFERENCES trainings(id) ON DELETE CASCADE, player_id uuid NOT NULL REFERENCES players(id) ON DELETE CASCADE, status text NOT NULL DEFAULT 'open' CHECK (status = ANY (ARRAY['open','yes','no'])), created_at timestamptz NOT NULL DEFAULT now(), PRIMARY KEY(training_id, player_id));
CREATE TABLE ap_br02_private.restore_receipts(preview_id uuid PRIMARY KEY, actor_user_id uuid, team_id uuid, selected_club_id uuid, package_fingerprint text, preview_fingerprint text, target_fingerprint text, contract_version text, package_version int, snapshot_version int, status text, created_at timestamptz DEFAULT now(), expires_at timestamptz, consumed_at timestamptz, restore_plan jsonb);
CREATE TABLE ap_br02_private.restore_attempts(attempt_id uuid PRIMARY KEY, preview_id uuid UNIQUE, actor_user_id uuid, team_id uuid, package_fingerprint text, preview_fingerprint text, target_fingerprint text, contract_version text, status text, result jsonb, write_count int, insert_count int, update_count int, keep_count int, skip_count int, blocked_count int, committed_at timestamptz);
