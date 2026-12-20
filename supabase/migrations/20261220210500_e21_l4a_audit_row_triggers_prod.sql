-- PROD-Fassung von 20261220210000_e21_l4a_audit_row_triggers_dev.sql (Ziel: Supabase PROD qdugtpzgefpswnnqbusd).
-- Rumpf ab Zeile 3 identisch mit der DEV-Datei (siehe docs/prod-release/E21_L4_PROD_RELEASE_PLAN_2026-12-20.md).
-- E21 / D07 – Paket L4a: Schreibschutz dreier Protokolle je Zeile statt je Anweisung (ENTWURF)
-- Anlass: DB-DEV-2026-12-20-06 / DB-READ-2026-12-20-09. Der Schutz je Anweisung bricht jede
-- Kontolöschung ab, weil die Datenbank beim Löschen eines Kontos Verweise wie „abgeschlossen von“
-- per UPDATE leert – auch wenn keine Zeile betroffen ist.
--
-- Neu wie bei training_suspension_audit / training_behavior_event_audit / player_team_transfers:
--   BEFORE UPDATE OR DELETE  FOR EACH ROW       -> jede echte Änderung bleibt verboten
--   BEFORE TRUNCATE          FOR EACH STATEMENT -> „alles leeren“ bleibt verboten
-- Die Schutzfunktionen bleiben unverändert. Ändert keine Daten.

begin;

-- 0. Vorprüfung: genau der in DEV gelesene Zustand (je Anweisung, delete/update/truncate)
do $pre$
declare
  r record;
begin
  for r in select * from (values
      ('public.team_season_closure_audit',             'team_season_closure_audit_no_mutation',             'e05_reject_season_closure_audit_mutation'),
      ('public.matchday_early_suspension_reset_audit', 'matchday_early_suspension_reset_audit_no_mutation', 'e05_reject_early_reset_audit_mutation'),
      ('public.matchday_nomination_reminder_audit',    'matchday_nomination_reminder_audit_no_mutation',    'epic23_reject_nomination_reminder_audit_mutation')
    ) v(tab, trg, fn)
  loop
    if to_regclass(r.tab) is null then
      raise exception 'E21 L4a Vorprüfung: Tabelle % fehlt', r.tab;
    end if;
    if not exists (select 1 from pg_trigger t join pg_proc p on p.oid = t.tgfoid
                    where t.tgrelid = r.tab::regclass and t.tgname = r.trg and not t.tgisinternal
                      and p.proname = r.fn
                      and t.tgtype & 1 = 0                -- je Anweisung
                      and t.tgtype & 2 = 2                -- BEFORE
                      and t.tgtype & (8 | 16 | 32) = (8 | 16 | 32)) then  -- delete, update, truncate
      raise exception 'E21 L4a Vorprüfung: Trigger % auf % nicht im erwarteten Zustand (schon ausgeführt?)', r.trg, r.tab;
    end if;
  end loop;
end
$pre$;

-- 1. Saisonabschluss-Protokoll
drop trigger team_season_closure_audit_no_mutation on public.team_season_closure_audit;
create trigger team_season_closure_audit_no_update_delete
  before update or delete on public.team_season_closure_audit
  for each row execute function public.e05_reject_season_closure_audit_mutation();
create trigger team_season_closure_audit_no_truncate
  before truncate on public.team_season_closure_audit
  for each statement execute function public.e05_reject_season_closure_audit_mutation();

-- 2. Protokoll vorzeitige Sperr-Rücksetzungen
drop trigger matchday_early_suspension_reset_audit_no_mutation on public.matchday_early_suspension_reset_audit;
create trigger matchday_early_suspension_reset_audit_no_update_delete
  before update or delete on public.matchday_early_suspension_reset_audit
  for each row execute function public.e05_reject_early_reset_audit_mutation();
create trigger matchday_early_suspension_reset_audit_no_truncate
  before truncate on public.matchday_early_suspension_reset_audit
  for each statement execute function public.e05_reject_early_reset_audit_mutation();

-- 3. Protokoll Nominierungs-Vormerkungen
drop trigger matchday_nomination_reminder_audit_no_mutation on public.matchday_nomination_reminder_audit;
create trigger matchday_nomination_reminder_audit_no_update_delete
  before update or delete on public.matchday_nomination_reminder_audit
  for each row execute function public.epic23_reject_nomination_reminder_audit_mutation();
create trigger matchday_nomination_reminder_audit_no_truncate
  before truncate on public.matchday_nomination_reminder_audit
  for each statement execute function public.epic23_reject_nomination_reminder_audit_mutation();

commit;
