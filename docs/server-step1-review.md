# Step 1: server review and migrations

Written 5 Dec 2026 from the live schema (`supabase/schema_dump.sql` output). Nothing has been applied yet.

## Findings, worst first

1. **Critical: any signed-up user can run SQL as `postgres`.**
   - `schedule_task_jobs` (trigger on every task insert or update) pastes `task_id` into a pg_cron command with `format('%s')`.
   - `task_id` is text the app sends, and anyone can sign up.
   - A task id that closes the quote runs any SQL as `postgres` when its reminder fires: read every user's data, read the webhook secret, drop tables.
   - Fix: `20261205100100_fix_cron_injection.sql`. Apply this first.
   - Run `supabase/step1_checks.sql` to see whether any odd task id or unknown cron job already exists.
2. **High: `user_device_tokens` has RLS off.** With the public anon key from the app, anyone can:
   - list every user's push token;
   - delete tokens;
   - map another user's id to their own device and receive that user's reminder pushes, which include task titles.
3. **High: `task_tags` has RLS off.** Anyone can read every task-to-tag link (tag ids are the tag names) or delete them all.
4. **Medium: server-only `SECURITY DEFINER` helpers are callable as RPCs** by anon and signed-in users:
   - `cancel_*_job*` cancels any user's reminders;
   - `notify_*_if_needed` sends a user's push;
   - `mark_tasks_overdue_pending` updates every user's tasks.
5. **Medium: the send-fcm webhook secret is written in plain text** in `notify_overdue_if_needed` and `notify_reminder_if_needed`.
   - The baseline file has it redacted.
   - `20261205100600_webhook_secret_vault.sql` moves it to Vault.
   - Rotate it. It is in the exported CSV, and finding 1 means it may already be known.
6. **Data bug: tags are shared between users.**
   - `tags.tag_id` is the tag name and is unique across all users.
   - If user B uses a tag name that user A created first, B's task links to A's row. RLS then hides that row from B, so B's tag disappears.
   - If A deletes their account, B's links are deleted too.
   - Not fixed here: plan step 5 moves tags into the task row (`text[]`), which removes the table.
7. **The 7 app RPCs are not exploitable.**
   - All are `SECURITY INVOKER`, and RLS on `tasks`, `subtasks` and `tags` rejects another user's id or rows.
   - `get_user_tasks`, `add_task`, `update_task` and `delete_task` take `uid` but cannot act on someone else's data, because RLS blocks it.
   - `update_task_status`, `set_subtask_status` and `delete_subtask` rely on RLS for ownership, and RLS covers them.
   - `20261205100300_rpc_use_auth_uid.sql` still switches the four to `auth.uid()`, so they don't depend on RLS alone.
8. **Dead code**, to drop in plan step 4 when the old RPCs go:
   - Six old overloads. Most are already broken: `delete_task(text)`, `delete_task(uuid)`, `delete_subtask(uuid, uuid)`, `update_task_status(uuid, uuid, text)` and both `update_subtask_status`.
   - Two unused job helpers: `schedule_overdue_job` and `cancel_overdue_job_for_task`.
9. **Server-issues #5 is already handled.** The `tasks_set_completed_at` trigger clears `completed_at` when a task is un-ticked.

## Checks output (5 Dec 2026)

- No task id with odd characters, so there is no sign that anyone used finding 1 on rows that still exist.
- **0 per-task cron jobs.** No open task has a future due date right now.
- Two fixed cron jobs:
  - `daily_digest_0800_ist` (`30 2 * * *`, which is 08:00 IST) posts to the `daily-digest` edge function. **The webhook secret is written in plain text in its command.**
  - `tasks_overdue_to_pending_every_min` (`* * * * *`) runs `mark_tasks_overdue_pending()`. This is what stores "overdue" as `pending` (plan item 4).
- 1 completed task has no `completed_at`; its due date is in the future, so the backfill stamps it with now.
- 38 `user_device_tokens` rows have no user. `lock_down_tables` deletes them.
- 0 tasks without a user, and 0 task-tag links to another user's tag (finding 6 has not happened yet).
- 86 `task_notification_log` rows for deleted tasks. They are harmless.

## Edge functions (deployed copies now in `supabase/functions/`)

- **`send-fcm`** sends the reminder and overdue pushes. It is called by `notify_*_if_needed` through pg_net.
  - The webhook secret check runs **only if `TASK_WEBHOOK_SECRET` is set**. pg_net sends no JWT, so the function must be deployed without JWT checks. That leaves the secret as the only lock.
  - If the env var is missing, anyone can send any user (or any token) a push. Check Edge Functions → Secrets.
  - The title lookup filters `tasks.id` (an integer) by `task_id` (text), so it never matches. This is harmless: the SQL caller always sends a title.
  - Every token is written to the function logs.
- **`daily-digest`** has the same optional secret check. It counts tasks by `status` (`completed`, `pending`), so plan step 5 (status reduced to `completed_at`) must update it.
- **`delete_user_account`** is deployed and correct. It checks the caller's JWT, then deletes the auth user, and the FK cascades remove all their data.

## Account deletion cascade

- `tasks`, `tags` and `user_device_tokens` → `auth.users`: `on delete cascade`.
- `subtasks` and `task_tags` → `tasks`: `on delete cascade`. `task_tags` → `tags`: `on delete cascade`.
- The `trg_tasks_cancel_jobs` trigger fires on cascaded deletes too, so pg_cron jobs are cancelled.
- `task_notification_log` has no FK, so its rows stay behind after a task is deleted. They are harmless and can be cleaned later.
- Because of finding 6, deleting a user also removes other users' links to tags with the same name.
- The deployed `delete_user_account` works (see above). The repo copy has been replaced with it.

## Migrations, in apply order

| File | What | Data change |
|---|---|---|
| `20261205100000_baseline.sql` | The live schema as it is now. **Never run it on the live project.** | none |
| `20261205100100_fix_cron_injection.sql` | Cron command becomes `select public.run_task_job(%L, %L)` | none |
| `20261205100200_lock_down_tables.sql` | RLS on `task_tags` and `user_device_tokens`; revoke the server-only helpers | **deletes `user_device_tokens` rows with no user** |
| `20261205100300_rpc_use_auth_uid.sql` | The four RPCs use `auth.uid()` | none |
| `20261205100400_sync_columns.sql` | `tasks.updated_at` and `deleted_at`, plus triggers to keep `updated_at` current | adds columns |
| `20261205100500_backfill_completed_at.sql` | Completed tasks with no `completed_at` get `least(coalesce(due_date, created_at), now())` (the user chose the due date) | fills `completed_at` |
| `20261205100600_webhook_secret_vault.sql` | Secret and project URL read from Vault, in the notify functions and the daily digest job | needs `task_webhook_secret` and `project_url` created in Vault first |

## Before applying (free plan: no point-in-time restore)

1. Table Editor → export each of `tasks`, `subtasks`, `tags`, `task_tags`, `user_device_tokens` as CSV.
2. Keep the exports outside the repo.
3. Apply each file in the SQL Editor, one at a time, in the order above.

## Known limit after `lock_down_tables`

Suppose someone signs out while offline, so the token delete fails, and then signs in to another account on the same phone. The app's token upsert is then refused, and the phone keeps receiving the first account's pushes. The fix belongs in `FCMService`, in `lib/`: a `SECURITY DEFINER` RPC that takes over the token row for `auth.uid()`.
