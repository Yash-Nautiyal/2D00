-- Baseline: the live schema of the 2DOO Supabase project as it was on 5 Dec 2026.
-- Taken from supabase/schema_dump.sql (read-only catalog query), not from `supabase db dump`.
-- It is already applied on the live project. Never run it there; it is here so a fresh
-- project can be rebuilt and later migrations can be read against it.
--
-- Left out: Supabase's default table grants to anon/authenticated/service_role and the per-task
-- reminder_/overdue_ pg_cron jobs (the schedule_task_jobs trigger creates them at runtime).
-- The webhook secret (notify_*_if_needed, daily digest job) is redacted; never commit it.

create extension if not exists pg_cron with schema pg_catalog;
create extension if not exists pg_net with schema extensions;
create extension if not exists pgcrypto with schema extensions;
create extension if not exists "uuid-ossp" with schema extensions;

-- ─── Tables ─────────────────────────────────────────────────────────────────

create table public.tasks (
  id           serial primary key,
  task_id      text not null unique,
  user_id      uuid references auth.users(id) on delete cascade,
  title        text not null,
  description  text,
  due_date     timestamptz,
  priority     text,
  status       text,
  completed_at timestamptz,
  is_repeat    boolean default false,
  repeat_date  timestamptz,
  created_at   timestamptz default timezone('utc'::text, now())
);
create index tasks_user_id_idx on public.tasks using btree (user_id);
create index tasks_repeat_date_idx on public.tasks using btree (repeat_date);
create index idx_tasks_due_incomplete on public.tasks using btree (due_date) where (completed_at is null);

create table public.subtasks (
  id           serial primary key,
  subtask_id   text not null unique,
  task_id      text references public.tasks(task_id) on delete cascade,
  title        text not null,
  completed    boolean default false,
  completed_at timestamptz
);

create table public.tags (
  id      serial primary key,
  tag_id  text not null unique,
  user_id uuid references auth.users(id) on delete cascade,
  name    text not null,
  color   text
);

create table public.task_tags (
  id      serial primary key,
  task_id text references public.tasks(task_id) on delete cascade,
  tag_id  text references public.tags(tag_id) on delete cascade
);
create index idx_task_tags_task_id on public.task_tags using btree (task_id);
create index idx_task_tags_tag_id on public.task_tags using btree (tag_id);

create table public.user_device_tokens (
  fcm_token text primary key,
  user_id   uuid references auth.users(id) on delete cascade
);

create table public.task_due_jobs (
  task_id  text not null,
  job_kind text not null default 'overdue'::text
           check (job_kind = any (array['overdue'::text, 'reminder'::text])),
  job_id   bigint not null,
  primary key (task_id, job_kind)
);

create table public.task_notification_log (
  task_id    text not null,
  notif_type text not null
             check (notif_type = any (array['overdue'::text, 'daily'::text, 'reminder'::text])),
  sent_at    timestamptz not null default now(),
  primary key (task_id, notif_type)
);

-- ─── Row level security ─────────────────────────────────────────────────────
-- task_tags and user_device_tokens have RLS OFF in the live project.
-- task_due_jobs and task_notification_log have RLS on with no policies (clients denied).

alter table public.tasks enable row level security;
alter table public.subtasks enable row level security;
alter table public.tags enable row level security;
alter table public.task_due_jobs enable row level security;
alter table public.task_notification_log enable row level security;

create policy tasks_select_own on public.tasks for select using (user_id = auth.uid());
create policy tasks_insert_own on public.tasks for insert with check (user_id = auth.uid());
create policy tasks_update_own on public.tasks for update
  using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy tasks_delete_own on public.tasks for delete using (user_id = auth.uid());

create policy tags_select_own on public.tags for select using (user_id = auth.uid());
create policy tags_insert_own on public.tags for insert with check (user_id = auth.uid());
create policy tags_update_own on public.tags for update
  using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy tags_delete_own on public.tags for delete using (user_id = auth.uid());

create policy subtasks_select_own on public.subtasks for select
  using (exists (select 1 from public.tasks t where t.task_id = subtasks.task_id and t.user_id = auth.uid()));
create policy subtasks_insert_own on public.subtasks for insert
  with check (exists (select 1 from public.tasks t where t.task_id = subtasks.task_id and t.user_id = auth.uid()));
create policy subtasks_update_own on public.subtasks for update
  using (exists (select 1 from public.tasks t where t.task_id = subtasks.task_id and t.user_id = auth.uid()))
  with check (exists (select 1 from public.tasks t where t.task_id = subtasks.task_id and t.user_id = auth.uid()));
create policy subtasks_delete_own on public.subtasks for delete
  using (exists (select 1 from public.tasks t where t.task_id = subtasks.task_id and t.user_id = auth.uid()));

-- ─── App RPCs (all SECURITY INVOKER) ────────────────────────────────────────

CREATE OR REPLACE FUNCTION public.get_user_tasks(uid uuid)
 RETURNS jsonb
 LANGUAGE sql
AS $function$select coalesce(
    jsonb_agg(
      jsonb_build_object(
        'id',         task_id,
        'title',      title,
        'description',description,
        'dueDate',    due_date,
        'priority',   priority,
        'status',     status,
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
  where user_id = uid;$function$;

CREATE OR REPLACE FUNCTION public.add_task(uid uuid, t jsonb)
 RETURNS void
 LANGUAGE plpgsql
AS $function$
begin
  insert into tasks (task_id, user_id, title, description,
                     due_date, priority, status)
  values (t->>'id', uid, t->>'title', t->>'description',
          (t->>'dueDate')::timestamptz,
          t->>'priority', t->>'status');

  -- subtasks
  insert into subtasks(subtask_id, task_id, title, completed)
  select st->>'id', t->>'id', st->>'title', (st->>'isCompleted')::bool
  from jsonb_array_elements(t->'subtasks') st;

  -- tags & pivot  (✅ fixed)
  insert into tags(tag_id, user_id, name)
  select distinct tg, uid, tg
  from jsonb_array_elements_text(t->'tags') as tg
  on conflict do nothing;

  insert into task_tags(task_id, tag_id)
  select t->>'id', tg
  from jsonb_array_elements_text(t->'tags') as tg
  on conflict do nothing;
end;
$function$;

CREATE OR REPLACE FUNCTION public.update_task(uid uuid, t jsonb, delete_missing boolean DEFAULT false)
 RETURNS void
 LANGUAGE plpgsql
AS $function$
declare
  -- collect the subtask ids the client just sent
  incoming_ids text[] := array(
    select (st->>'id')::text
    from   jsonb_array_elements(t->'subtasks') st
  );
begin
  ---------------------------------------------------------------------------
  -- 1.  TASK  ▸ UPSERT (insert if new, update if existing)
  ---------------------------------------------------------------------------
  insert into tasks (task_id, user_id, title, description,
                     due_date, priority, status)
  values ( t->>'id',
           uid,
           t->>'title',
           t->>'description',
           (t->>'dueDate')::timestamptz,
           t->>'priority',
           t->>'status')
  on conflict (task_id) do update set
    title       = excluded.title,
    description = excluded.description,
    due_date    = excluded.due_date,
    priority    = excluded.priority,
    status      = excluded.status;

  ---------------------------------------------------------------------------
  -- 2.  SUBTASKS ▸ one UPSERT per element
  ---------------------------------------------------------------------------
  insert into subtasks(subtask_id, task_id, title, completed)
  select  st->>'id',
          t->>'id',
          st->>'title',
          (st->>'isCompleted')::bool
  from    jsonb_array_elements(t->'subtasks') st
  on conflict (subtask_id) do update set
    title     = excluded.title,
    completed = excluded.completed;

  ---------------------------------------------------------------------------
  -- 3.  Optionally delete subtasks the client removed
  ---------------------------------------------------------------------------
  if delete_missing then
    delete from subtasks
    where task_id   = t->>'id'
      and subtask_id <> all (incoming_ids);
  end if;

  ---------------------------------------------------------------------------
  -- 4.  TAGS ▸ rebuild pivot rows
  ---------------------------------------------------------------------------
  delete from task_tags where task_id = t->>'id';

  insert into tags(tag_id, user_id, name)
  select distinct tg, uid, tg
  from   jsonb_array_elements_text(t->'tags') tg
  on conflict do nothing;

  insert into task_tags(task_id, tag_id)
  select t->>'id', tg
  from   jsonb_array_elements_text(t->'tags') tg
  on conflict do nothing;
end;
$function$;

CREATE OR REPLACE FUNCTION public.delete_task(uid uuid, tid text)
 RETURNS void
 LANGUAGE sql
AS $function$
  delete from tasks where user_id = uid and task_id = tid;
$function$;

CREATE OR REPLACE FUNCTION public.update_task_status(tid text, new_status text)
 RETURNS void
 LANGUAGE plpgsql
AS $function$begin
  -- Update the task status
  update tasks
  set status = new_status
  where task_id = tid;

  -- Auto-update subtasks based on task status
  if new_status = 'completed' then
    update subtasks
    set completed = true
    where task_id = tid;
  end if;
end;$function$;

CREATE OR REPLACE FUNCTION public.set_subtask_status(p_sid text, p_completed boolean)
 RETURNS integer
 LANGUAGE plpgsql
AS $function$
DECLARE n int;
BEGIN
  UPDATE public.subtasks
  SET completed    = p_completed,
      completed_at = CASE WHEN p_completed THEN now() ELSE NULL END
  WHERE subtask_id = p_sid;

  GET DIAGNOSTICS n = ROW_COUNT;
  RETURN n;
END;
$function$;

CREATE OR REPLACE FUNCTION public.delete_subtask(sid text)
 RETURNS void
 LANGUAGE plpgsql
AS $function$
begin
  delete from subtasks
  where subtask_id = sid;
end;
$function$;

-- ─── Old overloads, not called by the current app ───────────────────────────
-- Several are broken (text = uuid compares, subtasks.user_id does not exist).

CREATE OR REPLACE FUNCTION public.delete_task(tid text)
 RETURNS void
 LANGUAGE plpgsql
AS $function$
begin
  delete from subtasks where task_id = tid;
  delete from task_tags where task_id = tid;
  delete from tasks where task_id = tid;
end;
$function$;

CREATE OR REPLACE FUNCTION public.delete_task(tid uuid)
 RETURNS void
 LANGUAGE plpgsql
AS $function$
begin
  delete from subtasks where task_id = tid;
  delete from task_tags where task_id = tid;
  delete from tasks where task_id = tid;
end;
$function$;

CREATE OR REPLACE FUNCTION public.delete_subtask(uid uuid, sid uuid)
 RETURNS void
 LANGUAGE plpgsql
AS $function$begin
  delete from subtasks
  using tasks
  where subtasks.subtask_id::text = sid::text
    and subtasks.task_id::text = tasks.task_id::text
    and tasks.user_id = uid;
end;$function$;

CREATE OR REPLACE FUNCTION public.update_task_status(uid uuid, tid uuid, status text)
 RETURNS void
 LANGUAGE plpgsql
AS $function$
begin
  update tasks
  set status = status
  where task_id = tid and user_id = uid;
end;
$function$;

CREATE OR REPLACE FUNCTION public.update_subtask_status(p_sid text, p_completed boolean)
 RETURNS void
 LANGUAGE plpgsql
AS $function$
begin
  update public.subtasks
  set completed = p_completed::boolean
  where subtask_id::text = p_sid::text;
end;
$function$;

CREATE OR REPLACE FUNCTION public.update_subtask_status(uid uuid, sid uuid, completed boolean)
 RETURNS void
 LANGUAGE plpgsql
AS $function$
begin
  update subtasks
  set completed = update_subtask_status.completed
  where subtask_id = sid
    and user_id = uid; -- enforce user scoping
end;
$function$;

-- ─── Trigger functions ──────────────────────────────────────────────────────

CREATE OR REPLACE FUNCTION public.tasks_set_completed_at()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
begin
  -- Normalize status to lowercase for comparison
  if tg_op = 'INSERT' then
    if coalesce(lower(new.status), '') in ('completed','complete','done')
       and new.completed_at is null then
      new.completed_at := now();  -- timestamptz in UTC by default
    end if;
    return new;
  end if;

  -- UPDATE
  if tg_op = 'UPDATE' then
    -- Transition to completed ⇒ stamp now
    if coalesce(lower(new.status), '') in ('completed','complete','done')
       and coalesce(lower(old.status), '') not in ('completed','complete','done') then
      new.completed_at := now();
    -- Transition away from completed ⇒ optionally clear the timestamp
    elsif coalesce(lower(old.status), '') in ('completed','complete','done')
       and coalesce(lower(new.status), '') not in ('completed','complete','done') then
      -- Uncomment next line if you want to clear when un-completing:
          new.completed_at := null;
    end if;
    return new;
  end if;

  return new;
end;
$function$;

CREATE OR REPLACE FUNCTION public.set_pending_if_past_due()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
begin
  if new.due_date is not null
     and new.completed_at is null
     and new.due_date <= now()
  then
    new.status := 'pending';
  end if;
  return new;
end;
$function$;

-- ─── Push notification jobs (SECURITY DEFINER, owner postgres) ──────────────

CREATE OR REPLACE FUNCTION public.cancel_job_for_task(p_task_id text, p_kind text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare jid bigint;
begin
  select job_id into jid
  from public.task_due_jobs
  where task_id = p_task_id and job_kind = p_kind
  for update;

  if jid is not null then
    begin
      perform cron.unschedule(jid);
    exception when others then null;
    end;
    delete from public.task_due_jobs
    where task_id = p_task_id and job_kind = p_kind;
  end if;
end$function$;

CREATE OR REPLACE FUNCTION public.cancel_all_jobs_for_task(p_task_id text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  perform public.cancel_job_for_task(p_task_id, 'reminder');
  perform public.cancel_job_for_task(p_task_id, 'overdue');
end$function$;

CREATE OR REPLACE FUNCTION public.cancel_all_jobs_for_task_trg()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
begin
  perform public.cancel_all_jobs_for_task(OLD.task_id);  -- cancels reminder + overdue
  return OLD;  -- required for BEFORE DELETE triggers
end;
$function$;

-- Unused: no trigger calls it, and its `on conflict (task_id)` has no matching unique index.
CREATE OR REPLACE FUNCTION public.cancel_overdue_job_for_task(p_task_id text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare jid bigint;
begin
  select job_id into jid from public.task_due_jobs where task_id = p_task_id;
  if jid is not null then
    perform cron.unschedule(jid);
    delete from public.task_due_jobs where task_id = p_task_id;
  end if;
end; $function$;

CREATE OR REPLACE FUNCTION public.mark_tasks_overdue_pending()
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare changed int;
begin
  update public.tasks t
     set status = 'pending'
   where t.due_date is not null
     and t.completed_at is null
     and t.due_date <= now()
     and coalesce(t.status,'') <> 'pending';

  get diagnostics changed = row_count;
  return changed;
end;
$function$;

CREATE OR REPLACE FUNCTION public.notify_overdue_if_needed(p_task_id text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_task record;
  v_url text := 'https://mdcmhqhxpxlmmbgaaejs.supabase.co/functions/v1/send-fcm'; -- REPLACE
  v_secret text := '<REDACTED>';                              -- REPLACE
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

    -- HTTP v1 edge call via pg_net
  perform net.http_post(
    url := v_url,
    headers := jsonb_build_object(
      'content-type','application/json',
      'x-task-webhook', v_secret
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
end; $function$;

CREATE OR REPLACE FUNCTION public.notify_reminder_if_needed(p_task_id text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare v_task record;
        v_title text;
        v_body  text;
        v_payload jsonb;
        v_resp  jsonb;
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

  v_title := coalesce(v_task.title, 'Task');
  v_body  := format('Due %s',
    to_char(v_task.due_date at time zone 'Asia/Kolkata','DD Mon, HH24:MI')
  );

  v_payload := jsonb_build_object(
    'type','reminder',
    'user_id', v_task.user_id::text,
    'task_id', v_task.task_id,
    'title', 'Reminder: '||v_title,
    'body', v_body
  );

  -- Call the Edge function (HTTP v1) to push FCM
  select net.http_post(
    url := 'https://mdcmhqhxpxlmmbgaaejs.supabase.co/functions/v1/send-fcm',
    headers := jsonb_build_object(
      'content-type','application/json',
      'x-task-webhook','<REDACTED>'
    ),
    body := v_payload
  ) into v_resp;
end$function$;

-- Unused: replaced by schedule_task_jobs (no trigger calls it).
CREATE OR REPLACE FUNCTION public.schedule_overdue_job()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$declare
  ts_utc timestamptz;
  m int; h int; dom int; mon int;
  cron_text text; jobid bigint;
begin
  perform public.cancel_overdue_job_for_task(coalesce(OLD.task_id, NEW.task_id));

  if NEW.user_id is null or NEW.due_date is null or coalesce(NEW.status,'') = 'completed' then
    return NEW;
  end if;

  if NEW.due_date <= now() then
    perform public.notify_overdue_if_needed(NEW.task_id);
    return NEW;
  end if;

  ts_utc := (NEW.due_date + interval '0 minutes') at time zone 'UTC';
  m := extract(minute from ts_utc);
  h := extract(hour   from ts_utc);
  dom := extract(day  from ts_utc);
  mon := extract(month from ts_utc);
  cron_text := format('%s %s %s %s *', m, h, dom, mon);

  select cron.schedule(
    format('overdue_%s', NEW.task_id),
    cron_text,
    format($sql$
      do $job$
      begin
        perform public.notify_overdue_if_needed('%s');
        perform cron.unschedule((select job_id from public.task_due_jobs where task_id = '%s'));
        delete from public.task_due_jobs where task_id = '%s';
      end
      $job$;
    $sql$, NEW.task_id, NEW.task_id, NEW.task_id)
  ) into jobid;

  insert into public.task_due_jobs(task_id, job_id)
  values (NEW.task_id, jobid)
  on conflict (task_id) do update set job_id = excluded.job_id;

  return NEW;
end;$function$;

-- SQL injection: task_id (client text) is pasted into the pg_cron command with %s.
-- Fixed in 20261205100100_fix_cron_injection.sql.
CREATE OR REPLACE FUNCTION public.schedule_task_jobs()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare jobid bigint;
        ts_utc timestamp;
        m int; h int; dom int; mon int;
        cron_text text;
        grace interval := interval '1 minutes';   -- change to '0 minutes' if you want immediate overdue
begin
  -- Always clear prior jobs for this task
  perform public.cancel_all_jobs_for_task(NEW.task_id);

  -- Skip if incomplete info or already completed
  if NEW.user_id is null or NEW.due_date is null then return NEW; end if;
  if coalesce(NEW.status,'') = 'completed' then return NEW; end if;

  ------------------------------------------------------------------
  -- A) REMINDER at due - 1 hour
  ------------------------------------------------------------------
  if NEW.due_date > now() then
    ts_utc := NEW.due_date - interval '1 hour';
    -- If due is <1h away (reminder time already in past), schedule a small catch-up
    if ts_utc <= now() then
      ts_utc := now() + interval '30 seconds';
    end if;

    -- Build one-off cron in UTC: "MI HH DD MM *"
    ts_utc := ts_utc at time zone 'UTC';
    m := extract(minute from ts_utc); h := extract(hour from ts_utc);
    dom := extract(day from ts_utc);  mon := extract(month from ts_utc);
    cron_text := format('%s %s %s %s *', m, h, dom, mon);

    select cron.schedule(
      format('reminder_%s', NEW.task_id),
      cron_text,
      format($sql$
        do $job$
        begin
          perform public.notify_reminder_if_needed('%s');
          perform cron.unschedule((select job_id from public.task_due_jobs where task_id = '%s' and job_kind='reminder'));
          delete from public.task_due_jobs where task_id = '%s' and job_kind='reminder';
        end
        $job$;
      $sql$, NEW.task_id, NEW.task_id, NEW.task_id)
    ) into jobid;

    insert into public.task_due_jobs(task_id, job_kind, job_id)
    values (NEW.task_id, 'reminder', jobid)
    on conflict (task_id, job_kind) do update set job_id = excluded.job_id;
  end if;

  ------------------------------------------------------------------
  -- B) OVERDUE at due + grace (or send now if already overdue)
  ------------------------------------------------------------------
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
      format($sql$
        do $job$
        begin
          perform public.notify_overdue_if_needed('%s');
          perform cron.unschedule((select job_id from public.task_due_jobs where task_id = '%s' and job_kind='overdue'));
          delete from public.task_due_jobs where task_id = '%s' and job_kind='overdue';
        end
        $job$;
      $sql$, NEW.task_id, NEW.task_id, NEW.task_id)
    ) into jobid;

    insert into public.task_due_jobs(task_id, job_kind, job_id)
    values (NEW.task_id, 'overdue', jobid)
    on conflict (task_id, job_kind) do update set job_id = excluded.job_id;
  end if;

  return NEW;
end$function$;

-- ─── Triggers ───────────────────────────────────────────────────────────────

create trigger trg_tasks_cancel_jobs
  before delete on public.tasks
  for each row execute function cancel_all_jobs_for_task_trg();
create trigger trg_tasks_schedule_overdue
  after insert or update of due_date, status, user_id on public.tasks
  for each row execute function schedule_task_jobs();
create trigger trg_tasks_set_completed_at
  before insert or update of status on public.tasks
  for each row execute function tasks_set_completed_at();
create trigger trg_tasks_set_pending_if_past_due
  before insert or update of due_date, completed_at on public.tasks
  for each row execute function set_pending_if_past_due();

-- ─── Realtime ───────────────────────────────────────────────────────────────

alter publication supabase_realtime add table public.tasks;

-- ─── Fixed pg_cron jobs (run as postgres) ───────────────────────────────────

-- 08:00 IST: daily-digest edge function pushes each user a summary.
select cron.schedule('daily_digest_0800_ist', '30 2 * * *', $cron$
    select net.http_post(
      url := 'https://mdcmhqhxpxlmmbgaaejs.supabase.co/functions/v1/daily-digest',
     headers := jsonb_build_object(
        'x-task-webhook','<REDACTED>'
      ),
      body := '{}'::jsonb
    );
$cron$);

-- Every minute: open tasks past their due date get status 'pending' (shown as overdue).
select cron.schedule('tasks_overdue_to_pending_every_min', '* * * * *',
  'select public.mark_tasks_overdue_pending();');
