-- E21 / D07 – Paket L0: nur lesende Zählung (keine Änderung)
-- Zweck: Grundlage für die Löschfristen-Pakete L1–L7. Liefert ausschließlich
--        Anzahlen und Datumsgrenzen, keine Namen, E-Mail-Adressen oder Inhalte.
-- Zielumgebung: zuerst Supabase DEV (pzazqvvoruqnqhcorbwx), PROD nur nach eigener Freigabe.
-- Enthält nur SELECT. Kein INSERT/UPDATE/DELETE, keine Schemaänderung.
select * from (
  -- Saisons
  select 1 as nr, 'seasons' as bereich, 'gesamt' as kennzahl, count(*)::bigint as anzahl from public.seasons
  union all select 2, 'seasons', 'ohne end_date', count(*) from public.seasons where end_date is null
  union all select 3, 'seasons', 'Saisonende älter als 2 Jahre', count(*) from public.seasons where end_date < current_date - interval '2 years'
  union all select 4, 'seasons', 'Saisonende älter als 3 Jahre', count(*) from public.seasons where end_date < current_date - interval '3 years'
  -- Trainings
  union all select 10, 'trainings', 'gesamt', count(*) from public.trainings
  union all select 11, 'trainings', 'ohne Saison (season_id NULL)', count(*) from public.trainings where season_id is null
  union all select 12, 'trainings', 'Saison ohne end_date', count(*) from public.trainings t join public.seasons s on s.id = t.season_id where s.end_date is null
  union all select 13, 'trainings', 'Datum außerhalb der zugeordneten Saison', count(*) from public.trainings t join public.seasons s on s.id = t.season_id where t.training_date < s.start_date or t.training_date > s.end_date
  union all select 14, 'trainings', 'fällig nach D07 (Saisonende > 2 Jahre)', count(*) from public.trainings t join public.seasons s on s.id = t.season_id where s.end_date < current_date - interval '2 years'
  -- Spieltage
  union all select 20, 'matchdays', 'gesamt', count(*) from public.matchdays
  union all select 21, 'matchdays', 'ohne Saison (season_id NULL)', count(*) from public.matchdays where season_id is null
  union all select 22, 'matchdays', 'Datum außerhalb der zugeordneten Saison', count(*) from public.matchdays m join public.seasons s on s.id = m.season_id where m.match_date < s.start_date or m.match_date > s.end_date
  union all select 23, 'matchdays', 'fällig nach D07 (Saisonende > 3 Jahre)', count(*) from public.matchdays m join public.seasons s on s.id = m.season_id where s.end_date < current_date - interval '3 years'
  -- Spieler
  union all select 30, 'players', 'gesamt', count(*) from public.players
  union all select 31, 'players', 'inaktiv', count(*) from public.players where active is false
  union all select 32, 'players', 'mit Notiz', count(*) from public.players where coalesce(btrim(notes), '') <> ''
  union all select 33, 'players', 'mit Foto (photo_path)', count(*) from public.players where photo_path is not null
  union all select 34, 'players', 'mit Altfoto (photo_data)', count(*) from public.players where photo_data is not null
  union all select 35, 'players', 'inaktiv mit Foto oder Notiz', count(*) from public.players where active is false and (photo_path is not null or photo_data is not null or coalesce(btrim(notes), '') <> '')
  union all select 36, 'player_team_memberships', 'offen', count(*) from public.player_team_memberships where valid_to is null
  union all select 37, 'player_team_memberships', 'beendet durch Wechsel', count(*) from public.player_team_memberships where end_reason = 'transfer_out'
  -- Konten und Einladungen
  union all select 40, 'auth.users', 'gesamt', count(*) from auth.users
  union all select 41, 'auth.users', 'eingeladen, nie bestätigt', count(*) from auth.users where invited_at is not null and email_confirmed_at is null
  union all select 42, 'auth.users', 'eingeladen, nie bestätigt, älter als 90 Tage', count(*) from auth.users where invited_at is not null and email_confirmed_at is null and invited_at < now() - interval '90 days'
  union all select 43, 'auth.users', 'ohne jede Vereins-, Mannschafts- oder globale Rolle', count(*) from auth.users u
      where not exists (select 1 from public.club_members c where c.user_id = u.id)
        and not exists (select 1 from public.team_member_roles r where r.user_id = u.id)
        and not exists (select 1 from public.global_user_roles g where g.user_id = u.id)
  union all select 44, 'profiles', 'mit Profilbild', count(*) from public.profiles where avatar_url is not null
  -- Protokolle
  union all select 50, 'ap_br02_private.restore_attempts', 'gesamt', count(*) from ap_br02_private.restore_attempts
  union all select 51, 'ap_br02_private.restore_receipts', 'gesamt', count(*) from ap_br02_private.restore_receipts
  union all select 52, 'e22_private.purge_runs', 'gesamt', count(*) from e22_private.purge_runs
  union all select 53, 'public.user_notifications', 'gesamt', count(*) from public.user_notifications
  -- Dateien je Bucket (prüft auch: liegen irgendwo Exportdateien?)
  union all select 60 + row_number() over (order by bucket_id), 'storage.objects', 'Bucket ' || bucket_id, cnt
    from (select bucket_id, count(*)::bigint as cnt from storage.objects group by bucket_id) b
) z
order by nr;
