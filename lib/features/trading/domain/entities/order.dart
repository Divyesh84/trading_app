import 'package:equatable/equatable.dart';

import 'package:trading_app/core/shared/entities/money.dart';

enum OrderSide {
  buy('BUY'),
  sell('SELL');

  const OrderSide(this.label);

  final String label;
}

/// An executed market order.
class Order extends Equatable {
  const Order({
    required this.id,
    required this.symbol,
    required this.side,
    required this.quantity,
    required this.price,
    required this.placedAt,
    this.realizedPnl,
  });

  final String id;
  final String symbol;
  final OrderSide side;
  final int quantity;

  /// The fill price: the last traded price at the moment of submission.
  final Money price;
  final DateTime placedAt;

  /// For sells: proceeds minus the cost basis of the shares sold.
  final Money? realizedPnl;

  /// Quantity × fill price.
  Money get value => price * quantity;

  @override
  List<Object?> get props => [id, symbol, side, quantity, price, placedAt, realizedPnl];
}

abstract final class OrderLimits {
  /// Largest quantity accepted in a single order (a freeze-quantity style
  /// guard that also keeps every amount far from integer limits).
  static const int maxQuantity = 100000;
}
