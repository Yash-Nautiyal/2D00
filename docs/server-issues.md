# Server and data issues to fix later

These are notes from the UI redesign. The app works with each of these as it is; fix them when the database work starts.

## Performance

1. **Ticking a task redraws every screen twice.**
   - `DashboardUpdateTaskStatusEvent` sends out the updated list right away (`dashboard_bloc.dart` ~line 558). After the server replies, it sends the same list again (~line 574).
   - In between it sends `DashboardTaskCompletedState`, so the second, identical list still counts as new to the screens, and the tab on screen rebuilds a second time. Hidden tabs no longer rebuild until they're shown (`VisibleBlocBuilder`).
   - Fix: only send the list again if the server changed something. Or let the screens skip a list that matches the last one they built.
2. **"Move to today" saves overdue tasks one at a time.**
   - `_onRescheduleTasks` calls `updateTask` once per task, so 39 overdue tasks means 39 requests in a row.
   - Fix: add one server function (RPC) that moves a list of task ids in a single request.
3. **Changes from other devices only come through for edits.**
   - The live updates channel only listens for `UPDATE` events. Tasks added or deleted on another device don't appear until the user pulls to refresh.
   - Fix: also listen for `INSERT` and `DELETE`.

## Data correctness

4. **Marking a task done also ticks all its subtasks, and un-ticking doesn't undo that.**
   - The bloc sets every subtask to done when the task is completed. Un-ticking the task leaves them done.
   - Fix: decide the rule, then make the server function and the bloc follow it.
5. **Un-ticking keeps the old finish time on the phone.**
   - `Task.copyWith` uses `completedAt ?? this.completedAt`, so it can't clear the value. Check that the server clears `completed_at` when a task is un-ticked.
6. **Tasks finished without a finish time are sorted by their due date.**
   - Browse → Completed and the 7-day chart fall back to the due date when `completed_at` is empty. That can put a task on a future day.
   - Fix: fill in `completed_at` for old completed rows.
7. **A due date changed without explanation.**
   - "Pay electricity bill" moved from 25 Nov to 5 Dec at some point during testing (seen on 30 Nov).
   - Fix: add an `updated_at` timestamp or an audit log, so changes like this can be traced.

## Not saved to the server yet

8. **These settings are stored on the phone only.**
   - The default reminder, the notifications switch and the daily summary live in `SettingsCubit`, which saves to SharedPreferences.
   - Fix: move them to the user's profile in the database.
9. **Reminders don't do anything yet.**
   - The reminder chosen in the editor, the notifications switch and the daily summary aren't connected to push notifications (FCM) or local notifications.
10. **Recent searches in Browse are lost when the app restarts.**
    - They're kept in memory only; save them with the other settings if people want them kept.
11. **The theme, accent colour and font are stored on the phone only.**
    - These come from `ThemeBloc` and SharedPreferences, so they don't follow the user to another phone.

## Errors and edge cases

12. **A failed load shows an empty list.**
    - The user can't tell "no tasks" apart from "couldn't load".
    - Fix: add an error state with a Retry button.
13. **The push token error in the simulator is expected.**
    - The simulator logs `apns-token-not-set` because it has no APNS token. Check push notifications on a real device.

## Testing tools (debug builds only)

- `--dart-define=DEMO_TASKS=300` fills the app with fake tasks kept in memory only; `0` starts empty. See `lib/core/data/repositories/demo_task_repository.dart`.
- `--dart-define=SLOW_ANIMATIONS=5` plays every animation 5 times slower.
