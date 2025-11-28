// import 'package:flutter/material.dart';
// import 'package:task_app/core/data/models/task_model.dart';

// import 'dart:math';

// final _random = Random();

// String _randomId() =>
//     List.generate(8, (_) => _random.nextInt(16).toRadixString(16)).join();

// final List<Task> tasks = [
//   Task(
//     id: _randomId(),
//     title: 'Complete Project Documentation',
//     description:
//         'Write comprehensive documentation for the Flutter project including setup instructions and architecture overview.',
//     dueDate: DateTime.now().add(const Duration(days: 2)),
//     dueTime: const TimeOfDay(hour: 17, minute: 0),
//     priority: TaskPriority.high,
//     status: TaskStatus.inProgress,
//     subtasks: [
//       SubTask(id: _randomId(), title: 'Write Setup Guide', isCompleted: true),
//       SubTask(id: _randomId(), title: 'Document Architecture'),
//       SubTask(id: _randomId(), title: 'Add API Documentation'),
//     ],
//     tags: ['documentation', 'project'],
//   ),
//   Task(
//     id: _randomId(),
//     title: 'Complete Project Documentatio 2',
//     description:
//         'Write comprehensive documentation for the Flutter project including setup instructions and architecture overview.',
//     dueDate: DateTime.now().add(const Duration(days: 2)),
//     dueTime: const TimeOfDay(hour: 17, minute: 0),
//     priority: TaskPriority.high,
//     status: TaskStatus.completed,
//     subtasks: [
//       SubTask(id: _randomId(), title: 'Write Setup Guide', isCompleted: true),
//       SubTask(id: _randomId(), title: 'Document Architecture'),
//       SubTask(id: _randomId(), title: 'Add API Documentation'),
//     ],
//     tags: ['documentation', 'project'],
//   ),
//   Task(
//     id: _randomId(),
//     title: 'Complete Project Documentation 3',
//     description:
//         'Write comprehensive documentation for the Flutter project including setup instructions and architecture overview.',
//     dueDate: DateTime.now().add(const Duration(days: 2)),
//     dueTime: const TimeOfDay(hour: 17, minute: 0),
//     priority: TaskPriority.high,
//     status: TaskStatus.inProgress,
//     subtasks: [
//       SubTask(id: _randomId(), title: 'Write Setup Guide', isCompleted: true),
//       SubTask(id: _randomId(), title: 'Document Architecture'),
//       SubTask(id: _randomId(), title: 'Add API Documentation'),
//     ],
//     tags: ['documentation', 'project'],
//   ),
//   Task(
//     id: _randomId(),
//     title: 'Complete Project Documentation 4',
//     description:
//         'Write comprehensive documentation for the Flutter project including setup instructions and architecture overview.',
//     dueDate: DateTime.now().add(const Duration(days: 2)),
//     dueTime: const TimeOfDay(hour: 17, minute: 0),
//     priority: TaskPriority.high,
//     status: TaskStatus.overdue,
//     subtasks: [
//       SubTask(id: _randomId(), title: 'Write Setup Guide', isCompleted: true),
//       SubTask(id: _randomId(), title: 'Document Architecture'),
//       SubTask(id: _randomId(), title: 'Add API Documentation'),
//     ],
//     tags: ['documentation', 'project'],
//   ),
//   Task(
//     id: _randomId(),
//     title: 'Complete Project Documentation 5',
//     description:
//         'Write comprehensive documentation for the Flutter project including setup instructions and architecture overview.',
//     dueDate: DateTime.now().add(const Duration(days: 2)),
//     dueTime: const TimeOfDay(hour: 17, minute: 0),
//     priority: TaskPriority.high,
//     status: TaskStatus.overdue,
//     subtasks: [
//       SubTask(id: _randomId(), title: 'Write Setup Guide', isCompleted: true),
//       SubTask(id: _randomId(), title: 'Document Architecture'),
//       SubTask(id: _randomId(), title: 'Add API Documentation'),
//     ],
//     tags: ['documentation', 'project'],
//   ),
//   Task(
//     id: _randomId(),
//     title: 'Complete Project Documentation 6',
//     description:
//         'Write comprehensive documentation for the Flutter project including setup instructions and architecture overview.',
//     dueDate: DateTime.now().add(const Duration(days: 2)),
//     dueTime: const TimeOfDay(hour: 17, minute: 0),
//     priority: TaskPriority.high,
//     status: TaskStatus.todo,
//     subtasks: [
//       SubTask(id: _randomId(), title: 'Write Setup Guide', isCompleted: true),
//       SubTask(id: _randomId(), title: 'Document Architecture'),
//       SubTask(id: _randomId(), title: 'Add API Documentation'),
//     ],
//     tags: ['documentation', 'project'],
//   ),
//   Task(
//     id: _randomId(),
//     title: 'Complete Project Documentation 7',
//     description:
//         'Write comprehensive documentation for the Flutter project including setup instructions and architecture overview.',
//     dueDate: DateTime.now().add(const Duration(days: 2)),
//     dueTime: const TimeOfDay(hour: 17, minute: 0),
//     priority: TaskPriority.high,
//     status: TaskStatus.todo,
//     subtasks: [
//       SubTask(id: _randomId(), title: 'Write Setup Guide', isCompleted: true),
//       SubTask(id: _randomId(), title: 'Document Architecture'),
//       SubTask(id: _randomId(), title: 'Add API Documentation'),
//     ],
//     tags: ['documentation', 'project'],
//   ),
//   Task(
//     id: _randomId(),
//     title: 'Design Review Meeting',
//     description:
//         'Review new UI designs with the design team and gather feedback.',
//     dueDate: DateTime.now(),
//     dueTime: const TimeOfDay(hour: 14, minute: 30),
//     priority: TaskPriority.medium,
//     status: TaskStatus.todo,
//     tags: ['meeting', 'design'],
//   ),
//   Task(
//     id: _randomId(),
//     title: 'Bug Fixes',
//     description: 'Address reported bugs in the latest release.',
//     dueDate: DateTime.now().add(const Duration(days: 1)),
//     dueTime: const TimeOfDay(hour: 16, minute: 0),
//     priority: TaskPriority.high,
//     status: TaskStatus.overdue,
//     subtasks: [
//       SubTask(id: _randomId(), title: 'Fix Navigation Issue'),
//       SubTask(id: _randomId(), title: 'Resolve State Management Bug'),
//     ],
//     tags: ['bug', 'urgent'],
//   ),
//   Task(
//     id: _randomId(),
//     title: 'Bug Fixes',
//     description: 'Address reported bugs in the latest release.',
//     dueDate: DateTime.now().add(const Duration(days: 1)),
//     dueTime: const TimeOfDay(hour: 16, minute: 0),
//     priority: TaskPriority.high,
//     status: TaskStatus.overdue,
//     subtasks: [
//       SubTask(id: _randomId(), title: 'Fix Navigation Issue'),
//       SubTask(id: _randomId(), title: 'Resolve State Management Bug'),
//     ],
//     tags: ['bug', 'urgent'],
//   ),
//   Task(
//     id: _randomId(),
//     title: 'Bug Fixes',
//     description: 'Address reported bugs in the latest release.',
//     dueDate: DateTime.now().add(const Duration(days: 1)),
//     dueTime: const TimeOfDay(hour: 16, minute: 0),
//     priority: TaskPriority.high,
//     status: TaskStatus.inProgress,
//     subtasks: [
//       SubTask(id: _randomId(), title: 'Fix Navigation Issue'),
//       SubTask(id: _randomId(), title: 'Resolve State Management Bug'),
//     ],
//     tags: ['bug', 'urgent'],
//   ),
//   Task(
//     id: _randomId(),
//     title: 'Bug Fixes',
//     description: 'Address reported bugs in the latest release.',
//     dueDate: DateTime.now().add(const Duration(days: 1)),
//     dueTime: const TimeOfDay(hour: 16, minute: 0),
//     priority: TaskPriority.high,
//     status: TaskStatus.inProgress,
//     subtasks: [
//       SubTask(id: _randomId(), title: 'Fix Navigation Issue'),
//       SubTask(id: _randomId(), title: 'Resolve State Management Bug'),
//     ],
//     tags: ['bug', 'urgent'],
//   ),
//   Task(
//     id: _randomId(),
//     title: 'General Meeting',
//     description: 'Weekly team sync meeting.',
//     dueDate: DateTime.now().add(const Duration(days: 1)),
//     dueTime: const TimeOfDay(hour: 9, minute: 0),
//     priority: TaskPriority.medium,
//     status: TaskStatus.completed,
//     tags: ['meeting'],
//   ),
//   Task(
//     id: _randomId(),
//     title: 'Plan Execution',
//     description: 'Execute the quarterly plan.',
//     dueDate: DateTime.now().add(const Duration(days: 3)),
//     dueTime: const TimeOfDay(hour: 12, minute: 0),
//     priority: TaskPriority.high,
//     status: TaskStatus.todo,
//     tags: ['planning'],
//   ),
//   Task(
//     id: _randomId(),
//     title: 'Plan Execution 2',
//     description: 'Execute the quarterly plan.',
//     dueDate: DateTime.now().add(const Duration(days: 3)),
//     dueTime: const TimeOfDay(hour: 12, minute: 0),
//     priority: TaskPriority.high,
//     status: TaskStatus.overdue,
//     tags: ['planning'],
//   ),
//   Task(
//     id: _randomId(),
//     title: 'Plan Execution 3',
//     description: 'Execute the quarterly plan.',
//     dueDate: DateTime.now().add(const Duration(days: 7)),
//     dueTime: const TimeOfDay(hour: 12, minute: 0),
//     priority: TaskPriority.high,
//     status: TaskStatus.inProgress,
//     tags: ['planning'],
//   ),
// ];
