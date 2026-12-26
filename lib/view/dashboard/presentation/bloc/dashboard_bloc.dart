import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:task_app/core/core.dart';

part 'dashboard_event.dart';
part 'dashboard_state.dart';

class DashboardBloc extends Bloc<DashboardEvent, DashboardState> {
  final TaskRepository taskRepository;
  StreamSubscription<List<Task>>? _watchSub;

  DashboardBloc({required this.taskRepository}) : super(DashboardInitial()) {
    on<DashboardLoadTasksEvent>(_onLoadTasks);
    on<DashboardAddTaskEvent>(_onAddTask);
    on<DashboardUpdateTaskEvent>(_onUpdateTask);
    on<DashboardDeleteTaskEvent>(_onDeleteTask);
    on<DashboardHighlightTaskEvent>(_onHighlightTask);
    on<DashboardUpdateFiltersEvent>(_onFilterChanged);
    on<DashboardTabChangedEvent>(_onTabChanged);
    on<DashboardDeleteSubTaskEvent>(_onDeleteSubTask);
    on<DashboardUpdateSubTaskStatusEvent>(_onUpdateSubTaskStatus);
    on<DashboardUpdateTaskStatusEvent>(_onUpdateTaskStatus);
    on<DashboardRescheduleTasksEvent>(_onRescheduleTasks);
    on<TasksChangedLocally>(_onTasksChangedLocally);
  }

  /// The store changed (a write or a pull): show its list, keeping filters.
  void _onTasksChangedLocally(
    TasksChangedLocally e,
    Emitter<DashboardState> emit,
  ) {
    final s = state;
    if (s is! DashboardDataLoadedState) return;
    emit(
      s.copyWith(
        alltasks: e.tasks,
        filteredTasks: taskRepository.filterTask(
          e.tasks,
          s.currentFilters,
          tabIndex: s.currentTaskIndex,
        ),
      ),
    );
  }

  Future<void> _onRescheduleTasks(
    DashboardRescheduleTasksEvent event,
    Emitter<DashboardState> emit,
  ) async {
    final s = state;
    if (s is! DashboardDataLoadedState) return;
    final now = DateTime.now();
    final moved = {
      for (final t in s.alltasks.where((t) => event.taskIds.contains(t.id)))
        t.id: moveTask(t, moveToDay(t.dueDate, event.day, now), now),
    };
    final all = s.alltasks.map((t) => moved[t.id] ?? t).toList();
    final next = s.copyWith(
      alltasks: all,
      filteredTasks: taskRepository.filterTask(
        all,
        s.currentFilters,
        tabIndex: s.currentTaskIndex,
      ),
    );
    emit(next);
    try {
      for (final t in moved.values) {
        await taskRepository.updateTask(event.userId, t);
      }
      final n = moved.length;
      emit(
        DashboardDataSucssfulState(
          successMessage: n == 1 ? 'Task moved' : '$n tasks moved',
        ),
      );
      emit(next);
    } catch (_) {
      emit(DashboardDataErrorState(error: 'Error moving tasks'));
      emit(s);
    }
  }

  @override
  Future<void> close() async {
    await _watchSub?.cancel();
    taskRepository.dispose();
    return super.close();
  }

  Future<void> _onLoadTasks(
    DashboardLoadTasksEvent event,
    Emitter<DashboardState> emit,
  ) async {
    final previousState = state;
    final previousFilters =
        previousState is DashboardDataLoadedState
            ? previousState.currentFilters
            : FilterState();
    final previousTabIndex =
        previousState is DashboardDataLoadedState
            ? previousState.currentTaskIndex
            : 0;

    DashboardDataLoadedState loaded(List<Task> alltasks) =>
        DashboardDataLoadedState(
          alltasks: alltasks,
          filteredTasks: taskRepository.filterTask(
            alltasks,
            previousFilters,
            tabIndex: previousTabIndex,
          ),
          currentFilters: previousFilters,
          currentTaskIndex: previousTabIndex,
        );

    // Show the saved list at once; the network answer replaces it.
    final cached = await taskRepository
        .cachedTasks(event.userId)
        .catchError((_) => null);
    emit(cached != null ? loaded(cached) : DashboardLoadingState());
    try {
      emit(loaded(await taskRepository.fetchAllTasks(event.userId)));
      _watchSub ??= taskRepository
          .watch(event.userId)
          .listen((tasks) => add(TasksChangedLocally(tasks)));
    } catch (e) {
      emit(DashboardDataErrorState(error: e.toString()));
    }
  }

  Future<void> _onAddTask(
    DashboardAddTaskEvent event,
    Emitter<DashboardState> emit,
  ) async {
    if (state is DashboardDataLoadedState) {
      final s = state as DashboardDataLoadedState;
      final newAll = List<Task>.from(s.alltasks)..add(event.task);
      final newFiltered = taskRepository.filterTask(
        newAll,
        s.currentFilters,
        tabIndex: s.currentTaskIndex,
      );
      emit(s.copyWith(alltasks: newAll, filteredTasks: newFiltered));
      if (event.userId != '') {
        try {
          await taskRepository.addTask(event.userId, event.task);
          // No success toast: the new task appears in the list.
          emit(s.copyWith(alltasks: newAll, filteredTasks: newFiltered));
        } catch (e) {
          emit(DashboardDataErrorState(error: 'Error adding task'));
          emit(s);
        }
      } else {
        emit(DashboardDataErrorState(error: 'Error adding task'));
        emit(s);
        debugPrint('No user ID');
      }
    }
  }

  Future<void> _onUpdateTask(
    DashboardUpdateTaskEvent event,
    Emitter<DashboardState> emit,
  ) async {
    if (state is DashboardDataLoadedState) {
      final current = state as DashboardDataLoadedState;
      final updatedList =
          current.alltasks
              .map((t) => t.id == event.task.id ? event.task : t)
              .toList();
      final updatedFilteredTasks =
          current.filteredTasks
              .map((t) => t.id == event.task.id ? event.task : t)
              .toList();

      emit(
        current.copyWith(
          alltasks: updatedList,
          filteredTasks: updatedFilteredTasks,
        ),
      );
      try {
        await taskRepository.updateTask(event.userId, event.task);
        // No success toast: the edit is already on screen.
        emit(
          current.copyWith(
            alltasks: updatedList,
            filteredTasks: updatedFilteredTasks,
          ),
        );
      } on Exception {
        emit(DashboardDataErrorState(error: 'Error updating task'));
        emit(current);
      }
    }
  }

  Future<void> _onDeleteTask(
    DashboardDeleteTaskEvent event,
    Emitter<DashboardState> emit,
  ) async {
    if (state is DashboardDataLoadedState) {
      final current = state as DashboardDataLoadedState;
      final updatedList =
          current.alltasks.where((t) => t.id != event.taskId).toList();
      final updatedFilteredTasks =
          current.filteredTasks.where((t) => t.id != event.taskId).toList();

      emit(
        current.copyWith(
          alltasks: updatedList,
          filteredTasks: updatedFilteredTasks,
        ),
      );
      try {
        await taskRepository.deleteTask(event.userId, event.taskId);
        emit(
          DashboardDataSucssfulState(
            successMessage: "Task deleted successfully",
          ),
        );
        emit(
          current.copyWith(
            alltasks: updatedList,
            filteredTasks: updatedFilteredTasks,
          ),
        );
      } on Exception {
        emit(DashboardDataErrorState(error: 'Error deleting task'));
        emit(current);
      }
    }
  }

  void _onHighlightTask(
    DashboardHighlightTaskEvent event,
    Emitter<DashboardState> emit,
  ) {
    if (state is DashboardDataLoadedState) {
      // set the ID to be highlighted; UI should react by scrolling/flashing
      emit(
        DashboardDataLoadedState(
          alltasks: (state as DashboardDataLoadedState).alltasks,
          highlightedTaskId: event.highlightedTaskId,
          filteredTasks: (state as DashboardDataLoadedState).filteredTasks,
          currentFilters: (state as DashboardDataLoadedState).currentFilters,
          currentTaskIndex:
              (state as DashboardDataLoadedState).currentTaskIndex,
        ),
      );
    }
  }

  void _onFilterChanged(
    DashboardUpdateFiltersEvent event,
    Emitter<DashboardState> emit,
  ) {
    final state = this.state;
    if (state is DashboardDataLoadedState) {
      // Apply the filter to allTasks
      final filtered = taskRepository.filterTask(
        state.alltasks,
        event.filters,
        tabIndex: state.currentTaskIndex,
      );

      emit(
        state.copyWith(
          filteredTasks: filtered,
          currentFilters: event.filters,
          alltasks: state.alltasks,
        ),
      );
    }
  }

  void _onTabChanged(
    DashboardTabChangedEvent event,
    Emitter<DashboardState> emit,
  ) {
    final state = this.state;
    if (state is DashboardDataLoadedState) {
      // re-filter using both the new tabIndex and existing filters
      final newFiltered = taskRepository.filterTask(
        state.alltasks,
        state.currentFilters,
        tabIndex: event.tabIndex,
      );

      emit(
        state.copyWith(
          currentTaskIndex: event.tabIndex,
          filteredTasks: newFiltered,
        ),
      );
    }
  }

  FutureOr<void> _onDeleteSubTask(
    DashboardDeleteSubTaskEvent event,
    Emitter<DashboardState> emit,
  ) async {
    final state = this.state;
    if (state is DashboardDataLoadedState) {
      final updatedList =
          state.alltasks
              .map(
                (t) =>
                    t.id == event.taskId
                        ? t.copyWith(
                          subtasks:
                              t.subtasks
                                  .where((s) => s.id != event.subtaskId)
                                  .toList(),
                        )
                        : t,
              )
              .toList();

      final updatedFilteredTasks =
          state.filteredTasks
              .map(
                (t) =>
                    t.id == event.taskId
                        ? t.copyWith(
                          subtasks:
                              t.subtasks
                                  .where((s) => s.id != event.subtaskId)
                                  .toList(),
                        )
                        : t,
              )
              .toList();
      emit(
        state.copyWith(
          alltasks: updatedList,
          filteredTasks: updatedFilteredTasks,
        ),
      );
      try {
        await taskRepository.updateTask(
          event.userId,
          updatedList.firstWhere((t) => t.id == event.taskId),
        );
        emit(
          DashboardDataSucssfulState(
            successMessage: "Subtask deleted successfully",
          ),
        );
        emit(
          state.copyWith(
            alltasks: updatedList,
            filteredTasks: updatedFilteredTasks,
          ),
        );
      } on Exception {
        emit(DashboardDataErrorState(error: 'Error deleting subtask'));
        emit(state);
      }
    }
  }

  FutureOr<void> _onUpdateSubTaskStatus(
    DashboardUpdateSubTaskStatusEvent event,
    Emitter<DashboardState> emit,
  ) async {
    final state = this.state;
    if (state is DashboardDataLoadedState) {
      // Step 1: Update subtasks in allTasks
      final updatedAllTasks =
          state.alltasks.map((task) {
            if (task.id == event.taskId) {
              final updatedSubTasks =
                  task.subtasks.map((subtask) {
                    if (subtask.id == event.subtaskId) {
                      return subtask.copyWith(isCompleted: event.isCompleted);
                    }
                    return subtask;
                  }).toList();
              return task.copyWith(subtasks: updatedSubTasks);
            }
            return task;
          }).toList();

      // Step 2: Update subtasks in filteredTasks
      final updatedFilteredTasks =
          state.filteredTasks.map((task) {
            if (task.id == event.taskId) {
              final updatedSubTasks =
                  task.subtasks.map((subtask) {
                    if (subtask.id == event.subtaskId) {
                      return subtask.copyWith(isCompleted: event.isCompleted);
                    }
                    return subtask;
                  }).toList();
              return task.copyWith(subtasks: updatedSubTasks);
            }
            return task;
          }).toList();

      // Step 3: Check if all subtasks are completed

      final bool allTasksCompleted = updatedAllTasks
          .firstWhere((t) => t.id == event.taskId)
          .subtasks
          .every((s) => s.isCompleted);
      debugPrint('All tasks completed: $allTasksCompleted');
      // Step 4: If all subtasks completed, update task status
      final finalAllTasks =
          updatedAllTasks.map((task) {
            if (task.id == event.taskId) {
              return task.withCompleted(allTasksCompleted);
            }
            return task;
          }).toList();

      final finalFilteredTasks =
          updatedFilteredTasks.map((task) {
            if (task.id == event.taskId && allTasksCompleted) {
              return task.withCompleted(allTasksCompleted);
            }
            return task;
          }).toList();

      // Step 5: Emit new state before API call
      emit(
        state.copyWith(
          alltasks: finalAllTasks,
          filteredTasks: finalFilteredTasks,
        ),
      );

      // Step 6: Perform the API call
      try {
        // One request: subtask and task status are saved in one transaction.
        await taskRepository.updateTask(
          event.userId,
          finalAllTasks.firstWhere((t) => t.id == event.taskId),
        );

        if (allTasksCompleted) {
          emit(DashboardTaskCompletedState());
        }

        // Re-emit the updated task list after success
        emit(
          state.copyWith(
            alltasks: finalAllTasks,
            filteredTasks: finalFilteredTasks,
          ),
        );
      } catch (e) {
        emit(DashboardDataErrorState(error: 'Error updating subtask status'));
        emit(state); // re-emit previous UI state
      }
    }
  }

  FutureOr<void> _onUpdateTaskStatus(
    DashboardUpdateTaskStatusEvent event,
    Emitter<DashboardState> emit,
  ) async {
    final state = this.state;
    if (state is DashboardDataLoadedState) {
      final updatedList =
          state.alltasks
              .map(
                (t) =>
                    t.id == event.taskId
                        ? t
                            .withCompleted(event.isCompleted)
                            .copyWith(
                              subtasks:
                                  event.isCompleted
                                      ? t.subtasks
                                          .map(
                                            (s) =>
                                                s.copyWith(isCompleted: true),
                                          )
                                          .toList()
                                      : t.subtasks,
                            )
                        : t,
              )
              .toList();

      final updatedFilteredTasks =
          state.filteredTasks
              .map(
                (t) =>
                    t.id == event.taskId
                        ? t
                            .withCompleted(event.isCompleted)
                            .copyWith(
                              subtasks:
                                  event.isCompleted
                                      ? t.subtasks
                                          .map(
                                            (s) =>
                                                s.copyWith(isCompleted: true),
                                          )
                                          .toList()
                                      : t.subtasks,
                            )
                        : t,
              )
              .toList();
      emit(
        state.copyWith(
          alltasks: updatedList,
          filteredTasks: updatedFilteredTasks,
        ),
      );
      try {
        await taskRepository.updateTask(
          event.userId,
          updatedList.firstWhere((t) => t.id == event.taskId),
        );
        if (event.isCompleted) {
          emit(DashboardTaskCompletedState());
        }
        // No success toast: the tick itself is the feedback.
        emit(
          state.copyWith(
            alltasks: updatedList,
            filteredTasks: updatedFilteredTasks,
          ),
        );
      } catch (e) {
        emit(DashboardDataErrorState(error: 'Error updating task status'));
        emit(state);
      }
    }
  }
}
