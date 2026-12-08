-- Erweiterung für Restore V2 Schritt 4 (nur lokaler Test). Tabellen und Trigger-Funktionen
-- von matchday_players wörtlich aus der DEV-Schema-Lesung vom 08.12.2026 (nur Struktur).
CREATE FUNCTION auth.uid() RETURNS uuid LANGUAGE sql STABLE AS $$
  SELECT coalesce(nullif(current_setting('request.jwt.claim.sub', true), ''),
                  (nullif(current_setting('request.jwt.claims', true), '')::jsonb ->> 'sub'))::uuid $$;
CREATE TABLE public.profiles(id uuid PRIMARY KEY, display_name text);
CREATE TABLE public.matchday_players(
  matchday_id uuid NOT NULL REFERENCES matchdays(id) ON DELETE CASCADE,
  player_id uuid NOT NULL REFERENCES players(id) ON DELETE CASCADE,
  available boolean NOT NULL DEFAULT true, team_number integer, goalkeeper boolean NOT NULL DEFAULT false, played boolean,
  PRIMARY KEY (matchday_id, player_id),
  CONSTRAINT matchday_players_team_number_check CHECK (((team_number IS NULL) OR ((team_number >= 1) AND (team_number <= 4)))));
CREATE TABLE public.training_suspensions(id uuid PRIMARY KEY, team_id uuid NOT NULL, player_id uuid, status text NOT NULL, intended_matchday_id uuid, created_at timestamptz NOT NULL DEFAULT now());
CREATE TABLE public.training_suspension_exceptions(id uuid PRIMARY KEY DEFAULT gen_random_uuid(), suspension_id uuid NOT NULL REFERENCES training_suspensions(id), team_id uuid NOT NULL, player_id uuid, matchday_id uuid, revoked_at timestamptz);
CREATE TABLE public.matchday_nomination_reminders(id uuid NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY, team_id uuid NOT NULL, team_name_snapshot text NOT NULL, player_id uuid, player_name_snapshot text NOT NULL, source_matchday_id uuid, source_matchday_date_snapshot date NOT NULL, source_matchday_opponent_snapshot text, source_nomination_snapshot jsonb, status text NOT NULL DEFAULT 'pending', reason text NOT NULL, created_by uuid, created_by_snapshot text, created_at timestamptz NOT NULL DEFAULT now(), fulfilled_matchday_id uuid, fulfilled_matchday_date_snapshot date, fulfilled_at timestamptz, cancelled_by uuid, cancelled_by_snapshot text, cancelled_at timestamptz, cancel_reason text,
  CONSTRAINT matchday_nomination_reminders_status_check CHECK ((status = ANY (ARRAY['pending'::text, 'fulfilled'::text, 'cancelled'::text]))),
  CONSTRAINT matchday_nomination_reminders_state_check CHECK ((((status = 'pending'::text) AND (fulfilled_at IS NULL) AND (fulfilled_matchday_id IS NULL) AND (cancelled_at IS NULL) AND (cancelled_by IS NULL) AND (cancel_reason IS NULL)) OR ((status = 'fulfilled'::text) AND (fulfilled_at IS NOT NULL) AND (fulfilled_matchday_id IS NOT NULL) AND (cancelled_at IS NULL) AND (cancelled_by IS NULL) AND (cancel_reason IS NULL)) OR ((status = 'cancelled'::text) AND (fulfilled_at IS NULL) AND (fulfilled_matchday_id IS NULL) AND (cancelled_at IS NOT NULL) AND (NULLIF(btrim(cancel_reason), ''::text) IS NOT NULL)))));
CREATE TABLE public.matchday_nomination_reminder_audit(id uuid NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY, reminder_id uuid NOT NULL, action text NOT NULL CHECK ((action = ANY (ARRAY['created'::text, 'fulfilled'::text, 'cancelled'::text, 'reopened'::text]))), old_values jsonb, new_values jsonb NOT NULL, reason text NOT NULL, changed_by uuid, changed_by_snapshot text, changed_at timestamptz NOT NULL DEFAULT now());
CREATE TABLE public.matchday_early_suspension_resets(id uuid NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY, team_id uuid NOT NULL, team_name_snapshot text NOT NULL, season_id uuid NOT NULL, season_name_snapshot text NOT NULL, player_id uuid, player_name_snapshot text NOT NULL, matchday_id uuid NOT NULL, matchday_date_snapshot date NOT NULL, matchday_opponent_snapshot text, status text NOT NULL DEFAULT 'pending', reason text NOT NULL, created_by uuid, created_by_snapshot text, created_at timestamptz NOT NULL DEFAULT now(), applied_at timestamptz, cancelled_by uuid, cancelled_by_snapshot text, cancelled_at timestamptz, cancel_reason text,
  CONSTRAINT matchday_early_suspension_resets_state_check CHECK ((((status = 'pending'::text) AND (applied_at IS NULL) AND (cancelled_at IS NULL) AND (cancelled_by IS NULL) AND (cancel_reason IS NULL)) OR ((status = 'applied'::text) AND (applied_at IS NOT NULL) AND (cancelled_at IS NULL) AND (cancelled_by IS NULL) AND (cancel_reason IS NULL)) OR ((status = 'cancelled'::text) AND (applied_at IS NULL) AND (cancelled_at IS NOT NULL) AND (NULLIF(btrim(cancel_reason), ''::text) IS NOT NULL)))));
CREATE TABLE public.matchday_early_suspension_reset_audit(id uuid NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY, reset_id uuid NOT NULL, action text NOT NULL CHECK ((action = ANY (ARRAY['created'::text, 'applied'::text, 'cancelled'::text]))), old_values jsonb, new_values jsonb NOT NULL, reason text NOT NULL, changed_by uuid, changed_by_snapshot text, changed_at timestamptz NOT NULL DEFAULT now());

CREATE OR REPLACE FUNCTION public.e05_transition_early_reset(p_reset_id uuid, p_target_status text, p_reason text, p_actor uuid)
 RETURNS boolean LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'pg_catalog', 'public', 'auth'
AS $function$
declare
  v_reset public.matchday_early_suspension_resets%rowtype;
  v_actor_name text;
  v_old jsonb;
  v_new jsonb;
  v_now timestamptz:=now();
begin
  if p_target_status not in ('applied','cancelled')
     or nullif(btrim(p_reason),'') is null then
    raise exception using errcode='22023',message='Valid target state and reason required';
  end if;
  select * into v_reset from public.matchday_early_suspension_resets where id=p_reset_id for update;
  if not found then
    raise exception using errcode='P0002',message='Early reset not found';
  end if;
  if v_reset.status<>'pending' then
    return false;
  end if;
  select pr.display_name into v_actor_name from public.profiles pr where pr.id=p_actor;
  v_old:=jsonb_build_object('status',v_reset.status,'applied_at',v_reset.applied_at,'cancelled_at',v_reset.cancelled_at,'cancel_reason',v_reset.cancel_reason);
  if p_target_status='applied' then
    update public.matchday_early_suspension_resets set status='applied',applied_at=v_now where id=p_reset_id;
    v_new:=jsonb_build_object('status','applied','applied_at',v_now);
  else
    update public.matchday_early_suspension_resets
    set status='cancelled',cancelled_by=p_actor,cancelled_by_snapshot=v_actor_name,cancelled_at=v_now,cancel_reason=btrim(p_reason)
    where id=p_reset_id;
    v_new:=jsonb_build_object('status','cancelled','cancelled_by',p_actor,'cancelled_by_snapshot',v_actor_name,'cancelled_at',v_now,'cancel_reason',btrim(p_reason));
  end if;
  insert into public.matchday_early_suspension_reset_audit(reset_id,action,old_values,new_values,reason,changed_by,changed_by_snapshot,changed_at)
  values (p_reset_id,p_target_status,v_old,v_new,btrim(p_reason),p_actor,v_actor_name,v_now);
  return true;
end;
$function$;

CREATE OR REPLACE FUNCTION public.e05_cancel_early_reset_on_nomination()
 RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'pg_catalog', 'public', 'auth'
AS $function$
declare
  v_team_id uuid;
  v_actor uuid:=auth.uid();
  v_reset record;
begin
  select m.team_id into v_team_id from public.matchdays m where m.id=new.matchday_id;
  for v_reset in
    select r.id from public.matchday_early_suspension_resets r
    where r.matchday_id=new.matchday_id and r.player_id=new.player_id and r.status='pending'
    for update
  loop
    perform public.e05_transition_early_reset(v_reset.id,'cancelled',
      'Automatisch storniert: Spieler wurde nachträglich für diesen Spieltag nominiert.', v_actor);
  end loop;
  return new;
end;
$function$;

CREATE OR REPLACE FUNCTION public.epic23_fulfill_nomination_reminder()
 RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'pg_catalog', 'public', 'auth'
AS $function$
declare
  v_team_id uuid;
  v_match_date date;
  v_actor uuid:=auth.uid();
  v_reminder record;
  v_actor_name text;
  v_now timestamptz:=clock_timestamp();
begin
  if tg_op='UPDATE' and new.matchday_id is not distinct from old.matchday_id and new.player_id is not distinct from old.player_id then
    return new;
  end if;
  perform pg_advisory_xact_lock(hashtextextended(new.player_id::text,0));
  select m.team_id,m.match_date into v_team_id,v_match_date from public.matchdays m where m.id=new.matchday_id;
  if v_team_id is null then return new; end if;
  select display_name into v_actor_name from public.profiles where id=v_actor;
  for v_reminder in
    select r.* from public.matchday_nomination_reminders r
    where r.team_id=v_team_id and r.player_id=new.player_id and r.status='pending'
      and r.created_at <= v_now and v_match_date > r.source_matchday_date_snapshot
    for update
  loop
    update public.matchday_nomination_reminders
    set status='fulfilled',fulfilled_matchday_id=new.matchday_id,fulfilled_matchday_date_snapshot=v_match_date,fulfilled_at=v_now
    where id=v_reminder.id;
    insert into public.matchday_nomination_reminder_audit(reminder_id,action,old_values,new_values,reason,changed_by,changed_by_snapshot,changed_at)
    values (v_reminder.id,'fulfilled',jsonb_build_object('status','pending'),
      jsonb_build_object('status','fulfilled','fulfilled_matchday_id',new.matchday_id,'fulfilled_matchday_date',v_match_date,'fulfilled_at',v_now),
      'Automatisch erfüllt: Spieler wurde nach Erstellung der Vormerkung für einen späteren Spieltag nominiert.',
      v_actor,v_actor_name,v_now);
  end loop;
  return new;
end;
$function$;

CREATE OR REPLACE FUNCTION public.prevent_suspended_matchday_nomination()
 RETURNS trigger LANGUAGE plpgsql SET search_path TO 'pg_catalog', 'public'
AS $function$
declare
    v_team_id uuid;
    v_blocking_suspension_id uuid;
begin
    if tg_op = 'UPDATE' and new.matchday_id is not distinct from old.matchday_id and new.player_id is not distinct from old.player_id then
        return new;
    end if;
    perform pg_advisory_xact_lock(hashtextextended(new.player_id::text,0));
    select m.team_id into v_team_id from public.matchdays m where m.id = new.matchday_id;
    if v_team_id is null then
        raise exception 'Der ausgewählte Spieltag wurde nicht gefunden.' using errcode = '23503';
    end if;
    select s.id into v_blocking_suspension_id
      from public.training_suspensions s
     where s.team_id = v_team_id and s.player_id = new.player_id and s.status = 'open'
       and s.intended_matchday_id = new.matchday_id
       and not exists (select 1 from public.training_suspension_exceptions e
                        where e.suspension_id = s.id and e.matchday_id = new.matchday_id and e.revoked_at is null)
     order by s.created_at, s.id limit 1;
    if v_blocking_suspension_id is not null then
        raise exception 'Nominierung nicht möglich: Für diesen Spieler besteht eine Sperre für diesen Spieltag. Bitte zuerst eine Ausnahme erteilen.' using errcode = '23514';
    end if;
    return new;
end;
$function$;

CREATE OR REPLACE FUNCTION public.require_active_player_for_new_assignment()
 RETURNS trigger LANGUAGE plpgsql SET search_path TO 'pg_catalog', 'public'
AS $function$
DECLARE
  v_player_active boolean;
BEGIN
  IF TG_OP = 'INSERT' THEN
    SELECT p.active INTO v_player_active FROM public.players p WHERE p.id = NEW.player_id;
  ELSIF NEW.player_id IS DISTINCT FROM OLD.player_id THEN
    SELECT p.active INTO v_player_active FROM public.players p WHERE p.id = NEW.player_id;
  ELSE
    RETURN NEW;
  END IF;
  IF v_player_active IS DISTINCT FROM TRUE THEN
    RAISE EXCEPTION 'Neue Zuordnungen sind nur fuer aktive Spieler erlaubt.' USING ERRCODE = '23514';
  END IF;
  RETURN NEW;
END;
$function$;

CREATE TRIGGER matchday_players_cancel_early_reset AFTER INSERT OR UPDATE OF matchday_id, player_id ON public.matchday_players FOR EACH ROW EXECUTE FUNCTION e05_cancel_early_reset_on_nomination();
CREATE TRIGGER matchday_players_fulfill_nomination_reminder AFTER INSERT OR UPDATE OF matchday_id, player_id ON public.matchday_players FOR EACH ROW EXECUTE FUNCTION epic23_fulfill_nomination_reminder();
CREATE TRIGGER matchday_players_prevent_suspended_nomination BEFORE INSERT OR UPDATE OF matchday_id, player_id ON public.matchday_players FOR EACH ROW EXECUTE FUNCTION prevent_suspended_matchday_nomination();
CREATE TRIGGER require_active_player_insert_matchday BEFORE INSERT ON public.matchday_players FOR EACH ROW EXECUTE FUNCTION require_active_player_for_new_assignment();
