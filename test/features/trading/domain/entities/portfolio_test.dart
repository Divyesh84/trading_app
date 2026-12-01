import 'package:flutter_test/flutter_test.dart';

import 'package:trading_app/core/shared/entities/money.dart';
import 'package:trading_app/features/trading/domain/entities/portfolio.dart';

import '../../../../support/trading_fixtures.dart';

void main() {
  test('starts with ₹10,00,000 and nothing else', () {
    final initial = Portfolio.initial();
    expect(initial.cash, const Money.rupees(1000000));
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
    expect(tradedPortfolio.orders.clear, throwsUnsupportedError);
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
}
