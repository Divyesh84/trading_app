import 'package:flutter_test/flutter_test.dart';

import 'package:trading_app/core/shared/entities/money.dart';
import 'package:trading_app/core/services/database/key_value_store.dart';
import 'package:trading_app/features/market/application/quote_store.dart';
import 'package:trading_app/features/market/domain/stock.dart';
import 'package:trading_app/features/trading/application/portfolio_controller.dart';
import 'package:trading_app/features/trading/data/portfolio_repository.dart';
import 'package:trading_app/features/trading/domain/order.dart';
import 'package:trading_app/features/trading/domain/order_rejection.dart';
import 'package:trading_app/features/trading/domain/portfolio.dart';

import '../../support/manual_market_feed.dart';

void main() {
  late ManualMarketFeed feed;
  late QuoteStore quotes;
  late InMemoryKeyValueStore storage;

  PortfolioController launch() => PortfolioController(
        repository: PortfolioRepository(storage),
        quotes: quotes,
      )..load();

  setUp(() {
    feed = ManualMarketFeed();
    // Never flush to the UI: proves orders use the latest tick, not the
    // price currently painted.
    quotes = QuoteStore(feed: feed, stocks: StockUniverse.all, scheduler: (_) {});
    storage = InMemoryKeyValueStore();
  });

  tearDown(() async {
    quotes.dispose();
    await feed.dispose();
  });

  test('starts with the initial wallet', () {
    expect(launch().portfolio.cash, Portfolio.initialCash);
  });

  test('fills at the latest traded price at submission', () async {
    final controller = launch();
    feed.pushPrice('TCS', '3150.00');
    feed.pushPrice('TCS', '3151.25');

    final order = await controller.placeMarketOrder(
      symbol: 'TCS',
      side: OrderSide.buy,
      quantity: 4,
    );

    expect(order.price, Money.parse('3151.25'));
    expect(order.value, Money.parse('12605.00'));
    expect(controller.portfolio.cash, Portfolio.initialCash - Money.parse('12605.00'));
    expect(controller.portfolio.holdings['TCS']!.quantity, 4);
  });

  test('refuses orders while the feed is paused', () async {
    final controller = launch();
    feed.stop();
    await expectLater(
      controller.placeMarketOrder(symbol: 'TCS', side: OrderSide.buy, quantity: 1),
      throwsA(isA<FeedUnavailable>()),
    );
    expect(controller.portfolio.orders, isEmpty);
  });

  test('surfaces validation failures as OrderRejection', () async {
    final controller = launch();
    await expectLater(
      controller.placeMarketOrder(symbol: 'TCS', side: OrderSide.sell, quantity: 1),
      throwsA(isA<InsufficientHoldings>()),
    );
    await expectLater(
      controller.placeMarketOrder(symbol: 'NOPE', side: OrderSide.buy, quantity: 1),
      throwsA(isA<UnknownInstrument>()),
    );
  });

  test('does not apply an order that could not be saved', () async {
    final controller = launch();
    storage.failWrites = true;
    await expectLater(
      controller.placeMarketOrder(symbol: 'ITC', side: OrderSide.buy, quantity: 10),
      throwsA(isA<OrderNotSaved>()),
    );
    expect(controller.portfolio.cash, Portfolio.initialCash);
    expect(controller.portfolio.holdings, isEmpty);
  });

  test('processes concurrent orders one at a time against fresh state', () async {
    final controller = launch();
    // ₹10,00,000 covers two lots of 100 LT at 3,985.30 (₹3,98,530 each),
    // but not a third. Fired together, exactly one must be rejected.
    final results = await Future.wait([
      for (var i = 0; i < 3; i++)
        controller
            .placeMarketOrder(symbol: 'LT', side: OrderSide.buy, quantity: 100)
            .then<Object>((order) => order, onError: (Object error) => error),
    ]);
    expect(results.whereType<Order>(), hasLength(2));
    expect(results.whereType<InsufficientFunds>(), hasLength(1));
    expect(controller.portfolio.holdings['LT']!.quantity, 200);
    expect(controller.portfolio.cash.isNegative, isFalse);
  });

  test('wallet, holdings and orders persist across restarts', () async {
    final first = launch();
    await first.placeMarketOrder(symbol: 'SBIN', side: OrderSide.buy, quantity: 10);
    await first.placeMarketOrder(symbol: 'SBIN', side: OrderSide.sell, quantity: 3);

    final restarted = launch();
    expect(restarted.portfolio.cash, first.portfolio.cash);
    expect(restarted.portfolio.holdings['SBIN']!.quantity, 7);
    expect(restarted.portfolio.orders, hasLength(2));
  });

  test('reset restores the starting wallet', () async {
    final controller = launch();
    await controller.placeMarketOrder(symbol: 'ITC', side: OrderSide.buy, quantity: 1);
    await controller.reset();
    expect(controller.portfolio.cash, Portfolio.initialCash);
    expect(controller.portfolio.orders, isEmpty);
    expect(launch().portfolio.holdings, isEmpty);
  });
}
