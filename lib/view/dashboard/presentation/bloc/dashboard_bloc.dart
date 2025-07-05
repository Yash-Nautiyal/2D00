import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:task_app/core/data/models/task_filter.dart' show FilterState;
import 'package:task_app/core/data/models/task_model.dart';
import 'package:task_app/core/data/repositories/task_respository.dart';

part 'dashboard_event.dart';
part 'dashboard_state.dart';

class DashboardBloc extends Bloc<DashboardEvent, DashboardState> {
  final TaskRepository taskRepository;
  DashboardBloc({required this.taskRepository}) : super(DashboardInitial()) {
    on<DashboardLoadTasksEvent>(_onLoadTasks);
    on<DashboardAddTaskEvent>(_onAddTask);
    on<DashboardUpdateTaskEvent>(_onUpdateTask);
    on<DashboardDeleteTaskEvent>(_onDeleteTask);
    on<DashboardHighlightTaskEvent>(_onHighlightTask);
    on<DashboardUpdateFiltersEvent>(_onFilterChanged);
    on<DashboardTabChangedEvent>(_onTabChanged);
  }

  Future<void> _onLoadTasks(
    DashboardLoadTasksEvent event,
    Emitter<DashboardState> emit,
  ) async {
    emit(DashboardLoadingState());
    print("Loading");
    try {
      final alltasks = await taskRepository.fetchAllTasks(event.userId);
      final filteredTasks = taskRepository.filterTask(alltasks, FilterState());

      emit(
        DashboardDataLoadedState(
          alltasks: alltasks,
          filteredTasks: filteredTasks,
          currentFilters: FilterState(),
          currentTaskIndex: 0,
        ),
      );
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
        print('No user ID');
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
}
