# Moving 2DOO to a new Supabase project

Plan written 5 Dec 2026. "Old" is the current project (`mdcmhqhxpxlmmbgaaejs`); "new" is the project you create in your own account.

You run every command that needs a database password, in your own terminal. Claude never sees the passwords or the connection strings.

## What moves, and how

| Piece | How |
|---|---|
| Schema, functions, RLS, triggers, cron jobs | `supabase db push` runs the files in `supabase/migrations/` |
| Users with their passwords (`auth.users`, `auth.identities`) | Data dump from old, restored into new |
| Tasks, subtasks, tags, task_tags, device tokens | Same data dump |
| Edge functions `send-fcm`, `daily-digest`, `delete_user_account` | `supabase functions deploy` from `supabase/functions/` |
| Edge function secrets | Set again by hand in the new project |
| Vault values `task_webhook_secret`, `project_url` | Created again by hand in the new project |
| Auth settings: redirect URL, email templates, SMTP | Copied by hand in the dashboard |
| Firebase (FCM) | Stays as it is. The same service account works |
| App | Only `config.json` changes: `SUPABASE_URL` and `SUPABASE_ANON_KEY` |

What does not move:
- **Sign-in sessions.** Everyone signs in again once, after updating the app.
- **The per-task reminder jobs.** Step 6 recreates them.

## Steps

### 0. Install the tools (once)

```bash
brew install libpq supabase/tap/supabase
```

```bash
brew link --force libpq
```

### 1. Secure the old project first

Old installs from the Play Store keep using the old project until people update, so it has to be safe either way.

1. In Table Editor, export each of `tasks`, `subtasks`, `tags`, `task_tags` and `user_device_tokens` as CSV, into a folder outside the repo.
2. In the old project's SQL Editor, run these files from `supabase/migrations/` one at a time, in order. **Skip the `baseline` file.**
   1. `20261205100100_fix_cron_injection.sql`
   2. `20261205100200_lock_down_tables.sql`
   3. `20261205100300_rpc_use_auth_uid.sql`
   4. `20261205100400_sync_columns.sql`
   5. `20261205100500_backfill_completed_at.sql`
   6. `20261205100600_webhook_secret_vault.sql`
3. Before the last file, run its two `vault.create_secret` lines in the SQL Editor:
   - `task_webhook_secret`: a new secret.
   - `project_url`: `https://mdcmhqhxpxlmmbgaaejs.supabase.co`.
4. Set the same new secret as `TASK_WEBHOOK_SECRET` under Edge Functions → Secrets.

### 2. Create the new project

1. supabase.com → New project. Pick a region close to your users; for India that's Mumbai (`ap-south-1`).
2. Save the database password in your password manager.
3. Database → Extensions: turn on `pg_cron` and `pg_net`.

### 3. Push the schema to the new project

From the repo folder:

```bash
supabase link --project-ref <new-ref>
```

```bash
supabase db push
```

`link` asks for the database password. `push` runs every file in `supabase/migrations/`, the baseline included.

### 4. Vault, edge functions and their secrets in the new project

1. In the new project's SQL Editor:
   - `select vault.create_secret('<new secret>', 'task_webhook_secret');`
   - `select vault.create_secret('https://<new-ref>.supabase.co', 'project_url');`
2. Edge Functions → Secrets: set
   - `TASK_WEBHOOK_SECRET`: the same value as in Vault;
   - `GOOGLE_SERVICE_ACCOUNT`: copy it from the old project;
   - `FCM_PROJECT_ID` and `ANDROID_CHANNEL_ID`, if the old project has them.
3. Deploy the functions. pg_net sends no JWT, so the two push functions need JWT checks off:

```bash
supabase functions deploy send-fcm --no-verify-jwt
```

```bash
supabase functions deploy daily-digest --no-verify-jwt
```

```bash
supabase functions deploy delete_user_account
```

### 5. Auth settings in the new project

Copy these over from the old project's Authentication pages:
- Site URL.
- Redirect URLs: add `taskapp://reset-password`.
- Email templates, if you changed them.
- SMTP, if the old project uses its own SMTP server. The built-in sender only allows a few emails per hour.
- Whether email confirmation is required.

### 6. Copy users and data

In Dashboard → Connect, use the **Session pooler** connection string for each project. The direct `db.<ref>` host is IPv6 only.

Keep the dump **outside the repo**. It holds every user's email address and password hash. Delete it when you're done.

Set the connection strings in your own terminal only:

```bash
mkdir -p ~/2doo-move && cd ~/2doo-move
```

`supabase db dump` needs Docker, so use `pg_dump` from libpq. If you don't know the old database password, reset it in the old project (Project Settings → Database → Reset database password → Generate a password). The app, edge functions and cron don't use it.

Dump from the old project. `read` hides the password as you paste it:

```bash
read -rs PGPASSWORD && export PGPASSWORD
```

```bash
pg_dump -h aws-0-ap-south-1.pooler.supabase.com -p 5432 -U postgres.mdcmhqhxpxlmmbgaaejs -d postgres --data-only --no-owner --no-privileges -t auth.users -t auth.identities -t 'public.*' -f data.sql
```

`grep '^COPY' data.sql` should list `auth.users`, `auth.identities`, `tasks`, `subtasks`, `tags`, `task_due_jobs`, `task_notification_log`, `task_tags` and `user_device_tokens` (checked 5 Dec 2026).

The new project must have **no users yet**: don't sign up in the app against it before this step, or the copied users clash.

Restore into the new project. Use the new project's Session pooler host and user from Dashboard → Connect, and its password:

```bash
read -rs PGPASSWORD && export PGPASSWORD
```

```bash
psql -h <new-pooler-host> -p 5432 -U postgres.<new-ref> -d postgres --single-transaction --variable ON_ERROR_STOP=1 --command 'SET session_replication_role = replica' --file data.sql
```

`replica` mode turns off triggers and FK checks while the rows load. If it stops on `unrecognized configuration parameter "transaction_timeout"`, the new project runs an older Postgres than your `pg_dump`. Remove that line and run the restore again; `--single-transaction` means nothing was written:

```bash
sed -i '' '/transaction_timeout/d' data.sql
```

Then run this in the new project's SQL Editor:

```sql
-- Ids continue after the copied rows.
select setval('tasks_id_seq',     coalesce((select max(id) from tasks), 1));
select setval('subtasks_id_seq',  coalesce((select max(id) from subtasks), 1));
select setval('tags_id_seq',      coalesce((select max(id) from tags), 1));
select setval('task_tags_id_seq', coalesce((select max(id) from task_tags), 1));
-- The copied job ids point at the old project's cron jobs; unscheduling one here could hit the
-- wrong job (for example the daily digest). Drop them, then recreate the jobs for open tasks
-- due in the future.
truncate task_due_jobs;
update tasks set due_date = due_date where due_date > now() and completed_at is null;
-- The migrations ran on empty tables, so redo their data fixes on the copied rows.
delete from user_device_tokens where user_id is null;
update tasks
set completed_at = least(coalesce(due_date, created_at), now())
where lower(coalesce(status, '')) in ('completed', 'complete', 'done')
  and completed_at is null;
-- Log rows for tasks that no longer exist.
delete from task_notification_log l
where not exists (select 1 from tasks t where t.task_id = l.task_id);
```

Delete the dump when the test in step 7 passes:

```bash
rm ~/2doo-move/data.sql
```

### 7. Test

1. Put the new URL and anon key in `config.json`.
2. Run the app on the iPhone 13 simulator:

```bash
flutter run -d 0362766F-E9F1-4239-A0D6-6B776CE1A147 --dart-define-from-file=config.json
```

3. Check:
   - sign in with an existing account and see the old tasks;
   - add, edit, tick and delete a task, and watch realtime update;
   - request a password reset;
   - delete a test account.
4. Push notifications need a real phone.

### 8. Release

1. Ship the app update with the new `config.json`.
2. Keep the old project running until most users have updated.
3. Tasks people change in the old app after step 6 are not in the new project. To bring them across, copy the rows with `updated_at` later than the step 6 time from old to new; step 1 adds that column. Deletes made in the old app are not carried over.
4. When no one uses the old project any more, pause it.
