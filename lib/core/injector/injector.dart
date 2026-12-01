import 'package:trading_app/app/app_services.dart';
import 'package:trading_app/core/injector/injector_instance.dart';
import 'package:trading_app/core/services/database/key_value_store.dart';
import 'package:trading_app/core/utils/id_generator.dart';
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
import 'package:trading_app/features/holdings/presentation/bloc/holdings_sort_cubit.dart';
import 'package:trading_app/features/settings/presentation/bloc/reset_portfolio_cubit.dart';
import 'package:trading_app/features/trading/data/datasource/portfolio_local_datasource.dart';
import 'package:trading_app/features/trading/data/datasource/portfolio_local_datasource_impl.dart';
import 'package:trading_app/features/trading/data/repositories/portfolio_repository_impl.dart';
import 'package:trading_app/features/trading/domain/repositories/portfolio_repository.dart';
import 'package:trading_app/features/trading/domain/usecases/get_portfolio.dart';
import 'package:trading_app/features/trading/domain/usecases/place_market_order.dart';
import 'package:trading_app/features/trading/domain/usecases/reset_portfolio.dart';
import 'package:trading_app/features/trading/domain/usecases/validate_order.dart';
import 'package:trading_app/features/trading/domain/usecases/watch_portfolio.dart';
import 'package:trading_app/features/trading/presentation/bloc/order_ticket_bloc.dart';
import 'package:trading_app/features/trading/presentation/bloc/portfolio_bloc.dart';
import 'package:trading_app/features/watchlist/data/datasource/watchlist_local_datasource.dart';
import 'package:trading_app/features/watchlist/data/datasource/watchlist_local_datasource_impl.dart';
import 'package:trading_app/features/watchlist/data/repositories/watchlist_repository_impl.dart';
import 'package:trading_app/features/watchlist/domain/repositories/watchlist_repository.dart';
import 'package:trading_app/features/watchlist/domain/usecases/add_stock_to_watchlist.dart';
import 'package:trading_app/features/watchlist/domain/usecases/create_watchlist.dart';
import 'package:trading_app/features/watchlist/domain/usecases/delete_watchlist.dart';
import 'package:trading_app/features/watchlist/domain/usecases/get_watchlists.dart';
import 'package:trading_app/features/watchlist/domain/usecases/remove_stock_from_watchlist.dart';
import 'package:trading_app/features/watchlist/domain/usecases/rename_watchlist.dart';
import 'package:trading_app/features/watchlist/domain/usecases/reorder_watchlist_stocks.dart';
import 'package:trading_app/features/watchlist/domain/usecases/reorder_watchlists.dart';
import 'package:trading_app/features/watchlist/domain/usecases/select_watchlist.dart';
import 'package:trading_app/features/watchlist/domain/usecases/update_watchlist_stocks.dart';
import 'package:trading_app/features/watchlist/domain/usecases/watch_watchlists.dart';
import 'package:trading_app/features/watchlist/presentation/bloc/watchlist_bloc.dart';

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
  final idGenerator = IdGenerator();
  final watchlistDataSource = WatchlistLocalDataSourceImpl(store: storage);
  final watchlistRepository = WatchlistRepositoryImpl(
    localDataSource: watchlistDataSource,
    idGenerator: idGenerator,
  );
  final portfolioDataSource = PortfolioLocalDataSourceImpl(store: storage);
  final portfolioRepository = PortfolioRepositoryImpl(localDataSource: portfolioDataSource);

  getIt
    // Core
    ..registerSingleton<KeyValueStore>(storage)
    ..registerSingleton<IdGenerator>(idGenerator)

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
    ..registerSingleton<WatchlistLocalDataSource>(watchlistDataSource)
    ..registerSingleton<WatchlistRepository>(
      watchlistRepository,
      dispose: (_) => watchlistRepository.dispose(),
    )
    ..registerLazySingleton(() => GetWatchlists(watchlistRepository: getIt()))
    ..registerLazySingleton(() => WatchWatchlists(watchlistRepository: getIt()))
    ..registerLazySingleton(() => CreateWatchlist(watchlistRepository: getIt(), idGenerator: getIt()))
    ..registerLazySingleton(() => RenameWatchlist(watchlistRepository: getIt()))
    ..registerLazySingleton(() => DeleteWatchlist(watchlistRepository: getIt()))
    ..registerLazySingleton(() => SelectWatchlist(watchlistRepository: getIt()))
    ..registerLazySingleton(() => ReorderWatchlists(watchlistRepository: getIt()))
    ..registerLazySingleton(() => UpdateWatchlistStocks(watchlistRepository: getIt()))
    ..registerLazySingleton(() => AddStockToWatchlist(watchlistRepository: getIt()))
    ..registerLazySingleton(() => RemoveStockFromWatchlist(watchlistRepository: getIt()))
    ..registerLazySingleton(() => ReorderWatchlistStocks(watchlistRepository: getIt()))
    ..registerFactory(
      () => WatchlistBloc(
        getWatchlists: getIt(),
        watchWatchlists: getIt(),
        createWatchlist: getIt(),
        renameWatchlist: getIt(),
        deleteWatchlist: getIt(),
        selectWatchlist: getIt(),
        reorderWatchlists: getIt(),
        updateWatchlistStocks: getIt(),
        addStockToWatchlist: getIt(),
        removeStockFromWatchlist: getIt(),
        reorderWatchlistStocks: getIt(),
      ),
    )

    // Trading
    ..registerSingleton<PortfolioLocalDataSource>(portfolioDataSource)
    ..registerSingleton<PortfolioRepository>(
      portfolioRepository,
      dispose: (_) => portfolioRepository.dispose(),
    )
    ..registerLazySingleton(() => GetPortfolio(portfolioRepository: getIt()))
    ..registerLazySingleton(() => WatchPortfolio(portfolioRepository: getIt()))
    ..registerLazySingleton(() => ValidateOrder(portfolioRepository: getIt(), marketRepository: getIt()))
    // A singleton on purpose: its queue makes orders run one at a time.
    ..registerLazySingleton(
      () => PlaceMarketOrder(portfolioRepository: getIt(), marketRepository: getIt(), idGenerator: getIt()),
    )
    ..registerLazySingleton(() => ResetPortfolio(portfolioRepository: getIt()))
    ..registerFactory(() => PortfolioBloc(getPortfolio: getIt(), watchPortfolio: getIt()))
    ..registerFactoryParam<OrderTicketBloc, OrderTicketParam, void>(
      (param, _) => OrderTicketBloc(
        param: param,
        getMarketSnapshot: getIt(),
        watchQuotes: getIt(),
        getPortfolio: getIt(),
        watchPortfolio: getIt(),
        watchFeedStatus: getIt(),
        validateOrder: getIt(),
        placeMarketOrder: getIt(),
      ),
    )

    // Holdings
    ..registerFactory(HoldingsSortCubit.new)

    // Settings
    ..registerFactory(() => ResetPortfolioCubit(resetPortfolio: getIt()))

    // What the screens still read through AppScope (the selected tab and
    // debug settings, until the router and a settings cubit replace it).
    ..registerSingleton<AppServices>(AppServices());

  marketFeed.start();
}
