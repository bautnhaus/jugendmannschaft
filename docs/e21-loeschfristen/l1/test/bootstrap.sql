\set ON_ERROR_STOP on
-- E21 L1: Ergänzungen zur E24-Testumgebung (docs/e24-paket-2a/test/bootstrap.sql + 1a + 2a).
-- In DEV/PROD vorhanden, in der E24-Fixture nicht: public.team_members.
create table public.team_members(team_id uuid, user_id uuid, role text);
insert into public.team_members values
  ('10000000-0000-0000-0000-00000000000a','00000000-0000-0000-0000-0000000000a1','admin'),
  ('10000000-0000-0000-0000-00000000000b','00000000-0000-0000-0000-0000000000b1','admin');
-- dd: Konto ohne jede Berechtigung (Startwert erwartet)
-- ee: Trainer in A und B (zwei Berechtigungen)
insert into auth.users values ('00000000-0000-0000-0000-0000000000dd'),('00000000-0000-0000-0000-0000000000ee');
insert into public.team_member_roles values
  ('10000000-0000-0000-0000-00000000000a','00000000-0000-0000-0000-0000000000ee','trainer'),
  ('10000000-0000-0000-0000-00000000000b','00000000-0000-0000-0000-0000000000ee','trainer');
