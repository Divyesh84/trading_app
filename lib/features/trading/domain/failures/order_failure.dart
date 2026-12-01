import 'package:trading_app/core/error/failure.dart';
import 'package:trading_app/core/shared/entities/money.dart';
import 'package:trading_app/core/utils/money_format.dart';

/// Why an order can't be placed. Each [message] is shown to the user as-is.
///
/// Sealed, so a `switch` over an order failure must handle every reason.
/// (An unknown symbol is reported by the market as `UnknownStockFailure`.)
sealed class OrderFailure extends Failure {
  const OrderFailure();
}

final class InvalidQuantity extends OrderFailure {
  const InvalidQuantity(this.message);

  @override
  final String message;
}

final class InsufficientFunds extends OrderFailure {
  const InsufficientFunds({required this.orderValue, required this.available});

  final Money orderValue;
  final Money available;

  Money get shortfall => orderValue - available;

  @override
  String get message =>
      'Insufficient balance. Order value ${MoneyFormat.format(orderValue)} '
      'exceeds your available ${MoneyFormat.format(available)} '
      '(short by ${MoneyFormat.format(shortfall)}).';
}

final class InsufficientHoldings extends OrderFailure {
  const InsufficientHoldings({
    required this.symbol,
    required this.requested,
    required this.held,
  });

  final String symbol;
  final int requested;
  final int held;

  @override
  String get message => held == 0
      ? "You don't hold any $symbol to sell."
      : 'Cannot sell ${MoneyFormat.quantity(requested)} $symbol: '
          'you hold only ${MoneyFormat.quantity(held)}.';
}

final class FeedUnavailable extends OrderFailure {
  const FeedUnavailable();

  @override
  String get message =>
      'Live prices are paused, so market orders are disabled. '
      'Resume the feed to trade.';
}

final class OrderNotSaved extends OrderFailure {
  const OrderNotSaved();

  @override
  String get message =>
      'The order could not be saved, so it was not executed. Please try again.';
}
