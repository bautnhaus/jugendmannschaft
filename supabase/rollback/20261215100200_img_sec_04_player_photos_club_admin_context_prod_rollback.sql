-- PROD-Fassung (Projekt qdugtpzgefpswnnqbusd): stellt can_manage_player_photo wortgleich im PROD-Stand wieder her.
-- IMG-SEC-04 – Rückweg (SQL-ENTWURF, nicht ausgeführt)
-- Stellt private.can_manage_player_photo wortgleich zum Stand vor IMG-SEC-04 wieder her
-- (md5 73ee89857aeca1cc0c1b45742d4263b4). Läuft nur, wenn genau der IMG-SEC-04-Stand vorliegt.
-- Keine Dateien, Policies oder Daten werden verändert.

begin;

do $guard$
begin
  if to_regprocedure('private.can_manage_player_photo(uuid,uuid)') is null
     or md5(pg_get_functiondef('private.can_manage_player_photo(uuid,uuid)'::regprocedure)) <> '24e04bee96ccc7ee79639b073803d463' then
    raise exception 'IMG-SEC-04 Rückweg: IMG-SEC-04-Stand nicht vorhanden, nichts zu tun';
  end if;
end
$guard$;

CREATE OR REPLACE FUNCTION private.can_manage_player_photo(p_team_id uuid, p_player_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public'
AS $function$
select auth.uid() is not null and p_team_id is not null and p_player_id is not null
and exists(select 1 from public.players p where p.id=p_player_id and p.team_id=p_team_id)
and public.is_team_member(p_team_id);
$function$
;

do $postflight$
begin
  if md5(pg_get_functiondef('private.can_manage_player_photo(uuid,uuid)'::regprocedure)) <> '467da31d323b50ef39d70513a8e93cac' then
    raise exception 'IMG-SEC-04 Rückweg: Ursprungsstand nicht wortgleich wiederhergestellt';
  end if;
  if not has_function_privilege('authenticated','private.can_manage_player_photo(uuid,uuid)','execute')
     or has_function_privilege('anon','private.can_manage_player_photo(uuid,uuid)','execute') then
    raise exception 'IMG-SEC-04 Rückweg: Rechte der Funktion verändert';
  end if;
end
$postflight$;

commit;
