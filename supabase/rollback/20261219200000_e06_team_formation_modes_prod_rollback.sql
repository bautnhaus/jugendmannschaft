-- Rückweg zu DB-MIG-2026-E06-TF1-PROD (PROD). Entfernt nur die neue Tabelle samt Policies.
-- Folge: Die gespeicherte Einteilungsart geht verloren; die Teams selbst (training_players /
-- matchday_players) bleiben unverändert. Vorher das Frontend auf den Stand ohne E06-Teambildung
-- zurücksetzen, sonst meldet die App beim Teams bilden einen Fehler.
begin;
drop table if exists public.team_formation_modes;
commit;
