import 'package:flutter/foundation.dart';

import 'package:trading_app/core/shared/entities/money.dart';

enum OrderSide {
  buy('BUY'),
  sell('SELL');

  const OrderSide(this.label);

  final String label;
}

/// An executed market order.
@immutable
class Order {
  const Order({
    required this.id,
    required this.symbol,
    required this.side,
    required this.quantity,
    required this.price,
    required this.placedAt,
    this.realizedPnl,
  });

  factory Order.fromJson(Map<String, Object?> json) {
    final quantity = json['quantity'] as int;
    final pricePaise = json['pricePaise'] as int;
    if (quantity <= 0 || pricePaise <= 0) {
      throw FormatException('Invalid order quantity or price', json);
    }
    final realized = json['realizedPnlPaise'] as int?;
    return Order(
      id: json['id'] as String,
      symbol: json['symbol'] as String,
      side: OrderSide.values.byName(json['side'] as String),
      quantity: quantity,
      price: Money.paise(pricePaise),
      placedAt: DateTime.parse(json['placedAt'] as String).toLocal(),
      realizedPnl: realized == null ? null : Money.paise(realized),
    );
  }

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

  Map<String, Object?> toJson() => {
        'id': id,
        'symbol': symbol,
        'side': side.name,
        'quantity': quantity,
        'pricePaise': price.paise,
        'placedAt': placedAt.toUtc().toIso8601String(),
        'realizedPnlPaise': realizedPnl?.paise,
      };
}
