-- Testgerüst: Die IMG-SEC-04-Testdatenbank hat kein is_super_admin(); der PROD-Stand von is_team_member ruft es auf.
-- Annahme für den Test: Superadmin = Eintrag super_admin in global_user_roles (wie in den übrigen Testgerüsten).
create or replace function public.is_super_admin() returns boolean language sql stable security definer set search_path to 'pg_catalog','public' as $$
  select exists (select 1 from public.global_user_roles where user_id = auth.uid() and role = 'super_admin') $$;

-- Bringt die isolierte Testdatenbank auf den PROD-Stand der betroffenen Funktionen (gelesen am 15.12.2026).
-- Nur für Tests, nie gegen Supabase ausführen.
-- Rumpf mit CRLF-Zeilenenden wie in PROD; wird ausdrücklich gesetzt, damit kein Übertragungsweg sie verändert.
do $restore$
begin
  execute $head$CREATE OR REPLACE FUNCTION public.has_selected_team_context(p_team_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public'
$head$
    || 'AS ' || quote_literal(replace($crlf$
  SELECT EXISTS (
    SELECT 1
    FROM public.user_team_context ctx
    JOIN public.teams t ON t.id = ctx.team_id
    WHERE ctx.user_id = auth.uid()
      AND ctx.team_id = p_team_id
      AND (
        EXISTS (
          SELECT 1
          FROM public.global_user_roles gur
          WHERE gur.user_id = auth.uid()
            AND gur.role = 'super_admin'
        )
        OR EXISTS (
          SELECT 1
          FROM public.club_members cm
          JOIN public.club_member_roles cmr
            ON cmr.user_id = cm.user_id
          WHERE cm.user_id = auth.uid()
            AND cm.club_id = t.club_id
            AND cmr.role = 'club_admin'
        )
      )
  );
$crlf$, E'\n', E'\r\n'));
end
$restore$;

-- Rumpf mit CRLF-Zeilenenden wie in PROD; wird ausdrücklich gesetzt, damit kein Übertragungsweg sie verändert.
do $restore$
begin
  execute $head$CREATE OR REPLACE FUNCTION public.is_team_member(p_team_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'pg_catalog', 'public'
$head$
    || 'AS ' || quote_literal(replace($crlf$
  SELECT auth.uid() IS NOT NULL
     AND CASE
       WHEN public.is_super_admin()
         THEN public.has_selected_team_context(p_team_id)
       ELSE EXISTS (
         SELECT 1
         FROM public.team_member_roles r
         WHERE r.team_id = p_team_id
           AND r.user_id = auth.uid()
       )
     END;
$crlf$, E'\n', E'\r\n'));
end
$restore$;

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

do $chk$
begin
  if md5(pg_get_functiondef('public.has_selected_team_context(uuid)'::regprocedure)) <> 'e57fcd33cd13149849188c8159220dd6' then raise exception 'PROD-Stand nicht erreicht: public.has_selected_team_context(uuid)'; end if;
  if md5(pg_get_functiondef('public.is_team_member(uuid)'::regprocedure)) <> '6cd77c23aa9c9dce7207cf8ad8936150' then raise exception 'PROD-Stand nicht erreicht: public.is_team_member(uuid)'; end if;
  if md5(pg_get_functiondef('private.can_manage_player_photo(uuid,uuid)'::regprocedure)) <> '467da31d323b50ef39d70513a8e93cac' then raise exception 'PROD-Stand nicht erreicht: private.can_manage_player_photo(uuid,uuid)'; end if;
end
$chk$;
