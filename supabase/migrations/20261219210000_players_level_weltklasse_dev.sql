-- DB-MIG-2026-LVL5 · Neue Level-Stufe „Weltklasse“ (5 Sterne) · DEV
-- Zweck: Spieler dürfen zusätzlich das Level „Weltklasse“ bekommen (5 Sterne, über „Profi“).
-- Umfang: nur die Prüfregel public.players.players_level_check wird um den Wert 'Weltklasse'
--        erweitert. Bestehende Daten, Tabellen, Funktionen, Policies, Backup und Wiederherstellung
--        bleiben unverändert. Alle heutigen Werte bleiben gültig.
-- Rückweg: supabase/rollback/20261219210000_players_level_weltklasse_dev_rollback.sql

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
  check (level is null or level = any (array['Einsteiger','Fortgeschritten','Stark','Profi','Weltklasse']));

commit;
