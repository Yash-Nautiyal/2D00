-- Sync columns for the offline work (plan step 3 and 4). Additive only: the app ignores them.
--
-- updated_at: server time of the last change, for "what changed since" pulls.
--   Existing rows get the time this migration runs.
-- deleted_at: soft delete. Nothing sets it yet.

alter table public.tasks
  add column updated_at timestamptz not null default now(),
  add column deleted_at timestamptz;

create or replace function public.touch_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at := now();
  return new;
end
$$;

create trigger trg_tasks_touch_updated_at
  before update on public.tasks
  for each row execute function public.touch_updated_at();

-- A subtask or tag change is a change to its task (one task = one sync unit), so bump the task.
-- `updated_at < now()` skips the bump when the task row was already written in this
-- transaction (update_task), which also avoids extra realtime events.
create or replace function public.touch_parent_task()
returns trigger
language plpgsql
as $$
declare tid text;
begin
  if tg_op = 'DELETE' then tid := old.task_id; else tid := new.task_id; end if;
  update public.tasks set updated_at = now()
  where task_id = tid and updated_at < now();
  return null;
end
$$;

create trigger trg_subtasks_touch_task
  after insert or update or delete on public.subtasks
  for each row execute function public.touch_parent_task();

create trigger trg_task_tags_touch_task
  after insert or update or delete on public.task_tags
  for each row execute function public.touch_parent_task();
