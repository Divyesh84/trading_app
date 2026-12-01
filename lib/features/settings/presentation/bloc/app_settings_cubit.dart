import 'package:equatable/equatable.dart';

import 'package:trading_app/core/bloc/safe_cubit.dart';

part 'app_settings_state.dart';

/// Display settings from the debug sheet. Session-only on purpose: the
/// performance overlay is for checking one run, not a saved preference.
class AppSettingsCubit extends SafeCubit<AppSettingsState> {
  AppSettingsCubit() : super(const AppSettingsState());

  void showPerformanceOverlay() => emit(const AppSettingsState(showPerformanceOverlay: true));

  void hidePerformanceOverlay() => emit(const AppSettingsState());
}
