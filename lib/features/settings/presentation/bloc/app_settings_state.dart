part of 'app_settings_cubit.dart';

final class AppSettingsState extends Equatable {
  const AppSettingsState({this.showPerformanceOverlay = false});

  /// Frame-timing graphs over the app, for checking jank under load.
  final bool showPerformanceOverlay;

  @override
  List<Object> get props => [showPerformanceOverlay];
}
