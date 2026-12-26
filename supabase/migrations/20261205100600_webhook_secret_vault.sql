-- Move the webhook secret and the project URL out of SQL and into Supabase Vault.
-- The secret was written in plain text in notify_*_if_needed and in the daily digest cron job.
-- Reading the URL from Vault too means a move to another project only changes two Vault values.
--
-- Before applying, run once in the SQL Editor (never put the values in a file):
--   select vault.create_secret('<new secret>', 'task_webhook_secret');
--   select vault.create_secret('https://<project-ref>.supabase.co', 'project_url');
-- and set the same new secret as TASK_WEBHOOK_SECRET in Edge Functions -> Secrets
-- (send-fcm and daily-digest both read it). Bodies are otherwise unchanged.

create or replace function public.vault_value(p_name text)
returns text
language sql
stable
security definer
set search_path to ''
as $$
  select decrypted_secret from vault.decrypted_secrets where name = p_name;
$$;

revoke execute on function public.vault_value(text) from public, anon, authenticated;

create or replace function public.notify_overdue_if_needed(p_task_id text)
returns void
language plpgsql
security definer
set search_path to 'public'
as $$
declare
  v_task record;
begin
  select * into v_task from public.tasks t where t.task_id = p_task_id;
  if not found then return; end if;

  -- must be overdue and not completed
  if v_task.due_date is null or v_task.due_date > now() or coalesce(v_task.status,'') = 'completed' then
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
$$;

create or replace function public.notify_reminder_if_needed(p_task_id text)
returns void
language plpgsql
security definer
set search_path to 'public'
as $$
declare
  v_task record;
begin
  select * into v_task from public.tasks where task_id = p_task_id;
  if not found then return; end if;

  -- must belong to a user and have a due time, not completed, and NOT overdue yet
  if v_task.user_id is null or v_task.due_date is null then return; end if;
  if coalesce(v_task.status,'') = 'completed' then return; end if;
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
$$;

-- create or replace keeps grants, but restate the lock-down in case this runs on its own.
revoke execute on function
  public.notify_overdue_if_needed(text),
  public.notify_reminder_if_needed(text)
from public, anon, authenticated;

-- Same name replaces the existing job; the command no longer holds the secret.
select cron.schedule('daily_digest_0800_ist', '30 2 * * *', $cron$
  select net.http_post(
    url := public.vault_value('project_url') || '/functions/v1/daily-digest',
    headers := jsonb_build_object('x-task-webhook', public.vault_value('task_webhook_secret')),
    body := '{}'::jsonb
  );
$cron$);
