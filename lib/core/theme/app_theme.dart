import 'package:material_ui/material_ui.dart';

import 'package:trading_app/core/theme/market_colors.dart';

/// A flat, low-chrome look in the style of Indian broker apps: white (or
/// near-black) surfaces, hairline dividers instead of cards and shadows,
/// one blue accent, and colour reserved for prices and actions.
abstract final class AppTheme {
  static ThemeData light() => _build(
        brightness: Brightness.light,
        market: MarketColors.light,
        accent: const Color(0xFF387ED1),
        background: Colors.white,
        surfaceMuted: const Color(0xFFF5F6F8),
        text: const Color(0xFF1C1F23),
        textMuted: const Color(0xFF7D838B),
        border: const Color(0xFFE7E9EC),
      );

  static ThemeData dark() => _build(
        brightness: Brightness.dark,
        market: MarketColors.dark,
        accent: const Color(0xFF5A9BE6),
        background: const Color(0xFF121416),
        surfaceMuted: const Color(0xFF1C1F22),
        text: const Color(0xFFE7E9EC),
        textMuted: const Color(0xFF8E949C),
        border: const Color(0xFF2A2E33),
      );

  static ThemeData _build({
    required Brightness brightness,
    required MarketColors market,
    required Color accent,
    required Color background,
    required Color surfaceMuted,
    required Color text,
    required Color textMuted,
    required Color border,
  }) {
    final scheme = ColorScheme.fromSeed(
      seedColor: accent,
      brightness: brightness,
      primary: accent,
      onPrimary: Colors.white,
      surface: background,
      onSurface: text,
      onSurfaceVariant: textMuted,
      outlineVariant: border,
      surfaceContainerLow: surfaceMuted,
      surfaceContainer: surfaceMuted,
      surfaceContainerHigh: surfaceMuted,
      surfaceContainerHighest: surfaceMuted,
    );

    return ThemeData(
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      extensions: <ThemeExtension<dynamic>>[market],
      appBarTheme: AppBarThemeData(
        backgroundColor: background,
        foregroundColor: text,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: text,
          letterSpacing: -0.2,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 64,
        backgroundColor: background,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        indicatorColor: Colors.transparent,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 24,
            color: states.contains(WidgetState.selected) ? accent : textMuted,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontSize: 12,
            fontWeight: states.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.w500,
            color: states.contains(WidgetState.selected) ? accent : textMuted,
          ),
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: surfaceMuted,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      dividerTheme: DividerThemeData(space: 1, thickness: 0.6, color: border),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    );
  }
}
