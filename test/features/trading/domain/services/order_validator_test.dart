import 'package:flutter_test/flutter_test.dart';

import 'package:trading_app/features/trading/domain/entities/order.dart';
import 'package:trading_app/features/trading/domain/entities/portfolio.dart';
import 'package:trading_app/features/trading/domain/failures/order_failure.dart';
import 'package:trading_app/features/trading/domain/services/order_validator.dart';

import '../../../../support/trading_fixtures.dart';

void main() {
  OrderFailure? validate(OrderSide side, int quantity, String price, {String symbol = 'TCS'}) =>
      OrderValidator.validate(
        portfolio: tradedPortfolio, // 6 TCS, ₹9,81,144.00
        symbol: symbol,
        side: side,
        quantity: quantity,
        price: rs(price),
      );

  test('accepts an order the wallet or holding covers', () {
    expect(validate(OrderSide.buy, 1, '3150.00'), isNull);
    expect(validate(OrderSide.buy, 1, '981144.00'), isNull, reason: 'the whole balance');
    expect(validate(OrderSide.sell, 6, '3150.00'), isNull, reason: 'every share held');
  });

  test('rejects a quantity outside 1 to the order limit', () {
    expect(validate(OrderSide.buy, 0, '1.00'), const InvalidQuantity('Quantity must be at least 1'));
    expect(
      validate(OrderSide.buy, OrderLimits.maxQuantity + 1, '0.05'),
      const InvalidQuantity('Maximum 1,00,000 shares per order'),
    );
  });

  test('rejects a buy worth more than the balance', () {
    expect(
      validate(OrderSide.buy, 1, '981144.01'),
      InsufficientFunds(orderValue: rs('981144.01'), available: tradedPortfolio.cash),
    );
  });

  test('rejects a sell of more than is held', () {
    expect(validate(OrderSide.sell, 7, '1.00'), const InsufficientHoldings(symbol: 'TCS', requested: 7, held: 6));
    expect(
      validate(OrderSide.sell, 1, '1.00', symbol: 'ITC'),
      const InsufficientHoldings(symbol: 'ITC', requested: 1, held: 0),
    );
  });

  test('checks the starting wallet too', () {
    expect(
      OrderValidator.validate(
        portfolio: Portfolio.initial(),
        symbol: 'TCS',
        side: OrderSide.buy,
        quantity: 1,
        price: rs('3145.60'),
      ),
      isNull,
    );
  });
}
