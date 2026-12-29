-- Co-organizers: several devices can keep the same tournament updated.
--
-- publish_tournament gets an optional p_base, the updated_at of the copy the
-- device last saw. If another device published since, the call fails with
-- HTTP 409 (SQLSTATE PT409) so the device can merge and publish again.
-- Without p_base it behaves as before. check_tournament_password lets the
-- live page check a password before opening a tournament for editing.

drop function if exists public.publish_tournament(text, text, text, jsonb);

create or replace function public.publish_tournament(
  p_slug text, p_name text, p_password text, p_data jsonb, p_base timestamptz default null)
returns timestamptz
language plpgsql
security definer
set search_path = public, extensions
as $$
declare
  v_hash    text;
  v_current timestamptz;
  v_now     timestamptz;
begin
  if p_password is null or char_length(p_password) < 6 then
    raise exception 'Password must be at least 6 characters.' using errcode = '22023';
  end if;
  if pg_column_size(p_data) > 1000000 then
    raise exception 'Tournament data is too large.' using errcode = '22023';
  end if;

  delete from tournaments where created_at < now() - interval '7 days';

  select pw_hash into v_hash from tournament_secrets where slug = p_slug;
  if v_hash is null then
    v_now := clock_timestamp();
    insert into tournaments (slug, name, data, created_at, updated_at)
      values (p_slug, p_name, p_data, v_now, v_now);
    insert into tournament_secrets (slug, pw_hash)
      values (p_slug, crypt(p_password, gen_salt('bf')));
  elsif v_hash = crypt(p_password, v_hash) then
    -- The row lock makes concurrent publishes take turns.
    select updated_at into v_current from tournaments where slug = p_slug for update;
    if p_base is not null and v_current is distinct from p_base then
      raise exception 'The tournament was changed on another device.' using errcode = 'PT409';
    end if;
    -- Never move updated_at backwards: visitors ask for "newer than" it.
    v_now := greatest(clock_timestamp(), v_current + interval '1 microsecond');
    update tournaments set name = p_name, data = p_data, updated_at = v_now where slug = p_slug;
  else
    raise exception 'Wrong password for this tournament name.' using errcode = '28P01';
  end if;
  return v_now;
end;
$$;

create or replace function public.check_tournament_password(p_slug text, p_password text)
returns boolean
language plpgsql
security definer
set search_path = public, extensions
as $$
declare
  v_hash text;
begin
  select pw_hash into v_hash from tournament_secrets where slug = p_slug;
  return v_hash is not null and p_password is not null and v_hash = crypt(p_password, v_hash);
end;
$$;

revoke all on function public.publish_tournament(text, text, text, jsonb, timestamptz) from public, anon, authenticated;
revoke all on function public.check_tournament_password(text, text) from public, anon, authenticated;
grant execute on function public.publish_tournament(text, text, text, jsonb, timestamptz) to anon, authenticated;
grant execute on function public.check_tournament_password(text, text) to anon, authenticated;

notify pgrst, 'reload schema';
