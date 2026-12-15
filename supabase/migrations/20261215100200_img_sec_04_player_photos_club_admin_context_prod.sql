-- PROD-Fassung (Projekt qdugtpzgefpswnnqbusd) der DEV-Migration 20261213210000_..._dev.sql. Nur nach gesonderter Freigabe.
-- Vorprüfung mit den PROD-Prüfsummen (gelesen am 15.12.2026). Neue Fassung von can_manage_player_photo identisch mit DEV.
-- IMG-SEC-04 – Spielerfotos für Vereinsadmins im Mannschaftskontext (SQL-ENTWURF, nicht ausgeführt)
--
-- Problem: Ein Vereinsadmin, der eine Mannschaft seines Vereins über die Vereinsansicht öffnet,
-- sieht Spielerdaten, aber keine Spielerfotos und kann keine Fotos hochladen oder löschen.
-- Grund: private.can_manage_player_photo prüft nur public.is_team_member. Diese erlaubt neben
-- eingetragenen Mitgliedern nur Superadmins im Kontext, nicht Vereinsadmins im Kontext.
--
-- Änderung: Eine einzige Bedingung wird ergänzt:
--   public.is_team_member(p_team_id)  →  (public.is_team_member(p_team_id) or public.has_selected_team_context(p_team_id))
-- has_selected_team_context ist dieselbe Prüfung, die schon Spielerdaten, Termine und Sperren
-- für den Kontext freigibt. Damit gilt für Fotos dieselbe Grenze wie für die übrigen Spielerdaten.
-- Unverändert: is_team_member, has_selected_team_context, die vier Storage-Policies, Buckets,
-- Dateien, Pfadprüfung (Spieler muss zur Mannschaft im Pfad gehören), Rechte der Funktion.

begin;

do $preflight$
begin
  if to_regprocedure('private.can_manage_player_photo(uuid,uuid)') is null
     or md5(pg_get_functiondef('private.can_manage_player_photo(uuid,uuid)'::regprocedure)) <> '467da31d323b50ef39d70513a8e93cac' then
    raise exception 'IMG-SEC-04 Preflight: can_manage_player_photo fehlt oder weicht vom geprüften Stand ab (bereits ausgeführt?)';
  end if;
  if to_regprocedure('public.has_selected_team_context(uuid)') is null
     or md5(pg_get_functiondef('public.has_selected_team_context(uuid)'::regprocedure)) <> 'e57fcd33cd13149849188c8159220dd6' then
    raise exception 'IMG-SEC-04 Preflight: has_selected_team_context fehlt oder weicht vom geprüften Stand ab';
  end if;
  if to_regprocedure('public.is_team_member(uuid)') is null
     or md5(pg_get_functiondef('public.is_team_member(uuid)'::regprocedure)) <> '6cd77c23aa9c9dce7207cf8ad8936150' then
    raise exception 'IMG-SEC-04 Preflight: is_team_member fehlt oder weicht vom geprüften Stand ab';
  end if;
  if (select count(*) from pg_policies
      where schemaname='storage' and tablename='objects' and policyname like 'player_photos%'
        and coalesce(qual,'')||coalesce(with_check,'') like '%private.can_manage_player_photo%') <> 4 then
    raise exception 'IMG-SEC-04 Preflight: es werden genau vier player_photos-Policies mit can_manage_player_photo erwartet';
  end if;
end
$preflight$;

CREATE OR REPLACE FUNCTION private.can_manage_player_photo(p_team_id uuid, p_player_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public'
AS $function$
  select auth.uid() is not null
     and p_team_id is not null
     and p_player_id is not null
     and exists (
       select 1
       from public.players p
       where p.id = p_player_id
         and p.team_id = p_team_id
     )
     and (public.is_team_member(p_team_id) or public.has_selected_team_context(p_team_id));
$function$;

do $postflight$
begin
  if md5(pg_get_functiondef('private.can_manage_player_photo(uuid,uuid)'::regprocedure)) = '467da31d323b50ef39d70513a8e93cac' then
    raise exception 'IMG-SEC-04 Postflight: Funktion unverändert';
  end if;
  if not has_function_privilege('authenticated','private.can_manage_player_photo(uuid,uuid)','execute') then
    raise exception 'IMG-SEC-04 Postflight: authenticated darf die Funktion nicht mehr ausführen';
  end if;
  if has_function_privilege('anon','private.can_manage_player_photo(uuid,uuid)','execute') then
    raise exception 'IMG-SEC-04 Postflight: anon darf die Funktion ausführen';
  end if;
end
$postflight$;

commit;
