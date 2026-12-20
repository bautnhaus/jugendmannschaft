-- PROD-Fassung des Rückwegs zu 20261220001500_e21_l2_dry_run_prod.sql
-- E21 / D07 – Paket L2: Rückweg (ENTWURF)
-- Entfernt nur die L2-Objekte. L1 (player_retention, account_access_end) bleibt.
-- Verloren gehen: Protokoll der Trockenläufe, Sperren und (bis L4 leere) Liste gelöschter Kennungen.

begin;

do $pre$
begin
  if to_regclass('e21_private.retention_runs') is null then
    raise exception 'E21 L2 Rückweg: L2 nicht ausgeführt';
  end if;
  if exists (select 1 from e21_private.deleted_records) then
    raise exception 'E21 L2 Rückweg: Liste gelöschter Kennungen ist nicht leer (L4 aktiv?) – Rückweg würde T05 aushebeln';
  end if;
end
$pre$;

drop function e21_private.retention_dry_run();
drop function e21_private.full_years_due(timestamptz, integer);
drop function e21_private.player_held(uuid, uuid);
drop function e21_private.is_deleted(text, uuid);
drop function e21_private.is_held(text, uuid);
drop table e21_private.deleted_records;
drop table e21_private.legal_holds;
drop table e21_private.retention_runs;

commit;
