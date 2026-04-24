import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:task_app/core/actions/task_actions.dart'
    show getTaskStatus, getTaskStatusString;
import 'package:task_app/core/data/models/task_filter.dart' show FilterState;
import 'package:task_app/core/data/models/task_model.dart';
import 'package:task_app/core/data/repositories/task_respository.dart';

part 'dashboard_event.dart';
part 'dashboard_state.dart';

class DashboardBloc extends Bloc<DashboardEvent, DashboardState> {
  final TaskRepository taskRepository;
  RealtimeChannel? _updatesChannel;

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
    on<TaskUpdatedFromDb>(_onTaskUpdatedFromDb);
  }

  @override
  Future<void> close() async {
    try {
      final channel = _updatesChannel;
      if (channel != null) {
        await Supabase.instance.client.removeChannel(channel);
      }
    } catch (_) {}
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

    emit(DashboardLoadingState());
    try {
      final alltasks = await taskRepository.fetchAllTasks(event.userId);
      final filteredTasks = taskRepository.filterTask(
        alltasks,
        previousFilters,
        tabIndex: previousTabIndex,
      );
      emit(
        DashboardDataLoadedState(
          alltasks: alltasks,
          filteredTasks: filteredTasks,
          currentFilters: previousFilters,
          currentTaskIndex: previousTabIndex,
        ),
      );
      // Close any old channel
      try {
        final oldChannel = _updatesChannel;
        if (oldChannel != null) {
          await Supabase.instance.client.removeChannel(oldChannel);
        }
      } catch (_) {}

      // SUBSCRIBE: only UPDATE events on public.tasks
      _updatesChannel =
          Supabase.instance.client
              .channel('public:tasks:updates:${event.userId}')
              .onPostgresChanges(
                event: PostgresChangeEvent.update,
                schema: 'public',
                table: 'tasks',
                callback: (payload) {
                  final newRow = payload.newRecord;
                  if (newRow['user_id']?.toString() != event.userId) return;

                  final updated = Task.fromDb(newRow); // your mapper
                  add(TaskUpdatedFromDb(updated));
                },
              )
              .subscribe();
    } catch (e) {
      emit(DashboardDataErrorState(error: e.toString()));
    }
  }

  void _onTaskUpdatedFromDb(TaskUpdatedFromDb e, Emitter<DashboardState> emit) {
    final s = state;
    if (s is! DashboardDataLoadedState) return;

    final idx = s.alltasks.indexWhere((t) => t.id == e.task.id);
    if (idx < 0) return;

    final prev = s.alltasks[idx];
    // Detect actual change (e.g., status changed) without oldRecord:
    final changed = prev.status != e.task.status;

    if (!changed) return;

    final newAll = List<Task>.from(s.alltasks)..[idx] = e.task;
    final newFiltered = taskRepository.filterTask(
      newAll,
      s.currentFilters,
      tabIndex: s.currentTaskIndex,
    );
    emit(s.copyWith(alltasks: newAll, filteredTasks: newFiltered));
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
          emit(
            DashboardDataSucssfulState(
              successMessage: "Task added successfully",
            ),
          );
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
        emit(
          DashboardDataSucssfulState(
            successMessage: "Task updated successfully",
          ),
        );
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
        await taskRepository.deleteSubTask(event.userId, event.subtaskId);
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
              return task.copyWith(
                completedAt: allTasksCompleted ? DateTime.now() : null,
                status:
                    allTasksCompleted
                        ? TaskStatus.completed
                        : getTaskStatus(task, allTasksCompleted),
              );
            }
            return task;
          }).toList();

      final finalFilteredTasks =
          updatedFilteredTasks.map((task) {
            if (task.id == event.taskId && allTasksCompleted) {
              return task.copyWith(
                completedAt: allTasksCompleted ? DateTime.now() : null,

                status:
                    allTasksCompleted
                        ? TaskStatus.completed
                        : getTaskStatus(task, allTasksCompleted),
              );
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
        await taskRepository.toggleSubTaskStatus(
          event.userId,
          event.subtaskId,
          event.isCompleted,
        );

        final updatedTask = finalAllTasks.firstWhere(
          (t) => t.id == event.taskId,
        );
        final nextStatus = getTaskStatusString(updatedTask.status);

        await taskRepository.toggleTaskStatus(
          event.userId,
          event.taskId,
          nextStatus,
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
      final task = state.alltasks.firstWhere((t) => t.id == event.taskId);
      final updatedList =
          state.alltasks
              .map(
                (t) =>
                    t.id == event.taskId
                        ? t.copyWith(
                          status: getTaskStatus(t, event.isCompleted),
                          completedAt:
                              event.isCompleted ? DateTime.now() : null,
                          subtasks:
                              event.isCompleted
                                  ? t.subtasks
                                      .map((s) => s.copyWith(isCompleted: true))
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
                        ? t.copyWith(
                          status: getTaskStatus(t, event.isCompleted),
                          completedAt:
                              event.isCompleted ? DateTime.now() : null,

                          subtasks:
                              event.isCompleted
                                  ? t.subtasks
                                      .map((s) => s.copyWith(isCompleted: true))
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
        await taskRepository.toggleTaskStatus(
          event.userId,
          event.taskId,
          getTaskStatusString(getTaskStatus(task, event.isCompleted)),
        );
        if (event.isCompleted) {
          emit(DashboardTaskCompletedState());
        }

        emit(
          DashboardDataSucssfulState(
            successMessage: "Task status updated successfully",
          ),
        );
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
