import 'package:trading_app/core/shared/entities/money.dart';
import 'package:trading_app/core/utils/money_format.dart';
import 'package:trading_app/features/trading/domain/entities/order.dart';
import 'package:trading_app/features/trading/domain/entities/portfolio.dart';
import 'package:trading_app/features/trading/domain/failures/order_failure.dart';

/// The business rules for a market order, in one place: the ticket checks
/// them against the price on screen (to show errors and disable submit),
/// and the engine checks them again at the execution price.
abstract final class OrderValidator {
  /// Why the order would be rejected, or null if it would be accepted.
  static OrderFailure? validate({
    required Portfolio portfolio,
    required String symbol,
    required OrderSide side,
    required int quantity,
    required Money price,
  }) {
    if (quantity <= 0) {
      return const InvalidQuantity('Quantity must be at least 1');
    }
    if (quantity > OrderLimits.maxQuantity) {
      return InvalidQuantity(
        'Maximum ${MoneyFormat.quantity(OrderLimits.maxQuantity)} shares per order',
      );
    }
    switch (side) {
      case OrderSide.buy:
        final orderValue = price * quantity;
        if (orderValue > portfolio.cash) {
          return InsufficientFunds(orderValue: orderValue, available: portfolio.cash);
        }
      case OrderSide.sell:
        final held = portfolio.heldQuantity(symbol);
        if (quantity > held) {
          return InsufficientHoldings(symbol: symbol, requested: quantity, held: held);
        }
    }
    return null;
  }
}
