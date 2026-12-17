-- Migration B (docs/backend-sync-plan.md): sync_push and sync_pull.
-- Both run as the caller (security invoker), so RLS on tasks still applies.

-- Push the phone's changes. Last write wins on updated_at (the phone's edit time).
-- Each change: {id, title, description, dueDate, priority, status, completedAt,
--               subtasks, tags, updatedAt, deleted}
-- accepted = false: the server copy is newer, or the id belongs to another user.
-- Bad input raises, and the whole call writes nothing.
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

    insert into tasks as t (
      task_id, user_id, title, description, due_date, priority, status,
      completed_at, subtasks, tags, updated_at, deleted_at)
    values (
      c->>'id', uid, c->>'title', c->>'description', (c->>'dueDate')::timestamptz,
      c->>'priority',
      -- status stays until migration C; completed_at is the truth.
      case when c->>'completedAt' is not null then 'completed'
           else coalesce(nullif(c->>'status', 'completed'), 'todo') end,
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
      status       = excluded.status,
      completed_at = excluded.completed_at,
      subtasks     = excluded.subtasks,
      tags         = excluded.tags,
      updated_at   = excluded.updated_at,
      deleted_at   = excluded.deleted_at
    -- Another user's id, or an older edit: skipped, not an error.
    where t.user_id = uid and excluded.updated_at > t.updated_at;

    get diagnostics n = row_count;
    task_id := c->>'id';
    accepted := n > 0;
    return next;
  end loop;
end
$$;

-- Rows the caller has not seen. Deleted rows included, so the phone removes them.
-- The phone repeats with the last synced_at until it gets fewer than 1000 rows.
create or replace function public.sync_pull(since timestamptz)
returns setof public.tasks
language sql
stable
security invoker
set search_path = public
as $$
  select * from tasks
  where user_id = auth.uid() and synced_at > since
  order by synced_at
  limit 1000;
$$;

revoke all on function public.sync_push(jsonb) from public, anon;
revoke all on function public.sync_pull(timestamptz) from public, anon;
grant execute on function public.sync_push(jsonb) to authenticated;
grant execute on function public.sync_pull(timestamptz) to authenticated;

-- A soft-deleted task must not send reminders. The schedule trigger re-creates jobs on
-- the same update, and AFTER triggers fire in name order, so this name sorts after it.
create or replace function public.cancel_jobs_if_deleted()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if new.deleted_at is not null then
    perform cancel_all_jobs_for_task(new.task_id);
  end if;
  return null;
end
$$;

create trigger trg_tasks_zz_cancel_jobs_if_deleted
  after insert or update on public.tasks
  for each row execute function public.cancel_jobs_if_deleted();

-- The old read RPC hides soft-deleted tasks (builds before offline sync).
create or replace function public.get_user_tasks(uid uuid)
returns jsonb
language sql
as $$
  select coalesce(
    jsonb_agg(
      jsonb_build_object(
        'id',          task_id,
        'title',       title,
        'description', description,
        'dueDate',     due_date,
        'priority',    priority,
        'status',      status,
        'completedAt', completed_at,
        'subtasks', (
          select jsonb_agg(
            jsonb_build_object(
              'id',          subtask_id,
              'title',       title,
              'isCompleted', completed
            )
          ) from subtasks where task_id = tasks.task_id
        ),
        'tags', (
          select array_agg(tags.name)
          from task_tags
          join tags on tags.tag_id = task_tags.tag_id
          where task_tags.task_id = tasks.task_id
        )
      )
    ), '[]'::jsonb)
  from tasks
  where user_id = auth.uid() and deleted_at is null;
$$;
