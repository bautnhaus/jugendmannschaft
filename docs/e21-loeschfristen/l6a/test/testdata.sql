\set ON_ERROR_STOP on
-- E21 L6a: Testdaten relativ zu heute (nach L1/L2, vor L6a). Mannschaft A = 10..0a, B = 10..0b (B gesperrt).
-- Aus der E24-Fixture: Lena (20..01, aktiv, Notiz + photo_data, Fristdaten = heute), Mia (20..03, inaktiv seit heute).
insert into public.players(id, team_id, name, active, notes, photo_path, photo_data) values
  ('20000000-0000-0000-0000-0000000006a1','10000000-0000-0000-0000-00000000000a','N1 inaktiv 40T, Notiz+Foto', false, 'Notiz N1', '10000000-0000-0000-0000-00000000000a/20000000-0000-0000-0000-0000000006a1/f.jpg', null),
  ('20000000-0000-0000-0000-0000000006a2','10000000-0000-0000-0000-00000000000a','N2 aktiv, Notiz 13 Monate', true, 'Notiz N2', null, null),
  ('20000000-0000-0000-0000-0000000006a3','10000000-0000-0000-0000-00000000000a','N3 aktiv, Notiz 11 Monate', true, 'Notiz N3', null, null),
  ('20000000-0000-0000-0000-0000000006a4','10000000-0000-0000-0000-00000000000a','N4 inaktiv 29T, Notiz+Foto', false, 'Notiz N4', '10000000-0000-0000-0000-00000000000a/20000000-0000-0000-0000-0000000006a4/f.jpg', null),
  ('20000000-0000-0000-0000-0000000006a5','10000000-0000-0000-0000-00000000000a','N5 inaktiv 40T, gesperrt', false, 'Notiz N5', '10000000-0000-0000-0000-00000000000a/20000000-0000-0000-0000-0000000006a5/f.jpg', null),
  ('20000000-0000-0000-0000-0000000006a6','10000000-0000-0000-0000-00000000000a','N6 inaktiv 40T, Notiz nur Leerzeichen', false, '   ', null, null),
  ('20000000-0000-0000-0000-0000000006a7','10000000-0000-0000-0000-00000000000a','N7 inaktiv 40T, eingebettetes Foto', false, null, null, 'data:image/png;base64,TEST'),
  ('20000000-0000-0000-0000-0000000006a8','10000000-0000-0000-0000-00000000000a','N8 aktiv mit Foto', true, null, '10000000-0000-0000-0000-00000000000a/20000000-0000-0000-0000-0000000006a8/f.jpg', null),
  ('20000000-0000-0000-0000-0000000006a9','10000000-0000-0000-0000-00000000000a','N9 inaktiv 40T, Foto (Pfad ändert sich)', false, null, '10000000-0000-0000-0000-00000000000a/20000000-0000-0000-0000-0000000006a9/f.jpg', null),
  ('20000000-0000-0000-0000-0000000006b1','10000000-0000-0000-0000-00000000000b','B1 Mannschaft gesperrt, inaktiv 40T', false, 'Notiz B1', '10000000-0000-0000-0000-00000000000b/20000000-0000-0000-0000-0000000006b1/f.jpg', null);
update e21_private.player_retention set deactivated_at = now() - interval '40 days', notes_updated_at = now() - interval '40 days'
 where player_id in ('20000000-0000-0000-0000-0000000006a1','20000000-0000-0000-0000-0000000006a5','20000000-0000-0000-0000-0000000006a6',
                     '20000000-0000-0000-0000-0000000006a7','20000000-0000-0000-0000-0000000006a9','20000000-0000-0000-0000-0000000006b1');
update e21_private.player_retention set notes_updated_at = now() - interval '13 months' where player_id = '20000000-0000-0000-0000-0000000006a2';
update e21_private.player_retention set notes_updated_at = now() - interval '11 months' where player_id = '20000000-0000-0000-0000-0000000006a3';
update e21_private.player_retention set deactivated_at = now() - interval '29 days', notes_updated_at = now() - interval '29 days' where player_id = '20000000-0000-0000-0000-0000000006a4';
insert into e21_private.legal_holds(scope_type, scope_id, reason) values
  ('player', '20000000-0000-0000-0000-0000000006a5', 'Test Spieler'),
  ('team',   '10000000-0000-0000-0000-00000000000b', 'Test Mannschaft');
-- Änderungsdatum der Spieler zurückstellen (zeigt später, dass das Leeren es neu setzt)
alter table public.players disable trigger players_updated_at;
update public.players set updated_at = now() - interval '50 days' where id::text like '20000000-0000-0000-0000-0000000006%';
alter table public.players enable trigger players_updated_at;
-- Dateien im Speicher
insert into storage.objects(bucket_id, name, created_at) values
  ('player-photos', '10000000-0000-0000-0000-00000000000a/20000000-0000-0000-0000-0000000006a1/f.jpg', now() - interval '200 days'),
  ('player-photos', '10000000-0000-0000-0000-00000000000a/20000000-0000-0000-0000-0000000006a4/f.jpg', now() - interval '200 days'),
  ('player-photos', '10000000-0000-0000-0000-00000000000a/20000000-0000-0000-0000-0000000006a5/f.jpg', now() - interval '200 days'),
  ('player-photos', '10000000-0000-0000-0000-00000000000a/20000000-0000-0000-0000-0000000006a8/f.jpg', now() - interval '200 days'),
  ('player-photos', '10000000-0000-0000-0000-00000000000a/20000000-0000-0000-0000-0000000006a9/f.jpg', now() - interval '200 days'),
  ('player-photos', '10000000-0000-0000-0000-00000000000b/20000000-0000-0000-0000-0000000006b1/f.jpg', now() - interval '200 days'),
  ('player-photos', '10000000-0000-0000-0000-00000000000a/20000000-0000-0000-0000-000000000099/alt.jpg', now() - interval '40 days'),  -- verwaist, fällig
  ('player-photos', '10000000-0000-0000-0000-00000000000a/20000000-0000-0000-0000-000000000098/neu.jpg', now() - interval '5 days'),   -- verwaist, zu jung
  ('player-photos', '10000000-0000-0000-0000-00000000000b/20000000-0000-0000-0000-000000000097/alt.jpg', now() - interval '40 days'),  -- verwaist, Mannschaft gesperrt
  ('player-photos', '10000000-0000-0000-0000-00000000000a/20000000-0000-0000-0000-0000000006a5/alt.jpg', now() - interval '40 days'),  -- verwaist, Spieler gesperrt
  ('profile-avatars', 'x/alt.jpg', now() - interval '400 days');                                                                       -- anderer Speicher (L7)
