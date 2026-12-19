-- DB-MIG-2026-LVL5 · Neue Level-Stufe „Herausragend“ (5 Sterne) · PROD
-- Zweck: Spieler dürfen zusätzlich das Level „Herausragend“ bekommen (5 Sterne, über „Profi“).
-- Umfang: nur die Prüfregel public.players.players_level_check wird um den Wert 'Herausragend'
--        erweitert. Bestehende Daten, Tabellen, Funktionen, Policies, Backup und Wiederherstellung
--        bleiben unverändert. Alle heutigen Werte bleiben gültig.
-- Benennung: Wert in der Datenbank = Wort in der App (index.html, LEVELS). Eine weitere Stufe
--        später genauso ergänzen: hier in der Prüfregel und in der App mit demselben Wort.
-- Rückweg: supabase/rollback/20261219230000_players_level_herausragend_prod_rollback.sql

-- PROD-Fassung: Rumpf ab "begin;" byte-gleich mit der in DEV ausgeführten Datei 20261219210000_players_level_herausragend_dev.sql.
begin;

do $$
begin
  if not exists (
    select 1 from pg_constraint
    where conrelid = 'public.players'::regclass and conname = 'players_level_check'
  ) then
    raise exception 'Abbruch: Prüfregel players_level_check fehlt.';
  end if;
end $$;

alter table public.players drop constraint players_level_check;

alter table public.players add constraint players_level_check
  check (level is null or level = any (array['Einsteiger','Fortgeschritten','Stark','Profi','Herausragend']));

commit;
