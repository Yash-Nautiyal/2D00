import 'package:flutter/material.dart';
import 'package:task_app/core/actions/task_actions.dart';

enum TaskPriority { low, medium, high }

enum TaskStatus { todo, inProgress, completed, overdue }

class TaskData {
  final TaskStatus status;
  final int value;
  final Color color;

  TaskData({
    this.status = TaskStatus.todo,
    required this.value,
    required this.color,
  });
}

class SubTask {
  final String id;
  final String title;
  bool isCompleted;

  SubTask({required this.id, required this.title, this.isCompleted = false});

  SubTask copyWith({String? id, String? title, bool? isCompleted}) {
    return SubTask(
      id: id ?? this.id,
      title: title ?? this.title,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }

  Map<String, dynamic> toJson() {
    return {'id': id, 'title': title, 'isCompleted': isCompleted};
  }

  factory SubTask.fromJson(Map<String, dynamic> json) {
    return SubTask(
      id: json['id'] as String,
      title: json['title'] as String,
      isCompleted: json['isCompleted'] as bool,
    );
  }
}

class Task {
  final String id;
  final String title;
  final String description;
  final DateTime dueDate; // This will now include both date and time
  final TaskPriority priority;
  final List<SubTask> subtasks;
  final List<String> tags;
  final DateTime? completedAt;
  final String remind; // one of reminderOptions, e.g. '15 min'

  Task({
    required this.id,
    required this.title,
    required this.description,
    required this.dueDate,
    this.completedAt,
    this.priority = TaskPriority.medium,
    this.subtasks = const [],
    this.tags = const [],
    this.remind = 'At due',
  });

  /// Done is completedAt != null; late and in progress follow from the due
  /// date and subtasks, so nothing stores a status.
  TaskStatus get status => getTaskStatus(this, completedAt != null);

  /// Ticked or un-ticked. Keeps the first completion time when already done.
  Task withCompleted(bool done) => Task(
    id: id,
    title: title,
    description: description,
    dueDate: dueDate,
    completedAt: done ? (completedAt ?? DateTime.now()) : null,
    priority: priority,
    subtasks: subtasks,
    tags: tags,
    remind: remind,
  );

  Task copyWith({
    String? id,
    String? title,
    String? description,
    DateTime? dueDate,
    DateTime? completedAt,
    TaskPriority? priority,
    List<SubTask>? subtasks,
    List<String>? tags,
    String? remind,
  }) {
    return Task(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      dueDate: dueDate ?? this.dueDate,
      completedAt: completedAt ?? this.completedAt,
      priority: priority ?? this.priority,
      subtasks: subtasks ?? this.subtasks,
      tags: tags ?? this.tags,
      remind: remind ?? this.remind,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'dueDate': dueDate.toUtc().toIso8601String(),
      'completedAt': completedAt?.toUtc().toIso8601String(),
      'priority': getPriorityText(priority).toLowerCase(),
      'subtasks': subtasks.map((st) => st.toJson()).toList(),
      'tags': tags,
      'remind': remind,
    };
  }

  factory Task.fromJson(Map<String, dynamic> json) {
    return Task(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      dueDate: DateTime.parse(json['dueDate'] as String).toLocal(),
      completedAt:
          (json['completedAt'] == null ||
                  (json['completedAt'] is String &&
                      json['completedAt'].isEmpty))
              ? null
              : DateTime.parse(json['completedAt'] as String).toLocal(),
      priority: TaskPriority.values.firstWhere(
        (e) => e.toString().split('.').last == json['priority'],
        orElse: () => TaskPriority.medium,
      ),
      subtasks:
          (json['subtasks'] != null ? json['subtasks'] as List<dynamic> : [])
              .map((st) => SubTask.fromJson(st as Map<String, dynamic>))
              .toList(),
      tags:
          (json['tags'] != null ? json['tags'] as List<dynamic> : [])
              .map((e) => e as String)
              .toList(),
      remind: json['remind'] as String? ?? 'At due',
    );
  }

  factory Task.fromDb(Map<String, dynamic> json) {
    return Task(
      id: json['task_id'] as String,
      title: json['title'] as String,
      description: json['description'] as String? ?? '',
      dueDate: DateTime.parse(json['due_date'] as String).toLocal(),
      completedAt:
          (json['completed_at'] == null ||
                  (json['completed_at'] is String &&
                      json['completed_at'].isEmpty))
              ? null
              : DateTime.parse(json['completed_at'] as String).toLocal(),
      priority: TaskPriority.values.firstWhere(
        (e) => e.toString().split('.').last == json['priority'],
        orElse: () => TaskPriority.medium,
      ),
      subtasks:
          (json['subtasks'] != null ? json['subtasks'] as List<dynamic> : [])
              .map((st) => SubTask.fromJson(st as Map<String, dynamic>))
              .toList(),
      tags:
          (json['tags'] != null ? json['tags'] as List<dynamic> : [])
              .map((e) => e as String)
              .toList(),
      remind: json['remind'] as String? ?? 'At due',
    );
  }
}
