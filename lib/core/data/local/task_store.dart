import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:task_app/core/data/models/task_model.dart';

/// The signed-in user's tasks on the phone, plus the changes not yet sent
/// (outbox, one entry per task: a newer edit replaces the older one).
class TaskStore {
  TaskStore({String? path}) : _path = path;

  static final instance = TaskStore();

  final String? _path;
  Future<Database>? _db;
  final _changes = StreamController<void>.broadcast();

  /// Fires after every write, pull and clear.
  Stream<void> get changes => _changes.stream;

  Future<Database> get _open =>
      _db ??= () async {
        final path = _path ?? '${await getDatabasesPath()}/2doo.db';
        return openDatabase(
          path,
          version: 2,
          onCreate: (db, _) async {
            await _createV1(db);
            await _createOutbox(db);
          },
          onUpgrade: (db, from, _) async {
            if (from < 2) await _createOutbox(db);
          },
        );
      }();

  static Future<void> _createV1(Database db) async {
    await db.execute(
      'create table tasks(id text primary key, updated_at text not null, '
      'deleted integer not null default 0, json text not null)',
    );
    await db.execute(
      'create table meta(key text primary key, value text not null)',
    );
  }

  static Future<void> _createOutbox(Database db) => db.execute(
    'create table outbox(task_id text primary key, updated_at text not null, '
    'json text not null)',
  );

  /// The saved list, or null when nothing is saved for [userId].
  /// Another user's data is cleared, not returned.
  Future<List<Task>?> loadAll(String userId) async {
    final db = await _open;
    final owner = await getMeta('user_id');
    if (owner == null) return null;
    if (owner != userId) {
      await clear();
      return null;
    }
    final rows = await db.query('tasks', where: 'deleted = 0');
    final tasks = <Task>[];
    for (final r in rows) {
      try {
        tasks.add(Task.fromJson(jsonDecode(r['json'] as String)));
      } catch (e) {
        // A row from an older app version: skip it, the next pull replaces it.
        debugPrint('TaskStore: skipped task ${r['id']}: $e');
      }
    }
    return tasks;
  }

  /// Saves a local edit and queues it for the server.
  Future<void> write(String userId, Task task, {bool deleted = false}) async {
    final db = await _open;
    final now = DateTime.now().toUtc().toIso8601String();
    final json = jsonEncode(task.toJson());
    await db.transaction((txn) async {
      await _setOwner(txn, userId);
      await txn.insert('tasks', {
        'id': task.id,
        'updated_at': now,
        'deleted': deleted ? 1 : 0,
        'json': json,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      await txn.insert('outbox', {
        'task_id': task.id,
        'updated_at': now,
        'json': jsonEncode(_change(task, now, deleted)),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    });
    _changes.add(null);
  }

  /// The payload sync_push expects.
  static Map<String, dynamic> _change(Task t, String updatedAt, bool deleted) =>
      {...t.toJson(), 'updatedAt': updatedAt, 'deleted': deleted};

  /// Up to [limit] queued changes, oldest first.
  Future<List<Map<String, dynamic>>> pending({int limit = 500}) async {
    final db = await _open;
    final rows = await db.query('outbox', orderBy: 'updated_at', limit: limit);
    return [for (final r in rows) jsonDecode(r['json'] as String)];
  }

  Future<int> pendingCount() async {
    final db = await _open;
    return Sqflite.firstIntValue(
          await db.rawQuery('select count(*) from outbox'),
        ) ??
        0;
  }

  /// Removes sent changes. A newer edit made during the push has another
  /// updatedAt, so it stays queued.
  Future<void> markSent(List<Map<String, dynamic>> sent) async {
    final db = await _open;
    final batch = db.batch();
    for (final c in sent) {
      batch.delete(
        'outbox',
        where: 'task_id = ? and updated_at = ?',
        whereArgs: [c['id'], c['updatedAt']],
      );
    }
    await batch.commit(noResult: true);
  }

  /// Applies rows from sync_pull. A task with a queued change keeps the
  /// local copy: the push decides which edit wins.
  Future<void> applyPulled(
    String userId,
    List<Map<String, dynamic>> rows,
  ) async {
    final db = await _open;
    await db.transaction((txn) async {
      await _setOwner(txn, userId);
      for (final r in rows) {
        final id = r['task_id'] as String;
        final queued = await txn.query(
          'outbox',
          where: 'task_id = ?',
          whereArgs: [id],
        );
        if (queued.isNotEmpty) continue;
        if (r['deleted_at'] != null) {
          await txn.delete('tasks', where: 'id = ?', whereArgs: [id]);
          continue;
        }
        try {
          await txn.insert('tasks', {
            'id': id,
            'updated_at': r['updated_at'],
            'json': jsonEncode(Task.fromDb(r).toJson()),
          }, conflictAlgorithm: ConflictAlgorithm.replace);
        } catch (e) {
          debugPrint('TaskStore: skipped pulled task $id: $e');
        }
      }
    });
    _changes.add(null);
  }

  Future<String?> getMeta(String key) async {
    final db = await _open;
    final rows = await db.query('meta', where: 'key = ?', whereArgs: [key]);
    return rows.isEmpty ? null : rows.first['value'] as String;
  }

  Future<void> setMeta(String key, String? value) async {
    final db = await _open;
    if (value == null) {
      await db.delete('meta', where: 'key = ?', whereArgs: [key]);
    } else {
      await db.insert('meta', {
        'key': key,
        'value': value,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  static Future<void> _setOwner(Transaction txn, String userId) => txn.insert(
    'meta',
    {'key': 'user_id', 'value': userId},
    conflictAlgorithm: ConflictAlgorithm.replace,
  );

  Future<void> clear() async {
    final db = await _open;
    await db.transaction((txn) async {
      await txn.delete('tasks');
      await txn.delete('outbox');
      await txn.delete('meta');
    });
    _changes.add(null);
  }
}
