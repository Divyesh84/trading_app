import 'package:flutter_test/flutter_test.dart';

import 'package:trading_app/core/shared/entities/money.dart';
import 'package:trading_app/features/holdings/domain/entities/holdings_sort.dart';
import 'package:trading_app/features/holdings/domain/entities/portfolio_summary.dart';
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
  });

  group('PortfolioSummary', () {
    test('equals the sum of the individual rows', () {
      final summary = PortfolioSummary.of(holdings, ltp);
      final rowPnl = holdings.fold(Money.zero, (sum, h) => sum + h.pnl(ltp(h.symbol)));
      final rowValue = holdings.fold(Money.zero, (sum, h) => sum + h.currentValue(ltp(h.symbol)));

      expect(summary.pnl, rowPnl);
      expect(summary.currentValue, rowValue);
      expect(summary.invested, Money.parse('55700.00'));
      expect(summary.pnl, Money.parse('150.00'));
      expect(summary.pnlPercent.basisPoints, 27); // 150 / 55,700 = 0.269%
    });

    test('is zero for an empty portfolio', () {
      final summary = PortfolioSummary.of(const [], ltp);
      expect(summary.pnl, Money.zero);
      expect(summary.pnlPercent.basisPoints, 0);
    });
  });
}
