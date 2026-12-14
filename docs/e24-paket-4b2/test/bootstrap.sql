\set ON_ERROR_STOP on
-- E24 Paket 4b-2: isolierte Testumgebung (keine echten Daten, kein Zugriff auf Supabase).
-- Voraussetzung: test/run.sh hat docs/e24-paket-2a/test/bootstrap.sql sowie die Entwürfe 1a und 2a
-- eingespielt. Hier entstehen die AP-BR02-Tabellen für Beleg und Versuch wortgleich zur
-- Grundlagen-Migration (20261204063000) mit den späteren Änderungen (Snapshot 17, restore_plan).
-- Die Funktionen legt test/run.sh wortgleich aus den Migrationen an.
create table public.user_team_context(user_id uuid, team_id uuid);
create or replace function auth.jwt() returns jsonb language sql stable as $$
  select coalesce(nullif(current_setting('request.jwt.claims', true), ''), '{}')::jsonb
$$;
