\set ON_ERROR_STOP on
-- Vor L1: Tim (..02) wechselt von A nach B. Der alte Eintrag ist danach inaktiv,
-- aber nicht ausgeschieden (D07 Zusatzregel 9) und darf keinen Startwert erhalten.
set role authenticated;
set request.jwt.claim.sub = '00000000-0000-0000-0000-0000000000ca'; -- Vereinsadmin Verein 1
select public.e24_transfer_players(array['20000000-0000-0000-0000-000000000002']::uuid[],'10000000-0000-0000-0000-00000000000b');
reset request.jwt.claim.sub;
reset role;
