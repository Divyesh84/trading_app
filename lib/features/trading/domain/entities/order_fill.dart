import 'package:equatable/equatable.dart';

import 'package:trading_app/features/trading/domain/entities/order.dart';
import 'package:trading_app/features/trading/domain/entities/portfolio.dart';

/// An order the engine accepted, and the portfolio after it.
class OrderFill extends Equatable {
  const OrderFill({required this.order, required this.portfolio});

  final Order order;

  /// The portfolio after the fill.
  final Portfolio portfolio;

  @override
  List<Object> get props => [order, portfolio];
}
