import 'dart:async';
import 'dart:math';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:trading_app/features/market/data/datasource/mock_market_feed_datasource.dart';
import 'package:trading_app/features/market/domain/entities/price_tick.dart';
import 'package:trading_app/features/market/domain/entities/stock.dart';

void main() {
  test('opens within the configured gap and on the ₹0.05 grid', () {
    final feed = MockMarketFeedDataSource(stocks: StockUniverse.all, random: Random(1));
    addTearDown(feed.dispose);

    for (final stock in StockUniverse.all) {
      final open = feed.openingPrices[stock.symbol]!;
      expect(open.paise % kTickSizePaise, 0);
      final gap = (open.paise - stock.previousClose.paise).abs() / stock.previousClose.paise;
      expect(gap, lessThanOrEqualTo(0.0125));
    }
  });

  test('every tick is on the tick grid and inside the ±10% band', () async {
    final feed = MockMarketFeedDataSource(
      stocks: StockUniverse.all,
      ticksPerSecondPerStock: 20,
      random: Random(42),
    );
    final ticks = <PriceTick>[];
    final subscription = feed.ticks.listen(ticks.add);

    feed.emitTicks(20000);
    await Future<void>.delayed(Duration.zero);

    expect(ticks, hasLength(20000));
    for (final tick in ticks) {
      final stock = StockUniverse.bySymbol(tick.symbol);
      final previousClose = stock.previousClose.paise;
      expect(tick.price.paise % kTickSizePaise, 0);
      // Snapping to the ₹0.05 grid may cross the band edge by under a tick.
      expect(tick.price.paise, greaterThan(previousClose * 0.9 - kTickSizePaise));
      expect(tick.price.paise, lessThan(previousClose * 1.1 + kTickSizePaise));
    }
    // All ten instruments receive ticks.
    expect(ticks.map((t) => t.symbol).toSet(), hasLength(StockUniverse.all.length));

    await subscription.cancel();
    await feed.dispose();
  });

  test('clamps the tick rate to the supported range', () {
    final feed = MockMarketFeedDataSource(stocks: StockUniverse.all, ticksPerSecondPerStock: 1000);
    addTearDown(feed.dispose);
    expect(feed.ticksPerSecondPerStock, MockMarketFeedDataSource.maxTicksPerSecondPerStock);

    feed.changeTickRate(0);
    expect(feed.ticksPerSecondPerStock, MockMarketFeedDataSource.minTicksPerSecondPerStock);
  });

  // fakeAsync runs the feed's timer on a simulated clock and synchronously
  // (no awaits), so the test is deterministic and cannot hang.
  test('emits ticks at the configured rate and stops when stopped', () {
    fakeAsync((async) {
      final feed = MockMarketFeedDataSource(
        stocks: StockUniverse.all,
        ticksPerSecondPerStock: 5, // 50 ticks/s overall
        random: Random(7),
      );
      var received = 0;
      final subscription = feed.ticks.listen((_) => received++);

      feed.start();
      expect(feed.isRunning, isTrue);
      async.elapse(const Duration(seconds: 2));
      expect(received, inInclusiveRange(95, 105));

      // Raising the rate takes effect while running.
      feed.changeTickRate(20); // 200 ticks/s overall
      received = 0;
      async.elapse(const Duration(seconds: 1));
      expect(received, inInclusiveRange(190, 210));

      feed.stop();
      received = 0;
      async.elapse(const Duration(seconds: 1));
      expect(received, 0);
      expect(feed.isRunning, isFalse);
      expect(async.pendingTimers, isEmpty, reason: 'stop() cancels the feed timer');

      unawaited(subscription.cancel());
      unawaited(feed.dispose());
      async.flushMicrotasks();
    });
  });

  test('reports each start and stop on watchRunning', () async {
    final feed = MockMarketFeedDataSource(stocks: StockUniverse.all, random: Random(3));
    final changes = <bool>[];
    final subscription = feed.watchRunning().listen(changes.add);

    feed
      ..start()
      ..start() // already running: no duplicate event
      ..stop();

    expect(changes, [true, false]);
    expect(feed.isRunning, isFalse);
    await subscription.cancel();
    await feed.dispose();
  });

  test('default tick rate is 2 per stock without a --dart-define', () {
    expect(FeedDefaults.ticksPerSecondPerStock, 2);
  });
}
