import 'package:flutter_test/flutter_test.dart';

import 'package:trading_app/core/shared/entities/money.dart';
import 'package:trading_app/core/shared/entities/percent.dart';

void main() {
  group('Percent', () {
    test('is computed from exact money with one rounding step', () {
      expect(Percent.ratio(Money.parse('12.34'), Money.parse('1000.00')).basisPoints, 123);
      expect(Percent.ratio(Money.parse('-5.00'), Money.parse('400.00')).basisPoints, -125);
    });

    test('is zero when the base is zero', () {
      expect(Percent.ratio(const Money.rupees(5), Money.zero), Percent.zero);
    });

    test('sign, equality and printing', () {
      const up = Percent.basisPoints(138);
      const down = Percent.basisPoints(-45);

      expect(up.isPositive, isTrue);
      expect(up.isNegative, isFalse);
      expect(down.isNegative, isTrue);
      expect(Percent.zero.isPositive, isFalse);
      expect(up, const Percent.basisPoints(138));
      expect(up.hashCode, const Percent.basisPoints(138).hashCode);
      expect(up.toString(), '+1.38%');
      expect(down.toString(), '-0.45%');
    });
  });
}
