import 'package:dartz/dartz.dart' show Either;
import 'package:flutter_test/flutter_test.dart';

import 'package:trading_app/core/shared/entities/money.dart';
import 'package:trading_app/features/trading/domain/entities/order.dart';
import 'package:trading_app/features/trading/domain/entities/order_fill.dart';
import 'package:trading_app/features/trading/domain/entities/portfolio.dart';
import 'package:trading_app/features/trading/domain/failures/order_failure.dart';
import 'package:trading_app/features/trading/domain/services/portfolio_engine.dart';

Money rs(String value) => Money.parse(value);

Either<OrderFailure, OrderFill> trade(
  Portfolio portfolio,
  OrderSide side,
  int quantity,
  String price, {
  String symbol = 'INFY',
}) =>
    PortfolioEngine.execute(
      portfolio,
      orderId: 'ORD-${portfolio.orders.length + 1}',
      symbol: symbol,
      side: side,
      quantity: quantity,
      price: rs(price),
      at: DateTime(2026, 11, 30, 10),
    );

Portfolio filled(Either<OrderFailure, OrderFill> result) =>
    result.fold((failure) => fail('Expected a fill, got: $failure'), (fill) => fill.portfolio);

OrderFailure rejected(Either<OrderFailure, OrderFill> result) =>
    result.fold((failure) => failure, (_) => fail('Expected a rejection'));

void main() {
  final start = Portfolio(cash: rs('100000.00'), holdings: const {}, orders: const []);

  group('buy', () {
    test('debits exactly qty × price and creates a holding', () {
      final after = filled(trade(start, OrderSide.buy, 7, '1485.35'));
      expect(after.cash, rs('89602.55')); // 100000 - 10397.45
      final holding = after.holdings['INFY']!;
      expect(holding.quantity, 7);
      expect(holding.invested, rs('10397.45'));
      expect(holding.averageCost, rs('1485.35'));
      expect(after.orders.single.value, rs('10397.45'));
    });

    test('a second buy updates quantity and average cost', () {
      var portfolio = filled(trade(start, OrderSide.buy, 3, '100.00'));
      portfolio = filled(trade(portfolio, OrderSide.buy, 1, '100.05'));
      final holding = portfolio.holdings['INFY']!;
      expect(holding.quantity, 4);
      expect(holding.invested, rs('400.05'), reason: 'cost basis is exact');
      expect(holding.averageCost, rs('100.01'), reason: '100.0125 shown to the paisa');
      expect(portfolio.cash, rs('99599.95'));
    });

    test('is rejected when the order value exceeds the balance', () {
      final reason = rejected(trade(start, OrderSide.buy, 100, '1000.01'));
      expect(reason, isA<InsufficientFunds>());
      expect((reason as InsufficientFunds).shortfall, rs('1.00'));
    });

    test('may use the entire balance', () {
      final after = filled(trade(start, OrderSide.buy, 100, '1000.00'));
      expect(after.cash, Money.zero);
    });

    test('rejects zero, negative and oversize quantities', () {
      expect(rejected(trade(start, OrderSide.buy, 0, '10.00')), isA<InvalidQuantity>());
      expect(rejected(trade(start, OrderSide.buy, -5, '10.00')), isA<InvalidQuantity>());
      expect(rejected(trade(start, OrderSide.buy, 100001, '0.05')), isA<InvalidQuantity>());
    });
  });

  group('sell', () {
    final holding10 = filled(trade(start, OrderSide.buy, 10, '1500.00'));

    test('credits proceeds and keeps the average cost of the rest', () {
      final after = filled(trade(holding10, OrderSide.sell, 4, '1520.50'));
      expect(after.cash, rs('91082.00')); // 85000 + 4 × 1520.50
      final holding = after.holdings['INFY']!;
      expect(holding.quantity, 6);
      expect(holding.invested, rs('9000.00'));
      expect(holding.averageCost, rs('1500.00'));
      expect(after.orders.first.realizedPnl, rs('82.00'));
    });

    test('selling everything removes the holding', () {
      final after = filled(trade(holding10, OrderSide.sell, 10, '1490.00'));
      expect(after.holdings.containsKey('INFY'), isFalse);
      expect(after.orders.first.realizedPnl, rs('-100.00'));
      expect(after.cash, rs('99900.00'));
    });

    test('is rejected for more than the held quantity', () {
      final reason = rejected(trade(holding10, OrderSide.sell, 11, '1500.00'));
      expect(reason, isA<InsufficientHoldings>());
      expect((reason as InsufficientHoldings).held, 10);
    });

    test('is rejected when nothing is held', () {
      expect(rejected(trade(start, OrderSide.sell, 1, '10.00', symbol: 'TCS')),
          isA<InsufficientHoldings>());
    });

    test('pro-rata cost never leaves residue after partial sells', () {
      // 3 shares bought for a total of 100.00: 33.333... each.
      var portfolio = filled(trade(start, OrderSide.buy, 1, '33.33'));
      portfolio = filled(trade(portfolio, OrderSide.buy, 1, '33.33'));
      portfolio = filled(trade(portfolio, OrderSide.buy, 1, '33.34'));
      expect(portfolio.holdings['INFY']!.invested, rs('100.00'));

      portfolio = filled(trade(portfolio, OrderSide.sell, 1, '40.00'));
      portfolio = filled(trade(portfolio, OrderSide.sell, 1, '40.00'));
      portfolio = filled(trade(portfolio, OrderSide.sell, 1, '40.00'));

      expect(portfolio.holdings, isEmpty);
      final realized = portfolio.orders
          .where((o) => o.side == OrderSide.sell)
          .fold(Money.zero, (sum, o) => sum + o.realizedPnl!);
      expect(realized, rs('20.00'), reason: '120.00 proceeds - 100.00 cost, exactly');
      expect(portfolio.cash, rs('100020.00'));
    });
  });

  group('order history', () {
    test('is newest first and records the fill', () {
      var portfolio = filled(trade(start, OrderSide.buy, 2, '406.15', symbol: 'ITC'));
      portfolio = filled(trade(portfolio, OrderSide.sell, 1, '410.00', symbol: 'ITC'));

      expect(portfolio.orders.map((o) => o.side), [OrderSide.sell, OrderSide.buy]);
      final sell = portfolio.orders.first;
      expect(sell.id, 'ORD-2');
      expect(sell.symbol, 'ITC');
      expect(sell.quantity, 1);
      expect(sell.price, rs('410.00'));
      expect(sell.value, rs('410.00'));
      expect(sell.placedAt, DateTime(2026, 11, 30, 10));
      expect(sell.realizedPnl, rs('3.85')); // 410.00 - 406.15
    });

    test('keeps only the latest ${Portfolio.maxStoredOrders} orders', () {
      final full = Portfolio(
        cash: rs('100000.00'),
        holdings: const {},
        orders: [
          for (var i = 0; i < Portfolio.maxStoredOrders; i++)
            Order(
              id: 'OLD-$i',
              symbol: 'TCS',
              side: OrderSide.buy,
              quantity: 1,
              price: rs('1.00'),
              placedAt: DateTime(2026),
            ),
        ],
      );

      final after = filled(trade(full, OrderSide.buy, 1, '10.00'));

      expect(after.orders, hasLength(Portfolio.maxStoredOrders));
      expect(after.orders.first.symbol, 'INFY');
      expect(after.orders.last.id, 'OLD-${Portfolio.maxStoredOrders - 2}', reason: 'the oldest is dropped');
    });
  });
}
