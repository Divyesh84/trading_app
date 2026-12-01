import 'package:flutter/foundation.dart';

import 'package:trading_app/features/trading/application/portfolio_controller.dart';

/// The bottom-navigation destinations.
enum HomeTab { watchlist, market, holdings, orders }

/// Debug/display preferences that live for the session.
class AppSettings {
  final ValueNotifier<bool> showPerformanceOverlay = ValueNotifier<bool>(false);

  void dispose() => showPerformanceOverlay.dispose();
}

/// The long-lived objects the screens still reach through
/// `AppScope.of(context)` while the remaining features move to blocs. Built
/// by `configureDependencies` (see `core/injector/injector.dart`). Prices,
/// the feed and watchlists already live in their own blocs.
class AppServices {
  AppServices({required this.portfolio});

  final PortfolioController portfolio;
  final AppSettings settings = AppSettings();
  final ValueNotifier<HomeTab> currentTab = ValueNotifier<HomeTab>(HomeTab.watchlist);

  void dispose() {
    portfolio.dispose();
    settings.dispose();
    currentTab.dispose();
  }
}
