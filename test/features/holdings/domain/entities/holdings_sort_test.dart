import 'package:flutter_test/flutter_test.dart';

import 'package:trading_app/core/shared/entities/money.dart';
import 'package:trading_app/features/holdings/domain/entities/holdings_sort.dart';
import 'package:trading_app/features/trading/domain/entities/holding.dart';

Holding holding(String symbol, int quantity, String invested) =>
    Holding(symbol: symbol, quantity: quantity, invested: Money.parse(invested));

void main() {
  final holdings = [
    holding('TCS', 2, '6000.00'), //   avg 3000.00
    holding('ITC', 100, '40000.00'), // avg 400.00
    holding('SBIN', 10, '9700.00'), //  avg 970.00
  ];
  final prices = {
    'TCS': Money.parse('3100.00'), // +200.00, value 6200
    'ITC': Money.parse('399.00'), //  -100.00, value 39900
    'SBIN': Money.parse('975.00'), //  +50.00, value 9750
  };
  Money ltp(String symbol) => prices[symbol]!;

  List<String> order(HoldingsSort sort) =>
      [for (final h in sort.apply(holdings, ltp)) h.symbol];

  group('HoldingsSort', () {
    test('defaults to P&L, largest first', () {
      expect(order(HoldingsSort.initial), ['TCS', 'SBIN', 'ITC']);
    });

    test('sorts by symbol and by current value', () {
      expect(order(HoldingsSort.byField(HoldingsSortField.symbol)), ['ITC', 'SBIN', 'TCS']);
      expect(order(HoldingsSort.byField(HoldingsSortField.currentValue)), ['ITC', 'SBIN', 'TCS']);
      expect(order(HoldingsSort.initial.reversed()), ['ITC', 'SBIN', 'TCS']);
    });

    test('re-sorts as a row crosses from loss to gain', () {
      prices['ITC'] = Money.parse('403.00'); // now +300.00
      addTearDown(() => prices['ITC'] = Money.parse('399.00'));
      expect(order(HoldingsSort.initial), ['ITC', 'TCS', 'SBIN']);
    });

    test('breaks ties by symbol for a stable order', () {
      prices['SBIN'] = Money.parse('990.00'); // +200.00, same as TCS
      addTearDown(() => prices['SBIN'] = Money.parse('975.00'));
      expect(order(HoldingsSort.initial), ['SBIN', 'TCS', 'ITC']);
    });

    test('is equal by value', () {
      const a = HoldingsSort(HoldingsSortField.symbol, descending: false);
      const b = HoldingsSort(HoldingsSortField.symbol, descending: false);

      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a.reversed(), isNot(a));
      expect(HoldingsSort.byField(HoldingsSortField.pnl), HoldingsSort.initial);
    });
  });
}
