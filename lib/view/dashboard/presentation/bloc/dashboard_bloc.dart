import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:task_app/core/data/models/task_model.dart';

part 'dashboard_event.dart';
part 'dashboard_state.dart';

class DashboardBloc extends Bloc<DashboardEvent, DashboardState> {
  final Task tasks;
  DashboardBloc({required this.tasks}) : super(DashboardInitial()) {
    // on<DashboardLoadTasksEvent>(_onLoadTasks);
    // on<DashboardAddTaskEvent>(_onAddTask);
    // on<DashboardUpdateTaskEvent>(_onUpdateTask);
    // on<DashboardDeleteTaskEvent>(_onDeleteTask);
    // on<DashboardHighlightTaskEvent>(_onHighlightTask);
  }

  // Future<void> _onLoadTasks(
  //   DashboardLoadTasksEvent event,
  //   Emitter<DashboardState> emit,
  // ) async {
  //   emit(DashboardLoading());
  //   try {
  //     final tasks = await taskRepository.fetchAllTasks();
  //     emit(DashboardLoaded(tasks: tasks));
  //   } catch (e) {
  //     emit(DashboardError(message: e.toString()));
  //   }
  // }

  // void _onAddTask(AddTask event, Emitter<DashboardState> emit) async {
  //   if (state is DashboardLoaded) {
  //     final current = state as DashboardLoaded;
  //     final updated = List<Task>.from(current.tasks)..add(event.task);
  //     emit(current.copyWith(tasks: updated));
  //     await taskRepository.addTask(event.task);
  //   }
  // }

  // void _onUpdateTask(UpdateTask event, Emitter<DashboardState> emit) async {
  //   if (state is DashboardLoaded) {
  //     final current = state as DashboardLoaded;
  //     final updated =
  //         current.tasks.map((t) {
  //           return t.id == event.task.id ? event.task : t;
  //         }).toList();
  //     emit(current.copyWith(tasks: updated));
  //     await taskRepository.updateTask(event.task);
  //   }
  // }

  // void _onDeleteTask(DeleteTask event, Emitter<DashboardState> emit) async {
  //   if (state is DashboardLoaded) {
  //     final current = state as DashboardLoaded;
  //     final updated = current.tasks.where((t) => t.id != event.taskId).toList();
  //     emit(current.copyWith(tasks: updated));
  //     await taskRepository.deleteTask(event.taskId);
  //   }
  // }

  // void _onHighlightTask(HighlightTask event, Emitter<DashboardState> emit) {
  //   if (state is DashboardLoaded) {
  //     final current = state as DashboardLoaded;
  //     emit(current.copyWith(highlightedTaskId: event.taskId));
  //   }
  // }
}
