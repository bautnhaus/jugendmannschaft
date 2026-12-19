-- Lokale Prüfungen für DB-MIG-2026-E06-TF1. Jede Prüfung meldet OK oder bricht ab.
\set ON_ERROR_STOP on
create or replace function pg_temp.expect_fail(sql text, label text) returns void language plpgsql as $$
begin begin execute sql; exception when others then raise notice 'OK  % (abgelehnt: %)', label, sqlerrm; return; end;
raise exception 'FEHLER % wurde NICHT abgelehnt', label; end $$;
grant execute on function pg_temp.expect_fail(text,text) to authenticated;

set role authenticated;
-- Trainer A (Mitglied Mannschaft A)
select set_config('test.uid','00000000-0000-0000-0000-000000000001',false), set_config('test.ctx','',false);
insert into public.team_formation_modes(training_id,mode) values ('00000000-0000-0000-0000-00000000a001','by_strength');
\echo OK  1 Trainer A speichert „Nach Stärke“ für Training A
insert into public.team_formation_modes(matchday_id,mode) values ('00000000-0000-0000-0000-00000000a101','by_strength');
\echo OK  2 Trainer A speichert für Spieltag A
insert into public.team_formation_modes(training_id,mode) values ('00000000-0000-0000-0000-00000000a001','balanced')
  on conflict (training_id) do update set mode=excluded.mode, updated_at=now();
select case when (select mode from public.team_formation_modes where training_id='00000000-0000-0000-0000-00000000a001')='balanced' then 'OK  3 Upsert ersetzt die Einteilungsart (Teams neu bilden)' else 'FEHLER 3' end;
select pg_temp.expect_fail($q$insert into public.team_formation_modes(training_id,mode) values ('00000000-0000-0000-0000-00000000b001','by_strength')$q$,'4 Trainer A schreibt in fremde Mannschaft B');
select pg_temp.expect_fail($q$insert into public.team_formation_modes(training_id,mode) values ('00000000-0000-0000-0000-00000000a001','stark')$q$,'5 unbekannter Wert');
select pg_temp.expect_fail($q$insert into public.team_formation_modes(training_id,matchday_id,mode) values ('00000000-0000-0000-0000-00000000a001','00000000-0000-0000-0000-00000000a101','balanced')$q$,'6 Training und Spieltag zugleich');
select pg_temp.expect_fail($q$insert into public.team_formation_modes(mode) values ('balanced')$q$,'7 weder Training noch Spieltag');
-- Trainer B sieht nichts von Mannschaft A
select set_config('test.uid','00000000-0000-0000-0000-000000000002',false);
select case when count(*)=0 then 'OK  8 Trainer B sieht keine Zeilen von Mannschaft A' else 'FEHLER 8' end from public.team_formation_modes;
update public.team_formation_modes set mode='by_strength';
delete from public.team_formation_modes;
-- Superadmin im Kontext A
select set_config('test.uid','00000000-0000-0000-0000-000000000009',false), set_config('test.ctx','00000000-0000-0000-0000-0000000000a1',false);
select case when count(*)=2 then 'OK  9 Fremde Änderung/Löschung ohne Wirkung; Superadmin im Kontext A sieht 2 Zeilen' else 'FEHLER 9 '||count(*) end from public.team_formation_modes;
update public.team_formation_modes set mode='by_strength' where training_id='00000000-0000-0000-0000-00000000a001';
select case when (select mode from public.team_formation_modes where training_id='00000000-0000-0000-0000-00000000a001')='by_strength' then 'OK 10 Superadmin im Kontext darf ändern' else 'FEHLER 10' end;
-- Kein Login
reset role; set role anon;
select pg_temp.expect_fail($q$select * from public.team_formation_modes$q$,'11 nicht angemeldet: kein Zugriff');
reset role;
-- Löschen eines Trainings nimmt die Zeile mit
delete from public.trainings where id='00000000-0000-0000-0000-00000000a001';
select case when count(*)=1 then 'OK 12 Training gelöscht: Zeile automatisch entfernt' else 'FEHLER 12' end from public.team_formation_modes;
