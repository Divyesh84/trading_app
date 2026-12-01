import 'package:flutter/foundation.dart';

import 'package:trading_app/core/money/money.dart';
import 'package:trading_app/core/money/money_format.dart';

/// A percentage held as integer basis points (1 bp = 0.01%), so it is
/// computed from exact [Money] values with one rounding step and always
/// renders to exactly two decimals.
@immutable
class Percent implements Comparable<Percent> {
  const Percent.basisPoints(this.basisPoints);

  static const Percent zero = Percent.basisPoints(0);

  final int basisPoints;

  /// `part / whole` as a percentage, rounded half away from zero to 0.01%.
  ///
  /// Returns [zero] when [whole] is zero (for example, nothing invested), as
  /// a percentage of nothing is not meaningful to show.
  factory Percent.ratio(Money part, Money whole) {
    if (whole.isZero) return zero;
    return Percent.basisPoints(roundedDivision(part.paise * 10000, whole.paise));
  }

  bool get isPositive => basisPoints > 0;
  bool get isNegative => basisPoints < 0;

  @override
  int compareTo(Percent other) => basisPoints.compareTo(other.basisPoints);

  @override
  bool operator ==(Object other) =>
      other is Percent && other.basisPoints == basisPoints;

  @override
  int get hashCode => basisPoints.hashCode;

  @override
  String toString() => MoneyFormat.percent(this);
}
