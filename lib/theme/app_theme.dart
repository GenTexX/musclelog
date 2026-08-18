import 'package:flutter/material.dart';

/// Dark-first theming.
///
/// The app is used in a gym, one-handed, often in poor light, so the dark
/// scheme is the designed one and the light scheme is the courtesy.
abstract final class AppTheme {
  /// High-visibility orange: distinct from the sea of blue fitness apps, and it
  /// holds contrast against near-black under bad gym lighting.
  static const seedColor = Color(0xFFF97316);

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final scheme = ColorScheme.fromSeed(
      seedColor: seedColor,
      brightness: brightness,
    );
    final base = ThemeData(colorScheme: scheme, useMaterial3: true);

    return base.copyWith(
      scaffoldBackgroundColor: scheme.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: base.textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(),
        isDense: true,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      listTileTheme: const ListTileThemeData(
        contentPadding: EdgeInsets.symmetric(horizontal: 16),
      ),
      dividerTheme: DividerThemeData(
        space: 1,
        thickness: 1,
        color: scheme.outlineVariant.withValues(alpha: 0.5),
      ),
    );
  }
}

/// Digits that do not jitter as a weight or a timer counts.
///
/// Every number that changes in place — the rest timer, the workout clock, the
/// weight and rep fields — should use this, or the layout twitches on each tick.
const tabularFigures = <FontFeature>[FontFeature.tabularFigures()];

extension TabularTextStyle on TextStyle {
  TextStyle get tabular => copyWith(fontFeatures: tabularFigures);
}
