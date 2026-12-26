-- The four RPCs that take `uid` now use auth.uid() and ignore the argument.
-- Names and arguments stay the same, so installs already on the Play Store keep working.
--
-- They were not exploitable before: they run as the caller (SECURITY INVOKER) and RLS on
-- tasks, subtasks and tags rejects another user's id. This removes the reliance on that.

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
  where user_id = auth.uid();
$$;

create or replace function public.add_task(uid uuid, t jsonb)
returns void
language plpgsql
as $$
begin
  insert into tasks (task_id, user_id, title, description, due_date, priority, status)
  values (t->>'id', auth.uid(), t->>'title', t->>'description',
          (t->>'dueDate')::timestamptz, t->>'priority', t->>'status');

  insert into subtasks (subtask_id, task_id, title, completed)
  select st->>'id', t->>'id', st->>'title', (st->>'isCompleted')::bool
  from jsonb_array_elements(t->'subtasks') st;

  insert into tags (tag_id, user_id, name)
  select distinct tg, auth.uid(), tg
  from jsonb_array_elements_text(t->'tags') as tg
  on conflict do nothing;

  insert into task_tags (task_id, tag_id)
  select t->>'id', tg
  from jsonb_array_elements_text(t->'tags') as tg
  on conflict do nothing;
end;
$$;

create or replace function public.update_task(uid uuid, t jsonb, delete_missing boolean default false)
returns void
language plpgsql
as $$
declare
  incoming_ids text[] := array(
    select (st->>'id')::text from jsonb_array_elements(t->'subtasks') st
  );
begin
  insert into tasks (task_id, user_id, title, description, due_date, priority, status)
  values (t->>'id', auth.uid(), t->>'title', t->>'description',
          (t->>'dueDate')::timestamptz, t->>'priority', t->>'status')
  on conflict (task_id) do update set
    title       = excluded.title,
    description = excluded.description,
    due_date    = excluded.due_date,
    priority    = excluded.priority,
    status      = excluded.status;

  insert into subtasks (subtask_id, task_id, title, completed)
  select st->>'id', t->>'id', st->>'title', (st->>'isCompleted')::bool
  from jsonb_array_elements(t->'subtasks') st
  on conflict (subtask_id) do update set
    title     = excluded.title,
    completed = excluded.completed;

  if delete_missing then
    delete from subtasks
    where task_id = t->>'id'
      and subtask_id <> all (incoming_ids);
  end if;

  delete from task_tags where task_id = t->>'id';

  insert into tags (tag_id, user_id, name)
  select distinct tg, auth.uid(), tg
  from jsonb_array_elements_text(t->'tags') tg
  on conflict do nothing;

  insert into task_tags (task_id, tag_id)
  select t->>'id', tg
  from jsonb_array_elements_text(t->'tags') tg
  on conflict do nothing;
end;
$$;

create or replace function public.delete_task(uid uuid, tid text)
returns void
language sql
as $$
  delete from tasks where user_id = auth.uid() and task_id = tid;
$$;
