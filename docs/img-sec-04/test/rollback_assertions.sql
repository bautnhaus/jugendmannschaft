\set ON_ERROR_STOP on
-- IMG-SEC-04: Prüfungen nach dem Rückweg (Ursprungsverhalten)
-- Jede Prüfung läuft als eigene Rolle in einer eigenen Transaktion und wird zurückgerollt.

-- P01: Trainer der Mannschaft A sieht das Foto aus A
begin;
set local request.jwt.claim.sub = '00000000-0000-4000-8000-000000000001';
set local role authenticated;
do $t$ begin
  if (select count(*) from storage.objects) <> 1 then raise exception 'P01 Trainer der Mannschaft A sieht das Foto aus A: erwartet 1 sichtbare Fotos, gefunden %', (select count(*) from storage.objects); end if;
end $t$;
rollback;
\echo OK P01 Trainer der Mannschaft A sieht das Foto aus A

-- P02: Vereinsadmin im Kontext A sieht kein Foto (Ursprungsverhalten)
begin;
set local request.jwt.claim.sub = '00000000-0000-4000-8000-000000000002';
set local role authenticated;
do $t$ begin
  if (select count(*) from storage.objects) <> 0 then raise exception 'P02 Vereinsadmin im Kontext A sieht kein Foto (Ursprungsverhalten): erwartet 0 sichtbare Fotos, gefunden %', (select count(*) from storage.objects); end if;
end $t$;
rollback;
\echo OK P02 Vereinsadmin im Kontext A sieht kein Foto (Ursprungsverhalten)

-- P03: Vereinsadmin ohne geöffnete Mannschaft sieht kein Foto
begin;
set local request.jwt.claim.sub = '00000000-0000-4000-8000-000000000003';
set local role authenticated;
do $t$ begin
  if (select count(*) from storage.objects) <> 0 then raise exception 'P03 Vereinsadmin ohne geöffnete Mannschaft sieht kein Foto: erwartet 0 sichtbare Fotos, gefunden %', (select count(*) from storage.objects); end if;
end $t$;
rollback;
\echo OK P03 Vereinsadmin ohne geöffnete Mannschaft sieht kein Foto

-- P04: Vereinsadmin eines fremden Vereins mit Kontext A sieht kein Foto
begin;
set local request.jwt.claim.sub = '00000000-0000-4000-8000-000000000004';
set local role authenticated;
do $t$ begin
  if (select count(*) from storage.objects) <> 0 then raise exception 'P04 Vereinsadmin eines fremden Vereins mit Kontext A sieht kein Foto: erwartet 0 sichtbare Fotos, gefunden %', (select count(*) from storage.objects); end if;
end $t$;
rollback;
\echo OK P04 Vereinsadmin eines fremden Vereins mit Kontext A sieht kein Foto

-- P05: Vereinsmitglied ohne Adminrolle mit Kontext A sieht kein Foto
begin;
set local request.jwt.claim.sub = '00000000-0000-4000-8000-000000000005';
set local role authenticated;
do $t$ begin
  if (select count(*) from storage.objects) <> 0 then raise exception 'P05 Vereinsmitglied ohne Adminrolle mit Kontext A sieht kein Foto: erwartet 0 sichtbare Fotos, gefunden %', (select count(*) from storage.objects); end if;
end $t$;
rollback;
\echo OK P05 Vereinsmitglied ohne Adminrolle mit Kontext A sieht kein Foto

-- P06: Superadmin im Kontext A sieht das Foto aus A
begin;
set local request.jwt.claim.sub = '00000000-0000-4000-8000-000000000006';
set local role authenticated;
do $t$ begin
  if (select count(*) from storage.objects) <> 1 then raise exception 'P06 Superadmin im Kontext A sieht das Foto aus A: erwartet 1 sichtbare Fotos, gefunden %', (select count(*) from storage.objects); end if;
end $t$;
rollback;
\echo OK P06 Superadmin im Kontext A sieht das Foto aus A

-- P07: Superadmin ohne Kontext sieht kein Foto
begin;
set local request.jwt.claim.sub = '00000000-0000-4000-8000-000000000007';
set local role authenticated;
do $t$ begin
  if (select count(*) from storage.objects) <> 0 then raise exception 'P07 Superadmin ohne Kontext sieht kein Foto: erwartet 0 sichtbare Fotos, gefunden %', (select count(*) from storage.objects); end if;
end $t$;
rollback;
\echo OK P07 Superadmin ohne Kontext sieht kein Foto

-- P08: Fremder Nutzer sieht kein Foto
begin;
set local request.jwt.claim.sub = '00000000-0000-4000-8000-000000000008';
set local role authenticated;
do $t$ begin
  if (select count(*) from storage.objects) <> 0 then raise exception 'P08 Fremder Nutzer sieht kein Foto: erwartet 0 sichtbare Fotos, gefunden %', (select count(*) from storage.objects); end if;
end $t$;
rollback;
\echo OK P08 Fremder Nutzer sieht kein Foto

-- P09: Nicht angemeldet sieht kein Foto
begin;
set local request.jwt.claim.sub = '';
set local role anon;
do $t$ begin
  if (select count(*) from storage.objects) <> 0 then raise exception 'P09 Nicht angemeldet sieht kein Foto: erwartet 0 sichtbare Fotos, gefunden %', (select count(*) from storage.objects); end if;
end $t$;
rollback;
\echo OK P09 Nicht angemeldet sieht kein Foto

-- P10: Vereinsadmin im Kontext A darf nicht hochladen (Ursprungsverhalten)
begin;
set local request.jwt.claim.sub = '00000000-0000-4000-8000-000000000002';
set local role authenticated;
do $t$ begin
  begin insert into storage.objects(bucket_id,name) values ('player-photos','a0000000-0000-4000-8000-00000000000a/aa000000-0000-4000-8000-0000000000a1/neu.jpg'); raise exception 'P10 Vereinsadmin im Kontext A darf nicht hochladen (Ursprungsverhalten): Hochladen wurde erlaubt'; exception when insufficient_privilege then null; end;
end $t$;
rollback;
\echo OK P10 Vereinsadmin im Kontext A darf nicht hochladen (Ursprungsverhalten)

-- P11: Vereinsadmin im Kontext A darf nicht in Mannschaft B hochladen
begin;
set local request.jwt.claim.sub = '00000000-0000-4000-8000-000000000002';
set local role authenticated;
do $t$ begin
  begin insert into storage.objects(bucket_id,name) values ('player-photos','b0000000-0000-4000-8000-00000000000b/bb000000-0000-4000-8000-0000000000b1/neu.jpg'); raise exception 'P11 Vereinsadmin im Kontext A darf nicht in Mannschaft B hochladen: Hochladen wurde erlaubt'; exception when insufficient_privilege then null; end;
end $t$;
rollback;
\echo OK P11 Vereinsadmin im Kontext A darf nicht in Mannschaft B hochladen

-- P12: Spieler aus B im Ordner von A wird abgelehnt
begin;
set local request.jwt.claim.sub = '00000000-0000-4000-8000-000000000002';
set local role authenticated;
do $t$ begin
  begin insert into storage.objects(bucket_id,name) values ('player-photos','a0000000-0000-4000-8000-00000000000a/bb000000-0000-4000-8000-0000000000b1/neu.jpg'); raise exception 'P12 Spieler aus B im Ordner von A wird abgelehnt: Hochladen wurde erlaubt'; exception when insufficient_privilege then null; end;
end $t$;
rollback;
\echo OK P12 Spieler aus B im Ordner von A wird abgelehnt

-- P13: Vereinsadmin ohne Kontext darf nicht hochladen
begin;
set local request.jwt.claim.sub = '00000000-0000-4000-8000-000000000003';
set local role authenticated;
do $t$ begin
  begin insert into storage.objects(bucket_id,name) values ('player-photos','a0000000-0000-4000-8000-00000000000a/aa000000-0000-4000-8000-0000000000a1/neu.jpg'); raise exception 'P13 Vereinsadmin ohne Kontext darf nicht hochladen: Hochladen wurde erlaubt'; exception when insufficient_privilege then null; end;
end $t$;
rollback;
\echo OK P13 Vereinsadmin ohne Kontext darf nicht hochladen

-- P14: Trainer A lädt weiterhin hoch
begin;
set local request.jwt.claim.sub = '00000000-0000-4000-8000-000000000001';
set local role authenticated;
do $t$ begin
  insert into storage.objects(bucket_id,name) values ('player-photos','a0000000-0000-4000-8000-00000000000a/aa000000-0000-4000-8000-0000000000a1/neu.jpg');
end $t$;
rollback;
\echo OK P14 Trainer A lädt weiterhin hoch

-- P15: Vereinsadmin im Kontext A darf nicht löschen (Ursprungsverhalten)
begin;
set local request.jwt.claim.sub = '00000000-0000-4000-8000-000000000002';
set local role authenticated;
do $t$ begin
  declare k int; begin delete from storage.objects where name like 'a0000000-0000-4000-8000-00000000000a/%'; get diagnostics k = row_count; if k <> 0 then raise exception 'P15 Vereinsadmin im Kontext A darf nicht löschen (Ursprungsverhalten): erwartet 0 gelöschte Fotos, gelöscht %', k; end if; end;
end $t$;
rollback;
\echo OK P15 Vereinsadmin im Kontext A darf nicht löschen (Ursprungsverhalten)

-- P16: Vereinsadmin eines fremden Vereins löscht nichts
begin;
set local request.jwt.claim.sub = '00000000-0000-4000-8000-000000000004';
set local role authenticated;
do $t$ begin
  declare k int; begin delete from storage.objects where name like 'a0000000-0000-4000-8000-00000000000a/%'; get diagnostics k = row_count; if k <> 0 then raise exception 'P16 Vereinsadmin eines fremden Vereins löscht nichts: erwartet 0 gelöschte Fotos, gelöscht %', k; end if; end;
end $t$;
rollback;
\echo OK P16 Vereinsadmin eines fremden Vereins löscht nichts

-- P17: Policies und Rechte unverändert
do $t$ begin
  if (select count(*) from pg_policies where schemaname='storage' and tablename='objects' and policyname like 'player_photos%' and coalesce(qual,'')||coalesce(with_check,'') like '%private.can_manage_player_photo%') <> 4 then raise exception 'P17 vier Foto-Policies erwartet'; end if;
  if not has_function_privilege('authenticated','private.can_manage_player_photo(uuid,uuid)','execute') or has_function_privilege('anon','private.can_manage_player_photo(uuid,uuid)','execute') then raise exception 'P17 Rechte der Funktion verändert'; end if;
  if md5(pg_get_functiondef('public.is_team_member(uuid)'::regprocedure)) <> '001e90618ca78e6ac284d3af65378e6a' or md5(pg_get_functiondef('public.has_selected_team_context(uuid)'::regprocedure)) <> '9670d25a485306a8a79dcb1800a020a0' then raise exception 'P17 Hilfsfunktionen verändert'; end if;
  if (select count(*) from storage.objects) <> 3 then raise exception 'P17 Testdateien verändert'; end if;
end $t$;
\echo OK P17 Policies, Rechte, Hilfsfunktionen und Dateien unverändert
