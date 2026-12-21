-- PROD-Fassung des Rückwegs zu 20261221110000_e21_l6a_photos_notes_prod.sql
-- E21 / D07 – Paket L6a: Rückweg (ENTWURF)
-- Entfernt nur die L6a-Funktionen. L1 und L2 bleiben. VORHER die Edge Function e21-retention-photos
-- entfernen oder ihren Schlüssel löschen (sie ruft die beiden public-Funktionen auf).
-- Geleerte Notizen und gelöschte Fotos kommen NICHT zurück (Löschen ist nicht umkehrbar).

begin;

do $pre$
begin
  if to_regprocedure('e21_private.retention_run_l6a(boolean,jsonb)') is null then
    raise exception 'E21 L6a Rückweg: L6a nicht ausgeführt';
  end if;
end
$pre$;

drop function e21_private.retention_run_l6a(boolean, jsonb);
drop function public.e21_l6a_photo_plan(boolean, jsonb);
drop function public.e21_l6a_photo_finish(jsonb, text[], jsonb, integer);

commit;
