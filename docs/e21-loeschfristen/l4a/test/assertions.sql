\set ON_ERROR_STOP on
-- E21 L4a: Schutz bleibt nach dem Umbau wirksam (nach den L4-Prüfungen ausgeführt)
\o /dev/null
create or replace function pg_temp.check(cond boolean, msg text) returns void language plpgsql as $$
begin if cond is not true then raise exception 'FEHLER: %', msg; end if; raise notice 'OK: %', msg; end $$;
create or replace function pg_temp.fails(sql text, pattern text) returns boolean language plpgsql as $$
begin execute sql; return false; exception when others then return sqlerrm ~ pattern; end $$;

select pg_temp.check((select count(*) from pg_trigger where not tgisinternal and tgname like '%audit_no_update_delete'
  and tgrelid::regclass::text in ('team_season_closure_audit','matchday_early_suspension_reset_audit','matchday_nomination_reminder_audit')
  and tgtype & 1 = 1 and tgtype & 2 = 2 and tgtype & (8|16) = (8|16) and tgtype & 32 = 0) = 3, 'Drei Trigger je Zeile für Ändern/Löschen');
select pg_temp.check((select count(*) from pg_trigger where not tgisinternal and tgname like '%audit_no_truncate'
  and tgrelid::regclass::text in ('team_season_closure_audit','matchday_early_suspension_reset_audit','matchday_nomination_reminder_audit')
  and tgtype & 1 = 0 and tgtype & 32 = 32 and tgtype & (8|16) = 0) = 3, 'Drei Trigger je Anweisung nur für Leeren');
select pg_temp.check(not exists (select 1 from pg_trigger where tgname like '%audit_no_mutation'
  and tgrelid::regclass::text in ('team_season_closure_audit','matchday_early_suspension_reset_audit','matchday_nomination_reminder_audit')), 'Alte Trigger entfernt');

-- Einträge mit Verweis auf ein bestehendes Konto (a1)
insert into public.team_season_closure_audit(team_id, closed_by) values ('10000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0000-0000000000a1');
insert into public.matchday_early_suspension_reset_audit(reset_id, action, changed_by) values (gen_random_uuid(), 'created', '00000000-0000-0000-0000-0000000000a1');
select pg_temp.check(pg_temp.fails('update public.team_season_closure_audit set closed_at = now()', 'append-only'), 'Saisonabschluss: Ändern verboten');
select pg_temp.check(pg_temp.fails('delete from public.team_season_closure_audit', 'append-only'), 'Saisonabschluss: Löschen verboten');
select pg_temp.check(pg_temp.fails('update public.matchday_early_suspension_reset_audit set action = ''applied''', 'append-only'), 'Rücksetzung: Ändern verboten');
select pg_temp.check(pg_temp.fails('delete from public.matchday_early_suspension_reset_audit', 'append-only'), 'Rücksetzung: Löschen verboten');
select pg_temp.check(pg_temp.fails('truncate public.team_season_closure_audit', 'append-only'), 'Saisonabschluss: Leeren verboten');
select pg_temp.check(pg_temp.fails('truncate public.matchday_early_suspension_reset_audit', 'append-only'), 'Rücksetzung: Leeren verboten');
select pg_temp.check(pg_temp.fails('truncate public.matchday_nomination_reminder_audit cascade', 'append-only'), 'Vormerkung: Leeren verboten');
-- Konto mit Eintrag im Protokoll bleibt unlöschbar (Verweis würde geändert)
select pg_temp.check(pg_temp.fails('delete from auth.users where id = ''00000000-0000-0000-0000-0000000000a1''', 'append-only|violates'), 'Konto mit Protokolleintrag bleibt unlöschbar');
select pg_temp.check(exists (select 1 from public.team_season_closure_audit where closed_by = '00000000-0000-0000-0000-0000000000a1'), 'Protokolleintrag unverändert');
-- Konto ohne Spuren lässt sich löschen
insert into auth.users(id) values ('00000000-0000-0000-0000-0000000004f0');
delete from auth.users where id = '00000000-0000-0000-0000-0000000004f0';
select pg_temp.check(not exists (select 1 from auth.users where id = '00000000-0000-0000-0000-0000000004f0'), 'Konto ohne Spuren lässt sich löschen');
