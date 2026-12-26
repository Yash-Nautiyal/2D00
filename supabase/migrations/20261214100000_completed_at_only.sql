-- Migration C (docs/backend-sync-plan.md): completed_at is the only "done" signal.
-- "Late" is worked out from due_date when read, so no job rewrites rows every minute.
-- Apply after the app build that derives status (work order step 5).

-- 1. Status triggers: the phone sets completed_at itself.
drop trigger trg_tasks_set_pending_if_past_due on public.tasks;
drop trigger trg_tasks_set_completed_at on public.tasks;
drop function public.set_pending_if_past_due();
drop function public.tasks_set_completed_at();

-- 2. The every-minute overdue job, and a scheduler no trigger uses.
select cron.unschedule('tasks_overdue_to_pending_every_min');
drop function public.mark_tasks_overdue_pending();
drop function public.schedule_overdue_job();

-- 3. Reminder and overdue pushes: done = completed_at, and deleted tasks are skipped.
create or replace function public.schedule_task_jobs()
returns trigger
language plpgsql
security definer
set search_path to 'public'
as $function$
declare jobid bigint;
        ts_utc timestamp;
        m int; h int; dom int; mon int;
        cron_text text;
        grace interval := interval '1 minutes';
begin
  -- Always clear prior jobs for this task
  perform public.cancel_all_jobs_for_task(NEW.task_id);

  -- Skip if incomplete info, already completed or deleted
  if NEW.user_id is null or NEW.due_date is null then return NEW; end if;
  if NEW.completed_at is not null or NEW.deleted_at is not null then return NEW; end if;

  -- A) Reminder at due - 1 hour (or in 30 s if that is already past)
  if NEW.due_date > now() then
    ts_utc := NEW.due_date - interval '1 hour';
    if ts_utc <= now() then
      ts_utc := now() + interval '30 seconds';
    end if;

    ts_utc := ts_utc at time zone 'UTC';
    m := extract(minute from ts_utc); h := extract(hour from ts_utc);
    dom := extract(day from ts_utc);  mon := extract(month from ts_utc);
    cron_text := format('%s %s %s %s *', m, h, dom, mon);

    select cron.schedule(
      format('reminder_%s', NEW.task_id),
      cron_text,
      format('select public.run_task_job(%L, %L)', NEW.task_id, 'reminder')
    ) into jobid;

    insert into public.task_due_jobs(task_id, job_kind, job_id)
    values (NEW.task_id, 'reminder', jobid)
    on conflict (task_id, job_kind) do update set job_id = excluded.job_id;
  end if;

  -- B) Overdue at due + grace (or send now if already overdue)
  if NEW.due_date <= now() then
    perform public.notify_overdue_if_needed(NEW.task_id);
  else
    ts_utc := (NEW.due_date + grace) at time zone 'UTC';
    m := extract(minute from ts_utc); h := extract(hour from ts_utc);
    dom := extract(day from ts_utc);  mon := extract(month from ts_utc);
    cron_text := format('%s %s %s %s *', m, h, dom, mon);

    select cron.schedule(
      format('overdue_%s', NEW.task_id),
      cron_text,
      format('select public.run_task_job(%L, %L)', NEW.task_id, 'overdue')
    ) into jobid;

    insert into public.task_due_jobs(task_id, job_kind, job_id)
    values (NEW.task_id, 'overdue', jobid)
    on conflict (task_id, job_kind) do update set job_id = excluded.job_id;
  end if;

  return NEW;
end
$function$;

-- schedule_task_jobs now skips deleted tasks itself, so migration B's extra trigger goes.
drop trigger trg_tasks_zz_cancel_jobs_if_deleted on public.tasks;
drop function public.cancel_jobs_if_deleted();

-- Re-run on a tick or un-tick (completed_at) and on delete, not on status.
drop trigger trg_tasks_schedule_overdue on public.tasks;
create trigger trg_tasks_schedule_overdue
  after insert or update of due_date, completed_at, deleted_at, user_id on public.tasks
  for each row execute function public.schedule_task_jobs();

create or replace function public.notify_overdue_if_needed(p_task_id text)
returns void
language plpgsql
security definer
set search_path to 'public'
as $function$
declare
  v_task record;
begin
  select * into v_task from public.tasks t where t.task_id = p_task_id;
  if not found then return; end if;

  -- must be overdue, open and not deleted
  if v_task.due_date is null or v_task.due_date > now()
     or v_task.completed_at is not null or v_task.deleted_at is not null then
    return;
  end if;

  -- send-once guard
  begin
    insert into public.task_notification_log(task_id, notif_type)
    values (p_task_id, 'overdue');
  exception when unique_violation then
    return;
  end;

  perform net.http_post(
    url := public.vault_value('project_url') || '/functions/v1/send-fcm',
    headers := jsonb_build_object(
      'content-type','application/json',
      'x-task-webhook', public.vault_value('task_webhook_secret')
    ),
    body := jsonb_build_object(
      'type','overdue',
      'user_id', v_task.user_id,
      'task_id', v_task.task_id,
      'title', format('Overdue: %s', coalesce(v_task.title,'Task')),
      'body',  format('Due %s', to_char(v_task.due_date at time zone 'Asia/Kolkata','DD Mon, HH24:MI'))
    ),
    timeout_milliseconds := 8000
  );
end
$function$;

create or replace function public.notify_reminder_if_needed(p_task_id text)
returns void
language plpgsql
security definer
set search_path to 'public'
as $function$
declare
  v_task record;
begin
  select * into v_task from public.tasks where task_id = p_task_id;
  if not found then return; end if;

  -- must belong to a user, have a due time, be open, not deleted and NOT overdue yet
  if v_task.user_id is null or v_task.due_date is null then return; end if;
  if v_task.completed_at is not null or v_task.deleted_at is not null then return; end if;
  if v_task.due_date <= now() then return; end if;

  -- send-once guard
  begin
    insert into public.task_notification_log(task_id, notif_type)
    values (p_task_id, 'reminder');
  exception when unique_violation then
    return;
  end;

  perform net.http_post(
    url := public.vault_value('project_url') || '/functions/v1/send-fcm',
    headers := jsonb_build_object(
      'content-type','application/json',
      'x-task-webhook', public.vault_value('task_webhook_secret')
    ),
    body := jsonb_build_object(
      'type','reminder',
      'user_id', v_task.user_id::text,
      'task_id', v_task.task_id,
      'title', 'Reminder: ' || coalesce(v_task.title, 'Task'),
      'body', format('Due %s', to_char(v_task.due_date at time zone 'Asia/Kolkata','DD Mon, HH24:MI'))
    )
  );
end
$function$;

-- 4. sync_push without status (a stale "status" key in a change is ignored).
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
      task_id, user_id, title, description, due_date, priority, completed_at, subtasks, tags, updated_at, deleted_at)
    values (
      c->>'id', uid, c->>'title', c->>'description', (c->>'dueDate')::timestamptz,
      c->>'priority',
      (c->>'completedAt')::timestamptz,
      coalesce(c->'subtasks', '[]'),
      array(select jsonb_array_elements_text(coalesce(c->'tags', '[]'))),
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

-- 5. The column itself.
alter table public.tasks drop column status;
