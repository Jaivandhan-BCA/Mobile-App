import 'package:material_ui/material_ui.dart';

/// Material 3 light and dark theme definitions for CareSync.
abstract final class AppTheme {
  static const Color _seedColor = Color(0xFF0F766E);

  static ThemeData get light => _buildTheme(Brightness.light);

  static ThemeData get dark => _buildTheme(Brightness.dark);

  static ThemeData _buildTheme(Brightness brightness) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: _seedColor,
      brightness: brightness,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      appBarTheme: const AppBarTheme(centerTitle: false),
      cardTheme: const CardThemeData(elevation: 0),
    );
  }
}
