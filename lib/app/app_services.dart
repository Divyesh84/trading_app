import 'package:flutter/foundation.dart';

import 'package:trading_app/features/trading/application/portfolio_controller.dart';
import 'package:trading_app/features/watchlist/application/watchlist_controller.dart';

/// The bottom-navigation destinations.
enum HomeTab { watchlist, market, holdings, orders }

/// Debug/display preferences that live for the session.
class AppSettings {
  final ValueNotifier<bool> showPerformanceOverlay = ValueNotifier<bool>(false);

  void dispose() => showPerformanceOverlay.dispose();
}

/// The long-lived objects the screens still reach through
/// `AppScope.of(context)` while the remaining features move to blocs. Built
/// by `configureDependencies` (see `core/injector/injector.dart`). Prices and
/// the feed already live in `QuotesBloc` and `MarketFeedCubit`.
class AppServices {
  AppServices({
    required this.watchlists,
    required this.portfolio,
  });

  final WatchlistController watchlists;
  final PortfolioController portfolio;
  final AppSettings settings = AppSettings();
  final ValueNotifier<HomeTab> currentTab = ValueNotifier<HomeTab>(HomeTab.watchlist);

  void dispose() {
    watchlists.dispose();
    portfolio.dispose();
    settings.dispose();
    currentTab.dispose();
  }
}
