import 'package:flutter/foundation.dart';

import 'package:trading_app/core/money/money_format.dart';

/// An exact amount of Indian rupees, stored as a whole number of paise.
///
/// Every price, balance, order value and P&L in the app is a [Money]. All
/// arithmetic is integer arithmetic, so there is no floating-point drift:
/// `₹0.10 + ₹0.20` is exactly `₹0.30`, and a total always equals the sum of
/// its parts. The only place rounding happens is division ([divideRounded],
/// [scaled]), which rounds once, half away from zero, to the nearest paisa.
@immutable
class Money implements Comparable<Money> {
  const Money.paise(this.paise);

  /// Whole rupees, e.g. `Money.rupees(1500)` is ₹1,500.00.
  const Money.rupees(int rupees) : paise = rupees * paisePerRupee;

  static const int paisePerRupee = 100;
  static const Money zero = Money.paise(0);

  /// The amount in paise (1/100 of a rupee).
  final int paise;

  /// Parses a rupee amount such as `1485.4`, `1,485.40`, `+12` or `-0.05`.
  ///
  /// Throws a [FormatException] for anything that isn't an exact amount with
  /// at most two decimal places; it never rounds silently.
  static Money parse(String input) {
    final match = _pattern.firstMatch(input.trim().replaceAll(',', ''));
    if (match == null) {
      throw FormatException('Not a valid rupee amount', input);
    }
    final whole = int.parse(match.group(2)!);
    final fraction = int.parse((match.group(3) ?? '').padRight(2, '0'));
    final paise = whole * paisePerRupee + fraction;
    return Money.paise(match.group(1) == '-' ? -paise : paise);
  }

  static final RegExp _pattern = RegExp(r'^([+-]?)(\d+)(?:\.(\d{1,2}))?$');

  bool get isZero => paise == 0;
  bool get isNegative => paise < 0;
  bool get isPositive => paise > 0;

  Money operator +(Money other) => Money.paise(paise + other.paise);
  Money operator -(Money other) => Money.paise(paise - other.paise);
  Money operator -() => Money.paise(-paise);

  /// Multiplies by a whole quantity (e.g. a number of shares). Exact.
  Money operator *(int quantity) => Money.paise(paise * quantity);

  bool operator <(Money other) => paise < other.paise;
  bool operator <=(Money other) => paise <= other.paise;
  bool operator >(Money other) => paise > other.paise;
  bool operator >=(Money other) => paise >= other.paise;

  Money abs() => isNegative ? -this : this;

  /// `this / divisor`, rounded half away from zero to the nearest paisa.
  Money divideRounded(int divisor) =>
      Money.paise(roundedDivision(paise, divisor));

  /// `this × numerator / denominator` with a single rounding step, used for
  /// pro-rata amounts such as the cost basis of part of a holding.
  Money scaled(int numerator, int denominator) =>
      Money.paise(roundedDivision(paise * numerator, denominator));

  @override
  int compareTo(Money other) => paise.compareTo(other.paise);

  @override
  bool operator ==(Object other) => other is Money && other.paise == paise;

  @override
  int get hashCode => paise.hashCode;

  @override
  String toString() => MoneyFormat.format(this);
}

/// Integer division rounded half away from zero (2.5 → 3, -2.5 → -3).
int roundedDivision(int numerator, int denominator) {
  if (denominator == 0) {
    throw ArgumentError.value(denominator, 'denominator', 'must not be zero');
  }
  final n = denominator < 0 ? -numerator : numerator;
  final d = denominator.abs();
  final quotient = n ~/ d;
  final remainder = n.remainder(d);
  if (remainder.abs() * 2 >= d) {
    return n.isNegative ? quotient - 1 : quotient + 1;
  }
  return quotient;
}
