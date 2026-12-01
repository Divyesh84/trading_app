import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:trading_app/app/app_scope.dart';
import 'package:trading_app/app/app_services.dart';
import 'package:trading_app/core/injector/injector.dart';
import 'package:trading_app/core/injector/injector_instance.dart';
import 'package:trading_app/core/services/database/key_value_store.dart';
import 'package:trading_app/features/market/application/quote_store.dart';
import 'package:trading_app/features/market/data/market_data_feed.dart';
import 'package:trading_app/features/market/data/mock_market_feed.dart';
import 'package:trading_app/features/trading/application/portfolio_controller.dart';
import 'package:trading_app/features/watchlist/application/watchlist_controller.dart';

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
    expect(getIt<MarketDataFeed>(), same(feed));
    final services = getIt<AppServices>();
    expect(services.feed, same(feed));
    expect(services.quotes, same(getIt<QuoteStore>()));
    expect(services.watchlists, same(getIt<WatchlistController>()));
    expect(services.portfolio, same(getIt<PortfolioController>()));
    expect(services.watchlists.watchlists, isNotEmpty, reason: 'watchlists are loaded');
    expect(feed.isRunning.value, isTrue, reason: 'the feed is started');
  });

  test('uses the simulated feed by default and disposes cleanly', () async {
    configureDependencies(storage: InMemoryKeyValueStore());
    final services = getIt<AppServices>();

    expect(services.feed, isA<MockMarketFeed>());
    expect(services.quotes.isLive.value, isTrue);
    expect(services.currentTab.value, HomeTab.watchlist);

    await services.dispose();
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
