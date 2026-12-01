import 'package:flutter/foundation.dart';

import 'package:trading_app/core/shared/entities/money.dart';
import 'package:trading_app/features/trading/domain/holding.dart';

enum HoldingsSortField {
  pnl('P&L', defaultDescending: true),
  symbol('Symbol', defaultDescending: false),
  currentValue('Current value', defaultDescending: true);

  const HoldingsSortField(this.label, {required this.defaultDescending});

  final String label;

  /// Direction used when the user picks this field.
  final bool defaultDescending;
}

@immutable
class HoldingsSort {
  const HoldingsSort(this.field, {required this.descending});

  HoldingsSort.byField(HoldingsSortField field)
      : this(field, descending: field.defaultDescending);

  /// Biggest P&L first.
  static const HoldingsSort initial = HoldingsSort(HoldingsSortField.pnl, descending: true);

  final HoldingsSortField field;
  final bool descending;

  HoldingsSort reversed() => HoldingsSort(field, descending: !descending);

  /// Sorts [holdings] using [ltpOf] for live values. Ties are broken by
  /// symbol so equal rows never swap places from one tick to the next.
  List<Holding> apply(Iterable<Holding> holdings, Money Function(String symbol) ltpOf) {
    final rows = [
      for (final holding in holdings) (holding: holding, ltp: ltpOf(holding.symbol)),
    ];
    rows.sort((a, b) {
      final primary = switch (field) {
        HoldingsSortField.pnl => a.holding.pnl(a.ltp).compareTo(b.holding.pnl(b.ltp)),
        HoldingsSortField.symbol => a.holding.symbol.compareTo(b.holding.symbol),
        HoldingsSortField.currentValue =>
          a.holding.currentValue(a.ltp).compareTo(b.holding.currentValue(b.ltp)),
      };
      final directed = descending ? -primary : primary;
      return directed != 0 ? directed : a.holding.symbol.compareTo(b.holding.symbol);
    });
    return [for (final row in rows) row.holding];
  }

  @override
  bool operator ==(Object other) =>
      other is HoldingsSort && other.field == field && other.descending == descending;

  @override
  int get hashCode => Object.hash(field, descending);
}
