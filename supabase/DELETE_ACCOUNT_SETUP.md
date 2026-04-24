# Delete Account Setup (Supabase)

This project calls the Edge Function `delete_user_account` from the profile dialog.

## 1) Deploy the function

From project root:

```bash
supabase functions deploy delete_user_account
```

If your local project is not linked yet:

```bash
supabase link --project-ref <your-project-ref>
supabase functions deploy delete_user_account
```

## 2) Ensure function has service role access

`delete_user_account` uses:

- `SUPABASE_URL`
- `SUPABASE_SERVICE_ROLE_KEY`

These are available in hosted Supabase Edge Functions by default.

## 3) Data deletion behavior (important)

When deleting `auth.users`, related app data should also be removed:

- Prefer FK constraints with `ON DELETE CASCADE` from your app tables to `auth.users(id)`.
- Or manually delete rows/files in the function before `deleteUser`.

## 4) Example SQL for cascade on `tasks`

Adjust table names as needed:

```sql
alter table public.tasks
drop constraint if exists tasks_user_id_fkey;

alter table public.tasks
add constraint tasks_user_id_fkey
foreign key (user_id)
references auth.users(id)
on delete cascade;
```

## 5) Play Store compliance

If account creation is available in-app, keep:

- In-app delete path (already added in profile dialog)
- Web delete-request path (required in Play Data Safety form)
- Privacy policy updated with retention/deletion details

