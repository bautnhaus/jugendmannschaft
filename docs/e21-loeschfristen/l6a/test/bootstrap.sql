\set ON_ERROR_STOP on
-- E21 L6a: Ergänzungen zur Testumgebung (E24 1a/2a + L1 + L2). Dateispeicher wie DEV
-- (DB-READ-2026-12-21-01): storage.objects mit Schutz gegen direktes Löschen per SQL.
create schema if not exists storage;
create table storage.objects(
  id uuid primary key default gen_random_uuid(),
  bucket_id text not null, name text not null, created_at timestamptz not null default now(),
  unique (bucket_id, name));
create function storage.protect_delete() returns trigger language plpgsql as $$
begin raise exception 'Direct deletion from storage tables is not allowed. Use the Storage API instead.'; end $$;
create trigger protect_objects_delete before delete on storage.objects for each statement execute function storage.protect_delete();
