import 'package:material_ui/material_ui.dart';

import 'package:trading_app/app/app_bloc_provider.dart';
import 'package:trading_app/app/app_scope.dart';
import 'package:trading_app/app/app_services.dart';
import 'package:trading_app/app/home_shell.dart';
import 'package:trading_app/core/theme/app_theme.dart';
import 'package:trading_app/features/market/presentation/widgets/feed_lifecycle_observer.dart';

class TradingApp extends StatefulWidget {
  const TradingApp({super.key, required this.services});

  final AppServices services;

  @override
  State<TradingApp> createState() => _TradingAppState();
}

class _TradingAppState extends State<TradingApp> {
  final ThemeData _light = AppTheme.light();
  final ThemeData _dark = AppTheme.dark();

  @override
  Widget build(BuildContext context) {
    return AppBlocProvider(
      child: FeedLifecycleObserver(
        child: AppScope(
          services: widget.services,
          child: ValueListenableBuilder<bool>(
            valueListenable: widget.services.settings.showPerformanceOverlay,
            builder: (context, showOverlay, _) => MaterialApp(
              title: '021 Trade',
              debugShowCheckedModeBanner: false,
              theme: _light,
              darkTheme: _dark,
              showPerformanceOverlay: showOverlay,
              home: const HomeShell(),
            ),
          ),
        ),
      ),
    );
  }
}
