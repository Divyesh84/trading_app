import 'package:flutter_test/flutter_test.dart';

import 'package:trading_app/features/trading/domain/entities/order.dart';

import '../../../../support/trading_fixtures.dart';

void main() {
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
}
