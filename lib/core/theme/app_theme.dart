import 'package:material_ui/material_ui.dart';

import 'package:trading_app/core/theme/market_colors.dart';

/// The broker-app look: each page has a tinted header (title, tabs, search,
/// summary) and its content on a white sheet with rounded top corners (see
/// `SheetLayout`). The scaffold background *is* the header colour; the
/// sheet, bottom bar and order window use the surface colour.
abstract final class AppTheme {
  static ThemeData light() => _build(
        brightness: Brightness.light,
        market: MarketColors.light,
        accent: const Color(0xFF387ED1),
        header: const Color(0xFFECEEF2),
        surface: Colors.white,
        surfaceMuted: const Color(0xFFF5F6F8),
        text: const Color(0xFF1C1F23),
        textMuted: const Color(0xFF7D838B),
        border: const Color(0xFFE4E6EA),
      );

  static ThemeData dark() => _build(
        brightness: Brightness.dark,
        market: MarketColors.dark,
        accent: const Color(0xFF5A9BE6),
        header: const Color(0xFF1D2024),
        surface: const Color(0xFF121416),
        surfaceMuted: const Color(0xFF1B1E21),
        text: const Color(0xFFE7E9EC),
        textMuted: const Color(0xFF8E949C),
        border: const Color(0xFF2A2E33),
      );

  static ThemeData _build({
    required Brightness brightness,
    required MarketColors market,
    required Color accent,
    required Color header,
    required Color surface,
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
      surface: surface,
      onSurface: text,
      onSurfaceVariant: textMuted,
      outlineVariant: border,
      surfaceContainerLow: surfaceMuted,
      surfaceContainer: surfaceMuted,
      surfaceContainerHigh: surfaceMuted,
      surfaceContainerHighest: header,
    );

    return ThemeData(
      colorScheme: scheme,
      scaffoldBackgroundColor: header,
      extensions: <ThemeExtension<dynamic>>[market],
      appBarTheme: AppBarThemeData(
        backgroundColor: header,
        foregroundColor: text,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        toolbarHeight: 64,
        titleTextStyle: TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.w700,
          color: text,
          letterSpacing: -0.4,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 64,
        backgroundColor: surface,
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
      // Cards on the white sheet are a soft grey; cards on the tinted header
      // pass `color: surface` to read as white panels.
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: surfaceMuted,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
      ),
      dividerTheme: DividerThemeData(space: 1, thickness: 0.6, color: border),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    );
  }
}
