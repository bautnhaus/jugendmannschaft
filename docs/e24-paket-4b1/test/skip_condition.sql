\set ON_ERROR_STOP on
-- E24 Paket 4b-1: Die Vorschau (JS e24EventAtMs/transferredOutBefore) und die Datenbank müssen denselben
-- Zeitpunkt und dieselbe Bedingung verwenden. Gleiche Fälle wie restore-e24-transfer-skip_test.ts.
do $t$
declare
  lena uuid := 'e24b0000-0000-4000-8000-0000000000e1';
  a uuid := 'e24b0000-0000-4000-8000-0000000000a1';
  v boolean;
begin
  if public.e24_event_at('2026-07-01','18:00') <> '2026-07-01T16:00:00Z'::timestamptz
     or public.e24_event_at('2026-12-01','18:00') <> '2026-12-01T17:00:00Z'::timestamptz
     or public.e24_event_at('2026-12-01',null) <> '2026-11-30T23:00:00Z'::timestamptz
     or public.e24_event_at('2026-03-29','03:30') <> '2026-03-29T01:30:00Z'::timestamptz then
    raise exception 'S1 Zeitpunkte weichen von der Vorschau ab';
  end if;
  insert into public.player_team_memberships values
    ('e24b0000-0000-4000-8000-00000000f001', lena, a, '2026-11-01T10:00:00Z', '2026-12-05T11:00:00Z', 'initial', 'transfer_out');
  -- Bedingung wörtlich wie im skip-Zweig der Apply-Funktion
  select exists (select 1 from public.player_team_memberships m
                  where m.player_id = lena and m.team_id = a and m.end_reason = 'transfer_out'
                    and m.valid_to <= public.e24_event_at('2026-12-10','17:30'))
     and not exists (select 1 from public.player_team_memberships m
                      where m.player_id = lena and m.team_id = a
                        and m.valid_from <= public.e24_event_at('2026-12-10','17:30')
                        and (m.valid_to is null or public.e24_event_at('2026-12-10','17:30') < m.valid_to)) into v;
  if not v then raise exception 'S2 Termin nach dem Wechsel nicht erkannt'; end if;
  select exists (select 1 from public.player_team_memberships m
                  where m.player_id = lena and m.team_id = a and m.end_reason = 'transfer_out'
                    and m.valid_to <= public.e24_event_at('2026-12-01','17:30')) into v;
  if v then raise exception 'S3 Termin vor dem Wechsel fälschlich erkannt'; end if;
  delete from public.player_team_memberships;
end $t$;
\echo OK Zeitpunkt und Bedingung stimmen mit der Vorschau überein
