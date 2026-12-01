import 'package:flutter_test/flutter_test.dart';

import 'package:trading_app/features/trading/domain/entities/holding.dart';

import '../../../../support/trading_fixtures.dart';

void main() {
  final holding = Holding(symbol: 'TCS', quantity: 10, invested: rs('31456.00'));

  test('values the position at a price', () {
    expect(holding.currentValue(rs('3165.60')), rs('31656.00'));
    expect(holding.pnl(rs('3165.60')), rs('200.00'));
    expect(holding.pnl(rs('3100.00')), rs('-456.00'));
    expect(holding.pnlPercent(rs('3165.60')).basisPoints, 64); // 200 / 31,456 = 0.64%
  });

  test('shows the average cost to the paisa, keeping the exact total', () {
    final odd = Holding(symbol: 'INFY', quantity: 4, invested: rs('400.05'));
    expect(odd.averageCost, rs('100.01'));
    expect(odd.invested, rs('400.05'));
  });

  test('is equal by value', () {
    expect(holding, Holding(symbol: 'TCS', quantity: 10, invested: rs('31456.00')));
    expect(holding, isNot(Holding(symbol: 'TCS', quantity: 9, invested: rs('31456.00'))));
  });
}
