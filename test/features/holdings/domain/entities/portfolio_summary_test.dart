import 'package:flutter_test/flutter_test.dart';

import 'package:trading_app/core/shared/entities/money.dart';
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
