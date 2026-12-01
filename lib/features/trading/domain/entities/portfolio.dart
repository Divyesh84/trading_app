import 'package:equatable/equatable.dart';

import 'package:trading_app/core/shared/entities/money.dart';
import 'package:trading_app/features/trading/domain/entities/holding.dart';
import 'package:trading_app/features/trading/domain/entities/order.dart';

/// The wallet, holdings and order history, persisted together so a trade
/// is saved atomically: either the cash, the holding and the order record
/// all change, or none of them do.
class Portfolio extends Equatable {
  Portfolio({
    required this.cash,
    required Map<String, Holding> holdings,
    required Iterable<Order> orders,
  })  : holdings = Map.unmodifiable(holdings),
        orders = List.unmodifiable(orders);

  factory Portfolio.initial() =>
      Portfolio(cash: initialCash, holdings: const {}, orders: const []);

  /// Starting wallet balance: ₹10,00,000.
  static const Money initialCash = Money.rupees(1000000);

  /// Older orders beyond this are dropped from history to bound storage.
  static const int maxStoredOrders = 1000;

  /// Available balance.
  final Money cash;

  /// Open positions by symbol, in the order they were first bought.
  final Map<String, Holding> holdings;

  /// Executed orders, newest first.
  final List<Order> orders;

  int heldQuantity(String symbol) => holdings[symbol]?.quantity ?? 0;

  @override
  List<Object> get props => [cash, holdings, orders];
}
