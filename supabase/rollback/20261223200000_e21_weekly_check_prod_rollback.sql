-- PROD-Fassung des Rückwegs zu 20261223200000_e21_weekly_check_prod.sql
-- E21 / D07 – Wochenprüfung: Rückweg (ENTWURF)
-- Entfernt nur public.e21_weekly_check(). Vorher die Edge Function e21-weekly-check entfernen oder ihren
-- Schlüssel löschen und den Zeitplan im GitHub-Ablauf „E21 Wochenprüfung“ abschalten.
-- Protokollzeilen der bisherigen Wochenprüfungen bleiben (sie räumt L4 nach 12 Monaten ab).
begin;
do $pre$
begin
  if to_regprocedure('public.e21_weekly_check()') is null then
    raise exception 'E21 Wochenprüfung Rückweg: nicht vorhanden';
  end if;
end
$pre$;
drop function public.e21_weekly_check();
commit;
