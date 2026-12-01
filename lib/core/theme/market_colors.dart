import 'package:material_ui/material_ui.dart';

import 'package:trading_app/core/money/money.dart';

/// Gain/loss colours, provided through the theme so light and dark modes
/// each get colours with enough contrast against their surfaces.
@immutable
class MarketColors extends ThemeExtension<MarketColors> {
  const MarketColors({
    required this.gain,
    required this.loss,
    required this.neutral,
  });

  static const MarketColors light = MarketColors(
    gain: Color(0xFF0A7D45),
    loss: Color(0xFFC62828),
    neutral: Color(0xFF6B7280),
  );

  static const MarketColors dark = MarketColors(
    gain: Color(0xFF34D17F),
    loss: Color(0xFFFF6B6B),
    neutral: Color(0xFF9CA3AF),
  );

  final Color gain;
  final Color loss;
  final Color neutral;

  static MarketColors of(BuildContext context) =>
      Theme.of(context).extension<MarketColors>() ?? light;

  /// Green for positive, red for negative, grey for zero.
  Color forAmount(Money amount) => amount.isPositive
      ? gain
      : amount.isNegative
          ? loss
          : neutral;

  @override
  MarketColors copyWith({Color? gain, Color? loss, Color? neutral}) =>
      MarketColors(
        gain: gain ?? this.gain,
        loss: loss ?? this.loss,
        neutral: neutral ?? this.neutral,
      );

  @override
  MarketColors lerp(ThemeExtension<MarketColors>? other, double t) {
    if (other is! MarketColors) return this;
    return MarketColors(
      gain: Color.lerp(gain, other.gain, t)!,
      loss: Color.lerp(loss, other.loss, t)!,
      neutral: Color.lerp(neutral, other.neutral, t)!,
    );
  }
}
