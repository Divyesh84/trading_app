import 'package:equatable/equatable.dart';

import 'package:trading_app/core/shared/entities/money.dart';
import 'package:trading_app/core/shared/entities/percent.dart';
import 'package:trading_app/features/trading/domain/entities/holding.dart';

/// Totals across all holdings. Built from the same per-row values the list
/// shows, with exact integer sums, so total P&L always equals the sum of
/// the row P&Ls to the paisa.
class PortfolioSummary extends Equatable {
  const PortfolioSummary({required this.invested, required this.currentValue});

  factory PortfolioSummary.of(
    Iterable<Holding> holdings,
    Money Function(String symbol) ltpOf,
  ) {
    var invested = Money.zero;
    var currentValue = Money.zero;
    for (final holding in holdings) {
      invested += holding.invested;
      currentValue += holding.currentValue(ltpOf(holding.symbol));
    }
    return PortfolioSummary(invested: invested, currentValue: currentValue);
  }

  final Money invested;
  final Money currentValue;

  Money get pnl => currentValue - invested;

  /// Total P&L relative to total invested (not an average of row %s).
  Percent get pnlPercent => Percent.ratio(pnl, invested);

  @override
  List<Object> get props => [invested, currentValue];
}
