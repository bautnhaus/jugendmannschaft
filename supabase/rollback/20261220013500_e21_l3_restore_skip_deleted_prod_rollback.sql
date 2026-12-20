-- PROD-Fassung des Rückwegs zu 20261220013500_e21_l3_restore_skip_deleted_prod.sql
-- E21 / D07 – Paket L3: Rückweg (ENTWURF)
-- VORHER die Edge Function ap-br02-restore-preview auf den Stand vor L3 zurücksetzen
-- (sie ruft public.e21_restore_deleted_ids auf; ohne die Funktion schlägt jede Vorschau fehl).
-- Entfernt Trigger, Funktionen und Index. Die Liste gelöschter Kennungen (L2) bleibt.
-- Danach könnte eine Wiederherstellung nach Frist gelöschte Einträge wieder einfügen.

begin;

do $pre$
begin
  if to_regprocedure('public.e21_restore_deleted_ids(uuid[])') is null
     or to_regprocedure('e21_private.guard_not_deleted()') is null then
    raise exception 'E21 L3 Rückweg: L3 ist nicht vorhanden';
  end if;
end
$pre$;

do $drop$
declare
  v_rel regclass;
begin
  for v_rel in select tgrelid::regclass from pg_trigger where tgname = 'e21_guard_not_deleted' loop
    execute format('drop trigger e21_guard_not_deleted on %s', v_rel);
  end loop;
end
$drop$;

drop function e21_private.guard_not_deleted();
drop function public.e21_restore_deleted_ids(uuid[]);
drop index e21_private.deleted_records_record_id;

commit;
