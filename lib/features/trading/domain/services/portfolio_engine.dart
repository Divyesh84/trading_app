import 'package:dartz/dartz.dart' show Either, Left, Right;

import 'package:trading_app/core/shared/entities/money.dart';
import 'package:trading_app/features/trading/domain/entities/holding.dart';
import 'package:trading_app/features/trading/domain/entities/order.dart';
import 'package:trading_app/features/trading/domain/entities/order_fill.dart';
import 'package:trading_app/features/trading/domain/entities/portfolio.dart';
import 'package:trading_app/features/trading/domain/failures/order_failure.dart';
import 'package:trading_app/features/trading/domain/services/order_validator.dart';

/// Applies a market order to a portfolio. Pure: no clocks, storage or
/// prices are read here, so every rule is unit-testable.
abstract final class PortfolioEngine {
  static Either<OrderFailure, OrderFill> execute(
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
    if (rejection != null) {
      return Left(rejection);
    }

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
    return Right(
      OrderFill(
        order: order,
        portfolio: Portfolio(
          cash: cash,
          holdings: holdings,
          orders: [order, ...portfolio.orders].take(Portfolio.maxStoredOrders),
        ),
      ),
    );
  }
}
