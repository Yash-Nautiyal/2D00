-- Tests 3.2–3.7 from docs/sync-work-order.md for sync_push / sync_pull.
-- (3.1 backfill and 3.8 mirror were checked before migration D dropped the old tables.)
-- Paste the whole file into the SQL Editor and run it. It ends with ROLLBACK, so it writes nothing.
-- Pass: the output ends with "all sync tests passed". Fail: an ERROR naming the test.

begin;

-- Test users: u1 = the user with the most tasks, u2 = any other user who has a task.
select set_config('t.u1', (select user_id::text from tasks where user_id is not null
                           group by user_id order by count(*) desc limit 1), true);
select set_config('t.u2_task', (select task_id from tasks
                                where user_id::text <> current_setting('t.u1') limit 1), true);

-- Act as u1 from here on, like the app does.
select set_config('request.jwt.claims',
  json_build_object('sub', current_setting('t.u1'), 'role', 'authenticated')::text, true);
set local role authenticated;

do $$
declare
  r record;
  u1 uuid := current_setting('t.u1')::uuid;
  other text := current_setting('t.u2_task');
  other_before timestamptz;
  ok boolean;
  base jsonb := jsonb_build_object(
    'id', 'sync-test-1', 'title', 'Sync test', 'description', '',
    'dueDate', '2030-01-01T09:00:00Z', 'priority', 'high',
    'completedAt', null, 'subtasks', '[{"id":"s1","title":"Step","isCompleted":false}]'::jsonb,
    'tags', '["test"]'::jsonb, 'updatedAt', '2030-01-01T00:00:00Z', 'deleted', false);
begin
  -- 3.2: new task is accepted and owned by the caller.
  select * into r from sync_push(jsonb_build_array(base));
  assert r.accepted, '3.2 new task not accepted';
  assert (select user_id from tasks where task_id = 'sync-test-1') = u1, '3.2 wrong owner';
  assert (select subtasks->0->>'title' from tasks where task_id = 'sync-test-1') = 'Step',
    '3.2 subtasks not saved';
  assert (select remind from tasks where task_id = 'sync-test-1') = 'At due', '3.2 remind default';

  -- 3.3: older edit is refused and the row is unchanged.
  select * into r from sync_push(jsonb_build_array(
    base || '{"title":"Older","updatedAt":"2029-12-31T00:00:00Z"}'));
  assert not r.accepted, '3.3 older edit accepted';
  assert (select title from tasks where task_id = 'sync-test-1') = 'Sync test', '3.3 row changed';

  -- 3.4: newer edit wins; completedAt is saved; deleted sets deleted_at.
  select * into r from sync_push(jsonb_build_array(
    base || '{"title":"Newer","remind":"1 hour","completedAt":"2030-01-02T00:00:00Z","updatedAt":"2030-01-02T00:00:00Z"}'));
  assert r.accepted, '3.4 newer edit not accepted';
  assert (select title = 'Newer' and remind = '1 hour' and completed_at is not null
          from tasks where task_id = 'sync-test-1'), '3.4 row not updated';
  select * into r from sync_push(jsonb_build_array(
    base || '{"deleted":true,"updatedAt":"2030-01-03T00:00:00Z"}'));
  assert r.accepted and (select deleted_at is not null from tasks where task_id = 'sync-test-1'),
    '3.4 delete not saved';

  -- 3.5: another user's task id is refused, not written.
  if other is not null then
    reset role;
    select synced_at into other_before from tasks where task_id = other;
    set local role authenticated;
    select * into r from sync_push(jsonb_build_array(
      base || jsonb_build_object('id', other, 'title', 'Hijack', 'updatedAt', '2099-01-01T00:00:00Z')));
    assert not r.accepted, '3.5 another user''s task accepted';
    reset role;
    assert (select title <> 'Hijack' and synced_at = other_before from tasks where task_id = other),
      '3.5 another user''s task changed';
    set local role authenticated;
  else
    raise notice '3.5 skipped: no second user with tasks';
  end if;

  -- 3.6: bad input raises (each case checked in its own sub-transaction).
  ok := false;
  begin
    perform sync_push((select jsonb_agg(base) from generate_series(1, 501)));
  exception when invalid_parameter_value then ok := true; end;
  assert ok, '3.6 501 changes not rejected';

  ok := false;
  begin
    perform sync_push(jsonb_build_array(base || '{"id":"sync-test-2","title":"  "}'));
  exception when invalid_parameter_value then ok := true; end;
  assert ok, '3.6 empty title not rejected';

  ok := false;
  begin
    perform sync_push(jsonb_build_array(base || jsonb_build_object('id', 'sync-test-2',
      'subtasks', (select jsonb_agg(jsonb_build_object('id', i, 'title', 'x', 'isCompleted', false))
                   from generate_series(1, 101) i))));
  exception when check_violation then ok := true; end;
  assert ok, '3.6 101 subtasks not rejected';

  ok := false;
  begin
    perform sync_push(jsonb_build_array(base || '{"id":"sync-test-2","subtasks":{"a":1}}'));
  exception when check_violation then ok := true; end;
  assert ok, '3.6 non-array subtasks not rejected';
  assert not exists (select 1 from tasks where task_id = 'sync-test-2'), '3.6 something was written';

  -- 3.7: pull returns only the caller's rows, newer than since, sorted, at most 1000.
  assert (select count(*) from sync_pull('-infinity') p where p.user_id <> u1) = 0,
    '3.7 pull returned another user''s rows';
  assert (select count(*) <= 1000 from sync_pull('-infinity')), '3.7 more than 1000 rows';
  assert (select bool_and(synced_at > now() - interval '1 second') from sync_pull(now() - interval '1 second')),
    '3.7 since not applied';
  assert (select coalesce(bool_and(ok_order), true) from (
            select synced_at >= lag(synced_at) over (order by ordinality) as ok_order
            from sync_pull('-infinity') with ordinality) s),
    '3.7 not sorted by synced_at';
end $$;

select 'all sync tests passed' as result;
rollback;
