import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:trading_app/app/app_services.dart';
import 'package:trading_app/app/trading_app.dart';
import 'package:trading_app/core/injector/injector.dart';
import 'package:trading_app/core/injector/injector_instance.dart';
import 'package:trading_app/core/services/database/key_value_store.dart';
import 'package:trading_app/features/market/data/datasource/mock_market_feed_datasource.dart';
import 'package:trading_app/features/market/domain/entities/stock.dart';
import 'package:trading_app/features/trading/domain/order.dart';
import 'package:trading_app/features/trading/domain/portfolio.dart';

import '../support/app_harness.dart';

/// Opens the debug sheet from the LIVE pill in the app bar.
Future<void> openFeedSettings(WidgetTester tester) async {
  await tester.tap(find.text('LIVE'));
  await tester.pumpAndSettle();
  expect(find.text('Market feed (debug)'), findsOneWidget);
}

void main() {
  testWidgets('pausing the feed from the sheet blocks trading until resumed', (tester) async {
    final app = await pumpTradingApp(tester);
    await openFeedSettings(tester);

    // The rate controls are only offered for the simulated feed.
    expect(find.text('Tick rate per stock'), findsNothing);

    await tester.tap(find.text('Live prices'));
    await tester.pumpAndSettle();
    expect(app.feed.isRunning, isFalse);
    expect(find.text('PAUSED'), findsOneWidget);

    await tester.tap(find.text('Live prices'));
    await tester.pumpAndSettle();
    expect(app.feed.isRunning, isTrue);
    expect(find.text('LIVE'), findsOneWidget);
  });

  testWidgets('the performance overlay can be switched on and off', (tester) async {
    final app = await pumpTradingApp(tester);
    await openFeedSettings(tester);

    await tester.tap(find.text('Performance overlay'));
    await tester.pump();
    expect(app.services.settings.showPerformanceOverlay.value, isTrue);
    expect(find.byType(PerformanceOverlay), findsOneWidget);

    await tester.tap(find.text('Performance overlay'));
    await tester.pump();
    expect(app.services.settings.showPerformanceOverlay.value, isFalse);
    expect(find.byType(PerformanceOverlay), findsNothing);
  });

  testWidgets('reset account asks first, then restores the starting wallet', (tester) async {
    final app = await pumpTradingApp(tester);
    await app.services.portfolio.placeMarketOrder(symbol: 'ITC', side: OrderSide.buy, quantity: 10);
    await openFeedSettings(tester);

    await tester.tap(find.text('Reset account'));
    await tester.pumpAndSettle();
    expect(find.text('Reset account?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(app.services.portfolio.portfolio.holdings, isNotEmpty, reason: 'cancel changes nothing');

    await tester.tap(find.text('Reset account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();

    final portfolio = app.services.portfolio.portfolio;
    expect(portfolio.cash, Portfolio.initialCash);
    expect(portfolio.holdings, isEmpty);
    expect(portfolio.orders, isEmpty);
    expect(find.text('Account reset'), findsOneWidget);
  });

  testWidgets('a reset that cannot be saved is reported and changes nothing', (tester) async {
    final app = await pumpTradingApp(tester);
    await app.services.portfolio.placeMarketOrder(symbol: 'ITC', side: OrderSide.buy, quantity: 10);
    await openFeedSettings(tester);
    app.storage.failWrites = true;

    await tester.tap(find.text('Reset account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Could not reset'), findsOneWidget);
    expect(app.services.portfolio.portfolio.holdings, isNotEmpty);
  });

  testWidgets('with the simulated feed the tick rate can be changed and is measured', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final feed = MockMarketFeedDataSource(
      stocks: StockUniverse.all,
      ticksPerSecondPerStock: 2,
      random: Random(7),
    );
    await resetDependencies();
    configureDependencies(storage: InMemoryKeyValueStore(), feed: feed);
    final services = getIt<AppServices>();
    await tester.pumpWidget(TradingApp(services: services));
    await tester.pump();

    // A running feed keeps scheduling frames, so pump fixed durations
    // instead of pumpAndSettle.
    await tester.tap(find.text('LIVE'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Tick rate per stock'), findsOneWidget);
    expect(find.textContaining('20 ticks/s across all stocks'), findsOneWidget);

    // The readout samples the ticks received over the last second.
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('measured '), findsOneWidget);
    expect(find.text('measured 0 ticks/s'), findsNothing);

    await tester.tap(find.text('10/s'));
    await tester.pump();
    expect(feed.ticksPerSecondPerStock, 10);
    expect(find.textContaining('100 ticks/s across all stocks'), findsOneWidget);

    await tester.tap(find.text('0.5/s'));
    await tester.pump();
    expect(feed.ticksPerSecondPerStock, 0.5);
    expect(find.textContaining('5 ticks/s across all stocks'), findsOneWidget);

    // Stop the feed's timer so no timer is left pending when the test ends.
    feed.stop();
    await tester.pump(const Duration(seconds: 1));
  });
}
