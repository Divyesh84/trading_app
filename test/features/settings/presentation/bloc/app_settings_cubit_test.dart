import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:trading_app/features/settings/presentation/bloc/app_settings_cubit.dart';

void main() {
  test('starts with the performance overlay off', () {
    expect(AppSettingsCubit().state.showPerformanceOverlay, isFalse);
  });

  blocTest<AppSettingsCubit, AppSettingsState>(
    'shows and hides the performance overlay',
    build: AppSettingsCubit.new,
    act: (cubit) => cubit
      ..showPerformanceOverlay()
      ..hidePerformanceOverlay(),
    expect: () => const [
      AppSettingsState(showPerformanceOverlay: true),
      AppSettingsState(),
    ],
  );
}
