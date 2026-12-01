import 'package:flutter_test/flutter_test.dart';

import 'package:trading_app/core/shared/entities/money.dart';
import 'package:trading_app/features/market/application/quote_store.dart';
import 'package:trading_app/features/market/domain/stock.dart';

import '../../support/manual_market_feed.dart';

void main() {
  late ManualMarketFeed feed;
  late QuoteStore store;
  late List<void Function()> pendingFlushes;

  setUp(() {
    feed = ManualMarketFeed();
    pendingFlushes = [];
    store = QuoteStore(
      feed: feed,
      stocks: StockUniverse.all,
      scheduler: pendingFlushes.add,
    );
  });

  tearDown(() async {
    store.dispose();
    await feed.dispose();
  });

  void flush() {
    final callbacks = List.of(pendingFlushes);
    pendingFlushes.clear();
    for (final callback in callbacks) {
      callback();
    }
  }

  test('starts every instrument at its opening price', () {
    for (final stock in StockUniverse.all) {
      expect(store.displayed(stock.symbol).ltp, stock.previousClose);
      expect(store.displayed(stock.symbol).change, Money.zero);
    }
  });

  test('applies ticks to latest immediately but to the UI once per flush', () {
    final reliance = store.listenable('RELIANCE');
    var notifications = 0;
    reliance.addListener(() => notifications++);

    for (var i = 1; i <= 100; i++) {
      feed.push('RELIANCE', Money.parse('1485.40') + Money.paise(5 * i));
    }

    // Orders see the newest price straight away...
    expect(store.latest('RELIANCE').ltp, Money.parse('1490.40'));
    // ...while the UI hasn't been touched yet, and only one flush is queued.
    expect(reliance.value.ltp, Money.parse('1485.40'));
    expect(pendingFlushes, hasLength(1));

    flush();

    expect(notifications, 1, reason: '100 ticks are conflated into one update');
    expect(reliance.value.ltp, Money.parse('1490.40'));
    expect(reliance.value.tickCount, 100);
    expect(reliance.value.high, Money.parse('1490.40'));
  });

  test('only notifies instruments that changed', () {
    var tcsNotifications = 0;
    store.listenable('TCS').addListener(() => tcsNotifications++);
    final revisionBefore = store.revision.value;

    feed.push('RELIANCE', Money.parse('1490.00'));
    flush();

    expect(tcsNotifications, 0);
    expect(store.revision.value, revisionBefore + 1);
  });

  test('ignores ticks for unknown instruments', () {
    feed.push('UNKNOWN', Money.rupees(10));
    expect(pendingFlushes, isEmpty);
    expect(store.ticksReceived, 0);
  });

  test('computes change against previous close', () {
    feed.push('ITC', Money.parse('410.15')); // previous close 406.15
    flush();
    final quote = store.displayed('ITC');
    expect(quote.change, Money.parse('4.00'));
    expect(quote.changePercent.basisPoints, 98); // 4.00 / 406.15 = 0.98%
  });
}
