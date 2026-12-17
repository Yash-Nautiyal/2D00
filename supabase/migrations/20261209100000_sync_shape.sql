-- Migration A (docs/backend-sync-plan.md): one row = one task, ready for sync.
-- Additive: the old RPCs keep working.
--
-- subtasks / tags: the task's children as columns, so a push or pull is one row.
-- synced_at:       server time of the last write, the pull cursor. Set by trigger only.
-- updated_at:      from now on the phone's edit time (last-write-wins); the server
--                  stamps now() only when a writer leaves it unchanged (old RPCs).

alter table public.tasks
  add column subtasks  jsonb  not null default '[]',
  add column tags      text[] not null default '{}',
  add column synced_at timestamptz not null default now(),
  add constraint subtasks_is_array check (jsonb_typeof(subtasks) = 'array'),
  add constraint subtasks_max      check (jsonb_array_length(subtasks) <= 100),
  add constraint tags_max          check (cardinality(tags) <= 20);

-- Children as the old tables hold them. Tag names, as get_user_tasks returns them.
create or replace function public.task_children_json(tid text, out subtasks jsonb, out tags text[])
language sql
stable
security definer
set search_path = public
as $$
  select
    coalesce((select jsonb_agg(jsonb_build_object(
                'id', s.subtask_id, 'title', s.title, 'isCompleted', coalesce(s.completed, false))
                order by s.id)
              from subtasks s where s.task_id = tid), '[]'),
    coalesce((select array_agg(tg.name order by tt.id)
              from task_tags tt join tags tg on tg.tag_id = tt.tag_id
              where tt.task_id = tid), '{}');
$$;
revoke all on function public.task_children_json(text) from public, anon, authenticated;

-- Backfill. No status/due_date change, so no job or status trigger fires.
update public.tasks t
set (subtasks, tags) = (select c.subtasks, c.tags from public.task_children_json(t.task_id) c);

create index tasks_user_synced on public.tasks (user_id, synced_at);

-- synced_at: every insert and update.
create or replace function public.touch_synced_at()
returns trigger
language plpgsql
as $$
begin
  new.synced_at := now();
  return new;
end
$$;

create trigger trg_tasks_touch_synced_at
  before insert or update on public.tasks
  for each row execute function public.touch_synced_at();

-- updated_at: keep the phone's value; stamp now() when the writer didn't set one.
create or replace function public.touch_updated_at()
returns trigger
language plpgsql
as $$
begin
  if new.updated_at is not distinct from old.updated_at then
    new.updated_at := now();
  end if;
  return new;
end
$$;

-- Mirror (temporary, dropped in migration D): while the old RPCs write the subtasks and
-- task_tags tables, copy them into tasks.subtasks / tasks.tags. It replaces
-- touch_parent_task: the copy is itself an update, so the task's timestamps move too.
create or replace function public.mirror_task_children()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare tid text;
begin
  if tg_op = 'DELETE' then tid := old.task_id; else tid := new.task_id; end if;
  update tasks t set subtasks = c.subtasks, tags = c.tags
  from task_children_json(tid) c
  where t.task_id = tid;
  return null;
end
$$;

drop trigger trg_subtasks_touch_task on public.subtasks;
drop trigger trg_task_tags_touch_task on public.task_tags;
drop function public.touch_parent_task();

create trigger trg_subtasks_mirror
  after insert or update or delete on public.subtasks
  for each row execute function public.mirror_task_children();

create trigger trg_task_tags_mirror
  after insert or update or delete on public.task_tags
  for each row execute function public.mirror_task_children();
