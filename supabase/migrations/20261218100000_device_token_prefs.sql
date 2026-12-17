-- Device tokens: the daily summary choice, and one owner per phone.
-- 1. The 08:00 daily-digest went to every token. Each token now carries the phone's
--    "Daily summary" toggle (notifications on and daily summary on), and the digest
--    sends only where it is true. Default false matches the app's default.
-- 2. On a shared phone the token row still belonged to the user who signed in first.
--    The app's upsert as the new user hit RLS and failed, so the first user's digest
--    kept landing on that phone. register_device_token moves the token to the caller.

alter table public.user_device_tokens
  add column daily_summary boolean not null default false;

create function public.register_device_token(p_token text, p_daily_summary boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null then
    raise exception 'not signed in' using errcode = '42501';
  end if;
  if p_token is null or length(p_token) not between 1 and 4096 then
    raise exception 'bad token' using errcode = '22023';
  end if;
  -- Whoever holds the phone owns its token: a push goes to the user signed in on it.
  insert into public.user_device_tokens (fcm_token, user_id, daily_summary)
  values (p_token, auth.uid(), coalesce(p_daily_summary, false))
  on conflict (fcm_token) do update
    set user_id = excluded.user_id, daily_summary = excluded.daily_summary;
end;
$$;

revoke execute on function public.register_device_token(text, boolean) from public, anon;
grant execute on function public.register_device_token(text, boolean) to authenticated;
