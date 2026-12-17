-- Fix: SQL injection through task ids into pg_cron.
--
-- task_id is text the app sends (add_task / update_task). schedule_task_jobs pasted it into
-- the pg_cron command with format('%s'), inside a $job$ block. pg_cron runs that command as
-- the function owner (postgres). So any signed-up user could save a task whose id closes the
-- quote and run any SQL as postgres when the reminder fires.
--
-- Now the cron command is a single call with the id quoted by %L, and the job body lives in
-- run_task_job. Schedules, the 1-hour reminder and the overdue grace are unchanged.

create or replace function public.run_task_job(p_task_id text, p_kind text)
returns void
language plpgsql
security definer
set search_path to 'public'
as $$
begin
  if p_kind = 'reminder' then
    perform public.notify_reminder_if_needed(p_task_id);
  else
    perform public.notify_overdue_if_needed(p_task_id);
  end if;
  perform public.cancel_job_for_task(p_task_id, p_kind);
end
$$;

revoke execute on function public.run_task_job(text, text) from public, anon, authenticated;

create or replace function public.schedule_task_jobs()
returns trigger
language plpgsql
security definer
set search_path to 'public'
as $$
declare jobid bigint;
        ts_utc timestamp;
        m int; h int; dom int; mon int;
        cron_text text;
        grace interval := interval '1 minutes';
begin
  -- Always clear prior jobs for this task
  perform public.cancel_all_jobs_for_task(NEW.task_id);

  -- Skip if incomplete info or already completed
  if NEW.user_id is null or NEW.due_date is null then return NEW; end if;
  if coalesce(NEW.status,'') = 'completed' then return NEW; end if;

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
$$;
