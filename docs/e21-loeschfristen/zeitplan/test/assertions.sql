\set ON_ERROR_STOP on
-- E21 Wochenprüfung: Prüfungen. Ausgangsstand: L1–L7 ohne Testdaten (nichts fällig, nichts unklar).
create temp table _zaehl as
  select (select count(*) from auth.users) as konten, (select count(*) from e21_private.retention_runs) as laeufe;

do $t$
declare r jsonb; n bigint;
begin
  -- 1. Leerer Stand: nichts fällig, nichts unklar
  r := public.e21_weekly_check();
  if r <> '{"faellig": false, "unklar": false}'::jsonb then raise exception 'T1 leer: %', r; end if;
  select count(*) - (select laeufe from _zaehl) into n from e21_private.retention_runs;
  if n <> 6 then raise exception 'T1 Protokollzeilen % statt 6 (5 Trockenläufe + Wochenprüfung)', n; end if;
  if (select counts from e21_private.retention_runs order by id desc limit 1)
     <> '{"paket": "Wochenpruefung", "faellig": false, "unklar": false}'::jsonb then
    raise exception 'T1 Zeile Wochenprüfung falsch';
  end if;
  if exists (select 1 from e21_private.retention_runs where mode <> 'dry_run') then raise exception 'T1 live-Zeile'; end if;
  raise notice 'OK T1 leerer Stand: nicht fällig, nicht unklar, 6 Protokollzeilen, nur dry_run';

  -- 2. Nur unklar: Konto bestätigt, ohne Berechtigung und ohne Fristdatum (L7-F1)
  insert into auth.users(id, invited_at, email_confirmed_at, last_sign_in_at)
  values ('00000000-0000-0000-0000-000000000801', null, now() - interval '100 days', null);
  r := public.e21_weekly_check();
  if r <> '{"faellig": false, "unklar": true}'::jsonb then raise exception 'T2 unklar: %', r; end if;
  raise notice 'OK T2 nur unklar';

  -- 3. Fällig: Konto seit 31 Tagen ohne Berechtigung (L7) und Einladung älter als 90 Tage (L4)
  insert into auth.users(id, invited_at, email_confirmed_at, last_sign_in_at) values
    ('00000000-0000-0000-0000-000000000802', now() - interval '200 days', now() - interval '199 days', null),
    ('00000000-0000-0000-0000-000000000803', now() - interval '100 days', null, null);
  insert into e21_private.account_access_end(user_id, access_ended_at)
  values ('00000000-0000-0000-0000-000000000802', now() - interval '31 days');
  r := public.e21_weekly_check();
  if r <> '{"faellig": true, "unklar": true}'::jsonb then raise exception 'T3 fällig: %', r; end if;
  raise notice 'OK T3 fällig und unklar';

  -- 4. Nichts gelöscht, nichts geändert außer Protokollzeilen
  if (select count(*) from auth.users) <> (select konten from _zaehl) + 3 then raise exception 'T4 Konten verändert'; end if;
  if not exists (select 1 from e21_private.account_access_end where user_id = '00000000-0000-0000-0000-000000000802') then
    raise exception 'T4 Fristdatum verändert';
  end if;
  raise notice 'OK T4 nichts gelöscht';

  -- 5. Nur fällig: unklares Konto gesperrt (Sperre zählt nicht als unklar)
  insert into e21_private.legal_holds(scope_type, scope_id, reason) values ('user', '00000000-0000-0000-0000-000000000801', 'Test');
  r := public.e21_weekly_check();
  if r <> '{"faellig": true, "unklar": false}'::jsonb then raise exception 'T5 nur fällig: %', r; end if;
  raise notice 'OK T5 nur fällig (Sperre zählt nicht)';
end
$t$;

-- 6. Rechte
do $t$
begin
  if has_function_privilege('authenticated', 'public.e21_weekly_check()', 'execute')
     or has_function_privilege('anon', 'public.e21_weekly_check()', 'execute') then
    raise exception 'T6 authenticated/anon dürfen aufrufen';
  end if;
  if not has_function_privilege('service_role', 'public.e21_weekly_check()', 'execute') then
    raise exception 'T6 service_role darf nicht aufrufen';
  end if;
  raise notice 'OK T6 nur service_role darf aufrufen';
end
$t$;

set role authenticated;
do $t$
begin
  perform public.e21_weekly_check();
  raise exception 'T7 authenticated konnte aufrufen';
exception when insufficient_privilege then
  raise notice 'OK T7 Aufruf als authenticated verweigert';
end
$t$;
reset role;

-- Testdaten wieder entfernen
delete from e21_private.legal_holds where scope_id = '00000000-0000-0000-0000-000000000801';
delete from auth.users where id in ('00000000-0000-0000-0000-000000000801', '00000000-0000-0000-0000-000000000802',
                                    '00000000-0000-0000-0000-000000000803');
