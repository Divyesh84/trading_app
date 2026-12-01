import 'package:flutter/foundation.dart';

import 'package:trading_app/core/storage/key_value_store.dart';
import 'package:trading_app/features/market/application/quote_store.dart';
import 'package:trading_app/features/market/data/market_data_feed.dart';
import 'package:trading_app/features/market/data/mock_market_feed.dart';
import 'package:trading_app/features/market/domain/stock.dart';
import 'package:trading_app/features/trading/application/portfolio_controller.dart';
import 'package:trading_app/features/trading/data/portfolio_repository.dart';
import 'package:trading_app/features/watchlist/application/watchlist_controller.dart';
import 'package:trading_app/features/watchlist/data/watchlist_repository.dart';

/// The bottom-navigation destinations.
enum HomeTab { watchlist, market, holdings, orders }

/// Debug/display preferences that live for the session.
class AppSettings {
  final ValueNotifier<bool> showPerformanceOverlay = ValueNotifier<bool>(false);

  void dispose() => showPerformanceOverlay.dispose();
}

/// The composition root: creates every long-lived object once and wires
/// them together. Widgets reach these through `AppScope.of(context)`.
class AppServices {
  AppServices._({
    required this.feed,
    required this.quotes,
    required this.watchlists,
    required this.portfolio,
  });

  /// Builds and starts everything. Pass a [feed] or [flushScheduler] to
  /// substitute deterministic versions in tests.
  factory AppServices.create({
    required KeyValueStore storage,
    MarketDataFeed? feed,
    FlushScheduler? flushScheduler,
  }) {
    final marketFeed = feed ??
        MockMarketFeed(
          stocks: StockUniverse.all,
          ticksPerSecondPerStock: FeedDefaults.ticksPerSecondPerStock,
        );
    final quotes = QuoteStore(
      feed: marketFeed,
      stocks: StockUniverse.all,
      scheduler: flushScheduler,
    );
    final services = AppServices._(
      feed: marketFeed,
      quotes: quotes,
      watchlists: WatchlistController(repository: WatchlistRepository(storage))..load(),
      portfolio: PortfolioController(
        repository: PortfolioRepository(storage),
        quotes: quotes,
      )..load(),
    );
    marketFeed.start();
    return services;
  }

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
