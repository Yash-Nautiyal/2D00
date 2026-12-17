# Backend plan: from RPCs to offline sync

Written 7 Dec 2026. This plan covers the server side of steps 3–7 in `data-and-offline-plan.md`, section 3. Step 1 (server prep) is done on the new project (`maexmzsketbzhdpdnahs`, Mumbai).

## Where we are

- `tasks` holds one row per task. Subtasks and tags live in three more tables: `subtasks`, `tags` and `task_tags`.
- The app talks through 7 RPCs: `get_user_tasks`, `add_task`, `update_task`, `delete_task`, `update_task_status`, `set_subtask_status` and `delete_subtask`.
- `tasks.updated_at` is set by a trigger to the server's `now()` on every change. `deleted_at` exists but nothing uses it.
- `status` is a string: `todo`, `in-progress`, `completed`, or `pending` for overdue. A cron job rewrites overdue tasks to `pending` every minute.
- Pushes:
  - per-task pg_cron jobs call `send-fcm` for reminders and overdue alerts;
  - `daily-digest` sends a summary at 08:00 IST.
- Only the new app version uses this project. Old Play Store installs use the old project, so we can change this one freely. The one rule is that the app must keep working after each step.

## Where we're going

- **One task = one row = one sync unit.** Subtasks become `jsonb` and tags become `text[]`, both inside the row.
- **Two RPCs:**
  - `sync_push(changes)` writes many tasks in one call;
  - `sync_pull(since)` returns every row that changed since the last pull, deleted rows included.
- **Done is `completed_at`.** Late and upcoming are worked out on the phone from `due_date`. The `status` column, the overdue cron and the `pending` value go away.
- **Delete is soft.** A delete sets `deleted_at`. A nightly job removes those rows for good after 30 days.
- **Realtime is only a nudge.** The phone runs a pull on any change event and never applies the payload directly.

## Two timestamps, not one

Last-write-wins needs the time the **user** made the edit. The phone sets that, and it must survive the trip to the server.

The pull cursor needs the time the **server** saved the row. Phone clocks drift, and a cursor based on them would skip rows.

So:

| Column | Set by | Used for |
|---|---|---|
| `updated_at` | the phone, sent in the push | Last-write-wins: the server keeps the incoming row only if its `updated_at` is newer |
| `synced_at` (new) | a trigger, always the server's `now()` | `sync_pull(since)` filters on `synced_at > since` |

The current `touch_updated_at` trigger overwrites `updated_at` on every change. It has to move to `synced_at`.

Two transactions can commit out of order, so a row can land with a `synced_at` just before a cursor the phone already passed. To cover that, the phone pulls from `last_cursor - 1 minute`. Pulling a row twice is harmless.

## Migrations, in order

Each one is a file in `supabase/migrations/`. Each needs your OK before it is applied, and a backup first.

### A. `sync_shape`: columns and backfill (app step 3)

Adds only. Nothing the current app uses changes.

```sql
alter table tasks
  add column subtasks  jsonb  not null default '[]',
  add column tags      text[] not null default '{}',
  add column synced_at timestamptz not null default now(),
  add constraint subtasks_is_array check (jsonb_typeof(subtasks) = 'array'),
  add constraint subtasks_max     check (jsonb_array_length(subtasks) <= 100),
  add constraint tags_max         check (cardinality(tags) <= 20);
-- copy from the old tables
update tasks t set subtasks = coalesce((select jsonb_agg(jsonb_build_object(
    'id', s.subtask_id, 'title', s.title, 'isCompleted', s.completed) order by s.id)
  from subtasks s where s.task_id = t.task_id), '[]');
update tasks t set tags = coalesce((select array_agg(tt.tag_id order by tt.id)
  from task_tags tt where tt.task_id = t.task_id), '{}');
create index tasks_user_synced on tasks (user_id, synced_at);
```

- **Triggers:**
  - `touch_synced_at` sets `synced_at = now()` on every insert and update;
  - `touch_updated_at` keeps its job only when the phone didn't send a value, so the old RPCs still work;
  - `touch_parent_task`, which touches the task when a subtask or tag link changes, also bumps `synced_at`.
- **Mirror trigger, removed in migration D:** while the old RPCs still write to `subtasks` and `task_tags`, keep `tasks.subtasks` and `tasks.tags` in step with them. Without it, a phone on the new sync code would pull stale subtasks.

### B. `sync_rpcs`: push and pull (app steps 3 and 4)

```sql
create function sync_push(changes jsonb)
returns table (task_id text, accepted boolean)
language plpgsql security invoker set search_path = public as $$
  -- for each element: {id, title, description, dueDate, priority, completedAt,
  --                    subtasks, tags, updatedAt, deleted}
  -- insert ... values (..., user_id := auth.uid(), deleted_at := case when deleted then updatedAt end)
  -- on conflict (task_id) do update set ...
  --   where tasks.user_id = auth.uid()
  --     and excluded.updated_at > tasks.updated_at
  -- accepted = a row was written; false means the server copy is newer (or not yours)
$$;

create function sync_pull(since timestamptz)
returns setof tasks
language sql stable security invoker set search_path = public as $$
  select * from tasks
  where user_id = auth.uid() and synced_at > since
  order by synced_at
  limit 1000;  -- the phone repeats with the last synced_at until it gets fewer than 1000 rows
$$;
```

- **Security invoker:** RLS still applies.
- **`task_id` is unique across all users.** If someone pushes another user's id, `sync_push` checks it first with `task_id_owned_by_other()` (security definer, returns only true/false) and returns `accepted = false`. It is never a write. The `where` filter alone isn't enough: RLS raises on the conflicting row before `where` runs, which would abort the whole batch (fixed in `20261212100000_sync_push_skip_foreign_ids.sql`).
- **Input is checked at the trust boundary:**
  - at most 500 changes per call;
  - `title` must not be empty;
  - the subtask and tag limits come from migration A.
- **Realtime:** `tasks` is already in the `supabase_realtime` publication, and soft delete makes every change an UPDATE. The phone subscribes with the filter `user_id=eq.<uid>`. Nothing to change on the server.

### C. `completed_at_only`: drop `status` (app step 5)

Apply it only after the app version that stops reading `status` is the only one using this project.

1. Drop the triggers `trg_tasks_set_pending_if_past_due` and `trg_tasks_set_completed_at`. The phone now sets `completed_at` itself.
2. Unschedule `tasks_overdue_to_pending_every_min` and drop `mark_tasks_overdue_pending()`.
3. Rewrite `notify_*_if_needed` to test `completed_at is null` instead of `status`.
4. Update `daily-digest`:
   - open means `completed_at is null`;
   - overdue means `due_date < now()`;
   - it skips rows with `deleted_at`.
5. `alter table tasks drop column status;`

### D. `drop_old_api`: remove the old path (end of app step 4)

Apply it after the app no longer calls any old RPC.

- Drop the old RPCs: `get_user_tasks`, `add_task`, `update_task`, `delete_task`, `update_task_status`, `set_subtask_status`, `delete_subtask`, and the dead overloads.
- Drop the tables `subtasks`, `task_tags` and `tags`, with their triggers. Tag colors are never read by the app. This also fixes the shared-tag bug: tags are per task now.
- Drop the mirror trigger from migration A.
- Schedule the purge: `delete from tasks where deleted_at < now() - interval '30 days'`, daily.

### E. Reminders (app step 6): option 1 chosen and applied

Applied as `20261216100000_local_reminders.sql`: adds `tasks.remind` and drops the per-task jobs, `notify_*`, `run_task_job` and both tables. Unlike the table below, the digest cron, `user_device_tokens` and Firebase stay for the 08:00 digest.


The plan says reminders fire on the phone, with no network. If the server keeps sending its pushes, every reminder arrives twice. Pick one option:

| Option | Server change | Effect |
|---|---|---|
| **1. Phone only** (recommended) | Drop `schedule_task_jobs`, `task_due_jobs`, `run_task_job`, `notify_*`, `task_notification_log`, the `send-fcm` function and the digest cron. `user_device_tokens` and Firebase are no longer needed. | Works offline. Much less server code. A task added on device A only reminds on device B after B syncs. |
| **2. Server only** | Keep everything as is. Fix the token takeover for shared phones (`claim_device_token` RPC). | Every device gets the push. No reminders offline. |
| **3. Both, server as backup** | The server sends only if the phone hasn't reported the reminder as shown. Needs a "seen" write from the phone. | The most code, for little gain in a one-person app. |

### F. `profiles`: settings sync (app step 7): skipped

```sql
create table profiles (
  user_id    uuid primary key references auth.users on delete cascade,
  settings   jsonb not null default '{}',
  updated_at timestamptz not null,
  synced_at  timestamptz not null default now()
);
-- RLS: user_id = auth.uid(); same last-write-wins rule as tasks
```

## What stays

- **Auth, RLS on `tasks`, and the `delete_user_account` function.** The cascade from `auth.users` still removes everything, because `tasks` is the only table left.
- **`run_task_job` and the Vault secret**, if option 2 or 3 is chosen for reminders.

## Order with the app

| App step | Server before it | Server after it |
|---|---|---|
| 2. Read offline | nothing | nothing |
| 3. Write offline | A, B | — |
| 4. Delta pull, realtime nudge | (B already done) | D |
| 5. `completed_at` only | — | C |
| 6. Local reminders | — | E, per your choice |
| 7. Settings sync | F | — |

C and D both wait for the matching app version. For the first release we can ship steps 3–5 together, and then apply A–D together before release.

## Old project

It keeps serving old installs unchanged until it is paused (move doc, step 8). The security fixes from `server-step1-review.md` are still worth applying there, at least `fix_cron_injection`. Ask your friend first.
