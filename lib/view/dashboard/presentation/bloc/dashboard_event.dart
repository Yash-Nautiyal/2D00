part of 'dashboard_bloc.dart';

sealed class DashboardEvent extends Equatable {
  const DashboardEvent();

  @override
  List<Object> get props => [];
}

class DashboardLoadTasksEvent extends DashboardEvent {}

class DashboardAddTaskEvent extends DashboardEvent {}

class DashboardDeleteTaskEvent extends DashboardEvent {}

class DashboardUpdateTaskEvent extends DashboardEvent {}

class DashboardHighlightTaskEvent extends DashboardEvent {}
