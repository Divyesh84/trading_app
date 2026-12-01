import 'package:flutter/foundation.dart';

import 'package:trading_app/core/shared/entities/money.dart';
import 'package:trading_app/features/market/domain/entities/stock.dart';
import 'package:trading_app/features/trading/domain/holding.dart';
import 'package:trading_app/features/trading/domain/order.dart';

/// The wallet, holdings and order history, persisted together so a trade
/// is saved atomically: either the cash, the holding and the order record
/// all change, or none of them do.
@immutable
class Portfolio {
  Portfolio({
    required this.cash,
    required Map<String, Holding> holdings,
    required Iterable<Order> orders,
  })  : holdings = Map.unmodifiable(holdings),
        orders = List.unmodifiable(orders);

  factory Portfolio.initial() =>
      Portfolio(cash: initialCash, holdings: const {}, orders: const []);

  factory Portfolio.fromJson(Map<String, Object?> json) {
    final cash = Money.paise(json['cashPaise'] as int);
    if (cash.isNegative) throw FormatException('Negative cash balance', json);
    final holdings = <String, Holding>{};
    for (final entry in json['holdings'] as List<Object?>) {
      final holding = Holding.fromJson(entry as Map<String, Object?>);
      if (StockUniverse.isKnown(holding.symbol)) holdings[holding.symbol] = holding;
    }
    final orders = [
      for (final entry in json['orders'] as List<Object?>)
        Order.fromJson(entry as Map<String, Object?>),
    ];
    return Portfolio(cash: cash, holdings: holdings, orders: orders);
  }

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

  Map<String, Object?> toJson() => {
        'cashPaise': cash.paise,
        'holdings': [for (final holding in holdings.values) holding.toJson()],
        'orders': [for (final order in orders) order.toJson()],
      };
}
