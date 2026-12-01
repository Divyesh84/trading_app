import 'package:flutter_test/flutter_test.dart';

import 'package:trading_app/core/shared/entities/money.dart';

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
      expect(total, const Money.rupees(100));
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
      expect(Money.parse('10.00') == const Money.rupees(10), isTrue);
      expect(Money.parse('-1.00').abs(), const Money.rupees(1));
    });

    test('compares, hashes and prints', () {
      final a = Money.parse('10.50');
      final b = Money.parse('10.50');
      final c = Money.parse('11.00');

      expect(a <= b, isTrue);
      expect(a <= c, isTrue);
      expect(c <= a, isFalse);
      expect(c >= a, isTrue);
      expect(a >= b, isTrue);
      expect(a >= c, isFalse);
      expect(a.hashCode, b.hashCode);
      expect({a, b, c}, hasLength(2));
      expect(a.toString(), '₹10.50');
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
}
