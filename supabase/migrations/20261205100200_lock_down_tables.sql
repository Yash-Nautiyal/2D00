-- Close what the public anon key (shipped inside the app) can reach directly.

-- 1. task_tags had RLS off: anyone could read every task's tag links (tag ids are the tag
--    names) or delete them all through the REST API. Rows now follow their task's owner.
alter table public.task_tags enable row level security;

create policy task_tags_own on public.task_tags for all to authenticated
  using (exists (select 1 from public.tasks t
                 where t.task_id = task_tags.task_id and t.user_id = auth.uid()))
  with check (exists (select 1 from public.tasks t
                      where t.task_id = task_tags.task_id and t.user_id = auth.uid()));

-- 2. user_device_tokens had RLS off: anyone could list every user's push token, delete them,
--    or point another user's id at their own device and receive that user's reminders.
--    send-fcm reads this table with the service role, which RLS does not limit.
--
--    Rows with no user come from the app saving its token before sign-in (server-issues #8).
--    No push can reach them, and under RLS nobody could ever claim them, so remove them.
--    The app saves the token again, with the user, right after sign-in.
delete from public.user_device_tokens where user_id is null;

alter table public.user_device_tokens enable row level security;

create policy user_device_tokens_own on public.user_device_tokens for all to authenticated
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

-- 3. Server-only SECURITY DEFINER helpers were executable by anyone (PUBLIC, anon,
--    authenticated) as RPCs: cancel any user's reminders, fire their pushes, or run the
--    overdue sweep over every user. Only triggers and pg_cron (as postgres) call them.
revoke execute on function
  public.cancel_all_jobs_for_task(text),
  public.cancel_job_for_task(text, text),
  public.cancel_overdue_job_for_task(text),
  public.mark_tasks_overdue_pending(),
  public.notify_overdue_if_needed(text),
  public.notify_reminder_if_needed(text)
from public, anon, authenticated;
