-- Rollback E22 – Paket P5: Aufbewahrung und Löschen (DEV)
-- Prepared: 2026-12-16
-- Target: Supabase DEV only (pzazqvvoruqnqhcorbwx)
-- STATUS: ENTWURF – NICHT AUSGEFÜHRT. Nur nach ausdrücklicher Freigabe.
-- Voraussetzung: Ein täglicher Zeitplan aus P5b ist vorher entfernt (sonst bricht dieser Rollback ab).
-- Bereits gelöschte Benachrichtigungen kommen nicht zurück.
-- Rückbau-Reihenfolge: P5b → P5 → P4 → P3 → P2 → P1.

begin;

do $guard$
begin
  if to_regclass('cron.job') is not null then
    if exists (select 1 from cron.job where command ilike '%e22_private.purge_notifications%') then
      raise exception 'E22 P5 Rollback: Zeitplan aus P5b vorhanden; zuerst P5b zurückbauen';
    end if;
  end if;
end;
$guard$;

drop trigger if exists e22_team_roles_purge on public.team_member_roles;
drop function if exists e22_private.on_team_role_removed();
drop function if exists e22_private.purge_notifications();
drop table if exists e22_private.purge_runs;

commit;
