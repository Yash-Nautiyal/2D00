# Offline sync: order of work, tests and edge cases

Written 7 Dec 2026. This file goes with `data-and-offline-plan.md` (the design) and `backend-sync-plan.md` (migrations A–F).

How every step works:
1. Write the code.
2. Run `flutter analyze` with no errors.
3. Run the tests listed for the step.
4. Check on the iPhone 13 simulator.
5. Get your OK.

Each server migration also gets your OK and a backup before it is applied. Nothing is committed.

Simulator test setup:
- Turn off the network with **Settings → Wi-Fi off** on the Mac.
- A second device means a second simulator signed in to the same account.

## Status (17 Dec 2026): done, step 7 skipped

Applied to the live DB, in order: A `20261209100000_sync_shape`, B `20261209100100_sync_rpcs`, `20261212100000_sync_push_skip_foreign_ids`, D `20261213100000_drop_old_api`, C `20261214100000_completed_at_only`, E `20261216100000_local_reminders`. F (settings sync) is not planned.

- Passed: 2.1–2.3, 2.5 (unit test), 3.2–3.7 (`supabase/tests/sync_rpcs_test.sql`), 3.9–3.11, 4.1, 4.4, 4.6, 5.1–5.3, 6.1 (iOS, app killed).
- Changed: 3.1 and 3.8 left the test script once D dropped the old tables. The reminder choice is per task (`tasks.remind`).
- Not tested: 2.4 fails (Today view spins with no cache and no network; UI work), 3.12, 3.13, 4.2, 4.3, 5.4, 6.2–6.5, and 6.1/6.5 on a real phone.
- Kept on the server: the 08:00 `daily-digest` (FCM, `user_device_tokens`). `send-fcm` is unused and can be deleted.

---

## Step 2: Read offline (phone only)

**Work**
1. Add `sqflite`.
2. Add `core/data/local/task_store.dart` with:
   - the tables `tasks(id, updated_at, deleted, json)` and `meta(key, value)`;
   - `saveAll(List<Task>)`, `loadAll()` and `clear()`.
3. In `TaskRepositoryImpl.fetchAllTasks`:
   - on success, save the list to SQLite and return it;
   - on a network error, return the saved list if there is one, and rethrow only if there isn't.
4. At launch, the bloc shows the saved list first. It replaces the list when the network answers.
5. On sign-out, call `TaskStore.clear()`.

**Tests**

| # | Test | Expected |
|---|---|---|
| 2.1 | Unit test: `saveAll` then `loadAll` | The same tasks come back, with subtasks, tags and dates kept |
| 2.2 | Launch online | The list appears and the store holds the same tasks |
| 2.3 | Turn the network off, then kill and relaunch | The same list appears with no spinner and no error |
| 2.4 | Fresh install with no network | The error state with Retry, not an empty list |
| 2.5 | Sign out, then sign in as another user | None of the first user's tasks appear |

**Edge cases**
- **The saved JSON is from an older app version.** Parsing must not crash: skip the rows that fail and log them.
- **A task's due date passed while the app was closed.** It shows as late, because late is worked out from the date.
- **The user is signed out but the store is not empty**, for example after a crash during sign-out. Clear the store at launch if the user id saved in `meta` doesn't match the signed-in user.

**Outcome**
- The app opens instantly and shows tasks offline.
- Writes still need the network.

---

## Step 3: Write offline (server A and B, then the phone)

**Server work**
1. **Migration A, `sync_shape`:**
   - adds `subtasks jsonb`, `tags text[]` and `synced_at`, with a backfill, triggers and limits;
   - adds the temporary mirror trigger.
2. **Migration B, `sync_rpcs`:** `sync_push` and `sync_pull`.

**Phone work**
1. Add an `outbox(id, task_id, op, json, updated_at)` table to `task_store.dart`.
2. Add `core/data/remote/task_api.dart` with `push(changes)` and `pull(since)`. It is the only task file that calls Supabase.
3. Add `core/data/sync/sync_service.dart`:
   - push, then pull;
   - a lock, so only one sync runs at a time;
   - retry with backoff: 2 s, 4 s, 8 s, up to 5 min;
   - runs on app start, app resume, after each write, and when a retry is due.
4. Add `core/data/repositories/sync_task_repository.dart`. Each write does three things in order:
   - save the task to SQLite, with `updated_at = now`;
   - add the change to the outbox;
   - start a sync.
5. `watch()` returns a stream of `List<Task>`. The bloc listens to it, so the optimistic emit and the rollback code go away.
6. New task ids become UUID v4.

**Server tests (SQL Editor, signed in as a test user through the app)**

| # | Test | Expected |
|---|---|---|
| 3.1 | After migration A: compare `tasks.subtasks` and `tags` with the old tables, for 5 tasks | They match, in the same order |
| 3.2 | Push a new task | Returns `accepted = true`, and the row has `user_id` = the caller |
| 3.3 | Push the same task with an older `updatedAt` | Returns `accepted = false`, and the row is unchanged |
| 3.4 | Push with a newer `updatedAt` | Returns `accepted = true`, and the row is updated |
| 3.5 | Push another user's `task_id` | Returns `accepted = false`, and their row is untouched |
| 3.6 | Push 501 changes, an empty title, 101 subtasks, or `subtasks` that isn't an array | The call is rejected with an error, and nothing is written |
| 3.7 | `sync_pull(since)` | Returns only the caller's rows, with `synced_at > since`, at most 1000, sorted |
| 3.8 | An old RPC (`update_task`) changes subtasks | The mirror trigger updates `tasks.subtasks`, and `synced_at` moves forward |

**App tests**

| # | Test | Expected |
|---|---|---|
| 3.9 | Offline: add, edit, tick, then delete a task | The UI updates at once, and the outbox holds 1 entry per task (changes collapse) |
| 3.10 | Network back, then resume the app | The outbox empties and the server rows match |
| 3.11 | Kill the app while offline with 3 changes waiting, then relaunch online | All 3 reach the server |
| 3.12 | The server rejects a change (`accepted = false`) | It leaves the outbox. The next pull brings the server's copy, and the UI shows it |
| 3.13 | Edit the same task on two simulators while both are offline, then go online | The edit with the later `updated_at` wins on both |

**Edge cases**
- **Edit and then delete a task while offline.** The outbox collapses them, so only the delete is sent.
- **Add and then delete a task while offline.** Still push the delete. The server stores a deleted row, and the purge removes it later. It is simpler than special-casing it.
- **The push succeeds but the reply is lost** (timeout). The next push resends the same change, and last-write-wins makes that harmless.
- **The phone clock is wrong.** Last-write-wins can pick the wrong edit between two devices. That's acceptable for one person. The pull cursor uses the server's `synced_at`, so no rows are skipped.
- **The token expired while offline.** Supabase refreshes it when the network returns. If the refresh fails, keep the outbox and send the user to sign in again. Don't drop the changes.
- **Sign out with a non-empty outbox.** Warn first: "3 changes haven't synced and will be lost".
- **Old millisecond ids.** They stay valid text ids. Only new tasks get UUIDs.

**Outcome**
- Everything works offline and syncs on return.
- Writes no longer double-render.

---

## Step 4: Delta pull and realtime nudge (phone, then server D)

**Phone work**
1. Save the pull cursor in `meta.last_pulled_at`.
2. Pull from `last_pulled_at - 1 minute`. Page with `limit 1000` until fewer rows come back.
3. Apply pulled rows to SQLite:
   - if `deleted_at` is set, remove the task;
   - otherwise upsert it, but skip any task that still has an outbox entry, so a local unsynced edit wins until it is pushed.
4. Subscribe to realtime on `tasks` with the filter `user_id=eq.<uid>`. Any event runs a pull.
5. Remove the old full load (`get_user_tasks`) and the per-field RPC calls.

**Server work** (after the app no longer calls the old RPCs): **migration D, `drop_old_api`.**

**Tests**

| # | Test | Expected |
|---|---|---|
| 4.1 | Change a task on simulator B | Simulator A shows it within about 2 s, without a full reload |
| 4.2 | Delete on B | It disappears on A |
| 4.3 | A has an unsynced edit to task X while B edits X | A keeps its edit until it pushes. Then last-write-wins decides, and both match |
| 4.4 | First launch after install | A pull from the epoch fills the store, paging past 1000 rows if needed |
| 4.5 | Realtime drops, for example after the app is backgrounded for a long time | Resuming runs a pull, and nothing is missed |
| 4.6 | After migration D | The old RPCs and tables are gone, and the app still works |

**Edge cases**
- **Two transactions commit out of order.** The 1-minute overlap covers it, and re-applying a row is idempotent.
- **A burst of realtime events.** Pulls run one at a time, and events that arrive during a pull cause one more pull, not many.
- **The user has more than 1000 changed rows.** The pull pages until done.

**Outcome**
- Launch only downloads what changed.
- Other devices update live.
- One sync path is left.

---

## Step 5: `completed_at` only (phone, then server C)

**Phone work**
1. A task is done when `completedAt != null`. Remove `TaskStatus` from the server payload.
2. "Late" is `!done && dueDate < now`. "In progress" is any subtask ticked.
3. Un-ticking sets `completedAt` back to null. This fixes item 19: `copyWith` needs a way to clear a value.
4. Decide the subtask rule (item 18). Suggested:
   - ticking a task leaves its subtasks alone;
   - ticking the last subtask offers to finish the task.

**Server work:** **migration C, `completed_at_only`.** Then deploy the updated `daily-digest`.

**Tests**

| # | Test | Expected |
|---|---|---|
| 5.1 | Tick, then un-tick a task | `completed_at` is set, then set back to null, on the server |
| 5.2 | A task's due time passes while the app is open | It shows as late with no server write |
| 5.3 | After migration C | The `status` column is gone, the overdue cron is gone, and nothing errors in the logs |
| 5.4 | `daily-digest`, called by hand with the webhook secret | Correct open and overdue counts, and deleted tasks are skipped |

**Edge cases**
- **A task is completed on one device and edited on another while offline.** Last-write-wins takes the whole row. If the edit is newer, the tick is lost. Accept this, or later merge `completed_at` separately.
- **Repeating tasks** (`is_repeat`): decide whether ticking one creates the next occurrence on the phone. Not covered yet.

**Outcome**
- One source of truth for done.
- No server job rewriting rows every minute.

---

## Step 6: Reminders (decision needed: phone only, or server pushes)

**If phone only** (recommended):
1. Add `core/notification/reminders.dart`, using `flutter_local_notifications` and `timezone`.
2. Reschedule from the full list after every change to the store, both local writes and pulls.
3. Schedule one notification per open task at its due time, plus the daily summary at the chosen time.
4. Server: migration E drops the server reminder path (see `backend-sync-plan.md`).

**Tests**

| # | Test | Expected |
|---|---|---|
| 6.1 | Add a task due in 2 minutes, then go offline | The notification fires on time |
| 6.2 | Tick it before the time | No notification |
| 6.3 | Move its date | The old reminder is cancelled and the new one fires |
| 6.4 | Change it on device B | Device A reschedules after its next pull |
| 6.5 | Reboot the device (Android) | The reminders are still scheduled |

**Edge cases**
- **Limits.** iOS allows at most 64 pending local notifications, so schedule only the nearest 60.
- **Time zones.** Store times in UTC and schedule in the device's zone. Reschedule when the zone changes.
- **Notification permission denied.** Show a hint in settings and don't crash.

**Outcome**
- Reminders work with no network.
- The server has no per-task jobs left.

---

## Step 7: Settings sync (optional)

**Work**
1. **Migration F, `profiles`.**
2. Sync settings with the same outbox pattern: one row per user, last-write-wins.

**Tests**
- Change the theme on A, and it appears on B after a pull.
- Offline changes sync on return.

**Edge cases**
- A new install with no profile row. Use the local defaults, and push them on the first change.

---

## Done means

- Every test in the tables passes on the simulator. Steps 6.1 and 6.5 are also checked on a real phone.
- `flutter analyze` shows no errors.
- The server has only `tasks` (plus `profiles`) and the two sync RPCs.
- The docs are updated with what was actually applied.
