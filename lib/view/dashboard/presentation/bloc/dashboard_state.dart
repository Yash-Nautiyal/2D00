part of 'dashboard_bloc.dart';

sealed class DashboardState extends Equatable {
  const DashboardState();
  
  @override
  List<Object> get props => [];
}

final class DashboardInitial extends DashboardState {}

final class DashboardLoading extends DashboardState {}

final class DashboardData extends DashboardState {
  final List<String> data;

  const DashboardData({required this.data});
  @override
  List<Object> get props => [data];
}

class DashboardError extends DashboardState {
  final String error;
  
  const DashboardError({required this.error});
  @override
  List<Object> get props => [error];
}