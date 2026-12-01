import 'package:flutter/foundation.dart';

import 'package:trading_app/features/market/application/quote_store.dart';
import 'package:trading_app/features/market/data/market_data_feed.dart';
import 'package:trading_app/features/trading/application/portfolio_controller.dart';
import 'package:trading_app/features/watchlist/application/watchlist_controller.dart';

/// The bottom-navigation destinations.
enum HomeTab { watchlist, market, holdings, orders }

/// Debug/display preferences that live for the session.
class AppSettings {
  final ValueNotifier<bool> showPerformanceOverlay = ValueNotifier<bool>(false);

  void dispose() => showPerformanceOverlay.dispose();
}

/// The long-lived objects the screens use, reached through
/// `AppScope.of(context)`. Built by `configureDependencies` (see
/// `core/injector/injector.dart`), which owns their creation and wiring.
class AppServices {
  AppServices({
    required this.feed,
    required this.quotes,
    required this.watchlists,
    required this.portfolio,
  });

  final MarketDataFeed feed;
  final QuoteStore quotes;
  final WatchlistController watchlists;
  final PortfolioController portfolio;
  final AppSettings settings = AppSettings();
  final ValueNotifier<HomeTab> currentTab = ValueNotifier<HomeTab>(HomeTab.watchlist);

  Future<void> dispose() async {
    feed.stop();
    quotes.dispose();
    watchlists.dispose();
    portfolio.dispose();
    settings.dispose();
    currentTab.dispose();
    await feed.dispose();
  }
}
