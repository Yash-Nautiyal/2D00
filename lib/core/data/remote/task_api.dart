import 'package:supabase_flutter/supabase_flutter.dart';

/// The only task code that talks to Supabase: sync_push and sync_pull.
class TaskApi {
  SupabaseClient get _db => Supabase.instance.client;

  String? get userId => _db.auth.currentUser?.id;

  /// Sends changes; returns task id -> accepted.
  Future<Map<String, bool>> push(List<Map<String, dynamic>> changes) async {
    final rows = await _db.rpc('sync_push', params: {'changes': changes});
    return {
      for (final r in rows as List)
        r['task_id'] as String: r['accepted'] as bool,
    };
  }

  /// Rows changed after [since], oldest first, at most 1000.
  Future<List<Map<String, dynamic>>> pull(DateTime since) async {
    final rows = await _db.rpc(
      'sync_pull',
      params: {'since': since.toUtc().toIso8601String()},
    );
    return List<Map<String, dynamic>>.from(rows as List);
  }

  /// Calls [onChange] on any insert, update or delete of the user's tasks.
  /// Only a nudge: the pull brings the data.
  RealtimeChannel listen(String userId, void Function() onChange) =>
      _db
          .channel('tasks:$userId')
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'tasks',
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'user_id',
              value: userId,
            ),
            callback: (_) => onChange(),
          )
          .subscribe();

  Future<void> unlisten(RealtimeChannel channel) async {
    await _db.removeChannel(channel);
  }
}
