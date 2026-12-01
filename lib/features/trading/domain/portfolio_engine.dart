import 'package:trading_app/core/shared/entities/money.dart';
import 'package:trading_app/core/utils/money_format.dart';
import 'package:trading_app/features/trading/domain/holding.dart';
import 'package:trading_app/features/trading/domain/order.dart';
import 'package:trading_app/features/trading/domain/order_rejection.dart';
import 'package:trading_app/features/trading/domain/portfolio.dart';
import 'package:trading_app/features/trading/domain/quantity_input.dart';

/// Business rules for a market order. The ticket calls this with the price
/// on screen to show inline errors and disable submit; the engine calls it
/// again with the execution price, so the rules live in exactly one place.
abstract final class OrderValidator {
  static OrderRejection? validate({
    required Portfolio portfolio,
    required String symbol,
    required OrderSide side,
    required int quantity,
    required Money price,
  }) {
    if (quantity <= 0) return const InvalidQuantity('Quantity must be at least 1');
    if (quantity > OrderLimits.maxQuantity) {
      return InvalidQuantity(
        'Maximum ${MoneyFormat.quantity(OrderLimits.maxQuantity)} shares per order',
      );
    }
    if (side == OrderSide.buy) {
      final orderValue = price * quantity;
      if (orderValue > portfolio.cash) {
        return InsufficientFunds(orderValue: orderValue, available: portfolio.cash);
      }
    } else {
      final held = portfolio.heldQuantity(symbol);
      if (quantity > held) {
        return InsufficientHoldings(symbol: symbol, requested: quantity, held: held);
      }
    }
    return null;
  }
}

sealed class OrderResult {
  const OrderResult();
}

final class OrderFilled extends OrderResult {
  const OrderFilled({required this.order, required this.portfolio});

  final Order order;

  /// The portfolio after the fill.
  final Portfolio portfolio;
}

final class OrderRejected extends OrderResult {
  const OrderRejected(this.reason);

  final OrderRejection reason;
}

/// Applies a market order to a portfolio. Pure: no clocks, storage or
/// prices are read here, which makes every rule unit-testable.
abstract final class PortfolioEngine {
  static OrderResult execute(
    Portfolio portfolio, {
    required String orderId,
    required String symbol,
    required OrderSide side,
    required int quantity,
    required Money price,
    required DateTime at,
  }) {
    final rejection = OrderValidator.validate(
      portfolio: portfolio,
      symbol: symbol,
      side: side,
      quantity: quantity,
      price: price,
    );
    if (rejection != null) return OrderRejected(rejection);

    final holdings = Map<String, Holding>.of(portfolio.holdings);
    final existing = holdings[symbol];
    final orderValue = price * quantity;
    final Money cash;
    final Money? realizedPnl;

    if (side == OrderSide.buy) {
      cash = portfolio.cash - orderValue;
      realizedPnl = null;
      holdings[symbol] = Holding(
        symbol: symbol,
        quantity: (existing?.quantity ?? 0) + quantity,
        invested: (existing?.invested ?? Money.zero) + orderValue,
      );
    } else {
      final held = existing!; // the validator guarantees enough shares
      // Cost basis leaves in proportion to the shares sold, so the shares
      // that remain keep their average cost. Selling everything removes the
      // exact remaining cost, leaving no rounding residue behind.
      final costOfSold = quantity == held.quantity
          ? held.invested
          : held.invested.scaled(quantity, held.quantity);
      realizedPnl = orderValue - costOfSold;
      cash = portfolio.cash + orderValue;
      final remaining = held.quantity - quantity;
      if (remaining == 0) {
        holdings.remove(symbol);
      } else {
        holdings[symbol] = Holding(
          symbol: symbol,
          quantity: remaining,
          invested: held.invested - costOfSold,
        );
      }
    }

    final order = Order(
      id: orderId,
      symbol: symbol,
      side: side,
      quantity: quantity,
      price: price,
      placedAt: at,
      realizedPnl: realizedPnl,
    );
    return OrderFilled(
      order: order,
      portfolio: Portfolio(
        cash: cash,
        holdings: holdings,
        orders: [order, ...portfolio.orders].take(Portfolio.maxStoredOrders),
      ),
    );
  }
}
