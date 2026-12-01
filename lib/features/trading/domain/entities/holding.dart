import 'package:equatable/equatable.dart';

import 'package:trading_app/core/shared/entities/money.dart';
import 'package:trading_app/core/shared/entities/percent.dart';

/// A position in one instrument.
///
/// The cost basis is stored as the exact total [invested] rather than an
/// average price. Averages are derived for display only, so buying at
/// several prices never accumulates rounding error, and P&L is always
/// `current value - invested` exactly.
class Holding extends Equatable {
  const Holding({
    required this.symbol,
    required this.quantity,
    required this.invested,
  }) : assert(quantity > 0, 'A holding must have a positive quantity');

  final String symbol;
  final int quantity;

  /// Total cost of the shares still held.
  final Money invested;

  /// Average cost per share, rounded to the paisa for display.
  Money get averageCost => invested.divideRounded(quantity);

  Money currentValue(Money ltp) => ltp * quantity;

  Money pnl(Money ltp) => currentValue(ltp) - invested;

  Percent pnlPercent(Money ltp) => Percent.ratio(pnl(ltp), invested);

  @override
  List<Object> get props => [symbol, quantity, invested];
}
