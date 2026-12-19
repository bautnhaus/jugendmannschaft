-- DB-MIG-2026-LVL5B-PROD · Spieler speichern mit Level „Herausragend“ · PROD
-- Zweck: public.save_player_with_positions lässt zusätzlich 'Herausragend' zu.
-- WICHTIG: Die PROD-Funktion weicht von DEV ab (R1, 19.12.2026): In PROD prüft sie für Superadmins
--        zusätzlich den gewählten Mannschaftskontext (has_selected_team_context) und meldet
--        „Mannschaft fehlt“. Deshalb wird hier NICHT die DEV-Fassung eingespielt, sondern der
--        PROD-Text aus der Datenbank genommen und darin nur die Level-Liste ersetzt.
-- Sicherung: bricht ab, wenn die Funktion nicht exakt dem gelesenen PROD-Stand entspricht
--        (md5 83284476248d5678df152d2d690ec713), wenn die Level-Liste nicht genau einmal vorkommt
--        oder wenn das Ergebnis nicht dem erwarteten Stand entspricht (md5 477e7773ce95a7428b728ea3fb0d3614).
--        Rechte bleiben (CREATE OR REPLACE).
-- Benennung: Erlaubte Level stehen an DREI Stellen und müssen gleich lauten:
--        1. Prüfregel players_level_check, 2. diese Funktion, 3. App (index.html, LEVELS).
-- Rückweg: supabase/rollback/20261219230100_save_player_level_herausragend_prod_rollback.sql

begin;

do $$
declare
  v_oid  oid;
  v_def  text;
  v_new  text;
  v_from text := $q$'Einsteiger', 'Fortgeschritten', 'Stark', 'Profi'$q$ || chr(13);
  v_to   text := $q$'Einsteiger', 'Fortgeschritten', 'Stark', 'Profi', 'Herausragend'$q$ || chr(13);
begin
  select p.oid into strict v_oid
  from pg_proc p join pg_namespace n on n.oid = p.pronamespace
  where n.nspname = 'public' and p.proname = 'save_player_with_positions';

  v_def := pg_get_functiondef(v_oid);
  if md5(v_def) <> '83284476248d5678df152d2d690ec713' then
    raise exception 'Abbruch: save_player_with_positions weicht vom erwarteten Stand ab (md5 %).', md5(v_def);
  end if;
  if (length(v_def) - length(replace(v_def, v_from, ''))) / length(v_from) <> 1 then
    raise exception 'Abbruch: Level-Liste nicht genau einmal gefunden.';
  end if;

  v_new := replace(v_def, v_from, v_to);
  execute v_new;

  if md5(pg_get_functiondef(v_oid)) <> '477e7773ce95a7428b728ea3fb0d3614' then
    raise exception 'Abbruch: Ergebnis weicht ab (md5 %).', md5(pg_get_functiondef(v_oid));
  end if;
end $$;

commit;
