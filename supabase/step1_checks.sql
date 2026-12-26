-- Read-only checks for step 1. Run in Dashboard -> SQL Editor; it changes nothing.
-- Export the result as CSV and paste it back.

select kind, name, detail from (
  -- Task ids that are not plain ids. Any row here may be an injection attempt (see fix_cron_injection).
  select 1 as ord, 'odd_task_id' as kind, task_id as name, user_id::text as detail
  from public.tasks
  where task_id !~ '^[A-Za-z0-9_-]+$'

  union all
  -- pg_cron jobs that are not the per-task reminder_/overdue_ jobs (e.g. the overdue sweep).
  select 2, 'cron_job', coalesce(jobname, '(no name)'), schedule || ' | ' || username || ' | ' || command
  from cron.job
  where jobname is null or jobname !~ '^(reminder|overdue)_[A-Za-z0-9_-]+$'

  union all
  select 3, 'cron_job_count', 'per-task jobs', count(*)::text
  from cron.job
  where jobname ~ '^(reminder|overdue)_[A-Za-z0-9_-]+$'

  union all
  -- Rows the backfill_completed_at migration would fill.
  select 4, 'completed_without_time', 'tasks', count(*)::text
  from public.tasks
  where lower(coalesce(status, '')) in ('completed', 'complete', 'done') and completed_at is null

  union all
  select 5, 'completed_without_time', 'of which due in the future', count(*)::text
  from public.tasks
  where lower(coalesce(status, '')) in ('completed', 'complete', 'done') and completed_at is null
    and due_date > now()

  union all
  -- Rows lock_down_tables deletes.
  select 6, 'token_without_user', 'user_device_tokens', count(*)::text
  from public.user_device_tokens
  where user_id is null

  union all
  select 7, 'task_without_user', 'tasks', count(*)::text
  from public.tasks
  where user_id is null

  union all
  -- tags.tag_id is the tag name and globally unique, so a second user's tag with the same
  -- name links to the first user's row. Counts task links that point at someone else's tag.
  select 8, 'tag_shared_across_users', 'task_tags rows', count(*)::text
  from public.task_tags tt
  join public.tasks k on k.task_id = tt.task_id
  join public.tags g on g.tag_id = tt.tag_id
  where g.user_id is distinct from k.user_id

  union all
  select 9, 'orphan_notification_log', 'rows', count(*)::text
  from public.task_notification_log l
  where not exists (select 1 from public.tasks t where t.task_id = l.task_id)
) checks
order by ord, name;
