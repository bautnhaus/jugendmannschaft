-- DB-MIG-2026-LVL5B · Spieler speichern mit Level „Herausragend“ · PROD
-- Anlass: Nach DB-MIG-2026-LVL5 meldete die App beim Speichern „Ungültiges Level“. Die Funktion
--        public.save_player_with_positions prüft das Level mit einer eigenen Liste.
-- Umfang: nur diese Liste wird um 'Herausragend' ergänzt. Der restliche Funktionstext ist
--        unverändert aus DEV gelesen (19.12.2026). Rechte bleiben (CREATE OR REPLACE).
-- Benennung: Erlaubte Level stehen an DREI Stellen und müssen gleich lauten:
--        1. Prüfregel players_level_check, 2. diese Funktion, 3. App (index.html, LEVELS).
-- Rückweg: supabase/rollback/20261219230100_save_player_level_herausragend_prod_rollback.sql

-- PROD-Fassung: Rumpf ab "begin;" byte-gleich mit der in DEV ausgeführten Datei 20261219220000_save_player_level_herausragend_dev.sql.
begin;

CREATE OR REPLACE FUNCTION public.save_player_with_positions(p_player_id uuid, p_team_id uuid, p_name text, p_first_name text, p_last_name text, p_birth_year integer, p_preferred_foot text, p_level text, p_photo_data text, p_notes text, p_position_ids uuid[])
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public'
AS $function$
DECLARE
  v_team_id uuid;
  v_player_id uuid;
  v_position_ids uuid[] := COALESCE(p_position_ids, ARRAY[]::uuid[]);
  v_is_super_admin boolean;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Nicht angemeldet' USING errcode = '42501';
  END IF;

  v_is_super_admin := public.is_super_admin();

  IF p_name IS NULL OR btrim(p_name) = '' THEN
    RAISE EXCEPTION 'Name fehlt' USING errcode = '22023';
  END IF;

  IF p_level IS NOT NULL AND p_level NOT IN ('Einsteiger', 'Fortgeschritten', 'Stark', 'Profi', 'Herausragend') THEN
    RAISE EXCEPTION 'Ungültiges Level' USING errcode = '22023';
  END IF;

  IF p_preferred_foot IS NOT NULL AND p_preferred_foot NOT IN ('links', 'rechts', 'beidfüßig') THEN
    RAISE EXCEPTION 'Ungültiger bevorzugter Fuß' USING errcode = '22023';
  END IF;

  IF p_birth_year IS NOT NULL AND (p_birth_year < 1900 OR p_birth_year > EXTRACT(YEAR FROM CURRENT_DATE)::integer) THEN
    RAISE EXCEPTION 'Ungültiges Geburtsjahr' USING errcode = '22023';
  END IF;

  IF p_player_id IS NULL THEN
    v_team_id := p_team_id;

    IF v_team_id IS NULL OR (
      NOT v_is_super_admin
      AND NOT public.is_team_member(v_team_id)
    ) THEN
      RAISE EXCEPTION 'Keine Berechtigung für diese Mannschaft' USING errcode = '42501';
    END IF;

    IF EXISTS (
      SELECT 1
      FROM unnest(v_position_ids) AS requested(position_id)
      LEFT JOIN public.positions pos ON pos.id = requested.position_id
      WHERE pos.id IS NULL OR pos.team_id <> v_team_id
    ) THEN
      RAISE EXCEPTION 'Mindestens eine Position gehört nicht zur Mannschaft' USING errcode = '23514';
    END IF;

    INSERT INTO public.players (
      team_id, name, first_name, last_name, birth_year, preferred_foot,
      level, photo_data, notes, active
    )
    VALUES (
      v_team_id, p_name, p_first_name, p_last_name, p_birth_year,
      p_preferred_foot, p_level, p_photo_data, p_notes, true
    )
    RETURNING id INTO v_player_id;
  ELSE
    SELECT p.team_id
    INTO v_team_id
    FROM public.players p
    WHERE p.id = p_player_id
    FOR UPDATE;

    IF NOT FOUND THEN
      RAISE EXCEPTION 'Spieler nicht gefunden' USING errcode = 'P0002';
    END IF;

    IF v_is_super_admin AND p_team_id IS DISTINCT FROM v_team_id THEN
      RAISE EXCEPTION 'Bitte den passenden Teamkontext angeben' USING errcode = '42501';
    END IF;

    IF NOT v_is_super_admin AND NOT public.is_team_member(v_team_id) THEN
      RAISE EXCEPTION 'Keine Berechtigung für diesen Spieler' USING errcode = '42501';
    END IF;

    IF p_team_id IS NOT NULL AND p_team_id <> v_team_id THEN
      RAISE EXCEPTION 'Die Mannschaftszuordnung eines Spielers kann nicht geändert werden' USING errcode = '42501';
    END IF;

    IF EXISTS (
      SELECT 1
      FROM unnest(v_position_ids) AS requested(position_id)
      LEFT JOIN public.positions pos ON pos.id = requested.position_id
      WHERE pos.id IS NULL OR pos.team_id <> v_team_id
    ) THEN
      RAISE EXCEPTION 'Mindestens eine Position gehört nicht zur Mannschaft' USING errcode = '23514';
    END IF;

    UPDATE public.players
    SET name = p_name,
        first_name = p_first_name,
        last_name = p_last_name,
        birth_year = p_birth_year,
        preferred_foot = p_preferred_foot,
        level = p_level,
        photo_data = p_photo_data,
        notes = p_notes
    WHERE id = p_player_id;

    v_player_id := p_player_id;
  END IF;

  DELETE FROM public.player_positions WHERE player_id = v_player_id;

  INSERT INTO public.player_positions (player_id, position_id)
  SELECT v_player_id, requested.position_id
  FROM (
    SELECT DISTINCT unnest(v_position_ids) AS position_id
  ) requested;

  RETURN v_player_id;
END;
$function$;

commit;
