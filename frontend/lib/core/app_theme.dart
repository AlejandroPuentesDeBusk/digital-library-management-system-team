import 'package:material_ui/material_ui.dart';

/// Visual identity: library green on warm paper.
abstract final class AppTheme {
  static const Color libraryGreen = Color(0xFF175B48);
  static const Color paper = Color(0xFFF7F4EB);

  static ThemeData light() {
    final colorScheme = ColorScheme.fromSeed(seedColor: libraryGreen);

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: paper,
      appBarTheme: const AppBarTheme(
        backgroundColor: paper,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(),
        filled: true,
        fillColor: Colors.white,
      ),
      navigationRailTheme: const NavigationRailThemeData(
        backgroundColor: paper,
      ),
    );
  }
}
