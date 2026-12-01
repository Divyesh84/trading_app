import 'package:flutter_test/flutter_test.dart';

import 'package:trading_app/core/shared/entities/money.dart';
import 'package:trading_app/core/shared/entities/percent.dart';
import 'package:trading_app/core/utils/money_format.dart';

void main() {
  group('MoneyFormat', () {
    test('uses Indian digit grouping', () {
      expect(MoneyFormat.format(const Money.rupees(1000000)), '₹10,00,000.00');
      expect(MoneyFormat.format(Money.parse('1234567.89')), '₹12,34,567.89');
      expect(MoneyFormat.format(Money.parse('999.5')), '₹999.50');
      expect(MoneyFormat.format(Money.parse('0.05')), '₹0.05');
    });

    test('formats signs for changes and P&L', () {
      expect(MoneyFormat.format(Money.parse('12.3'), signed: true), '+₹12.30');
      expect(MoneyFormat.format(Money.parse('-12.3'), signed: true), '-₹12.30');
      expect(MoneyFormat.format(Money.zero, signed: true), '₹0.00');
      expect(MoneyFormat.format(Money.parse('-1500'), symbol: false), '-1,500.00');
    });

    test('formats percentages to two decimals', () {
      expect(MoneyFormat.percent(const Percent.basisPoints(123)), '+1.23%');
      expect(MoneyFormat.percent(const Percent.basisPoints(-5)), '-0.05%');
      expect(MoneyFormat.percent(Percent.zero), '0.00%');
      expect(MoneyFormat.percent(const Percent.basisPoints(1000), signed: false), '10.00%');
    });

    test('formats a change with an arrow and unsigned figures', () {
      expect(
        MoneyFormat.arrowChange(Money.parse('20.50'), const Percent.basisPoints(138)),
        '▲ 20.50 · 1.38%',
      );
      expect(
        MoneyFormat.arrowChange(Money.parse('-6.90'), const Percent.basisPoints(-170)),
        '▼ 6.90 · 1.70%',
      );
      expect(MoneyFormat.arrowChange(Money.zero, Percent.zero), '0.00 · 0.00%');
    });

    test('groups quantities', () {
      expect(MoneyFormat.quantity(100000), '1,00,000');
      expect(MoneyFormat.quantity(999), '999');
    });
  });
}
