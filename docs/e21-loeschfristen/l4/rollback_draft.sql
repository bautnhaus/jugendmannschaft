-- E21 / D07 – Paket L4: Rückweg (ENTWURF)
-- Entfernt nur die L4-Funktionen. L1 und L2 bleiben.
-- Bereits gelöschte Konten und Protokolle kommen NICHT zurück (Löschen ist nicht umkehrbar).

begin;

do $pre$
begin
  if to_regprocedure('e21_private.retention_run_l4(boolean,jsonb)') is null then
    raise exception 'E21 L4 Rückweg: L4 nicht ausgeführt';
  end if;
end
$pre$;

drop function e21_private.retention_run_l4(boolean, jsonb);
drop function e21_private.l4_account_has_traces(uuid);

commit;
