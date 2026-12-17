-- Migration D (docs/backend-sync-plan.md): one sync path left.
-- Apply only after every app build in use calls sync_push / sync_pull (work order step 4).
-- Builds that still call the old RPCs stop working after this.

-- Old RPCs and their dead overloads.
drop function public.get_user_tasks(uuid);
drop function public.add_task(uuid, jsonb);
drop function public.update_task(uuid, jsonb, boolean);
drop function public.delete_task(text);
drop function public.delete_task(uuid);
drop function public.delete_task(uuid, text);
drop function public.update_task_status(text, text);
drop function public.update_task_status(uuid, uuid, text);
drop function public.set_subtask_status(text, boolean);
drop function public.update_subtask_status(text, boolean);
drop function public.update_subtask_status(uuid, uuid, boolean);
drop function public.delete_subtask(text);
drop function public.delete_subtask(uuid, uuid);

-- Subtasks and tags live in tasks.subtasks / tasks.tags now. Dropping the tables
-- drops their mirror triggers too. Tag colors were never read by the app.
drop table public.task_tags;
drop table public.subtasks;
drop table public.tags;
drop function public.mirror_task_children();
drop function public.task_children_json(text);

-- Soft-deleted tasks stay 30 days so every device pulls the delete, then go.
select cron.schedule(
  'purge_deleted_tasks',
  '0 3 * * *',
  $$delete from public.tasks where deleted_at < now() - interval '30 days'$$
);
