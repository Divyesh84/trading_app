import 'package:trading_app/app/app_services.dart';
import 'package:trading_app/core/injector/injector_instance.dart';
import 'package:trading_app/core/services/database/key_value_store.dart';
import 'package:trading_app/features/market/application/quote_store.dart';
import 'package:trading_app/features/market/data/market_data_feed.dart';
import 'package:trading_app/features/market/data/mock_market_feed.dart';
import 'package:trading_app/features/market/domain/stock.dart';
import 'package:trading_app/features/trading/application/portfolio_controller.dart';
import 'package:trading_app/features/trading/data/portfolio_repository.dart';
import 'package:trading_app/features/watchlist/application/watchlist_controller.dart';
import 'package:trading_app/features/watchlist/data/watchlist_repository.dart';

/// Registers every long-lived object with [getIt], in dependency order, and
/// starts the market feed. This is the only place that knows which concrete
/// class implements each dependency.
///
/// `main` calls it with the device's storage; tests call it with an
/// in-memory store and a hand-driven [feed] (and may pass a
/// [flushScheduler] to control when prices reach the UI).
void configureDependencies({
  required KeyValueStore storage,
  MarketDataFeed? feed,
  FlushScheduler? flushScheduler,
}) {
  final marketFeed = feed ??
      MockMarketFeed(
        stocks: StockUniverse.all,
        ticksPerSecondPerStock: FeedDefaults.ticksPerSecondPerStock,
      );

  getIt
    // Core
    ..registerSingleton<KeyValueStore>(storage)
    // Market
    ..registerSingleton<MarketDataFeed>(marketFeed)
    ..registerSingleton<QuoteStore>(
      QuoteStore(feed: marketFeed, stocks: StockUniverse.all, scheduler: flushScheduler),
    )
    // Watchlist
    ..registerSingleton<WatchlistRepository>(WatchlistRepository(getIt()))
    ..registerSingleton<WatchlistController>(WatchlistController(repository: getIt())..load())
    // Portfolio
    ..registerSingleton<PortfolioRepository>(PortfolioRepository(getIt()))
    ..registerSingleton<PortfolioController>(
      PortfolioController(repository: getIt(), quotes: getIt())..load(),
    )
    // What the screens read through AppScope (until each feature moves to
    // its own bloc).
    ..registerSingleton<AppServices>(
      AppServices(feed: getIt(), quotes: getIt(), watchlists: getIt(), portfolio: getIt()),
    );

  marketFeed.start();
}
