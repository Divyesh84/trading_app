import 'package:flutter_test/flutter_test.dart';

import 'package:trading_app/core/error/failure.dart';
import 'package:trading_app/features/trading/domain/failures/order_failure.dart';

import '../../../../support/trading_fixtures.dart';

void main() {
  test('each failure explains itself', () {
    expect(const InvalidQuantity('Quantity must be at least 1').message, 'Quantity must be at least 1');
    expect(
      InsufficientFunds(orderValue: rs('1500.00'), available: rs('1000.00')).message,
      'Insufficient balance. Order value ₹1,500.00 exceeds your available ₹1,000.00 '
      '(short by ₹500.00).',
    );
    expect(
      const InsufficientHoldings(symbol: 'ITC', requested: 3, held: 0).message,
      "You don't hold any ITC to sell.",
    );
    expect(
      const InsufficientHoldings(symbol: 'ITC', requested: 6, held: 5).message,
      'Cannot sell 6 ITC: you hold only 5.',
    );
    expect(const FeedUnavailable().message, contains('paused'));
    expect(const OrderNotSaved().message, contains('could not be saved'));
  });

  test('works out the shortfall', () {
    expect(InsufficientFunds(orderValue: rs('1500.00'), available: rs('1000.00')).shortfall, rs('500.00'));
  });

  test('is a Failure, equal by its message, and prints it', () {
    const failure = FeedUnavailable();
    expect(failure, isA<Failure>());
    expect(failure, const FeedUnavailable());
    expect(failure.toString(), failure.message);
    expect(
      const InsufficientHoldings(symbol: 'ITC', requested: 3, held: 0),
      isNot(const InsufficientHoldings(symbol: 'TCS', requested: 3, held: 0)),
    );
  });

  test('a switch over the reasons is exhaustive', () {
    String reason(OrderFailure failure) => switch (failure) {
          InvalidQuantity() => 'quantity',
          InsufficientFunds() => 'funds',
          InsufficientHoldings() => 'holdings',
          FeedUnavailable() => 'feed',
          OrderNotSaved() => 'storage',
        };
    expect(reason(const OrderNotSaved()), 'storage');
  });
}
