import 'package:trading_app/app/app_services.dart';
import 'package:trading_app/core/injector/injector_instance.dart';
import 'package:trading_app/core/services/database/key_value_store.dart';
import 'package:trading_app/features/market/data/datasource/market_feed_datasource.dart';
import 'package:trading_app/features/market/data/datasource/mock_market_feed_datasource.dart';
import 'package:trading_app/features/market/data/repositories/market_repository_impl.dart';
import 'package:trading_app/features/market/domain/entities/stock.dart';
import 'package:trading_app/features/market/domain/repositories/market_repository.dart';
import 'package:trading_app/features/market/domain/usecases/get_feed_status.dart';
import 'package:trading_app/features/market/domain/usecases/get_latest_quote.dart';
import 'package:trading_app/features/market/domain/usecases/get_market_snapshot.dart';
import 'package:trading_app/features/market/domain/usecases/set_tick_rate.dart';
import 'package:trading_app/features/market/domain/usecases/start_market_feed.dart';
import 'package:trading_app/features/market/domain/usecases/stop_market_feed.dart';
import 'package:trading_app/features/market/domain/usecases/watch_feed_status.dart';
import 'package:trading_app/features/market/domain/usecases/watch_quotes.dart';
import 'package:trading_app/features/market/presentation/bloc/market_feed_cubit.dart';
import 'package:trading_app/features/market/presentation/bloc/quotes_bloc.dart';
import 'package:trading_app/features/trading/application/portfolio_controller.dart';
import 'package:trading_app/features/trading/data/portfolio_repository.dart';
import 'package:trading_app/features/watchlist/application/watchlist_controller.dart';
import 'package:trading_app/features/watchlist/data/watchlist_repository.dart';

/// Registers every dependency with [getIt], in dependency order, and starts
/// the market feed. This is the only place that knows which concrete class
/// implements each interface.
///
/// Per feature: data sources and repositories are singletons (they own
/// state), use cases are lazy singletons (stateless), and blocs are
/// factories (each `BlocProvider` creates and closes its own).
///
/// `main` calls it with the device's storage; tests call it with an
/// in-memory store and a hand-driven [feed] (and may pass a
/// [flushScheduler] to control when prices reach the UI).
void configureDependencies({
  required KeyValueStore storage,
  MarketFeedDataSource? feed,
  FlushScheduler? flushScheduler,
}) {
  final marketFeed = feed ??
      MockMarketFeedDataSource(
        stocks: StockUniverse.all,
        ticksPerSecondPerStock: FeedDefaults.ticksPerSecondPerStock,
      );
  final marketRepository = MarketRepositoryImpl(dataSource: marketFeed, scheduler: flushScheduler);

  getIt
    // Core
    ..registerSingleton<KeyValueStore>(storage)

    // Market
    ..registerSingleton<MarketFeedDataSource>(marketFeed, dispose: (source) => source.dispose())
    ..registerSingleton<MarketRepository>(
      marketRepository,
      dispose: (_) => marketRepository.dispose(),
    )
    ..registerLazySingleton(() => GetMarketSnapshot(marketRepository: getIt()))
    ..registerLazySingleton(() => WatchQuotes(marketRepository: getIt()))
    ..registerLazySingleton(() => GetLatestQuote(marketRepository: getIt()))
    ..registerLazySingleton(() => GetFeedStatus(marketRepository: getIt()))
    ..registerLazySingleton(() => WatchFeedStatus(marketRepository: getIt()))
    ..registerLazySingleton(() => StartMarketFeed(marketRepository: getIt()))
    ..registerLazySingleton(() => StopMarketFeed(marketRepository: getIt()))
    ..registerLazySingleton(() => SetTickRate(marketRepository: getIt()))
    ..registerFactory(() => QuotesBloc(getMarketSnapshot: getIt(), watchQuotes: getIt()))
    ..registerFactory(
      () => MarketFeedCubit(
        getFeedStatus: getIt(),
        watchFeedStatus: getIt(),
        startMarketFeed: getIt(),
        stopMarketFeed: getIt(),
        setTickRate: getIt(),
      ),
    )

    // Watchlist
    ..registerSingleton<WatchlistRepository>(WatchlistRepository(getIt()))
    ..registerSingleton<WatchlistController>(WatchlistController(repository: getIt())..load())

    // Portfolio
    ..registerSingleton<PortfolioRepository>(PortfolioRepository(getIt()))
    ..registerSingleton<PortfolioController>(
      PortfolioController(repository: getIt(), market: getIt())..load(),
    )

    // What the screens still read through AppScope (until each remaining
    // feature moves to its own bloc).
    ..registerSingleton<AppServices>(AppServices(watchlists: getIt(), portfolio: getIt()));

  marketFeed.start();
}
