import 'package:flutter_test/flutter_test.dart';

import 'package:trading_app/core/shared/entities/money.dart';
import 'package:trading_app/core/shared/entities/percent.dart';
import 'package:trading_app/core/utils/money_format.dart';

void main() {
  group('Money', () {
    test('parses exact rupee amounts into paise', () {
      expect(Money.parse('1485.4').paise, 148540);
      expect(Money.parse('1,485.40').paise, 148540);
      expect(Money.parse('0.05').paise, 5);
      expect(Money.parse('-12').paise, -1200);
      expect(Money.parse('+3.10').paise, 310);
    });

    test('rejects amounts it cannot represent exactly', () {
      expect(() => Money.parse('1.005'), throwsFormatException);
      expect(() => Money.parse('abc'), throwsFormatException);
      expect(() => Money.parse(''), throwsFormatException);
      expect(() => Money.parse('1e3'), throwsFormatException);
    });

    test('has no floating-point drift', () {
      // 0.1 + 0.2 != 0.3 in binary floating point; it is exact here.
      expect(Money.parse('0.10') + Money.parse('0.20'), Money.parse('0.30'));

      var total = Money.zero;
      for (var i = 0; i < 1000; i++) {
        total += Money.parse('0.10');
      }
      expect(total, Money.rupees(100));
    });

    test('multiplies by quantity exactly', () {
      expect(Money.parse('1485.35') * 7, Money.parse('10397.45'));
      expect(Money.parse('406.15') * 100000, Money.parse('40615000.00'));
    });

    test('divides with a single half-away-from-zero rounding', () {
      expect(Money.parse('100.05').divideRounded(2), Money.parse('50.03'));
      expect(Money.parse('-100.05').divideRounded(2), Money.parse('-50.03'));
      expect(Money.parse('10.00').divideRounded(3), Money.parse('3.33'));
      expect(Money.parse('400.05').scaled(1, 4), Money.parse('100.01'));
    });

    test('compares by value', () {
      expect(Money.parse('10.00') > Money.parse('9.99'), isTrue);
      expect(Money.parse('10.00') == Money.rupees(10), isTrue);
      expect(Money.parse('-1.00').abs(), Money.rupees(1));
    });
  });

  group('roundedDivision', () {
    test('rounds half away from zero', () {
      expect(roundedDivision(7, 2), 4);
      expect(roundedDivision(-7, 2), -4);
      expect(roundedDivision(5, 3), 2);
      expect(roundedDivision(4, 3), 1);
      expect(roundedDivision(7, -2), -4);
    });

    test('rejects division by zero', () {
      expect(() => roundedDivision(1, 0), throwsArgumentError);
    });
  });

  group('Percent', () {
    test('is computed from exact money with one rounding step', () {
      expect(Percent.ratio(Money.parse('12.34'), Money.parse('1000.00')).basisPoints, 123);
      expect(Percent.ratio(Money.parse('-5.00'), Money.parse('400.00')).basisPoints, -125);
    });

    test('is zero when the base is zero', () {
      expect(Percent.ratio(Money.rupees(5), Money.zero), Percent.zero);
    });
  });

  group('MoneyFormat', () {
    test('uses Indian digit grouping', () {
      expect(MoneyFormat.format(Money.rupees(1000000)), '₹10,00,000.00');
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
