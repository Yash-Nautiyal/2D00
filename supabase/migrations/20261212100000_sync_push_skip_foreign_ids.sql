-- Fix for migration B: a push holding another user's task id raised an RLS error
-- ("new row violates row-level security policy (USING expression)") and aborted the
-- whole batch. Now that change comes back accepted = false and the rest still apply.

-- Says only whether the id is taken by someone else; never returns their data.
create or replace function public.task_id_owned_by_other(tid text)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (select 1 from tasks where task_id = tid and user_id is distinct from auth.uid());
$$;
revoke all on function public.task_id_owned_by_other(text) from public, anon;
grant execute on function public.task_id_owned_by_other(text) to authenticated;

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
    -- An older edit: skipped, not an error.
    where t.user_id = uid and excluded.updated_at > t.updated_at;

    get diagnostics n = row_count;
    task_id := c->>'id';
    accepted := n > 0;
    return next;
  end loop;
end
$$;
