-- Tests for 20261218100000_device_token_prefs.sql and account deletion (FK cascades).
-- Paste the whole file into the SQL Editor and run it. It ends with ROLLBACK, so it writes nothing.
-- Pass: the output ends with "all device token tests passed". Fail: an ERROR naming the test.

begin;

-- Two throwaway users, gone again at ROLLBACK.
insert into auth.users (id, aud, role, email)
values ('00000000-0000-4000-8000-0000000000a1', 'authenticated', 'authenticated', 'tok-test-1@example.invalid'),
       ('00000000-0000-4000-8000-0000000000a2', 'authenticated', 'authenticated', 'tok-test-2@example.invalid');

create function pg_temp.act_as(uid text) returns void language sql as $$
  select set_config('request.jwt.claims',
    json_build_object('sub', uid, 'role', 'authenticated')::text, true);
$$;

do $$
declare
  u1 uuid := '00000000-0000-4000-8000-0000000000a1';
  u2 uuid := '00000000-0000-4000-8000-0000000000a2';
  n int;
  failed boolean;
begin
  -- T1: register saves the token for the caller with the toggle.
  perform pg_temp.act_as(u1::text);
  set local role authenticated;
  perform public.register_device_token('tok-test-shared', true);
  reset role;
  assert (select user_id = u1 and daily_summary from public.user_device_tokens
          where fcm_token = 'tok-test-shared'), 'T1 token not saved for u1';

  -- T2: u2 signs in on the same phone and takes the token over.
  perform pg_temp.act_as(u2::text);
  set local role authenticated;
  perform public.register_device_token('tok-test-shared', false);
  reset role;
  assert (select user_id = u2 and not daily_summary from public.user_device_tokens
          where fcm_token = 'tok-test-shared'), 'T2 token not moved to u2';

  -- T3: u1 cannot take it back or delete it through the table (RLS).
  perform pg_temp.act_as(u1::text);
  set local role authenticated;
  update public.user_device_tokens set user_id = u1 where fcm_token = 'tok-test-shared';
  get diagnostics n = row_count;
  delete from public.user_device_tokens where fcm_token = 'tok-test-shared';
  reset role;
  assert n = 0 and (select user_id = u2 from public.user_device_tokens
                    where fcm_token = 'tok-test-shared'), 'T3 RLS let u1 change u2''s token';

  -- T4: a caller with no user is refused.
  perform set_config('request.jwt.claims', '{"role":"anon"}', true);
  failed := false;
  begin
    perform public.register_device_token('tok-test-anon', true);
  exception when others then failed := true;
  end;
  assert failed and not exists (select 1 from public.user_device_tokens
                                where fcm_token = 'tok-test-anon'), 'T4 no-user call accepted';

  -- T5: deleting the account removes its tasks and tokens (what delete_user_account relies on).
  insert into public.tasks (task_id, user_id, title) values ('tok-test-task', u2, 'Delete me');
  delete from auth.users where id = u2;
  assert not exists (select 1 from public.tasks where task_id = 'tok-test-task'), 'T5 task kept';
  assert not exists (select 1 from public.user_device_tokens where user_id = u2), 'T5 token kept';

  raise notice 'all device token tests passed';
end $$;

rollback;
