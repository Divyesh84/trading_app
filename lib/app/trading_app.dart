import 'package:material_ui/material_ui.dart';

import 'package:trading_app/app/app_scope.dart';
import 'package:trading_app/app/app_services.dart';
import 'package:trading_app/app/home_shell.dart';
import 'package:trading_app/core/theme/app_theme.dart';

class TradingApp extends StatefulWidget {
  const TradingApp({super.key, required this.services});

  final AppServices services;

  @override
  State<TradingApp> createState() => _TradingAppState();
}

class _TradingAppState extends State<TradingApp> with WidgetsBindingObserver {
  final ThemeData _light = AppTheme.light();
  final ThemeData _dark = AppTheme.dark();

  /// True when *we* paused the feed because the app went to the background,
  /// so we only auto-resume a feed the user didn't pause themselves.
  bool _pausedForBackground = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final feed = widget.services.feed;
    if (state == AppLifecycleState.paused && feed.isRunning.value) {
      feed.stop();
      _pausedForBackground = true;
    } else if (state == AppLifecycleState.resumed && _pausedForBackground) {
      _pausedForBackground = false;
      feed.start();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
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
    );
  }
}
