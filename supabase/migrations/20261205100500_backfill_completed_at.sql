-- Fill completed_at for tasks finished before the tasks_set_completed_at trigger existed
-- (server-issues #6). Uses the due date, or created_at when there is none, never later than now.
-- Sets only completed_at: the cron scheduling trigger does not fire, and set_pending_if_past_due
-- fires but changes nothing because completed_at is no longer null.

update public.tasks
set completed_at = least(coalesce(due_date, created_at), now())
where lower(coalesce(status, '')) in ('completed', 'complete', 'done')
  and completed_at is null;
