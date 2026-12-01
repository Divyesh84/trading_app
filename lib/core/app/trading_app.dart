import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:trading_app/core/app/app_bloc_provider.dart';
import 'package:trading_app/core/navigation/route_generator.dart';
import 'package:trading_app/core/theme/app_theme.dart';
import 'package:trading_app/features/market/presentation/widgets/feed_lifecycle_observer.dart';
import 'package:trading_app/features/settings/presentation/bloc/app_settings_cubit.dart';

/// The app: app-wide blocs, then the router. Dependencies must already be
/// registered (`configureDependencies`).
class TradingApp extends StatefulWidget {
  const TradingApp({super.key});

  @override
  State<TradingApp> createState() => _TradingAppState();
}

class _TradingAppState extends State<TradingApp> {
  final ThemeData _light = AppTheme.light();
  final ThemeData _dark = AppTheme.dark();

  /// One router per app, so a fresh app (or test) starts on the first tab.
  final GoRouter _router = RouteGenerator.createRouter();

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppBlocProvider(
      child: FeedLifecycleObserver(
        child: BlocSelector<AppSettingsCubit, AppSettingsState, bool>(
          selector: (settings) => settings.showPerformanceOverlay,
          builder: (context, showOverlay) => MaterialApp.router(
            title: '021 Trade',
            debugShowCheckedModeBanner: false,
            theme: _light,
            darkTheme: _dark,
            showPerformanceOverlay: showOverlay,
            routerConfig: _router,
          ),
        ),
      ),
    );
  }
}
