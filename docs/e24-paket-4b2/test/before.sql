\set ON_ERROR_STOP on
-- E24 Paket 4b-2: Testdaten vor der Migration (erfunden). Lena wechselt am 01.06.2026 von A nach B.
insert into auth.users(id) values ('00000000-0000-4000-8000-0000000000a1'), ('00000000-0000-4000-8000-0000000000a2');
insert into public.clubs(id, name) values ('00000000-0000-4000-8000-00000000c001', 'Verein Test');
insert into public.teams(id, name, club_id) values
  ('00000000-0000-4000-8000-00000000aaaa', 'A-Jugend', '00000000-0000-4000-8000-00000000c001'),
  ('00000000-0000-4000-8000-00000000bbbb', 'B-Jugend', '00000000-0000-4000-8000-00000000c001');
insert into public.team_member_roles(team_id, user_id, role) values
  ('00000000-0000-4000-8000-00000000aaaa', '00000000-0000-4000-8000-0000000000a1', 'admin');
-- Lena in A (nach dem Wechsel inaktiv, Zeitraum geschlossen) und in B (aktiv, Zeitraum offen).
insert into public.players(id, team_id, name, active, created_at, updated_at) values
  ('00000000-0000-4000-8000-0000000001a0', '00000000-0000-4000-8000-00000000aaaa', 'Lena Test', false, '2026-01-01T10:00:00Z', '2026-06-01T10:00:00Z'),
  ('00000000-0000-4000-8000-0000000001b0', '00000000-0000-4000-8000-00000000bbbb', 'Lena Test', true,  '2026-06-01T10:00:00Z', '2026-06-01T10:00:00Z');
update public.player_team_memberships set valid_to = '2026-06-01T10:00:00Z', end_reason = 'transfer_out'
 where player_id = '00000000-0000-4000-8000-0000000001a0';
update public.player_team_memberships set start_reason = 'transfer_in'
 where player_id = '00000000-0000-4000-8000-0000000001b0';
insert into public.player_team_transfers(id, batch_id, club_id, kind, from_player_id, from_team_id, from_team_name,
  to_player_id, to_team_id, to_team_name, player_name, transferred_at, transferred_by)
values ('00000000-0000-4000-8000-0000000007a1', '00000000-0000-4000-8000-0000000007b1', '00000000-0000-4000-8000-00000000c001',
  'transfer', '00000000-0000-4000-8000-0000000001a0', '00000000-0000-4000-8000-00000000aaaa', 'A-Jugend',
  '00000000-0000-4000-8000-0000000001b0', '00000000-0000-4000-8000-00000000bbbb', 'B-Jugend', 'Lena Test',
  '2026-06-01T10:00:00Z', '00000000-0000-4000-8000-0000000000a1');
