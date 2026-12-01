import 'package:material_ui/material_ui.dart';

import 'package:trading_app/core/shared/entities/money.dart';

/// Trading colours, provided through the theme so light and dark modes
/// each get values with enough contrast against their surfaces.
///
/// [gain]/[loss] colour prices and P&L; [buy]/[sell] colour order actions
/// (blue and orange, the convention Indian broker apps use, so a buy is
/// never confused with a "profit" green).
@immutable
class MarketColors extends ThemeExtension<MarketColors> {
  const MarketColors({
    required this.gain,
    required this.loss,
    required this.neutral,
    required this.buy,
    required this.sell,
  });

  static const MarketColors light = MarketColors(
    gain: Color(0xFF14915A),
    loss: Color(0xFFE0433A),
    neutral: Color(0xFF7D838B),
    buy: Color(0xFF387ED1),
    sell: Color(0xFFF2602B),
  );

  static const MarketColors dark = MarketColors(
    gain: Color(0xFF3FBF7F),
    loss: Color(0xFFF26A5F),
    neutral: Color(0xFF8E949C),
    buy: Color(0xFF5A9BE6),
    sell: Color(0xFFFF7A45),
  );

  final Color gain;
  final Color loss;
  final Color neutral;
  final Color buy;
  final Color sell;

  static MarketColors of(BuildContext context) =>
      Theme.of(context).extension<MarketColors>() ?? light;

  /// Green for positive, red for negative, grey for zero.
  Color forAmount(Money amount) => amount.isPositive
      ? gain
      : amount.isNegative
          ? loss
          : neutral;

  @override
  MarketColors copyWith({
    Color? gain,
    Color? loss,
    Color? neutral,
    Color? buy,
    Color? sell,
  }) =>
      MarketColors(
        gain: gain ?? this.gain,
        loss: loss ?? this.loss,
        neutral: neutral ?? this.neutral,
        buy: buy ?? this.buy,
        sell: sell ?? this.sell,
      );

  @override
  MarketColors lerp(ThemeExtension<MarketColors>? other, double t) {
    if (other is! MarketColors) {
      return this;
    }
    return MarketColors(
      gain: Color.lerp(gain, other.gain, t)!,
      loss: Color.lerp(loss, other.loss, t)!,
      neutral: Color.lerp(neutral, other.neutral, t)!,
      buy: Color.lerp(buy, other.buy, t)!,
      sell: Color.lerp(sell, other.sell, t)!,
    );
  }
}
