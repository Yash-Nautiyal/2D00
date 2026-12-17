-- Migration E (docs/backend-sync-plan.md, option 1): reminders fire on the phone.
-- Each task keeps its own "remind me" choice; the server stops sending per-task pushes.
-- The 08:00 daily digest (its own cron and edge function) stays.

-- 1. The per-task choice, synced like any other field.
alter table public.tasks
  add column remind text not null default 'At due'
  check (remind in ('None', 'At due', '15 min', '1 hour', '1 day'));

-- 2. Per-task server jobs: stop any still queued, then drop the whole path.
select cron.unschedule(job_id) from public.task_due_jobs
where job_id in (select jobid from cron.job);

drop trigger trg_tasks_schedule_overdue on public.tasks;
drop trigger trg_tasks_cancel_jobs on public.tasks;
drop function public.schedule_task_jobs();
drop function public.cancel_all_jobs_for_task_trg();
drop function public.run_task_job(text, text);
drop function public.notify_overdue_if_needed(text);
drop function public.notify_reminder_if_needed(text);
drop function public.cancel_all_jobs_for_task(text);
drop function public.cancel_overdue_job_for_task(text);
drop function public.cancel_job_for_task(text, text);
drop table public.task_due_jobs;
drop table public.task_notification_log;

-- 3. sync_push saves remind (a change without it, from an older build, gets 'At due').
create or replace function public.sync_push(changes jsonb)
returns table (task_id text, accepted boolean)
language plpgsql
security invoker
set search_path = public
as $$
declare
  uid uuid := auth.uid();
  c jsonb;
  n int;
begin
  if uid is null then
    raise exception 'not signed in' using errcode = '42501';
  end if;
  if jsonb_typeof(changes) is distinct from 'array' then
    raise exception 'changes must be an array' using errcode = '22023';
  end if;
  if jsonb_array_length(changes) > 500 then
    raise exception 'at most 500 changes per call' using errcode = '22023';
  end if;

  for c in select value from jsonb_array_elements(changes) loop
    if coalesce(c->>'id', '') = '' or c->>'updatedAt' is null then
      raise exception 'each change needs id and updatedAt' using errcode = '22023';
    end if;
    if coalesce(btrim(c->>'title'), '') = '' then
      raise exception 'empty title in task %', c->>'id' using errcode = '22023';
    end if;
    if jsonb_typeof(coalesce(c->'tags', '[]')) <> 'array' then
      raise exception 'tags must be an array in task %', c->>'id' using errcode = '22023';
    end if;

    -- RLS checks a conflicting row before the `where` below, so another user's id
    -- would raise and abort the whole batch. Refuse it here instead.
    if task_id_owned_by_other(c->>'id') then
      task_id := c->>'id';
      accepted := false;
      return next;
      continue;
    end if;

    insert into tasks as t (
      task_id, user_id, title, description, due_date, priority, completed_at, subtasks, tags, remind, updated_at, deleted_at)
    values (
      c->>'id', uid, c->>'title', c->>'description', (c->>'dueDate')::timestamptz,
      c->>'priority',
      (c->>'completedAt')::timestamptz,
      coalesce(c->'subtasks', '[]'),
      array(select jsonb_array_elements_text(coalesce(c->'tags', '[]'))),
      coalesce(c->>'remind', 'At due'),
      (c->>'updatedAt')::timestamptz,
      case when (c->>'deleted')::boolean then (c->>'updatedAt')::timestamptz end)
    on conflict on constraint tasks_task_id_key do update set
      title        = excluded.title,
      description  = excluded.description,
      due_date     = excluded.due_date,
      priority     = excluded.priority,
      completed_at = excluded.completed_at,
      subtasks     = excluded.subtasks,
      tags         = excluded.tags,
      remind       = excluded.remind,
      updated_at   = excluded.updated_at,
      deleted_at   = excluded.deleted_at
    -- An older edit: skipped, not an error.
    where t.user_id = uid and excluded.updated_at > t.updated_at;

    get diagnostics n = row_count;
    task_id := c->>'id';
    accepted := n > 0;
    return next;
  end loop;
end
$$;
