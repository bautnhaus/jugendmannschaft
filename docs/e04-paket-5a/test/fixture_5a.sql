\set ON_ERROR_STOP on
-- E04 Paket 5a: Testdaten (nach 4a, vor 5a). Daten relativ zu heute. Keine echten Daten.
-- Verein P: „P alt“ endete gestern (nicht abgeschlossen), „P neu“ läuft seit heute, „P fern“ folgt danach, „P weit“ ist die übernächste.
-- Verein Q: „Q morgen“ beginnt morgen.
-- Mannschaften P: F1, F2 (abgebend), E1, E2 (Ziel), Alt (stillgelegt), Leer (ohne Spieler), L (für den Stilllege-Test)
alter table public.teams enable row level security;
grant update on public.teams to authenticated;                                   -- wie DEV (V15)
create policy teams_update on public.teams for update to authenticated using (public.is_team_admin(id)) with check (public.is_team_admin(id));
-- wie DEV (V15, DB-READ-2026-12-27-E04-22)
CREATE FUNCTION public.remove_team(p_team_id uuid) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'pg_catalog', 'public' AS $function$
DECLARE v_club_id uuid;
BEGIN
  IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Nicht angemeldet' USING errcode = '42501'; END IF;
  SELECT t.club_id INTO v_club_id FROM public.teams AS t WHERE t.id = p_team_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'Mannschaft nicht gefunden' USING errcode = 'P0002'; END IF;
  IF NOT public.is_club_admin(v_club_id) THEN RAISE EXCEPTION 'Keine Berechtigung zum Entfernen dieser Mannschaft' USING errcode = '42501'; END IF;
  UPDATE public.teams SET active = false, updated_at = now() WHERE id = p_team_id;
END;
$function$;
-- E22-Mitschrift mit Gruppenschlüssel (eine Meldung je Gruppe)
alter table public.test_e22_log add column group_key text;
create or replace function e22_private.notify(text,uuid,uuid,text,uuid,text,jsonb,uuid[],boolean default false) returns void
language sql security definer as $$ insert into public.test_e22_log(event, payload, group_key) values ($1, $7, $6) $$;

insert into public.clubs values ('c0000000-0000-0000-0000-000000000050','Verein P'), ('c0000000-0000-0000-0000-000000000060','Verein Q');
insert into public.teams(id,name,club_id,active) values
  ('10000000-0000-0000-0000-0000000005f1','F1','c0000000-0000-0000-0000-000000000050',true),
  ('10000000-0000-0000-0000-0000000005f2','F2','c0000000-0000-0000-0000-000000000050',true),
  ('10000000-0000-0000-0000-0000000005e1','E1','c0000000-0000-0000-0000-000000000050',true),
  ('10000000-0000-0000-0000-0000000005e2','E2','c0000000-0000-0000-0000-000000000050',true),
  ('10000000-0000-0000-0000-0000000005a0','Alt','c0000000-0000-0000-0000-000000000050',false),
  ('10000000-0000-0000-0000-0000000005b0','Leer','c0000000-0000-0000-0000-000000000050',true),
  ('10000000-0000-0000-0000-0000000005c0','L','c0000000-0000-0000-0000-000000000050',true),
  ('10000000-0000-0000-0000-000000000601','Q1','c0000000-0000-0000-0000-000000000060',true),
  ('10000000-0000-0000-0000-000000000602','Q2','c0000000-0000-0000-0000-000000000060',true);
insert into auth.users(id) values
  ('00000000-0000-0000-0000-000000000501'),  -- Trainer F1
  ('00000000-0000-0000-0000-000000000502'),  -- Mannschaftsadmin Leer und L
  ('00000000-0000-0000-0000-000000000503'),  -- Vereinsadmin P
  ('00000000-0000-0000-0000-000000000504'),  -- Trainer E1
  ('00000000-0000-0000-0000-000000000509'),  -- Superadmin, Kontext Verein P
  ('00000000-0000-0000-0000-000000000603');  -- Vereinsadmin Q
insert into public.profiles(id,display_name) values ('00000000-0000-0000-0000-000000000503','Paula Planer');
insert into public.team_member_roles values
  ('10000000-0000-0000-0000-0000000005f1','00000000-0000-0000-0000-000000000501','trainer'),
  ('10000000-0000-0000-0000-0000000005b0','00000000-0000-0000-0000-000000000502','admin'),
  ('10000000-0000-0000-0000-0000000005c0','00000000-0000-0000-0000-000000000502','admin'),
  ('10000000-0000-0000-0000-0000000005e1','00000000-0000-0000-0000-000000000504','trainer');
insert into public.club_members values
  ('00000000-0000-0000-0000-000000000501','c0000000-0000-0000-0000-000000000050'), ('00000000-0000-0000-0000-000000000502','c0000000-0000-0000-0000-000000000050'),
  ('00000000-0000-0000-0000-000000000503','c0000000-0000-0000-0000-000000000050'), ('00000000-0000-0000-0000-000000000504','c0000000-0000-0000-0000-000000000050'),
  ('00000000-0000-0000-0000-000000000603','c0000000-0000-0000-0000-000000000060');
insert into public.club_member_roles values ('00000000-0000-0000-0000-000000000503','club_admin'), ('00000000-0000-0000-0000-000000000603','club_admin');
insert into public.global_user_roles values ('00000000-0000-0000-0000-000000000509','super_admin');
insert into public.user_club_context values ('00000000-0000-0000-0000-000000000509','c0000000-0000-0000-0000-000000000050');
insert into public.club_seasons(id,club_id,name,start_date,end_date) values
  ('70000000-0000-0000-0000-000000000501','c0000000-0000-0000-0000-000000000050','P alt',current_date-300,current_date-1),
  ('70000000-0000-0000-0000-000000000502','c0000000-0000-0000-0000-000000000050','P neu',current_date,current_date+300),
  ('70000000-0000-0000-0000-000000000503','c0000000-0000-0000-0000-000000000050','P fern',current_date+301,current_date+600),
  ('70000000-0000-0000-0000-000000000504','c0000000-0000-0000-0000-000000000050','P weit',current_date+601,current_date+900),
  ('70000000-0000-0000-0000-000000000601','c0000000-0000-0000-0000-000000000060','Q morgen',current_date+1,current_date+300);

-- Spieler: F1 = 01..06, F2 = 11..14, L = 21; Q1 = 61
insert into public.players(id,team_id,name,first_name,last_name,created_at)
  select ('20000000-0000-0000-0000-0000000005'||lpad(g::text,2,'0'))::uuid,
         case when g<10 then '10000000-0000-0000-0000-0000000005f1' when g<20 then '10000000-0000-0000-0000-0000000005f2' else '10000000-0000-0000-0000-0000000005c0' end::uuid,
         'S'||lpad(g::text,2,'0'),'S'||lpad(g::text,2,'0'),'Test',now()-interval '200 days'
    from unnest(array[1,2,3,4,5,6,11,12,13,14,21]) g;
insert into public.players(id,team_id,name,created_at) values
  ('20000000-0000-0000-0000-000000000601','10000000-0000-0000-0000-000000000601','Q-Spieler',now()-interval '200 days');
insert into public.trainings(id,team_id,training_date,name) values
  ('a0000000-0000-0000-0000-000000000501','10000000-0000-0000-0000-0000000005f1',current_date-20,'alt'),
  ('a0000000-0000-0000-0000-000000000502','10000000-0000-0000-0000-0000000005f1',current_date+5,'neu');
insert into public.matchdays(id,team_id,match_date,opponent,status) values
  ('b0000000-0000-0000-0000-000000000501','10000000-0000-0000-0000-0000000005f1',current_date-2,'G alt','planned');
insert into public.attendance select 'a0000000-0000-0000-0000-000000000501',id,true from public.players where team_id='10000000-0000-0000-0000-0000000005f1';
insert into public.training_responses values ('a0000000-0000-0000-0000-000000000502','20000000-0000-0000-0000-000000000501','yes');
