-- IMG-SEC-03 Nachtrag (DEV): Superadmin darf Vereinswappen aller Vereine sehen (nur Lesen).
-- Befund: In der Plattform-Übersicht fehlten die Wappen, weil private.can_view_club_asset
-- nur Mitglieder und (beim Superadmin) den gerade geöffneten Verein zuließ.
-- Schreib-Policies (insert/update/delete) und Bucket bleiben unverändert.

do $$
begin
  if to_regprocedure('private.can_view_club_asset(uuid)') is null
     or to_regprocedure('public.is_super_admin()') is null then
    raise exception 'IMG-SEC-03-SA Preflight: Helper fehlt.';
  end if;
  if not exists (
    select 1 from pg_policies
    where schemaname='storage' and tablename='objects'
      and policyname='club_assets_select_scoped'
      and qual like '%private.can_view_club_asset%'
  ) then
    raise exception 'IMG-SEC-03-SA Preflight: SELECT-Policy club_assets_select_scoped unerwartet.';
  end if;
end $$;

create or replace function private.can_view_club_asset(p_club_id uuid)
 returns boolean
 language sql
 stable security definer
 set search_path to 'pg_catalog', 'public'
as $function$
  select auth.uid() is not null
     and p_club_id is not null
     and (
       public.is_club_member(p_club_id)
       or public.is_club_admin(p_club_id)
       or public.is_super_admin()
     );
$function$;

do $$
begin
  if position('is_super_admin' in pg_get_functiondef('private.can_view_club_asset(uuid)'::regprocedure)) = 0 then
    raise exception 'IMG-SEC-03-SA Postcheck: Superadmin-Zweig fehlt.';
  end if;
  if not has_function_privilege('authenticated','private.can_view_club_asset(uuid)','EXECUTE')
     or has_function_privilege('anon','private.can_view_club_asset(uuid)','EXECUTE') then
    raise exception 'IMG-SEC-03-SA Postcheck: EXECUTE-Rechte unerwartet.';
  end if;
end $$;
