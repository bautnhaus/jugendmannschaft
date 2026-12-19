-- Rückweg zu DB-MIG-2026-LVL5 · PROD
-- Stellt die alte Prüfregel (vier Stufen) wieder her.
-- Bricht ab, solange noch Spieler das Level „Herausragend“ haben. Es werden KEINE Daten geändert:
-- diese Spieler müssen vorher in der App auf eine andere Stufe gesetzt werden.
-- Vorher Frontend auf den Stand ohne „Herausragend“ zurücksetzen.

-- PROD-Fassung: Rumpf ab "begin;" byte-gleich mit der in DEV ausgeführten Datei 20261219210000_players_level_herausragend_dev_rollback.sql.
begin;

do $$
declare v_count integer;
begin
  select count(*) into v_count from public.players where level = 'Herausragend';
  if v_count > 0 then
    raise exception 'Abbruch: % Spieler haben noch das Level Herausragend.', v_count;
  end if;
end $$;

alter table public.players drop constraint players_level_check;

alter table public.players add constraint players_level_check
  check (level is null or level = any (array['Einsteiger','Fortgeschritten','Stark','Profi']));

commit;
