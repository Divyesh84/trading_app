import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:trading_app/app/app_scope.dart';
import 'package:trading_app/app/app_services.dart';
import 'package:trading_app/core/injector/injector.dart';
import 'package:trading_app/core/injector/injector_instance.dart';
import 'package:trading_app/core/services/database/key_value_store.dart';
import 'package:trading_app/features/market/data/datasource/market_feed_datasource.dart';
import 'package:trading_app/features/market/data/datasource/mock_market_feed_datasource.dart';
import 'package:trading_app/features/market/domain/repositories/market_repository.dart';
import 'package:trading_app/features/market/presentation/bloc/market_feed_cubit.dart';
import 'package:trading_app/features/market/presentation/bloc/quotes_bloc.dart';
import 'package:trading_app/features/holdings/presentation/bloc/holdings_sort_cubit.dart';
import 'package:trading_app/features/settings/presentation/bloc/reset_portfolio_cubit.dart';
import 'package:trading_app/features/trading/domain/entities/portfolio.dart';
import 'package:trading_app/features/trading/domain/repositories/portfolio_repository.dart';
import 'package:trading_app/features/trading/domain/usecases/place_market_order.dart';
import 'package:trading_app/features/trading/presentation/bloc/order_ticket_bloc.dart';
import 'package:trading_app/features/trading/presentation/bloc/portfolio_bloc.dart';
import 'package:trading_app/features/watchlist/domain/repositories/watchlist_repository.dart';
import 'package:trading_app/features/watchlist/presentation/bloc/watchlist_bloc.dart';

import '../../support/manual_market_feed.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => getIt.reset(dispose: false));
  tearDown(() => getIt.reset(dispose: false));

  test('registers each service once and wires them to the same instances', () {
    final storage = InMemoryKeyValueStore();
    final feed = ManualMarketFeed()..stop();

    configureDependencies(storage: storage, feed: feed);

    expect(getIt<KeyValueStore>(), same(storage));
    expect(getIt<MarketFeedDataSource>(), same(feed));
    expect(getIt<MarketRepository>().feedStatus.isRunning, isTrue, reason: 'the feed is started');
    expect(getIt<PortfolioRepository>().portfolio, Portfolio.initial(), reason: 'the portfolio is loaded');
    expect(getIt<PlaceMarketOrder>(), same(getIt<PlaceMarketOrder>()), reason: 'one queue for every order');
    expect(getIt<WatchlistRepository>().watchlists.watchlists, isNotEmpty, reason: 'watchlists are loaded');
  });

  test('blocs are created fresh for each provider', () async {
    configureDependencies(storage: InMemoryKeyValueStore(), feed: ManualMarketFeed());

    final first = getIt<QuotesBloc>();
    final second = getIt<QuotesBloc>();
    expect(first, isNot(same(second)));
    expect(getIt<MarketFeedCubit>().state.isRunning, isTrue);
    expect(getIt<WatchlistBloc>().state.watchlists.selected!.name, 'My Watchlist');
    expect(getIt<PortfolioBloc>().state, Portfolio.initial());
    expect(getIt<HoldingsSortCubit>(), isNot(same(getIt<HoldingsSortCubit>())));
    expect(getIt<ResetPortfolioCubit>().state, const ResetPortfolioIdle());

    final ticket = getIt<OrderTicketBloc>(param1: const OrderTicketParam(symbol: 'TCS'));
    expect(ticket.state.symbol, 'TCS');
    expect(ticket.state.quote!.symbol, 'TCS');
    expect(ticket.state.canSubmit, isTrue);

    await first.close();
    await second.close();
    await ticket.close();
  });

  test('uses the simulated feed by default and disposes cleanly', () async {
    configureDependencies(storage: InMemoryKeyValueStore());

    expect(getIt<MarketFeedDataSource>(), isA<MockMarketFeedDataSource>());
    expect(getIt<MarketRepository>().feedStatus.isRateAdjustable, isTrue);
    expect(getIt<AppServices>().currentTab.value, HomeTab.watchlist);

    // Runs the registered dispose callbacks (stops the feed's timer).
    await getIt.reset();
  });

  test('AppScope notifies only when the services object changes', () async {
    configureDependencies(storage: InMemoryKeyValueStore(), feed: ManualMarketFeed());
    final a = getIt<AppServices>();
    await getIt.reset(dispose: false);
    configureDependencies(storage: InMemoryKeyValueStore(), feed: ManualMarketFeed());
    final b = getIt<AppServices>();

    final scope = AppScope(services: a, child: const SizedBox());
    expect(scope.updateShouldNotify(AppScope(services: a, child: const SizedBox())), isFalse);
    expect(scope.updateShouldNotify(AppScope(services: b, child: const SizedBox())), isTrue);
  });
}
