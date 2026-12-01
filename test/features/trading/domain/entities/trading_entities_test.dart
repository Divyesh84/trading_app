import 'package:flutter_test/flutter_test.dart';

import 'package:trading_app/core/shared/entities/money.dart';
import 'package:trading_app/features/trading/domain/entities/holding.dart';
import 'package:trading_app/features/trading/domain/entities/order.dart';
import 'package:trading_app/features/trading/domain/entities/order_fill.dart';
import 'package:trading_app/features/trading/domain/entities/portfolio.dart';

import '../../../../support/trading_fixtures.dart';

void main() {
  group('Holding', () {
    final holding = Holding(symbol: 'TCS', quantity: 10, invested: rs('31456.00'));

    test('values the position at a price', () {
      expect(holding.currentValue(rs('3165.60')), rs('31656.00'));
      expect(holding.pnl(rs('3165.60')), rs('200.00'));
      expect(holding.pnl(rs('3100.00')), rs('-456.00'));
      expect(holding.pnlPercent(rs('3165.60')).basisPoints, 64); // 200 / 31,456 = 0.64%
    });

    test('shows the average cost to the paisa, keeping the exact total', () {
      final odd = Holding(symbol: 'INFY', quantity: 4, invested: rs('400.05'));
      expect(odd.averageCost, rs('100.01'));
      expect(odd.invested, rs('400.05'));
    });

    test('is equal by value', () {
      expect(holding, Holding(symbol: 'TCS', quantity: 10, invested: rs('31456.00')));
      expect(holding, isNot(Holding(symbol: 'TCS', quantity: 9, invested: rs('31456.00'))));
    });
  });

  group('Order', () {
    test('is worth quantity × fill price', () {
      expect(tcsBuy.value, rs('31456.00'));
      expect(tcsSell.value, rs('12600.00'));
    });

    test('labels its side for display', () {
      expect(OrderSide.buy.label, 'BUY');
      expect(OrderSide.sell.label, 'SELL');
    });

    test('is equal by value', () {
      final copy = Order(
        id: tcsBuy.id,
        symbol: tcsBuy.symbol,
        side: tcsBuy.side,
        quantity: tcsBuy.quantity,
        price: tcsBuy.price,
        placedAt: tcsBuy.placedAt,
      );
      expect(copy, tcsBuy);
      expect(copy, isNot(tcsSell));
    });
  });

  group('Portfolio', () {
    test('starts with ₹10,00,000 and nothing else', () {
      final initial = Portfolio.initial();
      expect(initial.cash, Money.rupees(1000000));
      expect(initial.holdings, isEmpty);
      expect(initial.orders, isEmpty);
      expect(initial, Portfolio.initial());
    });

    test('knows how many shares are held', () {
      expect(tradedPortfolio.heldQuantity('TCS'), 6);
      expect(tradedPortfolio.heldQuantity('ITC'), 0);
    });

    test('cannot be changed after it is made', () {
      expect(() => tradedPortfolio.holdings.remove('TCS'), throwsUnsupportedError);
      expect(() => tradedPortfolio.orders.clear(), throwsUnsupportedError);
    });

    test('is equal by value', () {
      final copy = Portfolio(
        cash: tradedPortfolio.cash,
        holdings: Map.of(tradedPortfolio.holdings),
        orders: List.of(tradedPortfolio.orders),
      );
      expect(copy, tradedPortfolio);
      expect(copy, isNot(Portfolio.initial()));
    });
  });

  test('OrderFill is equal by value', () {
    expect(
      OrderFill(order: tcsBuy, portfolio: tradedPortfolio),
      OrderFill(order: tcsBuy, portfolio: tradedPortfolio),
    );
  });
}
