import 'package:flutter_test/flutter_test.dart';

import 'package:trading_app/features/trading/domain/entities/order_fill.dart';

import '../../../../support/trading_fixtures.dart';

void main() {
  test('is equal by value', () {
    expect(
      OrderFill(order: tcsBuy, portfolio: tradedPortfolio),
      OrderFill(order: tcsBuy, portfolio: tradedPortfolio),
    );
  });
}
