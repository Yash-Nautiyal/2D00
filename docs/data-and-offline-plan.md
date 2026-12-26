# Logic, server and local data: what exists, what to improve, going offline

Written on 1 Dec 2026 from reading the code. The SQL functions live only in Supabase, not in this repo, so anything about them is marked **check**. Smaller known bugs are in `docs/server-issues.md`; this file is the big picture.

---

## 1. What exists today

### Logic (pure Dart, no I/O)

| File | What it does |
|---|---|
| `core/actions/today_actions.dart` | `planToday` (late / ahead / done / next up), `buildTimeline`, `moveToDay`, `moveTask`, `newTask`, `nextAt` |
| `core/actions/upcoming_actions.dart` | Day grouping and filters for Upcoming |
| `core/actions/browse_actions.dart` | Smart lists, sort, tag counts, search, 7-day done chart, recent searches |
| `core/actions/task_editor_actions.dart` | `parseSmartText` ("Call mom tomorrow 6pm #family"), `buildTask`, `defaultDue`, `allTags` |
| `core/actions/task_detail_actions.dart` | Due line, snooze options, subtask progress |
| `core/actions/date_time_actions.dart` | Labels: "2 days late", "in 2 h", short dates and times |
| `core/actions/task_actions.dart` | Old helpers (status text and colours, old filters, `getTaskStatus`), plus **all the server calls** |
| `core/data/models/*` | `Task`, `SubTask`, plan models, `AppSettings`, `FilterState` |
| `view/dashboard/.../dashboard_bloc.dart` | The single source of task state. Optimistic update, then server call, then rollback on error. Also opens the realtime channel |
| `view/auth/.../auth_bloc.dart` | Sign in / up / out, password reset, listens to the Supabase auth stream |

### Server (Supabase + Firebase)

| What | Where it's called | Notes |
|---|---|---|
| RPC `get_user_tasks(uid)` | `fetchUserTasks` | Returns every task with subtasks and tags as JSON |
| RPC `add_task(uid, t)` | `createTaskOnServer` | |
| RPC `update_task(uid, t, delete_missing)` | `updateTaskOnServer` | Replaces subtasks too |
| RPC `delete_task(uid, tid)` | `deleteTaskOnServer` | Hard delete |
| RPC `update_task_status(tid, new_status)` | tick / untick | No `uid` passed |
| RPC `set_subtask_status(p_sid, p_completed)` | subtask tick | No `uid` passed |
| RPC `delete_subtask(sid)` | | No `uid` passed |
| Realtime on `public.tasks`, `UPDATE` only | `DashboardBloc._onLoadTasks` | |
| Table `user_device_tokens` | `FCMService` | upsert on login, delete on logout |
| Edge function `delete_user_account` | Profile → Delete account | **The copy in this repo is fully commented out** |
| Supabase Auth | email + password, reset link via `taskapp://reset-password` | |
| Firebase | Messaging (token only), Crashlytics, Analytics | No push is ever sent for tasks |

### Local (on the phone)

| What | Where |
|---|---|
| Theme mode, accent, font | `ThemeBloc` → SharedPreferences |
| Default reminder, notifications switch, daily summary | `SettingsCubit` → SharedPreferences |
| Supabase session (login) | supabase_flutter keeps it on its own |
| Recent searches | Memory only |
| **Tasks** | **Memory only.** Nothing is saved; every launch downloads everything |
| Demo data | `DemoTaskRepository`, debug builds only |

---

## 2. Improvements

### Must fix (correctness and security)

1. **Check that every RPC uses `auth.uid()`, not the `uid` argument.** **check**
   - `get_user_tasks`, `add_task`, `update_task` and `delete_task` take the user id from the app.
   - If the SQL trusts that argument, any signed-in user can read or change someone else's tasks.
   - `update_task_status`, `set_subtask_status` and `delete_subtask` take only a task or subtask id, so they must check ownership themselves.
   - Fix: inside each function use `auth.uid()`, drop the `uid` argument, and keep RLS on.
2. **Account deletion.** The repo copy of `delete_user_account` is commented out. **check** whether the deployed version works. Also confirm `tasks`, subtasks, tags and `user_device_tokens` cascade on user delete.
3. **The realtime update wipes subtasks and tags.**
   - `Task.fromDb` reads a raw `tasks` row, which has no subtasks or tags, then swaps it in for the whole task.
   - It only does this when the status changed, so edits to the title or date from another device are ignored.
4. **"Overdue" is saved on the server** as status `pending`.
   - That goes stale as soon as the date passes or is moved; `moveTask` already has to patch around it.
   - The UI works out "late" from the date anyway (`isLate`).
   - Fix: save only `completed_at` (empty means open) and work out late or upcoming on the phone.
5. **`getTaskStatus` never returns `todo`.** Both branches return `inProgress`, so every un-ticked task becomes "in progress".
6. **Load errors look like an empty list.** `fetchUserTasks` catches every error and returns `[]`.
7. **Ticking a subtask is two separate requests** (subtask, then task status). If the second fails, the server is half updated.
8. **The FCM token is saved before login.** `FCMService.init()` runs before auth, so the upsert has `user_id = null`.

### Should fix (cleanliness and speed)

9. **Two id formats.** New tasks get `millisecondsSinceEpoch` ids (`newTask`); subtasks and the old dialog use UUIDs. Two phones can make the same millisecond id. Use UUID v4 for everything; `uuid` is already a dependency.
10. **`Task` can be changed in place.** `status` and `SubTask.isCompleted` aren't `final`. Make them final so state can't change behind the bloc.
11. **`fromJson` and `fromDb` repeat the same parsing.** Keep one.
12. **The bloc still does old dashboard work.**
    - Every event re-runs `filterTask` and keeps `filteredTasks`, `currentTaskIndex`, `currentFilters` and `highlightedTaskId`.
    - No new screen reads them.
    - Every handler also does emit, call the server, emit again, and roll back on error. That is where the double rebuild comes from.
13. **About 6,000 lines of old screens are unused.** `view/dashboard/presentation/widgets`, `view/dashboard/presentation/pages` and `view/taskList` only import each other. `task_actions.dart` still imports `add_task_dialog.dart`.
14. **Unused packages:** `workmanager`, `timezone`, `flutter_timezone`, `custom_refresh_indicator` (no imports). After step 13, check `syncfusion_flutter_charts`, `table_calendar`, `confetti`, `textfield_tags`, `dropdown_button2` and `scrollview_observer` too.
15. **The SQL isn't in the repo.** Pull it into `supabase/migrations/` (`supabase db pull`) so changes are reviewed and can be repeated.
16. **"Move to today" sends one request per task.** See server-issues #2; the offline design below fixes it for free.
17. **No `updated_at` or soft delete.** Nothing can tell what changed since the last load, so every launch downloads everything.

### Logic

18. **Subtask rule.** Ticking the task ticks every subtask, and un-ticking leaves them ticked. Pick one rule. Suggested: ticking the task leaves subtasks alone; ticking the last subtask offers to finish the task.
19. **Un-ticking can't clear `completedAt`** (`copyWith` uses `??`). Needs a way to set it back to null.
20. **Reminders are only a setting.** Nothing schedules a notification.

---

## 3. Making it fully offline

### Goal

- The app opens, shows, adds, edits, ticks and deletes tasks with no network.
- Changes sync when the network comes back.
- Reminders fire with no network.
- The only time it needs the internet is the first sign-in.

### Shape

```
UI (unchanged)
   │  events
DashboardBloc  ── listens to ──►  TaskRepository.watch()   (one stream of List<Task>)
   │  commands                         ▲
   ▼                                   │ emits after every local write
SyncTaskRepository ──► LocalTaskStore (SQLite: tasks + outbox + meta)
        │
        └─► SyncService ──► TaskApi (Supabase)   push outbox, pull changes
                 ▲
     triggers: app start, app resume, after each write, realtime nudge, network back
```

**Rules:**

- **The phone's database is the truth for the UI.** Every write goes to SQLite first, then the stream emits, and the UI updates in one frame. The bloc's optimistic-emit-then-rollback and double emit go away.
- **The outbox is a list of changes that haven't reached the server.** Each entry is `(task_id, op: upsert|delete, payload, updated_at)`. Several edits to one task collapse into its latest state.
- **Sync = push, then pull.**
  - Push sends the outbox in one request and removes the entries the server accepted.
  - Pull fetches rows with `updated_at > last_pulled_at`, including deleted ones, and saves them locally.
- **Conflicts: last write wins per task.** The phone stamps `updated_at` when the user edits. The server keeps a row only if the incoming `updated_at` is newer. For a one-person todo app this is enough.
- **Realtime only nudges.** On any insert, update or delete event, run a pull. Never apply the payload directly; that removes bug #3.

### Server changes

```sql
-- tasks: add sync columns (backfill updated_at = now())
alter table tasks add column updated_at timestamptz not null default now();
alter table tasks add column deleted_at timestamptz;          -- soft delete
-- keep subtasks + tags inside the task row so one task = one sync unit
alter table tasks add column subtasks jsonb not null default '[]';
alter table tasks add column tags text[] not null default '{}';
-- status: completed_at is the only truth; drop 'pending'/'in-progress'

-- push: many tasks in one call, last write wins
create function sync_push(changes jsonb) returns setof uuid ...
  -- insert ... on conflict (task_id) do update
  --   set ... where excluded.updated_at > tasks.updated_at
  -- user_id = auth.uid() always

-- pull: everything changed since a time, deleted rows included
create function sync_pull(since timestamptz) returns setof tasks ...
  -- where user_id = auth.uid() and updated_at > since
```

- Move subtasks and tags into the task row as `jsonb` and `text[]`. This removes `set_subtask_status`, `delete_subtask` and the two-request subtask tick. A subtask edit is then just a task edit.
- Remove deleted rows for good after 30 days with a scheduled job.
- Turn on realtime for insert, update and delete, filtered by `user_id`.

### Phone changes (clean architecture, one new folder)

| New file | Job |
|---|---|
| `core/data/local/task_store.dart` | SQLite with `sqflite` (no code generation). Tables: `tasks(id, updated_at, deleted, json)`, `outbox(id, task_id, op, json, updated_at)`, `meta(key, value)` |
| `core/data/remote/task_api.dart` | `push(changes)`, `pull(since)`. The only file that talks to Supabase for tasks |
| `core/data/sync/sync_service.dart` | Push then pull. Retries with backoff. Runs on start, resume, after writes, on realtime nudge |
| `core/data/repositories/sync_task_repository.dart` | Implements `TaskRepository`: write local, add to outbox, start a sync. Exposes `watch()` |
| `core/notification/reminders.dart` | Schedules local notifications from the task list with `flutter_local_notifications` + `timezone` (both already in pubspec) |

- The whole task list stays in memory as it is now. All the logic in section 1 keeps working unchanged. SQLite is only for keeping it between launches and holding the outbox, so a row can be the task's JSON.
- The bloc shrinks to listening to `watch()` and sending commands. `DemoTaskRepository` becomes a store filled with fake rows.
- A small status line: "Offline · 3 changes waiting", and an error with Retry when a sync keeps failing.
- **Signing out deletes the local database.** If the outbox isn't empty, warn first: "3 changes haven't synced and will be lost".
- New dependencies: only `sqflite`. `path_provider` is already pulled in, and network changes can be caught with app resume plus retry, so `connectivity_plus` isn't needed.

### Off-the-shelf options

- **PowerSync** (SQLite on the phone, sync rules on the server, works with Supabase): does all of the above, plus partial sync and conflict hooks. It adds a hosted service and its own SDK.
- **Brick** (`brick_offline_first_with_supabase`): Flutter package with an offline queue. It uses code generation and has its own model layer.

The hand-built version is about 4 files, so I'd start there. Switch to PowerSync only if sharing tasks between users comes up.

### Order of work

1. **Server prep, nothing breaks:**
   - pull the SQL into `supabase/migrations/`;
   - fix `auth.uid()` (#1);
   - add `updated_at` / `deleted_at`;
   - backfill `completed_at`.
2. **Read offline:** save each loaded list to SQLite and show it at launch before the network answers. The app opens instantly and offline (read-only).
3. **Write offline:** outbox plus `sync_push`. Switch task ids to UUID.
4. **Delta pull and realtime nudge:** `sync_pull`, realtime for insert/update/delete. Delete the old per-field RPCs.
5. **Subtasks into the task row, status to `completed_at` only.**
6. **Local reminders and daily summary.**
7. **Settings sync** (optional): the same outbox pattern on a `profiles` row.

Each step ships on its own, and the app works after every step.
