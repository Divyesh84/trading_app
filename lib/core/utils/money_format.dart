import 'package:trading_app/core/shared/entities/money.dart';
import 'package:trading_app/core/shared/entities/percent.dart';

/// Formatting for amounts, percentages and quantities, using Indian digit
/// grouping (₹12,34,567.89). Works directly on integer paise, so formatting
/// never introduces rounding.
abstract final class MoneyFormat {
  static const String rupee = '₹';

  /// `₹1,23,456.78`. With [signed], positive amounts get a leading `+`
  /// (useful for changes and P&L). Set [symbol] to false to omit the `₹`
  /// in dense tables.
  static String format(Money money, {bool symbol = true, bool signed = false}) {
    final paise = money.paise;
    final negative = paise < 0;
    final absolute = negative ? -paise : paise;
    final rupees = absolute ~/ Money.paisePerRupee;
    final fraction = (absolute % Money.paisePerRupee).toString().padLeft(2, '0');
    final sign = negative ? '-' : (signed && paise > 0 ? '+' : '');
    return '$sign${symbol ? rupee : ''}${groupIndian(rupees)}.$fraction';
  }

  /// `+1.23%`, `-0.40%`, `0.00%`. Pass `signed: false` to drop the `+`.
  static String percent(Percent value, {bool signed = true}) {
    final bp = value.basisPoints;
    final negative = bp < 0;
    final absolute = negative ? -bp : bp;
    final whole = absolute ~/ 100;
    final fraction = (absolute % 100).toString().padLeft(2, '0');
    final sign = negative ? '-' : (signed && bp > 0 ? '+' : '');
    return '$sign$whole.$fraction%';
  }

  /// `▲ 20.50 · 1.38%`, `▼ 6.90 · 1.70%` or `0.00 · 0.00%`: direction by
  /// arrow, so the numbers themselves can stay unsigned and easy to scan.
  static String arrowChange(Money change, Percent percent) {
    final arrow = change.isPositive
        ? '▲ '
        : change.isNegative
            ? '▼ '
            : '';
    final amount = format(change.abs(), symbol: false);
    final pct = MoneyFormat.percent(
      Percent.basisPoints(percent.basisPoints.abs()),
      signed: false,
    );
    return '$arrow$amount · $pct';
  }

  /// A share count with Indian grouping, e.g. `1,00,000`.
  static String quantity(int value) =>
      value < 0 ? '-${groupIndian(-value)}' : groupIndian(value);

  /// Groups a non-negative integer the Indian way: the last three digits,
  /// then pairs (12,34,56,789).
  static String groupIndian(int value) {
    assert(value >= 0, 'groupIndian expects a non-negative value');
    final digits = value.toString();
    if (digits.length <= 3) {
      return digits;
    }
    final lastThree = digits.substring(digits.length - 3);
    var rest = digits.substring(0, digits.length - 3);
    final groups = <String>[];
    while (rest.length > 2) {
      groups.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) {
      groups.insert(0, rest);
    }
    return '${groups.join(',')},$lastThree';
  }
}
