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
  final DateTime dueDate;
  final TimeOfDay dueTime;
  final TaskPriority priority;
  TaskStatus status;
  final List<SubTask> subtasks;
  final List<String> tags;
  final DateTime? completedAt;

  Task({
    required this.id,
    required this.title,
    required this.description,
    required this.dueDate,
    required this.dueTime,
    this.completedAt,
    this.priority = TaskPriority.medium,
    this.status = TaskStatus.todo,
    this.subtasks = const [],
    this.tags = const [],
  });

  Task copyWith({
    String? id,
    String? title,
    String? description,
    DateTime? dueDate,
    TimeOfDay? dueTime,
    DateTime? completedAt,
    TaskPriority? priority,
    TaskStatus? status,
    List<SubTask>? subtasks,
    List<String>? tags,
  }) {
    return Task(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      dueDate: dueDate ?? this.dueDate,
      dueTime: dueTime ?? this.dueTime,
      completedAt: completedAt ?? this.completedAt,
      priority: priority ?? this.priority,
      status: status ?? this.status,
      subtasks: subtasks ?? this.subtasks,
      tags: tags ?? this.tags,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'dueDate': dueDate.toIso8601String(),
      'dueTime': {'hour': dueTime.hour, 'minute': dueTime.minute},
      'completedAt': completedAt?.toIso8601String(),
      'priority': getPriorityText(priority).toLowerCase(),
      'status': getTaskStatusString(status),
      'subtasks': subtasks.map((st) => st.toJson()).toList(),
      'tags': tags,
    };
  }

  factory Task.fromJson(Map<String, dynamic> json) {
    final dateTime = DateTime.parse(json['dueDate'] as String);
    return Task(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      dueDate: DateTime(dateTime.year, dateTime.month, dateTime.day),
      dueTime: TimeOfDay(hour: dateTime.hour, minute: dateTime.minute),
      completedAt:
          (json['completedAt'] == null ||
                  (json['completedAt'] is String &&
                      json['completedAt'].isEmpty))
              ? null
              : DateTime.parse(json['completedAt'] as String),
      priority: TaskPriority.values.firstWhere(
        (e) => e.toString().split('.').last == json['priority'],
        orElse: () => TaskPriority.medium,
      ),
      status:
          json['status'].toString().toLowerCase() == 'pending'
              ? TaskStatus.overdue
              : TaskStatus.values.firstWhere(
                (e) =>
                    e.toString().split('.').last.toLowerCase() ==
                    json['status']
                        .toString()
                        .replaceFirst("-", '')
                        .toLowerCase(),
                orElse: () => TaskStatus.todo,
              ),
      subtasks:
          (json['subtasks'] != null ? json['subtasks'] as List<dynamic> : [])
              .map((st) => SubTask.fromJson(st as Map<String, dynamic>))
              .toList(),
      tags:
          (json['tags'] != null ? json['tags'] as List<dynamic> : [])
              .map((e) => e as String)
              .toList(),
    );
  }
}
