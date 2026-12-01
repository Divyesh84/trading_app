import 'package:material_ui/material_ui.dart';

import 'package:trading_app/core/theme/market_colors.dart';

abstract final class AppTheme {
  static const Color _seed = Color(0xFF3F51B5);

  static ThemeData light() => _build(Brightness.light, MarketColors.light);

  static ThemeData dark() => _build(Brightness.dark, MarketColors.dark);

  static ThemeData _build(Brightness brightness, MarketColors marketColors) {
    final scheme = ColorScheme.fromSeed(seedColor: _seed, brightness: brightness);
    return ThemeData(
      colorScheme: scheme,
      extensions: <ThemeExtension<dynamic>>[marketColors],
      dividerTheme: DividerThemeData(
        space: 1,
        thickness: 0.5,
        color: scheme.outlineVariant,
      ),
    );
  }
}
