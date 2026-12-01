import 'package:equatable/equatable.dart';

import 'package:trading_app/core/shared/entities/money.dart';

/// One trade print from the market-data feed.
class PriceTick extends Equatable {
  const PriceTick({
    required this.symbol,
    required this.price,
    required this.timestamp,
  });

  final String symbol;
  final Money price;
  final DateTime timestamp;

  @override
  List<Object> get props => [symbol, price, timestamp];
}
