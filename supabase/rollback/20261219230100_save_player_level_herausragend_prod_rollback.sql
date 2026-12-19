-- Rückweg zu DB-MIG-2026-LVL5B-PROD · PROD
-- Nimmt 'Herausragend' wieder aus der Level-Liste von public.save_player_with_positions.
-- Bricht ab, wenn die Funktion nicht exakt dem Stand nach der Migration entspricht. Daten werden
-- nicht verändert. Ergebnis = gelesener PROD-Stand vom 19.12.2026 (md5 83284476248d5678df152d2d690ec713).

begin;

do $$
declare
  v_oid  oid;
  v_def  text;
  v_new  text;
  v_from text := $q$'Einsteiger', 'Fortgeschritten', 'Stark', 'Profi', 'Herausragend'$q$ || chr(13);
  v_to   text := $q$'Einsteiger', 'Fortgeschritten', 'Stark', 'Profi'$q$ || chr(13);
begin
  select p.oid into strict v_oid
  from pg_proc p join pg_namespace n on n.oid = p.pronamespace
  where n.nspname = 'public' and p.proname = 'save_player_with_positions';

  v_def := pg_get_functiondef(v_oid);
  if md5(v_def) <> '477e7773ce95a7428b728ea3fb0d3614' then
    raise exception 'Abbruch: save_player_with_positions weicht vom erwarteten Stand ab (md5 %).', md5(v_def);
  end if;
  if (length(v_def) - length(replace(v_def, v_from, ''))) / length(v_from) <> 1 then
    raise exception 'Abbruch: Level-Liste nicht genau einmal gefunden.';
  end if;

  v_new := replace(v_def, v_from, v_to);
  execute v_new;

  if md5(pg_get_functiondef(v_oid)) <> '83284476248d5678df152d2d690ec713' then
    raise exception 'Abbruch: Ergebnis weicht ab (md5 %).', md5(pg_get_functiondef(v_oid));
  end if;
end $$;

commit;
