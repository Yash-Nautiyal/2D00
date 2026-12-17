import 'dart:async';
import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show RealtimeChannel;
import 'package:task_app/core/data/local/task_store.dart';
import 'package:task_app/core/data/remote/task_api.dart';

/// Push the outbox, then pull what changed. One run at a time; failures
/// retry with backoff (2 s doubling to 5 min). Runs on load, resume, after
/// each write and on any realtime event for the user's tasks.
class SyncService with WidgetsBindingObserver {
  SyncService(this._store, this._api);

  final TaskStore _store;
  final TaskApi _api;

  static const _cursorKey = 'last_pulled_at';
  static const _pageSize = 1000;
  static const _pushSize = 500;
  static const _maxBackoff = Duration(minutes: 5);

  String? _userId;
  RealtimeChannel? _channel;
  Future<void>? _running;
  bool _again = false;
  Timer? _retry;
  Duration _backoff = const Duration(seconds: 2);

  void start(String userId) {
    if (_userId == userId) return;
    stop();
    _userId = userId;
    WidgetsBinding.instance.addObserver(this);
    _channel = _api.listen(userId, syncQuietly);
  }

  void stop() {
    if (_userId == null) return;
    WidgetsBinding.instance.removeObserver(this);
    _retry?.cancel();
    final channel = _channel;
    if (channel != null) unawaited(_api.unlisten(channel).catchError((_) {}));
    _channel = null;
    _userId = null;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) syncQuietly();
  }

  /// Fire and forget; errors are retried by the timer.
  void syncQuietly() => unawaited(sync().catchError((_) {}));

  /// Completes when the outbox is sent and the pull is done; throws on failure.
  Future<void> sync() {
    if (_running != null) {
      _again = true; // a write during the run: go round once more
      return _running!;
    }
    return _running = _run().whenComplete(() => _running = null);
  }

  Future<void> _run() async {
    final userId = _userId;
    // Signed out or another user: this service is done.
    if (userId == null || _api.userId != userId) return stop();
    try {
      do {
        _again = false;
        await _push(userId);
        await _pull(userId);
      } while (_again);
      _retry?.cancel();
      _backoff = const Duration(seconds: 2);
    } catch (e) {
      debugPrint('Sync failed, retry in ${_backoff.inSeconds}s: $e');
      _retry?.cancel();
      _retry = Timer(_backoff, syncQuietly);
      _backoff = Duration(
        seconds: min(_backoff.inSeconds * 2, _maxBackoff.inSeconds),
      );
      rethrow;
    }
  }

  Future<void> _push(String userId) async {
    while (true) {
      final batch = await _store.pending(limit: _pushSize);
      if (batch.isEmpty) return;
      final result = await _api.push(batch);
      // Rejected (server copy newer) leaves too; a full pull brings that copy.
      if (result.values.contains(false)) await _store.setMeta(_cursorKey, null);
      await _store.markSent(batch);
      if (batch.length < _pushSize) return;
    }
  }

  Future<void> _pull(String userId) async {
    final saved = await _store.getMeta(_cursorKey);
    // 1 minute overlap: a slow transaction can commit with an older synced_at.
    var since =
        saved == null
            ? DateTime.utc(1970)
            : DateTime.parse(saved).subtract(const Duration(minutes: 1));
    while (true) {
      final rows = await _api.pull(since);
      await _store.applyPulled(userId, rows);
      if (rows.isEmpty) return;
      final last = rows.last['synced_at'] as String;
      await _store.setMeta(_cursorKey, last);
      if (rows.length < _pageSize) return;
      // shortcut: rows sharing the page's last synced_at are skipped; only >1000 rows
      // written in one transaction hit it. Upgrade to a (synced_at, id) cursor then.
      since = DateTime.parse(last);
    }
  }
}
