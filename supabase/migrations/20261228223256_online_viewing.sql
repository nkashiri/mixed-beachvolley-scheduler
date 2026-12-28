-- Beach Volleyball Scheduler: database for online viewing (Supabase / PostgreSQL).
--
-- Applied with `supabase db push`. To set up your own project without the CLI,
-- paste this file into the Supabase SQL Editor and run it; running it again is
-- safe, because it only creates what is missing and replaces the functions.
--
-- Visitors can only read tournaments published in the last 7 days. All
-- writes go through publish_tournament / unpublish_tournament, which check
-- the tournament's password; passwords are stored only as bcrypt hashes, in
-- a table nobody can read through the API.

create schema if not exists extensions;
create extension if not exists pgcrypto with schema extensions;

create table if not exists public.tournaments (
  slug        text primary key check (slug ~ '^[a-z0-9][a-z0-9-]{1,59}$'),
  name        text not null check (char_length(name) between 1 and 120),
  data        jsonb not null,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);

create table if not exists public.tournament_secrets (
  slug     text primary key references public.tournaments (slug) on delete cascade,
  pw_hash  text not null
);

alter table public.tournaments enable row level security;
alter table public.tournament_secrets enable row level security;

drop policy if exists "read recent tournaments" on public.tournaments;
create policy "read recent tournaments" on public.tournaments
  for select to anon, authenticated
  using (created_at > now() - interval '7 days');

grant usage on schema public to anon, authenticated;
revoke all on public.tournaments from anon, authenticated;
grant select on public.tournaments to anon, authenticated;
revoke all on public.tournament_secrets from anon, authenticated;

-- Create or update a tournament's online copy. The first publish of a slug
-- sets its password; later publishes must use the same password. Also
-- deletes tournaments published more than 7 days ago.
create or replace function public.publish_tournament(p_slug text, p_name text, p_password text, p_data jsonb)
returns timestamptz
language plpgsql
security definer
set search_path = public, extensions
as $$
declare
  v_hash text;
  v_now  timestamptz := now();
begin
  if p_password is null or char_length(p_password) < 6 then
    raise exception 'Password must be at least 6 characters.' using errcode = '22023';
  end if;
  if pg_column_size(p_data) > 1000000 then
    raise exception 'Tournament data is too large.' using errcode = '22023';
  end if;

  delete from tournaments where created_at < v_now - interval '7 days';

  select pw_hash into v_hash from tournament_secrets where slug = p_slug;
  if v_hash is null then
    insert into tournaments (slug, name, data, created_at, updated_at)
      values (p_slug, p_name, p_data, v_now, v_now);
    insert into tournament_secrets (slug, pw_hash)
      values (p_slug, crypt(p_password, gen_salt('bf')));
  elsif v_hash = crypt(p_password, v_hash) then
    update tournaments set name = p_name, data = p_data, updated_at = v_now where slug = p_slug;
  else
    raise exception 'Wrong password for this tournament name.' using errcode = '28P01';
  end if;
  return v_now;
end;
$$;

-- Delete a tournament's online copy before the week is over.
create or replace function public.unpublish_tournament(p_slug text, p_password text)
returns boolean
language plpgsql
security definer
set search_path = public, extensions
as $$
declare
  v_hash text;
begin
  select pw_hash into v_hash from tournament_secrets where slug = p_slug;
  if v_hash is null then
    return false;
  end if;
  if p_password is null or v_hash is distinct from crypt(p_password, v_hash) then
    raise exception 'Wrong password for this tournament name.' using errcode = '28P01';
  end if;
  delete from tournaments where slug = p_slug;
  return true;
end;
$$;

revoke all on function public.publish_tournament(text, text, text, jsonb) from public, anon, authenticated;
revoke all on function public.unpublish_tournament(text, text) from public, anon, authenticated;
grant execute on function public.publish_tournament(text, text, text, jsonb) to anon, authenticated;
grant execute on function public.unpublish_tournament(text, text) to anon, authenticated;

notify pgrst, 'reload schema';
